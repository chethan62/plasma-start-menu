import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

// One cell of the Applications grid.
Item {
    id: cell

    required property int index
    required property var model

    property int srcRow: index
    property bool isCategory: false

    property var activateHandler: null
    property var contextMenuHandler: null
    property color selectionColor: Kirigami.Theme.highlightColor
    property var dragStartHandler: null
    property var dropHandler: null

    property bool dragging: false
    property bool dragMoved: false
    property bool suppressClick: false
    property real dragStartX: 0
    property real dragStartY: 0

    Accessible.role: Accessible.ListItem
    Accessible.name: cell.model.display ?? ""
    Accessible.description: cell.model.description ?? ""
    Accessible.focusable: true
    Accessible.focused: cell.GridView.isCurrentItem

    width: GridView.view ? GridView.view.cellWidth : implicitWidth
    height: GridView.view ? GridView.view.cellHeight : implicitHeight
    opacity: dragging ? 0.6 : 1

    Rectangle {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing / 2
        radius: 6
        color: cell.GridView.isCurrentItem ? cell.selectionColor : "transparent"
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing / 2

        Kirigami.Icon {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
            source: cell.model.decoration ?? ""
            fallback: "application-x-executable"
        }

        QQC.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: cell.model.display ?? ""
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            color: cell.GridView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
    }

    MouseArea {
        id: hover

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        QQC.ToolTip.text: cell.model.display ?? ""
        QQC.ToolTip.visible: hover.containsMouse && !cell.dragging

        onPressed: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                cell.dragging = false;
                cell.dragMoved = false;
                cell.suppressClick = false;
                cell.dragStartX = mouse.x;
                cell.dragStartY = mouse.y;
            }
        }
        onPositionChanged: function(mouse) {
            if (pressed && !cell.isCategory && !cell.dragMoved
                && (Math.abs(mouse.x - cell.dragStartX) + Math.abs(mouse.y - cell.dragStartY)) > 12) {
                const fid = String(cell.model.favoriteId ?? "");
                if (fid !== "") {
                    cell.dragMoved = true;
                    cell.dragging = true;
                    if (cell.dragStartHandler) {
                        cell.dragStartHandler(fid);
                    }
                }
            }
        }
        onReleased: function(mouse) {
            if (cell.dragMoved) {
                cell.dragging = false;
                cell.suppressClick = true;
                if (cell.dropHandler) {
                    cell.dropHandler(cell, mouse.x, mouse.y);
                }
            }
        }
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                if (cell.contextMenuHandler) {
                    cell.contextMenuHandler(cell.index, cell.srcRow, cell.isCategory, cell);
                }
                return;
            }
            if (cell.suppressClick) {
                cell.suppressClick = false;
                return;
            }
            if (GridView.view) {
                GridView.view.currentIndex = cell.index;
            }
            if (cell.activateHandler) {
                cell.activateHandler(cell.srcRow, cell.isCategory);
            }
        }
        onContainsMouseChanged: if (containsMouse && GridView.view) {
            GridView.view.currentIndex = cell.index;
        }
    }
}
