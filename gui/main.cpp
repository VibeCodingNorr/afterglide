// SPDX-License-Identifier: GPL-3.0-or-later
#include "backend.h"
#include "iconprovider.h"

#include <QApplication>
#include <QFileInfo>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("afterglide"));
    QApplication::setApplicationDisplayName(QStringLiteral("Afterglide"));
    QApplication::setApplicationVersion(QStringLiteral(AFTERGLIDE_VERSION));
    QApplication::setDesktopFileName(QStringLiteral("afterglide"));
    QApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("afterglide"), QIcon(QStringLiteral(":/afterglide.svg"))));
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    // Entwicklerhilfe: --screenshot <datei> [seite] rendert das Fenster in eine Bilddatei und beendet sich
    const QStringList args = app.arguments();
    QString screenshotFile, page;
    if (const qsizetype i = args.indexOf(QStringLiteral("--screenshot")); i >= 0 && i + 1 < args.size()) {
        screenshotFile = args.at(i + 1);
        page = i + 2 < args.size() ? args.at(i + 2) : QStringLiteral("overview");
    }
    if (const qsizetype i = args.indexOf(QStringLiteral("--page")); i >= 0 && i + 1 < args.size())
        page = args.at(i + 1);

    Backend backend;

    // --import <datei> [überblendung in s | pendel]: Schleife ohne Fenster erstellen
    // --reloop <schleife> [überblendung in s | pendel]: Schleife aus ihrem Original neu erzeugen
    qsizetype i = args.indexOf(QStringLiteral("--import"));
    const bool reloop = i < 0 && (i = args.indexOf(QStringLiteral("--reloop"))) >= 0;
    if (i >= 0 && i + 1 < args.size()) {
        const QString how = i + 2 < args.size() ? args.at(i + 2) : QStringLiteral("3");
        const double crossfade = how == QLatin1String("pendel") || how == QLatin1String("pendulum") ? 0.0 : how.toDouble();
        int result = 1;
        QObject::connect(&backend, &Backend::message, &app, [&result](const QString &text, bool error) {
            qInfo("%s", qPrintable(text));
            result = error ? 1 : 0;
        });
        QObject::connect(&backend, &Backend::busyChanged, &app, [&backend] {
            if (!backend.busy())
                QTimer::singleShot(0, qApp, &QCoreApplication::quit);
        });
        const QString file = QFileInfo(args.at(i + 1)).absoluteFilePath();
        if (reloop) {
            backend.refresh();
            backend.reloop(file, crossfade);
        } else {
            backend.importVideo(QUrl::fromLocalFile(file), crossfade);
        }
        if (!backend.busy())
            return 1;
        app.exec();
        return result;
    }

    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("icon"), new IconProvider);
    engine.rootContext()->setContextProperty(QStringLiteral("backend"), &backend);
    engine.rootContext()->setContextProperty(QStringLiteral("startPage"), page.isEmpty() ? QStringLiteral("overview") : page);
    engine.load(QUrl(QStringLiteral("qrc:/qml/Main.qml")));
    if (engine.rootObjects().isEmpty())
        return 1;

    if (!screenshotFile.isEmpty()) {
        QTimer::singleShot(3500, &app, [&engine, screenshotFile] {
            if (auto *w = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst()))
                w->grabWindow().save(screenshotFile);
            QApplication::quit();
        });
    }
    return app.exec();
}
