(function () {
    const plugin = "io.github.nhattam3101.focustasks";
    const activeDesktops = desktopsForActivity(currentActivity())
        .filter(item => item.screen >= 0)
        .sort((a, b) => a.screen - b.screen);
    const desktop = activeDesktops[0];
    if (!desktop)
        throw new Error("No Desktop is available in the current Plasma activity.");

    const existing = desktop.widgets(plugin);
    if (existing.length > 0) {
        print("Focus Tasks already on the Desktop (ID " + existing[0].id + ").");
        return;
    }

    const screen = screenGeometry(desktop.screen);
    const insets = { top: 0, right: 0, bottom: 0, left: 0 };
    for (const panel of panels()) {
        if (panel.screen === desktop.screen && panel.location in insets)
            insets[panel.location] = Math.max(insets[panel.location], panel.height);
    }

    const margin = 16;
    const width = Math.min(340, screen.width - insets.left - insets.right - 2 * margin);
    const height = Math.min(440, screen.height - insets.top - insets.bottom - 2 * margin);
    if (width < 260 || height < 280)
        throw new Error("The selected Desktop is too small for Focus Tasks.");

    const x = screen.width - insets.right - margin - width;
    const y = insets.top + margin;
    const widget = desktop.addWidget(plugin, x, y, width, height);
    if (!widget || !widget.id)
        throw new Error("Plasma could not add Focus Tasks.");
    print("Focus Tasks added (ID " + widget.id + ") on screen " + desktop.screen
          + " at " + x + ", " + y + " with size " + width + " × " + height + ".");
})();
