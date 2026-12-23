local service=game:GetService("EncodingService")
local chunks={require(script.Part01),require(script.Part02),require(script.Part03),require(script.Part04),require(script.Part05),require(script.Part06),require(script.Part07),require(script.Part08),require(script.Part09),require(script.Part10),require(script.Part11),require(script.Part12),require(script.Part13),require(script.Part14),require(script.Part15),require(script.Part16)}
local compressed=service:Base64Decode(buffer.fromstring(table.concat(chunks)))
local rgba=service:DecompressBuffer(compressed,Enum.CompressionAlgorithm.Zstd)
assert(buffer.len(rgba)==2359296,"MapSupermarket invalid image size")
return {Width=1024,Height=576,RGBA=rgba}
