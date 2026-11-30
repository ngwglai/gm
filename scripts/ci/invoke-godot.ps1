param(
    [Parameter(Mandatory = $true)]
    [string]$Arguments
)

$ErrorActionPreference = "Stop"
$godot = Join-Path $env:USERPROFILE "godot\Godot_v4.7.2-stable_win64.exe"

if (-not (Test-Path $godot)) {
    throw "Godot executable was not found: $godot"
}

$stdout = Join-Path $env:RUNNER_TEMP "godot-stdout.txt"
$stderr = Join-Path $env:RUNNER_TEMP "godot-stderr.txt"
Remove-Item $stdout, $stderr -ErrorAction SilentlyContinue

$process = Start-Process -FilePath $godot -ArgumentList $Arguments -WorkingDirectory (Get-Location).Path -Wait -PassThru -NoNewWindow -RedirectStandardOutput $stdout -RedirectStandardError $stderr

$stdoutText = ""
$stderrText = ""
if (Test-Path $stdout) {
    $stdoutText = Get-Content $stdout -Raw
    Write-Host $stdoutText
}
if (Test-Path $stderr) {
    $stderrText = Get-Content $stderr -Raw
    Write-Host $stderrText
}

if ($process.ExitCode -ne 0) {
    throw "Godot exited with code $($process.ExitCode)"
}

$combinedOutput = $stdoutText + "`n" + $stderrText
if ($combinedOutput -match "(?m)(SCRIPT ERROR:|Parse Error:|Failed to load script)") {
    throw "Godot reported a script parse or load error."
}
