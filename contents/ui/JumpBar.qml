import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as QQC

// Vertical A–Z index shown beside the Applications list / grid.
Item {
    id: bar

    signal jump(string letter)

    readonly property var letters: ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M",
        "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"]

    implicitWidth: Kirigami.Units.gridUnit * 1.4

    Column {
        anchors.fill: parent

        Repeater {
            model: bar.letters

            delegate: Item {
                id: cell

                required property string modelData

                Accessible.role: Accessible.Button
                Accessible.name: i18n("Jump to %1", cell.modelData)
                Accessible.focusable: true

                width: parent.width
                height: parent.height / Math.max(1, bar.letters.length)

                Rectangle {
                    anchors.fill: parent
                    radius: 4
                    color: cellHover.containsMouse ? Qt.rgba(Kirigami.Theme.textColor.r,
                        Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14) : "transparent"
                }

                QQC.Label {
                    anchors.centerIn: parent
                    text: cell.modelData
                    font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize * 0.85)
                    font.weight: Font.Medium
                    opacity: 0.8
                }

                MouseArea {
                    id: cellHover
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: bar.jump(cell.modelData)
                }
            }
        }
    }
}
