<p align="center">
  <img src="gui/icons-app/afterglide.svg" width="112" alt="Afterglide-Symbol">
</p>

# Afterglide

Bewegte Hintergründe für **KDE Plasma 6**, auf dem Desktop, dem Sperrbildschirm und dem
Anmeldebildschirm. Wie bei macOS läuft das Bild auf dem Sperrbildschirm, und sobald du dein Passwort
eingibst oder entsperrst, **gleitet die Bewegung sanft zum Standbild aus**.

Abspielen lässt sich jedes Video, ob Meeresbrandung, Rauch oder Wolken. Ohne Video gibt es
**Live-Wasser**, das deine Grafikkarte in Echtzeit berechnet. Eine Begleit-App macht aus
heruntergeladenen Clips nahtlose Schleifen und stellt alles mit wenigen Klicks ein.

![Übersicht](docs/overview.png)

## Funktionen

- **Sanftes Ausgleiten statt hartem Stopp**
  - Sperrbildschirm: Sobald der Passwort-Dialog erscheint, bremst der Hintergrund über 3 Sekunden ab
    und läuft wieder an, wenn der Dialog ausblendet. Bei mehreren Bildschirmen geschieht das auf allen
    gleichzeitig.
  - Desktop: Nach dem Anmelden oder Entsperren läuft das Video an derselben Stelle weiter, an der es
    auf dem Sperrbildschirm war, wird langsamer und bleibt als Standbild stehen. Das spart Strom.
  - Ruckelfrei auch in Zeitlupe: Bei niedrigem Tempo blendet jedes neue Videobild weich aus dem
    vorherigen ein, statt sichtbar umzuspringen.
- **Nahtlose Schleifen:** Die App überblendet das Ende eines Clips in seinen Anfang, entfernt den Ton
  und rechnet das Video auf die Auflösung deines Bildschirms herunter.
- **Live-Wasser:** Ein Shader mit Wellen, Lichtmustern am Grund und Sonnenreflexen. Es braucht kein
  Video und hat keine sichtbare Schleife. Farben und Wellengröße sind einstellbar, vier Vorlagen sind
  dabei.
- **Synchron:** Sperrbildschirm und Desktop berechnen die Stelle im Video aus der Uhrzeit. Deshalb
  gibt es beim Entsperren keinen Sprung.
- **Begleit-App** im CachyOS-Stil mit
  - **Übersicht:** Quelle für Desktop, Sperr- und Anmeldebildschirm wählen, Sperrbildschirm testen
  - **Videos:** Bibliothek mit Vorschau beim Darüberfahren, Import mit Fortschrittsanzeige
  - **Verhalten:** Tempo, Ausgleiten nach dem Entsperren, Abbremsen beim Passwort-Dialog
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
2. **Importieren:** In Afterglide auf *Videos → Video importieren …* klicken und die Länge der
   Überblendung wählen (2 bis 8 Sekunden). Die fertige Schleife landet in `~/Videos/afterglide`.
3. **Anwenden:** Unter *Übersicht* für Desktop und Sperrbildschirm die Quelle wählen und
   *Anwenden* klicken. *Aus* stellt deinen vorherigen Hintergrund wieder her.
4. **Testen:** *Sperrbildschirm testen* öffnet eine Vorschau, die dich nicht wirklich aussperrt.

Import ohne Fenster, zum Beispiel für Skripte:

```sh
afterglide --import ~/Downloads/clip.mp4 3   # 3 Sekunden Überblendung
```

### Anmeldebildschirm

Der Plasma Login Manager läuft als eigener Systembenutzer und sieht weder Plugins noch Videos aus
deinem Benutzerordner. *Einrichten …* auf der Übersicht installiert deshalb das Plugin systemweit und
kopiert das gewählte Video nach `/usr/share/wallpapers/afterglide`. Dafür fragt es nach dem
Administrator-Passwort. Danach öffnen sich die Systemeinstellungen. Dort wählst du unter
*Anmeldebildschirm* den Hintergrund-Typ „Afterglide“ und das Video aus diesem Ordner.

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
- **Ausgleiten:** Ein Wert für die Bewegung läuft mit weichen Übergängen von 1 auf 0 und steuert die
  Abspielgeschwindigkeit. Den Desktop weckt das D-Bus-Signal `org.freedesktop.ScreenSaver.ActiveChanged`.
  Auf dem Sperrbildschirm reagiert das Plugin auf den Zustand des Passwort-Dialogs. Alle Fenster des
  Sperrbildschirms teilen sich einen gemeinsamen Zustand, deshalb bremsen alle Bildschirme zusammen.
- **Weiche Zeitlupe:** Ein zweiter Shader (`src/blend.frag`) mischt jedes neue Videobild mit dem
  vorherigen Ergebnis. Die Mischdauer richtet sich nach dem Tempo. Bei voller Geschwindigkeit ist der
  Effekt aus, im Stillstand wird er abgeschaltet.
- **App** (`gui/`): C++ und Qt Quick. Den Desktop stellt sie über Plasmas Skript-Schnittstelle
  (`org.kde.PlasmaShell.evaluateScript`) ein, den Sperrbildschirm über `kscreenlockerrc`. Schleifen
  erzeugt sie mit `ffmpeg` (Filter `xfade`).

Eine Vorschau des Live-Wassers im Browser entsteht mit `./build.sh` als `preview.html`.

## Lizenz

[GPL-3.0-or-later](LICENSE). Die Symbole in `gui/icons/` stammen aus
[Google Material Symbols](https://github.com/google/material-design-icons) (Apache License 2.0,
siehe [gui/icons/LICENSE.md](gui/icons/LICENSE.md)).

Das Video in den Screenshots stammt von [Pixabay](https://pixabay.com/videos/) und ist nicht Teil des
Repositorys.
