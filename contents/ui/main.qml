import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    // A panel icon that opens the menu as a popup: for a panel applet,
    // `expanded` is what puts the full representation in a dialog.
    hideOnWindowDeactivate: !Plasmoid.configuration.pin

    compactRepresentation: MouseArea {
        id: button

        implicitWidth: Kirigami.Units.iconSizes.smallMedium
        implicitHeight: Kirigami.Units.iconSizes.smallMedium
        hoverEnabled: true

        onClicked: root.expanded = !root.expanded

        Kirigami.Icon {
            anchors.fill: parent
            source: Plasmoid.icon
        }
    }

    fullRepresentation: Menu {
        host: root
        appletInterface: root
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true
    }
}
