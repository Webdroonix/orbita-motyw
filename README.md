# Orbita – motyw GNOME

Wygląd aplikacji [Orbita](https://webdroonix.github.io/orbita-wydania/) na całym pulpicie GNOME i ekranie logowania.

```bash
curl -fsSL https://webdroonix.github.io/orbita-motyw/instaluj.sh | bash
```

Podgląd: **https://webdroonix.github.io/orbita-motyw/**

- tapeta (od 1 grudnia do 6 stycznia sama zmienia się na świąteczną),
- kolory aplikacji GTK4 / libadwaita i GTK3 (adw-gtk3),
- górny pasek, menu, dok, powiadomienia (rozszerzenie User Themes),
- ekran logowania GDM: tło, logo, ciemny tryb; po aktualizacji GNOME wraca sam (hook pacmana / apt),
- ikony Papirus z fioletowymi folderami, kursor Bibata, czcionka Inter, kolory terminala Ptyxis.

Odinstalowanie (wszystko wraca jak było): `~/.local/bin/orbita-motyw usun`

Każda zmiana jest testowana na czystym Archu z GNOME i GDM (instalacja, aktualizacja GNOME, przywracanie, odinstalowanie).

© 2026 Webdroonix · czcionki Sora i Inter: SIL Open Font License
