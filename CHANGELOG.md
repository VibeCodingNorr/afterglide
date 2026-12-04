# Änderungen

Alle nennenswerten Änderungen an Afterglide. Die Versionsnummer ist die des Plasma-Plugins
(`package/metadata.json`).

## [1.4] – 2026-12-04

### Geändert
- **Standbild durch Überblenden statt Zeitlupe.** Das Video läuft immer in normalem Tempo. Zum
  Anhalten blendet ein festgehaltenes Bild in 1,5 Sekunden darüber ein, erst danach pausiert die
  Wiedergabe. Beim Weiterlaufen blendet es in 1 Sekunde wieder aus. Das Abbremsen wirkte vor allem
  bei Schnee und Wolken unnatürlich.
- Auf dem Desktop läuft das Video nach dem Entsperren gut eine Sekunde weiter, bevor es ins
  Standbild überblendet.
- Neues App-Symbol im CachyOS-Stil: ein Bildschirm aus Facetten mit einer Welle und drei Blasen.
- Texte in App, Plugin-Einstellungen und README beschreiben das Überblenden.

### Entfernt
- Der Shader `src/blend.frag`, der die Zeitlupe geglättet hat.

### Sicherheit
- `SECURITY.md` beschreibt, wie man Sicherheitslücken vertraulich meldet.

## [1.3] – 2026-12-04

Erste Veröffentlichung auf GitHub.

### Hinzugefügt
- Plasma-Plugin für Desktop, Sperrbildschirm und Anmeldebildschirm mit zwei Quellen: Video-Schleife
  oder live berechnetes Wasser.
- Anhalten beim Passwort-Dialog des Sperrbildschirms, auf allen Bildschirmen gleichzeitig.
- Sperrbildschirm und Desktop zeigen dieselbe Stelle im Video, weil sie sie aus der Uhrzeit berechnen.
- Begleit-App (C++ und Qt Quick) mit Übersicht, Videobibliothek, Import nahtloser Schleifen,
  Verhalten, Live-Wasser-Farben und Plugin-Verwaltung.
- `afterglide --import` zum Erzeugen von Schleifen ohne Fenster.
- `install-login.sh` richtet den Plasma Login Manager ein.

[1.4]: https://github.com/VibeCodingNorr/afterglide/compare/7541db7...main
[1.3]: https://github.com/VibeCodingNorr/afterglide/commit/7541db7
