#!/bin/sh
set -e
cd "$(dirname "$0")/.."

# Kicker models must receive the PlasmoidItem root (crash regression guard).
grep -q 'appletInterface: root' contents/ui/main.qml

qmllint contents/ui/*.qml
# Arch ships a Qt5 qmltestrunner early on PATH; prefer the Qt6 binary.
QMLTESTRUNNER=/usr/lib/qt6/bin/qmltestrunner
[ -x "$QMLTESTRUNNER" ] || QMLTESTRUNNER=$(command -v qmltestrunner)
QT_QPA_PLATFORM=offscreen "$QMLTESTRUNNER" -input tests
sh build.sh
unzip -t releases/*.plasmoid >/dev/null
echo "plasma-start-menu: OK"
