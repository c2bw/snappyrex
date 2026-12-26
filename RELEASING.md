# Releasing

1. Set `@version` in `mix.exs` and the install line in `README.md`, describe the changes in `CHANGELOG.md`, commit and push. Wait for the `Check` workflow. After changing the native build, also start the `Release` workflow by hand: it does everything except the release.
2. Tag the commit `v<version>` and push the tag. The `Release` workflow builds every target, installs the package on each system without Rustler, and makes the GitHub release.
3. In a clean checkout of the tag, run `mix deps.get` and `scripts/checksums.sh`, which writes `checksum-Elixir.Snappy.Nif.exs` from the released archives.
4. Run `mix hex.publish`. It stops unless the checksum file has exactly the archives of this version.
5. Delete the checksum file. With it, the checkout uses the released library instead of building your changes.

Once a GitHub release exists, never change its archives, because published checksums would no longer match. Release a new patch version instead.
