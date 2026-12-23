-- A small scanline representation of the original illustrations on devices
-- where Roblox denies EditableImage. One-time sampling, no per-frame decoding.
local source=game.ReplicatedStorage.DontDrop.VisualTextureData
local stickers={}
local steps=18
local function sample(data,segments,rows)
 local width,height=data.Width,data.Height
 local result={}
 local rle:string=data.RLE or ""
 local rgba=data.RGBA
 local cursor,limit=1,0
 local color,alpha
 local function pixel(offset)
  if rgba then
   local n=offset*4
   return Color3.fromRGB(buffer.readu8(rgba,n),buffer.readu8(rgba,n+1),buffer.readu8(rgba,n+2)),1-buffer.readu8(rgba,n+3)/255
  end
  while offset>=limit do
   if cursor>#rle then return Color3.new(),1 end
   limit+=tonumber(rle:sub(cursor,cursor+3),16)
   color=Color3.fromHex(rle:sub(cursor+4,cursor+9))
   alpha=1-tonumber(rle:sub(cursor+10,cursor+11),16)/255
   cursor+=12
  end
  return color,alpha
 end
 for y=0,rows-1 do
  local py=math.floor(height*(y+.5)/rows)
  -- Fit the gradient samples to this row of the silhouette. Empty margins
  -- would waste both detail and the screen's limited gradient budget.
  local left,right=0,width-1
  local columns=segments
  if rgba then
   local base=py*width*4+3
   while left<width and buffer.readu8(rgba,base+left*4)<10 do left+=1 end
   if left==width then continue end
   while right>left and buffer.readu8(rgba,base+right*4)<10 do right-=1 end
   local pad=math.ceil(width/rows)
   left=math.max(0,left-pad);right=math.min(width-1,right+pad)
   columns=math.clamp(math.ceil((right-left+1)*rows/(width*steps)),1,segments)
  end
  local span=(right-left+1)/columns
  for col=0,columns-1 do
   local colors,opacity={},{}
   local visible=false
   for i=0,steps do
    local t=i/steps
    local px=math.min(right,math.floor(left+span*(col+t)))
    local c,a=pixel(py*width+px)
    if a<.96 then visible=true end
    colors[i+1]=ColorSequenceKeypoint.new(t,c)
    opacity[i+1]=NumberSequenceKeypoint.new(t,a)
   end
   if visible then
    table.insert(result,{y,(left+span*col)/width,ColorSequence.new(colors),NumberSequence.new(opacity),span/width})
   end
  end
 end
 return result
end
local function show(label,name)
 local folder=name=="BalloonCoin" and source.Parent:FindFirstChild("CoinArt") or source
 local texture=folder and folder:FindFirstChild(name)
 if not texture then return false end
 local old=label:FindFirstChild("Sticker")
 if old and old:GetAttribute("Illustration")==name then old.Visible=true;return true end
 -- Keep the many small grid icons inexpensive. Spend the extra samples
 -- on visible navigation, the selected portrait and the large emblems only.
 local parent=label.Parent
 local hero=parent and parent.Name=="Socket"
 local large=name=="MapEmblem" or (parent and parent.Name=="Results")
 local nav=string.sub(name,1,4)=="Nav_"
 local segments,rows=2,36
 if hero then
  segments,rows=5,100
 elseif large then
  segments,rows=6,108
 elseif name=="BalloonCoin" then
  segments,rows=2,36
 elseif nav or (parent and parent.Name=="AbilityStatus") then
  segments,rows=3,54
 end
 local key=name..":"..rows
 if not stickers[key] then stickers[key]=sample(require(texture),segments,rows) end
 if not label.Parent or label:GetAttribute("DDImageName")~=name or not label:GetAttribute("DDMissingImage") then return true end
 if old then old:Destroy() end
 local frame=Instance.new("Frame")
 frame.Name="Sticker";frame.Size=UDim2.fromScale(1,1);frame.BackgroundTransparency=1
 frame.ZIndex=label.ZIndex;frame:SetAttribute("Illustration",name)
 for _,row in ipairs(stickers[key]) do
  local strip=Instance.new("Frame")
  strip.BorderSizePixel=0
  strip.BackgroundColor3=Color3.new(1,1,1)
  strip.Position=UDim2.fromScale(row[2],row[1]/rows)
  strip.Size=UDim2.new(row[5],0,1/rows,1)
  strip.ZIndex=label.ZIndex
  local gradient=Instance.new("UIGradient")
  gradient.Color=row[3];gradient.Transparency=row[4];gradient.Parent=strip
  strip.Parent=frame
 end
 frame.Parent=label
 local connection=label:GetAttributeChangedSignal("DDMissingImage"):Connect(function()
  frame.Visible=label:GetAttribute("DDMissingImage")==true and label:GetAttribute("DDImageName")==name
 end)
 frame.Destroying:Once(function()connection:Disconnect()end)
 return true
end
return {show=show}
