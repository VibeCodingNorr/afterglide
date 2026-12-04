// SPDX-License-Identifier: GPL-3.0-or-later
#include "backend.h"

#include <cmath>

#include <KConfig>
#include <KConfigGroup>

#include <QColor>
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QTimer>
#include <QRegularExpression>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QScreen>
#include <QStandardPaths>

using namespace Qt::StringLiterals;

namespace
{
const QString PluginId = u"io.github.vibecodingnorr.afterglide"_s;
const QStringList VideoFilters = {u"*.mp4"_s, u"*.webm"_s, u"*.mkv"_s, u"*.mov"_s};

QString jsonString(const QString &s)
{
    // JSON-encoded string literal, safe to embed in a Plasma script
    const QByteArray a = QJsonDocument(QJsonArray{s}).toJson(QJsonDocument::Compact);
    return QString::fromUtf8(a.mid(1, a.size() - 2));
}

QString pluginVersion(const QString &dir)
{
    QFile f(dir + u"/metadata.json"_s);
    if (!f.open(QIODevice::ReadOnly))
        return {};
    return QJsonDocument::fromJson(f.readAll()).object().value(u"KPlugin"_s).toObject().value(u"Version"_s).toString();
}

QString videoPathFromConfig(const QVariant &v)
{
    const QString s = v.toString();
    return s.startsWith(u"file://"_s) ? QUrl(s).toLocalFile() : s;
}
} // namespace

Backend::Backend(QObject *parent)
    : QObject(parent)
{
    QDir().mkpath(libraryDir());
    refresh();
}

// Folder that holds package/ and install-login.sh: next to the binary when run
// from the source tree, otherwise the installed copy.
QString Backend::dataDir() const
{
    const QString app = QCoreApplication::applicationDirPath();
    const QStringList candidates = {
        qEnvironmentVariable("AFTERGLIDE_DATA"),
        app + u"/../.."_s,                // gui/build/afterglide -> project root
        app + u"/../share/afterglide"_s,  // ~/.local/bin -> ~/.local/share/afterglide
        QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + u"/afterglide"_s,
    };
    for (const QString &c : candidates)
        if (!c.isEmpty() && QFile::exists(c + u"/package/metadata.json"_s))
            return QDir(c).canonicalPath();
    return {};
}

QString Backend::shaderUrl() const
{
    const QString f = dataDir() + u"/package/contents/shaders/water.frag.qsb"_s;
    return QFile::exists(f) ? QUrl::fromLocalFile(f).toString() : QString();
}

QString Backend::libraryDir() const
{
    return QStandardPaths::writableLocation(QStandardPaths::MoviesLocation) + u"/afterglide"_s;
}

void Backend::refresh()
{
    scanVideos();
    readState();
}

// ---------------------------------------------------------------- videos

QVariantMap Backend::probe(const QString &path) const
{
    QProcess p;
    p.start(u"ffprobe"_s, {u"-v"_s, u"error"_s, u"-select_streams"_s, u"v:0"_s, u"-show_entries"_s,
                           u"stream=width,height,r_frame_rate:format=duration:format_tags=afterglide_source,afterglide_loop"_s, u"-of"_s, u"json"_s, path});
    if (!p.waitForFinished(15000) || p.exitCode() != 0)
        return {};
    const QJsonObject o = QJsonDocument::fromJson(p.readAllStandardOutput()).object();
    const QJsonObject s = o.value(u"streams"_s).toArray().at(0).toObject();
    const QJsonObject tags = o.value(u"format"_s).toObject().value(u"tags"_s).toObject();
    return {
        {u"sourceTag"_s, tags.value(u"afterglide_source"_s).toString()},
        {u"loopTag"_s, tags.value(u"afterglide_loop"_s).toString()},
        {u"width"_s, s.value(u"width"_s).toInt()},
        {u"height"_s, s.value(u"height"_s).toInt()},
        {u"fps"_s, s.value(u"r_frame_rate"_s).toString()},
        {u"duration"_s, o.value(u"format"_s).toObject().value(u"duration"_s).toString().toDouble()},
    };
}

QString Backend::thumbnail(const QString &path)
{
    const QFileInfo fi(path);
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + u"/thumbs"_s;
    QDir().mkpath(dir);
    const QByteArray key = QCryptographicHash::hash((path + QString::number(fi.lastModified().toSecsSinceEpoch())).toUtf8(),
                                                    QCryptographicHash::Sha1).toHex();
    const QString thumb = dir + u'/' + QString::fromLatin1(key) + u".jpg"_s;
    if (!QFile::exists(thumb)) {
        QProcess p;
        p.start(u"ffmpeg"_s, {u"-loglevel"_s, u"error"_s, u"-y"_s, u"-ss"_s, u"2"_s, u"-i"_s, path, u"-frames:v"_s,
                              u"1"_s, u"-vf"_s, u"scale=640:-2"_s, u"-q:v"_s, u"3"_s, thumb});
        p.waitForFinished(20000);
    }
    return QFile::exists(thumb) ? QUrl::fromLocalFile(thumb).toString() : QString();
}

void Backend::scanVideos()
{
    QVariantList list;
    const QFileInfoList files = QDir(libraryDir()).entryInfoList(VideoFilters, QDir::Files, QDir::Name);
    for (const QFileInfo &fi : files) {
        if (fi.fileName().contains(u".part."_s))
            continue;
        const QString key = fi.absoluteFilePath() + QString::number(fi.lastModified().toSecsSinceEpoch());
        if (!m_probeCache.contains(key)) {
            QVariantMap info = probe(fi.absoluteFilePath());
            info[u"thumb"_s] = thumbnail(fi.absoluteFilePath());
            m_probeCache.insert(key, info);
        }
        QVariantMap v = m_probeCache.value(key);
        v[u"path"_s] = fi.absoluteFilePath();
        v[u"name"_s] = fi.completeBaseName();
        v[u"sizeMb"_s] = double(fi.size()) / (1024 * 1024);
        const QString source = findSource(fi.absoluteFilePath(), v);
        v[u"source"_s] = source;
        v[u"sourceName"_s] = source.isEmpty() ? QString() : QFileInfo(source).fileName();
        // Loop type: "pendel", the crossfade in seconds, or "" if unknown.
        QString loop = v.value(u"loopTag"_s).toString();
        if (loop.isEmpty() && !source.isEmpty()) {
            // Older loops carry no tag: the length tells. A crossfade loop is
            // `crossfade` seconds shorter than its clip, a pendulum twice as long.
            const double src = probe(source).value(u"duration"_s).toDouble();
            const double len = v.value(u"duration"_s).toDouble();
            if (src > 0 && len > 1.5 * src)
                loop = u"pendel"_s;
            else if (src > len && src - len <= 10.5)
                loop = QString::number(std::round(src - len));
        }
        v[u"loop"_s] = loop;
        list.append(v);
    }
    m_videos = list;
    Q_EMIT videosChanged();
}

// The clip a loop was made from: from the tag written on import, or for older
// loops a file with the same name (without "-loop"/"-pendel") in Downloads or Videos.
QString Backend::findSource(const QString &loopPath, const QVariantMap &info) const
{
    const QString tagged = info.value(u"sourceTag"_s).toString();
    if (!tagged.isEmpty())
        return QFile::exists(tagged) ? tagged : QString();
    static const QRegularExpression suffix(u"-(loop|pendel)(-\\d+)?$"_s);
    QString base = QFileInfo(loopPath).completeBaseName();
    if (!base.contains(suffix))
        return {};
    base.remove(suffix);
    const QStringList dirs{QStandardPaths::writableLocation(QStandardPaths::DownloadLocation),
                           QStandardPaths::writableLocation(QStandardPaths::MoviesLocation)};
    for (const QString &dir : dirs) {
        for (const QString &ext : VideoFilters) {
            const QString candidate = dir + u'/' + base + ext.mid(1);
            if (candidate != loopPath && QFile::exists(candidate))
                return candidate;
        }
    }
    return {};
}

QVariantList Backend::loopsFrom(const QUrl &file) const
{
    const QString src = QFileInfo(file.isLocalFile() ? file.toLocalFile() : file.toString()).canonicalFilePath();
    QVariantList found;
    if (src.isEmpty())
        return found;
    for (const QVariant &item : std::as_const(m_videos)) {
        const QVariantMap v = item.toMap();
        const QString source = v.value(u"source"_s).toString();
        if (!source.isEmpty() && QFileInfo(source).canonicalFilePath() == src)
            found.append(QVariantMap{{u"path"_s, v.value(u"path"_s)},
                                     {u"name"_s, QFileInfo(v.value(u"path"_s).toString()).fileName()},
                                     {u"loop"_s, v.value(u"loop"_s)}});
    }
    return found;
}

void Backend::reloop(const QString &path, double crossfade)
{
    if (m_busy || QFileInfo(path).absolutePath() != QDir(libraryDir()).absolutePath())
        return;
    QString source;
    for (const QVariant &v : std::as_const(m_videos))
        if (v.toMap().value(u"path"_s) == path)
            source = v.toMap().value(u"source"_s).toString();
    if (source.isEmpty()) {
        Q_EMIT message(u"Das Original dieser Schleife ist nicht mehr vorhanden."_s, true);
        return;
    }
    startLoop(source, crossfade, path);
}

void Backend::deleteVideo(const QString &path)
{
    if (QFileInfo(path).absolutePath() != QDir(libraryDir()).absolutePath())
        return;
    if (m_desktop.value(u"video"_s) == path || m_lock.value(u"video"_s) == path) {
        Q_EMIT message(u"Das Video ist gerade in Benutzung."_s, true);
        return;
    }
    if (QFile::moveToTrash(path) || QFile::remove(path))
        Q_EMIT message(u"Video in den Papierkorb verschoben."_s, false);
    scanVideos();
}

void Backend::openLibraryFolder()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(libraryDir()));
}

// Turns a clip into a seamless loop, scaled to the largest screen, without sound.
// crossfade > 0: the last `crossfade` seconds fade into the beginning.
// crossfade <= 0: pendulum, the clip plays forwards and then backwards. Never
// shows two pictures at once, good for clips whose start and end differ a lot.
void Backend::importVideo(const QUrl &file, double crossfade)
{
    if (m_busy)
        return;
    startLoop(file.isLocalFile() ? file.toLocalFile() : file.toString(), crossfade, {});
}

// Makes the loop from `src` into the library, or in place of `replace` if given.
void Backend::startLoop(const QString &src, double crossfade, const QString &replace)
{
    const QVariantMap info = probe(src);
    const double duration = info.value(u"duration"_s).toDouble();
    const int srcHeight = info.value(u"height"_s).toInt();
    if (duration <= 0 || srcHeight <= 0) {
        Q_EMIT message(u"Die Datei lässt sich nicht als Video lesen."_s, true);
        return;
    }
    const bool pendulum = crossfade <= 0;
    if (pendulum ? duration < 1 : duration < crossfade * 3) {
        Q_EMIT message(u"Das Video ist zu kurz für diese Überblendung."_s, true);
        return;
    }

    int maxHeight = 0;
    for (QScreen *s : QGuiApplication::screens())
        maxHeight = std::max(maxHeight, int(s->geometry().height() * s->devicePixelRatio()));
    const int height = std::min(srcHeight, maxHeight > 0 ? maxHeight : srcHeight) & ~1;

    QString out = replace;
    if (out.isEmpty()) {
        const QString base = QFileInfo(src).completeBaseName() + (pendulum ? u"-pendel"_s : u"-loop"_s);
        out = libraryDir() + u'/' + base + u".mp4"_s;
        for (int i = 2; QFile::exists(out); ++i)
            out = libraryDir() + u'/' + base + u'-' + QString::number(i) + u".mp4"_s;
    }
    m_importReplace = !replace.isEmpty();
    m_importFinal = out;
    m_importPart = out.chopped(4) + u".part.mp4"_s;
    QString fps = info.value(u"fps"_s).toString();
    if (fps.isEmpty() || fps == u"0/0"_s)
        fps = u"30"_s;
    const QString prep = u"scale=-2:%1:flags=lanczos,fps=%2"_s.arg(height).arg(fps);
    const QStringList head{u"-hide_banner"_s, u"-loglevel"_s, u"error"_s, u"-nostats"_s, u"-progress"_s, u"pipe:1"_s, u"-y"_s};
    const QStringList encode{u"-map"_s, u"[v]"_s, u"-an"_s, u"-c:v"_s, u"libx264"_s, u"-preset"_s, u"medium"_s,
                             u"-crf"_s, u"19"_s, u"-g"_s, u"30"_s, u"-movflags"_s, u"+faststart+use_metadata_tags"_s,
                             u"-metadata"_s, u"afterglide_source="_s + QFileInfo(src).absoluteFilePath(),
                             u"-metadata"_s, u"afterglide_loop="_s + (pendulum ? u"pendel"_s : QString::number(crossfade)),
                             m_importPart};
    m_importSteps.clear();

    if (pendulum) {
        // Forwards f0..fN-1, then backwards fN-2..f1, so neither the turn nor the
        // wrap to the start repeats a picture. "reverse" keeps its whole input in
        // memory, so the backwards part is made in 2-second pieces, one ffmpeg run
        // each, into a temporary folder; a last run joins everything.
        m_importTemp = std::make_unique<QTemporaryDir>();
        if (!m_importTemp->isValid()) {
            Q_EMIT message(u"Kein Platz für Zwischendateien."_s, true);
            return;
        }
        // Pieces are cut on whole frames: in the original timestamps (-copyts),
        // half a frame away from each boundary, so no frame is lost or doubled.
        const QStringList rate = fps.split(u'/');
        const double fpsValue = rate.size() == 2 && rate.at(1).toDouble() > 0
                                    ? rate.at(0).toDouble() / rate.at(1).toDouble()
                                    : fps.toDouble();
        if (fpsValue <= 0) {
            Q_EMIT message(u"Die Bildrate des Videos ist unbekannt."_s, true);
            return;
        }
        const int perPiece = std::max(1, int(std::lround(2.0 * fpsValue)));
        const int frames = int(std::lround(duration * fpsValue));
        const int pieces = std::max(1, (frames + perPiece - 1) / perPiece);
        const auto at = [fpsValue](double frame) { return QString::number(frame / fpsValue, 'f', 6); };
        QString list;
        for (int k = pieces - 1; k >= 0; --k) {
            // k == 0 starts after f0: the loop starts there.
            // Trim before "fps": that filter renumbers frames and would shift the cut.
            QString f = u"trim=start=%1"_s.arg(at(k * perPiece + (k == 0 ? 0.5 : -0.5)));
            if (k < pieces - 1)
                f += u":end=%1"_s.arg(at((k + 1) * perPiece - 0.5));
            f += u","_s + prep + u",setpts=PTS-STARTPTS,reverse"_s;
            if (k == pieces - 1)
                f += u",trim=start_frame=1,setpts=PTS-STARTPTS"_s; // drop fN-1: the turning point
            const QString part = m_importTemp->filePath(u"r%1.mkv"_s.arg(k));
            m_importSteps.append({head + QStringList{u"-copyts"_s, u"-ss"_s, at(std::max(0.0, k * perPiece - fpsValue)),
                                                     u"-i"_s, src, u"-vf"_s, f, u"-an"_s, u"-c:v"_s, u"libx264"_s,
                                                     u"-preset"_s, u"veryfast"_s, u"-crf"_s, u"12"_s, part},
                                  perPiece / fpsValue});
            list += u"file '%1'\n"_s.arg(part);
        }
        const QString listFile = m_importTemp->filePath(u"list.txt"_s);
        QFile lf(listFile);
        if (!lf.open(QIODevice::WriteOnly) || lf.write(list.toUtf8()) < 0) {
            Q_EMIT message(u"Kein Platz für Zwischendateien."_s, true);
            return;
        }
        lf.close();
        m_importSteps.append({head + QStringList{u"-i"_s, src, u"-f"_s, u"concat"_s, u"-safe"_s, u"0"_s, u"-i"_s, listFile,
                                                 u"-filter_complex"_s,
                                                 u"[0:v]%1,setpts=PTS-STARTPTS[f];[1:v]setpts=PTS-STARTPTS[r];"
                                                 "[f][r]concat=n=2:v=1:a=0,format=yuv420p[v]"_s.arg(prep)}
                                  + encode,
                              2 * duration});
    } else {
        const QString c = QString::number(crossfade, 'f', 3);
        const QString offset = QString::number(duration - 2 * crossfade, 'f', 3);
        const QString filter = u"[0:v]%1,split[a][b];"
                               "[a]trim=start=%2,setpts=PTS-STARTPTS[main];"
                               "[b]trim=end=%2,setpts=PTS-STARTPTS[head];"
                               "[main][head]xfade=transition=fade:duration=%2:offset=%3,format=yuv420p[v]"_s
                                   .arg(prep, c, offset);
        m_importSteps.append({head + QStringList{u"-i"_s, src, u"-filter_complex"_s, filter} + encode,
                              duration - crossfade});
    }

    m_importStep = 0;
    m_importDone = 0;
    m_importTotal = 0;
    for (const ImportStep &step : std::as_const(m_importSteps))
        m_importTotal += step.seconds;
    m_importCancelled = false;
    setBusy(true, (m_importReplace ? u"Erzeuge „%1“ neu …"_s.arg(QFileInfo(out).fileName())
                                   : u"Erstelle nahtlose Schleife aus „%1“ …"_s.arg(QFileInfo(src).fileName())),
            0);
    runImportStep();
}

void Backend::runImportStep()
{
    const ImportStep step = m_importSteps.at(m_importStep);
    auto *p = new QProcess(this);
    m_import = p;
    p->setProgram(u"ffmpeg"_s);
    p->setArguments(step.args);
    connect(p, &QProcess::readyReadStandardOutput, this, [this, p] {
        while (p->canReadLine()) {
            const QByteArray line = p->readLine().trimmed();
            if (line.startsWith("out_time_us=") && m_importTotal > 0) {
                const double t = std::max(0.0, line.mid(12).toDouble() / 1e6);
                setBusy(true, m_busyText, std::clamp((m_importDone + t) / m_importTotal, 0.0, 1.0));
            }
        }
    });
    connect(p, &QProcess::finished, this, [this, p, seconds = step.seconds](int code, QProcess::ExitStatus status) {
        p->deleteLater();
        if (m_importCancelled)
            return finishImport(false, {});
        if (status != QProcess::NormalExit || code != 0)
            return finishImport(false, QString::fromUtf8(p->readAllStandardError()).trimmed().left(200));
        m_importDone += seconds;
        if (++m_importStep < m_importSteps.size())
            return runImportStep();
        finishImport(true, {});
    });
    p->start();
}

void Backend::finishImport(bool ok, const QString &error)
{
    // Replacing: the old file goes, the new one takes its name. A player that
    // still has the old file open keeps reading it until it reloads.
    if (ok && m_importReplace)
        QFile::remove(m_importFinal);
    if (ok && QFile::rename(m_importPart, m_importFinal)) {
        Q_EMIT message(m_importReplace ? u"Schleife neu erzeugt: %1"_s.arg(QFileInfo(m_importFinal).fileName())
                                       : u"Schleife fertig: %1"_s.arg(QFileInfo(m_importFinal).fileName()),
                       false);
        if (m_importReplace && m_desktop.value(u"active"_s).toBool() && m_desktop.value(u"mode"_s).toInt() == 1
            && m_desktop.value(u"video"_s) == m_importFinal) {
            // The desktop only reopens the file when its setting changes: write the
            // same file as "file:/…" for a moment, then as the usual "file:///…".
            evaluateScript(u"desktops().forEach(function (d) {\n"
                           "    d.currentConfigGroup = [\"Wallpaper\", %1, \"General\"];\n"
                           "    d.writeConfig(\"VideoFile\", %2);\n    d.reloadConfig();\n});"_s
                               .arg(jsonString(PluginId), jsonString(u"file:"_s + m_importFinal)));
            QTimer::singleShot(1000, this, [this, video = m_importFinal] { writeDesktop(1, video, m_settings); });
        }
    } else {
        QFile::remove(m_importPart);
        if (!m_importCancelled)
            Q_EMIT message(u"Import fehlgeschlagen: %1"_s.arg(error), true);
    }
    m_importSteps.clear();
    m_importTemp.reset();
    setBusy(false);
    scanVideos();
}

void Backend::cancelImport()
{
    if (m_import) {
        m_importCancelled = true;
        m_import->kill();
        Q_EMIT message(u"Import abgebrochen."_s, false);
    }
}

void Backend::setBusy(bool busy, const QString &text, double progress)
{
    m_busy = busy;
    m_busyText = text;
    m_progress = progress;
    Q_EMIT busyChanged();
}

// ---------------------------------------------------------------- Plasma

QString Backend::evaluateScript(const QString &script, bool *ok) const
{
    QDBusInterface shell(u"org.kde.plasmashell"_s, u"/PlasmaShell"_s, u"org.kde.PlasmaShell"_s);
    const QDBusReply<QString> reply = shell.call(u"evaluateScript"_s, script);
    if (ok)
        *ok = reply.isValid();
    return reply.isValid() ? reply.value() : QString();
}

QVariantList Backend::readDesktops() const
{
    const QString script = uR"(
var keys = ["Mode", "VideoFile", "Speed", "StillAfterStart", "PromptSlowdown", "WaveScale", "DeepColor", "ShallowColor"];
var r = [];
desktops().forEach(function (d) {
    var o = { screen: d.screen, plugin: d.wallpaperPlugin };
    d.currentConfigGroup = ["Wallpaper", %1, "General"];
    keys.forEach(function (k) { var v = d.readConfig(k); if (v !== undefined && v !== null && String(v) !== "") o[k] = String(v); });
    r.push(o);
});
print(JSON.stringify(r));)"_s.arg(jsonString(PluginId));
    return QJsonDocument::fromJson(evaluateScript(script).toUtf8()).array().toVariantList();
}

void Backend::readState()
{
    // Desktop: active if any screen uses our plugin
    const QVariantList screens = readDesktops();
    QVariantMap dcfg;
    bool dActive = false;
    for (const QVariant &v : screens) {
        const QVariantMap m = v.toMap();
        if (dcfg.isEmpty() || m.value(u"plugin"_s) == PluginId)
            dcfg = m;
        dActive |= m.value(u"plugin"_s) == PluginId;
    }
    const int dMode = dcfg.value(u"Mode"_s, u"0"_s).toInt();
    m_desktop = {
        {u"available"_s, !screens.isEmpty()},
        {u"screens"_s, screens.size()},
        {u"active"_s, dActive},
        {u"mode"_s, dActive ? dMode : -1},
        {u"video"_s, videoPathFromConfig(dcfg.value(u"VideoFile"_s))},
    };

    // Lock screen
    KConfig lockrc(u"kscreenlockerrc"_s);
    const KConfigGroup greeter = lockrc.group(u"Greeter"_s);
    const KConfigGroup lcfg = greeter.group(u"Wallpaper"_s).group(PluginId).group(u"General"_s);
    const bool lActive = greeter.readEntry("WallpaperPlugin", QString()) == PluginId;
    m_lock = {
        {u"active"_s, lActive},
        {u"mode"_s, lActive ? lcfg.readEntry("Mode", 0) : -1},
        {u"video"_s, videoPathFromConfig(lcfg.readEntry("VideoFile", QString()))},
    };

    // Shared settings: lock screen values win, desktop fills the rest
    auto pick = [&](const char *key, const QString &def) {
        if (lcfg.hasKey(key))
            return lcfg.readEntry(key, def);
        return dcfg.value(QString::fromLatin1(key), def).toString();
    };
    auto isTrue = [](const QString &s) { return s == u"true"_s || s == u"1"_s; };
    m_settings = {
        {u"speed"_s, pick("Speed", u"1"_s).toDouble()},
        {u"waveScale"_s, pick("WaveScale", u"1"_s).toDouble()},
        {u"deepColor"_s, pick("DeepColor", u"#0b4f6c"_s)},
        {u"shallowColor"_s, pick("ShallowColor", u"#3fc1c9"_s)},
        {u"stillAfterStart"_s, isTrue(dcfg.value(u"StillAfterStart"_s, u"true"_s).toString())},
        {u"promptSlowdown"_s, isTrue(lcfg.readEntry("PromptSlowdown", u"true"_s))},
    };
    // KConfig returns colors as "r,g,b"; normalize to #rrggbb
    for (const char *k : {"deepColor", "shallowColor"}) {
        const QString s = m_settings.value(QString::fromLatin1(k)).toString();
        const QStringList parts = s.split(u',');
        if (parts.size() >= 3)
            m_settings[QString::fromLatin1(k)] = QColor(parts[0].toInt(), parts[1].toInt(), parts[2].toInt()).name();
    }

    // Plugin installation
    const QString dd = dataDir();
    m_plugin = {
        {u"bundled"_s, dd.isEmpty() ? QString() : pluginVersion(dd + u"/package"_s)},
        {u"user"_s, pluginVersion(QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
                                  + u"/plasma/wallpapers/"_s + PluginId)},
        {u"system"_s, pluginVersion(u"/usr/share/plasma/wallpapers/"_s + PluginId)},
        {u"loginVideos"_s, QDir(u"/usr/share/wallpapers/afterglide"_s).entryList(VideoFilters, QDir::Files)},
    };
    Q_EMIT stateChanged();
}

void Backend::writeDesktop(int mode, const QString &video, const QVariantMap &v)
{
    QString script = u"desktops().forEach(function (d) {\n"_s;
    if (mode == -1)
        script += u"    d.wallpaperPlugin = \"org.kde.image\";\n"_s;
    else if (mode >= 0)
        script += u"    d.wallpaperPlugin = %1;\n"_s.arg(jsonString(PluginId));
    script += u"    d.currentConfigGroup = [\"Wallpaper\", %1, \"General\"];\n"_s.arg(jsonString(PluginId));
    if (mode >= 0)
        script += u"    d.writeConfig(\"Mode\", %1);\n"_s.arg(mode);
    if (!video.isEmpty())
        script += u"    d.writeConfig(\"VideoFile\", %1);\n"_s.arg(jsonString(QUrl::fromLocalFile(video).toString()));
    script += u"    d.writeConfig(\"Speed\", %1);\n"_s.arg(v.value(u"speed"_s).toDouble());
    script += u"    d.writeConfig(\"WaveScale\", %1);\n"_s.arg(v.value(u"waveScale"_s).toDouble());
    script += u"    d.writeConfig(\"DeepColor\", %1);\n"_s.arg(jsonString(v.value(u"deepColor"_s).toString()));
    script += u"    d.writeConfig(\"ShallowColor\", %1);\n"_s.arg(jsonString(v.value(u"shallowColor"_s).toString()));
    script += u"    d.writeConfig(\"StillAfterStart\", %1);\n"_s.arg(v.value(u"stillAfterStart"_s).toBool() ? u"true"_s : u"false"_s);
    script += u"    d.writeConfig(\"PromptSlowdown\", false);\n    d.reloadConfig();\n});"_s;
    bool ok = false;
    evaluateScript(script, &ok);
    if (!ok)
        Q_EMIT message(u"Plasma hat die Desktop-Einstellung nicht angenommen."_s, true);
}

void Backend::writeLock(int mode, const QString &video, const QVariantMap &v)
{
    KConfig lockrc(u"kscreenlockerrc"_s);
    KConfigGroup greeter = lockrc.group(u"Greeter"_s);
    if (mode == -1)
        greeter.writeEntry("WallpaperPlugin", u"org.kde.image"_s);
    else if (mode >= 0)
        greeter.writeEntry("WallpaperPlugin", PluginId);
    KConfigGroup cfg = greeter.group(u"Wallpaper"_s).group(PluginId).group(u"General"_s);
    if (mode >= 0)
        cfg.writeEntry("Mode", mode);
    if (!video.isEmpty())
        cfg.writeEntry("VideoFile", QUrl::fromLocalFile(video).toString());
    cfg.writeEntry("Speed", v.value(u"speed"_s).toDouble());
    cfg.writeEntry("WaveScale", v.value(u"waveScale"_s).toDouble());
    cfg.writeEntry("DeepColor", QColor(v.value(u"deepColor"_s).toString()));
    cfg.writeEntry("ShallowColor", QColor(v.value(u"shallowColor"_s).toString()));
    cfg.writeEntry("StillAfterStart", false);
    cfg.writeEntry("PromptSlowdown", v.value(u"promptSlowdown"_s).toBool());
    lockrc.sync();
}

void Backend::applyTarget(const QString &target, int mode, const QString &video)
{
    if (mode >= 0 && m_plugin.value(u"user"_s).toString().isEmpty()) {
        Q_EMIT message(u"Bitte zuerst das Plugin installieren (Seite „Plugin“)."_s, true);
        return;
    }
    if (mode == 1 && !QFile::exists(video)) {
        Q_EMIT message(u"Bitte ein Video auswählen."_s, true);
        return;
    }
    if (target == u"desktop"_s)
        writeDesktop(mode, mode == 1 ? video : QString(), m_settings);
    else
        writeLock(mode, mode == 1 ? video : QString(), m_settings);
    readState();
    const QString where = target == u"desktop"_s ? u"Desktop"_s : u"Sperrbildschirm"_s;
    Q_EMIT message(mode == -1 ? u"%1: vorheriger Hintergrund wiederhergestellt"_s.arg(where)
                              : u"%1 aktualisiert"_s.arg(where), false);
}

void Backend::saveSettings(const QVariantMap &values)
{
    QVariantMap v = m_settings;
    for (auto it = values.begin(); it != values.end(); ++it)
        v[it.key()] = it.value();
    // -2 = keep plugin and mode, only update shared settings
    writeDesktop(-2, {}, v);
    writeLock(-2, {}, v);
    readState();
    Q_EMIT message(u"Einstellungen gespeichert"_s, false);
}

// ---------------------------------------------------------------- system

void Backend::installPlugin()
{
    const QString dd = dataDir();
    if (dd.isEmpty()) {
        Q_EMIT message(u"Plugin-Dateien nicht gefunden."_s, true);
        return;
    }
    const bool update = !m_plugin.value(u"user"_s).toString().isEmpty();
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p](int code) {
        Q_EMIT message(code == 0 ? u"Plugin installiert"_s
                                 : u"Installation fehlgeschlagen: %1"_s.arg(QString::fromUtf8(p->readAllStandardError()).trimmed()),
                       code != 0);
        p->deleteLater();
        readState();
    });
    p->start(u"kpackagetool6"_s, {u"-t"_s, u"Plasma/Wallpaper"_s, update ? u"-u"_s : u"-i"_s, dd + u"/package"_s});
}

void Backend::setupLogin(const QString &video)
{
    const QString dd = dataDir();
    if (dd.isEmpty() || !QFile::exists(dd + u"/install-login.sh"_s)) {
        Q_EMIT message(u"install-login.sh nicht gefunden."_s, true);
        return;
    }
    QStringList args = {dd + u"/install-login.sh"_s};
    if (!video.isEmpty())
        args << video;
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p, withVideo = !video.isEmpty()](int code) {
        p->deleteLater();
        setBusy(false);
        readState();
        if (code == 0) {
            Q_EMIT message(withVideo ? u"Anmeldebildschirm eingerichtet. Zu sehen ab dem nächsten Abmelden."_s
                                     : u"Plugin für den Anmeldebildschirm aktualisiert."_s,
                           false);
        } else if (code != 126) { // 126 = Passwortabfrage abgebrochen
            Q_EMIT message(u"Einrichtung fehlgeschlagen (Code %1)"_s.arg(code), true);
        }
    });
    setBusy(true, u"Richte den Anmeldebildschirm ein …"_s, -1);
    p->start(u"pkexec"_s, args);
}

void Backend::openLoginSettings()
{
    QProcess::startDetached(u"systemsettings"_s, {u"kcm_plasmalogin"_s});
}

void Backend::testLockScreen()
{
    QProcess::startDetached(u"/usr/lib/kscreenlocker_greet"_s, {u"--testing"_s});
}
