# Compares Snappyrex with snappyer, a NIF of Google's C++ library. snappyer has no frame format.
#
#     MIX_ENV=bench mix run benchmarks/full_suite.exs
#
# Needs a C++ compiler for snappyer. BENCHMARK_TIME and BENCHMARK_WARMUP are in seconds.

if Mix.env() != :bench do
  Mix.raise("Run this with MIX_ENV=bench")
end

seconds = fn name, default ->
  {value, ""} = name |> System.get_env(default) |> Float.parse()
  value
end

options = [time: seconds.("BENCHMARK_TIME", "3"), warmup: seconds.("BENCHMARK_WARMUP", "1")]

testdata_path = Path.expand("../testdata", __DIR__)

inputs =
  testdata_path
  |> Path.join("**/*")
  |> Path.wildcard()
  |> Enum.filter(&File.regular?/1)
  |> Enum.map(&File.read!/1)

if inputs == [] do
  raise "no benchmark inputs found in #{testdata_path}"
end

compress = fn format ->
  Enum.map(inputs, fn data ->
    {:ok, compressed} = Snappyrex.compress(data, format: format)
    compressed
  end)
end

raw_compressed = compress.(:raw)
frame_compressed = compress.(:frame)

# Both libraries must read each other's output, or the comparison means nothing.
for {data, compressed} <- Enum.zip(inputs, raw_compressed) do
  {:ok, ^data} = :snappyer.decompress(compressed)
  {:ok, other} = :snappyer.compress(data)
  {:ok, ^data} = Snappyrex.decompress(other)
end

run = fn title, jobs ->
  IO.puts("\n### #{title}\n")
  Benchee.run(jobs, options)
end

run.("Raw compression", %{
  "snappyrex" => fn -> Enum.each(inputs, &Snappyrex.compress/1) end,
  "snappyer" => fn -> Enum.each(inputs, &:snappyer.compress/1) end
})

run.("Raw decompression", %{
  "snappyrex" => fn -> Enum.each(raw_compressed, &Snappyrex.decompress/1) end,
  "snappyer" => fn -> Enum.each(raw_compressed, &:snappyer.decompress/1) end
})

run.("Frame format, Snappyrex only", %{
  "compress" => fn -> Enum.each(inputs, &Snappyrex.compress(&1, format: :frame)) end,
  "decompress" => fn -> Enum.each(frame_compressed, &Snappyrex.decompress(&1, format: :frame)) end
})
