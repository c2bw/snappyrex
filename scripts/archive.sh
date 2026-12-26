#!/usr/bin/env bash
# Builds the NIF for one target and packs it under the name RustlerPrecompiled expects.
#
#   scripts/archive.sh <target> <output dir>
set -euo pipefail

target="$1"
mkdir -p "$2"
out="$(cd "$2" && pwd)"
cd "$(dirname "$0")/.."

version="$(sed -n 's/^  @version "\(.*\)"/\1/p' mix.exs)"
nif_version="$(sed -n 's/^  @nif_version "\(.*\)"/\1/p' mix.exs)"

# Libraries are named .so on macOS too, because that is what the BEAM loads.
case "$target" in
  *-windows-*) built=snappy_nif.dll prefix="" extension=dll ;;
  *-apple-*) built=libsnappy_nif.dylib prefix=lib extension=so ;;
  *) built=libsnappy_nif.so prefix=lib extension=so ;;
esac

cargo build --locked --release -p snappy_nif --target "$target"

name="${prefix}snappy_nif-v$version-nif-$nif_version-$target.$extension"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "${CARGO_TARGET_DIR:-target}/$target/release/$built" "$work/$name"
# Written inside $work first: tar on Windows takes a path with a colon for a remote host.
(cd "$work" && tar -czf "$name.tar.gz" "$name")
mv "$work/$name.tar.gz" "$out/"
echo "$out/$name.tar.gz"
