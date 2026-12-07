# tuigreet-rpm

RPM packaging for [tuigreet](https://github.com/tuigreet/tuigreet), built in the
`syndr/tuigreet` COPR for Fedora. Packaging only: no upstream source lives here.

Fedora ships tuigreet 0.9.1. This package tracks newer upstream releases, which
add the `/etc/tuigreet/config.toml` configuration file. It keeps the name
`tuigreet`, so the higher version simply wins over Fedora's.

Differences from Fedora's package:

- No patches. Fedora moves the remember-cache to `/var/lib/greetd`; this build
  keeps upstream's `/var/cache/tuigreet`. That directory must exist, be owned by
  the greeter user, and on SELinux hosts be labelled `xdm_var_lib_t`.
- Crates are vendored from upstream's `Cargo.lock` instead of using Fedora's
  packaged crates.
- No configuration file is installed.

## Layout

- `tuigreet.spec` - the tuigreet package
- `greetd/` - greetd for EL 9 / EL 10, adapted from Fedora's package (EPEL
  ships no greetd, and tuigreet requires it). Build it for EPEL chroots only;
  Fedora has its own greetd.
- `make-srpm.sh` - downloads and verifies the upstream tarball, vendors the
  crates, builds the SRPM (the only step that needs network)
- `sources.sha256` - checksum of the upstream tarball
- `.copr/Makefile` - COPR "make srpm" entry point

## COPR setup

- `tuigreet`: spec file `tuigreet.spec`, all chroots.
- `greetd`: spec file `greetd/greetd.spec`, **EPEL chroots only**.

Both use source type SCM with build method `make srpm`. On EL, tuigreet needs
greetd from this same COPR at install time.

## Build locally

    make -f .copr/Makefile srpm outdir=out spec=tuigreet.spec
    mock -r fedora-45-x86_64 out/tuigreet-*.src.rpm

## New upstream release

Bump `Version` (reset `Release`) in `tuigreet.spec`, replace the line in
`sources.sha256`, add a changelog entry.
