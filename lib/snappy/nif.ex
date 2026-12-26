defmodule Snappy.Nif do
  @moduledoc false

  config = Mix.Project.config()
  version = config[:version]
  root = Path.expand("../..", __DIR__)
  checksum_file = Path.join(root, config[:nif][:checksum_file])

  # Also while the file is missing, so that adding it compiles this module again.
  @external_resource checksum_file

  # Packages have the checksums and never the tests, so this is a checkout or a Git dependency.
  checkout? = not File.exists?(checksum_file) and File.dir?(Path.join(root, "test"))

  force_build? =
    checkout? or System.get_env("SNAPPYREX_BUILD_FROM_SOURCE") in ["1", "true"] or
      Application.compile_env(:rustler_precompiled, [:force_build, :snappyrex], false) == true

  use RustlerPrecompiled,
    otp_app: :snappyrex,
    crate: "snappy_nif",
    base_url:
      System.get_env("SNAPPYREX_PRECOMPILED_BASE_URL") ||
        "https://github.com/c2bw/snappyrex/releases/download/v#{version}",
    version: version,
    nif_versions: [config[:nif][:version]],
    targets: config[:nif][:targets],
    force_build: force_build?

  @doc """
   Compress a binary in the Snappy _frame_ format.
  """
  @spec frame_compress(binary) :: binary | :compression_failed
  def frame_compress(data) when is_binary(data), do: error()

  @doc """
    Decompress a binary in the Snappy _frame_ format.
  """
  @spec frame_decompress(binary) :: binary | :decompression_failed
  def frame_decompress(data) when is_binary(data), do: error()

  @doc """
    Compress a binary in the Snappy _raw_ format.
  """
  @spec raw_compress(binary) :: binary | :compression_failed
  def raw_compress(data) when is_binary(data), do: error()

  @doc """
    Decompress a binary in the Snappy _raw_ format.
  """
  @spec raw_decompress(binary) :: binary | :decompression_failed
  def raw_decompress(data) when is_binary(data), do: error()

  defp error(), do: :erlang.nif_error(:nif_not_loaded)
end
