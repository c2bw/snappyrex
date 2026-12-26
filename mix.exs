defmodule Snappyrex.MixProject do
  use Mix.Project

  @version "0.2.0"
  @url "https://github.com/c2bw/snappyrex"

  # Snappy.Nif and scripts/ read these. Keep the targets in step with .github/workflows/release.yml.
  @checksum_file "checksum-Elixir.Snappy.Nif.exs"
  @nif_version "2.16"
  @nif_targets [
    "x86_64-unknown-linux-gnu",
    "aarch64-unknown-linux-gnu",
    "x86_64-unknown-linux-musl",
    "aarch64-unknown-linux-musl",
    "x86_64-apple-darwin",
    "aarch64-apple-darwin",
    "x86_64-pc-windows-msvc"
  ]

  def project do
    [
      app: :snappyrex,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: ["hex.publish": [&check_checksums/1, "hex.publish"]],
      nif: [version: @nif_version, targets: @nif_targets, checksum_file: @checksum_file],
      package: package(),
      docs: docs(),
      description: "Snappy compression/decompression for Elixir as a Rust NIF",
      test_coverage: [ignore_modules: [Snappy.Nif]]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      # Only for benchmarks/, in an environment of its own because snappyer needs a C compiler.
      {:benchee, "~> 1.3", only: :bench, runtime: false},
      {:snappyer, "~> 1.2", only: :bench, runtime: false},
      {:ex_doc, "~> 0.37.3", only: :dev, runtime: false},
      # Only needed to build the NIF from source.
      {:rustler, "~> 0.38.0", optional: true, runtime: false},
      {:rustler_precompiled, "~> 0.10"}
    ]
  end

  defp package do
    [
      name: "snappyrex",
      source_url: @url,
      files: [
        "lib",
        "native",
        ".cargo/config.toml",
        # Not committed. Hex refuses to build the package while it is missing.
        @checksum_file,
        "Cargo.toml",
        "Cargo.lock",
        "mix.exs",
        "mix.lock",
        "README.md",
        "CHANGELOG.md",
        "LICENSE",
        "THIRD_PARTY_NOTICES.txt"
      ],
      licenses: ["MIT"],
      links: %{
        "GitHub" => @url,
        "Documentation" => "https://hexdocs.pm/snappyrex",
        "Changelog" => "https://hexdocs.pm/snappyrex/changelog.html"
      }
    ]
  end

  defp docs do
    [
      main: "readme",
      name: "Snappyrex",
      canonical: "http://hexdocs.pm/snappyrex",
      source_url: @url,
      source_ref: "v#{@version}",
      extras: ["README.md", "CHANGELOG.md", "LICENSE"]
    ]
  end

  # Refuses to publish a package whose checksums are not exactly those of this version.
  defp check_checksums(_args) do
    if "docs" not in System.argv() and "--revert" not in System.argv() do
      expected =
        for target <- @nif_targets do
          {prefix, extension} = if target =~ "windows", do: {"", "dll"}, else: {"lib", "so"}
          "#{prefix}snappy_nif-v#{@version}-nif-#{@nif_version}-#{target}.#{extension}.tar.gz"
        end

      actual =
        if File.exists?(@checksum_file),
          do: @checksum_file |> Code.eval_file() |> elem(0) |> Map.keys(),
          else: []

      if Enum.sort(actual) != Enum.sort(expected) do
        Mix.raise("""
        Not published: #{@checksum_file} must have exactly the #{length(expected)} archives of \
        #{@version}. Run scripts/checksums.sh once the GitHub release exists.
        """)
      end
    end
  end
end
