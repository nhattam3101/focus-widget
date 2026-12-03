(function () {
    const tasksId = "io.github.nhattam3101.focustasks";
    const calendarId = "io.github.nhattam3101.weeklycalendar";
    const activityDesktops = desktopsForActivity(currentActivity());
    const visible = activityDesktops.filter(desktop => desktop.screen >= 0)
        .sort((a, b) => a.screen - b.screen);
    const containments = activityDesktops.concat(panels());
    const message = "Use Desktop Edit Mode → Add Widgets to place Weekly Calendar.";

    if (containments.some(item => item.widgets(calendarId).length)) {
        print("Weekly Calendar is already in the current Activity or a panel.");
        return;
    }
    if (!knownWidgetTypes.includes(calendarId) || !visible.length) {
        print(message);
        return;
    }

    const runningTasks = containments.flatMap(item => item.widgets(tasksId));
    if (runningTasks.some(widget => {
        const parts = String(widget.version).split(".").map(Number);
        return !Number.isFinite(parts[0]) || parts[0] < 1 || (parts[0] === 1 && !(parts[1] >= 5));
    })) {
        print("Sign out and sign in to load Focus Tasks 1.5 before placing Weekly Calendar.");
        return;
    }

    const desktop = visible.find(item => item.widgets(tasksId).length) ?? visible[0];
    const focus = desktop.widgets(tasksId)[0];
    const screen = screenGeometry(desktop.screen);
    const insets = { top: 0, right: 0, bottom: 0, left: 0 };
    for (const panel of panels()) {
        if (panel.screen === desktop.screen && panel.location in insets)
            insets[panel.location] = Math.max(insets[panel.location], panel.height);
    }

    const margin = 16;
    const left = insets.left + margin;
    const top = insets.top + margin;
    const right = screen.width - insets.right - margin;
    const bottom = screen.height - insets.bottom - margin;
    const anchor = focus?.geometry;
    if (focus && (!anchor || !Number.isFinite(anchor.x) || !Number.isFinite(anchor.y)
                  || anchor.width <= 0 || anchor.height <= 0)) {
        print(message);
        return;
    }
    const edge = anchor ? Math.min(right, anchor.x - margin) : right;
    const y = anchor ? Math.max(top, anchor.y) : top;
    const width = Math.min(720, edge - left);
    const height = Math.min(480, bottom - y);
    const x = edge - width;
    if (width < 420 || height < 360) {
        print(message);
        return;
    }

    const occupied = desktop.widgets().some(widget => {
        const box = widget.geometry;
        return !box || (x < box.x + box.width && x + width > box.x
            && y < box.y + box.height && y + height > box.y);
    });
    if (occupied) {
        print(message);
        return;
    }
    const calendar = desktop.addWidget(calendarId, x, y, width, height);
    print(calendar?.id ? "Weekly Calendar added on screen " + desktop.screen + "." : message);
})();
