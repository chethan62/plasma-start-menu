import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid
import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCM

// Start-menu header: avatar/user name, search field + clear button,
// Configure and Keep Open (pin). Keyboard handling is delegated to the parent
// via signals so Menu.qml keeps the list navigation logic.
RowLayout {
    id: bar

    property alias searchText: search.text

    signal moveDown()
    signal moveUp()
    signal activateCurrent()
    signal escapePressed()

    function focusSearch() {
        search.forceActiveFocus();
    }

    spacing: Kirigami.Units.smallSpacing * 1.5

    KCoreAddons.KUser {
        id: kuser
    }

    PlasmaComponents.ToolButton {
        display: QQC.AbstractButton.IconOnly
        text: i18n("User Settings")
        QQC.ToolTip.text: i18n("User Settings")
        QQC.ToolTip.visible: hovered
        contentItem: Kirigami.Avatar {
            source: kuser.faceIconUrl
            name: kuser.fullName
            cache: false
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: Kirigami.Units.iconSizes.smallMedium
        }
        onClicked: KCM.KCMLauncher.openSystemSettings("kcm_users")
    }

    QQC.Label {
        text: kuser.fullName
        font.weight: Font.Medium
        elide: Text.ElideRight
        Layout.maximumWidth: Kirigami.Units.gridUnit * 12
    }

    PlasmaComponents.TextField {
        id: search

        Layout.fillWidth: true
        placeholderText: i18n("Type to search")
        Accessible.name: i18n("Search applications")
        activeFocusOnTab: true

        Keys.onDownPressed: bar.moveDown()
        Keys.onUpPressed: bar.moveUp()
        Keys.onReturnPressed: bar.activateCurrent()
        Keys.onEnterPressed: bar.activateCurrent()
        Keys.onEscapePressed: function(event) {
            if (search.text.length > 0) {
                search.text = "";
            } else {
                bar.escapePressed();
            }
            event.accepted = true;
        }
    }

    PlasmaComponents.ToolButton {
        visible: search.text.length > 0
        icon.name: "edit-clear"
        display: QQC.AbstractButton.IconOnly
        text: i18n("Clear search")
        QQC.ToolTip.text: text
        QQC.ToolTip.visible: hovered
        onClicked: {
            search.text = "";
            search.forceActiveFocus();
        }
    }

    PlasmaComponents.ToolButton {
        visible: Plasmoid.internalAction("configure") ? Plasmoid.internalAction("configure").enabled : true
        icon.name: "configure"
        display: QQC.AbstractButton.IconOnly
        text: i18n("Configure…")
        QQC.ToolTip.text: text
        QQC.ToolTip.visible: hovered
        onClicked: Plasmoid.internalAction("configure").trigger()
    }

    PlasmaComponents.ToolButton {
        checkable: true
        checked: Plasmoid.configuration.pin === true
        icon.name: "window-pin"
        display: QQC.AbstractButton.IconOnly
        text: i18n("Keep Open")
        QQC.ToolTip.text: text
        QQC.ToolTip.visible: hovered
        onToggled: Plasmoid.configuration.pin = checked
    }
}
