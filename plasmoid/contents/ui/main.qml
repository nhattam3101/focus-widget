import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "FocusPlanner" as Core

PlasmoidItem {
    id: applet

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: FocusView {
        taskConfig: Plasmoid.configuration
        repository: Core.Repository {}
        localClock: Core.LocalDay {}
        instanceId: String(Plasmoid.id)
    }
}
