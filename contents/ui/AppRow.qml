import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

// One row of the Applications list (search results, categories, apps).
Item {
    id: row

    required property int index
    required property var model

    property int srcRow: index
    property bool isCategory: false
    property bool compact: false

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
    Accessible.name: row.model.display ?? ""
    Accessible.description: row.model.description ?? ""
    Accessible.focusable: true
    Accessible.focused: row.ListView.isCurrentItem

    width: ListView.view ? ListView.view.width : implicitWidth
    height: Kirigami.Units.gridUnit * (compact ? 1.5 : 2)
    opacity: dragging ? 0.6 : 1

    Rectangle {
        anchors.fill: parent
        anchors.rightMargin: Kirigami.Units.smallSpacing * 2
        radius: 6
        color: row.ListView.isCurrentItem ? row.selectionColor : "transparent"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing * 3
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            source: row.model.decoration ?? ""
            fallback: "application-x-executable"
            Layout.preferredWidth: row.compact ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Layout.preferredWidth
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            QQC.Label {
                Layout.fillWidth: true
                text: row.model.display ?? ""
                font.weight: Font.Medium
                elide: Text.ElideRight
                color: row.ListView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            }

            QQC.Label {
                Layout.fillWidth: true
                visible: !row.isCategory && !row.compact && text.length > 0
                text: row.model.description ?? ""
                elide: Text.ElideRight
                opacity: row.ListView.isCurrentItem ? 1 : 0.75
                font: Kirigami.Theme.smallFont
                color: row.ListView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            }
        }

        Kirigami.Icon {
            visible: row.isCategory
            source: "go-next"
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            opacity: 0.7
        }
    }

    MouseArea {
        id: hover

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        QQC.ToolTip.text: row.model.description
            ? (row.model.display + " — " + row.model.description)
            : (row.model.display ?? "")
        QQC.ToolTip.visible: hover.containsMouse && !row.isCategory && !row.dragging

        onPressed: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                row.dragging = false;
                row.dragMoved = false;
                row.suppressClick = false;
                row.dragStartX = mouse.x;
                row.dragStartY = mouse.y;
            }
        }
        onPositionChanged: function(mouse) {
            if (pressed && !row.isCategory && !row.dragMoved
                && (Math.abs(mouse.x - row.dragStartX) + Math.abs(mouse.y - row.dragStartY)) > 12) {
                const fid = String(row.model.favoriteId ?? "");
                if (fid !== "") {
                    row.dragMoved = true;
                    row.dragging = true;
                    if (row.dragStartHandler) {
                        row.dragStartHandler(fid);
                    }
                }
            }
        }
        onReleased: function(mouse) {
            if (row.dragMoved) {
                row.dragging = false;
                row.suppressClick = true;
                if (row.dropHandler) {
                    row.dropHandler(row, mouse.x, mouse.y);
                }
            }
        }
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                if (row.contextMenuHandler) {
                    row.contextMenuHandler(row.index, row.srcRow, row.isCategory, row);
                }
                return;
            }
            if (row.suppressClick) {
                row.suppressClick = false;
                return;
            }
            if (ListView.view) {
                ListView.view.currentIndex = row.index;
            }
            if (row.activateHandler) {
                row.activateHandler(row.srcRow, row.isCategory);
            }
        }
        onContainsMouseChanged: if (containsMouse && ListView.view) {
            ListView.view.currentIndex = row.index;
        }
    }
}
