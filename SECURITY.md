# Sicherheit

## Sicherheitslücken melden

Bitte melde Sicherheitslücken **nicht** als öffentliches Issue, sondern vertraulich über
[Sicherheitslücke melden](https://github.com/VibeCodingNorr/afterglide/security/advisories/new)
(Reiter *Security* → *Report a vulnerability*).

Hilfreich sind eine kurze Beschreibung, die Schritte zum Nachstellen und deine Plasma-Version.
Du bekommst in der Regel innerhalb einer Woche eine Antwort.

## Unterstützte Versionen

Sicherheitskorrekturen gibt es nur für den aktuellen Stand von `main`.

## Worauf besonders zu achten ist

Afterglide läuft an Stellen, an denen Fehler mehr Gewicht haben als in einer normalen App:

- **`install-login.sh`** läuft mit Root-Rechten (über `pkexec`). Es installiert das Plugin nach
  `/usr/share/plasma/wallpapers` und kopiert ein Video nach `/usr/share/wallpapers/afterglide`.
- **Das Plugin** läuft im Sperrbildschirm (`kscreenlocker_greet`) und im Anmeldebildschirm
  (Benutzer `plasmalogin`). Es darf weder die Passworteingabe beeinflussen noch das Entsperren
  verhindern.
- **Die App** ruft `ffmpeg` und `ffprobe` mit Dateien auf, die du auswählst. Videos aus unbekannten
  Quellen werden damit von ffmpeg gelesen.
