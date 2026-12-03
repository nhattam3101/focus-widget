# Focus Planner 1.3 implementation plan

1. Inventory and back up the source tree, existing applet package and applet configuration. Preserve the working changes to Bulk Actions and their tests.
2. Implement and test a transactional local repository with event notifications, KConfig migration and recovery. Wire Focus Tasks to the repository while retaining the existing view.
3. Package a separate Weekly Calendar with Week and Day views, a schedule editor, Unscheduled, and schedule actions. Validate two-way updates and task-based progress before enabling drag and resize.
4. Test the source and staged applets, scale factors and legacy fixtures. Install the two user packages with rollback backups, then verify in Plasma where permitted. Record environment limits and migration results.

## Audit

Fedora 45, Plasma 6.8.3 and Qt 6.11.2. The session advertises Wayland. Qt Quick Test and Qt/KF development tools are available. Focus Tasks metadata reported 1.1.0, with plugin ID `io.github.nhattam3101.focustasks`. The existing installer uses KPackage and optionally Plasma's desktop scripting interface. There was no SPEC or ADR.

The QML source implements CRUD, status, descriptions, categories, priorities, date deadlines, grouped filters, Quick Add, the progress ring, conditional layouts and instance-local themes. The working tree already contained Bulk Actions with timed Undo. Legacy `tasksJson` and `themeMode` are per-applet KConfig keys under Containments → Applets → Configuration → General. Independent instances could therefore diverge. The existing tests exercise the Focus view with an injected configuration object.

The source (including working changes), installed package and applet configuration were backed up outside the repository before edits. Placement and instance theme are tied to the existing plugin and applet IDs.


## Verification gates

The existing Qt Quick suite passed before edits. The repository was exercised against synthetic multi-instance KConfig and a copy of the actual legacy configuration before updating installed packages. The full implementation uses a shared Qt plugin inside both packages. See [Architecture](ARCHITECTURE.md) and [Test report](TEST-REPORT.md) for the resulting design and verification.
