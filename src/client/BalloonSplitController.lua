-- Two visible copies of the rendered balloon. They never enter server physics,
-- hit history or floor-loss validation. Each has its own flight and recoil.
local Flight=require(script.Parent.SplitFlight)
local Visual=require(script.Parent.BalloonVisual)
local Split={};Split.__index=Split
function Split.new(parent)
 return setmetatable({Parent=parent,Copies={}},Split)
end
function Split:clear()
 for _,copy in ipairs(self.Copies)do copy.Model:Destroy()end
 table.clear(self.Copies);self.Id=nil;self.Template=nil;self.Collision=nil
end
function Split:create(template,state,position)
 self:clear();self.Id=state.Id;self.Template=template;self.Skin=template:GetAttribute("Skin");self.Revision=template:GetAttribute("SkinRevision")
 self.Collision=state.Collision
 for _,side in ipairs({-1,1})do
  local model=Instance.new("Model");model.Name=side<0 and "Balloon Split Left Copy"or"Balloon Split Right Copy"
  model:SetAttribute("HarmlessBalloonCopy",true);model:SetAttribute("CopySide",side)
  model:SetAttribute("Skin",self.Skin)
  model:SetAttribute("CourtBalloon",template:GetAttribute("CourtBalloon"))
  local copy={Model=model,Side=side,Parts={},Flight=Flight.new(state,side,position)}
  copy.Outline=Visual.createOutline(model)
  for _,source in ipairs(template:GetDescendants())do if source:IsA("BasePart")then
   local part=source:Clone();part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true
   part:SetAttribute("HarmlessBalloonCopy",true);part.Parent=model
   copy.Parts[#copy.Parts+1]={Source=source,Part=part}
  end end
  model.Parent=self.Parent;self.Copies[#self.Copies+1]=copy
 end
end
-- Both decoys must show the same receiver cue, even if time is stopped
-- and the flight update is suspended.
function Split:setTurn(myTurn)
 for _,copy in ipairs(self.Copies) do
  Visual.updateOutline(copy.Outline,myTurn,false,self.Fade)
 end
end
function Split:update(template,position,visible,state,now,renderTime,reduced)
 if not visible or not template or not template:GetAttribute("Ready")or not position
  or type(state)~="table"or type(state.Started)~="number"or type(state.Until)~="number"
  or typeof(state.Right)~="Vector3"or now>=state.Until or (renderTime or now)<state.Started then self:clear();return end
 if self.Id~=state.Id or self.Template~=template or self.Collision~=state.Collision
  or self.Skin~=template:GetAttribute("Skin")or self.Revision~=template:GetAttribute("SkinRevision")then
  self:create(template,state,position)
 end
 -- Match the original's interpolated launch time. Expiry uses server time
 -- so clock buffering cannot extend the four-second effect.
 local age=math.max(0,(renderTime or now)-state.Started)
 -- Preserve the opaque skin for the full display, then dissolve in the last .2s.
 local fade=math.clamp((now-(state.Until-.2))/.2,0,1)
 self.Fade=fade
 for _,copy in ipairs(self.Copies)do
  local flight=copy.Flight
  local center,velocity=Flight.sample(flight,age)
  copy.Model:SetAttribute("Center",center)
  Visual.flight(copy.Model,center,velocity,age,flight.Impact,.4,flight.Normal,reduced)
  if fade>0 then
   for _,pair in ipairs(copy.Parts)do
    local base=pair.Source.Transparency
    pair.Part.Transparency=base+(1-base)*fade
   end
  end
 end
end
return Split
