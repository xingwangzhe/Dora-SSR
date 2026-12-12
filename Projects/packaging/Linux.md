# Linux desktop packages

DEB, RPM and AppImage are separate distributions of the same Linux desktop build. Native DEB/RPM packages install `dora-ssr` and its desktop entry, with the engine and its assets under `/opt/dora-ssr`. AppImage users can still replace their AppImage manually. The native installer hand-off applies only to DEB and RPM installations.

## Install a native package

Choose the matching CPU architecture: `x86_64` for Intel/AMD PCs or `aarch64` for 64-bit ARM. Choose DEB for Debian/Ubuntu or RPM for Fedora. Use the package manager to resolve dependencies, rather than unpacking the archive manually.

```sh
# Debian or Ubuntu
sudo apt install ./dora-ssr-vX.Y.Z-linux-x86_64.deb

# Fedora
sudo dnf install ./dora-ssr-vX.Y.Z-linux-x86_64.rpm
```

The version shown as `vX.Y.Z` is the GitHub release tag. Check the downloaded file against that release's `SHA256SUMS` before installing manually.

## Update from the desktop client

Select **Self Updater** from the installed client. A native install uses its package's distribution source, architecture and format; an RPM installation does not fall back to an AppImage or DEB. After the download has passed its size and SHA-256 checks, the client can hand the verified package to the desktop's registered installer. The operating system handles authorization and installation. If the desktop has no suitable handler, use the path shown by the client and install through APT or DNF.

Packages built by the fork use its own GitHub Releases feed. This avoids replacing a fork build with a package from a different publisher. Test artifacts from an Actions run do not show up in the desktop's release feed.

## CI and release verification

For a test build, use the Linux packaging workflow on a CI branch and download its Actions artifacts. Do not create a production version tag just to test packaging. Inspect the package architecture, verify the checksum and run an install/launch smoke test on each supported distribution before publishing.
