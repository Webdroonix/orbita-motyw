# Orbita – motyw Windows 10/11. © 2026 Webdroonix
#   orbita-motyw.ps1 zainstaluj | usun | tapeta | stan | powitanie [pokaz|wlacz|wylacz] | rozruch [wlacz|wylacz|stan]
# Wszystko tylko dla bieżącego użytkownika (bez uprawnień administratora).
# Przed pierwszą zmianą zapisuje stare ustawienia w kopia.json, a „usun” przywraca je co do wartości.
param([Parameter(Position = 0)][string]$Polecenie = 'zainstaluj', [Parameter(Position = 1)][string]$Opcja = '', [switch]$BezKursora, [switch]$BezEkranuBlokady, [switch]$BezPowitania)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2

$Dom   = Join-Path $env:LOCALAPPDATA 'Orbita\motyw'
$Kopia = Join-Path $Dom 'kopia.json'
$Tu    = Split-Path -Parent $MyInvocation.MyCommand.Path
$Zadanie = 'Orbita – tapeta'
$ZadaniePow = 'Orbita – powitanie'
$BibataUrl = 'https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Classic-Windows.zip'
$Fragment = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\Orbita'
$Motyw = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Themes\Orbita.theme'

function ok($t)    { Write-Host "  ✓ $t" -ForegroundColor Green }
function uwaga($t) { Write-Host "  ! $t" -ForegroundColor Yellow }

Add-Type -Namespace Orbita -Name Win -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern bool SystemParametersInfo(uint a, uint b, string c, uint d);
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern IntPtr SendMessageTimeout(IntPtr h, uint m, UIntPtr w, string l, uint f, uint t, out UIntPtr r);
'@ -ErrorAction SilentlyContinue

function Odswiez {
  # powiadom Eksploratora i aplikacje, że zmienił się motyw (WM_SETTINGCHANGE „ImmersiveColorSet”)
  $r = [UIntPtr]::Zero
  [void][Orbita.Win]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'ImmersiveColorSet', 2, 3000, [ref]$r)
  [void][Orbita.Win]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'WindowsThemeElement', 2, 3000, [ref]$r)
}

# ---------- rejestr: lista wszystkiego, co motyw zmienia (do kopii i przywracania) ----------
$P_Pers   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$P_Dwm    = 'HKCU:\Software\Microsoft\Windows\DWM'
$P_Accent = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
$P_Desk   = 'HKCU:\Control Panel\Desktop'
$P_Cur    = 'HKCU:\Control Panel\Cursors'
$Wartosci = @(
  @($P_Pers, 'AppsUseLightTheme'), @($P_Pers, 'SystemUsesLightTheme'), @($P_Pers, 'EnableTransparency'), @($P_Pers, 'ColorPrevalence'),
  @($P_Dwm, 'AccentColor'), @($P_Dwm, 'ColorizationColor'), @($P_Dwm, 'ColorizationAfterglow'), @($P_Dwm, 'ColorPrevalence'), @($P_Dwm, 'AccentColorInactive'),
  @($P_Accent, 'AccentPalette'), @($P_Accent, 'AccentColorMenu'), @($P_Accent, 'StartColorMenu'),
  @($P_Desk, 'AutoColorization'), @($P_Desk, 'WallpaperStyle'), @($P_Desk, 'TileWallpaper'), @($P_Desk, 'WallPaper')
)
$Kursory = 'Arrow','Help','AppStarting','Wait','Crosshair','precisionhair','IBeam','NWPen','No','SizeNS','SizeWE','SizeNWSE','SizeNESW','SizeAll','UpArrow','Hand','Pin','Person'
foreach ($k in $Kursory + @('')) { $Wartosci += ,@($P_Cur, $k) }

function Czytaj($p, $n) {
  if (-not (Test-Path $p)) { return $null }
  $k = Get-Item $p
  if ($n -eq '') { $v = $k.GetValue(''); if ($null -eq $v) { return $null }; return @{ t = 'String'; v = [string]$v } }
  if ($k.GetValueNames() -notcontains $n) { return $null }
  $t = $k.GetValueKind($n).ToString(); $v = $k.GetValue($n, $null, 'DoNotExpandEnvironmentNames')
  if ($t -eq 'Binary') { $v = [Convert]::ToBase64String([byte[]]$v) }
  return @{ t = $t; v = $v }
}
function Zapisz($p, $n, $t, $v) {
  if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
  if ($t -eq 'Binary' -and $v -is [string]) { $v = [Convert]::FromBase64String($v) }
  if ($t -eq 'DWord') { $v = [int][long]$v }
  if ($n -eq '') { Set-Item -Path $p -Value $v; return }
  New-ItemProperty -Path $p -Name $n -PropertyType $t -Value $v -Force | Out-Null
}
function Dword([long]$u) { return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]($u -band 0xFFFFFFFFL)), 0) }   # 0xFFxxxxxx w PS 5.1 to już ujemny Int32

function ZrobKopie {
  if (Test-Path $Kopia) { return }   # kopia tylko przed PIERWSZĄ instalacją – ponowna instalacja jej nie nadpisze
  $d = @{}
  foreach ($w in $Wartosci) { $d["$($w[0])|$($w[1])"] = Czytaj $w[0] $w[1] }
  New-Item -ItemType Directory -Force -Path $Dom | Out-Null
  # obecna tapeta – plik może zniknąć (np. Windows Spotlight), więc zachowujemy kopię
  $tw = Join-Path $env:APPDATA 'Microsoft\Windows\Themes\TranscodedWallpaper'
  if (Test-Path $tw) { Copy-Item $tw (Join-Path $Dom 'stara-tapeta.jpg') -Force }
  ($d | ConvertTo-Json -Depth 4) | Set-Content -Path $Kopia -Encoding UTF8
  ok 'kopia obecnych ustawień'
}

# ---------- tapeta (od 1 grudnia do 6 stycznia świąteczna) ----------
function Swieta {
  $t = Get-Date
  return ($t.Month -eq 12) -or ($t.Month -eq 1 -and $t.Day -le 6)
}
function UstawTapete([string]$plik) {
  Zapisz $P_Desk 'WallpaperStyle' 'String' '10'   # wypełnij
  Zapisz $P_Desk 'TileWallpaper'  'String' '0'
  Zapisz $P_Desk 'WallPaper' 'String' $plik
  if (-not [Orbita.Win]::SystemParametersInfo(0x14, 0, $plik, 3)) { uwaga "Windows nie przyjął tapety ($plik) – ustaw ją ręcznie" }
}
function EkranBlokady([string]$plik, [switch]$Kopiuj) {
  try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null = [Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime]
    $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
    $ext = [System.WindowsRuntimeSystemExtensions].GetMethods()
    $op  = ($ext | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    $act = ($ext | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0]
    if ($Kopiuj) {
      $stara = Join-Path $Dom 'stary-ekran-blokady.jpg'
      if (-not (Test-Path $stara)) {
        try {
          $src = [Windows.System.UserProfile.LockScreen]::OriginalImageFile
          if ($src -and $src.IsFile -and (Test-Path $src.LocalPath)) { Copy-Item $src.LocalPath $stara -Force }
        } catch { }
      }
    }
    $t = $op.MakeGenericMethod([Windows.Storage.StorageFile]).Invoke($null, @([Windows.Storage.StorageFile]::GetFileFromPathAsync($plik)))
    $t.Wait(-1) | Out-Null
    $a = $act.Invoke($null, @([Windows.System.UserProfile.LockScreen]::SetImageFileAsync($t.Result)))
    $a.Wait(-1) | Out-Null
    return $true
  } catch { return $false }
}
function Tapeta {
  $plik = Join-Path $Dom $(if (Swieta) { 'orbita-swieta.jpg' } else { 'orbita.jpg' })
  UstawTapete $plik
  if (-not $BezEkranuBlokady -and (Test-Path (Join-Path $Dom 'ekran-blokady.on'))) { [void](EkranBlokady $plik) }
  return $plik
}

# ---------- kolory ----------
function Kolory {
  Zapisz $P_Pers 'AppsUseLightTheme'    'DWord' 0
  Zapisz $P_Pers 'SystemUsesLightTheme' 'DWord' 0
  Zapisz $P_Pers 'EnableTransparency'   'DWord' 1
  Zapisz $P_Pers 'ColorPrevalence'      'DWord' 1          # akcent na pasku zadań i w Start
  Zapisz $P_Desk 'AutoColorization'     'DWord' 0
  # paleta akcentu Orbity (od najjaśniejszego): C4B5FD A78BFA 8B5CF6 7C3AED 6D28D9 4C1D95 2E1065 + cyjan 22D3EE
  $hex = 'C4B5FD','A78BFA','8B5CF6','7C3AED','6D28D9','4C1D95','2E1065','22D3EE'
  $b = New-Object byte[] 32
  for ($i = 0; $i -lt 8; $i++) { for ($j = 0; $j -lt 3; $j++) { $b[$i * 4 + $j] = [Convert]::ToByte($hex[$i].Substring($j * 2, 2), 16) } }
  Zapisz $P_Accent 'AccentPalette'   'Binary' $b
  Zapisz $P_Accent 'AccentColorMenu' 'DWord' (Dword 0xFFED3A7C)   # 7C3AED jako ABGR
  Zapisz $P_Accent 'StartColorMenu'  'DWord' (Dword 0xFFD9286D)   # 6D28D9
  Zapisz $P_Dwm 'AccentColor'           'DWord' (Dword 0xFFED3A7C)
  Zapisz $P_Dwm 'AccentColorInactive'   'DWord' (Dword 0xFF2E1A1F)
  Zapisz $P_Dwm 'ColorizationColor'     'DWord' (Dword 0xC47C3AED)  # ARGB
  Zapisz $P_Dwm 'ColorizationAfterglow' 'DWord' (Dword 0xC47C3AED)
  Zapisz $P_Dwm 'ColorPrevalence'       'DWord' 1               # fioletowe paski tytułu
}

# ---------- kursor Bibata ----------
function Kursor {
  $cel = Join-Path $Dom 'kursor'
  if (-not (Test-Path (Join-Path $cel 'Pointer.cur'))) {
    $zip = Join-Path $env:TEMP 'orbita-bibata.zip'
    try {
      [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
      Invoke-WebRequest -UseBasicParsing -Uri $BibataUrl -OutFile $zip
      $tmp = Join-Path $env:TEMP 'orbita-bibata'; Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
      Expand-Archive -Path $zip -DestinationPath $tmp -Force
      New-Item -ItemType Directory -Force -Path $cel | Out-Null
      Copy-Item (Join-Path $tmp 'Bibata-Modern-Classic-Regular-Windows\*') $cel -Recurse -Force
      Remove-Item $tmp, $zip -Recurse -Force -ErrorAction SilentlyContinue
    } catch { uwaga 'kursor Bibata niedostępny (brak internetu?) – zostaje obecny'; return $false }
  }
  $m = @{ Arrow='Pointer.cur'; Help='Help.cur'; AppStarting='Work.ani'; Wait='Busy.ani'; Crosshair='Cross.cur'; precisionhair='Cross.cur'
          IBeam='Text.cur'; NWPen='Handwriting.cur'; No='Unavailable.cur'; SizeNS='Vert.cur'; SizeWE='Horz.cur'; SizeNWSE='Dgn1.cur'
          SizeNESW='Dgn2.cur'; SizeAll='Move.cur'; UpArrow='Alternate.cur'; Hand='Link.cur'; Pin='Pin.cur'; Person='Person.cur' }
  foreach ($k in $m.Keys) { Zapisz $P_Cur $k 'ExpandString' (Join-Path $cel $m[$k]) }
  Zapisz $P_Cur '' 'String' 'Orbita (Bibata)'
  [void][Orbita.Win]::SystemParametersInfo(0x57, 0, $null, 3)
  return $true
}

# ---------- Windows Terminal (fragment – nie rusza settings.json) ----------
function Terminal {
  New-Item -ItemType Directory -Force -Path $Fragment | Out-Null
  $j = @'
{
  "schemes": [{
    "name": "Orbita",
    "background": "#07081A", "foreground": "#E9E8F5", "cursorColor": "#B197FC", "selectionBackground": "#3B3F66",
    "black": "#14162E", "red": "#FF5C7A", "green": "#34D399", "yellow": "#FBBF24", "blue": "#60A5FA", "purple": "#A78BFA", "cyan": "#22D3EE", "white": "#D9D8EA",
    "brightBlack": "#3B3F66", "brightRed": "#FF8199", "brightGreen": "#6EE7B7", "brightYellow": "#FCD34D", "brightBlue": "#93C5FD", "brightPurple": "#C4B5FD", "brightCyan": "#67E8F9", "brightWhite": "#FFFFFF"
  }],
  "profiles": [
    { "updates": "{61c54bbd-c2c6-5271-96e7-009a87ff44bf}", "colorScheme": "Orbita" },
    { "updates": "{0caa0dad-35be-5f56-a8ff-afceeeaa6101}", "colorScheme": "Orbita" },
    { "updates": "{574e775e-4f2a-5b96-ac1e-a2962a402336}", "colorScheme": "Orbita" }
  ]
}
'@
  [IO.File]::WriteAllText((Join-Path $Fragment 'orbita.json'), $j, (New-Object Text.UTF8Encoding $false))
}

# ---------- plik motywu (widoczny w Ustawieniach → Personalizacja → Motywy) ----------
function PlikMotywu {
  $c = Join-Path $Dom 'kursor'
  $t = @"
; Orbita – motyw Windows. © 2026 Webdroonix
[Theme]
DisplayName=Orbita

[Control Panel\Desktop]
Wallpaper=$(Join-Path $Dom 'orbita.jpg')
WallpaperStyle=10
TileWallpaper=0

[VisualStyles]
Path=%SystemRoot%\resources\Themes\Aero\Aero.msstyles
ColorStyle=NormalColor
Size=NormalSize
AutoColorization=0
ColorizationColor=0XC47C3AED
SystemMode=Dark
AppMode=Dark

[Control Panel\Cursors]
Arrow=$c\Pointer.cur
Help=$c\Help.cur
AppStarting=$c\Work.ani
Wait=$c\Busy.ani
Crosshair=$c\Cross.cur
IBeam=$c\Text.cur
NWPen=$c\Handwriting.cur
No=$c\Unavailable.cur
SizeNS=$c\Vert.cur
SizeWE=$c\Horz.cur
SizeNWSE=$c\Dgn1.cur
SizeNESW=$c\Dgn2.cur
SizeAll=$c\Move.cur
UpArrow=$c\Alternate.cur
Hand=$c\Link.cur
Pin=$c\Pin.cur
Person=$c\Person.cur
DefaultValue=Orbita (Bibata)

[MasterThemeSelector]
MTSM=RJSPBS
"@
  New-Item -ItemType Directory -Force -Path (Split-Path $Motyw) | Out-Null
  [IO.File]::WriteAllText($Motyw, $t, (New-Object Text.UnicodeEncoding $false, $true))
}

# ---------- zadanie: świąteczna tapeta sama od 1.12 do 6.01 ----------
function ZadanieTapety {
  $skrypt = Join-Path $Dom 'orbita-motyw.ps1'
  $arg = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$skrypt`" tapeta"
  $a = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument $arg
  $t = @((New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"), (New-ScheduledTaskTrigger -Daily -At '00:05'))
  $s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
  $p = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
  Register-ScheduledTask -TaskName $Zadanie -Action $a -Trigger $t -Settings $s -Principal $p -Description 'Motyw Orbita: od 1 grudnia do 6 stycznia świąteczna tapeta.' -Force | Out-Null
}

# ---------- powitanie po zalogowaniu (planeta, księżyc, „Dzień dobry”, dźwięk) ----------
function ZadaniePowitania {
  $skrypt = Join-Path $Dom 'powitanie.ps1'
  $a = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File `"$skrypt`""
  $t = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
  $s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
  $p = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
  Register-ScheduledTask -TaskName $ZadaniePow -Action $a -Trigger $t -Settings $s -Principal $p -Description 'Motyw Orbita: animacja powitania po zalogowaniu.' -Force | Out-Null
}
function Powitanie([string]$co) {
  switch ($co) {
    'wylacz' { Unregister-ScheduledTask -TaskName $ZadaniePow -Confirm:$false -ErrorAction SilentlyContinue; ok 'powitanie wyłączone' }
    'wlacz'  { ZadaniePowitania; ok 'powitanie włączone' }
    default  { & powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dom 'powitanie.ps1') }
  }
}

function Zainstaluj {
  Write-Host ''
  Write-Host '  🪐 Orbita – motyw Windows' -ForegroundColor Magenta
  Write-Host ''
  ZrobKopie
  foreach ($f in 'orbita.jpg', 'orbita-swieta.jpg', 'orbita-motyw.ps1', 'powitanie.ps1', 'orbita-start.wav', 'rozruch.ps1', 'orbita-rozruch.bmp') {
    $z = Join-Path $Tu $f; $d = Join-Path $Dom $f
    if ((Test-Path $z) -and ((Resolve-Path $z).Path -ne $d)) { Copy-Item $z $d -Force }
  }
  if (-not (Test-Path (Join-Path $Dom 'orbita.jpg'))) { throw 'Brak tapet w paczce.' }
  Kolory; ok 'ciemny tryb, fioletowy akcent, przezroczystość'
  if (-not $BezEkranuBlokady) { New-Item -ItemType File -Force -Path (Join-Path $Dom 'ekran-blokady.on') | Out-Null; [void](EkranBlokady (Join-Path $Dom 'orbita.jpg') -Kopiuj) }
  $p = Tapeta; ok ("tapeta" + $(if (Swieta) { ' (świąteczna 🎄 do 6 stycznia)' } else { '' }) + $(if (-not $BezEkranuBlokady) { ' i ekran blokady' } else { '' }))
  if (-not $BezKursora) { if (Kursor) { ok 'kursor Bibata' } }
  Terminal; ok 'kolory Windows Terminal'
  PlikMotywu; ok 'motyw „Orbita” w Ustawieniach → Personalizacja → Motywy'
  try { ZadanieTapety; ok 'świąteczna tapeta włącza się sama (1.12–6.01)' } catch { uwaga 'nie udało się dodać zadania świątecznej tapety' }
  if (-not $BezPowitania -and (Test-Path (Join-Path $Dom 'powitanie.ps1'))) {
    try { ZadaniePowitania; ok 'powitanie Orbity po włączeniu komputera (wyłączysz: orbita-motyw.ps1 powitanie wylacz)' } catch { uwaga 'nie udało się dodać powitania' }
  }
  Odswiez
  Write-Host ''
  Write-Host '  Logo Orbity także przy uruchamianiu komputera (zamiast logo producenta):' -ForegroundColor Cyan
  Write-Host "  powershell -ExecutionPolicy Bypass -File `"$(Join-Path $Dom 'orbita-motyw.ps1')`" rozruch wlacz"
  Write-Host ''
  Write-Host '  Gotowe! Odinstalowanie (wszystko wraca jak było):' -ForegroundColor Cyan
  Write-Host "  powershell -ExecutionPolicy Bypass -File `"$(Join-Path $Dom 'orbita-motyw.ps1')`" usun"
  Write-Host ''
}

function Usun {
  Write-Host '  Usuwam motyw Orbita…' -ForegroundColor Magenta
  if (Test-Path (Join-Path $Dom 'rozruch\zainstalowane')) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dom 'rozruch.ps1') wylacz
    if (Test-Path (Join-Path $Dom 'rozruch\zainstalowane')) { uwaga 'logo przy uruchamianiu nadal włączone – zostawiam pliki; uruchom „rozruch wylacz”'; return }
  }
  Unregister-ScheduledTask -TaskName $Zadanie -Confirm:$false -ErrorAction SilentlyContinue
  Unregister-ScheduledTask -TaskName $ZadaniePow -Confirm:$false -ErrorAction SilentlyContinue
  Remove-Item $Fragment -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item $Motyw -Force -ErrorAction SilentlyContinue
  if (Test-Path $Kopia) {
    $d = Get-Content $Kopia -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($w in $Wartosci) {
      $klucz = "$($w[0])|$($w[1])"; $e = $d.PSObject.Properties[$klucz]
      $v = if ($e) { $e.Value } else { $null }
      if ($null -ne $v) { Zapisz $w[0] $w[1] $v.t $v.v }
      elseif ($w[1] -eq '') { Zapisz $w[0] '' 'String' '' }
      elseif (Test-Path $w[0]) { Remove-ItemProperty -Path $w[0] -Name $w[1] -ErrorAction SilentlyContinue }
    }
    $st = Join-Path $Dom 'stara-tapeta.jpg'
    $wp = Czytaj $P_Desk 'WallPaper'
    $doTapety = if ($wp -and $wp.v -and (Test-Path ([Environment]::ExpandEnvironmentVariables($wp.v))) -and ($wp.v -notlike "*Orbita*")) { [Environment]::ExpandEnvironmentVariables($wp.v) } elseif (Test-Path $st) { $c = Join-Path $env:APPDATA 'Microsoft\Windows\Themes\stara-tapeta.jpg'; Copy-Item $st $c -Force; $c } else { '' }
    [void][Orbita.Win]::SystemParametersInfo(0x14, 0, $doTapety, 3)
    $sb = Join-Path $Dom 'stary-ekran-blokady.jpg'
    if (Test-Path $sb) { $c = Join-Path $env:APPDATA 'Microsoft\Windows\Themes\stary-ekran-blokady.jpg'; Copy-Item $sb $c -Force; [void](EkranBlokady $c) }
    [void][Orbita.Win]::SystemParametersInfo(0x57, 0, $null, 3)
    ok 'przywrócone poprzednie ustawienia'
  } else { uwaga 'brak kopii ustawień – usuwam tylko pliki motywu' }
  Odswiez
  Set-Location $env:TEMP
  Remove-Item $Dom -Recurse -Force -ErrorAction SilentlyContinue
  ok 'motyw usunięty'
}

function Stan {
  Write-Host "zainstalowany: $(Test-Path (Join-Path $Dom 'orbita.jpg'))"
  Write-Host "tapeta: $((Czytaj $P_Desk 'WallPaper').v)"
  Write-Host "ciemny tryb: $(-not [bool](Czytaj $P_Pers 'AppsUseLightTheme').v)"
  Write-Host "kursor: $((Czytaj $P_Cur '').v)"
  Write-Host "zadanie: $([bool](Get-ScheduledTask -TaskName $Zadanie -ErrorAction SilentlyContinue))"
  Write-Host "powitanie: $([bool](Get-ScheduledTask -TaskName $ZadaniePow -ErrorAction SilentlyContinue))"
}

switch ($Polecenie) {
  'zainstaluj' { Zainstaluj }
  'usun'       { Usun }
  'tapeta'     { [void](Tapeta) }
  'stan'       { Stan }
  'powitanie'  { Powitanie $Opcja }
  'rozruch'    { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dom 'rozruch.ps1') $(if ($Opcja) { $Opcja } else { 'stan' }) }
  default      { Write-Host 'użycie: orbita-motyw.ps1 zainstaluj | usun | tapeta | stan | powitanie [pokaz|wlacz|wylacz] | rozruch [wlacz|wylacz|stan]' }
}
