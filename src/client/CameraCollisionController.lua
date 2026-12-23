-- The art meshes are non-queryable and the gameplay collision boxes are invisible.
-- Native camera occlusion skips those boxes, so sweep the rendered camera ourselves.
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")
local Controller = {}
Controller.__index = Controller
local SKIN = 0.06

local function closestOnBox(part, point)
	local p = part.CFrame:PointToObjectSpace(point)
	local half = part.Size * 0.5
	local q = Vector3.new(math.clamp(p.X,-half.X,half.X),math.clamp(p.Y,-half.Y,half.Y),math.clamp(p.Z,-half.Z,half.Z))
	return p, half, part.CFrame:PointToWorldSpace(q)
end

-- GetPartBoundsInRadius is a broad-phase query; refine it against the actual
-- oriented proxy boxes. This handles the initial overlaps shapecasts omit.
function Controller:overlaps(point, radius)
	local parts = workspace:GetPartBoundsInRadius(point, radius, self.Overlap)
	local result = {}
	for _,part in ipairs(parts) do
		if part.CanCollide then
			local _,_,nearest = closestOnBox(part,point)
			if (point-nearest).Magnitude < radius-0.002 then table.insert(result,part) end
		end
	end
	return result
end

function Controller:clear(point, radius)
	return #self:overlaps(point,radius) == 0
end

function Controller:escape(point, radius)
	for _=1,8 do
		local parts = self:overlaps(point,radius)
		if #parts == 0 then return point,true end
		for _,part in ipairs(parts) do
			local p,half,nearest = closestOnBox(part,point)
			local delta = point-nearest
			if delta.Magnitude > 0.0001 then
				point += delta.Unit * (radius-delta.Magnitude+SKIN)
			else
				-- Inside a box: use its nearest face, rather than casting from an
				-- invalid origin and allowing the camera to pass out the far side.
				local distances = {half.X-math.abs(p.X),half.Y-math.abs(p.Y),half.Z-math.abs(p.Z)}
				local axis=1
				if distances[2]<distances[axis] then axis=2 end
				if distances[3]<distances[axis] then axis=3 end
				local normal = axis==1 and Vector3.new(p.X>=0 and 1 or -1,0,0)
					or axis==2 and Vector3.new(0,p.Y>=0 and 1 or -1,0)
					or Vector3.new(0,0,p.Z>=0 and 1 or -1)
				point += part.CFrame:VectorToWorldSpace(normal)*(distances[axis]+radius+SKIN)
			end
		end
	end
	return point,self:clear(point,radius)
end

function Controller:distance(origin, direction, distance, radius)
	if distance < 0.0001 then return 0 end
	local hit = workspace:Spherecast(origin,radius,direction*distance,self.Raycast)
	return hit and math.max(0,hit.Distance-SKIN) or distance
end

function Controller:refreshWorld()
	local world = workspace:FindFirstChild("DontDropWorld")
	local folders = {}
	if world then
		for _,model in ipairs(world:GetChildren()) do
			local folder = model:FindFirstChild("Collision")
			if folder then table.insert(folders,folder) end
		end
	end
	self.Raycast.FilterDescendantsInstances=folders
	self.Overlap.FilterDescendantsInstances=folders
	return #folders>0
end

local function subjectAnchor(subject, focus)
	if subject and subject:IsA("Humanoid") then
		local character=subject.Parent
		local head=character and character:FindFirstChild("Head")
		local root=subject.RootPart
		return head and head.Position or root and root.Position or focus
	elseif subject and subject:IsA("BasePart") then return subject.Position end
	return focus
end

function Controller:reset()
	self.Distance=nil;self.LastFocus=nil;self.LastSubject=nil;self.LastSafe=nil
end

function Controller:restoreVisibility()
	for part,entry in pairs(self.Faded or {}) do
		if part.Parent and math.abs(part.LocalTransparencyModifier-entry.Applied)<.001 then part.LocalTransparencyModifier=entry.Before end
	end
	self.Faded={}
end
function Controller:fadeSubject(subject,position)
	if not subject or not subject:IsA("Humanoid") then return end
	local character=subject.Parent;local head=character and character:FindFirstChild("Head")
	if not head then return end
	local fade=math.clamp((3.6-(position-head.Position).Magnitude)/1.6,0,1)
	if fade<=0 then return end
	for _,part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			local before=part.LocalTransparencyModifier;local applied=math.max(before,fade)
			self.Faded[part]={Before=before,Applied=applied};part.LocalTransparencyModifier=applied
		end
	end
end

function Controller:update(dt)
	self:restoreVisibility()
	local camera=workspace.CurrentCamera
	if not camera or VRService.VREnabled or (camera.CameraType~=Enum.CameraType.Custom and camera.CameraType~=Enum.CameraType.Follow)
		or not self:refreshWorld() then self:reset();return end
	local desired=camera.CFrame
	local focus=camera.Focus.Position
	local subject=camera.CameraSubject
	local arm=desired.Position-focus
	local wanted=arm.Magnitude
	if wanted<0.001 then self:reset();return end
	-- A sphere enclosing the near plane also protects its corners at wide aspect
	-- ratios and during the existing FOV dash animation, not just the center ray.
	local near=math.abs(camera.NearPlaneZ)
	local diagonal=math.rad(math.clamp(camera.DiagonalFieldOfView,1,170)*0.5)
	local radius=math.max(0.35,near/math.cos(diagonal))+SKIN
	if subject~=self.LastSubject or (self.LastFocus and (focus-self.LastFocus).Magnitude>24) then self:reset() end
	local anchor=subjectAnchor(subject,focus)
	local safe,valid=self:escape(anchor,radius)
	if not valid then
		-- Only relevant if the avatar itself is wedged inside overlapping boxes.
		-- Keep the last verified camera outside geometry until it can be resolved.
		if self.LastSafe and self:clear(self.LastSafe,radius) then
			camera.CFrame=CFrame.new(self.LastSafe)*desired.Rotation
		end
		return
	end
	-- Shoulder offset can put the native focus inside a wall. Sweep to that
	-- offset first, then move both the focus and camera by the same correction.
	local toFocus=focus-safe
	if toFocus.Magnitude>0.001 then
		safe += toFocus.Unit*self:distance(safe,toFocus.Unit,toFocus.Magnitude,radius)
	end
	local direction=arm.Unit
	local allowed=self:distance(safe,direction,wanted,radius)
	local distance=allowed
	if self.Distance and allowed>self.Distance then
		distance=self.Distance+(allowed-self.Distance)*(1-math.exp(-10*math.min(dt,0.1)))
	end
	-- No smoothing toward a blocked position: recheck the actual frame's route.
	distance=math.min(distance,allowed)
	local position=safe+direction*distance
	if not self:clear(position,radius) then
		-- Streaming can introduce geometry or float error at an endpoint. Search
		-- back toward our known-clear origin; never publish an intersecting frame.
		local low,high=0,distance
		for _=1,10 do
			local middle=(low+high)*0.5
			if self:clear(safe+direction*middle,radius) then low=middle else high=middle end
		end
		distance=low;position=safe+direction*distance
	end
	camera.CFrame=CFrame.new(position)*desired.Rotation
	self:fadeSubject(subject,position)
	-- Focus is owned by the native camera. Do not overwrite it, zoom distance,
	-- CameraSubject, rotation, or input mode; spectating and free orbit stay native.
	self.Distance=distance;self.LastSafe=position;self.LastFocus=focus;self.LastSubject=subject
	self.Debug={Radius=radius,Wanted=wanted,Allowed=allowed,Distance=distance,Obstructed=allowed<wanted-0.01,Position=position}
end

function Controller:init()
	if self.Initialized then return self end
	self.Initialized=true
	self.Raycast=RaycastParams.new();self.Raycast.FilterType=Enum.RaycastFilterType.Include;self.Raycast.RespectCanCollide=true
	self.Overlap=OverlapParams.new();self.Overlap.FilterType=Enum.RaycastFilterType.Include;self.Overlap.RespectCanCollide=true
	RunService:BindToRenderStep("DontDropCameraCollision",Enum.RenderPriority.Camera.Value+3,function(dt) self:update(dt) end)
	return self
end

return Controller
