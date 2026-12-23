-- Viewport templates clone the same styled rooms as gameplay. They
-- share their mesh content with the gameplay template; these are also the fallback when local images are disabled.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Art=require(script.Parent.ArtService)
local Previews={Queue={},Queued={},Attempts={},Working=false}

-- Interior views keep the ceiling and walls intact. Several Blender material
-- groups merge furniture with architecture, so removing groups loses map detail.
local views={
 Classroom={Position=Vector3.new(6,7,35),Target=Vector3.new(0,5.4,-23),FOV=62},
 -- From above the entrance, both launch lanes and the loft fit the narrowest voting card.
 ["Living Room"]={Position=Vector3.new(8,14.5,32.5),Target=Vector3.new(-3,10,-8),FOV=78},
 Supermarket={Position=Vector3.new(15.5,6.98,39.9),Target=Vector3.new(.45,8.9,2),FOV=58},
 Gym={Position=Vector3.new(32,8.64,41.75),Target=Vector3.new(-13,9,-17),FOV=65},
}

local function key(name) return name:gsub(" ","") end

local function folder()
 local shared=ReplicatedStorage:WaitForChild("DontDrop")
 local root=shared:FindFirstChild("MapPreviews")
 if not root then root=Instance.new("Folder");root.Name="MapPreviews";root.Parent=shared end
 return root
end

local function prepare(name,root)
 local id=key(name)
 local existing=root:FindFirstChild(id)
 if existing and existing:GetAttribute("Ready") then return existing end
 local template=Art.ensure(name)
 assert(template,"Missing map art for "..name)
 local model=template:Clone()
 model.Name=id
 local count=0
 for _,part in ipairs(model:GetDescendants()) do
  if part:IsA("BasePart") then
   part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
   part.LocalTransparencyModifier=0
   count+=1
  elseif part:IsA("LuaSourceContainer") or part:IsA("ProximityPrompt") then part:Destroy() end
 end
 if count==0 then model:Destroy();error("Map art has no geometry: "..name) end
 local view=views[name]
 model:SetAttribute("DisplayName",name)
 model:SetAttribute("CameraCFrame",CFrame.lookAt(view.Position,view.Target))
 model:SetAttribute("CameraFocus",view.Target)
 model:SetAttribute("FieldOfView",view.FOV)
 -- The picker blends this with cool sky fill. Keep the classroom tile neutral.
 model:SetAttribute("Ambient",name=="Classroom" and Color3.fromRGB(183,172,153) or Color3.fromRGB(167,176,201))
 model:SetAttribute("LightColor",Color3.fromRGB(229,223,217))
 model:SetAttribute("LightDirection",Vector3.new(-0.5,-1,-0.7).Unit)
 model:SetAttribute("PartCount",count)
 model:SetAttribute("Ready",true)
 if existing then existing:Destroy() end
 model.Parent=root
 return model
end

local function work()
 if Previews.Working then return end
 Previews.Working=true
 task.spawn(function()
  while #Previews.Queue>0 do
   local name=table.remove(Previews.Queue,1)
   local id=key(name)
   local root=folder()
   Previews.Attempts[name]=(Previews.Attempts[name]or 0)+1
   root:SetAttribute(id.."Status","Building")
   local ok,result=xpcall(function() return prepare(name,root) end,debug.traceback)
   if ok then
    Previews.Queued[name]=nil
    root:SetAttribute(id.."Error",nil);root:SetAttribute(id.."Status","Ready")
   else
    warn("Map preview unavailable for "..name..": "..tostring(result))
    root:SetAttribute(id.."Error","The "..name.." preview could not be prepared.")
    local attempt=Previews.Attempts[name]
    root:SetAttribute(id.."Status",attempt<3 and "Retrying"or "Failed")
    if attempt<3 then
     -- Transient content/memory failures get two delayed retries. Keeping the
     -- queued flag set prevents another caller from starting a parallel build.
     task.delay(attempt*3,function()
      if not root.Parent then Previews.Queued[name]=nil;return end
      table.insert(Previews.Queue,name);work()
     end)
    else Previews.Queued[name]=nil end
   end
   -- Serialize expensive mesh creation and let gameplay/replication run between maps.
   task.wait(0.1)
  end
  Previews.Working=false
 end)
end

-- Nonblocking after DontDrop exists. Call when choices rotate, including the
-- initial lobby choices, then the remaining arena. At most four are cached.
-- Clients watch ChildAdded, then PartCount descendants before cloning into a
-- ViewportFrame and applying the camera/light attributes. Repeated calls dedupe.
function Previews.ensureChoices(names)
 local root=folder()
 for _,name in ipairs(names) do
  if views[name] then
   local model=root:FindFirstChild(key(name))
   if not (model and model:GetAttribute("Ready")) and not Previews.Queued[name] then
    Previews.Queued[name]=true
    Previews.Attempts[name]=0
    table.insert(Previews.Queue,name)
    root:SetAttribute(key(name).."Error",nil)
    root:SetAttribute(key(name).."Status","Queued")
   end
  end
 end
 work()
 return root
end

return Previews
