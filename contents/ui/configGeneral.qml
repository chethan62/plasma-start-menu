import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property alias cfg_favoritesDisplay: favoritesDisplay.currentIndex
    property alias cfg_applicationsDisplay: applicationsDisplay.currentIndex
    property alias cfg_alphaSort: alphaSort.checked
    property alias cfg_compactMode: compactMode.checked
    property alias cfg_paneSwap: paneSwap.checked
    property alias cfg_switchCategoryOnHover: switchCategoryOnHover.checked
    property alias cfg_showPinned: showPinned.checked
    property alias cfg_showSidebar: showSidebar.checked

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: favoritesDisplay
            Kirigami.FormData.label: i18n("Favorites:")
            model: [i18n("Grid"), i18n("List")]
        }
        QQC2.ComboBox {
            id: applicationsDisplay
            Kirigami.FormData.label: i18n("Applications:")
            model: [i18n("Grid"), i18n("List")]
        }
        QQC2.CheckBox {
            id: alphaSort
            text: i18n("Sort alphabetically")
        }
        QQC2.CheckBox {
            id: compactMode
            text: i18n("Compact list")
        }
        QQC2.CheckBox {
            id: paneSwap
            text: i18n("Sidebar on the right")
        }
        QQC2.CheckBox {
            id: switchCategoryOnHover
            text: i18n("Switch category on hover")
        }
        QQC2.CheckBox {
            id: showPinned
            text: i18n("Show pinned panel")
        }
        QQC2.CheckBox {
            id: showSidebar
            text: i18n("Show category sidebar")
        }
    }
}
