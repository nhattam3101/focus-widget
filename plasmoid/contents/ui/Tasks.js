.pragma library

const statuses = ["To Do", "In Progress", "Done"]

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
        && statuses.includes(task.status) && typeof task.categoryId === "string" && task.categoryId !== ""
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

function create(id, title, categoryId = "daily") {
    return { id: id, title: title.trim(), status: "To Do",
             categoryId: categoryId, priority: "Medium", dueDate: "" }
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

function bulkUpdate(tasks, action) {
    switch (action) {
    case "complete":
        return tasks.map(task => task.status === "Done" ? task
                         : Object.assign({}, task, { status: "Done" }))
    case "clear":
        return tasks.filter(task => task.status !== "Done")
    case "remove":
        return []
    }
    return tasks
}

function undoBulkUpdate(tasks, before, action) {
    const previous = new Map(before.map(task => [task.id, task]))
    if (action === "complete") {
        return tasks.map(task => {
            const original = previous.get(task.id)
            return original && task.status === "Done" && original.status !== "Done"
                   ? Object.assign({}, task, { status: original.status }) : task
        })
    }

    const current = new Map(tasks.map(task => [task.id, task]))
    // New tasks are prepended by upsert. Restore removed tasks to their original slots.
    const restored = tasks.filter(task => !previous.has(task.id))
    for (const task of before) {
        const existing = current.get(task.id)
        if (existing)
            restored.push(existing)
        else if (action === "remove" || task.status === "Done")
            restored.push(task)
    }
    return restored
}

function visibleTasks(tasks, category) {
    return tasks.filter(task => category === "" || task.categoryId === category)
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


function changes(original, task) {
    const patch = {}
    for (const field of ["title", "description", "categoryId", "priority", "status", "dueDate", "poster", "posterHighlight"]) {
        if (task[field] !== original[field] && task[field] !== undefined)
            patch[field] = task[field]
    }
    return patch
}


function defaultCategory(categories) {
    return categories.find(category => category.id === "daily")?.id ?? categories[0]?.id ?? ""
}
