#!/usr/bin/env bash
# CI only. Install the actual packages in fresh containers, never on the host.
set -euo pipefail
packages=$(realpath "$1")
check='
  test -x /usr/bin/dora-ssr
  app=/opt/dora-ssr
  cd /tmp
  env -u DORA_CLI_SCRIPT dora-ssr cli --help > /tmp/dora-help
  grep -F "Usage: dora cli" /tmp/dora-help
  for elf in "$app/usr/bin/dora-ssr" "$app/usr/share/dora-ssr/Assets/libdora_godot.so"; do
    ldd "$elf" > /tmp/deps
    cat /tmp/deps
    if grep -F "not found" /tmp/deps; then exit 1; fi
  done
'
docker run --rm -v "$packages:/packages:ro" ubuntu:22.04 bash -euc '
  export DEBIAN_FRONTEND=noninteractive
  apt-get -o Acquire::Retries=3 update
  apt-get -y --no-install-recommends install /packages/*.deb
  dpkg-query -W dora-ssr
'"$check"
docker run --rm -v "$packages:/packages:ro" quay.io/fedora/fedora:44 bash -euc '
  dnf -y --setopt=install_weak_deps=False install /packages/*.rpm
  rpm -q dora-ssr
'"$check"
