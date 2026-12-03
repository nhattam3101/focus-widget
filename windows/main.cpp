#include "../core/repository.h"
#include "../core/localday.h"
#include <QApplication>
#include <QAction>
#include <QDir>
#include <QGuiApplication>
#include <QLocalServer>
#include <QLocalSocket>
#include <QMenu>
#include <QQmlContext>
#include <QQuickView>
#include <QQuickItem>
#include <QScreen>
#include <QSettings>
#include <QSystemTrayIcon>

class Config : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString themeMode READ themeMode WRITE setThemeMode NOTIFY themeModeChanged)
public:
    QString themeMode() const { return QSettings().value("appearance", "system").toString(); }
    void setThemeMode(const QString &mode) { QSettings().setValue("appearance", mode); emit themeModeChanged(); }
signals:
    void themeModeChanged();
};

class WidgetController : public QObject {
    Q_OBJECT
public:
    Q_INVOKABLE void setSize(QWindow *window, const QString &kind, const QString &preset) {
        if (!window) return;
        QSize size;
        if (kind == "tasks")
            size = preset == "compact" ? QSize(260, 320) : preset == "expanded" ? QSize(380, 560) : QSize(280, 360);
        else
            size = preset == "compact" ? QSize(360, 320) : preset == "expanded" ? QSize(720, 560) : QSize(480, 360);
        auto *screen = window->screen() ? window->screen() : QGuiApplication::primaryScreen();
        const QRect area = screen->availableGeometry();
        size.setWidth(qMin(size.width(), area.width()));
        size.setHeight(qMin(size.height(), area.height()));
        const int x = qBound(area.left(), window->x(), area.right() - size.width() + 1);
        const int y = qBound(area.top(), window->y(), area.bottom() - size.height() + 1);
        window->setGeometry(QRect(QPoint(x, y), size));
    }
};

int main(int argc, char **argv) {
    QApplication app(argc, argv);
    QCoreApplication::setOrganizationName("FocusPlanner");
    QCoreApplication::setApplicationName("FocusPlanner");
    app.setQuitOnLastWindowClosed(false);
    const QString serverName = QStringLiteral("FocusPlanner-2.1.0-User");
    QLocalSocket probe; probe.connectToServer(serverName);
    if (probe.waitForConnected(300)) { probe.write("show"); probe.waitForBytesWritten(300); return 0; }
    QLocalServer::removeServer(serverName);
    QLocalServer server; if (!server.listen(serverName)) return 1;
    Repository repository; LocalDay clock; Config config; WidgetController controller;
    QSettings settings;
    const auto area = QGuiApplication::primaryScreen()->availableGeometry();
    QQuickView tasks, calendar;
    auto setup = [&](QQuickView &view, const QString &kind, QRect fallback) {
        view.setColor(Qt::transparent);
        view.setFlags(Qt::FramelessWindowHint | Qt::Tool);
        view.setResizeMode(QQuickView::SizeRootObjectToView);
        view.setMinimumSize(kind == "tasks" ? QSize(260, 280) : QSize(300, 320));
        view.rootContext()->setContextProperty("widgetKind", kind);
        view.rootContext()->setContextProperty("plannerRepository", &repository);
        view.rootContext()->setContextProperty("plannerClock", &clock);
        view.rootContext()->setContextProperty("plannerConfig", &config);
        view.rootContext()->setContextProperty("widgetController", &controller);
        view.setSource(QUrl::fromLocalFile(QCoreApplication::applicationDirPath() + "/ui/Widget.qml"));
        QRect geometry = settings.value(kind + "/geometry", fallback).toRect();
        QScreen *targetScreen = nullptr;
        for (auto *screen : QGuiApplication::screens()) if (screen->availableGeometry().contains(geometry.center())) { targetScreen = screen; break; }
        if (!targetScreen) { geometry = fallback; targetScreen = QGuiApplication::primaryScreen(); }
        const QRect available = targetScreen->availableGeometry();
        geometry.setWidth(qMin(geometry.width(), available.width()));
        geometry.setHeight(qMin(geometry.height(), available.height()));
        geometry.moveLeft(qBound(available.left(), geometry.left(), available.right() - geometry.width() + 1));
        geometry.moveTop(qBound(available.top(), geometry.top(), available.bottom() - geometry.height() + 1));
        view.setGeometry(geometry);
        QObject::connect(&view, &QWindow::xChanged, &view, [&view, kind] { QSettings().setValue(kind + "/geometry", view.geometry()); });
        QObject::connect(&view, &QWindow::yChanged, &view, [&view, kind] { QSettings().setValue(kind + "/geometry", view.geometry()); });
        QObject::connect(&view, &QWindow::widthChanged, &view, [&view, kind] { QSettings().setValue(kind + "/geometry", view.geometry()); });
        QObject::connect(&view, &QWindow::heightChanged, &view, [&view, kind] { QSettings().setValue(kind + "/geometry", view.geometry()); });
    };
    int tw = qMin(280, area.width()), th = qMin(360, area.height());
    int cw = qMin(480, qMax(300, area.width() - tw - 30)), ch = qMin(360, area.height());
    setup(tasks, "tasks", QRect(area.right()-tw-10, area.top()+10, tw, th));
    setup(calendar, "calendar", QRect(qMax(area.left(), area.right()-tw-cw-20), area.top()+10, cw, ch));
    QSystemTrayIcon tray(QIcon(QCoreApplication::applicationDirPath()+"/images/sticky-note.png"));
    tray.setToolTip("Focus Planner"); QMenu menu;
    menu.addAction("Show Focus Tasks", [&]{ tasks.show(); tasks.raise(); });
    menu.addAction("Show Weekly Calendar", [&]{ calendar.show(); calendar.raise(); });
    auto showBoth = [&]{ tasks.show(); calendar.show(); tasks.raise(); calendar.raise(); };
    menu.addAction("Show Both", showBoth);
    menu.addAction("Hide Widgets", [&]{ tasks.hide(); calendar.hide(); });
    menu.addAction("Appearance Settings", [&]{ tasks.show(); if (tasks.rootObject()) QMetaObject::invokeMethod(tasks.rootObject(), "openAppearance"); });
    auto *top = menu.addAction("Always on Top"); top->setCheckable(true); top->setChecked(settings.value("top", false).toBool());
    auto setTop = [&](bool on) { for (auto *v : {&tasks, &calendar}) { bool was = v->isVisible(); v->setFlag(Qt::WindowStaysOnTopHint, on); if (was) v->show(); } QSettings().setValue("top", on); };
    QObject::connect(top, &QAction::toggled, &app, setTop); setTop(top->isChecked());
    auto *startup = menu.addAction("Start with Windows"); startup->setCheckable(true);
    QSettings run("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run", QSettings::NativeFormat);
    startup->setChecked(run.contains("FocusPlanner"));
    QObject::connect(startup, &QAction::toggled, &app, [](bool on) { QSettings r("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run", QSettings::NativeFormat); if (on) r.setValue("FocusPlanner", '"' + QDir::toNativeSeparators(QCoreApplication::applicationFilePath()) + '"'); else r.remove("FocusPlanner"); });
    menu.addSeparator(); menu.addAction("Exit Focus Planner", &app, &QApplication::quit);
    tray.setContextMenu(&menu); tray.show();
    QObject::connect(&tray, &QSystemTrayIcon::activated, &app, [&](QSystemTrayIcon::ActivationReason reason){ if (reason == QSystemTrayIcon::Trigger) showBoth(); });
    QObject::connect(&server, &QLocalServer::newConnection, &app, [&]{ while (auto *socket = server.nextPendingConnection()) { socket->deleteLater(); showBoth(); } });
    showBoth();
    return app.exec();
}
#include "main.moc"
