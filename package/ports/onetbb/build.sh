#!/bin/bash
NAME=onetbb VERSION=2022.3.0 REVISION=4
SUMMARY="A parallel programming library, to build Games' native games with"
DESCRIPTION="Shares a game's work between processors: a game that uses it \
carries it in its own folder, and needs nothing of this package to run."
LICENSE="Apache v2" COPYRIGHT="2005-2025 Intel Corporation"
HOMEPAGE="https://github.com/uxlfoundation/oneTBB"
. "$(dirname "$0")/../lib.sh"

# HaikuPorts' patches: Haiku's malloc and dynamic loading, and no TCM or
# tbbbind, which need hwloc. Shared, as it works only as one copy a program.
git apply "$REPO/packages/$NAME/haiku.patch"
cmake_library -DTBB_STRICT=OFF -DTBB_TEST=OFF -DTBB_EXAMPLES=OFF
create_package
