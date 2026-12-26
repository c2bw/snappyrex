defmodule SnappyrexTest do
  use ExUnit.Case
  doctest Snappyrex

  @testdata Path.expand("../testdata", __DIR__)
  @snappy_stream_identifier <<255, 6, 0, 0, 115, 78, 97, 80, 112, 89>>

  describe "compress/2" do
    test "compresses data in raw format by default" do
      expected = <<5, 16, 104, 101, 108, 108, 111>>
      assert {:ok, ^expected} = Snappyrex.compress("hello")
    end

    test "compresses data in frame format" do
      expected = <<255, 6, 0, 0, 115, 78, 97, 80, 112, 89, 1, 9, 0, 0, 187, 31, 28, 25, 104, 101, 108, 108, 111>>
      assert {:ok, ^expected} = Snappyrex.compress("hello", format: :frame)
    end

    test "compresses empty data as a valid frame" do
      expected = @snappy_stream_identifier
      assert {:ok, ^expected} = Snappyrex.compress(<<>>, format: :frame)
    end

    test "returns error for invalid format" do
      assert {:error, :invalid_format} = Snappyrex.compress("hello", format: :invalid)
    end
  end

  describe "decompress/2" do
    test "decompresses raw format by default" do
      compressed = <<5, 16, 104, 101, 108, 108, 111>>
      assert {:ok, "hello"} = Snappyrex.decompress(compressed)
    end

    test "decompresses frame format" do
      compressed = <<255, 6, 0, 0, 115, 78, 97, 80, 112, 89, 1, 9, 0, 0, 187, 31, 28, 25, 104, 101, 108, 108, 111>>
      assert {:ok, "hello"} = Snappyrex.decompress(compressed, format: :frame)
    end

    test "decompresses and detects an empty frame" do
      assert {:ok, ""} = Snappyrex.decompress(@snappy_stream_identifier, format: :frame)
      assert {:ok, ""} = Snappyrex.decompress(@snappy_stream_identifier, detect: true)
    end

    test "rejects a headerless empty frame" do
      assert {:error, :decompression_failed} = Snappyrex.decompress(<<>>, format: :frame)
    end

    test "returns error for invalid format" do
      assert {:error, :invalid_format} = Snappyrex.decompress("data", format: :invalid)
    end

    test "returns error for invalid detect option" do
      assert {:error, :invalid_detect} = Snappyrex.decompress("data", detect: :invalid)
      assert {:error, :invalid_detect} = Snappyrex.decompress("data", detect: nil)
    end

    test "auto-detects format when detect: true" do
      frame_data = <<255, 6, 0, 0, 115, 78, 97, 80, 112, 89, 1, 9, 0, 0, 187, 31, 28, 25, 104, 101, 108, 108, 111>>
      assert {:ok, "hello"} = Snappyrex.decompress(frame_data, format: :raw, detect: true)
      frame_data = <<5, 16, 104, 101, 108, 108, 111>>
      assert {:ok, "hello"} = Snappyrex.decompress(frame_data, format: :frame, detect: true)
    end

    test "returns error for corrupted data" do
      data = <<1, 16, 104, 101, 108, 108, 111>>
      assert {:error, :decompression_failed} = Snappyrex.decompress(data, format: :raw)
      data = <<255, 0, 0, 0, 115, 78, 97, 80, 112, 89, 1, 9, 0, 0, 187, 31, 28, 25, 104, 101, 108, 108, 111>>
      assert {:error, :decompression_failed} = Snappyrex.decompress(data, format: :frame)
      assert {:error, :decompression_failed} = Snappyrex.decompress(data, format: :raw, detect: true)
    end
  end

  describe "untrusted input" do
    test "rejects a raw header that claims more than the data can hold" do
      # Claims 4 GiB - 1, and 1 GiB. Allocating that could abort the VM.
      for data <- [<<255, 255, 255, 255, 15, 0>>, <<128, 128, 128, 128, 4, 0>>] do
        assert {:error, :decompression_failed} = Snappyrex.decompress(data)
      end
    end

    test "accepts the most compressible data" do
      data = :binary.copy(<<0>>, 10_000_000)
      {:ok, compressed} = Snappyrex.compress(data)
      assert byte_size(data) / byte_size(compressed) > 21
      assert {:ok, ^data} = Snappyrex.decompress(compressed)
    end

    test "accepts the densest encoding" do
      # A 1-byte literal, then copies of 64 bytes at offset 1 in 3 bytes each.
      copies = 1000
      size = 1 + 64 * copies
      header = <<1::1, rem(size, 128)::7, 1::1, rem(div(size, 128), 128)::7, div(size, 128 * 128)>>
      data = header <> <<0, ?a>> <> :binary.copy(<<63::6, 2::2, 1::little-16>>, copies)
      expected = :binary.copy("a", size)
      assert {:ok, ^expected} = Snappyrex.decompress(data)
    end

    test "rejects truncated data" do
      for format <- [:raw, :frame] do
        {:ok, compressed} = Snappyrex.compress("hello", format: format)

        # A frame cut right after the stream identifier is a valid empty frame.
        for size <- 0..(byte_size(compressed) - 1), format == :raw or size != byte_size(@snappy_stream_identifier) do
          truncated = binary_part(compressed, 0, size)
          assert {:error, :decompression_failed} = Snappyrex.decompress(truncated, format: format)
        end
      end
    end

    for name <- ~w(baddata1.snappy baddata2.snappy baddata3.snappy) do
      test "rejects #{name}" do
        data = File.read!(Path.join(@testdata, unquote(name)))
        assert {:error, :decompression_failed} = Snappyrex.decompress(data)
      end
    end
  end

  describe "compression/decompression" do
    for path <- Path.wildcard(Path.join(@testdata, "*")), format <- [:raw, :frame] do
      test "round-trips #{Path.basename(path)} as #{format}" do
        data = File.read!(unquote(path))
        {:ok, compressed} = Snappyrex.compress(data, format: unquote(format))
        assert {:ok, ^data} = Snappyrex.decompress(compressed, format: unquote(format))
      end
    end

    test "round-trip" do
      data = """
      Alice was beginning to get very tired of sitting by her sister
      on the bank, and of having nothing to do:  once or twice she had
      peeped into the book her sister was reading, but it had no
      pictures or conversations in it, `and what is the use of a book,'
      thought Alice `without pictures or conversation?'
      """

      {:ok, compressed} = Snappyrex.compress(data)
      {:ok, decompressed} = Snappyrex.decompress(compressed)
      assert data == decompressed
      {:ok, compressed} = Snappyrex.compress(data, format: :frame)
      {:ok, decompressed} = Snappyrex.decompress(compressed, format: :frame)
      assert data == decompressed
    end
  end
end
