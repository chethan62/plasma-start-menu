import QtQuick
import QtQml
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker 0.1 as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCM

Item {
    id: menu

    readonly property var cfg: Plasmoid.configuration
    // The PlasmoidItem root (Kicker's appletInterface contract: QObject with
    // the _plasma_applet property — the raw Plasmoid object crashes it).
    property var appletInterface: null

    // Plasma sizes the popup from the item, and an Item with only implicit
    // sizes collapses when it is not a layout child, so bind it here.
    implicitWidth: Kirigami.Units.gridUnit * 58
    implicitHeight: Kirigami.Units.gridUnit * 34
    width: implicitWidth
    height: implicitHeight

    // main.qml's PlasmoidItem, used to know when the popup just opened.
    property var host: null

    Sessions.SessionManagement {
        id: session
    }

    KCoreAddons.KUser {
        id: kuser
    }

    // Plasma's own application index. RootModel is the category tree:
    // row 0 is "All Applications", the other rows are categories, and each
    // row has a child model via modelForRow() holding that category's apps.
    Kicker.RootModel {
        id: rootModel

        flat: false
        sorted: cfg.alphaSort !== false
        showSeparators: false
        showTopLevelItems: false
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showRecentFolders: false
        showPowerSession: false
        appNameFormat: 0
        appletInterface: menu.appletInterface

        onRefreshed: if (menu.ready) menu.refreshModels()
        onCountChanged: if (menu.ready) menu.refreshModels()

        Component.onCompleted: {
            // First run as the menu button: seed a few pinned tiles.
            if (systemFavoritesModel && systemFavoritesModel.count === 0) {
                ["applications:firefox.desktop",
                 "applications:org.kde.dolphin.desktop",
                 "applications:com.system76.CosmicTerm.desktop",
                 "applications:systemsettings.desktop"].forEach(u => systemFavoritesModel.addFavorite(u));
            }
        }
    }

    // KRunner search across every runner (apps, system settings, files, …),
    // like Plasma's Kickoff does; merged into one list.
    Kicker.RunnerModel {
        id: runnerModel
        query: search.text
        appletInterface: menu.appletInterface
        mergeResults: true
        favoritesModel: rootModel.systemFavoritesModel
    }

    // Places tab: Computer (locations/drives), History (recent) and Frequently
    // Used — the same models Kickoff's Places page is built on.
    Kicker.ComputerModel {
        id: computerModel
        appletInterface: menu.appletInterface
        favoritesModel: rootModel.systemFavoritesModel
    }
    Kicker.RecentUsageModel {
        id: recentUsageModel
        favoritesModel: rootModel.systemFavoritesModel
        ordering: 0
    }
    Kicker.RecentUsageModel {
        id: frequentUsageModel
        favoritesModel: rootModel.systemFavoritesModel
        ordering: 1
    }

    readonly property bool compact: cfg.compactMode === true
    readonly property bool appsGrid: (cfg.applicationsDisplay || 0) === 0
    readonly property bool favList: (cfg.favoritesDisplay || 0) === 1
    property bool placesMode: false
    property string dragFavoriteId: ""
    // Defer model wiring until the applet has a containment (Kicker rows
    // need it; touching models during component construction crashes plasma).
    property bool ready: false
    property int placesSection: 0
    readonly property var placesModel: placesSection === 0 ? computerModel : placesSection === 1 ? recentUsageModel : frequentUsageModel
    readonly property var searchMatches: menu.searching && runnerModel.count > 0 ? runnerModel.modelForRow(0) : null

    // Drill path: entry 0 is the selected sidebar category; deeper entries are
    // subcategories entered from it (Kicker builds subcategories since
    // RootModel.flat is false).
    property int allAppsRow: -1
    property int selectedCategory: -1
    property var path: []
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    property var allAppsModel: null
    readonly property bool searching: search.text.trim() !== ""
    readonly property var currentModel: path.length > 0 ? path[path.length - 1].model : null
    // Searching always spans every installed app (like the Windows search box);
    // browsing without a query stays inside the selected category.
    readonly property var listModel: menu.searching && menu.allAppsModel ? menu.allAppsModel : menu.currentModel
    readonly property bool inCategory: path.length > 0 && path[0].rootRow !== allAppsRow
    readonly property string currentLabel: path.map(p => p.label).join(" › ")

    function refreshModels() {
        if (!menu.ready) {
            return;
        }
        let found = -1;
        for (let i = 0; i < rootModel.count; ++i) {
            const m = rootModel.modelForRow(i);
            if (m && m.description === "KICKER_ALL_MODEL") {
                found = i;
                menu.allAppsModel = m;
                break;
            }
        }
        if (found < 0) {
            return;
        }
        menu.allAppsRow = found;
        if (menu.selectedCategory < 0 || menu.selectedCategory >= rootModel.count) {
            menu.selectedCategory = found;
        }
        menu.selectCategory(menu.selectedCategory);
    }

    function pinFromDrag(fid) {
        if (fid === "" || !rootModel.systemFavoritesModel) {
            return;
        }
        if (!rootModel.systemFavoritesModel.isFavorite(fid)) {
            rootModel.systemFavoritesModel.addFavorite(fid);
        }
    }

    function dropOnPinned(item, mx, my) {
        const fid = menu.dragFavoriteId;
        menu.dragFavoriteId = "";
        if (fid === "" || !pinnedColumn.visible) {
            return false;
        }
        const p = item.mapToItem(menu, mx, my);
        const t = pinnedColumn.mapToItem(menu, 0, 0);
        if (p.x >= t.x && p.x <= t.x + pinnedColumn.width && p.y >= t.y && p.y <= t.y + pinnedColumn.height) {
            menu.pinFromDrag(fid);
            return true;
        }
        return false;
    }

    function jumpToLetter(letter) {
        const m = menu.listModel;
        if (!m || typeof m.count !== "number") {
            return;
        }
        let row = -1;
        for (let i = 0; i < m.count; ++i) {
            const name = String(m.data(m.index(i, 0), Qt.DisplayRole) ?? "");
            if (name.charAt(0).toUpperCase() === letter) {
                row = i;
                break;
            }
        }
        if (row < 0) {
            return;
        }
        if (menu.appsGrid) {
            appGrid.positionViewAtIndex(row, GridView.Beginning);
        } else {
            appList.positionViewAtIndex(row, ListView.Beginning);
        }
        appList.currentIndex = row;
        appGrid.currentIndex = row;
    }

    function scrollTop() {
        // Reset the visible list position after switching category / search.
        Qt.callLater(() => {
            appList.positionViewAtBeginning();
            appGrid.positionViewAtBeginning();
        });
    }

    function selectCategory(row) {
        const m = rootModel.modelForRow(row);
        if (!m) {
            return;
        }
        menu.selectedCategory = row;
        menu.path = [{
            model: m,
            label: row === menu.allAppsRow
                ? i18n("All Applications")
                : String(rootModel.data(rootModel.index(row, 0), Qt.DisplayRole) ?? i18n("Applications")),
            rootRow: row
        }];
        search.text = "";
        appList.currentIndex = appList.count > 0 ? 0 : -1;
        menu.scrollTop();
        search.forceActiveFocus();
    }

    // Child model when a row is itself a category; null for app rows.
    function subModelFor(rowIdx) {
        const m = menu.listModel;
        if (!m || typeof m.modelForRow !== "function") {
            return null;
        }
        let s = null;
        try {
            s = m.modelForRow(rowIdx);
        } catch (e) {
            return null;
        }
        return (s && typeof s.count === "number") ? s : null;
    }

    function enterSubcategory(rowIdx) {
        const sub = menu.subModelFor(rowIdx);
        if (!sub) {
            return;
        }
        const label = String(menu.listModel.data(menu.listModel.index(rowIdx, 0), Qt.DisplayRole) ?? i18n("Category"));
        const p = menu.path.slice();
        p.push({ model: sub, label: label });
        menu.path = p;
        search.text = "";
        appList.currentIndex = appList.count > 0 ? 0 : -1;
        menu.scrollTop();
    }

    function goBack() {
        if (menu.path.length > 1) {
            const p = menu.path.slice();
            p.pop();
            menu.path = p;
        } else if (menu.allAppsRow >= 0) {
            menu.selectCategory(menu.allAppsRow);
        }
        search.text = "";
        appList.currentIndex = appList.count > 0 ? 0 : -1;
        menu.scrollTop();
    }

    // Map a proxy row back to the row number in the current (source) model.
    function sourceRowFor(view, proxyRow) {
        try {
            return view.model.mapToSource(view.model.index(proxyRow, 0)).row;
        } catch (e) {
            return proxyRow;
        }
    }

    function activate() {
        search.text = "";
        // Re-read the app index and pinned list on every open so apps installed
        // or pinned while the menu was closed show up immediately.
        menu.ready = true;
        menu.refreshModels();
        if (rootModel && rootModel.systemFavoritesModel)
            rootModel.systemFavoritesModel.refresh();
        recentUsageModel.refresh();
        frequentUsageModel.refresh();
        search.forceActiveFocus();
    }

    Connections {
        target: menu.host

        function onExpandedChanged() {
            if (menu.host && menu.host.expanded) {
                menu.activate();
            }
        }
    }

    function launch(sourceRow) {
        if (menu.searching) {
            if (menu.searchMatches) {
                menu.searchMatches.trigger(sourceRow, "", null);
            }
        } else {
            menu.listModel.trigger(sourceRow, "", null);
        }
        Plasmoid.expanded = false;
    }

    function showPlaces(section) {
        menu.placesSection = section;
        const m = menu.placesModel;
        if (m && typeof m.refresh === "function") {
            m.refresh();
        }
        placesList.currentIndex = placesList.count > 0 ? 0 : -1;
    }

    function activeView() {
        return menu.appsGrid ? appGrid : appList;
    }

    function moveCurrent(delta) {
        const v = menu.activeView();
        if (delta > 0) {
            v.incrementCurrentIndex();
        } else {
            v.decrementCurrentIndex();
        }
    }

    function launchCurrent() {
        const v = menu.activeView();
        if (!v.currentItem) {
            return;
        }
        const index = v.currentIndex;
        if (index < 0 || index >= v.count) {
            return;
        }
        menu.launch(menu.searching ? index : menu.sourceRowFor(v, index));
    }

    // ------------------------------------------------------------ jump lists
    Component {
        id: jumpMenuComp

        PlasmaExtras.Menu {
            id: jumpMenu

            property string fid: ""
            property bool fav: false
            property var srcModel: null
            property int srcRow: -1
            placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
            onStatusChanged: if (status === PlasmaExtras.Menu.Closed) jumpMenu.destroy()
        }
    }

    Component {
        id: favActionComp

        PlasmaExtras.MenuItem {
            id: favItem

            required property string fid
            required property bool fav
            text: fav ? i18n("Unpin from Start") : i18n("Pin to Start")
            icon: fav ? "window-pin" : "pin"
            onClicked: fav ? rootModel.systemFavoritesModel.removeFavorite(fid) : rootModel.systemFavoritesModel.addFavorite(fid)
        }
    }

    Component {
        id: sepComp

        PlasmaExtras.MenuItem {
            separator: true
        }
    }

    Component {
        id: actionItemComp

        PlasmaExtras.MenuItem {
            id: actItem

            required property var actionItem
            required property var srcModel
            required property int srcRow
            text: actionItem.text ?? ""
            icon: actionItem.icon ?? ""
            enabled: actionItem.type !== "title" && (actionItem.enabled ?? true)
            separator: actionItem.type === "separator"
            section: actionItem.type === "title"
            checkable: actionItem.checkable ?? false
            checked: actionItem.checked ?? false
            onClicked: {
                if (srcModel) {
                    const close = srcModel.trigger(srcRow, actionItem.actionId, actionItem.actionArgument);
                    if (close !== false) {
                        Plasmoid.expanded = false;
                    }
                }
            }
        }
    }

    Component {
        id: submenuItemComp

        PlasmaExtras.MenuItem {
            id: submenuItem

            required property var actionItem
            text: actionItem.text ?? ""
            icon: actionItem.icon ?? ""
            readonly property PlasmaExtras.Menu submenu: PlasmaExtras.Menu {
                visualParent: submenuItem.action
            }
        }
    }

    // Category header jump list: one submenu entry per app + pin/unpin all.
    Component {
        id: catMenuComp

        PlasmaExtras.Menu {
            id: catMenu
            placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
            onStatusChanged: if (status === PlasmaExtras.Menu.Closed) catMenu.destroy()
        }
    }

    Component {
        id: catFavItemComp

        PlasmaExtras.MenuItem {
            id: catFavItem

            required property var apps
            required property bool fav
            text: fav ? i18n("Unpin Category from Start") : i18n("Pin Category to Start")
            icon: fav ? "window-pin" : "pin"
            onClicked: {
                const fm = rootModel.systemFavoritesModel;
                for (const app of apps) {
                    if (!app.fid) {
                        continue;
                    }
                    if (fav) {
                        if (fm.isFavorite(app.fid)) {
                            fm.removeFavorite(app.fid);
                        }
                    } else if (!fm.isFavorite(app.fid)) {
                        fm.addFavorite(app.fid);
                    }
                }
            }
        }
    }

    Component {
        id: catAppsItemComp

        PlasmaExtras.MenuItem {
            id: catAppsItem

            required property var apps
            text: i18np("%1 application", "%1 applications", apps.length)
            icon: "view-list-details"
            readonly property PlasmaExtras.Menu submenu: PlasmaExtras.Menu {
                visualParent: catAppsItem.action
            }
        }
    }

    Component {
        id: catAppItemComp

        PlasmaExtras.MenuItem {
            id: catAppItem

            required property var app
            required property var subModel
            text: app.display
            icon: app.icon
            onClicked: {
                subModel.trigger(app.row, "", null);
                Plasmoid.expanded = false;
            }
        }
    }

    // Kicker role ids (actionlist.h): DisplayRole=0, DecorationRole=1,
    // DescriptionRole=257, FavoriteIdRole=259, ActionListRole=265.
    function openCategoryMenu(rowIdx, visualItem) {
        const sub = menu.subModelFor(rowIdx);
        if (!sub) {
            return;
        }
        const fm = rootModel.systemFavoritesModel;
        const apps = [];
        let allFav = true;
        for (let i = 0; i < sub.count; ++i) {
            const idx = sub.index(i, 0);
            const fid = String(sub.data(idx, 259) ?? "");
            if (fid === "" || !fm.isFavorite(fid)) {
                allFav = false;
            }
            apps.push({
                row: i,
                display: String(sub.data(idx, 0) ?? ""),
                icon: sub.data(idx, 1) ?? "",
                fid: fid
            });
        }
        if (apps.length === 0) {
            allFav = false;
        }
        const m = catMenuComp.createObject(visualItem, { visualParent: visualItem });
        if (!m) {
            return;
        }
        catFavItemComp.createObject(m, { apps: apps, fav: allFav });
        sepComp.createObject(m);
        if (apps.length > 0) {
            const subItem = catAppsItemComp.createObject(m, { apps: apps });
            for (const app of apps) {
                catAppItemComp.createObject(subItem.submenu, { app: app, subModel: sub });
            }
        }
        m.openRelative();
    }

    // Build a menu from Kicker's own action list (same mechanism as the
    // Kicker applet's ActionMenu.qml: MenuItems created as children of the Menu).
    function openJumpMenu(favoriteId, actions, srcModel, srcRow, visualItem) {
        const fid = favoriteId || "";
        const fav = fid !== "" && rootModel.systemFavoritesModel.isFavorite(fid);
        const m = jumpMenuComp.createObject(visualItem, {
            visualParent: visualItem,
            fid: fid,
            fav: fav,
            srcModel: srcModel,
            srcRow: srcRow
        });
        if (!m) {
            return;
        }
        if (fid !== "") {
            favActionComp.createObject(m, { fid: fid, fav: fav });
        }
        const list = actions || [];
        if (list.length > 0) {
            if (fid !== "") {
                sepComp.createObject(m);
            }
            fillActionMenu(m, list, srcModel, srcRow);
        }
        m.openRelative();
    }

    // Actions with subActions (e.g. the activity list for favourites) become
    // submenu entries; same recursion as Kicker's ActionMenu.qml.
    function fillActionMenu(menuObj, actions, srcModel, srcRow) {
        for (const a of actions) {
            if (!a) {
                continue;
            }
            if (a.subActions) {
                const sub = submenuItemComp.createObject(menuObj, { actionItem: a });
                fillActionMenu(sub.submenu, a.subActions, srcModel, srcRow);
            } else if (a.type === "separator") {
                sepComp.createObject(menuObj);
            } else {
                actionItemComp.createObject(menuObj, { actionItem: a, srcModel: srcModel, srcRow: srcRow });
            }
        }
    }

    // Favourites live in systemFavoritesModel; its trigger() launches the app.
    // (The delegate's `model` object only carries roles like display/favoriteId.)
    function launchFavorite(row) {
        rootModel.systemFavoritesModel.trigger(row, "", null);
        Plasmoid.expanded = false;
    }

    function reorderFavorite(from, to) {
        const model = rootModel.systemFavoritesModel;
        if (!model || model.count < 2) {
            return;
        }
        const target = Math.max(0, Math.min(model.count - 1, to));
        if (from === target) {
            return;
        }
        model.moveRow(from, target);
    }

    Rectangle {
        anchors.fill: parent
        color: Kirigami.Theme.backgroundColor
        radius: 8

        // Mica-style surface: soft top highlight fading into the dialog base.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: menu.alpha(Kirigami.Theme.textColor, 0.055) }
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1.0; color: menu.alpha(Kirigami.Theme.textColor, 0.018) }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            // Header: user avatar/name + search (Kickoff-style).
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents.ToolButton {
                    id: avatarButton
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
                    activeFocusOnTab: true

                    Keys.onDownPressed: menu.moveCurrent(1)
                    Keys.onUpPressed: menu.moveCurrent(-1)
                    Keys.onReturnPressed: menu.launchCurrent()
                    Keys.onEnterPressed: menu.launchCurrent()
                    Keys.onEscapePressed: function(event) {
                        if (search.text.length > 0) {
                            search.text = "";
                        } else {
                            Plasmoid.expanded = false;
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
                    id: configureButton
                    visible: Plasmoid.internalAction("configure") ? Plasmoid.internalAction("configure").enabled : true
                    icon.name: "configure"
                    display: QQC.AbstractButton.IconOnly
                    text: i18n("Configure…")
                    QQC.ToolTip.text: text
                    QQC.ToolTip.visible: hovered
                    onClicked: Plasmoid.internalAction("configure").trigger()
                }

                PlasmaComponents.ToolButton {
                    id: pinButton
                    checkable: true
                    checked: cfg.pin === true
                    icon.name: "window-pin"
                    display: QQC.AbstractButton.IconOnly
                    text: i18n("Keep Open")
                    QQC.ToolTip.text: text
                    QQC.ToolTip.visible: hovered
                    onToggled: cfg.pin = checked
                }
            }

            RowLayout {
                visible: !menu.placesMode || menu.searching
                LayoutMirroring.enabled: cfg.paneSwap === true
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Kirigami.Units.smallSpacing

                // Sidebar: All Applications + categories.
                ListView {
                    id: categoryList
                    visible: !menu.placesMode && !menu.searching

                    Layout.preferredWidth: Kirigami.Units.gridUnit * 11
                    Layout.fillHeight: true
                    clip: true
                    model: rootModel
                    currentIndex: menu.selectedCategory
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: catRow

                        required property int index
                        required property var model

                        readonly property bool separator: String(catRow.model.display ?? "") === ""

                        width: categoryList.width
                        height: separator ? Kirigami.Units.smallSpacing : Kirigami.Units.gridUnit * 1.8

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            color: catRow.ListView.isCurrentItem ? Kirigami.Theme.highlightColor
                                : (catHover.containsMouse ? menu.alpha(Kirigami.Theme.textColor, 0.09) : "transparent")
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Kirigami.Units.smallSpacing
                            anchors.rightMargin: Kirigami.Units.smallSpacing
                            spacing: Kirigami.Units.smallSpacing
                            visible: !catRow.separator

                            Kirigami.Icon {
                                source: catRow.model.decoration ?? ""
                                fallback: "applications-other"
                                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            }

                            QQC.Label {
                                Layout.fillWidth: true
                                text: catRow.model.display ?? ""
                                elide: Text.ElideRight
                                color: catRow.ListView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                            }
                        }

                        MouseArea {
                            id: catHover
                            anchors.fill: parent
                            enabled: !catRow.separator
                            hoverEnabled: true
                            onClicked: menu.selectCategory(catRow.index)
                            onContainsMouseChanged: if (containsMouse && !catRow.separator) {
                                categoryList.currentIndex = catRow.index;
                                if (cfg.switchCategoryOnHover === true) {
                                    menu.selectCategory(catRow.index);
                                }
                            }
                        }
                    }
                }

                // Subtle Fluent separator between sidebar and content
                Rectangle {
                    visible: !menu.placesMode && !menu.searching
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.topMargin: 4
                    Layout.bottomMargin: 4
                    color: Kirigami.Theme.textColor
                    opacity: 0.08
                }

                // Middle: category apps / search results.
                ColumnLayout {
                    visible: !menu.placesMode || menu.searching
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 20
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing
                        visible: menu.inCategory || menu.path.length > 1

                        PlasmaComponents.ToolButton {
                            icon.name: "go-previous"
                            display: QQC.AbstractButton.IconOnly
                            text: i18n("Back")
                            QQC.ToolTip.text: menu.path.length > 1 ? i18n("Up one level") : i18n("Back to All Applications")
                            QQC.ToolTip.visible: hovered
                            onClicked: menu.goBack()
                        }

                        QQC.Label {
                            Layout.fillWidth: true
                            text: menu.currentLabel
                            font.bold: true
                            elide: Text.ElideRight
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: appList

                            visible: !menu.appsGrid
                            anchors.fill: parent
                            anchors.rightMargin: !menu.searching ? Kirigami.Units.gridUnit * 1.5 : 0
                            clip: true
                            model: menu.searching ? menu.searchMatches : menu.listModel
                            currentIndex: count > 0 ? 0 : -1
                            boundsBehavior: Flickable.StopAtBounds

                            // Section headers: search results grouped by runner
                            // (Applications / System Settings / …) via the
                            // matches model's group role; unsorted browsing
                            // shows Kicker's alphabetical group letters.
                            section.property: (menu.searching || cfg.alphaSort === false) ? "group" : ""
                            section.criteria: ViewSection.FullString
                            section.delegate: SectionHeader {}

                            QQC.ScrollBar.vertical: QQC.ScrollBar {
                                policy: QQC.ScrollBar.AsNeeded
                            }

                            delegate: Item {
                                id: row

                                required property int index
                                required property var model

                                property bool dragging: false
                                property bool dragMoved: false
                                property bool suppressClick: false
                                property real dragStartX: 0
                                property real dragStartY: 0

                                readonly property int srcRow: menu.searching ? index : menu.sourceRowFor(appList, index)
                                readonly property bool isCategory: menu.searching ? false : menu.subModelFor(srcRow) !== null

                                width: appList.width
                                height: Kirigami.Units.gridUnit * (menu.compact ? 1.5 : 2)
                                opacity: row.dragging ? 0.6 : 1

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 6
                                    color: row.ListView.isCurrentItem ? Kirigami.Theme.highlightColor : "transparent"
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Kirigami.Units.smallSpacing
                                    anchors.rightMargin: Kirigami.Units.smallSpacing
                                    spacing: Kirigami.Units.smallSpacing

                                    Kirigami.Icon {
                                        source: row.model.decoration ?? ""
                                        fallback: "application-x-executable"
                                        Layout.preferredWidth: menu.compact ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
                                        Layout.preferredHeight: menu.compact ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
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
                                            visible: !row.isCategory && !menu.compact && text.length > 0
                                            text: row.model.description ?? ""
                                            elide: Text.ElideRight
                                            opacity: 0.7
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
                                                menu.dragFavoriteId = fid;
                                            }
                                        }
                                    }
                                    onReleased: function(mouse) {
                                        if (row.dragMoved) {
                                            row.dragging = false;
                                            row.suppressClick = true;
                                            menu.dropOnPinned(row, mouse.x, mouse.y);
                                        }
                                    }
                                    onClicked: function(mouse) {
                                        if (mouse.button === Qt.RightButton) {
                                            if (row.isCategory) {
                                                menu.openCategoryMenu(row.srcRow, row);
                                            } else if (menu.searching) {
                                                menu.openJumpMenu(row.model.favoriteId ?? "", row.model.actionList ?? [], menu.searchMatches, row.srcRow, row);
                                            } else {
                                                menu.openJumpMenu(row.model.favoriteId ?? "", row.model.actionList, menu.listModel, row.srcRow, row);
                                            }
                                            return;
                                        }
                                        if (row.suppressClick) {
                                            row.suppressClick = false;
                                            return;
                                        }
                                        appList.currentIndex = row.index;
                                        if (row.isCategory) {
                                            menu.enterSubcategory(row.srcRow);
                                        } else {
                                            menu.launch(row.srcRow);
                                        }
                                    }
                                    onContainsMouseChanged: if (containsMouse) {
                                        appList.currentIndex = row.index;
                                    }
                                }
                            }
                        }

                        GridView {
                            id: appGrid

                            visible: menu.appsGrid
                            anchors.fill: parent
                            anchors.rightMargin: !menu.searching ? Kirigami.Units.gridUnit * 1.5 : 0
                            clip: true
                            model: menu.searching ? menu.searchMatches : menu.listModel
                            cellWidth: Kirigami.Units.gridUnit * 8
                            cellHeight: cellWidth
                            currentIndex: count > 0 ? 0 : -1
                            boundsBehavior: Flickable.StopAtBounds

                            QQC.ScrollBar.vertical: QQC.ScrollBar {
                                policy: QQC.ScrollBar.AsNeeded
                            }

                            delegate: Item {
                                id: grow

                                required property int index
                                required property var model

                                property bool dragging: false
                                property bool dragMoved: false
                                property bool suppressClick: false
                                property real dragStartX: 0
                                property real dragStartY: 0

                                readonly property int srcRow: menu.searching ? index : menu.sourceRowFor(appGrid, index)
                                readonly property bool isCategory: menu.searching ? false : menu.subModelFor(srcRow) !== null

                                width: appGrid.cellWidth
                                height: appGrid.cellHeight
                                opacity: grow.dragging ? 0.6 : 1

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: Kirigami.Units.smallSpacing / 2
                                    radius: 6
                                    color: grow.ListView.isCurrentItem ? Kirigami.Theme.highlightColor : "transparent"
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Kirigami.Units.smallSpacing
                                    spacing: Kirigami.Units.smallSpacing / 2

                                    Kirigami.Icon {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                        source: grow.model.decoration ?? ""
                                        fallback: "application-x-executable"
                                    }

                                    QQC.Label {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: grow.model.display ?? ""
                                        elide: Text.ElideRight
                                        maximumLineCount: 2
                                        wrapMode: Text.Wrap
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                        color: grow.ListView.isCurrentItem ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                                    }
                                }

                                MouseArea {
                                    id: ghover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    QQC.ToolTip.text: grow.model.display ?? ""
                                    QQC.ToolTip.visible: ghover.containsMouse && !grow.dragging
                                    onPressed: function(mouse) {
                                        if (mouse.button === Qt.LeftButton) {
                                            grow.dragging = false;
                                            grow.dragMoved = false;
                                            grow.suppressClick = false;
                                            grow.dragStartX = mouse.x;
                                            grow.dragStartY = mouse.y;
                                        }
                                    }
                                    onPositionChanged: function(mouse) {
                                        if (pressed && !grow.isCategory && !grow.dragMoved
                                            && (Math.abs(mouse.x - grow.dragStartX) + Math.abs(mouse.y - grow.dragStartY)) > 12) {
                                            const fid = String(grow.model.favoriteId ?? "");
                                            if (fid !== "") {
                                                grow.dragMoved = true;
                                                grow.dragging = true;
                                                menu.dragFavoriteId = fid;
                                            }
                                        }
                                    }
                                    onReleased: function(mouse) {
                                        if (grow.dragMoved) {
                                            grow.dragging = false;
                                            grow.suppressClick = true;
                                            menu.dropOnPinned(grow, mouse.x, mouse.y);
                                        }
                                    }
                                    onClicked: function(mouse) {
                                        if (mouse.button === Qt.RightButton) {
                                            if (grow.isCategory) {
                                                menu.openCategoryMenu(grow.srcRow, grow);
                                            } else if (menu.searching) {
                                                menu.openJumpMenu(grow.model.favoriteId ?? "", grow.model.actionList ?? [], menu.searchMatches, grow.srcRow, grow);
                                            } else {
                                                menu.openJumpMenu(grow.model.favoriteId ?? "", grow.model.actionList, menu.listModel, grow.srcRow, grow);
                                            }
                                            return;
                                        }
                                        if (grow.suppressClick) {
                                            grow.suppressClick = false;
                                            return;
                                        }
                                        appGrid.currentIndex = grow.index;
                                        if (grow.isCategory) {
                                            menu.enterSubcategory(grow.srcRow);
                                        } else {
                                            menu.launch(grow.srcRow);
                                        }
                                    }
                                    onContainsMouseChanged: if (containsMouse) {
                                        appGrid.currentIndex = grow.index;
                                    }
                                }
                            }
                        }

                        JumpBar {
                            visible: !menu.searching
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            onJump: function(letter) {
                                menu.jumpToLetter(letter);
                            }
                        }

                        QQC.Label {
                            anchors.centerIn: parent
                            visible: (menu.appsGrid ? appGrid.count : appList.count) === 0
                            text: menu.searching
                                ? (runnerModel.querying ? i18n("Searching…") : i18n("No results"))
                                : i18n("No applications found")
                            opacity: 0.7
                        }
                    }
                }

                // Right: the pinned tiles, from Plasma's own launcher favourites.
                ColumnLayout {
                    id: pinnedColumn

                    visible: !menu.placesMode && !menu.searching
                    implicitWidth: Kirigami.Units.gridUnit * 15
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 15
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing

                    QQC.Label {
                        text: i18n("Pinned")
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: Font.Medium
                        opacity: 0.78
                    }

                    ListView {
                        id: favList

                        visible: menu.favList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: rootModel.systemFavoritesModel
                        boundsBehavior: Flickable.StopAtBounds

                        section.property: "display"
                        section.criteria: ViewSection.FirstCharacter
                        section.delegate: SectionHeader {}

                        QQC.ScrollBar.vertical: QQC.ScrollBar {
                            policy: QQC.ScrollBar.AsNeeded
                        }

                        delegate: PinnedRow {
                            compact: menu.compact
                            launchHandler: function(index) {
                                menu.launchFavorite(index);
                            }
                            contextMenuHandler: function(favoriteId, actions, item) {
                                menu.openJumpMenu(favoriteId, actions, rootModel.systemFavoritesModel, index, item);
                            }
                            reorderHandler: function(fromIndex, toIndex) {
                                menu.reorderFavorite(fromIndex, toIndex);
                            }
                        }
                    }

                    GridView {
                        id: tileGrid
                        visible: !menu.favList

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: width / 3
                        cellHeight: cellWidth
                        model: rootModel.systemFavoritesModel
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Tile {
                            width: tileGrid.cellWidth
                            height: tileGrid.cellHeight
                            contextMenuHandler: function(favoriteId, item) {
                                menu.openJumpMenu(favoriteId, [], null, -1, item);
                            }
                            reorderHandler: function(from, to) {
                                menu.reorderFavorite(from, to);
                            }
                            launchHandler: function(index) {
                                menu.launchFavorite(index);
                            }
                        }
                    }
                }
            }

                // Places tab: Computer / History / Frequently Used (Kickoff models).
                RowLayout {
                    id: placesColumn
                    visible: menu.placesMode && !menu.searching
                    LayoutMirroring.enabled: cfg.paneSwap === true
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: placesList
                            anchors.fill: parent
                            clip: true
                            model: menu.placesModel
                            currentIndex: count > 0 ? 0 : -1
                            boundsBehavior: Flickable.StopAtBounds

                            QQC.ScrollBar.vertical: QQC.ScrollBar {
                                policy: QQC.ScrollBar.AsNeeded
                            }

                            delegate: Item {
                                id: prow

                                required property int index
                                required property var model

                                width: placesList.width
                                height: Kirigami.Units.gridUnit * (menu.compact ? 1.5 : 2)

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 6
                                    color: prow.ListView.isCurrentItem ? Kirigami.Theme.highlightColor : "transparent"
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Kirigami.Units.smallSpacing
                                    anchors.rightMargin: Kirigami.Units.smallSpacing
                                    spacing: Kirigami.Units.smallSpacing

                                    Kirigami.Icon {
                                        source: prow.model.decoration ?? ""
                                        fallback: "folder"
                                        Layout.preferredWidth: menu.compact ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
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
                                            visible: !menu.compact && text.length > 0
                                            text: prow.model.description ?? ""
                                            elide: Text.ElideRight
                                            opacity: 0.7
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
                                            menu.openJumpMenu(prow.model.favoriteId ?? "", prow.model.actionList ?? [], menu.placesModel, prow.index, prow);
                                            return;
                                        }
                                        placesList.currentIndex = prow.index;
                                        if (menu.placesModel.trigger(prow.index, "", null)) {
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


            // Footer: session actions (Lock / Suspend / Log Out / Restart / Shut Down).
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                QQC.TabBar {
                    id: modeTabs
                    currentIndex: menu.placesMode ? 1 : 0
                    QQC.TabButton { text: i18n("Applications"); onClicked: menu.placesMode = false }
                    QQC.TabButton { text: i18n("Places"); onClicked: menu.placesMode = true }
                }

                QQC.TabBar {
                    visible: menu.placesMode
                    currentIndex: menu.placesSection
                    QQC.TabButton { text: i18n("Computer"); onClicked: menu.showPlaces(0) }
                    QQC.TabButton { text: i18n("History"); onClicked: menu.showPlaces(1) }
                    QQC.TabButton { text: i18n("Frequently Used"); onClicked: menu.showPlaces(2) }
                }

                QQC.Label {
                    Layout.fillWidth: true
                    text: menu.placesMode && !menu.searching
                        ? i18np("%1 item", "%1 items", placesList.count)
                        : i18np("%1 application", "%1 applications", appList.count)
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    font.weight: Font.Medium
                    opacity: 0.7
                    elide: Text.ElideRight
                }

                PlasmaComponents.ToolButton {
                    visible: session.canLock
                    icon.name: "system-lock-screen"
                    display: QQC.AbstractButton.IconOnly
                    text: i18n("Lock")
                    QQC.ToolTip.text: i18n("Lock Screen")
                    QQC.ToolTip.visible: hovered
                    onClicked: session.lock()
                }
                PlasmaComponents.ToolButton {
                    visible: session.canSuspend
                    icon.name: "system-suspend"
                    display: QQC.AbstractButton.IconOnly
                    text: i18n("Suspend")
                    QQC.ToolTip.text: i18n("Suspend")
                    QQC.ToolTip.visible: hovered
                    onClicked: session.suspend()
                }
                PlasmaComponents.ToolButton {
                    visible: session.canLogout
                    icon.name: "system-log-out"
                    display: QQC.AbstractButton.IconOnly
                    text: i18n("Log Out")
                    QQC.ToolTip.text: i18n("Log Out")
                    QQC.ToolTip.visible: hovered
                    onClicked: session.requestLogout()
                }
                PlasmaComponents.ToolButton {
                    visible: session.canReboot
                    icon.name: "system-reboot"
                    display: QQC.AbstractButton.IconOnly
                    text: i18n("Restart")
                    QQC.ToolTip.text: i18n("Restart")
                    QQC.ToolTip.visible: hovered
                    onClicked: session.requestReboot()
                }
                PlasmaComponents.ToolButton {
                    visible: session.canShutdown
                    icon.name: "system-shutdown"
                    display: QQC.AbstractButton.IconOnly
                    text: i18n("Shut Down")
                    QQC.ToolTip.text: i18n("Shut Down")
                    QQC.ToolTip.visible: hovered
                    onClicked: session.requestShutdown()
                }
            }
        }
    }
}
