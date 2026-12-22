param([string]$Executable = (Join-Path $PSScriptRoot 'HwidManager.exe'))
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Executable -PathType Leaf)) { throw "Executable missing at $Executable" }
$before = Get-Date
$process = Start-Process -FilePath $Executable -ArgumentList '--smoke' -PassThru
if (-not $process.WaitForExit(240000)) { throw 'Smoke test timed out. Check the app and event log.' }
$log = Join-Path $env:LOCALAPPDATA 'HwidManager\events.jsonl'
$events = Get-Content -LiteralPath $log -Tail 30 | ForEach-Object { ConvertFrom-Json $_ }
$scan = $events | Where-Object { $_.name -eq 'smoke' -and [DateTimeOffset]$_.time -ge $before.ToUniversalTime().AddSeconds(-1) } | Select-Object -Last 1
if ($process.ExitCode -ne 0 -or -not $scan) { throw "Smoke test failed ($($process.ExitCode)). See $log" }
$report = $scan.detail | ConvertFrom-Json
$report.Checks | Format-Table -AutoSize
Write-Output "PASS. Startup, $($report.Fields) fields, snapshot round trip, live name and eligible volume reads, navigation and exit."
