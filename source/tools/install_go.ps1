# Installs the official Go toolchain for Windows.
$ErrorActionPreference = 'Stop'
$go = Get-Command go.exe -ErrorAction SilentlyContinue
if ($go) { & $go.Source version; exit 0 }

Write-Host '[INFO] Trying WinGet package GoLang.Go...'
$winget = Get-Command winget.exe -ErrorAction SilentlyContinue
if ($winget) {
    & $winget.Source install --id GoLang.Go --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -eq 0) {
        $env:Path = "$env:Path;$env:ProgramFiles\Go\bin"
        $go = Get-Command go.exe -ErrorAction SilentlyContinue
        if ($go) { & $go.Source version; exit 0 }
    }
}

Write-Host '[INFO] WinGet did not install Go. Downloading the official stable Windows MSI from go.dev...'
$tmp = Join-Path $env:TEMP 'CustomID6-Go-Setup'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$releases = Invoke-RestMethod -Uri 'https://go.dev/dl/?mode=json' -Headers @{ 'User-Agent' = 'Custom-ID6-Apps-Builder' }
$stable = $releases | Where-Object { $_.stable } | Select-Object -First 1
$pkg = $stable.files | Where-Object { $_.os -eq 'windows' -and $_.arch -eq 'amd64' -and $_.kind -eq 'msi' } | Select-Object -First 1
if (-not $pkg) { throw 'Could not find the official Windows amd64 MSI in go.dev release metadata.' }
$msi = Join-Path $tmp $pkg.filename
Invoke-WebRequest -Uri ("https://go.dev/dl/" + $pkg.filename) -OutFile $msi
if ($pkg.sha256) {
    $actual = (Get-FileHash -Algorithm SHA256 -Path $msi).Hash.ToLowerInvariant()
    if ($actual -ne $pkg.sha256.ToLowerInvariant()) { throw 'Go installer SHA-256 verification failed.' }
}
Write-Host "[INFO] Installing $($pkg.filename)..."
$proc = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/i', $msi, '/qn', '/norestart') -Wait -PassThru
if ($proc.ExitCode -notin @(0, 3010)) { throw "Go MSI installation failed with exit code $($proc.ExitCode)." }
$env:Path = "$env:Path;$env:ProgramFiles\Go\bin"
$goExe = Join-Path $env:ProgramFiles 'Go\bin\go.exe'
if (-not (Test-Path $goExe)) { throw 'Go installer completed, but go.exe is not at the expected location. Run this installer as Administrator, then retry.' }
& $goExe version
