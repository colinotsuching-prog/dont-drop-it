-- Verified with Roblox MarketplaceService on 2026-12-07.
-- Catalog IDs, not image/mesh IDs. No account purchase is performed.
local Catalog={Version=1,Items={
 {Name="Rainbow Clown Wig",Id=12670272623,Property="HatAccessory",Creator="Dualpoint Interactive"},
 {Name="Red Clown Nose",Id=126794013811426,Property="HatAccessory",Creator="Reynard Club"},
 {Name="Rainbow Clown Bowtie",Id=12670288131,Property="NeckAccessory",Creator="Dualpoint Interactive"},
 {Name="Rainbow Clown Top with Vest",Id=3547958918,Property="Shirt",Creator="Dualpoint Interactive"},
 {Name="Rainbow Clown Pants",Id=3547959988,Property="Pants",Creator="Dualpoint Interactive"},
}}
function Catalog.description()
 local description=Instance.new("HumanoidDescription")
 for _,item in ipairs(Catalog.Items)do
  if item.Property=="Shirt"or item.Property=="Pants"then description[item.Property]=item.Id else
   local current=description[item.Property]
   description[item.Property]=(current~=""and current..","or"")..tostring(item.Id)
  end
 end
 description.HeadColor=Color3.fromRGB(255,244,222)
 description.LeftArmColor=description.HeadColor;description.RightArmColor=description.HeadColor
 description.TorsoColor=Color3.fromRGB(92,167,200)
 description.LeftLegColor=Color3.fromRGB(142,97,181);description.RightLegColor=description.LeftLegColor
 return description
end
function Catalog.build()
 local description=Catalog.description()
 local ok,result=pcall(function()
  return game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(description,Enum.HumanoidRigType.R6)
 end)
 description:Destroy()
 if not ok then error("Pip's catalog outfit could not load: "..tostring(result))end
 result.Name="PipR6";result:SetAttribute("CatalogVersion",Catalog.Version)
 for _,item in ipairs(result:GetDescendants())do if item:IsA("BaseScript")then item:Destroy()end end
 return result
end
return Catalog
