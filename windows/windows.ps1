# Orbita - motyw Windows. (c) 2026 Webdroonix
#   irm https://webdroonix.github.io/orbita-motyw/windows.ps1 | iex
# Pobiera paczke z motywem (tapety + skrypt) i uruchamia instalacje. Bez uprawnien administratora.
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$u = if ($env:ORBITA_MOTYW_URL) { $env:ORBITA_MOTYW_URL } else { 'https://webdroonix.github.io/orbita-motyw' }
$t = Join-Path $env:TEMP ('orbita-motyw-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $t | Out-Null
try {
  Write-Host 'Pobieram motyw Orbita...' -ForegroundColor Magenta
  $ProgressPreference = 'SilentlyContinue'
  Invoke-WebRequest -UseBasicParsing -Uri "$u/orbita-windows.zip" -OutFile "$t\m.zip"
  Expand-Archive -Path "$t\m.zip" -DestinationPath $t -Force
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$t\orbita-windows\orbita-motyw.ps1" zainstaluj
} finally { Remove-Item $t -Recurse -Force -ErrorAction SilentlyContinue }
