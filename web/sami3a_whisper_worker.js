// Dedicated background Web Worker for Zero-Config On-Device Tarteel Quran Whisper AI!
// Runs `onnx-community/whisper-base-ar-quran-ONNX` (quantized INT8) locally in WebAssembly/WebGPU
// via @huggingface/transformers with ZERO API key, ZERO server cost, and browser Cache persistence.

let transcriberPromise = null;
const MODEL_ID = 'onnx-community/whisper-base-ar-quran-ONNX';

async function loadTranscriber(onProgress) {
  if (!transcriberPromise) {
    transcriberPromise = (async () => {
      onProgress(0.05, 'Initialisation du moteur Whisper Coran IA…');
      const { pipeline, env } = await import(
        'https://cdn.jsdelivr.net/npm/@huggingface/transformers@3.4.0'
      );
      env.allowLocalModels = false;
      env.useBrowserCache = true;

      return await pipeline('automatic-speech-recognition', MODEL_ID, {
        dtype: {
          encoder_model: 'q8',
          decoder_model_merged: 'q8',
        },
        device: 'wasm',
        progress_callback: (info) => {
          if (!info) return;
          if (info.status === 'progress' && typeof info.progress === 'number') {
            const pct = Math.max(0.08, Math.min(0.92, info.progress / 100));
            const file = info.file ? info.file.split('/').pop() : 'modèle';
            onProgress(pct, `Téléchargement IA (${Math.round(info.progress)}%) · ${file}`);
          } else if (info.status === 'ready') {
            onProgress(0.95, 'Modèle Tarteel Coran IA prêt');
          }
        },
      });
    })().catch((err) => {
      transcriberPromise = null;
      throw err;
    });
  }
  return transcriberPromise;
}

self.onmessage = async (event) => {
  const { id, type, pcm16k } = event.data || {};
  if (type !== 'transcribe') return;

  try {
    const transcriber = await loadTranscriber((progress, status) => {
      self.postMessage({ id, type: 'progress', progress, status });
    });

    self.postMessage({
      id,
      type: 'progress',
      progress: 0.96,
      status: 'Transcription neuronale de la récitation…',
    });

    const audioData = pcm16k instanceof Float32Array ? pcm16k : new Float32Array(pcm16k);
    const output = await transcriber(audioData, {
      language: 'arabic',
      task: 'transcribe',
      chunk_length_s: 30,
      stride_length_s: 5,
    });

    const text = (output && typeof output.text === 'string' ? output.text : '').trim();
    self.postMessage({ id, type: 'result', text });
  } catch (err) {
    self.postMessage({
      id,
      type: 'error',
      error: (err && err.message) ? err.message : String(err),
    });
  }
};
