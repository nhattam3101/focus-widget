import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "FocusPlanner" as Core

PlasmoidItem {
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: CalendarView {
        plannerConfig: Plasmoid.configuration
        repository: Core.Repository {}
        localClock: Core.LocalDay {}
        instanceId: String(Plasmoid.id)
    }
}
