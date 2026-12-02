.pragma library

const statuses = ["To Do", "In Progress", "Done"]
const categories = ["Work", "Study", "Personal"]
const priorities = ["High", "Medium", "Low"]
const themes = ["light", "dark", "system"]
const titleLimit = 160
const descriptionLimit = 1000

function validDate(value) {
    if (value === "")
        return true
    if (!/^\d{4}-\d{2}-\d{2}$/.test(value) || value.slice(0, 4) === "0000")
        return false

    const date = new Date(value + "T00:00:00Z")
    return !isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value
}

function validTask(task) {
    return task && typeof task.id === "string" && task.id !== ""
        && typeof task.title === "string" && task.title.trim() !== ""
        && task.title.length <= titleLimit
        && (task.description === undefined
            || (typeof task.description === "string" && task.description.length <= descriptionLimit))
        && statuses.includes(task.status) && categories.includes(task.category)
        && priorities.includes(task.priority) && typeof task.dueDate === "string"
        && validDate(task.dueDate)
}

function read(json) {
    try {
        const tasks = JSON.parse(json)
        const ids = new Set()
        if (!Array.isArray(tasks))
            return null
        for (const task of tasks) {
            if (!validTask(task) || ids.has(task.id))
                return null
            ids.add(task.id)
        }
        return tasks
    } catch (error) {
        return null
    }
}

function create(id, title) {
    return { id: id, title: title.trim(), status: "To Do",
             category: "Personal", priority: "Medium", dueDate: "" }
}

function upsert(tasks, task) {
    const index = tasks.findIndex(item => item.id === task.id)
    const updated = tasks.slice()
    if (index === -1)
        updated.unshift(task)
    else
        updated[index] = task
    return updated
}

function visibleTasks(tasks, category) {
    return tasks.filter(task => category === "" || task.category === category)
                .sort((a, b) => statuses.indexOf(a.status) - statuses.indexOf(b.status))
}

function listRows(filtered, collapsedGroups) {
    const rows = []
    for (const status of statuses) {
        const group = filtered.filter(task => task.status === status)
        if (!group.length)
            continue
        rows.push({ status: status, count: group.length })
        if (!collapsedGroups[status]) {
            group.forEach((task, index) => {
                rows.push({ task: task, showSeparator: index < group.length - 1 })
            })
        }
    }
    return rows
}

function summary(tasks) {
    const done = tasks.filter(task => task.status === "Done").length
    return { done: done, total: tasks.length,
             percent: tasks.length ? Math.round(100 * done / tasks.length) : 0 }
}
