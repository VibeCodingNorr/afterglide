# Änderungen

Alle nennenswerten Änderungen an Afterglide. App und Plasma-Plugin haben eine gemeinsame
Versionsnummer. Sie steht in `package/metadata.json`, die App übernimmt sie beim Bauen.

## [1.5] – 2026-12-04

### Hinzugefügt
- **Pendel-Schleife beim Import.** Der Clip läuft vorwärts und dann rückwärts zurück, ohne
  Überblendung. Damit gibt es keine Geisterbilder bei Clips, deren Anfang und Ende sehr verschieden
  aussehen, etwa ziehende Wolken oder Rauch. In der App als Wahl *Pendel* neben den
  Überblendungs-Längen, auf der Kommandozeile mit `afterglide --import <datei> pendel`.
- Der Hinweis unter dem Import erklärt, welche Art zu welchem Motiv passt.
- **Schleife ändern** auf jeder Video-Karte: erzeugt eine vorhandene Schleife aus ihrem Original neu,
  als Überblendung oder Pendel, und ersetzt die Datei. Läuft das Video auf dem Desktop, lädt Plasma
  die neue Version sofort. Auf der Kommandozeile: `afterglide --reloop <schleife> <art>`.
- **Doppelte Importe werden erkannt.** Gibt es aus einem Clip schon eine Schleife in derselben Art,
  meldet die App das nur. In einer anderen Art fragt sie, ob sie die vorhandene Schleife ersetzen
  oder eine zusätzliche anlegen soll.
- Die Video-Karten zeigen die Art der Schleife. Neue Schleifen merken sich ihr Original und ihre Art
  im Video selbst; bei älteren wird beides aus Dateiname und Länge erschlossen.

### Geändert
- **Anmeldebildschirm wird jetzt wirklich umgestellt.** Die Systemeinstellungen bieten nur eine feste
  Liste von Hintergründen an, Afterglide ließ sich dort nie auswählen. `install-login.sh` schreibt die
  Einstellung deshalb selbst nach `/etc/plasmalogin.conf` und sichert die vorherige Datei.
  `uninstall.sh --system` stellt sie wieder her.
- Die App zeigt ihre Version richtig an. Bisher stand dort immer „1.0“; jetzt übernimmt sie die
  gemeinsame Version aus `package/metadata.json`.
- **Sperrbildschirm hält sofort an.** Beim Passwort-Dialog bleibt das Bild direkt stehen statt in
  1,5 Sekunden überzublenden, und läuft beim Ausblenden des Dialogs direkt weiter. Auf dem Desktop
  bleibt das weiche Überblenden nach dem Entsperren.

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

[1.5]: https://github.com/VibeCodingNorr/afterglide/compare/f1195ca...main
[1.4]: https://github.com/VibeCodingNorr/afterglide/compare/7541db7...f1195ca
[1.3]: https://github.com/VibeCodingNorr/afterglide/commit/7541db7
