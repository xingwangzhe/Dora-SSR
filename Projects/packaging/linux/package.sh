#!/usr/bin/env bash
# Build both native packages from xmake's staged AppDir. Never alter the AppImage.
set -euo pipefail
export LC_ALL=C
dir=$(dirname "$(realpath "$0")")
fail() { echo "package.sh: $*" >&2; exit 1; }
[[ $# == 4 || $# == 5 ]] || fail "usage: $0 AppDir vX.Y.Z x86_64|aarch64 output-dir [repository]"
appdir=$(realpath "$1")
version=$2
arch=$3
out=$4
repo=${5-IppClub/Dora-SSR}
[[ $version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "invalid release version: $version"
case "$repo" in
  IppClub/Dora-SSR|xingwangzhe/Dora-SSR) ;;
  *) fail "untrusted update repository: $repo" ;;
esac
case "$arch" in
  x86_64) deb_arch=amd64; machine='Advanced Micro Devices X86-64' ;;
  aarch64) deb_arch=arm64; machine='AArch64' ;;
  *) fail "unsupported release architecture: $arch" ;;
esac
assets=usr/share/dora-ssr/Assets
marker=$assets/DoraInstallation.json
[[ -x $appdir/AppRun && -x $appdir/usr/bin/dora-ssr ]] || fail "missing launcher or engine"
[[ ! -e $appdir/$marker && ! -L $appdir/$marker ]] || fail "AppDir already contains a package marker"
[[ -s $appdir/$assets/www/index.html || -s $appdir/$assets/www/index.html.gz ]] || fail "missing Web IDE"
[[ -s $appdir/$assets/GodotRuntimeNotices/manifest.json ]] || fail "missing Godot runtime manifest"
for elf in usr/bin/dora-ssr "$assets/libdora_godot.so"; do
  readelf -h "$appdir/$elf" | grep -F " $machine" >/dev/null || fail "invalid $arch binary: $elf"
done

umask 022
work=$(mktemp -d -t dora-packaging.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
root=$work/payload
app=$root/opt/dora-ssr
mkdir -p "$app/usr" "$root/usr/bin"
cp -a "$appdir/usr/bin" "$appdir/usr/share" "$app/usr/"
chmod -R a+rX,go-w "$app/usr"
install -m755 "$dir/AppRun" "$app/AppRun"
ln -s ../../opt/dora-ssr/AppRun "$root/usr/bin/dora-ssr"
install -Dm644 "$appdir/dora-ssr.desktop" "$root/usr/share/applications/dora-ssr.desktop"
install -Dm644 "$appdir/dora-ssr.png" "$root/usr/share/icons/hicolor/512x512/apps/dora-ssr.png"
install -Dm644 -t "$root/usr/share/doc/dora-ssr" "$dir"/../../../{LICENSE.txt,LICENSES.3rdparty.md,NOTICE.txt}

write_marker() {
  printf '{"format":"%s","arch":"%s","repository":"%s"}\n' "$1" "$arch" "$repo" > "$app/$marker"
}

base=dora-ssr-$version-linux-$arch
write_marker deb
mkdir "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<CONTROL
Package: dora-ssr
Version: ${version#v}-1
Architecture: $deb_arch
Section: devel
Priority: optional
Maintainer: Dora SSR maintainers <noreply@github.com>
Homepage: https://github.com/$repo
Depends: libc6 (>= 2.35), libgcc-s1, libstdc++6 (>= 12), libegl1, libgl1, libgles2, libdbus-1-3, libx11-6, xdg-utils
Description: Dora SSR game engine and development environment
 Linux desktop client including the Web IDE and Godot runtime.
CONTROL
dpkg-deb --root-owner-group -Zgzip -z5 --build "$root" "$work/$base.deb"
rm "$root/DEBIAN/control"
rmdir "$root/DEBIAN"
write_marker rpm
rpmbuild -bb --define "_dbpath $work/rpmdb" --define '_binary_payload w5.gzdio' --target "$arch" --define "_topdir $work" --define "dora_version ${version#v}" \
  --define "dora_repository $repo" "$dir/dora-ssr.spec"
mv "$work/RPMS/$arch/dora-ssr-${version#v}-1.$arch.rpm" "$work/$base.rpm"

# Verify the files a user receives, including launcher arguments and update identity.
[[ $(dpkg-deb -f "$work/$base.deb" Package) == dora-ssr ]]
[[ $(dpkg-deb -f "$work/$base.deb" Version) == "${version#v}-1" ]]
[[ $(dpkg-deb -f "$work/$base.deb" Architecture) == "$deb_arch" ]]
[[ $(rpm --dbpath "$work/rpmdb" -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}' "$work/$base.rpm") == "dora-ssr-${version#v}-1.$arch" ]]
rpmkeys --dbpath "$work/rpmdb" --nosignature --checksig "$work/$base.rpm"
mkdir "$work/rpm"
(rpm2cpio "$work/$base.rpm" | (cd "$work/rpm" && cpio -idm --quiet --no-absolute-filenames))
dpkg-deb -x "$work/$base.deb" "$work/deb"
for format in rpm deb; do
  extracted=$work/$format
  installed=$extracted/opt/dora-ssr
  write_marker "$format"
  diff -qr --no-dereference "$root" "$extracted"
  desktop-file-validate "$extracted/usr/share/applications/dora-ssr.desktop"
  [[ -x $extracted/usr/bin/dora-ssr && -x $installed/usr/bin/dora-ssr ]] || fail "non-executable $format launcher"
  if [[ $(uname -m) == "$arch" ]]; then
    for elf in usr/bin/dora-ssr "$assets/libdora_godot.so"; do
      env -u LD_LIBRARY_PATH ldd "$installed/$elf" > "$work/deps"
      if grep -F 'not found' "$work/deps"; then fail "unresolved dependency in $elf"; fi
    done
    (cd "$work" && env -u DORA_CLI_SCRIPT -u LD_LIBRARY_PATH "$extracted/usr/bin/dora-ssr" cli --help > help)
    grep -F "Usage: dora cli" "$work/help"
  fi
  # Probe the real launcher in the extracted tree, without starting a GUI.
  printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$@"' > "$work/probe"
  chmod +x "$work/probe"
  mv "$work/probe" "$installed/usr/bin/dora-ssr"
  args=$("$extracted/usr/bin/dora-ssr" 'dora-ssr://open?test=1')
  [[ $args == "$(printf '%s\n' --asset "$installed/$assets" 'dora-ssr://open?test=1')" ]] || fail "launcher lost arguments"
done
mkdir -p "$out"
mv "$work/$base.deb" "$work/$base.rpm" "$out/"
