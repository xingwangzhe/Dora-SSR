# Preserve the AppDir bytes (including its private libraries and Godot runtime).
%global __os_install_post %{nil}
%global _build_id_links none
%undefine debug_package

Name: dora-ssr
Version: %{dora_version}
Release: 1
Summary: Dora SSR game engine and development environment
License: MIT
URL: https://github.com/%{dora_repository}
# Do not leak private AppDir sonames into the host dependency resolver.
AutoReqProv: no
Requires: /bin/sh, coreutils, xdg-utils, glibc >= 2.35, libgcc, libstdc++ >= 12
Requires: libglvnd-egl, libglvnd-glx, libglvnd-gles, libX11, dbus-libs

%description
The Linux desktop client for Dora SSR, including the Web IDE and Godot runtime.

%install
mkdir -p "%{buildroot}"
cp -a "%{_topdir}/payload/." "%{buildroot}/"

%files
%defattr(-,root,root,-)
/opt/dora-ssr
/usr/bin/dora-ssr
/usr/share/applications/dora-ssr.desktop
/usr/share/icons/hicolor/512x512/apps/dora-ssr.png
/usr/share/doc/dora-ssr
