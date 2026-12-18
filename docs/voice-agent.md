# Windows voice companion

This standalone script runs alongside Opensky. It uses Windows speech recognition and speech synthesis for spoken conversation. It has no desktop actions. For screen control use the existing [Opensky setup](local.md) with a vision model.

From the project root, start a local server with a loaded model. For Ollama, run `ollama serve` if the app is closed. Use a model listed by `ollama list`.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File scripts/voice-agent.ps1 -Ollama -Port 11434 -Model qwen2.5:latest
```

Press Enter to speak once. Wait for the reply before pressing Enter again. Type q to exit. Windows needs a microphone, a matching speech recognition language and a playback device. The script sends transcripts and up to three previous turns to loopback. Use a local model to keep the server from forwarding them.

## Qwen 35B

For a local OpenAI-compatible server that accepts chat_template_kwargs, load the model separately and use its exact advertised ID. This example assumes Qwen3.6-35B-A3B. Engine compatibility and hardware fit need verification.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File scripts/voice-agent.ps1 -Port 8080 -Model Qwen3.6-35B-A3B -Benchmark
```

Remove -Benchmark for voice. The benchmark sends four identical synthetic questions without opening the microphone. Compare the first call with the three warm calls. Milliseconds include HTTP and generation, excluding speech. OutputTokens depends on server reporting. The script requests thinking off and limits replies to 128 tokens. Ollama also gets a 4096-token context and five-minute keep-alive. These are request settings, not measured speedups.
