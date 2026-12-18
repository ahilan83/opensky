param(
    [string]$Model = 'Qwen3.6-35B-A3B',
    [ValidateRange(1,65535)][int]$Port = 8080,
    [string]$Prompt,
    [switch]$Benchmark,
    [switch]$Ollama
)
$ErrorActionPreference = 'Stop'
$root = "http://127.0.0.1:$Port"
$history = @()
$system = @{role='system'; content='You are a voice assistant. Answer directly in one or two short spoken sentences. Avoid markdown. You cannot operate the computer.'}
function Invoke-VoiceTurn([string]$Question) {
    $turn = @{role='user'; content=$Question}
    $body = @{model=$Model; messages=@($system) + $history + @($turn); stream=$false}
    if ($Ollama) {
        $path = '/api/chat'
        $body.options = @{num_predict=128; num_ctx=4096; temperature=0.2}
        $body.keep_alive = '5m'
        $body.think = $false
    } else {
        $path = '/v1/chat/completions'
        $body.max_tokens = 128
        $body.temperature = 0.2
        $body.chat_template_kwargs = @{enable_thinking=$false}
    }
    $json = ConvertTo-Json $body -Depth 8 -Compress
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $result = Invoke-RestMethod -Uri ($root+$path) -Method Post -MaximumRedirection 0 -TimeoutSec 180 -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($json))
    $timer.Stop()
    if ($Ollama) {
        $answer = $result.message.content
        $tokens = $result.eval_count
    } else {
        $answer = $result.choices[0].message.content
        $tokens = $result.usage.completion_tokens
    }
    if ([string]::IsNullOrWhiteSpace($answer)) { throw 'Empty reply. Check model ID and thinking settings.' }
    [pscustomobject]@{Answer=$answer.Trim(); Milliseconds=$timer.ElapsedMilliseconds; OutputTokens=$tokens}
}
if ($Benchmark) {
    foreach ($sample in 1..4) {
        $reply = Invoke-VoiceTurn 'Explain why the sky looks blue in one sentence.'
        $reply | Select-Object @{Name='Run';Expression={$sample}},Milliseconds,OutputTokens,Answer
    }
    return
}
if ($Prompt) { Invoke-VoiceTurn $Prompt; return }
Add-Type -AssemblyName System.Speech
$ears = New-Object System.Speech.Recognition.SpeechRecognitionEngine
$voice = New-Object System.Speech.Synthesis.SpeechSynthesizer
try {
    $ears.LoadGrammar((New-Object System.Speech.Recognition.DictationGrammar))
    while ((Read-Host 'Enter to talk, q to quit') -ne 'q') {
        $ears.SetInputToDefaultAudioDevice()
        try { $heard = $ears.Recognize([TimeSpan]::FromSeconds(8)) }
        finally { $ears.SetInputToNull() }
        if (!$heard) { Write-Host 'No speech detected'; continue }
        Write-Host "You said $($heard.Text)"
        $reply = Invoke-VoiceTurn $heard.Text
        Write-Host $reply.Answer
        $history = @(($history + @(@{role='user';content=$heard.Text},@{role='assistant';content=$reply.Answer})) | Select-Object -Last 6)
        $voice.Speak($reply.Answer)
    }
} finally {
    $ears.Dispose()
    $voice.Dispose()
}
