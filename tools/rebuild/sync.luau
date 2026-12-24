-- Edit-mode sync. Reads changed sources from the local dev server and writes them into the open place.
local Http=game:GetService("HttpService")
local base="http://localhost:8791/"
local rows=Http:JSONDecode(Http:GetAsync(base..".locks/sync.json",true))
local made,changed=0,0
for _,row in rows do
 local parts=row.path:split(".")
 local node=game:GetService(parts[1])
 for i=2,#parts-1 do
  local child=node:FindFirstChild(parts[i])
  if not child then child=Instance.new("Folder");child.Name=parts[i];child.Parent=node end
  node=child
 end
 local name=parts[#parts]
 local script=node:FindFirstChild(name)
 if not script then script=Instance.new(row.class);script.Name=name;script.Parent=node;made+=1 end
 assert(script.ClassName==row.class,row.path)
 local source=Http:GetAsync(base..row.url,true)
 if script.Source~=source then script.Source=source;changed+=1 end
end
return ("%d files, %d new, %d changed"):format(#rows,made,changed)
