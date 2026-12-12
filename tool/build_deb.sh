#!/usr/bin/env bash
set -euo pipefail

SKIP_BUILD=0

usage() {
  cat <<'EOF'
Usage: ./tool/build_deb.sh [--skip-build]

Builds the Linux release bundle (unless --skip-build is passed) and packages it
into build/deb/desks_<version>_amd64.deb + .sha256 using version from
pubspec.yaml and dynamic GLIBC minimum computed from the compiled ELF binaries.
EOF
}

while (($# > 0)); do
  case "$1" in
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

for cmd in dpkg-deb readelf sha256sum; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Required command not found: $cmd" >&2
    exit 1
  fi
done

VERSION="$(
  sed -nE 's/^version:[[:space:]]*([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' pubspec.yaml \
    | head -n 1
)"
if [[ -z "$VERSION" ]]; then
  echo "Could not parse semantic version from pubspec.yaml" >&2
  exit 1
fi

if [[ "$SKIP_BUILD" -eq 0 ]]; then
  if ! command -v flutter >/dev/null 2>&1; then
    echo "flutter binary not found in PATH" >&2
    exit 1
  fi
  flutter build linux --release --dart-define="DESKS_APP_VERSION=${VERSION}"
fi

BUNDLE="build/linux/x64/release/bundle"
if [[ ! -x "$BUNDLE/desks" ]]; then
  echo "Release executable not found: $BUNDLE/desks" >&2
  exit 1
fi
if [[ ! -f "$BUNDLE/lib/libsqlite3.so" ]]; then
  echo "Bundled SQLite library not found: $BUNDLE/lib/libsqlite3.so" >&2
  exit 1
fi

MAX_GLIBC="$(
  readelf -V "$BUNDLE/desks" "$BUNDLE/lib"/*.so 2>/dev/null \
    | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' \
    | sed 's/^GLIBC_//' \
    | sort -V \
    | tail -n 1
)"
if [[ -z "$MAX_GLIBC" ]]; then
  echo "Could not determine required GLIBC version from ELF binaries" >&2
  exit 1
fi

PKG="build/deb/desks_${VERSION}_amd64"
DEB_FILE="${PKG}.deb"
SHA_FILE="${DEB_FILE}.sha256"
MAINTAINER="${DEB_MAINTAINER:-Alexander Rozhikhin <rozhihin@gmail.com>}"

rm -rf "$PKG" "$DEB_FILE" "$SHA_FILE"
mkdir -p \
  "$PKG/DEBIAN" \
  "$PKG/opt/desks" \
  "$PKG/usr/bin" \
  "$PKG/usr/share/applications" \
  "$PKG/usr/share/icons/hicolor/scalable/apps" \
  "$PKG/usr/share/icons/hicolor/256x256/apps"

cp -a "$BUNDLE/." "$PKG/opt/desks/"
ln -s /opt/desks/desks "$PKG/usr/bin/desks"
cp linux/packaging/icons/ru.itwk.desks.svg \
  "$PKG/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg"
cp linux/packaging/icons/ru.itwk.desks.png \
  "$PKG/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png"

INSTALLED_SIZE="$(du -sk --exclude="$PKG/DEBIAN" "$PKG" | awk '{print $1}')"

cat > "$PKG/DEBIAN/control" <<EOF
Package: desks
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: amd64
Installed-Size: ${INSTALLED_SIZE}
Depends: libc6 (>= ${MAX_GLIBC}), libgtk-3-0t64 | libgtk-3-0, libsecret-1-0
Recommends: gnome-keyring
Maintainer: ${MAINTAINER}
Description: Desks — локальный офлайн-канбан
 Локальное десктопное приложение-канбан для Ubuntu Desktop
 с базой SQLite и хранением сессии в GNOME Keyring.
EOF

cat > "$PKG/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
  fi
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
  fi
fi
EOF

cat > "$PKG/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "remove" ] || [ "$1" = "purge" ] || [ "$1" = "upgrade" ]; then
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
  fi
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
  fi
fi
EOF

cat > "$PKG/usr/share/applications/ru.itwk.desks.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Доски
Comment=Локальный офлайн-канбан (Desks)
Exec=/usr/bin/desks
Icon=ru.itwk.desks
Terminal=false
Categories=Office;ProjectManagement;Utility;
StartupWMClass=ru.itwk.desks
EOF

find "$PKG" -type d -exec chmod 0755 {} +
chmod 0755 \
  "$PKG/opt/desks/desks" \
  "$PKG/DEBIAN/postinst" \
  "$PKG/DEBIAN/postrm"
chmod 0644 \
  "$PKG/DEBIAN/control" \
  "$PKG/usr/share/applications/ru.itwk.desks.desktop" \
  "$PKG/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg" \
  "$PKG/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png"

dpkg-deb --root-owner-group --build "$PKG"
(cd build/deb && sha256sum "desks_${VERSION}_amd64.deb" > "desks_${VERSION}_amd64.deb.sha256")

if command -v lintian >/dev/null 2>&1; then
  lintian --no-tag-display-limit "$DEB_FILE" || echo "lintian reported warnings (non-fatal for /opt Flutter bundle)"
fi

echo "Built $DEB_FILE (libc6 >= $MAX_GLIBC)"
