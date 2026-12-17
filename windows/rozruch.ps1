# Orbita – logo przy uruchamianiu Windowsa (zamiast logo producenta nad kręcącymi się kropkami). © 2026 Webdroonix
# Używa HackBGRT 2.6.0 (github.com/Metabolix/HackBGRT, licencja MIT) – pobieranego i sprawdzanego sumą SHA-256.
#   rozruch.ps1 wlacz | wylacz | stan | proba      (proba = wszystko na sucho, nic nie zmienia)
param([Parameter(Position = 0)][string]$Polecenie = 'stan', [switch]$BezPytania)
$ErrorActionPreference = 'Stop'
$Wersja = '2.6.0'
$Url = "https://github.com/Metabolix/HackBGRT/releases/download/v$Wersja/HackBGRT-$Wersja.zip"
$Sha = '6204911D777AC03E514B90126568EF6FAA1D477779B31C536B142DBA92F4A2C0'
$Dom = Join-Path $env:LOCALAPPDATA 'Orbita\motyw'
$Kat = Join-Path $Dom 'rozruch'
$Tu = Split-Path -Parent $MyInvocation.MyCommand.Path

function ok($t)    { Write-Host "  ✓ $t" -ForegroundColor Green }
function uwaga($t) { Write-Host "  ! $t" -ForegroundColor Yellow }
function stop($t)  { Write-Host "  ✗ $t" -ForegroundColor Red; Write-Host ''; if (-not $BezPytania) { Read-Host 'Enter – zamknij' | Out-Null }; exit 1 }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin -and $Polecenie -ne 'stan') {
  # okno administratora (Windows zapyta o zgodę)
  $a = "-NoProfile -ExecutionPolicy Bypass -File `"$($MyInvocation.MyCommand.Path)`" $Polecenie"
  Start-Process powershell.exe -Verb RunAs -ArgumentList $a -Wait
  exit
}

function Sprawdz {
  $r = [ordered]@{ uefi = $false; secure = $false; bitlocker = $false; zainstalowane = $false }
  $r.uefi = ($env:firmware_type -eq 'UEFI')
  try { $r.secure = [bool](Confirm-SecureBootUEFI) } catch { }
  try {
    $v = Get-CimInstance -Namespace 'root/cimv2/Security/MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction Stop
    $r.bitlocker = ($v.ProtectionStatus -eq 1)
  } catch { }
  $r.zainstalowane = Test-Path (Join-Path $Kat 'zainstalowane')
  return $r
}

function Pobierz {
  New-Item -ItemType Directory -Force -Path $Kat | Out-Null
  $zip = Join-Path $Kat "HackBGRT-$Wersja.zip"
  if (-not (Test-Path $zip)) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $zip
  }
  if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $Sha) { Remove-Item $zip -Force; stop 'Pobrany HackBGRT ma złą sumę kontrolną – przerywam.' }
  $dir = Join-Path $Kat "HackBGRT-$Wersja"
  if (-not (Test-Path (Join-Path $dir 'setup.exe'))) { Expand-Archive -Path $zip -DestinationPath $Kat -Force }
  $bmp = Join-Path $Tu 'orbita-rozruch.bmp'
  if (-not (Test-Path $bmp)) { $bmp = Join-Path $Dom 'orbita-rozruch.bmp' }
  if (-not (Test-Path $bmp)) { stop 'Brak obrazka orbita-rozruch.bmp.' }
  Copy-Item $bmp (Join-Path $dir 'splash.bmp') -Force
  ok "HackBGRT $Wersja (suma SHA-256 zgodna) + logo Orbity"
  return $dir
}

function Setup($dir, [string[]]$polecenia) {
  $p = Start-Process -FilePath (Join-Path $dir 'setup.exe') -ArgumentList (@('batch') + $polecenia) -WorkingDirectory $dir -Wait -PassThru -NoNewWindow
  return $p.ExitCode
}

$s = Sprawdz
Write-Host ''
Write-Host '  🪐 Orbita – logo przy uruchamianiu Windowsa' -ForegroundColor Magenta
Write-Host ''
Write-Host ("  UEFI: {0}   Secure Boot: {1}   BitLocker: {2}   zainstalowane: {3}" -f $(if ($s.uefi) {'tak'} else {'nie'}), $(if ($s.secure) {'włączony'} else {'wyłączony'}), $(if ($s.bitlocker) {'WŁĄCZONY'} else {'wyłączony'}), $(if ($s.zainstalowane) {'tak'} else {'nie'}))
Write-Host ''

switch ($Polecenie) {
  'stan' { return }

  'proba' {
    $dir = Pobierz
    # na sucho nie ma prawdziwej partycji EFI z plikami Windowsa – tylko tu pomijamy to sprawdzenie
    $kod = Setup $dir @('dry-run', 'allow-secure-boot', 'allow-bitlocker', 'allow-bad-loader', 'install', 'enable-bcdedit')
    if ($kod -ne 0) { stop "setup.exe dry-run: kod $kod" }
    ok 'próba na sucho udana – nic nie zostało zmienione'
  }

  'wlacz' {
    if (-not $s.uefi) { stop 'Ten komputer uruchamia się w trybie BIOS (Legacy) – logo da się zmienić tylko w UEFI.' }
    if ($s.bitlocker) {
      stop ("Dysk jest zaszyfrowany (BitLocker / szyfrowanie urządzenia). Zmiana rozruchu wymusiłaby klucz odzyskiwania przy KAŻDYM starcie.`n" +
            "    Jeśli naprawdę chcesz: wyłącz szyfrowanie w Ustawienia → Prywatność i zabezpieczenia → Szyfrowanie urządzenia, potem uruchom to jeszcze raz.")
    }
    Write-Host '  Co się stanie:' -ForegroundColor Cyan
    Write-Host '   • przy włączaniu komputera zamiast logo producenta pojawi się planeta Orbity (kropki Windowsa zostają),'
    Write-Host '   • przez ułamek sekundy może mignąć stare logo – tak ma być,'
    Write-Host '   • Windows PIN (Hello) i niektóre anty-cheaty w grach (Valorant, FACEIT) mogą zgłosić zmianę rozruchu.'
    if ($s.secure) {
      Write-Host ''
      Write-Host '  Secure Boot jest włączony – przy PIERWSZYM starcie trzeba raz potwierdzić Orbitę:' -ForegroundColor Yellow
      Write-Host '   1. Pojawi się „Verification failed: Security Violation” → Enter (OK).'
      Write-Host '   2. „Press any key to perform MOK management” → szybko dowolny klawisz.'
      Write-Host '   3. Wybierz „Enroll hash from disk” → Enter → wybierz dysk → Enter.'
      Write-Host '   4. Wejdź w folder EFI → HackBGRT → wybierz plik „grubx64.efi” → Enter.'
      Write-Host '   5. „Continue” → „Yes” → „Reboot”. Od teraz uruchamia się samo.'
      Write-Host '   Zrób zdjęcie tych kroków telefonem. Gdyby coś poszło nie tak: w tym menu wybierz „Continue boot”.'
    }
    Write-Host ''
    Write-Host '  Cofniesz wszystko komendą:  orbita-motyw.ps1 rozruch wylacz' -ForegroundColor Cyan
    Write-Host ''
    if (-not $BezPytania) {
      $o = Read-Host '  Wpisz TAK, żeby zainstalować'
      if ($o -ne 'TAK') { Write-Host '  Anulowano – nic nie zmieniono.'; return }
    }
    $dir = Pobierz
    $arg = @()
    if ($s.secure) { $arg += 'allow-secure-boot' }
    $arg += @('install', 'enable-bcdedit')
    $kod = Setup $dir $arg
    if ($kod -ne 0) {
      uwaga "setup.exe zakończył się kodem $kod – cofam"
      [void](Setup $dir @('uninstall'))
      stop 'Nie udało się. Komputer uruchamia się tak jak wcześniej.'
    }
    New-Item -ItemType File -Force -Path (Join-Path $Kat 'zainstalowane') | Out-Null
    ok 'logo Orbity przy uruchamianiu – uruchom ponownie komputer'
    if (-not $BezPytania) { Read-Host 'Enter – zamknij' | Out-Null }
  }

  'wylacz' {
    $dir = Join-Path $Kat "HackBGRT-$Wersja"
    if (-not (Test-Path (Join-Path $dir 'setup.exe'))) { $dir = Pobierz }
    $kod = Setup $dir @('allow-secure-boot', 'allow-bitlocker', 'uninstall')
    if ($kod -ne 0) { stop "setup.exe uninstall: kod $kod" }
    Remove-Item (Join-Path $Kat 'zainstalowane') -Force -ErrorAction SilentlyContinue
    ok 'przywrócone oryginalne uruchamianie Windowsa'
    if (-not $BezPytania) { Read-Host 'Enter – zamknij' | Out-Null }
  }

  default { Write-Host 'użycie: rozruch.ps1 wlacz | wylacz | stan | proba' }
}
