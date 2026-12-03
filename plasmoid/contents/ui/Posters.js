.pragma library

function taskPoster(controller, task) {
    return task?.poster ?? (controller && task?.id ? controller.boardNote(task.id).poster : "") ?? ""
}

function source(controller, schedule, task) {
    return controller ? controller.posterUrl(schedule?.poster || taskPoster(controller, task)) : ""
}
