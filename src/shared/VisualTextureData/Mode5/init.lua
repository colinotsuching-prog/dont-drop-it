local service=game:GetService("EncodingService")
local chunks={require(script.Part01),require(script.Part02),require(script.Part03),require(script.Part04),require(script.Part05),require(script.Part06),require(script.Part07),require(script.Part08),require(script.Part09),require(script.Part10),require(script.Part11),require(script.Part12)}
local compressed=service:Base64Decode(buffer.fromstring(table.concat(chunks)))
local rgba=service:DecompressBuffer(compressed,Enum.CompressionAlgorithm.Zstd)
assert(buffer.len(rgba)==2153088,"Mode5 invalid image size")
return {Width=756,Height=712,RGBA=rgba}
