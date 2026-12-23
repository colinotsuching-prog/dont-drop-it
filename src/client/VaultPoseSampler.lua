-- Spherical cubic interpolation preserves the authored Quaternius clip while
-- keeping angular velocity continuous across its 30 Hz capture frames.
local Sampler={};Sampler.__index=Sampler
local function logRotation(cf)
 local axis,angle=cf:ToAxisAngle()
 return axis*angle
end
local function expRotation(v)
 return v.Magnitude<1e-7 and CFrame.identity or CFrame.fromAxisAngle(v.Unit,v.Magnitude)
end
function Sampler.new(clip)
 local self=setmetatable({Frames={},Controls={}},Sampler)
 for _,row in ipairs(clip.Frames) do
  local frame={}
  for i,bone in ipairs(clip.Bones) do
   local o=(i-1)*4
   frame[bone]=CFrame.new(0,0,0,row[o+1],row[o+2],row[o+3],row[o+4])
  end
  table.insert(self.Frames,frame)
 end
 for i,frame in ipairs(self.Frames) do
  local controls={}
  for bone,cf in pairs(frame) do
   if i==1 or i==#self.Frames then controls[bone]=cf else
    local previous=logRotation(cf:Inverse()*self.Frames[i-1][bone])
    local following=logRotation(cf:Inverse()*self.Frames[i+1][bone])
    controls[bone]=cf*expRotation((previous+following)*-.25)
   end
  end
  self.Controls[i]=controls
 end
 return self
end
function Sampler:sample(phase)
 local cursor=math.clamp(phase,0,1)*(#self.Frames-1)
 local a=math.floor(cursor)+1;local b=math.min(a+1,#self.Frames);local t=cursor%1
 local pose={}
 for bone,first in pairs(self.Frames[a]) do
  pose[bone]=first:Lerp(self.Frames[b][bone],t):Lerp(self.Controls[a][bone]:Lerp(self.Controls[b][bone],t),2*t*(1-t))
 end
 return pose
end

local function angles(x,y,z)
 return CFrame.Angles(math.rad(x),math.rad(y or 0),math.rad(z or 0))
end
local function reflect(cf)
 local _,_,_,xx,xy,xz,yx,yy,yz,zx,zy,zz=cf:GetComponents()
 return CFrame.new(0,0,0,xx,-xy,-xz,-yx,yy,yz,-zx,zy,zz)
end
local pairsToMirror={"UpperArm","LowerArm","Hand","UpperLeg","LowerLeg","Foot"}

-- The capture's supporting hand and shoulder sweep give the vault its
-- weight. Open the deep two-knee tuck into one continuous running step.
-- A right lead plants at the end of the arc. Mirror for a left plant.
function Sampler:running(phase,rightLead,r6)
 local pose=self:sample(phase)
 local lift=math.sin(math.pi*phase)
 local sweep=math.sin(2*math.pi*phase)
 local drive=lift+.27*sweep
 local trail=lift-.25*sweep
 pose.LowerTorso=angles(-7-7*lift,7*drive,-7*lift):Lerp(pose.LowerTorso,.28)
 pose.UpperTorso=angles(-6*lift,-10*drive,4*lift):Lerp(pose.UpperTorso,.38)
 pose.Head=angles(7+14*lift):Lerp(pose.Head,.35)
 pose.RightUpperArm=angles(-31*lift+18*sweep,-9,17+26*trail):Lerp(pose.RightUpperArm,.49)
 pose.LeftUpperArm=angles(27*drive,4,-11-12*lift):Lerp(pose.LeftUpperArm,.62)
 pose.LeftLowerArm=angles(65-45*lift):Lerp(pose.LeftLowerArm,.42)
 pose.RightLowerArm=angles(43+20*trail):Lerp(pose.RightLowerArm,.46)
 -- Extend the lead shin before the trailing heel swings through.
 pose.RightUpperLeg=angles(39+57*drive,0,4+5*lift)
 pose.RightLowerLeg=angles(-16-69*drive)
 pose.RightFoot=angles(-12+19*drive)
 pose.LeftUpperLeg=angles(-15+27*trail,10*lift,-3-21*lift)
 pose.LeftLowerLeg=angles(-50-48*trail)
 pose.LeftFoot=angles(14+11*trail)
 if r6 then
  -- A single rigid leg needs more separation and less hip flexion.
  pose.UpperTorso=pose.LowerTorso*pose.UpperTorso
  pose.RightUpperLeg=angles(35+41*drive,0,5+9*lift)
  pose.LeftUpperLeg=angles(-17-16*drive,-5*lift,-4-18*trail)
 end
 if rightLead==false then
  for _,bone in {"LowerTorso","UpperTorso","Head"} do pose[bone]=reflect(pose[bone])end
  for _,side in pairsToMirror do
   local left,right="Left"..side,"Right"..side
   pose[left],pose[right]=reflect(pose[right]),reflect(pose[left])
  end
 end
 return pose
end
return Sampler
