import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

// Section header shared by the Applications list and the Pinned list.
PlasmaExtras.ListSectionHeader {
    required property string section

    width: ListView.view ? ListView.view.width : implicitWidth
    height: Kirigami.Units.gridUnit * 1.6
    text: section.length === 1 ? section.toUpperCase() : section
}
