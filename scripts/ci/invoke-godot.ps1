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

if (Test-Path $stdout) {
    Get-Content $stdout
}
if (Test-Path $stderr) {
    Get-Content $stderr | ForEach-Object { Write-Host $_ }
}

if ($process.ExitCode -ne 0) {
    throw "Godot exited with code $($process.ExitCode)"
}
