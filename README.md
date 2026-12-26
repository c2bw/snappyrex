# Snappyrex [![Hex Version](https://img.shields.io/hexpm/v/snappyrex.svg)](https://hex.pm/packages/snappyrex) [![Hex Docs](https://img.shields.io/badge/docs-hexpm-blue.svg)](https://hexdocs.pm/snappyrex/)

Fast Snappy compression/decompression in Elixir.

Uses the [`snap`](https://docs.rs/snap) package as a NIF, created with [`Rustler`](https://github.com/rusterlium/rustler).

## Installation

The package can be installed by adding `snappyrex` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:snappyrex, "~> 0.2.0"}
  ]
end
```

Compiling downloads a precompiled library from the [GitHub release](https://github.com/c2bw/snappyrex/releases) and verifies its checksum, so you don't need Rust on these systems:

| System | Processors |
| --- | --- |
| Linux with glibc 2.35 or later | x86-64, arm64 |
| Alpine Linux (musl) | x86-64, arm64 |
| macOS | Intel, Apple silicon |
| Windows | x86-64 |

### Building from source

Elsewhere, or if you prefer your own build, install [Rust](https://rustup.rs) 1.91 or later and add Rustler to your dependencies:

```elixir
{:rustler, "~> 0.38.0", optional: true, runtime: false}
```

Then force the build in your configuration:

```elixir
config :rustler_precompiled, :force_build, snappyrex: true
```

Or set `SNAPPYREX_BUILD_FROM_SOURCE=1` when compiling. As a Git dependency, Snappyrex is always built from source, so it needs Rust and Rustler too.

### Usage

```elixir
iex> Snappyrex.compress("hello")
{:ok, <<5, 16, 104, 101, 108, 108, 111>>}
  
iex> Snappyrex.decompress(<<5, 16, 104, 101, 108, 108, 111>>)
{:ok, "hello"}
  
iex> Snappyrex.compress("hello", format: :frame)
{:ok, <<255, 6, 0, 0, 115, 78, 97, 80, 112, 89, 1, 9, 0, 0, 187, 31, 28, 25, 104, 101, 108, 108, 111>>}
  
iex> Snappyrex.decompress(<<255, 6, 0, 0, 115, 78, 97, 80, 112, 89, 1, 9, 0, 0, 187, 31, 28, 25, 104, 101, 108, 108, 111>>, format: :frame)
{:ok, "hello"}
```

### Credits

[github.com/rusterlium/rustler](https://github.com/rusterlium/rustler)

[Rust `snap` package](https://github.com/BurntSushi/rust-snappy)


### Performance

Raw format, average time to process all of [`testdata`](https://github.com/google/snappy/tree/49087d4e1463707da50f9a53da80d5af932418ce/testdata) from the official `google/snappy` repository, against [`snappyer`](https://github.com/zmstone/snappyer), a NIF of Google's C++ library:

| | Compress | Decompress |
| --- | --- | --- |
| Snappyrex | 11.5 ms | 3.0 ms |
| snappyer 1.2.10, as installed | 50 ms (4.4x slower) | 15.6 ms (5x slower) |
| snappyer 1.2.10, built with `-O2` | 12.2 ms (1.1x slower) | 3.6 ms (1.2x slower) |

By default, snappyer compiles its C++ code without optimizations, which accounts for most of the difference. The times vary by several percent between runs.

Measured on an Intel Xeon Gold 5118 with Elixir 1.20 and OTP 29. To run the [benchmark](https://github.com/c2bw/snappyrex/blob/main/benchmarks/full_suite.exs) yourself, in a checkout with a C++ compiler:

```sh
MIX_ENV=bench mix do deps.get + run benchmarks/full_suite.exs
```

To build snappyer with optimizations, run `mix deps.clean snappyer` and set `CXXFLAGS="-O2 -DNDEBUG"` for the command above.
