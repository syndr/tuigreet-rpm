# COPR SCM "make srpm" entry point.
#
# COPR invokes this as:
#     make -f <clone>/.copr/Makefile srpm outdir=<dir> spec=<spec-path>
# and picks up the .src.rpm dropped in $(outdir). Configure the COPR package with
# source type "SCM", build method "make srpm", this repo as the clone URL and
# "tuigreet.spec" as the spec file.
#
# Runnable locally too:
#     make -f .copr/Makefile srpm outdir=/tmp/out spec=tuigreet.spec

ROOT := $(dir $(lastword $(MAKEFILE_LIST)))..

.PHONY: srpm
srpm:
	@"$(ROOT)/make-srpm.sh" "$(spec)" "$(outdir)"
