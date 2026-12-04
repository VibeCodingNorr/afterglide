// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QFile>
#include <QIcon>
#include <QPainter>
#include <QQuickImageProvider>
#include <QRegularExpression>
#include <QSvgRenderer>

// image://icon/<themenname>          -> Symbol aus dem Systemthema
// image://icon/theme/<themenname>    -> dasselbe (für App-Symbole von Paketen)
// image://icon/mat/<name>/<rrggbb>   -> Material-Symbol aus den Ressourcen, in der angegebenen Farbe
class IconProvider : public QQuickImageProvider
{
public:
    IconProvider()
        : QQuickImageProvider(QQuickImageProvider::Pixmap)
    {
    }

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override
    {
        const int edge = requestedSize.isValid() ? std::max(requestedSize.width(), requestedSize.height()) : 64;
        QPixmap pm;
        if (id.startsWith(QLatin1String("mat/")))
            pm = materialIcon(id.section(u'/', 1, 1), id.section(u'/', 2, 2), edge);
        else
            pm = QIcon::fromTheme(id.startsWith(QLatin1String("theme/")) ? id.mid(6) : id).pixmap(edge, edge);
        if (size)
            *size = pm.size();
        return pm;
    }

    // Liefert einen Symbolnamen aus dem Thema (oder einen absoluten Pfad) für ein Paket, oder einen
    // leeren String, wenn nichts Passendes da ist (dann zeigt die Oberfläche eine Buchstabenkachel).
    static QString packageIconName(const QString &pkg, const QString &desktopIcon)
    {
        if (!desktopIcon.isEmpty()) {
            if (desktopIcon.startsWith(u'/'))
                return QFile::exists(desktopIcon) ? desktopIcon : QString();
            if (QIcon::hasThemeIcon(desktopIcon))
                return desktopIcon;
        }
        QString base = pkg;
        for (const char *prefix : {"lib32-", "python-", "qt6-", "qt5-"})
            if (base.startsWith(QLatin1String(prefix)))
                base = base.mid(int(qstrlen(prefix)));
        for (const char *suffix : {"-bin", "-git", "-headers", "-runtime", "-common", "-base"})
            if (base.endsWith(QLatin1String(suffix)))
                base.chop(int(qstrlen(suffix)));
        for (const QString &c : {pkg, base, base.section(u'-', 0, 0)})
            if (c.size() > 2 && QIcon::hasThemeIcon(c))
                return c;
        const QString fallback = pkg.startsWith(QLatin1String("linux"))    ? QStringLiteral("preferences-system-linux")
                               : pkg.startsWith(QLatin1String("python")) ? QStringLiteral("text-x-python")
                                                                         : QString();
        return !fallback.isEmpty() && QIcon::hasThemeIcon(fallback) ? fallback : QString();
    }

private:
    static QPixmap materialIcon(const QString &name, const QString &hex, int edge)
    {
        static const QRegularExpression valid(QStringLiteral("^[a-z_]+$"));
        QPixmap pm(edge, edge);
        pm.fill(Qt::transparent);
        if (!valid.match(name).hasMatch())
            return pm;
        QFile f(QStringLiteral(":/icons/%1.svg").arg(name));
        if (!f.open(QIODevice::ReadOnly))
            return pm;
        QByteArray svg = f.readAll();
        const QColor color(u'#' + hex);
        svg.replace("<svg ",
                    "<svg fill=\"" + (color.isValid() ? color.name() : QStringLiteral("#ffffff")).toLatin1() + "\" ");
        QSvgRenderer renderer(svg);
        QPainter p(&pm);
        p.setRenderHint(QPainter::Antialiasing);
        renderer.render(&p);
        return pm;
    }
};
