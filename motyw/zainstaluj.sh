#!/usr/bin/env bash
# Orbita – motyw GNOME (Arch, Manjaro, EndeavourOS, Fedora, Ubuntu, Debian…). © 2026 Webdroonix
# Uruchamiany przez instaluj.sh z rozpakowanej paczki. Instaluje:
#   tapety (w grudniu sama włącza się świąteczna), kolory aplikacji GTK4/libadwaita i GTK3,
#   górny pasek / menu / dok GNOME, ikony Papirus z fioletowymi folderami, kursor Bibata,
#   czcionkę Inter, kolory terminala (Ptyxis), ekran logowania GDM,
#   animację startu systemu (Plymouth) i menu GRUB.
# Odinstalowanie: ~/.local/bin/orbita-motyw usun
set -uo pipefail
D=$(cd "$(dirname "$0")" && pwd)
R=$(dirname "$D")
DANE=${XDG_DATA_HOME:-$HOME/.local/share}
KONF=${XDG_CONFIG_HOME:-$HOME/.config}
KOPIA=$DANE/orbita-motyw/kopia-ustawien
POCZ='/* ==== Orbita: początek ==== */'
KON='/* ==== Orbita: koniec ==== */'
T=/usr/share/backgrounds/orbita

krok() { printf '\n\033[1;35m▸ %s\033[0m\n' "$*"; }
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; }
uwaga() { printf '  \033[33m!\033[0m %s\n' "$*"; }

if [ "$(id -u)" -eq 0 ]; then
  echo "Uruchom jako zwykły użytkownik (bez sudo) – o hasło zapytam sam, kiedy trzeba."
  exit 1
fi
case "${XDG_CURRENT_DESKTOP:-}" in
  *GNOME*) ;;
  *) uwaga "To nie wygląda na sesję GNOME (XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-brak}). Kolory aplikacji i tapety i tak ustawię." ;;
esac
command -v gsettings >/dev/null || { echo "Brak gsettings – to nie jest pulpit GNOME/GTK."; exit 1; }

# ---------------------------------------------------------------- pakiety
krok "Pakiety: ikony Papirus, czcionka Inter, motyw GTK3, rozszerzenie User Themes"
if command -v pacman >/dev/null; then
  PK="papirus-icon-theme inter-font adw-gtk-theme gnome-shell-extensions glib2-devel plymouth"
  if ! sudo pacman -S --needed --noconfirm $PK; then
    for p in $PK; do sudo pacman -S --needed --noconfirm "$p" >/dev/null 2>&1 && ok "$p" || uwaga "nie udało się: $p"; done
  fi
elif command -v apt-get >/dev/null; then
  sudo apt-get update -qq || true
  for p in papirus-icon-theme fonts-inter adw-gtk3 gnome-shell-extensions libglib2.0-bin libglib2.0-dev-bin plymouth plymouth-label; do
    sudo apt-get install -y -qq "$p" >/dev/null 2>&1 && ok "$p" || uwaga "brak w repozytorium: $p"
  done
elif command -v dnf >/dev/null; then
  for p in papirus-icon-theme rsms-inter-fonts adw-gtk3-theme gnome-shell-extension-user-theme glib2-devel plymouth-plugin-script plymouth-plugin-label; do
    sudo dnf install -y -q "$p" >/dev/null 2>&1 && ok "$p" || uwaga "brak w repozytorium: $p"
  done
elif command -v zypper >/dev/null; then
  for p in papirus-icon-theme google-inter-fonts gnome-shell-extension-user-theme glib2-tools plymouth-plugin-script plymouth-plugin-label; do
    sudo zypper -q --non-interactive install "$p" >/dev/null 2>&1 && ok "$p" || uwaga "brak w repozytorium: $p"
  done
else
  uwaga "Nieznany menedżer pakietów – instaluję tylko kolory, tapety i ekran logowania."
fi

# fioletowe foldery w Papirusie (oficjalny skrypt Papirus)
if [ -d /usr/share/icons/Papirus-Dark ]; then
  if curl -fsSL https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/master/papirus-folders -o /tmp/papirus-folders.$$; then
    sudo bash /tmp/papirus-folders.$$ -C violet --theme Papirus-Dark >/dev/null 2>&1 && ok "fioletowe foldery" || uwaga "foldery zostały domyślne"
    rm -f /tmp/papirus-folders.$$
  fi
fi

# kursor Bibata (z wydań na GitHubie, do katalogu domowego)
if [ ! -d "$DANE/icons/Bibata-Modern-Classic" ] && [ ! -d /usr/share/icons/Bibata-Modern-Classic ]; then
  mkdir -p "$DANE/icons"
  if curl -fsSL https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Classic.tar.xz | tar -xJ -C "$DANE/icons" 2>/dev/null; then
    ok "kursor Bibata"
  else
    uwaga "kursor Bibata niedostępny – zostaje obecny"
  fi
fi

# ---------------------------------------------------------------- pliki systemowe
krok "Tapety i ekran logowania (hasło do sudo)"
sudo install -d "$T" /usr/share/orbita-motyw /usr/share/gnome-background-properties
sudo install -m 644 "$R"/tapety/orbita.jpg "$R"/tapety/orbita-swieta.jpg "$R"/tapety/orbita-logowanie.jpg "$R"/tapety/orbita-logo.png "$T/"
sudo install -m 644 "$D/orbita-tla.xml" /usr/share/gnome-background-properties/orbita.xml
sudo install -m 644 "$D/gdm.css" /usr/share/orbita-motyw/gdm.css
sudo install -m 755 "$D/orbita-gdm" /usr/local/bin/orbita-gdm
ok "tapety w Ustawieniach → Wygląd"

if [ -f /usr/share/gnome-shell/gnome-shell-theme.gresource ] && { command -v gdm >/dev/null || [ -x /usr/bin/gdm ] || [ -x /usr/sbin/gdm3 ] || systemctl is-enabled gdm >/dev/null 2>&1; }; then
  if sudo /usr/local/bin/orbita-gdm zastosuj; then
    ok "ekran logowania"
    if [ -d /etc/pacman.d ]; then
      sudo install -D -m 644 "$D/orbita-gdm.hook" /etc/pacman.d/hooks/orbita-gdm.hook && ok "po aktualizacji GNOME motyw wróci sam (hook pacmana)"
    elif [ -d /etc/apt/apt.conf.d ]; then
      echo 'DPkg::Post-Invoke { "if [ -x /usr/local/bin/orbita-gdm ]; then /usr/local/bin/orbita-gdm zastosuj >/dev/null 2>&1 || true; fi"; };' | sudo tee /etc/apt/apt.conf.d/99orbita-gdm >/dev/null
      ok "po aktualizacji GNOME motyw wróci sam (apt)"
    else
      uwaga "po aktualizacji GNOME uruchom: sudo orbita-gdm zastosuj"
    fi
  else
    uwaga "ekran logowania bez zmian (szczegóły wyżej)"
  fi
  # GDM: ciemny, fioletowy akcent, logo Orbity
  sudo install -D -m 644 "$D/90-orbita" /etc/dconf/db/gdm.d/90-orbita
  if ! grep -qs 'system-db:gdm' /etc/dconf/profile/gdm /usr/share/dconf/profile/gdm; then
    printf 'user-db:user\nsystem-db:gdm\nfile-db:/usr/share/gdm/greeter-dconf-defaults\n' | sudo tee /etc/dconf/profile/gdm >/dev/null
  fi
  command -v dconf >/dev/null && sudo dconf update && ok "logo i kolory na ekranie logowania"
else
  uwaga "Nie widzę GDM – pomijam ekran logowania."
fi

# ---------------------------------------------------------------- start systemu
krok "Ekran startu systemu (animacja Plymouth) i menu GRUB"
if [ -d "$R/start" ]; then
  sudo install -d /usr/share/orbita-motyw/start/plymouth /usr/share/orbita-motyw/start/grub
  sudo install -m 644 "$R"/start/plymouth/* /usr/share/orbita-motyw/start/plymouth/
  sudo install -m 644 "$R"/start/grub/* /usr/share/orbita-motyw/start/grub/
  sudo install -m 755 "$D/orbita-start" /usr/local/bin/orbita-start
  if sudo /usr/local/bin/orbita-start zastosuj; then
    ok "animacja Orbity przy włączaniu i wyłączaniu komputera"
  else
    uwaga "ekran startu bez zmian (szczegóły wyżej) – reszta motywu działa"
  fi
fi

# ---------------------------------------------------------------- ustawienia użytkownika
krok "Wygląd pulpitu"
mkdir -p "$(dirname "$KOPIA")"
zapisz_kopie=0
[ -f "$KOPIA" ] || zapisz_kopie=1
ustaw() {  # schema klucz wartość – zapamiętuje poprzednią wartość (raz) i ustawia nową
  local s=$1 k=$2 v=$3
  gsettings writable "$s" "$k" >/dev/null 2>&1 || return 0
  if [ $zapisz_kopie -eq 1 ]; then
    local stara
    stara=$(gsettings get "$s" "$k")
    printf '%s\t%s\t%s\n' "$s" "$k" "$stara" >> "$KOPIA"
  fi
  gsettings set "$s" "$k" "$v" 2>/dev/null || uwaga "nie ustawiłem $s $k"
}
TAPETA="file://$T/orbita.jpg"
case "$(date +%m%d)" in 12[0-3][0-9]|010[1-6]) TAPETA="file://$T/orbita-swieta.jpg" ;; esac
ustaw org.gnome.desktop.background picture-uri "$TAPETA"
ustaw org.gnome.desktop.background picture-uri-dark "$TAPETA"
ustaw org.gnome.desktop.background picture-options "zoom"
ustaw org.gnome.desktop.screensaver picture-uri "$TAPETA"
ustaw org.gnome.desktop.interface color-scheme "prefer-dark"
ustaw org.gnome.desktop.interface accent-color "purple"
[ -d /usr/share/themes/adw-gtk3-dark ] && ustaw org.gnome.desktop.interface gtk-theme "adw-gtk3-dark"
[ -d /usr/share/icons/Papirus-Dark ] && ustaw org.gnome.desktop.interface icon-theme "Papirus-Dark"
{ [ -d "$DANE/icons/Bibata-Modern-Classic" ] || [ -d /usr/share/icons/Bibata-Modern-Classic ]; } && ustaw org.gnome.desktop.interface cursor-theme "Bibata-Modern-Classic"
if fc-list 2>/dev/null | grep -i 'Inter' >/dev/null; then
  ustaw org.gnome.desktop.interface font-name "Inter 11"
  ustaw org.gnome.desktop.interface document-font-name "Inter 11"
fi
ok "tapeta, ciemny tryb, fioletowy akcent, ikony, kursor, czcionka"

# kolory aplikacji (blok Orbity – reszta Twojego gtk.css zostaje)
for v in gtk-4.0 gtk-3.0; do
  f="$KONF/$v/gtk.css"
  mkdir -p "$KONF/$v"
  if [ -f "$f" ]; then
    awk -v p="$POCZ" -v k="$KON" '$0==p{s=1;next} $0==k{s=0;next} !s' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  fi
  { echo "$POCZ"; cat "$D/gtk.css"; echo "$KON"; } >> "$f"
done
ok "kolory aplikacji GTK4 / libadwaita i GTK3"

# górny pasek, menu, dok (rozszerzenie User Themes)
SH="$DANE/themes/Orbita/gnome-shell"
mkdir -p "$SH"
BAZA=gnome-shell.css
if command -v gresource >/dev/null && [ -f /usr/share/gnome-shell/gnome-shell-theme.gresource ]; then
  gresource list /usr/share/gnome-shell/gnome-shell-theme.gresource | grep '/gnome-shell-dark.css$' >/dev/null && BAZA=gnome-shell-dark.css
fi
{ echo "@import url(\"resource:///org/gnome/shell/theme/$BAZA\");"; echo; cat "$D/gnome-shell.css"; } > "$SH/gnome-shell.css"
UUID=user-theme@gnome-shell-extensions.gcampax.github.com
if gsettings list-schemas 2>/dev/null | grep '^org.gnome.shell$' >/dev/null; then
  lista=$(gsettings get org.gnome.shell enabled-extensions)
  if ! echo "$lista" | grep -F "$UUID" >/dev/null; then
    case "$lista" in
      "@as []"|"[]") nowa="['$UUID']" ;;
      *) nowa="${lista%]}, '$UUID']" ;;
    esac
    ustaw org.gnome.shell enabled-extensions "$nowa"
  fi
  if gsettings list-schemas | grep '^org.gnome.shell.extensions.user-theme$' >/dev/null; then
    ustaw org.gnome.shell.extensions.user-theme name "Orbita"
    ok "górny pasek, menu i dok"
  else
    uwaga "brak rozszerzenia User Themes – górny pasek zostaje domyślny"
  fi
fi

# ikona aplikacji Orbita bez ciemnego kwadratu (planeta na przezroczystym tle)
for s in 256 512; do
  install -D -m 644 "$R/tapety/orbita-ikona-$s.png" "$DANE/icons/hicolor/${s}x${s}/apps/pl.webdroonix.orbita.png"
done
gtk-update-icon-cache -q -t "$DANE/icons/hicolor" >/dev/null 2>&1 || true
ok "ikona Orbity bez tła"

# terminal (Ptyxis): paleta Orbita
PAL="$DANE/org.gnome.Ptyxis/palettes"
mkdir -p "$PAL" && cp "$D/orbita.palette" "$PAL/orbita.palette"
if gsettings list-schemas 2>/dev/null | grep '^org.gnome.Ptyxis$' >/dev/null; then
  uuid=$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'")
  if [ -n "$uuid" ]; then
    gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" palette-id 'orbita' 2>/dev/null && ok "kolory terminala Ptyxis"
  fi
fi

# świąteczna tapeta sama w grudniu
mkdir -p "$HOME/.local/bin" "$KONF/systemd/user"
install -m 755 "$D/orbita-motyw" "$HOME/.local/bin/orbita-motyw"
cat > "$KONF/systemd/user/orbita-swieta.service" <<EOF
[Unit]
Description=Orbita: świąteczna tapeta od 1 grudnia do 6 stycznia

[Service]
Type=oneshot
ExecStart=%h/.local/bin/orbita-motyw swieta-auto
EOF
cat > "$KONF/systemd/user/orbita-swieta.timer" <<'EOF'
[Unit]
Description=Orbita: sprawdzaj codziennie, czy są święta

[Timer]
OnStartupSec=1min
OnCalendar=daily
Persistent=true

[Install]
WantedBy=timers.target
EOF
if systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now orbita-swieta.timer >/dev/null 2>&1; then
  ok "świąteczna tapeta włączy się sama 1 grudnia i wyłączy po Trzech Królach"
fi

echo
printf '\033[1;32mGotowe!\033[0m Wyloguj się i zaloguj ponownie – górny pasek i ekran logowania zmienią się dopiero wtedy.\n'
echo "Odinstalowanie (wszystko wraca jak było):  ~/.local/bin/orbita-motyw usun"
