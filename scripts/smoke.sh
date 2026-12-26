#!/usr/bin/env bash
# Installs a built Hex package in a new project, without Rustler, and uses the downloaded NIF.
#
#   scripts/smoke.sh <package.tar>
#
# Set SNAPPYREX_PRECOMPILED_BASE_URL to test archives that are not released yet.
set -euo pipefail

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/package" "$work/app"
tar -xOf "$1" contents.tar.gz | tar -xzf - -C "$work/package"

export RUSTLER_PRECOMPILED_GLOBAL_CACHE_PATH="$work/cache"
unset SNAPPYREX_BUILD_FROM_SOURCE
cd "$work/app"
cat > mix.exs <<'EOF'
defmodule Smoke.MixProject do
  use Mix.Project
  def project, do: [app: :smoke, version: "0.1.0", deps: [{:snappyrex, path: "../package"}]]
end
EOF
mix deps.get
if [ -e deps/rustler ]; then
  echo "Rustler was installed, but it must be optional" >&2
  exit 1
fi
cat > smoke.exs <<'EOF'
data = String.duplicate("hello snappy ", 10_000)

for format <- [:raw, :frame] do
  {:ok, compressed} = Snappyrex.compress(data, format: format)
  true = byte_size(compressed) < byte_size(data)
  {:ok, ^data} = Snappyrex.decompress(compressed, format: format)
  {:error, :decompression_failed} = Snappyrex.decompress("garbage", format: format)
end

IO.puts("Smoke test passed on #{:erlang.system_info(:system_architecture)}")
EOF
mix run smoke.exs
