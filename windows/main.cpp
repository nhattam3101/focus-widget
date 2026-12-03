#include "../core/repository.h"
#include "../core/localday.h"
#include <QApplication>
#include <QAction>
#include <QDir>
#include <QCursor>
#include <QTimer>
#include <QFileDialog>
#include <QFileInfo>
#include <QImageReader>
#include <QMessageBox>
#include <QSaveFile>
#include <QRegularExpression>
#include <qt_windows.h>
#include <windowsx.h>
#include <QStandardPaths>
#include <QUuid>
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

class PlannerWindow : public QQuickView {
    bool nativeEvent(const QByteArray &type, void *message, qintptr *result) override
    {
        if (type != "windows_generic_MSG")
            return QQuickView::nativeEvent(type, message, result);

        const auto *msg = static_cast<const MSG *>(message);
        if (msg->message == WM_CAPTURECHANGED || msg->message == WM_CANCELMODE)
            finishMove(msg->hwnd);
        if (msg->message == WM_LBUTTONDOWN && isHeaderPoint(msg->lParam) && !mouseGrabberItem()) {
            POINT cursor{};
            RECT frame{};
            if (GetCursorPos(&cursor) && GetWindowRect(msg->hwnd, &frame)) {
                cursorOffset = {cursor.x - frame.left, cursor.y - frame.top};
                SetCapture(msg->hwnd);
                moving = GetCapture() == msg->hwnd;
                if (moving) {
                    *result = 0;
                    return true;
                }
            }
        }
        if (moving && msg->message == WM_MOUSEMOVE) {
            if (msg->wParam & MK_LBUTTON)
                moveToCursor(msg->hwnd);
            else
                finishMove(msg->hwnd);
            *result = 0;
            return true;
        }
        if (moving && msg->message == WM_LBUTTONUP) {
            moveToCursor(msg->hwnd);
            finishMove(msg->hwnd);
            *result = 0;
            return true;
        }
        return QQuickView::nativeEvent(type, message, result);
    }

    bool isHeaderPoint(LPARAM position) const
    {
        if (!rootObject())
            return false;
        const QPointF local = QPointF(GET_X_LPARAM(position), GET_Y_LPARAM(position)) / devicePixelRatio();
        if (local.x() < 8 || local.x() >= width() - 8 || local.y() < 8)
            return false;
        for (auto *region : rootObject()->findChildren<QQuickItem *>("windowDragRegion")) {
            if (region->isVisible() && region->isEnabled() && region->contains(region->mapFromScene(local)))
                return true;
        }
        return false;
    }

    void moveToCursor(HWND hwnd) const
    {
        POINT cursor{};
        if (GetCursorPos(&cursor))
            SetWindowPos(hwnd, nullptr, cursor.x - cursorOffset.x, cursor.y - cursorOffset.y, 0, 0,
                         SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOOWNERZORDER);
    }

    void finishMove(HWND hwnd)
    {
        if (!moving)
            return;
        moving = false;
        if (GetCapture() == hwnd)
            ReleaseCapture();
        emit systemMoveFinished();
    }

    POINT cursorOffset{};
    bool moving = false;
    Q_OBJECT
signals:
    void systemMoveFinished();
};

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
    Q_INVOKABLE QVariantMap boardNote(const QString &id) const { return QSettings().value("board/notes/" + id).toMap(); }
    Q_INVOKABLE void saveBoardNote(const QString &id, const QVariantMap &note) { QSettings().setValue("board/notes/" + id, note); }
    Q_INVOKABLE bool boardCozy() const { return QSettings().value("board/cozy", true).toBool(); }
    Q_INVOKABLE void setBoardCozy(bool value) { QSettings().setValue("board/cozy", value); }
    Q_INVOKABLE bool boardGrouped() const { return QSettings().value("board/grouped", false).toBool(); }
    Q_INVOKABLE void setBoardGrouped(bool value) { QSettings().setValue("board/grouped", value); }
    Q_INVOKABLE QString boardMaterial() const { return QSettings().value("board/material", "cork").toString(); }
    Q_INVOKABLE void setBoardMaterial(const QString &material) { QSettings().setValue("board/material", material); }
    Q_INVOKABLE QString boardFrame() const { return QSettings().value("board/frame", "oak").toString(); }
    Q_INVOKABLE void setBoardFrame(const QString &frame) { QSettings().setValue("board/frame", frame); }
    Q_INVOKABLE QVariantList boardDecorations() const { return QSettings().value("board/decorations").toList(); }
    Q_INVOKABLE void saveBoardDecorations(const QVariantList &decorations) { QSettings().setValue("board/decorations", decorations); }
    Q_INVOKABLE void showAppearance() { emit appearanceRequested(); }
    Q_INVOKABLE QString choosePoster() {
        const QString file = QFileDialog::getOpenFileName(nullptr, "Choose poster", QString(), "Images (*.png *.jpg *.jpeg *.webp)");
        if (file.isEmpty()) return {};
        const auto failed = [] {
            QMessageBox::warning(QApplication::activeWindow(), "Poster unavailable",
                                 "Choose a readable PNG, JPEG or WebP up to 15 MB and 24 megapixels.");
            return QString{};
        };
        if (QFileInfo(file).size() > 15 * 1024 * 1024) return failed();
        QImageReader reader(file); reader.setAutoTransform(true);
        const QSize size = reader.size();
        const auto format = reader.format();
        if ((format != "png" && format != "jpeg" && format != "webp")
            || !size.isValid() || qint64(size.width()) * size.height() > 24000000)
            return failed();
        if (size.width() > 512 || size.height() > 512)
            reader.setScaledSize(size.scaled(512, 512, Qt::KeepAspectRatio));
        const QImage image = reader.read();
        if (image.isNull()) return failed();
        const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation) + "/posters";
        if (!QDir().mkpath(dir)) return failed();
        const QString path = dir + "/" + QUuid::createUuid().toString(QUuid::WithoutBraces) + ".png";
        QSaveFile output(path);
        if (!output.open(QIODevice::WriteOnly) || !image.save(&output, "PNG") || !output.commit())
            return failed();
        return QFileInfo(path).fileName();
    }
    Q_INVOKABLE QString posterUrl(const QString &name) const {
        static const QRegularExpression internalName("^[0-9a-f-]{36}\\.png$");
        if (!internalName.match(name).hasMatch()) return {};
        const QString path = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation) + "/posters/" + name;
        return QFileInfo::exists(path) ? QUrl::fromLocalFile(path).toString() : QString();
    }
    Q_INVOKABLE void showBoard() { emit boardRequested(); }
    Q_INVOKABLE QPoint cursorPosition() const { return QCursor::pos(); }
    Q_INVOKABLE void fallbackGeometry(QWindow *window, const QRect &initial, const QPoint &origin, int edges) {
        if (!window) return;
        const QPoint delta = QCursor::pos() - origin;
        QRect r = initial;
        if (edges & Qt::LeftEdge) r.setLeft(qMin(initial.left() + delta.x(), initial.right() - window->minimumWidth() + 1));
        if (edges & Qt::RightEdge) r.setRight(qMax(initial.right() + delta.x(), initial.left() + window->minimumWidth() - 1));
        if (edges & Qt::TopEdge) r.setTop(qMin(initial.top() + delta.y(), initial.bottom() - window->minimumHeight() + 1));
        if (edges & Qt::BottomEdge) r.setBottom(qMax(initial.bottom() + delta.y(), initial.top() + window->minimumHeight() - 1));
        window->setGeometry(r);
    }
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
signals:
    void boardRequested();
    void appearanceRequested();
};

int main(int argc, char **argv) {
    QApplication app(argc, argv);
    QCoreApplication::setOrganizationName("FocusPlanner");
    QCoreApplication::setApplicationName("FocusPlanner");
    QCoreApplication::setApplicationVersion(FOCUS_PLANNER_VERSION);
    app.setQuitOnLastWindowClosed(false);
    const QString serverName = QStringLiteral("FocusPlanner-2.1.0-User");
    const bool openBoard = app.arguments().contains("--board");
    const bool quit = app.arguments().contains("--quit");
    QLocalSocket probe;
    probe.connectToServer(serverName);
    if (probe.waitForConnected(300)) {
        probe.write(quit ? "quit" : openBoard ? "board" : "show");
        probe.waitForBytesWritten(300);
        return 0;
    }
    if (quit)
        return 0;
    QLocalServer::removeServer(serverName);
    QLocalServer server; if (!server.listen(serverName)) return 1;
    Repository repository; LocalDay clock; Config config; WidgetController controller;
    QSettings settings;
    const auto area = QGuiApplication::primaryScreen()->availableGeometry();
    PlannerWindow tasks, calendar, board;
    auto setup = [&](PlannerWindow &view, const QString &kind, QRect fallback) {
        view.setTitle(kind == "tasks" ? "Focus Tasks" : kind == "board" ? "Focus Board" : "Weekly Planner");
        view.setColor(Qt::transparent);
        view.setFlags(Qt::FramelessWindowHint | Qt::Tool);
        view.setResizeMode(QQuickView::SizeRootObjectToView);
        view.setMinimumSize(kind == "tasks" ? QSize(260, 280) : kind == "board" ? QSize(500, 360) : QSize(300, 320));
        view.rootContext()->setContextProperty("widgetKind", kind);
        view.rootContext()->setContextProperty("plannerRepository", &repository);
        view.rootContext()->setContextProperty("plannerClock", &clock);
        view.rootContext()->setContextProperty("plannerConfig", &config);
        view.rootContext()->setContextProperty("widgetController", &controller);
        const QString source = kind == "board" ? "/ui/Corkboard.qml" : "/ui/Widget.qml";
        view.setSource(QUrl::fromLocalFile(QCoreApplication::applicationDirPath() + source));
        const auto reachable = [](const QRect &geometry) {
            const QRect header(geometry.x(), geometry.y(), geometry.width(), 40);
            for (const auto *screen : QGuiApplication::screens()) {
                const QRect visible = screen->availableGeometry().intersected(header);
                if (visible.width() >= 120 && visible.height() >= 24)
                    return true;
            }
            return false;
        };
        const QRect geometry = settings.value(kind + "/geometry", fallback).toRect();
        view.setGeometry(reachable(geometry) ? geometry : fallback);
        QObject::connect(&app, &QGuiApplication::screenRemoved, &view, [&view, reachable](QScreen *) {
            QTimer::singleShot(0, &view, [&view, reachable] {
                if (reachable(view.geometry()))
                    return;
                const QRect area = QGuiApplication::primaryScreen()->availableGeometry();
                const QSize size = view.size().boundedTo(area.size() - QSize(20, 20));
                view.setGeometry(QRect(area.topLeft() + QPoint(10, 10), size));
            });
        });
        auto *saveTimer = new QTimer(&view);
        saveTimer->setSingleShot(true);
        saveTimer->setInterval(400);
        auto saveGeometry = [&view, kind] { QSettings().setValue(kind + "/geometry", view.geometry()); };
        QObject::connect(saveTimer, &QTimer::timeout, &view, saveGeometry);
        QObject::connect(&view, &PlannerWindow::systemMoveFinished, &view, [saveTimer, saveGeometry] {
            saveTimer->stop();
            saveGeometry();
        });
        auto scheduleSave = [saveTimer] { saveTimer->start(); };
        QObject::connect(&view, &QWindow::xChanged, &view, scheduleSave);
        QObject::connect(&view, &QWindow::yChanged, &view, scheduleSave);
        QObject::connect(&view, &QWindow::widthChanged, &view, scheduleSave);
        QObject::connect(&view, &QWindow::heightChanged, &view, scheduleSave);
        QObject::connect(&app, &QCoreApplication::aboutToQuit, &view, [&view, kind] { QSettings().setValue(kind + "/geometry", view.geometry()); });
    };
    int tw = qMin(280, area.width()), th = qMin(360, area.height());
    int cw = qMin(480, qMax(300, area.width() - tw - 30)), ch = qMin(360, area.height());
    setup(tasks, "tasks", QRect(area.right()-tw-10, area.top()+10, tw, th));
    setup(calendar, "calendar", QRect(qMax(area.left(), area.right()-tw-cw-20), area.top()+10, cw, ch));
    setup(board, "board", QRect(area.left() + 40, area.top() + 40, qMin(800, area.width()), qMin(520, area.height())));
    auto showBoard = [&]{ board.show(); board.raise(); board.requestActivate(); };
    QObject::connect(&controller, &WidgetController::boardRequested, &app, showBoard);
    QSystemTrayIcon tray(QIcon(QCoreApplication::applicationDirPath()+"/images/sticky-note.png"));
    tray.setToolTip("Focus Planner"); QMenu menu;
    menu.addAction("Show Focus Tasks", [&]{ tasks.show(); tasks.raise(); });
    menu.addAction("Show Weekly Calendar", [&]{ calendar.show(); calendar.raise(); });
    auto showBoth = [&]{ tasks.show(); calendar.show(); tasks.raise(); calendar.raise(); };
    menu.addAction("Show Both", showBoth);
    menu.addAction("Focus Board", showBoard);
    menu.addAction("Hide Widgets", [&]{ tasks.hide(); calendar.hide(); board.hide(); });
    const auto showAppearance = [&] {
        tasks.show();
        tasks.raise();
        tasks.requestActivate();
        if (tasks.rootObject())
            QMetaObject::invokeMethod(tasks.rootObject(), "openAppearance");
    };
    menu.addAction("Appearance Settings", showAppearance);
    QObject::connect(&controller, &WidgetController::appearanceRequested, &app, showAppearance);
    auto *top = menu.addAction("Always on Top"); top->setCheckable(true); top->setChecked(settings.value("top", false).toBool());
    auto setTop = [&](bool on) { for (auto *v : {&tasks, &calendar, &board}) { bool was = v->isVisible(); v->setFlag(Qt::WindowStaysOnTopHint, on); if (was) v->show(); } QSettings().setValue("top", on); };
    QObject::connect(top, &QAction::toggled, &app, setTop); setTop(top->isChecked());
    auto *startup = menu.addAction("Start with Windows"); startup->setCheckable(true);
    QSettings run("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run", QSettings::NativeFormat);
    startup->setChecked(run.contains("FocusPlanner"));
    QObject::connect(startup, &QAction::toggled, &app, [](bool on) { QSettings r("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run", QSettings::NativeFormat); if (on) r.setValue("FocusPlanner", '"' + QDir::toNativeSeparators(QCoreApplication::applicationFilePath()) + '"'); else r.remove("FocusPlanner"); });
    menu.addSeparator(); menu.addAction("Exit Focus Planner", &app, &QApplication::quit);
    tray.setContextMenu(&menu); tray.show();
    QObject::connect(&tray, &QSystemTrayIcon::activated, &app, [&](QSystemTrayIcon::ActivationReason reason){ if (reason == QSystemTrayIcon::Trigger) showBoth(); });
    QObject::connect(&server, &QLocalServer::newConnection, &app, [&] {
        while (auto *socket = server.nextPendingConnection()) {
            const auto receive = [&, socket] {
                const QByteArray command = socket->readAll();
                if (command == "quit")
                    app.quit();
                else if (command == "board")
                    showBoard();
                else
                    showBoth();
                socket->disconnectFromServer();
            };
            QObject::connect(socket, &QLocalSocket::disconnected, socket, &QObject::deleteLater);
            QObject::connect(socket, &QLocalSocket::readyRead, socket, receive);
            if (socket->bytesAvailable())
                receive();
        }
    });
    showBoth();
    if (openBoard)
        showBoard();
    return app.exec();
}
#include "main.moc"
