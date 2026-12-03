import QtQuick
import QtTest
import FocusPlanner 1.0 as Core
import "../plasmoid/contents/ui" as Focus
import "../calendar-plasmoid/contents/ui" as Weekly
import "../plasmoid/contents/ui/Seasons.js" as Seasons
import "../plasmoid/contents/ui/Tasks.js" as Tasks

Item {
    id: root
    width: 1100
    height: 665

    QtObject { id: clock; property string day: "2026-07-04"; function refresh() {} }
    QtObject { id: taskConfig; property string themeMode: "light" }
    QtObject { id: calendarConfig; property string themeMode: "dark" }
    Core.Repository { id: tasks }
    Core.Repository { id: calendar }
    Focus.FocusView {
        id: focusView
        width: 355
        height: 620
        taskConfig: taskConfig
        repository: tasks
        localClock: clock
    }
    Weekly.CalendarView {
        id: calendarView
        x: 365
        width: 716
        height: 620
        plannerConfig: calendarConfig
        repository: calendar
        localClock: clock
        selectedDay: "2026-07-04"
    }
    SignalSpy { id: taskChanges; target: tasks; signalName: "snapshotChanged" }

    TestCase {
        name: "Seasonal"
        when: windowShown

        function visualChild(item, name) {
            if (!item)
                return null
            if (item.objectName === name)
                return item
            for (const child of item.children ?? []) {
                const match = visualChild(child, name)
                if (match)
                    return match
            }
            return null
        }

        function named(item, name) {
            return findChild(item, name) ?? visualChild(item.contentItem ?? item, name)
        }

        function control(item, name) {
            tryVerify(() => named(item, name)?.visible, 2000, "Missing or hidden " + name)
            return named(item, name)
        }

        function cleanup() {
            for (const view of [focusView, calendarView]) {
                const dialog = findChild(view, "appearanceSettings")
                if (dialog?.visible)
                    dialog.reject()
            }
            calendarView.visible = true
        }

        function click(item, name) {
            const target = control(item, name)
            waitForRendering(target)
            mouseClick(target)
        }

        function openDialog(view, menu, action) {
            click(view, menu)
            click(view, action)
            return control(view, "appearanceSettings")
        }

        function init() {
            failOnWarning(/.*/)
            taskConfig.themeMode = "light"
            calendarConfig.themeMode = "dark"
            clock.day = "2026-07-04"
            focusView.width = 355
            focusView.height = 620
            calendarView.width = 716
            calendarView.height = 620
            verify(tasks.ready)
            verify(calendar.ready)
            if (tasks.tasks.length)
                tasks.bulk("remove", tasks.tasks.map(task => task.id))
            tryCompare(calendar, "tasks", [])
            verify(tasks.updateSeasonalPreferences(Seasons.preferences))
            tryCompare(calendarView, "activeSeason", "default")
        }

        function test_datesAndPrecedence() {
            const cases = [
                ["2026-11-30", "default"], ["2026-12-01", "christmas"], ["2026-12-26", "christmas"],
                ["2026-12-27", "new-year"], ["2027-01-01", "new-year"], ["2027-01-05", "new-year"],
                ["2027-01-06", "default"], ["2027-01-22", "default"], ["2027-01-23", "tet"],
                ["2027-02-06", "tet"], ["2027-02-15", "tet"], ["2027-02-16", "default"],
                ["2024-02-10", "tet"], ["2025-01-29", "tet"], ["2026-02-17", "tet"],
                ["2028-01-26", "tet"], ["2029-02-13", "tet"], ["2030-02-02", "tet"],
                ["2035-02-08", "tet"], ["2036-02-08", "default"]
            ]
            for (const [day, expected] of cases)
                compare(Seasons.themeForDay(day), expected, day)
            compare(Seasons.tetDays[2030], "2030-02-02")
            compare(Seasons.themeForDay("2027-01-02", { 2027: "2027-01-09" }), "tet")
            compare(Seasons.themeForDay("2026-12-25", { 2027: "2027-01-07" }), "tet")
            compare(Seasons.effectiveTheme({mode: "manual", theme: "default"}, "2026-12-20"), "default")
            compare(Seasons.effectiveTheme({mode: "manual", theme: "unknown"}, "2026-12-20"), "default")

            clock.day = "2026-12-01"
            compare(focusView.activeSeason, "christmas")
            compare(calendarView.activeSeason, "christmas")
            clock.day = "2026-12-27"
            compare(focusView.activeSeason, "new-year")
            compare(calendarView.activeSeason, "new-year")
            clock.day = "2027-02-06"
            compare(focusView.activeSeason, "tet")
            compare(calendarView.activeSeason, "tet")
            clock.day = "2027-02-16"
            compare(focusView.activeSeason, "default")
            compare(calendarView.activeSeason, "default")
        }

        function test_colorsAndConcurrentPreferences() {
            const task = Tasks.create(tasks.newId(), "Category color stays fixed", "code")
            verify(tasks.createTask(task))
            tryVerify(() => calendar.tasks.length === 1)
            const schedule = { id: calendar.newId(), taskId: task.id, isAllDay: true,
                               startDateTime: "2026-07-04", endDateTime: "2026-07-05" }
            verify(calendar.saveSchedule(schedule, false, {}))
            tryVerify(() => tasks.schedules.length === 1)
            const card = control(calendarView, "event/" + schedule.id)
            const originalAccent = card.category
            const originalBackground = card.background.color
            taskChanges.clear()

            for (const theme of ["christmas", "new-year", "tet", "default"]) {
                verify(tasks.updateSeasonalPreferences({mode: "manual", theme: theme}))
                tryCompare(calendarView, "activeSeason", theme)
                compare(focusView.activeSeason, theme)
                compare(focusView.dark, false)
                compare(calendarView.dark, true)
                compare(card.categoryRecord.color.toUpperCase(), "#007AFF")
                compare(card.category, originalAccent)
                compare(card.background.color, originalBackground)
                compare(focusView.progress.total, 1)
            }
            compare(taskChanges.count, 0)
            verify(tasks.updateSeasonalPreferences({theme: "tet"}))
            verify(calendar.updateSeasonalPreferences({animations: true}))
            tryVerify(() => tasks.seasonalPreferences.animations && tasks.seasonalPreferences.theme === "tet")
            verify(!calendar.updateSeasonalPreferences({intensity: "invalid"}))
            compare(calendar.seasonalPreferences.intensity, "standard")
        }

        function test_appearanceDialogAndAnimation() {
            const dialog = openDialog(focusView, "themeButton", "focusAppearanceSettings")
            click(dialog, "seasonTheme/new-year")
            compare(dialog.previewSeason, "new-year")
            compare(focusView.activeSeason, "default")
            click(dialog, "appearancePage/Settings")
            click(dialog, "seasonIntensity/festive")
            click(dialog, "appearanceMode/dark")
            click(dialog, "applyAppearance")
            tryCompare(calendarView, "activeSeason", "new-year")
            compare(focusView.themeMode, "dark")
            compare(calendarView.themeMode, "dark")
            compare(focusView.greeting, "Happy New Year 2027")
            compare(calendarView.greeting, "Happy New Year 2027")
            const art = control(calendarView, "seasonalHeaderArtwork")
            compare(art.animating, false)

            verify(calendar.updateSeasonalPreferences({animations: true, greeting: false, intensity: "festive"}))
            tryCompare(art, "animating", true)
            tryCompare(focusView, "greeting", "")
            calendarView.visible = false
            tryCompare(art, "animating", false)
            calendarView.visible = true

            const theirs = openDialog(calendarView, "calendarTheme", "calendarAppearanceSettings")
            click(theirs, "resetAppearance")
            compare(theirs.draftAppearance, "system")
            compare(theirs.draft.animations, false)
            click(theirs, "cancelAppearance")
            compare(calendarView.activeSeason, "new-year")

            openDialog(calendarView, "calendarTheme", "calendarAppearanceSettings")
            click(theirs, "resetAppearance")
            click(theirs, "applyAppearance")
            tryCompare(focusView, "activeSeason", "default")
            compare(calendarView.themeMode, "system")
            compare(focusView.themeMode, "dark")
        }

        function test_compactAndIntensity() {
            focusView.width = 260
            focusView.height = 280
            calendarView.width = 420
            calendarView.height = 360
            verify(tasks.updateSeasonalPreferences({mode: "manual", theme: "tet", intensity: "minimal"}))
            tryCompare(calendarView, "activeSeason", "tet")
            compare(focusView.greeting, "")
            const emblem = control(focusView, "focusSeasonEmblem")
            tryCompare(emblem, "status", Image.Ready)
            verify(!findChild(focusView, "seasonalHeaderArtwork").visible)
            verify(tasks.createTask(Tasks.create(tasks.newId(), "Keep task visible at minimum size")))
            for (const theme of ["christmas", "new-year", "tet"]) {
                verify(tasks.updateSeasonalPreferences({theme: theme, intensity: "standard"}))
                tryCompare(calendarView, "activeSeason", theme)
                for (const view of [focusView, calendarView]) {
                    const art = control(view, "seasonalHeaderArtwork")
                    tryCompare(art, "status", Image.Ready)
                    verify(art.paintedHeight >= 24)
                }
                verify(control(focusView, "taskList").height >= 36)
                verify(control(calendarView, "calendarTimeline").height >= 40)
            }
            compare(calendarView.greeting, "Chúc mừng năm mới")
            const dialog = openDialog(focusView, "themeButton", "focusAppearanceSettings")
            const preview = named(dialog, "appearancePreview")
            verify(preview !== null)
            const previewArt = findChild(preview, "seasonalHeaderArtwork")
            tryCompare(previewArt, "status", Image.Ready)
            const apply = control(dialog, "applyAppearance")
            verify(apply.mapToItem(focusView, 0, apply.height).y <= focusView.height)
            verify(dialog.height <= focusView.height)
            click(dialog, "appearancePage/Settings")
            verify(control(dialog, "appearanceScroll").contentHeight > control(dialog, "appearanceScroll").height)
            click(dialog, "cancelAppearance")
            taskConfig.themeMode = ""
            compare(focusView.themeMode, "system")
        }

        function test_registryAndSharedOverrides() {
            compare(Object.keys(Seasons.registry).length, 20)
            compare(Seasons.automaticThemes.length, 7)
            for (const [day, theme] of [
                ["2026-02-12", "valentine"], ["2026-02-14", "valentine"], ["2026-02-15", "tet"],
                ["2026-09-01", "vietnam-national-day"], ["2026-09-04", "default"],
                ["2026-09-17", "default"], ["2026-09-18", "mid-autumn"],
                ["2026-09-25", "mid-autumn"], ["2026-09-26", "default"],
                ["2028-10-03", "mid-autumn"], ["2034-09-26", "mid-autumn"],
                ["2026-10-24", "default"], ["2026-10-25", "halloween"], ["2026-11-01", "default"]
            ]) {
                // Tết outranks Valentine in 2026.
                compare(Seasons.themeForDay(day, Seasons.tetDays,
                    theme === "valentine" ? {tet: false} : {}), theme, day)
            }
            compare(Seasons.themeForDay("2026-02-14"), "tet")
            verify(tasks.updateSeasonalPreferences({mode: "automatic", baseTheme: "nord"}))
            clock.day = "2026-12-13"
            compare(focusView.activeSeason, "christmas")
            tryCompare(calendarView, "activeSeason", "christmas")
            verify(calendar.updateSeasonalPreferences({overrides: {christmas: false}}))
            verify(tasks.updateSeasonalPreferences({overrides: {"new-year": false}}))
            tryCompare(focusView, "activeSeason", "nord")
            clock.day = "2026-12-28"
            tryCompare(calendarView, "activeSeason", "nord")
            verify(tasks.updateSeasonalPreferences({overrides: {christmas: true, "new-year": true}}))
            clock.day = "2027-01-01"
            tryCompare(calendarView, "activeSeason", "new-year")
            clock.day = "2027-01-06"
            compare(focusView.activeSeason, "nord")
            for (const id of Object.keys(Seasons.registry)) {
                verify(tasks.updateSeasonalPreferences({mode: "manual", theme: id}))
                tryCompare(calendarView, "activeSeason", id)
                compare(focusView.activeSeason, id)
                if (Seasons.registry[id].decoration === "banner")
                    tryCompare(control(calendarView, "seasonalHeaderArtwork"), "status", Image.Ready)
            }
        }
    }
}
