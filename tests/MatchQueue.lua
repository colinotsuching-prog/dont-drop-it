-- Run with ../tools/bin/luau tests/MatchQueue.lua from the project root.
local Queue=require("../src/server/MatchQueue")
local checks=0
local function check(value,label)
 assert(value,label)
 checks+=1
end
local function all() return true end
local function exceptOne(p) return p~=1 end
local q=Queue.new()
for _,bad in ipairs({-2,6,1.5,math.huge,-math.huge,0/0,"1",false,{}}) do
 check(not q:set(1,bad,10) and not q.Tickets[1],"Malformed ticket")
end
check(not q:set(1,nil,10),"Missing mode")
for mode=1,5 do
 q=Queue.new()
 local n=2*mode
 local label=mode.."v"..mode.." "
 for i=1,n do
  check(q:set(i,mode,10+i),label.."join")
  local ticket=q.Tickets[i]
  check(not q:set(i,mode,20+i) and q.Tickets[i]==ticket,label.."duplicate changed order")
  check(q:counts()[tostring(mode)]==i,label.."count")
  if i<n then check(not q:next(all),label.."started early") end
 end
 check(not q:next(exceptOne),label.."ineligible player counted")
 q:set(n+1,mode,40)
 local sub=q:next(exceptOne)
 check(sub and sub.Players[n]==n+1 and not sub.Sides[1],label.."missing replacement")
 local match=q:next(all)
 check(match.Mode==mode and match.Source=="Menu" and #match.Players==n,label.."size")
 check(not match.Sides[n+1],label.."oversubscribed")
 for i=1,n do
  check(match.Players[i]==i and match.Tickets[i]==q.Tickets[i],label.."first come, first served")
  check(match.Sides[i]==(i%2==1 and "A" or "B"),label.."wrong team")
 end
 check(q:set(1,-1,50) and not q:set(1,-1,51),label.."cancel")
 q:set(1,mode,52)
 check(q:next(all).Players[1]==2 and not q:next(all).Sides[1],label.."rejoined ahead of others")
end
q=Queue.new()
q:set(1,2,0)
q:set(2,1,1)
q:set(3,2,2)
q:set(4,1,3)
q:set(5,2,4)
q:set(6,2,5)
check(q:next(all).Mode==1,"Incomplete older group blocked earlier completed group")
q:set(2,3,6)
check(q:next(all).Mode==2 and q:counts()["1"]==1 and q:counts()["3"]==1,"Switch did not release old mode")
q:set(7,0,7)
check(q:next(all).Mode==2,"Practice skipped a complete match")
q:set(6,-1,8)
local practice=q:next(all)
check(practice.Mode==0 and #practice.Players==1 and practice.Players[1]==7 and next(practice.Sides)==nil,"Practice mixed with human queue")
print("PASS "..checks.." queue checks | 1v1 to 5v5, practice, FIFO, cancellation, switch, eligibility")
