# Test motywu Orbita na czystym Windows (GitHub Actions): instalacja, druga instalacja, odinstalowanie = bajt w bajt.
$ErrorActionPreference = 'Stop'
$k = @('HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize','HKCU\Software\Microsoft\Windows\DWM',
       'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent','HKCU\Control Panel\Cursors')
function Zrzut {
  $o = @()
  foreach ($x in $k + @('HKCU\Control Panel\Desktop')) {
    $p = "Registry::HKEY_CURRENT_USER\" + $x.Substring(5)
    if (-not (Test-Path $p)) { $o += "$x <brak>"; continue }
    $key = Get-Item $p
    $nazwy = $key.GetValueNames()
    if ($x -like '*Desktop') { $nazwy = $nazwy | Where-Object { $_ -in 'WallpaperStyle', 'TileWallpaper', 'AutoColorization' } }
    foreach ($n in ($nazwy | Sort-Object)) {
      $v = $key.GetValue($n, $null, 'DoNotExpandEnvironmentNames')
      if ($v -is [byte[]]) { $v = [Convert]::ToBase64String($v) }
      $o += "$x|$n|$($key.GetValueKind($n))|$v"
    }
  }
  return ($o -join "`n")
}
# tapety testowe
Add-Type -AssemblyName System.Drawing
$d = Join-Path $env:TEMP 'pakiet\orbita-windows'; New-Item -ItemType Directory -Force -Path $d | Out-Null
foreach ($n in 'orbita', 'orbita-swieta') { $b = New-Object Drawing.Bitmap 64, 36; $g = [Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(7, 8, 26)); $b.Save("$d\$n.jpg", [Drawing.Imaging.ImageFormat]::Jpeg); $g.Dispose(); $b.Dispose() }
Copy-Item "$PSScriptRoot\orbita-motyw.ps1", "$PSScriptRoot\powitanie.ps1", "$PSScriptRoot\rozruch.ps1" $d
$bm = New-Object Drawing.Bitmap 200, 180, ([Drawing.Imaging.PixelFormat]::Format24bppRgb); $bm.Save("$d\orbita-rozruch.bmp", [Drawing.Imaging.ImageFormat]::Bmp); $bm.Dispose()
Write-Host '--- logo przy uruchamianiu: próba na sucho (HackBGRT dry-run)'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$d\rozruch.ps1" proba -BezPytania
if ($LASTEXITCODE) { throw "rozruch proba: kod $LASTEXITCODE" }
if (-not (Test-Path "$env:LOCALAPPDATA\Orbita\motyw\rozruch\HackBGRT-2.6.0\setup.exe")) { throw 'brak HackBGRT' }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$d\rozruch.ps1" stan
& python "$PSScriptRoot\dzwiek.py" "$d\orbita-start.wav"
New-Item -ItemType Directory -Force -Path podglad | Out-Null
& powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File "$d\powitanie.ps1" -Zrzut (Join-Path (Resolve-Path podglad) 'windows-powitanie.png')
if ($LASTEXITCODE) { throw "powitanie: kod $LASTEXITCODE" }
& powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File "$d\powitanie.ps1" -Zrzut (Join-Path (Resolve-Path podglad) 'windows-powitanie-swieta.png') -Swieta
if (-not (Test-Path podglad\windows-powitanie-swieta.png)) { throw 'brak zrzutu powitania' }
$przed = Zrzut
Write-Host "--- przed:`n$przed"
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$d\orbita-motyw.ps1" zainstaluj
if ($LASTEXITCODE) { throw "instalacja: kod $LASTEXITCODE" }
$P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
if ((Get-ItemProperty $P).AppsUseLightTheme -ne 0) { throw 'brak ciemnego trybu' }
$ac = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM').AccentColor; Write-Host ('AccentColor = 0x{0:X8}' -f $ac)
if (('{0:X8}' -f $ac) -ne 'FFED3A7C') { throw "zły akcent: $ac" }
$pal = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent').AccentPalette
if ($pal.Count -ne 32 -or $pal[8] -ne 0x8B) { throw 'zła paleta' }
$arrow = (Get-ItemProperty 'HKCU:\Control Panel\Cursors').Arrow
if ($arrow -notlike '*Orbita*Pointer.cur' -or -not (Test-Path $arrow)) { throw "kursor: $arrow" }
if (-not (Test-Path "$env:LOCALAPPDATA\Microsoft\Windows Terminal\Fragments\Orbita\orbita.json")) { throw 'brak fragmentu terminala' }
Get-Content "$env:LOCALAPPDATA\Microsoft\Windows Terminal\Fragments\Orbita\orbita.json" -Raw | ConvertFrom-Json | Out-Null
if (-not (Test-Path "$env:LOCALAPPDATA\Microsoft\Windows\Themes\Orbita.theme")) { throw 'brak pliku motywu' }
if (-not (Get-ScheduledTask -TaskName 'Orbita – tapeta' -ErrorAction SilentlyContinue)) { throw 'brak zadania' }
if (-not (Get-ScheduledTask -TaskName 'Orbita – powitanie' -ErrorAction SilentlyContinue)) { throw 'brak powitania' }
$wp = (Get-ItemProperty 'HKCU:\Control Panel\Desktop').WallPaper; Write-Host "tapeta: $wp"
if ($wp -notlike '*Orbita*orbita*.jpg') { throw 'tapeta nie ustawiona' }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Orbita\motyw\orbita-motyw.ps1" stan
Write-Host '--- druga instalacja (kopia nie może się nadpisać)'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$d\orbita-motyw.ps1" zainstaluj
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Orbita\motyw\orbita-motyw.ps1" tapeta
if ($LASTEXITCODE) { throw "tapeta: kod $LASTEXITCODE" }
Write-Host '--- odinstalowanie'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Orbita\motyw\orbita-motyw.ps1" usun
$po = Zrzut
if ($po -ne $przed) { Write-Host "--- po:`n$po"; Compare-Object ($przed -split "`n") ($po -split "`n") | Format-Table -AutoSize | Out-String | Write-Host; throw 'rejestr nie wrócił do stanu sprzed instalacji' }
if (Test-Path "$env:LOCALAPPDATA\Orbita\motyw") { throw 'zostały pliki' }
if (Get-ScheduledTask -TaskName 'Orbita – tapeta' -ErrorAction SilentlyContinue) { throw 'zostało zadanie' }
if (Get-ScheduledTask -TaskName 'Orbita – powitanie' -ErrorAction SilentlyContinue) { throw 'zostało powitanie' }
if (Test-Path "$env:LOCALAPPDATA\Microsoft\Windows Terminal\Fragments\Orbita") { throw 'został fragment terminala' }
Write-Host 'OK: instalacja, ponowna instalacja i odinstalowanie (rejestr jak przed)' -ForegroundColor Green
