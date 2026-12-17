# Orbita – motyw GNOME (i Windows)

Wygląd aplikacji [Orbita](https://webdroonix.github.io/orbita-wydania/) na całym pulpicie GNOME i ekranie logowania.

```bash
curl -fsSL https://webdroonix.github.io/orbita-motyw/instaluj.sh | bash
```

Podgląd: **https://webdroonix.github.io/orbita-motyw/**

- tapeta (od 1 grudnia do 6 stycznia sama zmienia się na świąteczną),
- kolory aplikacji GTK4 / libadwaita i GTK3 (adw-gtk3),
- górny pasek, menu, dok, powiadomienia (rozszerzenie User Themes),
- start systemu: animacja Plymouth (planeta, krążący księżyc, pasek postępu, okno hasła do dysku) i motyw menu GRUB;
  skrypt `orbita-start` sam dopisuje hook `plymouth` w mkinitcpio (albo moduł dracut) i `quiet splash` w GRUB / systemd-boot,
  zapisuje każdą zmianę i przy odinstalowaniu cofa dokładnie ją; jeśli przebudowa initramfs się nie uda, od razu wszystko przywraca,
- ekran logowania GDM: tło, logo z planetą bez tła, ciemny tryb; po aktualizacji GNOME wraca sam (hook pacmana / apt),
- ikony Papirus z fioletowymi folderami, kursor Bibata, czcionka Inter, kolory terminala Ptyxis.

Odinstalowanie (wszystko wraca jak było): `~/.local/bin/orbita-motyw usun`

Każda zmiana jest testowana na czystym Archu z GNOME, GDM, jądrem i GRUB-em: instalacja, animacja w prawdziwym initramfs,
menu GRUB uruchomione w QEMU, aktualizacja GNOME, przywracanie i odinstalowanie (pliki systemowe wracają bajt w bajt).

## Windows 10 / 11

```powershell
irm https://webdroonix.github.io/orbita-motyw/windows.ps1 | iex
```

Bez uprawnień administratora, tylko dla bieżącego użytkownika: tapeta i ekran blokady (świąteczne od 1 grudnia do 6 stycznia, zadanie w Harmonogramie),
ciemny tryb, fioletowy akcent (pasek zadań, Start, paski okien), kursor Bibata, kolory Windows Terminal (fragment – `settings.json` nietknięty),
motyw „Orbita” w Ustawieniach, powitanie przy włączaniu (planeta z księżycem, „Dzień dobry”, dźwięk; `orbita-motyw.ps1 powitanie wylacz`). Przed zmianą zapisuje stare ustawienia; odinstalowanie przywraca je co do wartości:
`powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Orbita\motyw\orbita-motyw.ps1" usun`.
Opcjonalnie logo Orbity przy uruchamianiu komputera (zamiast logo producenta, przez [HackBGRT](https://github.com/Metabolix/HackBGRT) 2.6.0 sprawdzany SHA-256): `orbita-motyw.ps1 rozruch wlacz` / `rozruch wylacz` – odmawia przy BitLockerze, przy Secure Boot wymaga jednorazowego potwierdzenia w MOK Managerze.
Każda zmiana jest testowana na czystym Windowsie w GitHub Actions (instalacja, ponowna instalacja, odinstalowanie).

© 2026 Webdroonix · czcionki Sora i Inter: SIL Open Font License
