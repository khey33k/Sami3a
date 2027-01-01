import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/quran_models.dart';
import 'on_device_whisper.dart';

class WhisperTranscriptionResult {
  final String transcript;
  final String providerLabel;
  final String? serverReciterKey;
  final double? serverReciterConfidence;

  const WhisperTranscriptionResult({
    required this.transcript,
    required this.providerLabel,
    this.serverReciterKey,
    this.serverReciterConfidence,
  });
}

/// Quran-specialized Whisper AI transcription client.
///
/// Supports:
/// 1. Hugging Face Inference API with `tarteel-ai/whisper-base-ar-quran`
/// 2. OpenAI Whisper API (`whisper-1`, `language=ar`, Quranic prompt bias)
/// 3. Custom self-hosted Whisper / FastAPI backend (multipart audio upload)
class QuranWhisperService {
  static const String defaultTarteelHfUrl =
      'https://router.huggingface.co/hf-inference/models/tarteel-ai/whisper-base-ar-quran';
  static const String openaiWhisperUrl =
      'https://api.openai.com/v1/audio/transcriptions';

  static Future<WhisperTranscriptionResult> transcribeAudio({
    required Uint8List audioBytes,
    Float32List? predecodedPcm16k,
    required String filename,
    required WhisperProvider provider,
    required String apiKey,
    String customServerUrl = '',
    bool applyNoiseFilter = true,
    void Function(double progress, String status)? onProgress,
  }) async {
    if (audioBytes.isEmpty && (predecodedPcm16k == null || predecodedPcm16k.isEmpty)) {
      throw Exception('Audio vide — veuillez réessayer.');
    }

    switch (provider) {
      case WhisperProvider.onDeviceTarteel:
        final text = await OnDeviceWhisperEngine.transcribeAudio(
          audioBytes: audioBytes,
          predecodedPcm16k: predecodedPcm16k,
          applyNoiseFilter: applyNoiseFilter,
          onProgress: onProgress,
        );
        if (text.trim().isEmpty) {
          throw Exception('Aucune récitation détectée dans cet extrait audio.');
        }
        return WhisperTranscriptionResult(
          transcript: text.trim(),
          providerLabel: 'Tarteel Whisper IA (Intégré)',
        );

      case WhisperProvider.huggingfaceTarteel:
        if (apiKey.trim().isEmpty) {
          throw Exception(
            'Clé Hugging Face requise pour Tarteel Whisper Coran. Configurez-la dans les Réglages IA.',
          );
        }
        return _transcribeHuggingFace(
          audioBytes: audioBytes,
          filename: filename,
          apiKey: apiKey.trim(),
        );

      case WhisperProvider.openaiWhisper:
        if (apiKey.trim().isEmpty) {
          throw Exception(
            'Clé OpenAI requise pour Whisper. Configurez-la dans les Réglages IA.',
          );
        }
        return _transcribeOpenAi(
          audioBytes: audioBytes,
          filename: filename,
          apiKey: apiKey.trim(),
        );

      case WhisperProvider.customServer:
        final url = customServerUrl.trim();
        if (url.isEmpty) {
          throw Exception(
            'URL du serveur Whisper non configurée. Renseignez-la dans les Réglages IA.',
          );
        }
        return _transcribeCustomServer(
          audioBytes: audioBytes,
          filename: filename,
          url: url,
          apiKey: apiKey.trim(),
        );
    }
  }

  static Future<WhisperTranscriptionResult> _transcribeHuggingFace({
    required Uint8List audioBytes,
    required String filename,
    required String apiKey,
  }) async {
    final contentType = _mimeForFilename(filename);
    final resp = await http
        .post(
          Uri.parse(defaultTarteelHfUrl),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': contentType,
          },
          body: audioBytes,
        )
        .timeout(const Duration(seconds: 35));

    if (resp.statusCode == 503) {
      throw Exception(
        'Le modèle Tarteel Whisper démarre sur Hugging Face. Réessayez dans 15 secondes.',
      );
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Erreur Hugging Face (${resp.statusCode}) : ${_shortError(resp.body)}');
    }

    final decoded = json.decode(resp.body);
    final text = decoded is Map<String, dynamic>
        ? (decoded['text'] as String?) ?? ''
        : decoded.toString();

    if (text.trim().isEmpty) {
      throw Exception('Aucune récitation détectée dans cet extrait audio.');
    }

    return WhisperTranscriptionResult(
      transcript: text.trim(),
      providerLabel: 'Tarteel Whisper Coran (HF)',
    );
  }

  static Future<WhisperTranscriptionResult> _transcribeOpenAi({
    required Uint8List audioBytes,
    required String filename,
    required String apiKey,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(openaiWhisperUrl))
      ..headers['Authorization'] = 'Bearer $apiKey'
      ..fields['model'] = 'whisper-1'
      ..fields['language'] = 'ar'
      ..fields['prompt'] = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ القرآن الكريم'
      ..files.add(http.MultipartFile.fromBytes(
        'file',
        audioBytes,
        filename: filename,
      ));

    final streamed = await request.send().timeout(const Duration(seconds: 35));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('Erreur OpenAI Whisper (${streamed.statusCode}) : ${_shortError(body)}');
    }
    final decoded = json.decode(body) as Map<String, dynamic>;
    final text = (decoded['text'] as String?)?.trim() ?? '';
    if (text.isEmpty) {
      throw Exception('Aucune récitation détectée dans cet extrait audio.');
    }

    return WhisperTranscriptionResult(
      transcript: text,
      providerLabel: 'OpenAI Whisper Arabe',
    );
  }

  static Future<WhisperTranscriptionResult> _transcribeCustomServer({
    required Uint8List audioBytes,
    required String filename,
    required String url,
    required String apiKey,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(url))
      ..fields['language'] = 'ar'
      ..files.add(http.MultipartFile.fromBytes(
        'file',
        audioBytes,
        filename: filename,
      ));
    if (apiKey.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $apiKey';
    }

    final streamed = await request.send().timeout(const Duration(seconds: 35));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('Erreur serveur Whisper (${streamed.statusCode}) : ${_shortError(body)}');
    }

    final decoded = json.decode(body) as Map<String, dynamic>;
    final text = (decoded['text'] as String? ?? decoded['transcript'] as String? ?? '').trim();
    if (text.isEmpty) {
      throw Exception('Le serveur Whisper n\'a renvoyé aucune transcription.');
    }

    return WhisperTranscriptionResult(
      transcript: text,
      providerLabel: 'Serveur Whisper Coran',
      serverReciterKey: decoded['reciter_key'] as String?,
      serverReciterConfidence: (decoded['reciter_confidence'] as num?)?.toDouble(),
    );
  }

  static String _mimeForFilename(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.wav')) return 'audio/wav';
    if (lower.endsWith('.mp3')) return 'audio/mpeg';
    if (lower.endsWith('.m4a')) return 'audio/mp4';
    if (lower.endsWith('.ogg')) return 'audio/ogg';
    if (lower.endsWith('.webm')) return 'audio/webm';
    return 'audio/flac';
  }

  static String _shortError(String body) {
    final clean = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length > 120 ? '${clean.substring(0, 120)}…' : clean;
  }
}
