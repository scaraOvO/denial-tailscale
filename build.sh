#!/bin/sh
set -eu
cd "$(dirname "$0")"
python3 render.py
name=io.github.scaraOvO.DenTail
mkdir -p build
d=$(mktemp -d build/pkg.XXXXXXXX)
chmod 755 "$d"
mkdir -p "$d/DEBIAN" "$d/usr/bin" "$d/usr/lib/dentail/icons" "$d/usr/share/applications" "$d/usr/share/icons/hicolor/256x256/apps" "$d/usr/share/doc/dentail"
cp main.py core.py Main.qml dentail.png "$d/usr/lib/dentail/"
cp icons/*.png "$d/usr/lib/dentail/icons/"
cp icons/LICENSE "$d/usr/share/doc/dentail/Lucide-LICENSE"
cp LICENSE "$d/usr/share/doc/dentail/copyright"
mkdir -p "$d/usr/share/dentail"
cp -r plugin "$d/usr/share/dentail/"
cp packaging/*.desktop "$d/usr/share/applications/"
cp dentail.png "$d/usr/share/icons/hicolor/256x256/apps/$name.png"
printf '%s\n' '#!/bin/sh' 'exec /usr/bin/python3 /usr/lib/dentail/main.py' > "$d/usr/bin/dentail"
chmod 755 "$d/usr/bin/dentail"
cat > "$d/DEBIAN/control" <<'END'
Package: dentail
Version: 1.1.0-1
Architecture: all
Maintainer: scaraOvO <142085006+scaraOvO@users.noreply.github.com>
Depends: tailscale, pkexec, python3 (>= 3.10), python3-pyside6.qtquick, python3-pyside6.qtqml, qt6-wayland, qml6-module-qtquick, qml6-module-qtquick-controls, qml6-module-qtquick-dialogs, qml6-module-qtquick-layouts, qml6-module-qtquick-templates, qml6-module-qtquick-window, qml6-module-qtqml-workerscript, qml6-module-qt-labs-folderlistmodel
Description: Unofficial adaptive Tailscale GUI for Denial and Linux
END
dpkg-deb --root-owner-group --build "$d" dentail_1.1.0-1_all.deb
