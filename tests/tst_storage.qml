import QtQuick
import QtTest
import FocusPlanner 1.0

TestCase {
    name: "Storage"

    Repository { id: repository }

    function test_saveAppearance() {
        verify(repository.ready, repository.error)
        verify(repository.updateSeasonalPreferences({mode: "manual", theme: "tet", intensity: "festive",
                                                     greeting: false, animations: true}))
    }

    function test_loadAppearance() {
        verify(repository.ready, repository.error)
        compare(repository.seasonalPreferences.mode, "manual")
        compare(repository.seasonalPreferences.theme, "tet")
        compare(repository.seasonalPreferences.intensity, "festive")
        compare(repository.seasonalPreferences.greeting, false)
        compare(repository.seasonalPreferences.animations, true)
        compare(repository.legacyLightApplets.join(","), "24,25")
    }

    function test_empty() {
        verify(repository.ready, repository.error)
        compare(repository.tasks.length, 0)
        compare(repository.schedules.length, 0)
    }

    function test_fixture() {
        verify(repository.ready, repository.error)
        compare(repository.tasks.length, 2)
        compare(repository.schedules.length, 0)
        const done = repository.tasks.find(task => task.id === "legacy-1")
        compare(done.title, "Kế hoạch tuần")
        compare(done.description, "Dòng một\nDòng hai")
        compare(done.categoryId, "university")
        compare(done.priority, "High")
        compare(done.status, "Done")
        compare(done.dueDate, "2028-02-29")
        compare(repository.tasks.find(task => task.id === "legacy-2").status, "In Progress")
    }

    function test_lateLegacy() {
        verify(repository.ready, repository.error)
        compare(repository.tasks.length, 2)
        compare(repository.schedules.length, 1)
        const late = repository.tasks.find(task => task.id === "late")
        compare(late.categoryId, "daily")
        verify(!repository.tasks.some(task => task.id === "deleted"))
        const shared = repository.tasks.find(task => task.id === "shared")
        compare(shared.title, "Newer shared title")
        compare(shared.status, "Done")
        const category = repository.categories.find(category => category.id === shared.categoryId)
        compare(category.name, "Workshop")
        compare(repository.schedules[0].taskId, shared.id)
    }

    function test_writeCategory() {
        verify(repository.saveCategory("persist", {name:"Persisted", color:"#214882", icon:"heart"}, false))
    }

    function test_readCategory() {
        const category = repository.categories.find(category => category.id === "persist")
        compare(category.color, "#214882")
        compare(category.icon, "heart")
    }

    function test_invalid() {
        verify(!repository.ready)
        verify(repository.error.length > 0)
        verify(!repository.createTask({ id: "bad" }))
    }

    function test_writer() {
        verify(repository.ready, repository.error)
        for (let index = 0; index < 12; index++) {
            const task = { id: repository.newId(), title: "Concurrent " + index,
                           categoryId: "code", status: "To Do", priority: "Medium", dueDate: "" }
            let saved = false
            for (let attempt = 0; attempt < 5 && !saved; attempt++) {
                saved = repository.createTask(task)
                if (!saved)
                    wait(20)
            }
            verify(saved, repository.error)
            wait(6)
        }
    }

    function test_watchWriters() {
        verify(repository.ready, repository.error)
        tryVerify(() => repository.tasks.length === 24, 5000)
        compare(new Set(repository.tasks.map(task => task.id)).size, 24)
    }

    function test_readWriters() {
        verify(repository.ready, repository.error)
        compare(repository.tasks.length, 24)
        compare(new Set(repository.tasks.map(task => task.id)).size, 24)
        compare(repository.schedules.length, 0)
    }

    function test_recoveredWriters() {
        verify(repository.ready, repository.error)
        compare(repository.tasks.length, 23)
        compare(repository.schedules.length, 0)
    }
}
