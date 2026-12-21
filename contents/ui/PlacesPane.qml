import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// Places tab content: Computer / History / Frequently Used sub-tabs + list.
ColumnLayout {
    id: pane

    property var model: null
    property bool compact: false
    property bool mirrorPane: false
    property int section: 0
    property int count: placesList.count
    property var contextMenuHandler: null
    property color selectionColor: Kirigami.Theme.highlightColor
    signal sectionRequested(int section)

    function focusFirst() {
        placesList.currentIndex = placesList.count > 0 ? 0 : -1;
    }

    function activate(index) {
        if (pane.model && pane.model.trigger(index, "", null)) {
            Plasmoid.expanded = false;
        }
    }

    LayoutMirroring.enabled: pane.mirrorPane
    spacing: Kirigami.Units.smallSpacing

    QQC.TabBar {
        Layout.fillWidth: true
        currentIndex: pane.section

        QQC.TabButton { text: i18n("Computer"); onClicked: pane.sectionRequested(0) }
        QQC.TabButton { text: i18n("History"); onClicked: pane.sectionRequested(1) }
        QQC.TabButton { text: i18n("Frequently Used"); onClicked: pane.sectionRequested(2) }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        ListView {
            id: placesList
            anchors.fill: parent
            clip: true
            model: pane.model
            currentIndex: count > 0 ? 0 : -1
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: true
            Accessible.role: Accessible.List
            Accessible.name: i18n("Places")
            Keys.onReturnPressed: if (placesList.currentIndex >= 0) pane.activate(placesList.currentIndex)
            Keys.onEnterPressed: if (placesList.currentIndex >= 0) pane.activate(placesList.currentIndex)
            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Menu && placesList.currentItem) {
                    const it = placesList.currentItem;
                    if (pane.contextMenuHandler) {
                        pane.contextMenuHandler(it.model.favoriteId ?? "", it.model.actionList ?? [], placesList.currentIndex, it);
                    }
                    event.accepted = true;
                }
            }

            QQC.ScrollBar.vertical: QQC.ScrollBar {
                policy: QQC.ScrollBar.AsNeeded
            }

            delegate: Item {
                id: prow

                required property int index
                required property var model

                Accessible.role: Accessible.ListItem
                Accessible.name: prow.model.display ?? ""
                Accessible.description: prow.model.description ?? ""
                Accessible.focusable: true
                Accessible.focused: prow.ListView.isCurrentItem

                width: placesList.width
                height: Kirigami.Units.gridUnit * (pane.compact ? 1.5 : 2)

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: prow.ListView.isCurrentItem ? pane.selectionColor : "transparent"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Kirigami.Units.smallSpacing
                    anchors.rightMargin: Kirigami.Units.smallSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: prow.model.decoration ?? ""
                        fallback: "folder"
                        Layout.preferredWidth: pane.compact ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
                        Layout.preferredHeight: Layout.preferredWidth
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        QQC.Label {
                            Layout.fillWidth: true
                            text: prow.model.display ?? ""
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            color: prow.ListView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                        }

                        QQC.Label {
                            Layout.fillWidth: true
                            visible: !pane.compact && text.length > 0
                            text: prow.model.description ?? ""
                            elide: Text.ElideRight
                            opacity: prow.ListView.isCurrentItem ? 1 : 0.75
                            font: Kirigami.Theme.smallFont
                            color: prow.ListView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                        }
                    }
                }

                MouseArea {
                    id: phover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    QQC.ToolTip.text: prow.model.description
                        ? (prow.model.display + " — " + prow.model.description)
                        : (prow.model.display ?? "")
                    QQC.ToolTip.visible: phover.containsMouse
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.RightButton) {
                            if (pane.contextMenuHandler) {
                                pane.contextMenuHandler(prow.model.favoriteId ?? "", prow.model.actionList ?? [], prow.index, prow);
                            }
                            return;
                        }
                        placesList.currentIndex = prow.index;
                        if (pane.model && pane.model.trigger(prow.index, "", null)) {
                            Plasmoid.expanded = false;
                        }
                    }
                    onContainsMouseChanged: if (containsMouse) {
                        placesList.currentIndex = prow.index;
                    }
                }
            }
        }

        QQC.Label {
            anchors.centerIn: parent
            visible: placesList.count === 0
            text: i18n("Nothing here yet")
            opacity: 0.7
        }
    }
}