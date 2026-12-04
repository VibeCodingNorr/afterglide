<p align="center">
  <img src="gui/icons-app/afterglide.svg" width="112" alt="Afterglide-Symbol">
</p>

# Afterglide

Bewegte Hintergründe für **KDE Plasma 6**, auf dem Desktop, dem Sperrbildschirm und dem
Anmeldebildschirm. Wie bei macOS läuft das Bild auf dem Sperrbildschirm, und sobald du dein Passwort
eingibst oder entsperrst, **blendet die Bewegung weich in ein Standbild über**.

Abspielen lässt sich jedes Video, ob Meeresbrandung, Rauch oder Wolken. Ohne Video gibt es
**Live-Wasser**, das deine Grafikkarte in Echtzeit berechnet. Eine Begleit-App macht aus
heruntergeladenen Clips nahtlose Schleifen und stellt alles mit wenigen Klicks ein.

![Übersicht](docs/overview.png)

## Funktionen

- **Standbild statt Dauerbewegung**
  - Sperrbildschirm: Sobald der Passwort-Dialog erscheint, bleibt der Hintergrund sofort stehen und
    läuft weiter, wenn der Dialog ausblendet. Bei mehreren Bildschirmen geschieht das auf allen
    gleichzeitig.
  - Desktop: Nach dem Anmelden oder Entsperren läuft das Video an derselben Stelle weiter, an der es
    auf dem Sperrbildschirm war, und blendet nach gut einer Sekunde in ein Standbild über. Das spart
    Strom.
  - Keine Zeitlupe: Das Video läuft immer in normalem Tempo. Auf dem Desktop blendet darüber ein
    festgehaltenes Bild ein, erst danach hält die Wiedergabe an.
- **Nahtlose Schleifen** auf zwei Arten, ohne Ton und passend zur Auflösung deines Bildschirms:
  - **Überblenden:** Das Ende blendet weich in den Anfang über. Gut für Wasser, Schnee und Regen.
  - **Pendel:** Der Clip läuft vorwärts und dann rückwärts zurück. Es sind nie zwei Bilder
    übereinander zu sehen. Gut für Wolken, Rauch und Nebel, deren Anfang und Ende sehr verschieden
    aussehen.
- **Live-Wasser:** Ein Shader mit Wellen, Lichtmustern am Grund und Sonnenreflexen. Es braucht kein
  Video und hat keine sichtbare Schleife. Farben und Wellengröße sind einstellbar, vier Vorlagen sind
  dabei.
- **Synchron:** Sperrbildschirm und Desktop berechnen die Stelle im Video aus der Uhrzeit. Deshalb
  gibt es beim Entsperren keinen Sprung.
- **Begleit-App** im CachyOS-Stil mit
  - **Übersicht:** Quelle für Desktop, Sperr- und Anmeldebildschirm wählen, Sperrbildschirm testen
  - **Videos:** Bibliothek mit Vorschau beim Darüberfahren, Import mit Fortschrittsanzeige
  - **Verhalten:** Tempo, Standbild nach dem Entsperren und beim Passwort-Dialog
  - **Live-Wasser:** Farben, Vorlagen und Wellengröße mit Live-Vorschau
  - **Plugin:** installierte Versionen, Aktualisieren mit einem Klick

| Videos | Verhalten | Live-Wasser |
|---|---|---|
| ![Videos](docs/videos.png) | ![Verhalten](docs/behavior.png) | ![Live-Wasser](docs/water.png) |

## Voraussetzungen

- KDE Plasma 6 (getestet mit Plasma 6.8 unter Wayland und dem Plasma Login Manager auf CachyOS)
- Laufzeit: `qt6-multimedia` mit `qt6-multimedia-ffmpeg`, `ffmpeg`, `kpackagetool6`
- Zum Bauen: `cmake`, `ninja`, `gcc`, `qt6-base`, `qt6-declarative`, `qt6-shadertools`, `qt6-svg`,
  `kconfig`

Unter Arch und CachyOS:

```sh
sudo pacman -S --needed cmake ninja gcc qt6-base qt6-declarative qt6-multimedia qt6-multimedia-ffmpeg \
    qt6-shadertools qt6-svg kconfig ffmpeg
```

## Installation

```sh
git clone https://github.com/VibeCodingNorr/afterglide.git
cd afterglide
./install.sh
```

`install.sh` installiert alles für deinen Benutzer, ohne Root-Rechte:

| Was | Wohin |
|---|---|
| Plasma-Plugin | `~/.local/share/plasma/wallpapers/io.github.vibecodingnorr.afterglide` |
| App | `~/.local/bin/afterglide`, im Startmenü als „Afterglide“ |
| Plugin-Dateien für die App | `~/.local/share/afterglide` |
| Videobibliothek | `~/Videos/afterglide` (wird beim ersten Start angelegt) |

Entfernen mit `./uninstall.sh`. Mit `./uninstall.sh --system` werden auch die Dateien für den
Anmeldebildschirm entfernt. Deine Videos bleiben in beiden Fällen erhalten.

## Benutzung

1. **Video besorgen:** zum Beispiel kostenlos von [Pixabay](https://pixabay.com/videos/) oder
   [Pexels](https://www.pexels.com/videos/). Clips mit **fester Kamera** ergeben unsichtbare
   Schleifen. Bewegt sich die Kamera, sind während der Überblendung kurz zwei Bilder übereinander zu
   sehen.
2. **Importieren:** In Afterglide unter *Videos* die Art der Schleife wählen (*Überblenden* mit 2 bis
   8 Sekunden oder *Pendel*) und auf *Video importieren …* klicken. Die fertige Schleife landet in
   `~/Videos/afterglide`. Ist der Clip schon in der Bibliothek, fragt die App, ob sie die vorhandene
   Schleife ersetzen oder eine zusätzliche anlegen soll.
3. **Ändern:** Passt die Art nicht zum Motiv, klickst du auf der Video-Karte auf *Schleife ändern …*.
   Die App erzeugt die Schleife aus dem Original-Clip neu und ersetzt die Datei. Dafür muss das
   Original noch vorhanden sein: Die App merkt es sich beim Import, bei älteren Schleifen sucht sie
   eine gleichnamige Datei in `~/Downloads` und `~/Videos`.
4. **Anwenden:** Unter *Übersicht* für Desktop und Sperrbildschirm die Quelle wählen und
   *Anwenden* klicken. *Aus* stellt deinen vorherigen Hintergrund wieder her.
5. **Testen:** *Sperrbildschirm testen* öffnet eine Vorschau, die dich nicht wirklich aussperrt.

Import ohne Fenster, zum Beispiel für Skripte:

```sh
afterglide --import ~/Downloads/clip.mp4 3        # 3 Sekunden Überblendung
afterglide --import ~/Downloads/clip.mp4 pendel   # vorwärts und rückwärts
afterglide --reloop ~/Videos/afterglide/clip-loop.mp4 pendel   # vorhandene Schleife neu erzeugen
```

### Anmeldebildschirm

Der Plasma Login Manager läuft als eigener Systembenutzer und sieht weder Plugins noch Videos aus
deinem Benutzerordner. *Einrichten …* auf der Übersicht installiert deshalb das Plugin systemweit,
kopiert das gewählte Video nach `/usr/share/wallpapers/afterglide` und stellt den Anmeldebildschirm in
`/etc/plasmalogin.conf` auf Afterglide um. Dafür fragt es nach dem Administrator-Passwort. Zu sehen
ist es ab dem nächsten Abmelden.

Die Seite *Anmeldebildschirm* der Systemeinstellungen bietet nur eine feste Liste von Hintergründen
an, Afterglide gehört nicht dazu. Dort kannst du aber jederzeit zurück zu einem Bild wechseln. Die
vorherige `/etc/plasmalogin.conf` sichert das Skript als `/etc/plasmalogin.conf.afterglide-backup`,
`./uninstall.sh --system` stellt sie wieder her.

Ohne App geht das auch direkt:

```sh
pkexec ~/.local/share/afterglide/install-login.sh ~/Videos/afterglide/meine-schleife.mp4
```

### Nur das Plugin

Das Plugin funktioniert auch ohne App: *Rechtsklick auf den Desktop → Desktop und Hintergrundbild
einrichten → Afterglide*. Dort kannst du Quelle, Video, Tempo und das Verhalten einstellen. Für den
Sperrbildschirm geht es genauso unter *Systemeinstellungen → Sperrbildschirm*.

## So funktioniert es

- **Plugin** (`package/`): ein QML-Hintergrund-Plugin für Plasma. Videos spielt es über Qt Multimedia
  ab, das Live-Wasser ist ein Fragment-Shader (`src/water.glsl`), den `build.sh` mit `qsb` übersetzt.
- **Anhalten:** Auf dem Desktop hält das Plugin das aktuelle Bild fest (`ShaderEffectSource`) und
  blendet es über das laufende Video ein. Ist es ganz sichtbar, pausiert die Wiedergabe darunter. Auf
  dem Sperrbildschirm pausiert es sofort. Den
  Desktop weckt das D-Bus-Signal `org.freedesktop.ScreenSaver.ActiveChanged`. Auf dem Sperrbildschirm
  reagiert das Plugin auf den Zustand des Passwort-Dialogs. Alle Fenster des Sperrbildschirms teilen
  sich einen gemeinsamen Zustand, deshalb halten alle Bildschirme zusammen an.
- **App** (`gui/`): C++ und Qt Quick. Den Desktop stellt sie über Plasmas Skript-Schnittstelle
  (`org.kde.PlasmaShell.evaluateScript`) ein, den Sperrbildschirm über `kscreenlockerrc`. Schleifen
  erzeugt sie mit `ffmpeg`: Überblenden mit dem Filter `xfade`, Pendel mit `reverse`. Weil `reverse`
  den ganzen Clip im Arbeitsspeicher hält, entsteht der Rückwärts-Teil in 2-Sekunden-Stücken, die auf
  ganze Bilder geschnitten sind.

Eine Vorschau des Live-Wassers im Browser entsteht mit `./build.sh` als `preview.html`.

## Lizenz

[GPL-3.0-or-later](LICENSE). Die Symbole in `gui/icons/` stammen aus
[Google Material Symbols](https://github.com/google/material-design-icons) (Apache License 2.0,
siehe [gui/icons/LICENSE.md](gui/icons/LICENSE.md)).

Das Video in den Screenshots stammt von [Pixabay](https://pixabay.com/videos/) und ist nicht Teil des
Repositorys.
