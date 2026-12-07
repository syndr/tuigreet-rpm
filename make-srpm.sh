#!/usr/bin/env bash
# =============================================================================
# make-srpm.sh - generate the source RPM for one of this repo's packages.
#
#   Usage: make-srpm.sh <spec-path> <outdir>
#
# Used by COPR's SCM "make srpm" build method (see .copr/Makefile) and runnable
# locally. This is the only step with network access: it downloads the upstream
# release tarball named by the spec's Version, verifies it against
# sources.sha256, and vendors the crate tree from its Cargo.lock so the chroot
# build can run offline.
#
# Packages (selected by the spec's Name):
#   tuigreet.spec          github.com/tuigreet/tuigreet release tags
#   greetd/greetd.spec     git.sr.ht/~kennylevinsen/greetd release tags (EL only)
#
# Files next to a spec in a subdirectory (patches, PAM files, ...) are copied
# into SOURCES alongside the tarballs.
#
# To package a new upstream release: bump Version (and reset Release) in the
# spec, replace its line in sources.sha256, add a changelog entry.
# =============================================================================
set -euo pipefail

spec="${1:?usage: make-srpm.sh <spec-path> <outdir>}"
outdir="${2:?usage: make-srpm.sh <spec-path> <outdir>}"

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
spec="$(realpath "${spec}")"
mkdir -p "${outdir}"
outdir="$(realpath "${outdir}")"

# COPR runs this in a mock chroot as root; locally the tools already exist.
ensure() { command -v "$1" >/dev/null 2>&1 || dnf -y install "${2:-$1}"; }
ensure curl
ensure tar
ensure xz
ensure sha256sum coreutils
ensure rpmbuild rpm-build
ensure cargo

name="$(rpmspec -q --srpm --qf '%{name}\n' "${spec}")"
version="$(rpmspec -q --srpm --qf '%{version}\n' "${spec}")"
tarball="${name}-${version}.tar.gz"
vendor="${name}-${version}-vendor.tar.xz"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
mkdir -p "${work}/SOURCES" "${work}/src"

case "${name}" in
    tuigreet) url="https://github.com/tuigreet/tuigreet/archive/refs/tags/${version}.tar.gz" ;;
    greetd)   url="https://git.sr.ht/~kennylevinsen/greetd/archive/${version}.tar.gz" ;;
    *) echo "ERROR: unknown package '${name}' (no upstream URL configured)" >&2; exit 1 ;;
esac

echo ">> Downloading ${tarball}"
curl -fsSL --retry 3 -o "${work}/SOURCES/${tarball}" "${url}"

# Auxiliary sources kept beside a spec in its own subdirectory.
spec_dir="$(dirname "${spec}")"
if [ "${spec_dir}" != "${repo_root}" ]; then
    find "${spec_dir}" -maxdepth 1 -type f ! -name '*.spec' -exec cp -p {} "${work}/SOURCES/" \;
fi

echo ">> Verifying checksum"
expected="$(awk -v f="${tarball}" '$2 == f {print $1}' "${repo_root}/sources.sha256")"
[ -n "${expected}" ] || { echo "ERROR: no checksum for ${tarball} in sources.sha256" >&2; exit 1; }
echo "${expected}  ${work}/SOURCES/${tarball}" | sha256sum -c -

echo ">> Vendoring crates"
tar -xzf "${work}/SOURCES/${tarball}" -C "${work}/src"
(
    cd "${work}/src/${name}-${version}"
    # The pinned nightly toolchain is a development convenience; ignore it.
    rm -f rust-toolchain.toml
    cargo vendor --locked vendor >/dev/null
    # Reproducible archive: stable order, fixed owner and mtime.
    tar --sort=name --owner=0 --group=0 --numeric-owner --mtime='2000-01-01 00:00Z' \
        -cJf "${work}/SOURCES/${vendor}" vendor
)

echo ">> Building SRPM"
rpmbuild -bs \
    --define "_topdir ${work}" \
    --define "_sourcedir ${work}/SOURCES" \
    --define "_srcrpmdir ${outdir}" \
    "${spec}"
