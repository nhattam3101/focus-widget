import QtQuick
import QtTest
import "../plasmoid/contents/ui" as Focus
import "../calendar-plasmoid/contents/ui" as Calendar
import FocusPlanner 1.0 as Core
import "../plasmoid/contents/ui/CalendarDates.js" as Dates
import "../plasmoid/contents/ui/Tasks.js" as Tasks

Item {
    width: 1120
    height: 660

    Core.Repository { id: taskStore }
    Core.Repository { id: calendarStore }
    QtObject { id: focusConfig; property string themeMode: "light" }
    QtObject { id: calendarConfig; property string themeMode: "light" }

    Focus.FocusView {
        id: focusView
        width: 340
        height: 440
        taskConfig: focusConfig
        repository: taskStore
    }
    Calendar.CalendarView {
        id: calendar
        x: 347
        width: 720
        height: 480
        selectedDay: "2028-02-29"
        plannerConfig: calendarConfig
        repository: calendarStore
    }

    TestCase {
        name: "Planner"
        when: windowShown

        function control(view, name) {
            tryVerify(() => findChild(view, name)?.visible, 2000, "Missing or hidden " + name)
            return findChild(view, name)
        }

        function init() {
            failOnWarning(/.*/)
            verify(taskStore.ready)
            verify(calendarStore.ready)
            for (const id of taskStore.tasks.map(task => task.id))
                verify(taskStore.deleteTask(id))
            tryCompare(calendarStore, "tasks", [])
            calendar.selectedDay = "2028-02-29"
            calendar.preferWeek = true
            calendar.width = 720
            calendar.height = 480
            calendarConfig.themeMode = "light"
        }

        function test_categoryRegistryAndQuickAdd() {
            mouseClick(control(calendar, "manageCalendarCategories"))
            const newCategory = control(calendar, "newCategory")
            waitForRendering(newCategory)
            mouseClick(newCategory)
            compare(control(calendar, "categoryName").text, "")
            control(calendar, "categoryName").text = "Reading and research"
            control(calendar, "categoryColor").text = "#CA516A"
            control(calendar, "categoryIcon").currentIndex = 5
            const saveCategory = control(calendar, "saveCategory")
            waitForRendering(saveCategory)
            mouseClick(saveCategory)
            tryVerify(() => taskStore.categories.length === 5)
            const created = taskStore.categories[4]
            compare(created.name, "Reading and research")
            compare(created.color, "#CA516A")
            compare(created.icon, "book")
            verify(!calendarStore.saveCategory("bad", { name: "Bad", color: "#bad", icon: "tag" }, false))
            verify(!calendarStore.saveCategory("duplicate", { name: "daily", color: "#AABBCC", icon: "tag" }, false))
            verify(taskStore.createTask(Tasks.create(taskStore.newId(), "Keep this task")))
            focusView.categoryFilter = created.id
            const quick = control(focusView, "quickTitle")
            mouseClick(quick)
            quick.text = "A research task"
            keyClick(Qt.Key_Return)
            tryVerify(() => calendar.unscheduledTasks.some(task => task.categoryId === created.id))
            const task = taskStore.tasks[0]
            compare(task.categoryId, created.id)
            compare(focusView.filteredTasks.length, 1)
            const schedule = { id: taskStore.newId(), taskId: task.id, isAllDay: true,
                               startDateTime: "2028-02-29", endDateTime: "2028-03-01" }
            verify(calendarStore.saveSchedule(schedule, false, {}))
            const event = control(calendar, "event/" + schedule.id)
            compare(event.categoryRecord.color, "#CA516A")
            verify(taskStore.saveCategory(created.id, { name: "Research", color: "#137578", icon: "heart" }, true))
            tryVerify(() => event.categoryRecord.color === "#137578")
            compare(event.categoryRecord.name, "Research")
            compare(event.categoryRecord.icon, "heart")
            verify(calendarStore.moveCategory(created.id, -1))
            compare(calendarStore.categories[3].id, created.id)
            verify(!calendarStore.deleteCategory(created.id, "missing"))
            verify(calendarStore.deleteCategory(created.id, "university"))
            tryVerify(() => taskStore.tasks[0]?.categoryId === "university")
            compare(calendarStore.schedules[0].id, schedule.id)
            tryCompare(focusView, "categoryFilter", "")
        }

        function test_wheelDateAndPresets() {
            mouseClick(control(calendar, "calendarAdd"))
            const editor = control(calendar, "scheduleEditor")
            control(calendar, "scheduleNewTitle").text = "Late session"
            const start = control(calendar, "scheduleStartTime")
            compare(start.minute, 540)
            const hours = control(calendar, "scheduleStartTime/hours")
            const flick = control(calendar, "scheduleForm").contentItem
            flick.contentY = Math.max(0, hours.mapToItem(flick.contentItem, 0, 0).y - 20)
            hours.forceActiveFocus()
            keyClick(Qt.Key_Down)
            tryCompare(start, "minute", 600)
            mouseWheel(hours, hours.width / 2, hours.height / 2, 0, -120)
            tryCompare(start, "minute", 660)
            const quarter = control(calendar, "scheduleStartTime/minutes")
            quarter.forceActiveFocus()
            keyClick(Qt.Key_Down)
            tryCompare(start, "minute", 675)
            const slider = control(calendar, "scheduleStartTime/slider")
            tryCompare(slider, "value", 45)
            slider.forceActiveFocus()
            keyClick(Qt.Key_End)
            tryCompare(start, "minute", 1425)
            compare(editor.lastDay, "2028-03-01")
            compare(editor.endMinute, 45)
            const presets = control(calendar, "durationPresets")
            const preset = presets.children.find(item => item.objectName === "duration/30")
            verify(preset !== undefined)
            flick.contentY = presets.mapToItem(flick.contentItem, 0, 0).y - 20
            waitForRendering(preset)
            mouseClick(preset)
            compare(editor.durationMinutes, 30)
            compare(editor.endMinute, 15)
            flick.contentY = 0
            const dayButton = control(calendar, "scheduleStartDate")
            mouseClick(dayButton)
            const grid = control(calendar, "plannerDateGrid")
            const chosen = grid.children.find(item => item.objectName === "calendarDate/2028-02-28")
            verify(chosen !== undefined)
            waitForRendering(chosen)
            mouseClick(chosen)
            compare(editor.firstDay, "2028-02-28")
            compare(editor.lastDay, "2028-02-29")
            const allDay = control(calendar, "scheduleAllDay")
            flick.contentY = Math.max(0, allDay.mapToItem(flick.contentItem, 0, 0).y - 20)
            mouseClick(allDay)
            compare(editor.datesOnly, true)
            mouseClick(control(calendar, "scheduleAllDay"))
            compare(editor.startMinute, 1425)
            mouseClick(control(calendar, "saveSchedule"))
            tryVerify(() => calendarStore.schedules.length === 1)
            const schedule = calendarStore.schedules[0]
            compare(Dates.dayKey(new Date(schedule.endDateTime)), "2028-02-29")
            compare(Dates.minuteOf(new Date(schedule.endDateTime)), 15)
        }

        function test_nonAlignedTimeCancelAndValidation() {
            const task = Tasks.create(taskStore.newId(), "Original time")
            verify(taskStore.createTask(task))
            const original = { id: taskStore.newId(), taskId: task.id, isAllDay: false,
                               startDateTime: Dates.timeOn(calendar.selectedDay, 543).toISOString(),
                               endDateTime: Dates.timeOn(calendar.selectedDay, 604).toISOString() }
            verify(calendarStore.saveSchedule(original, false, {}))
            calendar.openSchedule("", calendarStore.schedules[0], calendar.selectedDay, 540)
            const editor = control(calendar, "scheduleEditor")
            compare(control(calendar, "scheduleStartTime").minute, 543)
            mouseClick(control(calendar, "saveSchedule"))
            tryCompare(editor, "visible", false)
            compare(calendarStore.schedules[0].startDateTime, original.startDateTime)
            compare(calendarStore.schedules[0].endDateTime, original.endDateTime)
            calendar.openSchedule("", calendarStore.schedules[0], calendar.selectedDay, 540)
            editor.endMinute = 0
            mouseClick(control(calendar, "saveSchedule"))
            compare(editor.visible, true)
            verify(editor.validation !== "")
            mouseClick(control(calendar, "cancelSchedule"))
            compare(calendarStore.schedules[0].endDateTime, original.endDateTime)
        }

        function test_bidirectionalViews() {
            const quick = control(focusView, "quickTitle")
            mouseClick(quick)
            quick.text = "Ôn tập cấu trúc dữ liệu"
            keyClick(Qt.Key_Return)
            tryVerify(() => calendar.unscheduledTasks.length === 1)
            const first = focusView.tasks[0].id
            compare(calendar.unscheduledTasks[0].id, first)
            verify(taskStore.editTask(first, { title: "Prepare release", categoryId: "code", priority: "High" }))
            tryVerify(() => calendar.unscheduledTasks[0]?.categoryId === "code")
            compare(calendar.unscheduledTasks[0].title, "Prepare release")
            compare(calendar.unscheduledTasks[0].priority, "High")

            mouseClick(control(calendar, "calendarAdd"))
            control(calendar, "scheduleNewTitle").text = "Task from Calendar"
            mouseClick(control(calendar, "scheduleAllDay"))
            mouseClick(control(calendar, "saveSchedule"))
            tryVerify(() => focusView.tasks.length === 2)
            const newTask = focusView.tasks[0]
            compare(newTask.title, "Task from Calendar")
            compare(calendarStore.schedules[0].startDateTime, "2028-02-29")
            compare(calendarStore.schedules[0].endDateTime, "2028-03-01")
            const schedule = calendarStore.schedules[0]
            const card = control(calendar, "event/" + schedule.id)
            const expected = calendar.padding + calendar.gutter + calendar.dayWidth
            verify(Math.abs(card.mapToItem(calendar, 0, 0).x - expected) < 2)
            tryVerify(() => focusView.schedulesByTask.get(newTask.id)?.length === 1)
            compare(calendar.unscheduledTasks.length, 1)

            verify(calendarStore.editTask(newTask.id, { status: "Done" }))
            tryVerify(() => focusView.progress.done === 1)
            compare(calendar.taskById.get(newTask.id).status, "Done")
            verify(taskStore.editTask(newTask.id, { status: "To Do" }))
            tryVerify(() => calendar.taskById.get(newTask.id)?.status === "To Do")
            verify(calendarStore.removeSchedule(schedule.id))
            tryVerify(() => calendar.unscheduledTasks.length === 2)
            tryVerify(() => !focusView.schedulesByTask.has(newTask.id))
            compare(focusView.progress.total, 2)
        }

        function test_dateLayoutAndScale() {
            compare(Dates.monday("2028-01-01"), "2027-12-27")
            compare(Dates.addDays("2028-02-28", 1), "2028-02-29")
            compare(Dates.addDays("2028-02-29", 1), "2028-03-01")
            compare(Dates.addDays("2027-02-28", 1), "2027-03-01")
            compare(calendar.days.join(","), "2028-02-28,2028-02-29,2028-03-01,2028-03-02,2028-03-03,2028-03-04,2028-03-05")
            mouseClick(control(calendar, "calendarNext"))
            compare(calendar.weekStart, "2028-03-06")
            mouseClick(control(calendar, "calendarPrevious"))
            compare(calendar.weekStart, "2028-02-28")
            mouseClick(control(calendar, "calendarDay"))
            compare(calendar.weekMode, false)
            compare(calendar.days.length, 1)
            mouseClick(control(calendar, "calendarWeek"))
            compare(calendar.weekMode, true)
            mouseClick(control(calendar, "calendarToday"))
            compare(calendar.selectedDay, calendar.today)
            mouseClick(control(calendar, "calendarDate"))
            control(calendar, "goToDateDialog")
            keyClick(Qt.Key_Right)
            keyClick(Qt.Key_Return)
            tryCompare(calendar, "selectedDay", Dates.addDays(calendar.today, 1))

            for (const size of [[420, 360], [720, 480], [960, 620]]) {
                calendar.width = size[0]
                calendar.height = size[1]
                tryVerify(() => control(calendar, "calendarTimeline").height > 40)
                compare(calendar.weekMode, size[0] >= 600)
            }
            mouseClick(control(calendar, "calendarTheme"))
            mouseClick(control(calendar, "calendarTheme/dark"))
            compare(calendar.dark, true)
            calendarConfig.themeMode = "system"
            compare(calendar.themeMode, "system")
            calendarConfig.themeMode = "light"
            compare(calendar.dark, false)
        }

        function test_goToDateCompactAndShortcuts() {
            calendar.width = 300
            calendar.height = 320
            const original = calendar.selectedDay
            const originalSeason = calendar.activeSeason
            mouseClick(control(calendar, "calendarDate"))
            const picker = control(calendar, "goToDateDialog")
            verify(picker.height <= calendar.height && picker.width <= calendar.width)
            const yearPicker = control(picker, "pickerYear")
            mouseClick(yearPicker)
            tryVerify(() => yearPicker.popup.visible)
            keyClick(Qt.Key_Escape)
            tryVerify(() => !yearPicker.popup.visible && picker.visible)
            mouseClick(control(picker, "pickerNextMonth"))
            compare(picker.month, "2028-03-01")
            const shortcuts = control(picker, "dateShortcuts")
            const nextWeek = shortcuts.children.find(item => item.objectName === "dateShortcut/2")
            verify(nextWeek?.visible)
            mouseClick(nextWeek)
            compare(picker.selectedDay, Dates.addDays(calendar.today, 7))
            keyClick(Qt.Key_Escape)
            tryCompare(picker, "visible", false)
            compare(calendar.selectedDay, original)
            mouseClick(control(calendar, "calendarDate"))
            const tomorrow = shortcuts.children.find(item => item.objectName === "dateShortcut/1")
            verify(tomorrow?.visible)
            mouseClick(tomorrow)
            mouseClick(control(picker, "confirmGoToDate"))
            tryCompare(calendar, "selectedDay", Dates.addDays(calendar.today, 1))
            compare(calendar.activeSeason, originalSeason)
            compare(calendar.weekMode, false)
            compare(calendarStore.tasks.length, 0)
            compare(calendarStore.schedules.length, 0)
        }

        function test_unscheduledTaskActions() {
            mouseClick(control(calendar, "addUnscheduledTask"))
            control(calendar, "editorTitle").text = "Created in Weekly Planner"
            mouseClick(control(calendar, "saveTask"))
            tryCompare(focusView, "tasks", calendarStore.tasks)
            compare(calendar.unscheduledTasks.length, 1)
            const id = calendar.unscheduledTasks[0].id
            const actions = "unscheduledActions/" + id
            mouseClick(control(calendar, actions))
            mouseClick(control(calendar, "editCalendarTask"))
            control(calendar, "editorTitle").text = "Edited in Weekly Planner"
            mouseClick(control(calendar, "saveTask"))
            tryVerify(() => focusView.tasks[0]?.title === "Edited in Weekly Planner")
            mouseClick(control(calendar, actions))
            mouseClick(control(calendar, "toggleCalendarStatus"))
            tryVerify(() => focusView.tasks[0]?.status === "Done")
            compare(calendar.unscheduledTasks[0].id, id)
            mouseClick(control(calendar, actions))
            mouseClick(control(calendar, "deleteCalendarTask"))
            mouseClick(control(calendar, "confirmDelete"))
            tryCompare(focusView, "tasks", [])
            compare(calendar.unscheduledTasks.length, 0)
        }

        function test_staleUnscheduledEditorDoesNotRecreateDeletedTask() {
            const task = Tasks.create(taskStore.newId(), "Deleted while editing")
            verify(taskStore.createTask(task))
            mouseClick(control(calendar, "unscheduledActions/" + task.id))
            mouseClick(control(calendar, "editCalendarTask"))
            control(calendar, "editorTitle").text = "Stale edit"
            verify(taskStore.deleteTask(task.id))
            tryCompare(calendarStore, "tasks", [])
            mouseClick(control(calendar, "saveTask"))
            compare(calendarStore.tasks.length, 0)
            compare(calendarStore.error, "This task was deleted.")
            mouseClick(control(calendar, "cancelEditor"))
        }

        function test_focusScheduleMenu() {
            const task = focusView.newTask("Schedule from Focus")
            verify(focusView.saveTask(task))
            tryVerify(() => calendar.unscheduledTasks.length === 1)
            const list = control(focusView, "taskList")
            tryVerify(() => list.itemAtIndex(1) !== null)
            const row = list.itemAtIndex(1)
            const menu = findChild(row, "taskMenuButton")
            verify(menu !== null)
            mouseClick(menu)
            const scheduleAction = findChild(row, "scheduleFromMenu")
            tryCompare(scheduleAction, "visible", true)
            waitForRendering(scheduleAction)
            mouseClick(scheduleAction)
            mouseClick(control(focusView, "saveSchedule"))
            tryVerify(() => calendarStore.schedules.length === 1)
            compare(calendarStore.schedules[0].taskId, task.id)
            compare(calendar.unscheduledTasks.length, 0)
            tryVerify(() => focusView.schedulesByTask.get(task.id)?.length === 1)
            compare(focusView.progress.total, 1)
        }

        function test_gridDropMoveAndResize() {
            const id = taskStore.newId()
            verify(taskStore.createTask(Tasks.create(id, "Drag me")))
            tryVerify(() => calendar.unscheduledTasks.length === 1)
            const timeline = control(calendar, "calendarTimeline")
            timeline.contentY = 8 * calendar.hourHeight
            const list = control(calendar, "calendarUnscheduled")
            const from = list.mapToItem(calendar, 55, 12)
            const to = timeline.mapToItem(calendar, calendar.gutter + calendar.dayWidth * 1.5, 54)
            mouseDrag(calendar, from.x, from.y, to.x - from.x, to.y - from.y, Qt.LeftButton)
            tryVerify(() => control(calendar, "scheduleStartTime").minute === 540)
            mouseClick(control(calendar, "saveSchedule"))
            tryVerify(() => calendar.unscheduledTasks.length === 0)
            const schedule = calendarStore.schedules[0]
            const event = control(calendar, "event/" + schedule.id)

            mouseClick(event, 20, 18)
            tryVerify(() => calendar.selectedEvent?.id === schedule.id)
            verify(!findChild(calendar, "scheduleEditor").visible)
            keyClick(Qt.Key_Escape)

            const body = event.mapToItem(calendar, 22, 22)
            mouseDrag(calendar, body.x, body.y, calendar.dayWidth, 27, Qt.LeftButton)
            tryVerify(() => {
                const start = new Date(calendarStore.schedules[0].startDateTime)
                return Dates.dayKey(start) === "2028-03-01" && Dates.minuteOf(start) === 570
            })
            const moved = control(calendar, "event/" + schedule.id)
            const edge = moved.mapToItem(calendar, 22, moved.height - 2)
            mouseDrag(calendar, edge.x, edge.y, 0, 27, Qt.LeftButton)
            tryVerify(() => Dates.minuteOf(new Date(calendarStore.schedules[0].endDateTime)) === 660)

            verify(calendarStore.saveSchedule({ id: "all-day-drag", taskId: id, isAllDay: true,
                startDateTime: "2028-02-29", endDateTime: "2028-03-01" }, false, {}))
            const allDay = control(calendar, "event/all-day-drag")
            tryVerify(() => Math.abs(allDay.mapToItem(calendar, 0, 0).x
                - (calendar.padding + calendar.gutter + calendar.dayWidth)) < 2)
            const allDayOrigin = allDay.mapToItem(calendar, 22, 12)
            mouseDrag(calendar, allDayOrigin.x, allDayOrigin.y, 2 * calendar.dayWidth, 0, Qt.LeftButton)
            tryVerify(() => calendarStore.schedules.find(item => item.id === "all-day-drag").startDateTime === "2028-03-02")
            compare(calendarStore.schedules.find(item => item.id === "all-day-drag").endDateTime, "2028-03-03")

            const later = control(calendar, "event/all-day-drag")
            mouseClick(later, 24, 12)
            mouseClick(control(calendar, "toggleCalendarStatus"))
            tryVerify(() => focusView.progress.done === 1)
            mouseClick(control(calendar, "event/all-day-drag"), 24, 12)
            mouseClick(control(calendar, "editCalendarTask"))
            control(calendar, "editorTitle").text = "Renamed in Calendar"
            mouseClick(control(calendar, "saveTask"))
            tryVerify(() => focusView.tasks[0]?.title === "Renamed in Calendar")
            const refreshed = control(calendar, "event/all-day-drag")
            mouseClick(refreshed, 24, 12)
            mouseClick(control(calendar, "removeCalendarSchedule"))
            const dialog = control(calendar, "removeScheduleDialog")
            mouseClick(dialog.standardButton(0x00000400))
            tryVerify(() => calendarStore.schedules.length === 1)
            compare(calendarStore.tasks.length, 1)
        }

        function test_multipleSchedulesValidationAndUndo() {
            const id = taskStore.newId()
            const title = "A long task title that must fit in a narrow overlapping time slot"
            verify(taskStore.createTask(Tasks.create(id, title)))
            tryVerify(() => calendar.unscheduledTasks.length === 1)
            let fields = { id: "timed-a", taskId: id, isAllDay: false,
                           startDateTime: Dates.timeOn(calendar.selectedDay, 540).toISOString(),
                           endDateTime: Dates.timeOn(calendar.selectedDay, 600).toISOString() }
            verify(!calendarStore.saveSchedule(Object.assign({}, fields, { taskId: "unknown" }), false, {}))
            verify(!calendarStore.saveSchedule(Object.assign({}, fields, { endDateTime: fields.startDateTime }), false, {}))
            verify(calendarStore.saveSchedule(fields, false, {}))
            fields = Object.assign({}, fields, { id: "timed-b" })
            verify(calendarStore.saveSchedule(fields, false, {}))
            verify(!calendarStore.saveSchedule(fields, false, {}))
            compare(calendar.dayModels[1].timed.length, 2)
            compare(calendar.dayModels[1].timed[0].columns, 2)
            compare(calendar.dayModels[1].timed[1].column, 1)
            compare(calendar.unscheduledTasks.length, 0)
            compare(focusView.progress.total, 1)

            verify(calendarStore.saveSchedule({ id: "timed-b",
                startDateTime: Dates.timeOn(calendar.selectedDay, 660).toISOString(),
                endDateTime: Dates.timeOn(calendar.selectedDay, 720).toISOString() }, true, {}))
            tryVerify(() => focusView.schedulesByTask.get(id)?.length === 2)
            compare(calendar.dayModels[1].timed[1].columns, 1)
            verify(taskStore.editTask(id, { status: "Done" }))
            const token = taskStore.bulk("clear", [id])
            compare(token.count, 1)
            tryVerify(() => calendarStore.schedules.length === 0)
            const later = calendarStore.newId()
            verify(calendarStore.createTask(Tasks.create(later, "New after deletion")))
            verify(taskStore.undo(token))
            tryVerify(() => calendarStore.schedules.length === 2)
            compare(taskStore.tasks[0].id, later)
            compare(taskStore.tasks[1].status, "Done")
            compare(focusView.progress.done, 1)
            verify(calendarStore.deleteTask(id))
            tryVerify(() => taskStore.schedules.length === 0)
            compare(taskStore.tasks[0].id, later)
        }

        function test_staleInstancesAndStatusUndo() {
            const first = Tasks.create(taskStore.newId(), "First")
            const second = Tasks.create(calendarStore.newId(), "Second")
            verify(taskStore.createTask(first))
            verify(calendarStore.createTask(second))
            tryVerify(() => taskStore.tasks.length === 2)
            verify(taskStore.editTask(first.id, { title: "Renamed" }))
            verify(calendarStore.editTask(first.id, { categoryId: "university" }))
            tryVerify(() => taskStore.tasks.find(task => task.id === first.id)?.categoryId === "university")
            compare(calendarStore.tasks.find(task => task.id === first.id).title, "Renamed")
            const token = taskStore.bulk("complete", [first.id, second.id])
            verify(calendarStore.editTask(first.id, { title: "Edited after complete" }))
            verify(calendarStore.editTask(second.id, { status: "In Progress" }))
            verify(calendarStore.editTask(second.id, { status: "Done" }))
            verify(taskStore.undo(token))
            compare(taskStore.tasks.find(task => task.id === first.id).status, "To Do")
            compare(taskStore.tasks.find(task => task.id === first.id).title, "Edited after complete")
            compare(taskStore.tasks.find(task => task.id === second.id).status, "Done")
        }
    }
}
