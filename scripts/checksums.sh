#!/usr/bin/env bash
# Writes the checksum file for this version from the archives of its GitHub release, or from
# SNAPPYREX_PRECOMPILED_BASE_URL, which must have a path. Fails if an archive is missing.
#
#   scripts/checksums.sh
#
# Uses temporary folders, so that no cached archive or older build can be used.
set -euo pipefail

cd "$(dirname "$0")/.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

rm -f checksum-Elixir.Snappy.Nif.exs
export MIX_ENV=prod MIX_BUILD_PATH="$work/build"
export RUSTLER_PRECOMPILED_GLOBAL_CACHE_PATH="$work/cache"
export SNAPPYREX_BUILD_FROM_SOURCE=1
mix rustler_precompiled.download Snappy.Nif --all --print
