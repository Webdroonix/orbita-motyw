# Orbita – motyw GNOME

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

© 2026 Webdroonix · czcionki Sora i Inter: SIL Open Font License
