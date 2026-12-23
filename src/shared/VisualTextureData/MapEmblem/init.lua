local service=game:GetService("EncodingService")
local chunks={require(script.Part01),require(script.Part02)}
local compressed=service:Base64Decode(buffer.fromstring(table.concat(chunks)))
local rgba=service:DecompressBuffer(compressed,Enum.CompressionAlgorithm.Zstd)
assert(buffer.len(rgba)==262144,"MapEmblem invalid image size")
return {Width=256,Height=256,RGBA=rgba}
