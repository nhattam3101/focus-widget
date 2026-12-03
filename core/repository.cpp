#include "repository.h"
#include "recurrence.h"

#ifndef Q_OS_WIN
#include <KConfig>
#include <KConfigGroup>
#endif

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QLockFile>
#include <QSaveFile>
#include <QRegularExpression>
#include <QSet>
#include <QStandardPaths>
#include <QTimeZone>
#include <QUuid>

#include <algorithm>

namespace {
const QStringList taskFields{"title", "description", "categoryId", "priority", "status", "dueDate", "poster", "posterHighlight"};
const QStringList scheduleFields{"taskId", "startDateTime", "endDateTime", "isAllDay", "recurrence", "poster", "posterHighlight"};

QString timestamp()
{
    return QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);
}

QString idOf(const QJsonValue &record)
{
    return record.toObject().value("id").toString();
}

int indexOf(const QJsonArray &records, const QString &id)
{
    for (int i = 0; i < records.size(); ++i) {
        if (idOf(records[i]) == id)
            return i;
    }
    return -1;
}

QDate date(const QString &text)
{
    const auto value = QDate::fromString(text, Qt::ISODate);
    return value.toString(Qt::ISODate) == text && value.year() > 0 ? value : QDate{};
}

const QStringList categoryIcons{"sun", "graduation", "code", "dumbbell", "tag", "book", "heart", "briefcase"};

QJsonObject categoryRecord(const QString &id, const QString &name, const QString &color,
                           const QString &icon, int order, bool isDefault)
{
    const auto now = timestamp();
    return {{"id", id}, {"name", name}, {"color", color}, {"icon", icon}, {"sortOrder", order},
            {"isDefault", isDefault}, {"createdAt", now}, {"updatedAt", now}};
}

QJsonArray defaultCategories()
{
    return {categoryRecord("daily", "Daily", "#D99A23", "sun", 0, true),
            categoryRecord("university", "University", "#9564D9", "graduation", 1, true),
            categoryRecord("code", "Code", "#007AFF", "code", 2, true),
            categoryRecord("sport", "Sport", "#34A867", "dumbbell", 3, true)};
}

QJsonArray orderedCategories(QJsonArray categories)
{
    for (int index = 0; index < categories.size(); ++index) {
        auto category = categories[index].toObject();
        category.insert("sortOrder", index);
        categories[index] = category;
    }
    return categories;
}

bool validCategory(const QJsonObject &category)
{
    static const QRegularExpression hex("^#[0-9A-Fa-f]{6}$");
    const auto name = category.value("name").toString();
    return !idOf(category).isEmpty() && !name.trimmed().isEmpty() && name.size() <= 64
        && hex.match(category.value("color").toString()).hasMatch()
        && categoryIcons.contains(category.value("icon").toString());
}

QString legacyCategory(const QString &name, QJsonArray &categories)
{
    if (name == "Personal") return "daily";
    if (name == "Study") return "university";
    if (name == "Work") return "code";
    for (const auto &entry : categories) {
        if (entry.toObject().value("name").toString().compare(name.trimmed(), Qt::CaseInsensitive) == 0)
            return idOf(entry);
    }
    const auto id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    categories.append(categoryRecord(id, name.trimmed(), "#657A95", "tag", categories.size(), false));
    return id;
}

bool validTask(const QJsonObject &task)
{
    const auto title = task.value("title").toString();
    const auto description = task.value("description");
    const auto dueDate = task.value("dueDate");
    return !idOf(task).isEmpty() && !title.trimmed().isEmpty() && title.size() <= 160
        && (!task.contains("description") || (description.isString() && description.toString().size() <= 1000))
        && !task.value("categoryId").toString().isEmpty()
        && QStringList{"High", "Medium", "Low"}.contains(task.value("priority").toString())
        && QStringList{"To Do", "In Progress", "Done"}.contains(task.value("status").toString())
        && dueDate.isString() && (dueDate.toString().isEmpty() || date(dueDate.toString()).isValid());
}

bool validBaseSchedule(const QJsonObject &schedule)
{
    if (idOf(schedule).isEmpty() || !schedule.value("isAllDay").isBool())
        return false;
    const auto start = schedule.value("startDateTime").toString();
    const auto end = schedule.value("endDateTime").toString();
    if (schedule.value("isAllDay").toBool())
        return date(start).isValid() && date(end).isValid() && date(start) < date(end);
    const auto from = QDateTime::fromString(start, Qt::ISODateWithMs);
    const auto to = QDateTime::fromString(end, Qt::ISODateWithMs);
    return start.endsWith('Z') && end.endsWith('Z') && from.isValid() && to.isValid() && from < to;
}

bool validSchedule(const QJsonObject &schedule)
{
    return validBaseSchedule(schedule) && Recurrence::validExtras(schedule);
}

QSet<QString> recurringTasks(const QJsonArray &schedules)
{
    QSet<QString> ids;
    for (const auto &record : schedules) {
        if (Recurrence::isRecurring(record.toObject()))
            ids.insert(record.toObject().value("taskId").toString());
    }
    return ids;
}

bool validSnapshot(const QJsonObject &snapshot)
{
    const int version = snapshot.value("schemaVersion").toInt();
    if ((version != 2 && version != 3)
        || !snapshot.value("tasks").isArray() || !snapshot.value("schedules").isArray()
        || !snapshot.value("categories").isArray() || snapshot.value("categories").toArray().isEmpty())
        return false;

    QSet<QString> categoryIds;
    QSet<QString> categoryNames;
    for (const auto &entry : snapshot.value("categories").toArray()) {
        const auto category = entry.toObject();
        const auto name = category.value("name").toString().trimmed().toCaseFolded();
        if (!validCategory(category) || categoryNames.contains(name) || categoryIds.contains(idOf(entry)))
            return false;
        categoryIds.insert(idOf(entry));
        categoryNames.insert(name);
    }
    QSet<QString> taskIds;
    for (const auto &record : snapshot.value("tasks").toArray()) {
        if (!validTask(record.toObject()) || taskIds.contains(idOf(record))
            || !categoryIds.contains(record.toObject().value("categoryId").toString()))
            return false;
        taskIds.insert(idOf(record));
    }
    QSet<QString> scheduleIds;
    for (const auto &record : snapshot.value("schedules").toArray()) {
        const auto schedule = record.toObject();
        if (!validSchedule(schedule) || scheduleIds.contains(idOf(record))
            || !taskIds.contains(schedule.value("taskId").toString()))
            return false;
        scheduleIds.insert(idOf(record));
    }
    return true;
}

QJsonObject readObject(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return {};
    return QJsonDocument::fromJson(file.readAll()).object();
}

QJsonObject readSnapshot(const QString &path)
{
    const auto snapshot = readObject(path);
    return validSnapshot(snapshot) ? snapshot : QJsonObject{};
}

QString readLegacy(const QString &path, QJsonArray &tasks)
{
#ifdef Q_OS_WIN
    Q_UNUSED(path); Q_UNUSED(tasks);
    return {};
#else
    const KConfig config(path, KConfig::SimpleConfig);
    const auto containments = config.group("Containments");
    for (const auto &containment : containments.groupList()) {
        const auto applets = containments.group(containment).group("Applets");
        for (const auto &applet : applets.groupList()) {
            const auto instance = applets.group(applet);
            if (instance.readEntry("plugin", QString{}) != "io.github.nhattam3101.focustasks")
                continue;
            const auto general = instance.group("Configuration").group("General");
            const auto legacy = QJsonDocument::fromJson(general.readEntry("tasksJson", QString("[]")).toUtf8());
            if (!legacy.isArray())
                return QObject::tr("Legacy tasks in Plasma applet %1 could not be read.").arg(applet);
            QSet<QString> instanceIds;
            for (const auto &record : legacy.array()) {
                auto task = record.toObject();
                const auto id = idOf(task);
                auto candidate = task;
                candidate.insert("categoryId", task.value("category"));
                if (!validTask(candidate) || instanceIds.contains(id))
                    return QObject::tr("Legacy applet %1 contains invalid or duplicate records.").arg(applet);
                instanceIds.insert(id);
                const auto index = indexOf(tasks, id);
                if (index != -1 && tasks[index] != record)
                    return QObject::tr("Legacy applets disagree about a task ID.");
                if (index == -1)
                    tasks.append(task);
            }
        }
    }
    return {};
#endif
}

bool writePrivate(const QString &path, const QByteArray &data)
{
    QSaveFile file(path);
    return file.open(QIODevice::WriteOnly)
        && file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner)
        && file.write(data) == data.size() && file.commit();
}

bool writeSnapshot(const QString &path, const QJsonObject &snapshot)
{
    return writePrivate(path, QJsonDocument(snapshot).toJson());
}

void patch(QJsonObject &record, const QVariantMap &changes, const QStringList &fields)
{
    for (const auto &field : fields) {
        if (changes.contains(field))
            record.insert(field, QJsonValue::fromVariant(changes.value(field)));
    }
}

const QStringList posterFields{"poster", "posterHighlight"};

const QStringList seasonalFields{"mode", "theme", "baseTheme", "intensity", "greeting", "animations", "eventCardStyle"};

bool validThemeId(const QJsonValue &value)
{
    static const QRegularExpression id("^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$");
    const auto text = value.toString();
    return text.size() <= 64 && id.match(text).hasMatch();
}

QJsonObject seasonalSettings(const QJsonObject &snapshot)
{
    const auto stored = snapshot.value("seasonalPreferences").toObject();
    QJsonObject settings{{"mode", "automatic"}, {"theme", "default"}, {"intensity", "standard"},
                         {"baseTheme", "default"}, {"overrides", QJsonObject{}},
                         {"greeting", true}, {"animations", false}, {"eventCardStyle", "solid"}};
    for (auto it = stored.begin(); it != stored.end(); ++it)
        settings.insert(it.key(), it.value());
    return settings;
}

bool validSeasonalSettings(const QJsonObject &settings)
{
    return QStringList{"automatic", "manual"}.contains(settings.value("mode").toString())
        && validThemeId(settings.value("theme")) && validThemeId(settings.value("baseTheme"))
        && QStringList{"minimal", "standard", "festive"}.contains(settings.value("intensity").toString())
        && QStringList{"solid", "pastel", "outline", "liquid-glass"}.contains(settings.value("eventCardStyle").toString())
        && settings.value("greeting").isBool() && settings.value("animations").isBool()
        && settings.value("overrides").isObject();
}

QJsonArray existingPlasmaApplets()
{
#ifdef Q_OS_WIN
    return {};
#else
    const auto path = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + "/plasma-org.kde.plasma.desktop-appletsrc";
    const KConfig config(path, KConfig::SimpleConfig);
    const auto containments = config.group("Containments");
    QJsonArray ids;
    for (const auto &containment : containments.groupList()) {
        const auto applets = containments.group(containment).group("Applets");
        for (const auto &id : applets.groupList()) {
            const auto plugin = applets.group(id).readEntry("plugin", QString{});
            if (plugin == "io.github.nhattam3101.focustasks" || plugin == "io.github.nhattam3101.weeklycalendar")
                ids.append(id);
        }
    }
    return ids;
#endif
}

void changeStatus(QJsonObject &task, const QJsonValue &status)
{
    task.insert("status", status);
    task.insert("statusRevision", QUuid::createUuid().toString(QUuid::WithoutBraces));
    task.insert("completedAt", status == QJsonValue("Done") ? timestamp() : QString{});
}

bool insertTask(QJsonObject &snapshot, QJsonArray &tasks, const QVariantMap &fields)
{
    const auto id = fields.value("id").toString();
    if (indexOf(tasks, id) != -1)
        return false;
    QJsonObject task{{"id", id}};
    patch(task, fields, taskFields);
    if (!validTask(task))
        return false;
    task.insert("createdAt", timestamp());
    task.insert("updatedAt", task.value("createdAt"));
    const auto order = snapshot.value("nextSortOrder").toDouble(-1);
    task.insert("sortOrder", order);
    snapshot.insert("nextSortOrder", order - 1);
    changeStatus(task, task.value("status"));
    tasks.prepend(task);
    return true;
}

QJsonArray eraseTasks(QJsonArray &tasks, QJsonArray &schedules, const QSet<QString> &ids, QJsonArray &deletedSchedules)
{
    QJsonArray removed;
    for (int i = 0; i < tasks.size();) {
        if (ids.contains(idOf(tasks[i])))
            removed.append(tasks.takeAt(i));
        else
            ++i;
    }
    for (int i = 0; i < schedules.size();) {
        if (ids.contains(schedules[i].toObject().value("taskId").toString()))
            deletedSchedules.append(schedules.takeAt(i));
        else
            ++i;
    }
    return removed;
}
}

Repository::Repository(QObject *parent)
    : QObject(parent)
    , m_directory(QStandardPaths::writableLocation(
#ifdef Q_OS_WIN
        QStandardPaths::AppLocalDataLocation))
#else
        QStandardPaths::GenericDataLocation) + "/focus-planner")
#endif
    , m_file(m_directory + "/planner.json")
{
    m_reloadTimer.setSingleShot(true);
    m_reloadTimer.setInterval(30);
    connect(&m_reloadTimer, &QTimer::timeout, this, &Repository::reload);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this] {
        m_reloadTimer.start();
    });
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this] {
        m_reloadTimer.start();
    });
    if (!QDir().mkpath(m_directory)) {
        setError(tr("Cannot create the Focus Planner data directory."));
        return;
    }
    if (!(m_watchAvailable = m_watcher.addPath(m_directory))) {
        setError(tr("Cannot watch the Focus Planner data directory."));
        return;
    }
    if (initialize())
        reload();
}

QVariantList Repository::tasks() const
{
    return m_snapshot.value("tasks").toArray().toVariantList();
}

QVariantList Repository::schedules() const
{
    return m_snapshot.value("schedules").toArray().toVariantList();
}

QVariantList Repository::categories() const
{
    return m_snapshot.value("categories").toArray().toVariantList();
}

QVariantMap Repository::seasonalPreferences() const
{
    const auto settings = seasonalSettings(m_snapshot);
    return (validSeasonalSettings(settings) ? settings : seasonalSettings({})).toVariantMap();
}

QStringList Repository::legacyLightApplets() const
{
    QStringList ids;
    for (const auto &entry : m_snapshot.value("legacyLightApplets").toArray())
        ids.append(entry.toString());
    return ids;
}

bool Repository::updateSeasonalPreferences(const QVariantMap &changes)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto settings = seasonalSettings(snapshot);
        patch(settings, changes, seasonalFields);
        if (changes.contains("overrides")) {
            const auto updates = QJsonValue::fromVariant(changes.value("overrides"));
            if (!updates.isObject())
                return tr("Invalid seasonal overrides.");
            auto overrides = settings.value("overrides").toObject();
            const auto entries = updates.toObject();
            for (auto it = entries.begin(); it != entries.end(); ++it) {
                if (!validThemeId(it.key()) || !it.value().isBool())
                    return tr("Invalid seasonal override.");
                overrides.insert(it.key(), it.value());
            }
            settings.insert("overrides", overrides);
        }
        if (!validSeasonalSettings(settings))
            return tr("Choose a supported seasonal theme and intensity.");
        snapshot.insert("seasonalPreferences", settings);
        return {};
    });
}

bool Repository::saveCategory(const QString &id, const QVariantMap &fields, bool editing)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto categories = snapshot.value("categories").toArray();
        const auto index = indexOf(categories, id);
        if ((index >= 0) != editing)
            return tr("This category was deleted or its ID is already in use.");
        auto category = editing ? categories[index].toObject()
            : categoryRecord(id, {}, {}, {}, categories.size(), false);
        patch(category, fields, {"name", "color", "icon"});
        category.insert("name", category.value("name").toString().trimmed());
        category.insert("updatedAt", timestamp());
        if (!validCategory(category))
            return tr("Enter a name, a hex color such as #007AFF and a category icon.");
        for (const auto &record : categories) {
            if (idOf(record) != id && record.toObject().value("name").toString().compare(
                    category.value("name").toString(), Qt::CaseInsensitive) == 0)
                return tr("That category name is already in use.");
        }
        if (editing)
            categories[index] = category;
        else
            categories.append(category);
        snapshot.insert("categories", categories);
        return {};
    });
}

bool Repository::moveCategory(const QString &id, int direction)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto categories = snapshot.value("categories").toArray();
        const auto index = indexOf(categories, id);
        if (index < 0)
            return tr("This category was deleted.");
        const auto destination = index + (direction < 0 ? -1 : 1);
        if (destination >= 0 && destination < categories.size()) {
            categories.insert(destination, categories.takeAt(index));
            snapshot.insert("categories", orderedCategories(categories));
        }
        return {};
    });
}

bool Repository::deleteCategory(const QString &id, const QString &replacement)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto categories = snapshot.value("categories").toArray();
        auto tasks = snapshot.value("tasks").toArray();
        const auto index = indexOf(categories, id);
        if (index < 0 || categories.size() < 2)
            return tr("At least one available category is required.");
        for (int i = 0; i < tasks.size(); ++i) {
            auto task = tasks[i].toObject();
            if (task.value("categoryId").toString() != id)
                continue;
            if (id == replacement || indexOf(categories, replacement) < 0)
                return tr("Choose a category for the affected tasks.");
            task.insert("categoryId", replacement);
            task.insert("updatedAt", timestamp());
            tasks[i] = task;
        }
        categories.removeAt(index);
        snapshot.insert("categories", orderedCategories(categories));
        snapshot.insert("tasks", tasks);
        return {};
    });
}

QString Repository::newId() const
{
    return QUuid::createUuid().toString(QUuid::WithoutBraces);
}

void Repository::publish(const QJsonObject &snapshot, bool ready)
{
    if (snapshot == m_snapshot && ready == m_ready)
        return;
    const bool seasonalChanged = seasonalSettings(m_snapshot) != seasonalSettings(snapshot);
    const bool modelChanged = m_ready != ready
        || m_snapshot.value("tasks") != snapshot.value("tasks")
        || m_snapshot.value("schedules") != snapshot.value("schedules")
        || m_snapshot.value("categories") != snapshot.value("categories")
        || m_snapshot.value("legacyLightApplets") != snapshot.value("legacyLightApplets");
    m_snapshot = snapshot;
    m_ready = ready;
    if (modelChanged)
        emit snapshotChanged();
    if (seasonalChanged)
        emit seasonalPreferencesChanged();
}

void Repository::setError(const QString &message)
{
    if (m_error != message) {
        m_error = message;
        emit errorChanged();
    }
}

bool Repository::initialize()
{
    const auto current = readObject(m_file);
    if (validSnapshot(current) && current.contains("legacyLightApplets") && current.value("schemaVersion").toInt() == 3)
        return true;
    QLockFile lock(m_file + ".lock");
    if (!lock.tryLock(150)) {
        setError(tr("Focus Planner storage is busy or cannot be locked."));
        return false;
    }

    const bool exists = QFileInfo::exists(m_file);
    auto snapshot = readObject(m_file);
    if (validSnapshot(snapshot)) {
        if (snapshot.value("schemaVersion").toInt() == 2) {
            const auto backup = m_directory + "/planner.schema2.backup";
            if (!QFileInfo::exists(backup) && !writeSnapshot(backup, snapshot)) {
                setError(tr("Could not back up the planner before upgrading."));
                return false;
            }
            snapshot.insert("schemaVersion", 3);
        }
        if (!snapshot.contains("legacyLightApplets"))
            snapshot.insert("legacyLightApplets", existingPlasmaApplets());
        if (writeSnapshot(m_file, snapshot))
            return true;
        setError(tr("Could not upgrade the planner. The original data is still available."));
        return false;
    }
    if (exists && (snapshot.value("schemaVersion").toInt() != 1
        || !snapshot.value("tasks").isArray() || !snapshot.value("schedules").isArray())) {
        setError(tr("Shared planner storage is invalid or from a newer version."));
        return false;
    }
    if (!exists && QFileInfo::exists(m_directory + "/planner.previous.json")) {
        setError(tr("The shared planner file is missing. Restore a backup before continuing."));
        return false;
    }

    const auto originalBackup = m_directory + "/legacy-appletsrc.backup";
    const auto legacyPath = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + "/plasma-org.kde.plasma.desktop-appletsrc";
    auto tasks = snapshot.value("tasks").toArray();
    auto categories = defaultCategories();
    if (QFileInfo::exists(legacyPath) && (!exists || QFileInfo::exists(originalBackup))) {
        QJsonArray alreadyMigrated;
        if (exists) {
            const auto error = readLegacy(originalBackup, alreadyMigrated);
            if (!error.isEmpty()) {
                setError(error);
                return false;
            }
        }
        QFile source(legacyPath);
        if (!source.open(QIODevice::ReadOnly)) {
            setError(tr("Could not read the legacy Plasma configuration."));
            return false;
        }
        const auto bytes = source.readAll();
        const auto backupPath = QFileInfo::exists(originalBackup)
            ? m_directory + "/legacy-appletsrc.pre14.backup" : originalBackup;
        if (source.error() != QFileDevice::NoError || !writePrivate(backupPath, bytes)) {
            setError(tr("Could not back up the legacy Plasma configuration."));
            return false;
        }
        QJsonArray late;
        const auto error = readLegacy(backupPath, late);
        if (!error.isEmpty() && !exists) {
            setError(error);
            return false;
        }
        // In an already authoritative store, a damaged legacy source must not block its upgrade.
        // The exact legacy bytes are retained for recovery.
        if (error.isEmpty()) {
            for (const auto &record : late) {
                const auto id = idOf(record);
                if (indexOf(tasks, id) != -1 || indexOf(alreadyMigrated, id) != -1)
                    continue;
                auto task = record.toObject();
                task.insert("sortOrder", tasks.isEmpty() ? 0 : tasks.last().toObject().value("sortOrder").toDouble() + 1);
                task.insert("createdAt", QString{});
                task.insert("updatedAt", QString{});
                task.insert("completedAt", QString{});
                tasks.append(task);
            }
        }
    }
    for (int index = 0; index < tasks.size(); ++index) {
        auto task = tasks[index].toObject();
        task.insert("categoryId", legacyCategory(task.take("category").toString(), categories));
        tasks[index] = task;
    }

    const auto before = snapshot;
    snapshot.insert("schemaVersion", 3);
    snapshot.insert("legacyLightApplets", exists ? existingPlasmaApplets() : QJsonArray{});
    snapshot.insert("tasks", tasks);
    snapshot.insert("schedules", before.value("schedules").toArray());
    snapshot.insert("categories", categories);
    if (!validSnapshot(snapshot)) {
        setError(tr("Cannot upgrade the planner because its data is invalid."));
        return false;
    }
    const auto schema1Backup = m_directory + "/planner.schema1.backup";
    if ((exists && !QFileInfo::exists(schema1Backup) && !writeSnapshot(schema1Backup, before))
        || !writeSnapshot(m_file, snapshot)) {
        setError(tr("Could not write the upgraded planner. The original data is still available."));
        return false;
    }
    return true;
}

void Repository::reload()
{
    if (!m_watcher.directories().contains(m_directory)) {
        m_watchAvailable = m_watcher.addPath(m_directory);
        if (!m_watchAvailable) {
            publish(m_snapshot, false);
            setError(tr("The shared planner directory is unavailable."));
            return;
        }
    }
    if (QFileInfo::exists(m_file) && !m_watcher.files().contains(m_file))
        m_watcher.addPath(m_file);
    auto snapshot = readSnapshot(m_file);
    if (snapshot.value("schemaVersion").toInt() == 2)
        snapshot = initialize() ? readSnapshot(m_file) : QJsonObject{};
    if (snapshot.isEmpty()) {
        if (m_seenStore || m_error.isEmpty())
            setError(tr("Shared planner storage is missing, invalid, or from a newer version."));
        publish(m_snapshot, false);
        return;
    }
    m_seenStore = true;
    if (snapshot != m_snapshot || !m_ready)
        setError({});
    publish(snapshot, true);
}

bool Repository::transact(const std::function<QString(QJsonObject &)> &operation)
{
    if (!m_ready) {
        if (m_error.isEmpty())
            setError(tr("Shared planner storage is unavailable."));
        return false;
    }
    QLockFile lock(m_file + ".lock");
    if (!lock.tryLock(150)) {
        setError(tr("Focus Planner storage is busy or cannot be locked. Try again."));
        return false;
    }
    const auto before = readSnapshot(m_file);
    if (before.value("schemaVersion").toInt() != 3) {
        lock.unlock();
        reload();
        return false;
    }
    auto after = before;
    const auto error = operation(after);
    if (!error.isEmpty() || !validSnapshot(after)) {
        publish(before, true);
        setError(error.isEmpty() ? tr("The change would make the planner invalid.") : error);
        return false;
    }
    if (after != before
        && (!writeSnapshot(m_directory + "/planner.previous.json", before) || !writeSnapshot(m_file, after))) {
        setError(tr("Could not save the planner. The previous data is still available."));
        return false;
    }
    setError({});
    publish(after, true);
    return true;
}

bool Repository::createTask(const QVariantMap &fields)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto tasks = snapshot.value("tasks").toArray();
        if (!insertTask(snapshot, tasks, fields))
            return tr("The task is invalid or its ID is already in use.");
        snapshot.insert("tasks", tasks);
        return {};
    });
}

bool Repository::editTask(const QString &id, const QVariantMap &changes)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto tasks = snapshot.value("tasks").toArray();
        const auto index = indexOf(tasks, id);
        if (index == -1)
            return tr("This task was deleted.");
        const auto original = tasks[index].toObject();
        auto task = original;
        patch(task, changes, taskFields);
        if (!validTask(task))
            return tr("Check the task title, description and deadline.");
        if (task != original) {
            if (task.value("status") != original.value("status"))
                changeStatus(task, task.value("status"));
            task.insert("updatedAt", timestamp());
            tasks[index] = task;
            snapshot.insert("tasks", tasks);
        }
        return {};
    });
}

bool Repository::deleteTask(const QString &id)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto tasks = snapshot.value("tasks").toArray();
        auto schedules = snapshot.value("schedules").toArray();
        QJsonArray removed;
        eraseTasks(tasks, schedules, {id}, removed);
        snapshot.insert("tasks", tasks);
        snapshot.insert("schedules", schedules);
        return {};
    });
}

bool Repository::saveSchedule(const QVariantMap &fields, bool editing, const QVariantMap &newTask)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto tasks = snapshot.value("tasks").toArray();
        if (!newTask.isEmpty() && !insertTask(snapshot, tasks, newTask))
            return tr("The new task is invalid or its ID is already in use.");

        if (newTask.isEmpty() && fields.contains("categoryId")) {
            const auto taskId = fields.value("taskId").toString();
            const auto scheduleIndex = indexOf(snapshot.value("schedules").toArray(), fields.value("id").toString());
            const auto linkedId = scheduleIndex < 0 ? taskId
                : snapshot.value("schedules").toArray()[scheduleIndex].toObject().value("taskId").toString();
            const auto taskIndex = indexOf(tasks, linkedId);
            if (taskIndex < 0)
                return tr("The scheduled task was deleted.");
            auto task = tasks[taskIndex].toObject();
            patch(task, fields, {"categoryId"});
            task.insert("updatedAt", timestamp());
            tasks[taskIndex] = task;
        }

        auto schedules = snapshot.value("schedules").toArray();
        const auto id = fields.value("id").toString();
        const auto index = indexOf(schedules, id);
        if ((index != -1) != editing)
            return tr("This schedule was deleted or its ID is already in use.");
        auto schedule = editing ? schedules[index].toObject() : QJsonObject{{"id", id}, {"createdAt", timestamp()}};
        patch(schedule, fields, scheduleFields);
        if (schedule.value("recurrence").isNull()) {
            schedule.remove("recurrence");
            schedule.remove("exceptions");
            schedule.remove("doneDates");
        }
        if (!validSchedule(schedule))
            return tr("Enter a valid date and an end time after the start.");
        if (indexOf(tasks, schedule.value("taskId").toString()) == -1)
            return tr("The scheduled task was deleted.");
        schedule.insert("updatedAt", timestamp());
        if (editing)
            schedules[index] = schedule;
        else
            schedules.append(schedule);

        snapshot.insert("tasks", tasks);
        snapshot.insert("schedules", schedules);
        return {};
    });
}

bool Repository::removeSchedule(const QString &id)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto schedules = snapshot.value("schedules").toArray();
        const auto index = indexOf(schedules, id);
        if (index != -1) {
            schedules.removeAt(index);
            snapshot.insert("schedules", schedules);
        }
        return {};
    });
}

QVariantMap Repository::bulk(const QString &action, const QStringList &selected)
{
    QJsonArray affected;
    QJsonArray deletedSchedules;
    QSet<QString> ids(selected.begin(), selected.end());
    if (!transact([&](QJsonObject &snapshot) -> QString {
        auto tasks = snapshot.value("tasks").toArray();
        auto schedules = snapshot.value("schedules").toArray();
        // Recurring series are never completed or deleted in bulk; occurrences carry their own state.
        ids.subtract(recurringTasks(schedules));
        if (action == "complete") {
            for (int index = 0; index < tasks.size(); ++index) {
                auto task = tasks[index].toObject();
                if (!ids.contains(idOf(task)) || task.value("status") == QJsonValue("Done"))
                    continue;
                const auto prior = task.value("status");
                changeStatus(task, "Done");
                affected.append(QJsonObject{{"id", idOf(task)}, {"status", prior},
                                             {"revision", task.value("statusRevision")}});
                task.insert("updatedAt", timestamp());
                tasks[index] = task;
            }
        } else if (action == "clear" || action == "remove") {
            QSet<QString> eligible;
            for (const auto &record : tasks) {
                if (ids.contains(idOf(record))
                    && (action == "remove" || record.toObject().value("status") == QJsonValue("Done")))
                    eligible.insert(idOf(record));
            }
            affected = eraseTasks(tasks, schedules, eligible, deletedSchedules);
        } else {
            return tr("Unknown bulk action.");
        }
        snapshot.insert("tasks", tasks);
        snapshot.insert("schedules", schedules);
        return {};
    }))
        return {};
    return {{"action", action}, {"count", affected.size()}, {"tasks", affected.toVariantList()},
            {"schedules", deletedSchedules.toVariantList()}};
}

bool Repository::undo(const QVariantMap &token)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto tasks = snapshot.value("tasks").toArray();
        auto schedules = snapshot.value("schedules").toArray();
        const auto previous = QJsonArray::fromVariantList(token.value("tasks").toList());
        if (token.value("action") == "complete") {
            for (const auto &record : previous) {
                const auto index = indexOf(tasks, idOf(record));
                if (index == -1)
                    continue;
                auto task = tasks[index].toObject();
                const auto prior = record.toObject();
                if (task.value("statusRevision") != prior.value("revision"))
                    continue;
                changeStatus(task, prior.value("status"));
                task.insert("updatedAt", timestamp());
                tasks[index] = task;
            }
        } else {
            QSet<QString> restored;
            for (const auto &record : previous) {
                if (indexOf(tasks, idOf(record)) == -1) {
                    auto task = record.toObject();
                    const auto categories = snapshot.value("categories").toArray();
                    if (indexOf(categories, task.value("categoryId").toString()) < 0)
                        task.insert("categoryId", idOf(categories.first()));
                    tasks.append(task);
                    restored.insert(idOf(record));
                }
            }
            for (const auto &record : QJsonArray::fromVariantList(token.value("schedules").toList())) {
                if (restored.contains(record.toObject().value("taskId").toString())
                    && indexOf(schedules, idOf(record)) == -1)
                    schedules.append(record);
            }
            auto ordered = tasks.toVariantList();
            std::stable_sort(ordered.begin(), ordered.end(), [](const QVariant &left, const QVariant &right) {
                return left.toMap().value("sortOrder").toDouble() < right.toMap().value("sortOrder").toDouble();
            });
            tasks = QJsonArray::fromVariantList(ordered);
        }
        snapshot.insert("tasks", tasks);
        snapshot.insert("schedules", schedules);
        return {};
    });
}

QVariantList Repository::occurrences(const QString &from, const QString &to) const
{
    const auto first = QDate::fromString(from, Qt::ISODate);
    const auto last = QDate::fromString(to, Qt::ISODate);
    QJsonArray result;
    if (!first.isValid() || !last.isValid() || last < first || first.daysTo(last) > 400)
        return {};
    QSet<QString> doneTasks;
    for (const auto &task : m_snapshot.value("tasks").toArray()) {
        if (task.toObject().value("status") == QJsonValue("Done"))
            doneTasks.insert(idOf(task));
    }
    for (const auto &record : m_snapshot.value("schedules").toArray()) {
        auto schedule = record.toObject();
        if (Recurrence::isRecurring(schedule)) {
            for (const auto &occurrence : Recurrence::occurrences(schedule, first, last))
                result.append(occurrence);
            continue;
        }
        schedule.insert("seriesId", idOf(record));
        schedule.insert("recurring", false);
        schedule.insert("done", doneTasks.contains(schedule.value("taskId").toString()));
        schedule.insert("occurrenceDate", Recurrence::startDate(schedule).toString(Qt::ISODate));
        result.append(schedule);
    }
    return result.toVariantList();
}

bool Repository::setOccurrenceDone(const QString &seriesId, const QString &day, bool done)
{
    return transact([&](QJsonObject &snapshot) -> QString {
        auto schedules = snapshot.value("schedules").toArray();
        const auto index = indexOf(schedules, seriesId);
        if (index == -1)
            return tr("This schedule was deleted.");
        auto series = schedules[index].toObject();
        if (!Recurrence::hasOccurrence(series, date(day)))
            return tr("This occurrence no longer exists.");
        QSet<QString> dates;
        for (const auto &entry : series.value("doneDates").toArray())
            dates.insert(entry.toString());
        if (done) dates.insert(day); else dates.remove(day);
        auto list = QStringList(dates.begin(), dates.end());
        list.sort();
        series.insert("doneDates", QJsonArray::fromStringList(list));
        schedules[index] = series;
        snapshot.insert("schedules", schedules);
        return {};
    });
}

namespace {
// Ends the series the day before `day`, keeping only earlier exceptions/completions.
void truncateSeries(QJsonObject &series, const QDate &day)
{
    auto rule = series.value("recurrence").toObject();
    rule.insert("endType", "until");
    rule.insert("until", day.addDays(-1).toString(Qt::ISODate));
    rule.remove("count");
    series.insert("recurrence", rule);
    QJsonObject exceptions;
    const auto old = series.value("exceptions").toObject();
    for (auto it = old.begin(); it != old.end(); ++it) {
        if (QDate::fromString(it.key(), Qt::ISODate) < day)
            exceptions.insert(it.key(), it.value());
    }
    QJsonArray done;
    for (const auto &entry : series.value("doneDates").toArray()) {
        if (QDate::fromString(entry.toString(), Qt::ISODate) < day)
            done.append(entry);
    }
    series.insert("exceptions", exceptions);
    series.insert("doneDates", done);
}
}

bool Repository::removeOccurrence(const QString &seriesId, const QString &day, const QString &scope)
{
    if (scope != "this" && scope != "following" && scope != "all")
        return false;
    return transact([&](QJsonObject &snapshot) -> QString {
        auto schedules = snapshot.value("schedules").toArray();
        const auto index = indexOf(schedules, seriesId);
        const auto date = QDate::fromString(day, Qt::ISODate);
        if (index == -1)
            return tr("This schedule was deleted.");
        auto series = schedules[index].toObject();
        if (scope != "all" && !Recurrence::hasOccurrence(series, date))
            return tr("This occurrence no longer exists.");
        if (!Recurrence::isRecurring(series) || scope == "all"
            || (scope == "following" && date <= Recurrence::startDate(series))) {
            schedules.removeAt(index);
        } else if (scope == "following") {
            truncateSeries(series, date);
            schedules[index] = series;
        } else {
            auto exceptions = series.value("exceptions").toObject();
            exceptions.insert(day, QJsonObject{{"skipped", true}});
            series.insert("exceptions", exceptions);
            schedules[index] = series;
        }
        snapshot.insert("schedules", schedules);
        return {};
    });
}

bool Repository::editOccurrence(const QString &seriesId, const QString &day, const QString &scope,
                                const QVariantMap &fields)
{
    if (scope != "this" && scope != "following" && scope != "all")
        return false;
    return transact([&](QJsonObject &snapshot) -> QString {
        auto tasks = snapshot.value("tasks").toArray();
        auto schedules = snapshot.value("schedules").toArray();
        const auto index = indexOf(schedules, seriesId);
        const auto date = QDate::fromString(day, Qt::ISODate);
        if (index == -1 || !date.isValid())
            return tr("This schedule was deleted.");
        auto series = schedules[index].toObject();
        const bool recurring = Recurrence::isRecurring(series);
        if (scope != "all" && !Recurrence::hasOccurrence(series, date))
            return tr("This occurrence no longer exists.");
        const bool allDay = fields.contains("isAllDay") ? fields.value("isAllDay").toBool() : series.value("isAllDay").toBool();
        auto current = recurring ? Recurrence::baseOccurrence(series, date) : series;
        const auto exception = series.value("exceptions").toObject().value(day).toObject();
        const auto occStart = exception.value("startDateTime").toString(current.value("startDateTime").toString());
        const auto occEnd = exception.value("endDateTime").toString(current.value("endDateTime").toString());
        const auto newStart = fields.value("startDateTime", occStart).toString();
        const auto newEnd = fields.value("endDateTime", occEnd).toString();
        const bool hasRule = fields.contains("recurrence");
        const auto rule = QJsonValue::fromVariant(fields.value("recurrence"));

        if (fields.contains("categoryId")) {
            const auto taskIndex = indexOf(tasks, series.value("taskId").toString());
            if (taskIndex < 0)
                return tr("The scheduled task was deleted.");
            auto task = tasks[taskIndex].toObject();
            patch(task, fields, {"categoryId"});
            task.insert("updatedAt", timestamp());
            tasks[taskIndex] = task;
        }
        QString effective = scope;
        if (!recurring || (scope == "following" && date <= Recurrence::startDate(series)))
            effective = "all";

        const bool timingChanged = newStart != occStart || newEnd != occEnd || allDay != series.value("isAllDay").toBool();
        const bool posterChanged = fields.contains("poster") || fields.contains("posterHighlight");
        if (!hasRule && !timingChanged && (!posterChanged || effective == "all")) {
            if (posterChanged) {
                patch(series, fields, posterFields);
                schedules[index] = series;
                snapshot.insert("schedules", schedules);
            }
            snapshot.insert("tasks", tasks);
            return {};
        }

        if (effective == "this") {
            if (allDay != series.value("isAllDay").toBool())
                return tr("Change the series to switch between all-day and timed events.");
            auto edited = series;
            edited.insert("startDateTime", newStart);
            edited.insert("endDateTime", newEnd);
            if (!validBaseSchedule(edited))
                return tr("Enter a valid date and an end time after the start.");
            auto exceptions = series.value("exceptions").toObject();
            auto updated = exception;
            if (timingChanged) {
                updated.insert("startDateTime", newStart);
                updated.insert("endDateTime", newEnd);
            }
            patch(updated, fields, posterFields);
            if (updated.value("poster").isString() && updated.value("poster").toString().isEmpty())
                updated.remove("poster");
            if (updated.isEmpty())
                exceptions.remove(day);
            else
                exceptions.insert(day, updated);
            series.insert("exceptions", exceptions);
            schedules[index] = series;
        } else if (effective == "all") {
            // Move the series by the same offset the edited occurrence moved.
            QDate newDay = date;
            if (allDay) newDay = QDate::fromString(newStart, Qt::ISODate);
            else newDay = QDateTime::fromString(newStart, Qt::ISODateWithMs).toLocalTime().date();
            const auto shift = date.daysTo(newDay);
            const auto baseDay = Recurrence::startDate(series);
            QJsonObject moved = series;
            moved.insert("isAllDay", allDay);
            if (allDay) {
                const auto length = QDate::fromString(newStart, Qt::ISODate).daysTo(QDate::fromString(newEnd, Qt::ISODate));
                moved.insert("startDateTime", baseDay.addDays(shift).toString(Qt::ISODate));
                moved.insert("endDateTime", baseDay.addDays(shift + length).toString(Qt::ISODate));
            } else {
                const auto start = QDateTime::fromString(newStart, Qt::ISODateWithMs);
                const auto length = start.msecsTo(QDateTime::fromString(newEnd, Qt::ISODateWithMs));
                const QDateTime baseStart(baseDay.addDays(shift), start.toLocalTime().time(), QTimeZone::LocalTime);
                moved.insert("startDateTime", baseStart.toUTC().toString(Qt::ISODateWithMs));
                moved.insert("endDateTime", baseStart.addMSecs(length).toUTC().toString(Qt::ISODateWithMs));
            }
            if (allDay != series.value("isAllDay").toBool())
                moved.remove("exceptions");
            if (hasRule) {
                if (rule.isObject()) moved.insert("recurrence", rule);
                else { moved.remove("recurrence"); moved.remove("exceptions"); moved.remove("doneDates"); }
            }
            patch(moved, fields, posterFields);
            moved.insert("updatedAt", timestamp());
            schedules[index] = moved;
        } else {
            QJsonObject tail = series;
            const auto previousRule = series.value("recurrence").toObject();
            truncateSeries(series, date);
            auto tailRule = hasRule && rule.isObject() ? rule.toObject() : tail.value("recurrence").toObject();
            if (!hasRule && tailRule.value("endType").toString() == "count")
                tailRule.insert("count", qMax(1, previousRule.value("count").toInt() - Recurrence::countBefore(tail, date)));
            tail.insert("id", newId());
            tail.insert("isAllDay", allDay);
            tail.insert("startDateTime", timingChanged ? newStart : current.value("startDateTime").toString());
            tail.insert("endDateTime", timingChanged ? newEnd : current.value("endDateTime").toString());
            patch(tail, fields, posterFields);
            tail.insert("createdAt", timestamp());
            tail.insert("updatedAt", timestamp());
            if (hasRule && !rule.isObject())
                tail.remove("recurrence");
            else
                tail.insert("recurrence", tailRule);
            const QDate newDay = Recurrence::startDate(tail);
            QJsonObject exceptions;
            const auto old = tail.value("exceptions").toObject();
            for (auto it = old.begin(); it != old.end(); ++it) {
                if (tail.contains("recurrence") && allDay == series.value("isAllDay").toBool()
                    && newDay == date && QDate::fromString(it.key(), Qt::ISODate) >= date) {
                    auto preserved = it.value().toObject();
                    if (it.key() == day) {
                        for (const auto &field : posterFields) {
                            if (fields.contains(field))
                                preserved.remove(field);
                        }
                        if (timingChanged) {
                            preserved.remove("startDateTime");
                            preserved.remove("endDateTime");
                        }
                    }
                    if (!preserved.isEmpty())
                        exceptions.insert(it.key(), preserved);
                }
            }
            QJsonArray done;
            for (const auto &entry : tail.value("doneDates").toArray()) {
                if (tail.contains("recurrence") && newDay == date && QDate::fromString(entry.toString(), Qt::ISODate) >= date)
                    done.append(entry);
            }
            tail.insert("exceptions", exceptions);
            tail.insert("doneDates", done);
            schedules[index] = series;
            schedules.insert(index + 1, tail);
        }
        snapshot.insert("tasks", tasks);
        snapshot.insert("schedules", schedules);
        return {};
    });
}
