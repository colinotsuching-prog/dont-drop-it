-- Keep a short server-time history: two packets cannot bracket a render time
-- that is older than one 20 Hz packet interval. Flight changes are hits, not cuts.
local Interpolator = {}
Interpolator.__index = Interpolator

local function finite(n)
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function vector(v)
	return typeof(v) == "Vector3" and finite(v.X) and finite(v.Y) and finite(v.Z)
end

local function limit(v, maximum)
	local magnitude = v.Magnitude
	return magnitude > maximum and v * (maximum / magnitude) or v
end

-- Monotone Hermite tangents keep every coordinate inside its packet bounds.
-- This also avoids looping when stopped balloons retain simulation-space velocity.
local function tangents(delta, a, b)
	if math.abs(delta) < 0.00001 then return 0, 0 end
	a = math.max(0, a / delta)
	b = math.max(0, b / delta)
	local length = math.sqrt(a * a + b * b)
	if length > 3 then a *= 3 / length; b *= 3 / length end
	return a * delta, b * delta
end

local function interpolate(a, b, renderTime)
	local span = b.Time - a.Time
	local t = math.clamp((renderTime - a.Time) / span, 0, 1)
	local delta = b.Position - a.Position
	if a.Active ~= b.Active then return a.Position, Vector3.zero, a end
	if delta.Magnitude < 0.0001 then return a.Position, Vector3.zero, a end
	local chordVelocity = delta / span
	-- A bounce, hit, mode change, or missing packet has an unknown path between
	-- endpoints. A straight segment cannot curve outside the observed bounds.
	if a.Flight ~= b.Flight or a.CollisionSerial ~= b.CollisionSerial
		or a.Motion ~= b.Motion or span > 0.15
		or a.Velocity:Dot(b.Velocity) < 0 then
		return a.Position:Lerp(b.Position, t), chordVelocity, a
	end
	local ax, bx = tangents(delta.X, a.Velocity.X * span, b.Velocity.X * span)
	local ay, by = tangents(delta.Y, a.Velocity.Y * span, b.Velocity.Y * span)
	local az, bz = tangents(delta.Z, a.Velocity.Z * span, b.Velocity.Z * span)
	local m0, m1 = Vector3.new(ax, ay, az), Vector3.new(bx, by, bz)
	local t2, t3 = t * t, t * t * t
	local position = a.Position * (2*t3 - 3*t2 + 1) + m0 * (t3 - 2*t2 + t)
		+ b.Position * (-2*t3 + 3*t2) + m1 * (t3 - t2)
	local velocity = (a.Position * (6*t2 - 6*t) + m0 * (3*t2 - 4*t + 1)
		+ b.Position * (-6*t2 + 6*t) + m1 * (3*t2 - 2*t)) / span
	return position, velocity, a
end

function Interpolator.new(options)
	options = options or {}
	return setmetatable({
		Delay = options.Delay or 0.10,
		MaxExtrapolation = options.MaxExtrapolation or 0.065,
		MaxExtrapolationDistance = options.MaxExtrapolationDistance or 1.5,
		MaxSamples = options.MaxSamples or 32,
		History = {},
	}, Interpolator)
end

function Interpolator:reset()
	table.clear(self.History)
	self.Epoch = nil
	self.RenderTime = nil
	self.AdaptiveDelay = nil
	self.LastServerNow = nil
	self.VisibleTime = nil
	self.LastPosition = nil
	self.LastVelocity = nil
	self.LastStarved = false
	self.NeedsReconcile = false
	self.Correction = nil
end

function Interpolator:push(snapshot, receivedAt)
	if type(snapshot) ~= "table" or not finite(snapshot.Time)
		or not vector(snapshot.Position) or not vector(snapshot.Velocity) then return false end
	local history = self.History
	local latest = history[#history]
	-- Reject reordered packets before considering an epoch change.
	if latest and snapshot.Time <= latest.Time then return false end
	if latest and self.Epoch ~= snapshot.Epoch then self:reset() end
	self.Epoch = snapshot.Epoch
	if finite(receivedAt) then
		-- Keep two packets available even when transit exceeds the normal buffer.
		-- Increase quickly for jitter, ease down slowly instead of chasing packets.
		local target = math.clamp(receivedAt - snapshot.Time + 0.065, self.Delay, 0.4)
		local delay = self.AdaptiveDelay or self.Delay
		self.AdaptiveDelay = delay + (target - delay) * (target > delay and 0.65 or 0.02)
	end
	-- Snapshot ownership stays with the caller; do not mutate remote payloads.
	local copy = table.clone(snapshot)
	copy.Active = snapshot.Active == true
	table.insert(history, copy)
	while #history > self.MaxSamples do table.remove(history, 1) end
	if self.LastStarved and self.LastPosition then self.NeedsReconcile = true end
	return true
end

function Interpolator:sample(serverNow, dt)
	local history = self.History
	local newest = history[#history]
	if not newest or not finite(serverNow) then return nil, Vector3.zero, false, nil end
	dt = finite(dt) and math.clamp(dt, 0, 0.1) or 0
	local desired = serverNow - (self.AdaptiveDelay or self.Delay)
	-- A corrected server clock must never replay an earlier part of the flight.
	-- Slew the playhead instead of stopping it whenever jitter increases the
	-- buffer. Ordinary packet timing changes should not make the balloon hover.
	local renderTime = desired
	if self.RenderTime then
		local elapsed = math.clamp(serverNow - (self.LastServerNow or serverNow), 0, .1)
		local error = desired - (self.RenderTime + elapsed)
		renderTime = self.RenderTime + elapsed * math.clamp(1 + error * 4, .75, 1.15)
	end
	self.LastServerNow = serverNow
	self.RenderTime = renderTime
	-- Keep the previous endpoint even after the render clock passes it.
	while #history > 2 and history[2].Time <= renderTime do table.remove(history, 1) end
	local first = history[1]
	local position, velocity, metadata
	local starved = false
	if renderTime <= first.Time then
		position, velocity, metadata = first.Position, first.Velocity, first
	elseif renderTime >= newest.Time then
		local age = renderTime - newest.Time
		local prior = history[#history - 1]
		velocity = newest.Velocity
		if not newest.Active or (prior and (newest.Position - prior.Position).Magnitude < 0.0001) then
			velocity = Vector3.zero
		end
		local offset = limit(velocity * math.min(age, self.MaxExtrapolation), self.MaxExtrapolationDistance)
		position, metadata = newest.Position + offset, newest
		if age >= self.MaxExtrapolation or offset.Magnitude >= self.MaxExtrapolationDistance then velocity = Vector3.zero end
		starved = age > 0.025
	else
		-- Normally the first two samples bracket this time. Retaining the loop
		-- also handles startup when the history begins ahead of the render clock.
		for i = 1, #history - 1 do
			if history[i + 1].Time >= renderTime then
				position, velocity, metadata = interpolate(history[i], history[i + 1], renderTime)
				break
			end
		end
	end
	if self.NeedsReconcile then
		-- Only network starvation needs reconciliation. Normal hits and bounces
		-- follow the buffered path without adding a second smoothing delay.
		self.Correction = self.LastPosition - position
		self.NeedsReconcile = false
	end
	if self.Correction then
		local correction = self.Correction
		position += correction
		self.Correction = correction * math.exp(-dt / 0.08)
		if self.Correction.Magnitude < 0.002 then self.Correction = nil end
	end
	self.LastPosition, self.LastVelocity, self.LastStarved = position, velocity, starved
	-- Send an observed server time, never an invented future extrapolation time.
	self.VisibleTime = math.clamp(renderTime, first.Time, newest.Time)
	return position, velocity, metadata.Active, metadata
end

return Interpolator
