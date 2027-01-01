import 'dart:async';
import 'dart:math';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/quran_models.dart';
import '../services/audio_player_controller.dart';
import '../services/quran_repository.dart';
import '../services/quran_whisper_service.dart';
import '../services/reciter_fingerprint_service.dart';
import '../services/web_pcm_recorder.dart';
import '../theme/sami3a_theme.dart';
import 'match_result_screen.dart';

/// Main Shazam-inspired Quran recognition screen:
/// - Tap Orb: Instant Hybrid (STT + Phonetic) OR Whisper Coran IA recording
/// - Long-Press Orb (or Auto toggle): Continuous Auto-Sami3a background-style session
/// - Audio Clip Import: Identify from MP3/WAV/M4A/OGG/WEBM via Whisper IA
/// - AI Settings sheet: Configure Tarteel Whisper HF / OpenAI / Custom Server + Reciter ML API
class Sami3aTab extends StatefulWidget {
  const Sami3aTab({super.key});

  @override
  State<Sami3aTab> createState() => _Sami3aTabState();
}

class _Sami3aTabState extends State<Sami3aTab> with TickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final AudioRecorder _recorder = AudioRecorder();
  final RawAudioRecorder _rawWebRecorder = createRawAudioRecorder();
  final QuranRepository _repo = QuranRepository.instance;

  late AnimationController _breathController;
  late AnimationController _rippleController;

  bool _speechInitialized = false;
  bool _isListening = false;
  bool _isAutoMode = false;
  bool _isWhisperRecording = false;
  bool _isAnalyzingAudio = false;
  bool _isOrbPressed = false;
  bool _notFoundState = false;
  bool _hasOpenedMatchForSession = false;
  bool _usingRawWebRecorder = false;

  String _liveTranscript = '';
  String _accumulatedTranscript = '';
  String? _statusError;
  double _soundLevel = 0.0;
  double _sessionPeakLevel = 0.0;
  double _whisperProgress = 0.0;
  String _whisperStatusText = '';
  bool _applyAmbientNoiseFilter = true;
  int _hintIndex = 0;
  int _whisperSecondsLeft = 8;
  int _sttRetryCount = 0;
  DateTime? _sttSessionDeadline;

  Timer? _hintTimer;
  Timer? _autoRestartTimer;
  Timer? _whisperCountdownTimer;
  StreamSubscription<Amplitude>? _ampSub;

  // Acoustic telemetry for Reciter Fingerprint Service
  final List<double> _sessionSoundLevels = [];
  DateTime? _sessionStartTime;

  List<DetectionMatch> _liveCandidates = [];
  final List<DetectionMatch> _autoSessionFeed = [];
  int? _lastAutoGlobalAyah;
  String _selectedArabicLocale = kIsWeb ? 'ar-SA' : 'ar_SA';

  static const List<String> _listeningHints = [
    'Écoute en cours…',
    'Analyse de la récitation…',
    'Identification du récitateur…',
    'Recherche dans les 6 236 versets…',
  ];

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _repo.addListener(_onRepoChanged);
    _repo.ensureFullQuranLoaded();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _autoRestartTimer?.cancel();
    _whisperCountdownTimer?.cancel();
    _ampSub?.cancel();
    _repo.removeListener(_onRepoChanged);
    _breathController.dispose();
    _rippleController.dispose();
    _speech.stop();
    _rawWebRecorder.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<String> _resolveArabicLocale() async {
    // Web Speech API requires strict BCP-47 hyphen tags (ar-SA) on Safari & Chrome
    if (kIsWeb) return 'ar-SA';
    try {
      final locales = await _speech.locales();
      const preferred = ['ar_SA', 'ar-SA', 'ar_EG', 'ar-EG', 'ar_AE', 'ar_MA', 'ar'];
      for (final pref in preferred) {
        final match = locales.where(
          (l) => l.localeId.toLowerCase() == pref.toLowerCase(),
        );
        if (match.isNotEmpty) return match.first.localeId;
      }
      final anyArabic = locales.where(
        (l) => l.localeId.toLowerCase().startsWith('ar'),
      );
      if (anyArabic.isNotEmpty) return anyArabic.first.localeId;
    } catch (_) {}
    return 'ar_SA';
  }

  // =========================================================================
  // HYBRID NATIVE STT + AUTO-SAMI3A CONTINUOUS LISTENING
  // =========================================================================
  Future<void> _startListening({bool autoMode = false}) async {
    if (_isWhisperRecording || _isAnalyzingAudio) return;
    if (AudioPlayerController.instance.isPlaying) {
      await AudioPlayerController.instance.pause();
    }

    // If user selected Whisper IA mode (and not long-pressing for Auto-Sami3a), use Whisper recording!
    if (!autoMode && _repo.detectionMode == DetectionMode.whisperQuranAi) {
      await _startWhisperRecording();
      return;
    }

    HapticFeedback.mediumImpact();
    _autoRestartTimer?.cancel();
    _sessionSoundLevels.clear();
    _sessionStartTime = DateTime.now();
    _sttSessionDeadline = DateTime.now().add(const Duration(seconds: 15));
    _sttRetryCount = 0;

    setState(() {
      _isAutoMode = autoMode;
      _notFoundState = false;
      _statusError = null;
      _liveTranscript = '';
      _accumulatedTranscript = '';
      _liveCandidates = [];
      _hasOpenedMatchForSession = false;
      _sessionPeakLevel = 0.0;
      _hintIndex = 0;
    });

    if (!_speechInitialized) {
      _speechInitialized = await _speech.initialize(
        onError: _handleSttError,
        onStatus: _handleSttStatus,
      );
    }

    if (!_speechInitialized) {
      if (mounted) {
        setState(() {
          _isAutoMode = false;
          _statusError =
              'Reconnaissance vocale native indisponible sur ce navigateur. Essayez le mode Whisper Coran IA ci-dessous !';
        });
      }
      return;
    }

    _selectedArabicLocale = await _resolveArabicLocale();
    if (!mounted) return;

    setState(() => _isListening = true);
    _rippleController.repeat();

    _hintTimer?.cancel();
    _hintTimer = Timer.periodic(const Duration(milliseconds: 3000), (_) {
      if (mounted && _isListening) {
        setState(() => _hintIndex = (_hintIndex + 1) % _listeningHints.length);
      }
    });

    await _beginSttCycle();
  }

  void _handleSttError(dynamic e) {
    if (!mounted || !_isListening || _hasOpenedMatchForSession) return;
    final msg = '${e.errorMsg}'.toLowerCase();
    final isTransient = msg.contains('no-speech') ||
        msg.contains('no_match') ||
        msg.contains('speech_timeout') ||
        msg.contains('aborted') ||
        msg.contains('network');
    final stillInWindow = _sttSessionDeadline != null &&
        DateTime.now().isBefore(_sttSessionDeadline!);

    if (_isAutoMode) {
      _scheduleAutoRestart();
      return;
    }

    // Do NOT abort immediately on Safari's flaky 2-second "no-speech" timeout:
    // silently restart up to 3 times while inside the active 15-second listening window!
    if (isTransient && stillInWindow && _sttRetryCount < 3) {
      _sttRetryCount++;
      _scheduleSttContinue(delayMs: 260);
      return;
    }

    final hasWords = _accumulatedTranscript.trim().isNotEmpty ||
        _liveTranscript.trim().isNotEmpty;
    _stopListeningInternal(
      finalizeSearch: hasWords,
      errorMessage: hasWords
          ? null
          : 'Aucun son clair capté en mode Rapide ($msg). Essayez Whisper Coran IA (idéal pour haut-parleur, TV ou iPhone).',
    );
  }

  void _handleSttStatus(String status) {
    if (!mounted || !_isListening || _hasOpenedMatchForSession) return;
    if (status == 'done' || status == 'notListening') {
      if (_isAutoMode) {
        _scheduleAutoRestart();
        return;
      }
      // If we already have a solid match when STT stops, open it immediately!
      if (_liveCandidates.isNotEmpty && _liveCandidates.first.confidence >= 0.56) {
        _lockAndOpenMatch(_liveCandidates);
        return;
      }
      // Otherwise, if still inside our 15s listening window, seamlessly continue listening
      // instead of abruptly giving up on a short breath pause!
      final stillInWindow = _sttSessionDeadline != null &&
          DateTime.now().isBefore(_sttSessionDeadline!);
      if (stillInWindow && _sttRetryCount < 3) {
        _sttRetryCount++;
        _scheduleSttContinue(delayMs: 240);
      } else {
        _stopListeningInternal(finalizeSearch: true);
      }
    }
  }

  void _scheduleSttContinue({int delayMs = 250}) {
    _autoRestartTimer?.cancel();
    _autoRestartTimer = Timer(Duration(milliseconds: delayMs), () {
      if (mounted && _isListening && !_hasOpenedMatchForSession) {
        _beginSttCycle();
      }
    });
  }

  Future<void> _beginSttCycle() async {
    _sessionStartTime ??= DateTime.now();

    try {
      await _speech.listen(
        localeId: _selectedArabicLocale,
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(seconds: 5),
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
        ),
        onSoundLevelChange: (level) {
          if (!mounted || !_isListening) return;
          final normalized = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
          if (normalized > _sessionPeakLevel) _sessionPeakLevel = normalized;
          _sessionSoundLevels.add(normalized);
          if (_sessionSoundLevels.length > 200) _sessionSoundLevels.removeAt(0);
          setState(() => _soundLevel = normalized);
        },
        onResult: (result) {
          if (!mounted || (!_isAutoMode && _hasOpenedMatchForSession)) return;
          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;

          // Combine accumulated phrase from earlier brief pauses + current segment
          final combinedQuery = _accumulatedTranscript.isEmpty
              ? words
              : '$_accumulatedTranscript $words';
          if (result.finalResult) {
            _accumulatedTranscript = combinedQuery;
          }

          final directMatches = _repo.engine.search(words, maxResults: 5);
          final combinedMatches = _accumulatedTranscript.isNotEmpty
              ? _repo.engine.search(combinedQuery, maxResults: 5)
              : directMatches;
          final rawMatches = (combinedMatches.isNotEmpty &&
                  (directMatches.isEmpty ||
                      combinedMatches.first.confidence >=
                          directMatches.first.confidence))
              ? combinedMatches
              : directMatches;

          final displayTranscript = combinedQuery;
          final wordCount = displayTranscript.split(RegExp(r'\s+')).length;
          final elapsed =
              DateTime.now().difference(_sessionStartTime ?? DateTime.now());
          final reciterPred = ReciterFingerprintService.analyzeTelemetry(
            soundLevels: _sessionSoundLevels,
            elapsed: elapsed,
            wordCount: wordCount,
          );

          final enriched = rawMatches
              .map((m) => m.copyWith(
                    source: _isAutoMode
                        ? DetectionSource.autoSami3a
                        : DetectionSource.nativeSpeech,
                    reciterPrediction: reciterPred,
                  ))
              .toList();

          setState(() {
            _liveTranscript = displayTranscript;
            if (enriched.isNotEmpty) {
              _liveCandidates = enriched;
            }
          });

          if (enriched.isEmpty) return;

          final top = enriched.first;
          final secondConf = enriched.length > 1 ? enriched[1].confidence : 0.0;
          final isClearWinner =
              (top.confidence - secondConf) >= 0.08 || top.confidence >= 0.90;

          if (_isAutoMode) {
            if (top.confidence >= 0.78 &&
                wordCount >= 3 &&
                top.primaryAyah.globalNumber != _lastAutoGlobalAyah) {
              _lastAutoGlobalAyah = top.primaryAyah.globalNumber;
              HapticFeedback.lightImpact();
              _repo.addHistory(top);
              setState(() {
                _autoSessionFeed.insert(0, top);
                if (_autoSessionFeed.length > 15) _autoSessionFeed.removeLast();
              });
            }
            if (result.finalResult) {
              _accumulatedTranscript = '';
              _scheduleAutoRestart();
            }
            return;
          }

          if ((top.confidence >= 0.84 && wordCount >= 3 && isClearWinner) ||
              (result.finalResult && top.confidence >= 0.56)) {
            _lockAndOpenMatch(enriched);
            return;
          }
        },
      );
    } catch (_) {
      if (mounted && _isListening) {
        _stopListeningInternal(
          finalizeSearch: _liveCandidates.isNotEmpty,
          errorMessage: _liveCandidates.isEmpty
              ? 'Micro indisponible en mode Rapide. Essayez Whisper Coran IA ci-dessous.'
              : null,
        );
      }
    }
  }

  void _scheduleAutoRestart() {
    _autoRestartTimer?.cancel();
    if (!_isAutoMode || !mounted) return;
    _autoRestartTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted && _isAutoMode && _isListening) {
        _beginSttCycle();
      }
    });
  }

  void _stopListeningInternal({bool finalizeSearch = false, String? errorMessage}) {
    _hintTimer?.cancel();
    _autoRestartTimer?.cancel();
    _rippleController.stop();
    _rippleController.reset();
    _speech.stop();

    if (!mounted) return;

    if (finalizeSearch &&
        !_isAutoMode &&
        !_hasOpenedMatchForSession &&
        _liveCandidates.isNotEmpty &&
        _liveCandidates.first.confidence >= 0.48) {
      _lockAndOpenMatch(_liveCandidates);
      return;
    }

    setState(() {
      _isListening = false;
      _isAutoMode = false;
      _soundLevel = 0.0;
      if (errorMessage != null) {
        _statusError = errorMessage;
      } else if (finalizeSearch && !_hasOpenedMatchForSession) {
        _notFoundState = true;
      }
    });
  }

  // =========================================================================
  // WHISPER CORAN IA RECORDING & AUDIO CLIP IMPORT
  // =========================================================================
  Future<void> _startWhisperRecording() async {
    if (!_repo.isWhisperConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configurez d\'abord votre moteur Whisper Coran IA dans les réglages.'),
        ),
      );
      _openAiSettingsSheet();
      return;
    }

    HapticFeedback.mediumImpact();
    _sessionSoundLevels.clear();
    _sessionStartTime = DateTime.now();
    _sessionPeakLevel = 0.0;

    setState(() {
      _isWhisperRecording = true;
      _whisperSecondsLeft = 9;
      _notFoundState = false;
      _statusError = null;
      _liveTranscript = '';
      _liveCandidates = [];
      _hasOpenedMatchForSession = false;
    });
    _rippleController.repeat();

    // On Web (especially iOS Safari PWA!), capture raw 16 kHz PCM via Web Audio API with
    // noiseSuppression: false & echoCancellation: false so melodic Quran recitation from
    // speakers/TV/mosque is NEVER muted and MediaRecorder Opus incompatibility never hits!
    if (kIsWeb && _rawWebRecorder.isSupported) {
      _usingRawWebRecorder = true;
      try {
        await _rawWebRecorder.start(
          onLevel: (norm) {
            if (!mounted || !_isWhisperRecording) return;
            if (norm > _sessionPeakLevel) _sessionPeakLevel = norm;
            _sessionSoundLevels.add(norm);
            if (_sessionSoundLevels.length > 200) _sessionSoundLevels.removeAt(0);
            setState(() => _soundLevel = norm);
          },
        );
      } catch (e) {
        _cancelWhisperRecording(
          error:
              'Accès au micro refusé ou indisponible. Vérifiez les réglages Safari / iOS du microphone.',
        );
        return;
      }
    } else {
      _usingRawWebRecorder = false;
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        _cancelWhisperRecording(
          error: 'Permission micro requise pour enregistrer en mode Whisper IA.',
        );
        return;
      }
      const config = RecordConfig(
        encoder: AudioEncoder.aacLc,
        sampleRate: 16000,
        numChannels: 1,
      );
      try {
        await _recorder.start(config, path: '/tmp/sami3a_clip.m4a');
      } catch (e) {
        _cancelWhisperRecording(error: 'Impossible de démarrer l\'enregistrement : $e');
        return;
      }

      _ampSub?.cancel();
      _ampSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen((amp) {
        if (!mounted || !_isWhisperRecording) return;
        final norm = ((amp.current + 50.0) / 50.0).clamp(0.0, 1.0);
        if (norm > _sessionPeakLevel) _sessionPeakLevel = norm;
        _sessionSoundLevels.add(norm);
        setState(() => _soundLevel = norm);
      });
    }

    _whisperCountdownTimer?.cancel();
    _whisperCountdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !_isWhisperRecording) {
        t.cancel();
        return;
      }
      if (_whisperSecondsLeft <= 1) {
        t.cancel();
        _finishWhisperRecordingAndAnalyze();
      } else {
        setState(() => _whisperSecondsLeft--);
      }
    });
  }

  Future<void> _finishWhisperRecordingAndAnalyze() async {
    _whisperCountdownTimer?.cancel();
    _ampSub?.cancel();

    final elapsed = DateTime.now().difference(_sessionStartTime ?? DateTime.now());

    if (_usingRawWebRecorder) {
      final result = await _rawWebRecorder.stop();
      if (!mounted) return;
      if (result == null || !result.heardAudio) {
        _cancelWhisperRecording(
          error:
              'Silence détecté dans le micro. Vérifiez que le son est audible et réessayez (approchez le téléphone de la source).',
        );
        return;
      }

      setState(() {
        _isWhisperRecording = false;
        _isAnalyzingAudio = true;
        _soundLevel = 0.0;
      });

      try {
        await _processAudioBytesWithWhisper(
          bytes: result.wavBytes,
          predecodedPcm16k: result.pcm16k,
          filename: 'sami3a_rec.wav',
          elapsed: elapsed,
        );
      } catch (e) {
        _cancelWhisperRecording(error: e.toString().replaceFirst('Exception: ', ''));
      }
      return;
    }

    final path = await _recorder.stop();
    if (!mounted) return;

    if (path == null || path.isEmpty) {
      _cancelWhisperRecording(error: 'Aucun audio capturé. Réessayez.');
      return;
    }

    setState(() {
      _isWhisperRecording = false;
      _isAnalyzingAudio = true;
      _soundLevel = 0.0;
    });

    try {
      Uint8List bytes;
      if (kIsWeb) {
        final resp = await http.get(Uri.parse(path));
        bytes = resp.bodyBytes;
      } else {
        bytes = await XFile(path).readAsBytes();
      }
      final filename = kIsWeb ? 'sami3a_rec.webm' : 'sami3a_rec.m4a';
      await _processAudioBytesWithWhisper(
        bytes: bytes,
        filename: filename,
        elapsed: elapsed,
      );
    } catch (e) {
      _cancelWhisperRecording(error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _cancelWhisperRecording({String? error}) {
    _whisperCountdownTimer?.cancel();
    _ampSub?.cancel();
    _rippleController.stop();
    _rippleController.reset();
    _rawWebRecorder.cancel();
    if (!_usingRawWebRecorder) {
      _recorder.stop();
    }
    if (!mounted) return;
    setState(() {
      _isWhisperRecording = false;
      _isAnalyzingAudio = false;
      _soundLevel = 0.0;
      if (error != null) _statusError = error;
    });
  }

  Future<void> _pickAndAnalyzeAudioFile() async {
    if (!_repo.isWhisperConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configurez Whisper IA dans les réglages pour analyser un fichier audio.'),
        ),
      );
      _openAiSettingsSheet();
      return;
    }

    final file = await FilePicker.pickFile(
      type: FileType.audio,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return;

    setState(() {
      _isAnalyzingAudio = true;
      _statusError = null;
      _notFoundState = false;
      _hasOpenedMatchForSession = false;
    });
    _rippleController.repeat();

    try {
      await _processAudioBytesWithWhisper(
        bytes: bytes,
        filename: file.name,
        elapsed: const Duration(seconds: 7),
      );
    } catch (e) {
      _cancelWhisperRecording(error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _processAudioBytesWithWhisper({
    required Uint8List bytes,
    Float32List? predecodedPcm16k,
    required String filename,
    required Duration elapsed,
  }) async {
    setState(() {
      _whisperProgress = 0.05;
      _whisperStatusText = _repo.whisperProvider == WhisperProvider.onDeviceTarteel
          ? 'Préparation Whisper Coran IA intégré…'
          : 'Envoi vers Whisper Coran IA…';
    });

    final whisperRes = await QuranWhisperService.transcribeAudio(
      audioBytes: bytes,
      predecodedPcm16k: predecodedPcm16k,
      filename: filename,
      provider: _repo.whisperProvider,
      apiKey: _repo.whisperApiKey,
      customServerUrl: _repo.customWhisperUrl,
      applyNoiseFilter: _applyAmbientNoiseFilter,
      onProgress: (pct, status) {
        if (!mounted) return;
        setState(() {
          _whisperProgress = pct;
          _whisperStatusText = status;
        });
      },
    );

    final matches = _repo.engine.search(whisperRes.transcript, maxResults: 5);
    if (!mounted) return;

    // Optional remote reciter ML classifier, else server reciter hint, else local acoustic analysis
    ReciterPrediction? reciterPred;
    if (_repo.reciterApiUrl.isNotEmpty) {
      reciterPred = await ReciterFingerprintService.classifyViaRemoteApi(
        endpointUrl: _repo.reciterApiUrl,
        audioBytes: bytes,
        filename: filename,
        apiKey: _repo.whisperApiKey,
      );
    }
    if (reciterPred == null && whisperRes.serverReciterKey != null) {
      final info = ReciterFingerprintService.byKey(whisperRes.serverReciterKey!);
      if (info != null) {
        final conf = whisperRes.serverReciterConfidence ?? 0.86;
        reciterPred = ReciterPrediction(
          topMatch: ReciterCandidate(reciter: info, probability: conf),
          alternatives: ReciterFingerprintService.catalog
              .where((r) => r.key != info.key)
              .take(2)
              .map((r) => ReciterCandidate(reciter: r, probability: (1 - conf) / 2))
              .toList(),
          wordsPerMinute: info.typicalWpm.round(),
          tempoLabel: info.style,
          engineLabel: whisperRes.providerLabel,
          isRemoteModel: true,
        );
      }
    }
    reciterPred ??= ReciterFingerprintService.analyzeTelemetry(
      soundLevels: _sessionSoundLevels,
      elapsed: elapsed,
      wordCount: whisperRes.transcript.split(RegExp(r'\s+')).length,
      audioBytes: bytes,
    );

    _rippleController.stop();
    _rippleController.reset();
    setState(() {
      _isAnalyzingAudio = false;
      _liveTranscript = whisperRes.transcript;
    });

    if (matches.isEmpty) {
      setState(() => _notFoundState = true);
      return;
    }

    final enriched = matches
        .map((m) => m.copyWith(
              source: DetectionSource.whisperQuranAi,
              reciterPrediction: reciterPred,
            ))
        .toList();
    _lockAndOpenMatch(enriched);
  }

  void _lockAndOpenMatch(List<DetectionMatch> matches) {
    if (_hasOpenedMatchForSession || matches.isEmpty) return;
    _hasOpenedMatchForSession = true;
    _hintTimer?.cancel();
    _autoRestartTimer?.cancel();
    _rippleController.stop();
    _rippleController.reset();
    _speech.stop();
    HapticFeedback.heavyImpact();

    _repo.addHistory(matches.first);

    setState(() {
      _isListening = false;
      _isAutoMode = false;
      _isWhisperRecording = false;
      _isAnalyzingAudio = false;
      _soundLevel = 0.0;
      _notFoundState = false;
    });

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => MatchResultScreen(
          matches: matches,
          onScanAgain: () => _startListening(),
        ),
        transitionsBuilder: (_, animation, _, child) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.14),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
      ),
    );
  }

  void _onOrbTap() {
    if (_isAnalyzingAudio) return;
    if (_isWhisperRecording) {
      _finishWhisperRecordingAndAnalyze();
      return;
    }
    if (_isListening) {
      _stopListeningInternal(finalizeSearch: !_isAutoMode && _liveCandidates.isNotEmpty);
      return;
    }
    _startListening(autoMode: false);
  }

  void _onOrbLongPress() {
    if (_isWhisperRecording || _isAnalyzingAudio) return;
    HapticFeedback.heavyImpact();
    if (_isListening && _isAutoMode) {
      _stopListeningInternal(finalizeSearch: false);
    } else {
      _startListening(autoMode: true);
    }
  }

  // =========================================================================
  // MODALS: TEXT SEARCH · HISTORY · AI WHISPER & RECITER SETTINGS
  // =========================================================================
  void _openTextSearchModal() {
    final controller = TextEditingController();
    List<DetectionMatch> modalMatches = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            void runQuery(String q) {
              setModalState(() {
                modalMatches = _repo.engine
                    .search(q, maxResults: 5)
                    .map((m) => m.copyWith(source: DetectionSource.textSearch))
                    .toList();
              });
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Recherche rapide par mots',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Recherche 100 % hors-ligne dans les 6 236 versets (tolère les fautes).',
                    style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    textDirection: TextDirection.rtl,
                    autofocus: true,
                    onChanged: runQuery,
                    style: Sami3aTypography.quran(fontSize: 20, height: 1.4),
                    decoration: InputDecoration(
                      hintText: 'مثال: قل هو الله أحد…',
                      hintStyle: const TextStyle(color: Colors.white38),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Sami3aColors.shazamBlueBright,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.07),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (controller.text.isEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final sample in const [
                          'قل هو الله أحد',
                          'اهدنا الصراط المستقيم',
                          'الله لا إله إلا هو الحي القيوم',
                          'إنا أعطيناك الكوثر',
                        ])
                          ActionChip(
                            backgroundColor: Colors.white.withValues(alpha: 0.07),
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
                            label: Text(
                              sample,
                              style: Sami3aTypography.quran(fontSize: 15, height: 1.3),
                            ),
                            onPressed: () {
                              controller.text = sample;
                              runQuery(sample);
                            },
                          ),
                      ],
                    ),
                  if (modalMatches.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: modalMatches.length,
                        itemBuilder: (_, i) {
                          final m = modalMatches[i];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                            leading: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: Sami3aColors.shazamBlue.withValues(alpha: 0.22),
                              ),
                              child: Text(
                                '${m.confidencePercent}%',
                                style: const TextStyle(
                                  color: Sami3aColors.shazamBlueBright,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            title: Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                m.primaryAyah.textUthmani,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.rtl,
                                style: Sami3aTypography.quran(fontSize: 18, height: 1.7),
                              ),
                            ),
                            subtitle: Text(
                              m.referenceLabel,
                              style: const TextStyle(
                                color: Sami3aColors.goldSoft,
                                fontSize: 12,
                              ),
                            ),
                            onTap: () {
                              Navigator.pop(ctx);
                              _hasOpenedMatchForSession = false;
                              _lockAndOpenMatch(modalMatches.sublist(i));
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openAiSettingsSheet() {
    var mode = _repo.detectionMode;
    var provider = _repo.whisperProvider;
    final apiKeyCtrl = TextEditingController(text: _repo.whisperApiKey);
    final customUrlCtrl = TextEditingController(text: _repo.customWhisperUrl);
    final reciterUrlCtrl = TextEditingController(text: _repo.reciterApiUrl);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Moteur IA & Récitateur',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Basculez entre la détection rapide native et Whisper spécialisé Coran (idéal pour Tajwid & haut-parleurs).',
                      style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 16),
                    const Text('MODE DE DÉTECTION',
                        style: TextStyle(
                            color: Sami3aColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Rapide (Natif)'),
                            selected: mode == DetectionMode.hybridNative,
                            onSelected: (_) =>
                                setModalState(() => mode = DetectionMode.hybridNative),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Whisper Coran IA'),
                            selected: mode == DetectionMode.whisperQuranAi,
                            onSelected: (_) =>
                                setModalState(() => mode = DetectionMode.whisperQuranAi),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('FOURNISSEUR WHISPER CORAN',
                        style: TextStyle(
                            color: Sami3aColors.shazamCyan,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: const Text('Intégré (0 clé · Sur appareil)'),
                          selected: provider == WhisperProvider.onDeviceTarteel,
                          onSelected: (_) => setModalState(
                              () => provider = WhisperProvider.onDeviceTarteel),
                        ),
                        ChoiceChip(
                          label: const Text('Tarteel Coran (HF)'),
                          selected: provider == WhisperProvider.huggingfaceTarteel,
                          onSelected: (_) => setModalState(
                              () => provider = WhisperProvider.huggingfaceTarteel),
                        ),
                        ChoiceChip(
                          label: const Text('OpenAI Whisper'),
                          selected: provider == WhisperProvider.openaiWhisper,
                          onSelected: (_) =>
                              setModalState(() => provider = WhisperProvider.openaiWhisper),
                        ),
                        ChoiceChip(
                          label: const Text('Serveur Custom'),
                          selected: provider == WhisperProvider.customServer,
                          onSelected: (_) =>
                              setModalState(() => provider = WhisperProvider.customServer),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (provider == WhisperProvider.onDeviceTarteel)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: Sami3aColors.emerald.withValues(alpha: 0.14),
                          border: Border.all(
                            color: Sami3aColors.emerald.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Text(
                          'Prêt à l\'emploi sans clé API ! Télécharge le modèle Tarteel Whisper Coran quantifié une seule fois dans le navigateur, puis fonctionne localement (micro & fichiers audio).',
                          style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4),
                        ),
                      ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Filtre bruit ambiant (Mosquée / Voiture / TV)',
                        style: TextStyle(color: Colors.white, fontSize: 13.5),
                      ),
                      subtitle: const Text(
                        'Filtre passe-bande vocal 120 Hz – 3,8 kHz + normalisation',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                      value: _applyAmbientNoiseFilter,
                      activeThumbColor: Sami3aColors.emerald,
                      onChanged: (v) {
                        setState(() => _applyAmbientNoiseFilter = v);
                        setModalState(() {});
                      },
                    ),
                    if (provider != WhisperProvider.onDeviceTarteel) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: apiKeyCtrl,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: provider == WhisperProvider.huggingfaceTarteel
                              ? 'Token Hugging Face (hf_...)'
                              : provider == WhisperProvider.openaiWhisper
                                  ? 'Clé API OpenAI (sk-...)'
                                  : 'Bearer Token (optionnel)',
                          labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.06),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                    if (provider == WhisperProvider.customServer) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customUrlCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'URL serveur Whisper (POST /transcribe)',
                          hintText: 'https://mon-serveur.com/transcribe',
                          labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.06),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: reciterUrlCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'URL classifieur Récitateur ML (optionnel)',
                        hintText: 'Sinon, profil acoustique local utilisé',
                        labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: () async {
                        await _repo.updateAiConfig(
                          detectionMode: mode,
                          whisperProvider: provider,
                          apiKey: apiKeyCtrl.text,
                          customWhisperUrl: customUrlCtrl.text,
                          reciterApiUrl: reciterUrlCtrl.text,
                        );
                        if (!mounted) return;
                        if (ctx.mounted) Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Paramètres IA enregistrés localement')),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Enregistrer',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        bool favoritesOnly = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final items = favoritesOnly
                ? _repo.history.where((h) => h.isFavorite).toList()
                : _repo.history;

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              builder: (_, scrollCtrl) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                      child: Row(
                        children: [
                          const Text(
                            'Mes Sami3a',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          ChoiceChip(
                            label: const Text('Tous'),
                            selected: !favoritesOnly,
                            onSelected: (_) => setSheetState(() => favoritesOnly = false),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Favoris'),
                            selected: favoritesOnly,
                            onSelected: (_) => setSheetState(() => favoritesOnly = true),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: items.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.history_rounded,
                                      size: 48, color: Colors.white24),
                                  const SizedBox(height: 10),
                                  Text(
                                    favoritesOnly
                                        ? 'Aucun verset en favori pour le moment'
                                        : 'Vos versets identifiés sont sauvegardés ici',
                                    style: const TextStyle(color: Colors.white54),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              controller: scrollCtrl,
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: items.length,
                              itemBuilder: (_, i) {
                                final item = items[i];
                                final m = item.match;
                                return GlassCard(
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => MatchResultScreen(
                                          matches: [m],
                                          onScanAgain: () => _startListening(),
                                        ),
                                      ),
                                    );
                                  },
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          gradient: const LinearGradient(
                                            colors: [
                                              Sami3aColors.shazamBlue,
                                              Sami3aColors.shazamBlueDeep,
                                            ],
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${m.primaryAyah.surahNumber}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              m.referenceLabel,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              m.primaryAyah.textUthmani,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textDirection: TextDirection.rtl,
                                              style: Sami3aTypography.quran(
                                                fontSize: 17,
                                                color: Sami3aColors.goldSoft,
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          item.isFavorite
                                              ? Icons.bookmark_rounded
                                              : Icons.bookmark_border_rounded,
                                          color: item.isFavorite
                                              ? Sami3aColors.gold
                                              : Colors.white38,
                                        ),
                                        onPressed: () {
                                          _repo.toggleFavorite(m.primaryAyah.globalNumber);
                                          setSheetState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lastHistory = _repo.history.isNotEmpty ? _repo.history.first : null;
    final isActive = _isListening || _isWhisperRecording || _isAnalyzingAudio;

    final bgColors = _isAutoMode
        ? const [Color(0xFF008F7A), Color(0xFF004B66), Sami3aColors.bgDeep]
        : (isActive
            ? const [Color(0xFF0077FF), Color(0xFF003B99), Sami3aColors.bgDeep]
            : const [Color(0xFF082D6B), Color(0xFF061533), Sami3aColors.bgDeep]);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.08),
          radius: isActive ? 1.25 : 1.05,
          colors: bgColors,
          stops: const [0.0, 0.52, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: AudioPlayerController.instance,
          builder: (context, _) {
            final hasMini = AudioPlayerController.instance.hasTrack;
            final bottomInset = hasMini ? 210.0 : 102.0;

            return LayoutBuilder(
              builder: (context, constraints) {
                final usableHeight = constraints.maxHeight - bottomInset;
                final compact = usableHeight < 540;
                final orbStageSize = compact ? 216.0 : 254.0;
                final orbBtnSize = compact ? 150.0 : 172.0;
                final emblemSize = compact ? 100.0 : 114.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(18, 6, 18, bottomInset),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: max(0.0, usableHeight - 6),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Shazam Top Bar: Historique (left) · Status Pill (center) · Réglages IA & Texte (right)
                            Row(
                              children: [
                                _TopIconButton(
                                  icon: Icons.library_music_rounded,
                                  label: 'Historique',
                                  badgeCount: _repo.history.length,
                                  onTap: _openHistorySheet,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: _buildEngineStatusPill(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _TopIconButton(
                                  icon: Icons.tune_rounded,
                                  label: 'IA',
                                  accentDot: _repo.detectionMode == DetectionMode.whisperQuranAi,
                                  onTap: _openAiSettingsSheet,
                                ),
                                const SizedBox(width: 6),
                                _TopIconButton(
                                  icon: Icons.search_rounded,
                                  label: 'Texte',
                                  onTap: _openTextSearchModal,
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // Mode Selector Strip: Rapide | Whisper IA | Auto-Sami3a
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _ModeChip(
                                  icon: Icons.bolt_rounded,
                                  label: 'Rapide',
                                  selected: !_isAutoMode &&
                                      _repo.detectionMode == DetectionMode.hybridNative,
                                  onTap: () {
                                    if (_isAutoMode) {
                                      _stopListeningInternal(finalizeSearch: false);
                                    }
                                    _repo.updateAiConfig(
                                        detectionMode: DetectionMode.hybridNative);
                                  },
                                ),
                                const SizedBox(width: 6),
                                _ModeChip(
                                  icon: Icons.psychology_rounded,
                                  label: 'Whisper IA',
                                  selected: !_isAutoMode &&
                                      _repo.detectionMode == DetectionMode.whisperQuranAi,
                                  onTap: () {
                                    if (_isAutoMode) {
                                      _stopListeningInternal(finalizeSearch: false);
                                    }
                                    _repo.updateAiConfig(
                                        detectionMode: DetectionMode.whisperQuranAi);
                                  },
                                ),
                                const SizedBox(width: 6),
                                _ModeChip(
                                  icon: Icons.all_inclusive_rounded,
                                  label: 'Auto',
                                  selected: _isAutoMode,
                                  activeColor: Sami3aColors.emerald,
                                  onTap: _onOrbLongPress,
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Center Hero Headline + Iconic Shazam Orb
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: compact ? 8 : 14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                child: Column(
                                  key: ValueKey(
                                      '${_isListening}_${_isAutoMode}_${_isWhisperRecording}_${_isAnalyzingAudio}_$_hintIndex'),
                                  children: [
                                    Text(
                                      _isAnalyzingAudio
                                          ? 'Analyse Whisper Coran…'
                                          : _isWhisperRecording
                                              ? 'Capture audio (${_whisperSecondsLeft}s)…'
                                              : _isAutoMode
                                                  ? 'Auto-Sami3a actif'
                                                  : _isListening
                                                      ? _listeningHints[_hintIndex]
                                                      : 'Toucher pour Sami3a',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: compact ? 20.5 : 23,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _isAnalyzingAudio
                                          ? (_whisperStatusText.isNotEmpty
                                              ? _whisperStatusText
                                              : 'Analyse Whisper Coran IA en cours…')
                                          : _isAutoMode
                                              ? 'Écoute continue · chaque verset détecté est enregistré'
                                              : _isWhisperRecording
                                                  ? (_sessionPeakLevel > 0.06
                                                      ? 'Signal audio capté ✓ · Touchez l\'orbe pour analyser'
                                                      : 'Approchez le micro du son… Touchez pour envoyer')
                                                  : _isListening
                                                      ? 'Récitez ou faites écouter un verset du Coran'
                                                      : (_repo.detectionMode ==
                                                              DetectionMode.whisperQuranAi
                                                          ? 'Whisper Coran IA prêt · Audio brut (TV / Mosquée / Voix)'
                                                          : 'Appui long pour Auto-Sami3a · 100 % hors-ligne'),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: _isWhisperRecording && _sessionPeakLevel > 0.06
                                            ? Sami3aColors.emerald
                                            : Colors.white.withValues(alpha: 0.68),
                                        fontSize: 12.5,
                                        fontWeight:
                                            _isWhisperRecording && _sessionPeakLevel > 0.06
                                                ? FontWeight.w700
                                                : FontWeight.w400,
                                      ),
                                    ),
                                    if (_isAnalyzingAudio) ...[
                                      const SizedBox(height: 10),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 36),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value:
                                                _whisperProgress > 0.05 ? _whisperProgress : null,
                                            minHeight: 5,
                                            backgroundColor: Colors.white12,
                                            color: Sami3aColors.shazamCyan,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              SizedBox(height: compact ? 10 : 18),

                              // THE ICONIC SHAZAM HERO ORB + AUDIO-REACTIVE RIPPLES
                              SizedBox(
                                width: orbStageSize,
                                height: orbStageSize,
                                child: RepaintBoundary(
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      if (isActive)
                                        AnimatedBuilder(
                                          animation: _rippleController,
                                          builder: (_, _) {
                                            final ringColor = _isAutoMode
                                                ? Sami3aColors.emerald
                                                : Sami3aColors.shazamCyan;
                                            return Stack(
                                              alignment: Alignment.center,
                                              children: List.generate(4, (i) {
                                                final t =
                                                    (_rippleController.value + i * 0.25) % 1.0;
                                                final levelBoost = _soundLevel * 32.0;
                                                final size = (orbBtnSize - 6) +
                                                    (t * ((orbStageSize - orbBtnSize) +
                                                        levelBoost));
                                                final opacity = ((1.0 - t) *
                                                        (0.42 + _soundLevel * 0.3))
                                                    .clamp(0.0, 0.75);
                                                return Container(
                                                  width: size.clamp(orbBtnSize, orbStageSize),
                                                  height: size.clamp(orbBtnSize, orbStageSize),
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: ringColor.withValues(
                                                          alpha: opacity * 0.9),
                                                      width: 2.0,
                                                    ),
                                                    color: ringColor.withValues(
                                                        alpha: opacity * 0.2),
                                                  ),
                                                );
                                              }),
                                            );
                                          },
                                        )
                                      else
                                        AnimatedBuilder(
                                          animation: _breathController,
                                          builder: (_, _) {
                                            final v = Curves.easeInOut
                                                .transform(_breathController.value);
                                            final halo = (orbBtnSize + 20) + v * 16;
                                            return Container(
                                              width: halo,
                                              height: halo,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Sami3aColors.shazamBlue
                                                    .withValues(alpha: 0.12 + v * 0.08),
                                              ),
                                            );
                                          },
                                        ),

                                      AnimatedBuilder(
                                        animation: Listenable.merge(
                                            [_breathController, _rippleController]),
                                        builder: (_, _) {
                                          final breath = Curves.easeInOut
                                              .transform(_breathController.value);
                                          final baseScale = isActive
                                              ? 1.0 +
                                                  (_soundLevel * 0.08) +
                                                  (sin(_rippleController.value * 2 * pi) * 0.02)
                                              : 1.0 + (breath * 0.045);
                                          final scale =
                                              _isOrbPressed ? baseScale * 0.93 : baseScale;

                                          final orbColors = _isAutoMode
                                              ? const [
                                                  Color(0xFF28E0A8),
                                                  Color(0xFF009E7A),
                                                  Color(0xFF005C53),
                                                ]
                                              : const [
                                                  Color(0xFF28B5FF),
                                                  Sami3aColors.shazamBlue,
                                                  Color(0xFF0052D4),
                                                ];

                                          return Transform.scale(
                                            scale: scale,
                                            child: GestureDetector(
                                              onTapDown: (_) =>
                                                  setState(() => _isOrbPressed = true),
                                              onTapUp: (_) =>
                                                  setState(() => _isOrbPressed = false),
                                              onTapCancel: () =>
                                                  setState(() => _isOrbPressed = false),
                                              onTap: _onOrbTap,
                                              onLongPress: _onOrbLongPress,
                                              child: Container(
                                                width: orbBtnSize,
                                                height: orbBtnSize,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topLeft,
                                                    end: Alignment.bottomRight,
                                                    colors: orbColors,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: (_isAutoMode
                                                              ? Sami3aColors.emerald
                                                              : (isActive
                                                                  ? Sami3aColors.shazamCyan
                                                                  : Sami3aColors.shazamBlue))
                                                          .withValues(
                                                              alpha: isActive ? 0.6 : 0.45),
                                                      blurRadius: isActive ? 40 : 28,
                                                      spreadRadius: isActive ? 4 : 2,
                                                    ),
                                                  ],
                                                  border: Border.all(
                                                    color: Colors.white.withValues(alpha: 0.35),
                                                    width: 2,
                                                  ),
                                                ),
                                                child: Center(
                                                  child: _isAnalyzingAudio
                                                      ? const SizedBox(
                                                          width: 46,
                                                          height: 46,
                                                          child: CircularProgressIndicator(
                                                            color: Colors.white,
                                                            strokeWidth: 3.5,
                                                          ),
                                                        )
                                                      : SizedBox(
                                                          width: emblemSize,
                                                          height: emblemSize,
                                                          child: CustomPaint(
                                                            painter: Sami3aEmblemPainter(
                                                              color: Colors.white,
                                                              progress: isActive
                                                                  ? _rippleController.value
                                                                  : _breathController.value,
                                                            ),
                                                          ),
                                                        ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          child: _buildBottomPanel(lastHistory),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildEngineStatusPill() {
    Color dotColor;
    String label;
    if (_repo.isLoadingFullQuran) {
      dotColor = Sami3aColors.gold;
      label = 'Indexation…';
    } else if (_repo.isFullQuranReady) {
      dotColor = Sami3aColors.emerald;
      label = _repo.isOfflineBundleActive
          ? '6 236 versets · Hors-ligne'
          : '${_repo.engine.indexedAyahCount} versets prêts';
    } else {
      dotColor = Colors.orangeAccent;
      label = 'Essentiels prêts';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
              boxShadow: [BoxShadow(color: dotColor.withValues(alpha: 0.7), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(RecognitionHistoryItem? lastHistory) {
    if (_isListening || _isWhisperRecording) {
      final topCandidate = _liveCandidates.isNotEmpty ? _liveCandidates.first : null;
      return Column(
        key: const ValueKey('listening_panel'),
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _rippleController,
            builder: (_, _) => AudioEqualizerBars(
              level: _soundLevel,
              active: true,
              phase: _rippleController.value,
              color: _isAutoMode ? Sami3aColors.emerald : Sami3aColors.shazamCyan,
            ),
          ),
          const SizedBox(height: 10),
          if (_isAutoMode && _autoSessionFeed.isNotEmpty)
            GlassCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              isHighlighted: true,
              highlightColor: Sami3aColors.emerald,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchResultScreen(matches: [_autoSessionFeed.first]),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Sami3aColors.emerald, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Détecté (${_autoSessionFeed.length}) : ${_autoSessionFeed.first.referenceLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white54, size: 18),
                ],
              ),
            )
          else if (_liveTranscript.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white.withValues(alpha: 0.09),
              ),
              child: Text(
                '« $_liveTranscript »',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: Sami3aTypography.quran(fontSize: 18, height: 1.4),
              ),
            ),
          if (!_isAutoMode && topCandidate != null && topCandidate.confidence >= 0.50) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _lockAndOpenMatch(_liveCandidates),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Sami3aColors.emerald.withValues(alpha: 0.18),
                  border: Border.all(color: Sami3aColors.emerald.withValues(alpha: 0.55)),
                ),
                child: Text(
                  '${topCandidate.referenceLabel} (${topCandidate.confidencePercent}%) · Voir',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => _isWhisperRecording
                ? _cancelWhisperRecording()
                : _stopListeningInternal(finalizeSearch: false),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white70,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            ),
            icon: const Icon(Icons.close_rounded, size: 17),
            label: Text(_isAutoMode ? 'Arrêter Auto-Sami3a' : 'Annuler'),
          ),
        ],
      );
    }

    if (_statusError != null || _notFoundState) {
      return GlassCard(
        key: const ValueKey('not_found_panel'),
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _statusError ?? 'Aucun verset reconnu cette fois',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _startListening(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Sami3aColors.shazamBlue,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.mic_rounded, size: 16),
                  label: const Text('Réessayer'),
                ),
                if (_repo.detectionMode != DetectionMode.whisperQuranAi)
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _repo.updateAiConfig(
                        detectionMode: DetectionMode.whisperQuranAi,
                      );
                      if (mounted) _startListening();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Sami3aColors.emerald,
                      foregroundColor: Colors.black,
                    ),
                    icon: const Icon(Icons.psychology_rounded, size: 16),
                    label: const Text('Mode Whisper IA'),
                  ),
                OutlinedButton.icon(
                  onPressed: _openTextSearchModal,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
                  ),
                  icon: const Icon(Icons.search_rounded, size: 16),
                  label: const Text('Par texte'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      key: const ValueKey('idle_panel'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (lastHistory != null)
          GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MatchResultScreen(
                  matches: [lastHistory.match],
                  onScanAgain: () => _startListening(),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    color: Sami3aColors.shazamBlue.withValues(alpha: 0.24),
                  ),
                  child: const Icon(Icons.history_rounded,
                      color: Sami3aColors.shazamBlueBright, size: 19),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DERNIER SAMI3A',
                        style: TextStyle(
                          color: Sami3aColors.shazamCyan,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      Text(
                        lastHistory.match.referenceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _IdleActionPill(
              icon: Icons.keyboard_alt_outlined,
              label: 'Par mots',
              onTap: _openTextSearchModal,
            ),
            const SizedBox(width: 10),
            _IdleActionPill(
              icon: Icons.audio_file_outlined,
              label: 'Fichier audio',
              onTap: _pickAndAnalyzeAudioFile,
            ),
          ],
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _ModeChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor = Sami3aColors.shazamBlue,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? activeColor.withValues(alpha: 0.32) : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: selected ? activeColor : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: selected ? Colors.white : Colors.white60),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white60,
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdleActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _IdleActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: Colors.white.withValues(alpha: 0.06),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Sami3aColors.shazamCyan, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badgeCount;
  final bool accentDot;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
    this.accentDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                ),
                child: Icon(icon, color: Colors.white, size: 19),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Sami3aColors.shazamBlue,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Sami3aColors.bgDeep, width: 1.5),
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              if (accentDot)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Sami3aColors.gold,
                      border: Border.all(color: Sami3aColors.bgDeep, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
