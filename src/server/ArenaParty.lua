-- Social groups last for this server session only. Joining a party never
-- touches a player's queue, a match slot or their saved profile.
local Players = game:GetService("Players")
local Social = game:GetService("SocialService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("DontDrop")
local Round = require(script.Parent.RoundManager)
local Party = {}
local remote
local groups, pending, cooldowns, nextRequest = {}, {}, {}, {}
local lifetime = 45

local function available(player)
 return player.Parent == Players and not Round.Removing[player]
  and not Round.ByPlayer[player] and not player:GetAttribute("DDTraining")
end

local function leader(player)
 local group = groups[player]
 return not group or group[1] == player
end

local function send(player, message)
 if player.Parent ~= Players then return end
 local incoming, outgoing, platform = {}, {}, {}
 for target, invitations in pairs(pending) do
  if invitations[player] then table.insert(outgoing, target.UserId) end
  if target == player then
   for host in pairs(invitations) do table.insert(incoming, host.UserId) end
  end
 end
 -- Roblox Party members already here get priority in the invite list.
 -- Never replicate the private platform party ID.
 if player.PartyId ~= "" then
  for _, peer in ipairs(Social:GetPlayersByPartyId(player.PartyId)) do
   table.insert(platform, peer.UserId)
  end
 end
 remote:FireClient(player, incoming, outgoing, platform, message)
end

local function setGroup(player, group)
 groups[player] = group
 player:SetAttribute("DDArenaPartyLeader", group and group[1].UserId or nil)
end

local function clearInvitations(player)
 local inbox = pending[player]
 pending[player] = nil
 for host in pairs(inbox or {}) do send(host) end
 for target, invites in pairs(pending) do
  if invites[player] then
   invites[player] = nil
   send(target)
  end
 end
end

local function leave(player)
 clearInvitations(player)
 local group = groups[player]
 if not group then return end
 table.remove(group, table.find(group, player))
 setGroup(player, nil)
 for _, member in ipairs(group) do
  setGroup(member, #group > 1 and group or nil)
  send(member, "@" .. player.Name .. " left the party.")
 end
end

local function request(player, action, peer)
 local now = os.clock()
 if now < (nextRequest[player] or 0) then return end
 nextRequest[player] = now + .18
 if action == "Sync" then send(player);return end
 if action == "Leave" then leave(player);send(player);return end
 if typeof(peer) ~= "Instance" or not peer:IsA("Player")
  or peer == player or peer.Parent ~= Players then return end

 if action == "Remove" then
  if leader(player) and groups[player] and groups[player] == groups[peer] then
   leave(peer)
   send(peer, "You left the party.")
  end
  return
 end
 if action == "Invite" then
  if not available(player) or not available(peer) or groups[peer] or not leader(player) then
   send(player, "This player isn't available in the lobby.")
   return
  end
  local inbox = pending[peer] or {}
  local cooldown = cooldowns[player] or {}
  if inbox[player] or now < (cooldown[peer] or 0) then
   send(player, "Please wait before inviting this player again.")
   return
  end
  if pending[player] and pending[player][peer] then send(player, "Accept their invite below.");return end
  cooldowns[player], cooldown[peer] = cooldown, now + lifetime
  pending[peer], inbox[player] = inbox, now + lifetime
  nextRequest[player] = now + .65
  send(player)
  send(peer)
  task.delay(lifetime, function()
   if pending[peer] == inbox and inbox[player] == now + lifetime then
    inbox[player] = nil
    send(peer)
    send(player)
   end
  end)
  return
 end
 if action == "Cancel" then
  if pending[peer] and pending[peer][player] then
   pending[peer][player] = nil
   send(player)
   send(peer)
  end
  return
 end
 if action ~= "Accept" and action ~= "Decline" then return end
 local inbox = pending[player]
 if not inbox or not inbox[peer] or now >= inbox[peer] then
  send(player, "Invite expired.")
  return
 end
 if action == "Decline" or not available(player) or not available(peer)
  or groups[player] or not leader(peer) then
  inbox[peer] = nil
  send(peer)
  send(player, action == "Accept" and "Party unavailable. Try again in the lobby." or nil)
  return
 end
 local group = groups[peer] or {peer}
 table.insert(group, player)
 setGroup(peer, group)
 setGroup(player, group)
 clearInvitations(player)
 -- A host can no longer join an unrelated party without leaving first.
 local otherHosts = pending[peer]
 pending[peer] = nil
 for other in pairs(otherHosts or {}) do send(other) end
 for _, member in ipairs(group) do
  send(member, member == player and "You joined the party." or "@" .. player.Name .. " joined the party.")
 end
end

function Party.start()
 if remote then return end
 remote = Instance.new("RemoteEvent")
 remote.Name = "ArenaParty"
 remote.OnServerEvent:Connect(request)
 Players.PlayerRemoving:Connect(function(player)
  leave(player)
  cooldowns[player], nextRequest[player] = nil, nil
  for _, cooldown in pairs(cooldowns) do cooldown[player] = nil end
 end)
 remote.Parent = Shared
end

return Party
