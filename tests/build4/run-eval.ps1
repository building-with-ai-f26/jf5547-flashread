# Runs the 10 Build 4 fixtures through the local FlashRead summary route.
# Usage, from the repo root, with app/serve.ps1 already running:
#   powershell -ExecutionPolicy Bypass -File tests\build4\run-eval.ps1 -Label baseline
param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("baseline", "after")]
  [string]$Label,
  [string]$BaseUrl = "http://localhost:8000"
)

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$outDir = Join-Path $here $Label
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$cases = (Get-Content -LiteralPath (Join-Path $here "cases.json") -Raw -Encoding UTF8 | ConvertFrom-Json).cases
$index = @()

function Invoke-Summary([string]$text) {
  $payload = @{ text = $text } | ConvertTo-Json -Compress -Depth 4
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($payload)
  $req = [System.Net.HttpWebRequest]::Create("$BaseUrl/api/summarize")
  $req.Method = "POST"
  $req.ContentType = "application/json; charset=utf-8"
  $req.Timeout = 180000
  $req.ReadWriteTimeout = 180000
  $req.ContentLength = $bytes.Length
  $stream = $req.GetRequestStream()
  $stream.Write($bytes, 0, $bytes.Length)
  $stream.Close()
  $status = 0
  $body = ""
  try {
    $resp = $req.GetResponse()
    $status = [int]$resp.StatusCode
    $reader = New-Object System.IO.StreamReader($resp.GetResponseStream())
    $body = $reader.ReadToEnd()
    $reader.Close()
    $resp.Close()
  } catch [System.Net.WebException] {
    $errResp = $_.Exception.Response
    if ($errResp) {
      $status = [int]$errResp.StatusCode
      $reader = New-Object System.IO.StreamReader($errResp.GetResponseStream())
      $body = $reader.ReadToEnd()
      $reader.Close()
    } else {
      $body = $_.Exception.Message
    }
  }
  return @{ status = $status; body = $body }
}

foreach ($case in $cases) {
  $path = Join-Path $here $case.file
  $text = [System.IO.File]::ReadAllText($path)
  Write-Host ("CASE " + $case.id + " chars=" + $text.Length)
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $result = Invoke-Summary $text
  if ($result.body -match "Too many AI requests") {
    Write-Host "Rate limit. Waiting 70 seconds."
    Start-Sleep -Seconds 70
    $sw.Restart()
    $result = Invoke-Summary $text
  }
  $sw.Stop()
  $parsed = $null
  try { $parsed = $result.body | ConvertFrom-Json } catch { $parsed = $null }
  $record = [ordered]@{
    id = $case.id
    category = $case.category
    title = $case.title
    characters_in = $text.Length
    http_status = $result.status
    elapsed_ms = $sw.ElapsedMilliseconds
    summary = $(if ($parsed -and $parsed.summary) { [string]$parsed.summary } else { $null })
    error = $(if ($parsed -and $parsed.error) { [string]$parsed.error } else { $null })
    model = $(if ($parsed -and $parsed.model) { [string]$parsed.model } else { $null })
    characters_sent = $(if ($parsed) { $parsed.characters_sent } else { $null })
    truncated = $(if ($parsed) { $parsed.truncated } else { $null })
    requests = $(if ($parsed) { $parsed.requests } else { $null })
    raw = $result.body
  }
  $dest = Join-Path $outDir ($case.id + ".json")
  ($record | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $dest -Encoding UTF8
  $index += [ordered]@{
    id = $case.id
    category = $case.category
    http_status = $result.status
    elapsed_ms = $sw.ElapsedMilliseconds
    characters_in = $text.Length
    characters_sent = $record.characters_sent
    requests = $record.requests
    truncated = $record.truncated
    has_summary = [bool]$record.summary
  }
  Write-Host ("  status=" + $result.status + " ms=" + $sw.ElapsedMilliseconds + " summary=" + [bool]$record.summary)
  Start-Sleep -Seconds 8
}

$meta = [ordered]@{
  label = $Label
  base_url = $BaseUrl
  ran_at = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss zzz")
  cases = $index
}
($meta | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath (Join-Path $outDir "index.json") -Encoding UTF8
Write-Host ("WROTE " + $outDir)
