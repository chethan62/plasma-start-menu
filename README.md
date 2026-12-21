# Start Menu

![Start Menu](docs/start-menu.png)

Windows 10-style application launcher for KDE Plasma 6 (the CachyOS-logo button),
with the full feature set of Plasma's Kickoff launcher.

- **Header**: user avatar + full name (click opens KDE User Settings), the
  focused-on-open search box, a **Configure** button (opens the settings page)
  and a **Keep Open** pin button (keeps the menu open when it loses focus).
- **Search**: powered by KRunner (`Kicker.RunnerModel`, merged results) —
  searches installed apps, System Settings modules, files and every other
  enabled runner, not just the open category; results are grouped by runner
  (Applications, System Settings, …) with section headers. Clear button (×)
  and Esc clears the query first, then closes. ↑/↓/Enter/Home/End keyboard
  control; list resets to the top on category changes; tooltips show full
  app names/descriptions on truncated rows.
- **Applications tab**: sidebar with All Applications + categories and
  multi-level drill-down (e.g. Education › Mathematics); flat A-Z app list with
  icons, descriptions and a scrollbar.
- **Places tab**: Computer (locations, drives, bookmarks, KRunner/System
  Settings entries), History (recently used apps/docs) and Frequently Used —
  same models as Kickoff's Places page; clicking opens the place/app.
- **Pinned tiles**: click = launch, drag = reorder (grid **and** list mode),
  right-click = unpin — grid or compact list; list mode groups by the first
  letter (A/B/C headers). With *Sort alphabetically* off, the Applications
  list shows Kicker's A/B/C… section headers too. **Drag an app row or tile
  from the Applications list onto the Pinned column to pin it.**
- **A–Z jump index**: vertical A–Z strip on the right edge of the Applications
  list/grid (hidden while searching) — click a letter to scroll to that group.
- **Settings** (gear in the header, `contents/ui/configGeneral.qml`):
  Favorites display (Grid / List), Applications display (Grid / List), sort
  alphabetically, compact list, sidebar on the right (pane swap), switch
  category on hover, show pinned panel, show category sidebar — same
  per-page display options as Kickoff plus Windows 11-style section toggles.
- **Jump lists**: right-click an app for Pin/Unpin to Start plus Kicker's action
  list (Open New Window, Show in File Manager, Add to Desktop/Panel, recent
  documents, activity submenus, …). Right-click a subcategory to pin/unpin all
  its apps or pick one from its "N applications" submenu.
- **Footer**: app count + Lock / Suspend / Log Out / Restart / Shut Down
  (`org.kde.plasma.private.sessions`; each button hides when unsupported).
- **Win11-style polish**: Mica-like gradient surface, 8 px rounded tiles with
  hover lighten / press-scale / border states, medium-weight app names and
  section labels, subtle sidebar divider. All state changes are instant (no
  animations).
- Refreshes the app index and the pinned list every time the menu opens, so
  apps installed or pinned while the menu was closed appear immediately.
- Uses Plasma's own models (`org.kde.plasma.private.kicker` RootModel with
  `flat: false`), so there is no app database to maintain.

## Structure

- `contents/ui/main.qml` — `PlasmoidItem` shell (compact button + popup).
- `contents/ui/Menu.qml` — popup layout, models, actions and list glue.
- `contents/ui/HeaderBar.qml` — avatar/user name, search field, clear/configure/pin buttons.
- `contents/ui/PlacesPane.qml` — Places tab: Computer/History/Frequently Used sub-tabs + list.
- `contents/ui/AppRow.qml` — Applications-list row (category/app, search, drag-to-pin).
- `contents/ui/AppTile.qml` — Applications-grid cell (category/app, search, drag-to-pin).
- `contents/ui/PinnedRow.qml` — Pinned-list row (launch / context / drag-reorder).
- `contents/ui/Tile.qml` — Pinned-grid tile (drag-reorder / unpin / launch).
- `contents/ui/JumpBar.qml` — A–Z letter index.
- `contents/ui/SectionHeader.qml` — shared list section header.
- `contents/ui/launcherLogic.js` — pure helpers (first letter, A–Z jump, reorder target, drop hit-test).
- `contents/ui/configGeneral.qml` — settings page.
- `tests/tst_launcherLogic.qml`, `scripts/test.sh`, `.github/workflows/ci.yml` — QML tests, lint/package, CI.

## Install / build

From a fresh clone:

```sh
git clone https://github.com/chethan62/plasma-start-menu.git
cd plasma-start-menu
sh install.sh           # installs the widget, or upgrades if already installed
```

Or drive `kpackagetool6` directly:

```sh
sh install.sh                                                                          # install or upgrade from this checkout
kpackagetool6 -t Plasma/Applet -i releases/io.github.chethan62.PlasmaStartMenu.plasmoid # install from a package
kpackagetool6 -t Plasma/Applet -u releases/io.github.chethan62.PlasmaStartMenu.plasmoid # upgrade installed
kpackagetool6 -t Plasma/Applet -r io.github.chethan62.PlasmaStartMenu                   # uninstall
sh build.sh                                                                            # rebuild releases/*.plasmoid
```

Then right-click the panel > Add Widgets > **Start Menu** (or replace Kickoff).
If the panel does not pick up an install/upgrade: `systemctl --user restart plasma-plasmashell`.

### Uninstall

Remove the widget from the panel first (right-click it > **Remove**), then:

```sh
kpackagetool6 -t Plasma/Applet -r io.github.chethan62.PlasmaStartMenu
systemctl --user restart plasma-plasmashell   # only if a stale entry remains in the panel
```

The source checkout and `releases/*.plasmoid` stay untouched; reinstall anytime with
`sh install.sh` or `kpackagetool6 -t Plasma/Applet -i releases/io.github.chethan62.PlasmaStartMenu.plasmoid`.

Requires Plasma 6 (`org.kde.plasma.private.kicker`, `org.kde.plasma.private.sessions`,
`org.kde.kitemmodels`, `org.kde.kirigami`, `org.kde.coreaddons`, `org.kde.kcmutils`).

License: MIT (see LICENSE).

## Keyboard & accessibility

- Delegates expose `Accessible` roles/names/descriptions; tab-focusable views and buttons
  carry visible focus rings.
- Start Menu: search + `↑/↓/Enter/Esc`; `Tab` to the category list, app list/grid, pinned
  list/grid or Places list; `Enter` launches, `Menu` key opens the jump/unpin menu, `Esc`
  goes back/closes.
- Win11 Quick Settings: `Tab` through tiles → sliders → tray icons → footer; `Space`/`Enter`
  toggles, slider arrow keys adjust value, `Esc` closes.
- Magic Dock: `Left`/`Right` move the dock selection, `Enter`/`Space` launch/activate/minimize,
  `Menu` key opens the window menu.

## Testing and CI

```sh
sh scripts/test.sh     # start-menu: PlasmoidItem contract check, qmllint, qmltestrunner, package
sh scripts/check.sh    # dock / quick-settings: qmllint, build, package check
```

`.github/workflows/ci.yml` runs the same checks on push/PR. Manual Plasma smoke tests still
matter (synthetic input cannot fully replace a real session).

## Requirements and troubleshooting

- Plasma 6 / Kirigami (tested on Plasma 6.6, CachyOS).
- After installing/upgrading: `systemctl --user restart plasma-plasmashell`.
- QML warnings: `QT_LOGGING_RULES="qml.debug=true" journalctl --user -f -u plasma-plasmashell`.
- Kicker crash guard: models must receive the `PlasmoidItem` root (`appletInterface: root`).

## Translations

All user-visible strings use `i18n()`/`i18np()`. Regenerate the template with
`sh scripts/extract-i18n.sh` (`po/template.pot`).
