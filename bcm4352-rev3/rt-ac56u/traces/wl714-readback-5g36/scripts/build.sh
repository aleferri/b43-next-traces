#!/bin/sh
# build.sh: mmiosample, static for ARM (cortex-a9). CC is an ARM cross compiler with a C library to link
# statically (here: OpenWrt's arm_cortex-a9 musl toolchain, gcc 15.3.0).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
CC=${CC:-arm-openwrt-linux-muslgnueabi-gcc}
$CC -static -Os -Wall -Wextra -o "$HERE/mmiosample" "$HERE/mmiosample.c"
