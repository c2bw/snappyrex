# Changelog

## 0.2.0

- Installing from Hex downloads a precompiled library and verifies its checksum, so Rust is no longer needed on Linux (glibc 2.35 or later, and musl), macOS and Windows. See the README for the supported processors.
- `rustler` is now an optional dependency. To build from source, or to use Snappyrex as a Git dependency, add `{:rustler, "~> 0.38.0", optional: true, runtime: false}` to your own dependencies.
- Building from source needs Rust 1.91 or later.
- Fixed: malformed raw input that claimed a very large size could abort the whole VM when memory was limited. It now returns `{:error, :decompression_failed}`.
- Raw decompression is about twice as fast, because it no longer copies its result.
- Upgraded `rustler` to 0.38 and `snap` to 1.1.2.
