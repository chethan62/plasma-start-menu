import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import "launcherLogic.js" as LauncherLogic

// One row of the Pinned list: launch / context menu / drag-to-reorder.
Item {
    id: row

    required property int index
    required property var model
    property bool compact: false

    property var launchHandler: null
    property var contextMenuHandler: null
    property var reorderHandler: null
    property color selectionColor: Kirigami.Theme.highlightColor

    property real pressY: 0
    property bool dragMoved: false

    Accessible.role: Accessible.ListItem
    Accessible.name: row.model.display ?? ""
    Accessible.focusable: true
    Accessible.focused: row.ListView.isCurrentItem

    width: ListView.view ? ListView.view.width : implicitWidth
    height: Kirigami.Units.gridUnit * (compact ? 1.6 : 2)

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: row.ListView.isCurrentItem ? row.selectionColor
            : (hover.containsMouse ? Qt.rgba(Kirigami.Theme.textColor.r,
                Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.09) : "transparent")
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            source: row.model.decoration ?? ""
            fallback: "application-x-executable"
            Layout.preferredWidth: row.compact ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Layout.preferredWidth
        }
        QQC.Label {
            Layout.fillWidth: true
            text: row.model.display ?? ""
            font.weight: Font.Medium
            elide: Text.ElideRight
            color: row.ListView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
    }

    MouseArea {
        id: hover

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        QQC.ToolTip.text: row.model.display ?? ""
        QQC.ToolTip.visible: hover.containsMouse && !row.dragMoved

        onPressed: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                row.pressY = mouse.y;
                row.dragMoved = false;
            }
        }
        onPositionChanged: function(mouse) {
            if (pressed && Math.abs(mouse.y - row.pressY) > 8) {
                row.dragMoved = true;
            }
        }
        onReleased: function(mouse) {
            if (mouse.button !== Qt.LeftButton || !row.dragMoved || !ListView.view) {
                return;
            }
            const view = ListView.view;
            const p = view.mapFromItem(row, mouse.x, mouse.y);
            const target = LauncherLogic.reorderTarget(p.y, view.contentY, row.height, view.count);
            if (target >= 0 && target !== row.index) {
                if (row.reorderHandler) { row.reorderHandler(row.index, target); }
            }
        }
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                if (row.contextMenuHandler) { row.contextMenuHandler(row.model.favoriteId ?? "", row.model.actionList ?? [], row); }
                return;
            }
            if (row.dragMoved) {
                row.dragMoved = false;
                return;
            }
            if (ListView.view) {
                ListView.view.currentIndex = row.index;
            }
            if (row.launchHandler) { row.launchHandler(row.index); }
        }
        onContainsMouseChanged: if (containsMouse && ListView.view) {
            ListView.view.currentIndex = row.index;
        }
    }
}
