-- Studio packs every SurfaceAppearance's maps into a TexturePack upload; copies that miss
-- it can be blank in a published game. Uploads are rate limited, and each copy asks for its
-- own. So: retry one copy of each set ("retry"), save, then share the packed one ("share").
-- Scripts can't read TexturePack, so tools/rebuild/pack_report.py reads it from the saved
-- file and writes tools/rebuild/pack_todo.json.
local Http=game:GetService("HttpService")
return function(mode,pause)
 local todo=Http:JSONDecode(Http:GetAsync("http://localhost:8791/tools/rebuild/pack_todo.json",true))
 local function key(s)
  local t={}
  for _,p in {"ColorMap","NormalMap","RoughnessMap","MetalnessMap"}do table.insert(t,(s[p]:match("%d+$")or""))end
  table.insert(t,tostring(s.AlphaMode.Value));return table.concat(t,"|")
 end
 local sets={}
 for i,d in game:GetDescendants()do
  if i%5000==0 then task.wait()end
  local ok,is=pcall(d.IsA,d,"SurfaceAppearance")
  if ok and is then local k=key(d);sets[k]=sets[k]or{};table.insert(sets[k],d)end
 end
 local n,lost=0,0
 for k,info in todo do
  local list=sets[k]
  if not list then lost+=1;continue end
  if mode=="retry"and info.packed==0 then
   local s=list[1];local map=s.ColorMap
   s.ColorMap="";task.wait();s.ColorMap=map
   n+=1;task.wait(pause or 3)
  elseif mode=="share"and info.packed>0 then
   -- find the packed copy by the parent path the report gives
   local from
   for _,s in list do if s.Parent:GetFullName()==info.path then from=s break end end
   if not from then lost+=1;continue end
   for _,s in list do
    if s~=from then
     local c=from:Clone();c.Name=s.Name;c.Color=s.Color;c.Parent=s.Parent;s:Destroy();n+=1
    end
   end
  end
 end
 return ("%s: %d done, %d sets not found"):format(mode,n,lost)
end
