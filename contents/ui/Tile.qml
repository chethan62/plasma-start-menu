import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

// One pinned app: a square with the app's icon over the theme's highlight
// colour, its name along the bottom. Drag left to reorder, right-click for
// unpin.
Item {
    id: tile

    required property var model
    required property int index
    property var contextMenuHandler: null
    property var reorderHandler: null
    property var launchHandler: null
    property color selectionColor: Kirigami.Theme.highlightColor

    // Card position at drag start; the drop cell is derived from the delta.
    property real startX: 0
    property real startY: 0

    Accessible.role: Accessible.Button
    Accessible.name: tile.model.display ?? ""
    Accessible.description: tile.model.description ?? ""
    Accessible.focusable: true

    Rectangle {
        id: card

        width: tile.width - Kirigami.Units.smallSpacing
        height: width
        x: (tile.width - width) / 2
        y: (tile.height - height) / 2
        radius: 8
        color: Qt.lighter(tile.selectionColor, mouse.containsMouse && !mouse.dragging ? 1.12 : 1)
        border.width: 1
        border.color: Qt.rgba(Kirigami.Theme.highlightedTextColor.r,
            Kirigami.Theme.highlightedTextColor.g, Kirigami.Theme.highlightedTextColor.b,
            mouse.containsMouse ? 0.35 : 0.14)
        opacity: mouse.dragging ? 0.85 : 1
        scale: mouse.dragging ? 1.06 : (mouse.pressed ? 0.97 : 1)
        z: mouse.dragging ? 1 : 0

        // Soft plate behind the icon so dark/blue app icons stay readable on
        // the accent tile in both Breeze Dark and Breeze Light.
        Rectangle {
            anchors.centerIn: icon
            width: Math.min(parent.width, parent.height) * 0.54
            height: width
            radius: width / 2
            color: Qt.rgba(Kirigami.Theme.highlightedTextColor.r,
                Kirigami.Theme.highlightedTextColor.g,
                Kirigami.Theme.highlightedTextColor.b, 0.22)
        }

        Kirigami.Icon {
            id: icon

            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Kirigami.Units.gridUnit * 0.55
            source: tile.model.decoration ?? ""
            fallback: "application-x-executable"
            implicitWidth: Math.min(parent.width, parent.height) * 0.42
            implicitHeight: implicitWidth
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Kirigami.Units.smallSpacing
            width: parent.width - 2 * Kirigami.Units.smallSpacing
            text: tile.model.display ?? ""
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: Kirigami.Theme.highlightedTextColor
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            font.weight: Font.Medium
        }
    }

    function resetCard() {
        card.x = Qt.binding(() => (tile.width - card.width) / 2);
        card.y = Qt.binding(() => (tile.height - card.height) / 2);
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        drag.target: card
        drag.threshold: 8
        QQC.ToolTip.text: tile.model.display ?? ""
        QQC.ToolTip.visible: containsMouse && !drag.active

        readonly property bool dragging: drag.active

        onPressed: function(m) {
            if (m.button !== Qt.LeftButton) {
                return;
            }
            tile.startX = card.x;
            tile.startY = card.y;
        }
        onReleased: {
            const dx = card.x - tile.startX;
            const dy = card.y - tile.startY;
            resetCard();
            if (Math.abs(dx) < 12 && Math.abs(dy) < 12) {
                return;
            }
            // GridView in Menu.qml is 3 columns wide; a drop is snapped to the
            // nearest cell (ponytail: cell grid is fixed at 3 columns there).
            const columns = 3;
            const target = tile.index + Math.round(dx / tile.width) + Math.round(dy / tile.height) * columns;
            if (tile.reorderHandler) {
                tile.reorderHandler(tile.index, target);
            }
        }
        onClicked: function(m) {
            if (m.button === Qt.RightButton) {
                if (tile.contextMenuHandler) {
                    tile.contextMenuHandler(tile.model.favoriteId ?? "", tile);
                }
                return;
            }
            if (tile.launchHandler) {
                tile.launchHandler(tile.index);
            }
        }
        onCanceled: resetCard()
    }
}
