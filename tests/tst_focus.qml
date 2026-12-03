import QtQuick
import QtTest
import "../plasmoid/contents/ui"
import "../plasmoid/contents/ui/Tasks.js" as Tasks

Item {
    width: 400
    height: 620

    QtObject {
        id: config
        property string tasksJson: "[]"
        property string themeMode: "light"
    }

    QtObject {
        id: testRepository
        readonly property var tasks: Tasks.read(config.tasksJson) ?? []
        readonly property bool ready: Tasks.read(config.tasksJson) !== null
        readonly property var schedules: []
        function occurrences(from, to) { return [] }
        readonly property var categories: [
            { id: "daily", name: "Daily", color: "#D99A23", icon: "sun" },
            { id: "university", name: "University", color: "#9564D9", icon: "graduation" },
            { id: "code", name: "Code", color: "#007AFF", icon: "code" },
            { id: "sport", name: "Sport", color: "#34A867", icon: "dumbbell" }
        ]
        readonly property string error: ""
        function newId() { return Date.now().toString(36) + "-" + Math.random().toString(36).slice(2) }
        function createTask(task) {
            config.tasksJson = JSON.stringify(Tasks.upsert(tasks, task))
            return true
        }
        function editTask(id, changes) {
            const original = tasks.find(task => task.id === id)
            return original ? createTask(Object.assign({}, original, changes)) : false
        }
        function deleteTask(id) {
            config.tasksJson = JSON.stringify(tasks.filter(task => task.id !== id))
            return true
        }
        function bulk(action, selected) {
            const before = tasks
            config.tasksJson = JSON.stringify(Tasks.bulkUpdate(tasks, action))
            return { before: before, action: action, count: selected.length }
        }
        function undo(token) {
            config.tasksJson = JSON.stringify(Tasks.undoBulkUpdate(tasks, token.before, token.action))
            return true
        }
    }

    Loader {
        id: widget
        width: 370
        height: 560
        sourceComponent: FocusView { taskConfig: config; repository: testRepository }
    }

    TestCase {
        name: "FocusTasks"
        when: windowShown

        function lookup(name) {
            const item = findChild(widget.item, name)
            if (item)
                return item
            const list = findChild(widget.item, "taskList")
            for (let index = 0; index < list.count; index++) {
                const entry = list.itemAtIndex(index)?.item
                if (entry) {
                    const match = entry.objectName === name ? entry : findChild(entry, name)
                    if (match)
                        return match
                }
            }
            return null
        }

        function control(name) {
            tryVerify(() => lookup(name)?.visible, 2000, "Missing or hidden control " + name)
            return lookup(name)
        }

        function init() {
            failOnWarning(/.*/)
            widget.width = 370
            widget.height = 560
            widget.active = false
            config.tasksJson = "[]"
            config.themeMode = "light"
            widget.active = true
            tryVerify(() => widget.item !== null)
        }

        function bulkFixture() {
            const tasks = [
                Object.assign(Tasks.create("todo", "Write summary"), { categoryId: "code" }),
                Object.assign(Tasks.create("active", "Read docs"), { status: "In Progress", categoryId: "university" }),
                Object.assign(Tasks.create("work-done", "Review changes"), { status: "Done", categoryId: "code" }),
                Object.assign(Tasks.create("personal-done", "Plan next week"), { status: "Done", description: "Keep this note" })
            ]
            config.tasksJson = JSON.stringify(tasks)
            return tasks
        }

        function test_clearCompletedFromGroup() {
            const tasks = bulkFixture()
            const filter = control("CodeFilter")
            waitForRendering(filter)
            mouseClick(filter)
            compare(widget.item.categoryFilter, "code")
            mouseClick(control("clearDoneGroup"))
            compare(control("bulkConfirmationMessage").text,
                    "Delete 2 completed tasks across all categories, regardless of the current filter? Any linked calendar schedules will also be deleted.")
            mouseClick(control("cancelBulkDelete"))
            compare(Tasks.read(config.tasksJson), tasks)
            compare(!!widget.item.collapsedGroups.Done, false)

            mouseClick(control("clearDoneGroup"))
            mouseClick(control("confirmBulkDelete"))
            compare(Tasks.read(config.tasksJson), tasks.slice(0, 2))
            compare(widget.item.categoryFilter, "code")
            compare(widget.item.progress.done, 0)
            compare(widget.item.progress.total, 2)
            compare(control("bulkNotice").text, "2 tasks deleted")

            mouseClick(control("bulkButton"))
            compare(control("clearCompleted").enabled, false)
            keyClick(Qt.Key_Escape)
            const quick = control("quickTitle")
            mouseClick(quick)
            quick.text = "New task after clearing"
            keyClick(Qt.Key_Return)
            const added = widget.item.tasks[0]
            compare(added.title, "New task after clearing")
            verify(widget.item.saveTask(Object.assign({}, tasks[0], { title: "Edited after clearing" })))
            widget.item.removeTask(tasks[1].id)
            mouseClick(control("undoBulkAction"))
            compare(Tasks.read(config.tasksJson), [added,
                Object.assign({}, tasks[0], { title: "Edited after clearing" }), tasks[2], tasks[3]])
            compare(widget.item.progress.done, 2)
            verify(!lookup("undoBulkAction").visible)
        }

        function test_removeAllAndEmptyState() {
            const tasks = bulkFixture()
            widget.width = 260
            widget.height = 280
            config.themeMode = "dark"
            const filter = control("UniversityFilter")
            waitForRendering(filter)
            mouseClick(filter)
            compare(widget.item.categoryFilter, "university")
            mouseClick(control("bulkButton"))
            const remove = control("removeAllTasks")
            verify(remove.destructive)
            mouseClick(remove)
            const message = control("bulkConfirmationMessage")
            compare(message.text, "Delete 4 tasks across all categories, regardless of the current filter? Any linked calendar schedules will also be deleted.")
            mouseClick(control("confirmBulkDelete"))
            compare(config.tasksJson, "[]")
            compare(control("emptyTitle").text, "All clear")
            compare(widget.item.progress.total, 0)
            compare(control("bulkButton").enabled, true)
            verify(control("undoBulkAction").enabled)

            const quick = control("quickTitle")
            mouseClick(quick)
            quick.text = "New task after deleting all"
            keyClick(Qt.Key_Return)
            const added = widget.item.tasks[0]
            compare(added.title, "New task after deleting all")
            mouseClick(control("undoBulkAction"))
            compare(Tasks.read(config.tasksJson), [added, ...tasks])
            compare(widget.item.progress.total, 5)
            compare(widget.item.progress.done, 2)
        }

        function test_completeAllAndUndo() {
            const tasks = bulkFixture()
            config.themeMode = "system"
            mouseClick(control("DailyFilter"))
            mouseClick(control("bulkButton"))
            mouseClick(control("completeAll"))
            compare(Tasks.read(config.tasksJson).map(task => task.status), ["Done", "Done", "Done", "Done"])
            compare(widget.item.progress.percent, 100)
            compare(control("bulkNotice").text, "2 tasks completed")
            compare(widget.item.categoryFilter, "daily")
            mouseClick(control("bulkButton"))
            compare(control("completeAll").enabled, false)
            keyClick(Qt.Key_Escape)
            const added = widget.item.newTask("New task after completing")
            verify(widget.item.saveTask(added))
            verify(widget.item.saveTask(Object.assign({}, widget.item.tasks[1], { title: "Edited after completing" })))
            mouseClick(control("undoBulkAction"))
            compare(Tasks.read(config.tasksJson), [added,
                Object.assign({}, tasks[0], { title: "Edited after completing" }), ...tasks.slice(1)])
            compare(widget.item.progress.done, 2)
        }

        function test_clearCompletedUndoExpires() {
            const done = Object.assign(Tasks.create("only", "Finished task"), { status: "Done" })
            config.tasksJson = JSON.stringify([done])
            mouseClick(control("bulkButton"))
            mouseClick(control("clearCompleted"))
            compare(control("bulkConfirmationMessage").text,
                    "Delete 1 completed task across all categories, regardless of the current filter? Any linked calendar schedules will also be deleted.")
            mouseClick(control("confirmBulkDelete"))
            compare(control("bulkNotice").text, "1 task deleted")
            compare(control("emptyTitle").text, "All clear")
            const undo = control("undoBulkAction")
            wait(9500)
            verify(undo.visible)
            tryCompare(undo, "visible", false, 2000)
            widget.item.undoBulkAction()
            compare(config.tasksJson, "[]")
        }

        function test_crudAndReload() {
            const quick = control("quickTitle")
            mouseClick(quick)
            quick.text = "Write summary"
            keyClick(Qt.Key_Return)
            tryCompare(quick, "activeFocus", true)
            tryCompare(control("taskList"), "count", 2)
            compare(widget.item.tasks[0].categoryId, "daily")
            compare(widget.item.tasks[0].priority, "Medium")
            compare(widget.item.tasks[0].status, "To Do")

            mouseClick(control("addButton"))
            const title = control("editorTitle")
            mouseClick(title)
            title.text = "Read docs"
            control("editorDescription").text = "Ghi chú tiếng Việt\nDòng thứ hai"
            control("editorStatus").currentIndex = 1
            const category = control("editorCategory")
            waitForRendering(category)
            mouseClick(category)
            tryCompare(category.popup, "opened", true)
            const study = category.popup.contentItem.itemAtIndex(1)
            verify(study !== null)
            waitForRendering(study)
            mouseClick(study)
            tryCompare(category, "currentText", "University")
            control("editorPriority").currentIndex = 0
            control("editorDue").text = "2026-02-31"
            mouseClick(control("saveTask"))
            verify(widget.item.editingTask !== null)
            compare(widget.item.tasks.length, 1)
            control("editorDue").text = "2028-02-29"
            mouseClick(control("saveTask"))
            tryCompare(control("taskList"), "count", 4)
            compare(widget.item.tasks[0].dueDate, "2028-02-29")
            compare(widget.item.tasks[0].status, "In Progress")
            compare(widget.item.tasks[0].priority, "High")

            mouseClick(control("UniversityFilter"))
            tryCompare(control("taskList"), "count", 2)
            let row = control("taskList").itemAtIndex(1)
            tryVerify(() => row !== null)
            mouseClick(findChild(row, "taskDetail"))
            compare(control("editorTitle").text, "Read docs")
            compare(control("editorDescription").text, "Ghi chú tiếng Việt\nDòng thứ hai")
            control("editorTitle").text = "Read Plasma docs"
            control("editorCategory").selectedId = "code"
            mouseClick(control("saveTask"))
            tryCompare(control("taskList"), "count", 4)
            compare(widget.item.categoryFilter, "")
            mouseClick(control("CodeFilter"))
            tryCompare(control("taskList"), "count", 2)
            row = control("taskList").itemAtIndex(1)
            verify(row !== null)
            mouseClick(findChild(row, "toggleDone"))
            tryCompare(widget.item, "editingTask", null)
            compare(widget.item.progress.percent, 50)
            compare(control("progressRing").fraction, 0.5)

            const stored = config.tasksJson
            widget.active = false
            config.tasksJson = stored
            widget.active = true
            tryVerify(() => widget.item !== null)
            compare(widget.item.tasks.length, 2)
            compare(widget.item.tasks[0].title, "Read Plasma docs")
            compare(widget.item.tasks[0].status, "Done")
            compare(widget.item.tasks[0].description, "Ghi chú tiếng Việt\nDòng thứ hai")
            compare(widget.item.tasks[0].dueDate, "2028-02-29")

            mouseClick(control("CodeFilter"))
            tryCompare(control("taskList"), "count", 2)
            row = control("taskList").itemAtIndex(1)
            verify(row !== null)
            mouseClick(findChild(row, "taskDetail"))
            mouseClick(control("deleteTask"))
            mouseClick(control("cancelEditor"))
            compare(widget.item.tasks.length, 2)
            mouseClick(control("deleteTask"))
            mouseClick(control("confirmDelete"))
            compare(widget.item.tasks.length, 1)
            tryCompare(findChild(widget.item, "taskList"), "count", 0)
            compare(widget.item.progress.percent, 0)
        }

        function test_themeMenu() {
            compare(widget.item.themeMode, "light")
            compare(widget.item.dark, false)
            mouseClick(control("themeButton"))
            tryVerify(() => findChild(widget.item, "darkTheme")?.visible)
            mouseClick(control("darkTheme"))
            tryCompare(config, "themeMode", "dark")
            compare(widget.item.dark, true)

            mouseClick(control("themeButton"))
            tryVerify(() => findChild(widget.item, "systemTheme")?.visible)
            mouseClick(control("systemTheme"))
            tryCompare(config, "themeMode", "system")

            widget.active = false
            widget.active = true
            compare(widget.item.themeMode, "system")
            mouseClick(control("themeButton"))
            tryVerify(() => findChild(widget.item, "lightTheme")?.visible)
            mouseClick(control("lightTheme"))
            tryCompare(config, "themeMode", "light")
            compare(widget.item.dark, false)
        }

        function test_invalidDataAndBlankTitle() {
            const quick = control("quickTitle")
            quick.text = "   "
            mouseClick(quick)
            keyClick(Qt.Key_Return)
            compare(config.tasksJson, "[]")
            config.tasksJson = "{invalid"
            compare(widget.item.ready, false)
            compare(control("quickTitle").enabled, false)
            compare(control("addButton").enabled, false)
            compare(config.tasksJson, "{invalid")
        }

        function test_sectionsContextActionsAndKeyboard() {
            const task = Tasks.create("legacy", "Đọc tài liệu Plasma")
            verify(task.description === undefined)
            task.status = "Done"
            config.tasksJson = JSON.stringify([task])
            const list = control("taskList")
            tryCompare(list, "count", 2)
            compare(widget.item.progress.percent, 100)
            mouseClick(control("groupDone"))
            tryCompare(list, "count", 1)
            compare(widget.item.progress.percent, 100)
            mouseClick(control("groupDone"))
            tryCompare(list, "count", 2)
            waitForRendering(list)
            const box = control("toggleDone")
            box.forceActiveFocus(Qt.TabFocusReason)
            tryCompare(box, "activeFocus", true)
            keyClick(Qt.Key_Space)
            tryVerify(() => widget.item.tasks[0].status === "To Do")
            tryVerify(() => lookup("groupTo Do")?.visible)
            mouseClick(control("taskMenuButton"))
            tryVerify(() => lookup("deleteFromMenu")?.visible)
            mouseClick(control("deleteFromMenu"))
            control("confirmDelete")
            mouseClick(control("cancelEditor"))
            compare(widget.item.tasks.length, 1)
            mouseClick(control("taskMenuButton"))
            mouseClick(control("editFromMenu"))
            compare(control("editorDescription").text, "")
            mouseClick(control("cancelEditor"))
        }

        function test_resizeAndEmptyStates() {
            const longTitle = "Chuẩn bị nội dung họp và tài liệu tiếng Việt cho nhóm dự án hôm nay"
            const tasks = []
            compare(control("emptyTitle").text, "All clear")
            for (let i = 0; i < 18; i++)
                tasks.push(Tasks.create("task-" + i, longTitle))
            config.tasksJson = JSON.stringify(tasks)
            const sizes = [[260, 280], [340, 440], [400, 620]]
            for (const size of sizes) {
                widget.width = size[0]
                widget.height = size[1]
                wait(35)
                tryVerify(() => control("taskList").height > 25)
                verify(control("quickTitle").width > 100)
                verify(control("categoryFilters").width < control("categoryFilters").contentWidth || !widget.item.compact)
                verify(control("taskList").contentHeight > control("taskList").height)
                mouseClick(control("addButton"))
                const title = control("editorTitle")
                title.text = "Kiểm tra kích thước"
                const save = control("saveTask")
                const position = save.mapToItem(widget.item, save.width, save.height)
                verify(position.x <= widget.width && position.y <= widget.height)
                mouseClick(control("cancelEditor"))
            }
            mouseClick(control("CodeFilter"))
            compare(control("emptyTitle").text, "No code tasks")
        }

        function test_datesAndSavedData() {
            verify(Tasks.validDate(""))
            verify(Tasks.validDate("2024-02-29"))
            verify(!Tasks.validDate("2025-02-29"))
            verify(!Tasks.validDate("2026-1-01"))
            verify(!Tasks.validDate("0000-01-01"))
            const task = Tasks.create("unique", "  Read docs  ")
            compare(task.title, "Read docs")
            compare(Tasks.read(JSON.stringify([task, task])), null)
            compare(Tasks.read(JSON.stringify([task]))[0].id, "unique")
        }
    }
}
