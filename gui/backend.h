// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QHash>
#include <QObject>
#include <QPointer>
#include <QProcess>
#include <QUrl>
#include <QTemporaryDir>
#include <QVariantMap>

#include <memory>

// Talks to Plasma (desktop wallpaper via D-Bus, lock screen via kscreenlockerrc),
// manages the video library and turns downloaded clips into seamless loops.
class Backend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList videos READ videos NOTIFY videosChanged)
    Q_PROPERTY(QVariantMap desktop READ desktop NOTIFY stateChanged)
    Q_PROPERTY(QVariantMap lock READ lock NOTIFY stateChanged)
    Q_PROPERTY(QVariantMap settings READ settings NOTIFY stateChanged)
    Q_PROPERTY(QVariantMap plugin READ plugin NOTIFY stateChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(double progress READ progress NOTIFY busyChanged)
    Q_PROPERTY(QString busyText READ busyText NOTIFY busyChanged)
    Q_PROPERTY(QString shaderUrl READ shaderUrl CONSTANT)
    Q_PROPERTY(QString libraryDir READ libraryDir CONSTANT)

public:
    explicit Backend(QObject *parent = nullptr);

    QVariantList videos() const { return m_videos; }
    QVariantMap desktop() const { return m_desktop; }
    QVariantMap lock() const { return m_lock; }
    QVariantMap settings() const { return m_settings; }
    QVariantMap plugin() const { return m_plugin; }
    bool busy() const { return m_busy; }
    double progress() const { return m_progress; }
    QString busyText() const { return m_busyText; }
    QString shaderUrl() const;
    QString libraryDir() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void importVideo(const QUrl &file, double crossfade);
    Q_INVOKABLE void cancelImport();
    // Loops in the library made from this clip: [{path, name, loop}], empty if none.
    Q_INVOKABLE QVariantList loopsFrom(const QUrl &file) const;
    // Makes the loop `path` again from its original clip, as crossfade or pendulum (crossfade <= 0).
    Q_INVOKABLE void reloop(const QString &path, double crossfade);
    Q_INVOKABLE void deleteVideo(const QString &path);
    // target: "desktop" or "lock"; mode: -1 = off (previous wallpaper), 0 = live water, 1 = video
    Q_INVOKABLE void applyTarget(const QString &target, int mode, const QString &video);
    Q_INVOKABLE void saveSettings(const QVariantMap &values);
    Q_INVOKABLE void setupLogin(const QString &video);
    Q_INVOKABLE void openLoginSettings();
    Q_INVOKABLE void testLockScreen();
    Q_INVOKABLE void installPlugin();
    Q_INVOKABLE void openLibraryFolder();

Q_SIGNALS:
    void videosChanged();
    void stateChanged();
    void busyChanged();
    void message(const QString &text, bool error);

private:
    QString dataDir() const;
    QVariantMap probe(const QString &path) const;
    void startLoop(const QString &src, double crossfade, const QString &replace);
    QString findSource(const QString &loopPath, const QVariantMap &info) const;
    QString thumbnail(const QString &path);
    void scanVideos();
    void readState();
    QVariantList readDesktops() const;
    QString evaluateScript(const QString &script, bool *ok = nullptr) const;
    void writeDesktop(int mode, const QString &video, const QVariantMap &values);
    void writeLock(int mode, const QString &video, const QVariantMap &values);
    void setBusy(bool busy, const QString &text = {}, double progress = 0);
    void runImportStep();
    void finishImport(bool ok, const QString &error);

    // One ffmpeg run of an import; an import is one or more runs in a row.
    struct ImportStep {
        QStringList args;
        double seconds; // length of its output, for the progress bar
    };

    QVariantList m_videos;
    QVariantMap m_desktop, m_lock, m_settings, m_plugin;
    QHash<QString, QVariantMap> m_probeCache;

    bool m_busy = false;
    double m_progress = 0;
    QString m_busyText;
    QPointer<QProcess> m_import;
    QString m_importPart, m_importFinal;
    bool m_importReplace = false;
    QList<ImportStep> m_importSteps;
    qsizetype m_importStep = 0;
    double m_importDone = 0, m_importTotal = 0;
    std::unique_ptr<QTemporaryDir> m_importTemp;
    bool m_importCancelled = false;
};
