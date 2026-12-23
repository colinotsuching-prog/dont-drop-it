-- Real DataService methods, separate users and independent server sessions.
-- In-memory UpdateAsync transport: no production player records are touched.
local S=game.ServerScriptService.DontDropServer
local Http=game:GetService("HttpService")
local result={Passed=0,Failures={}}
local function check(name,ok,detail)if ok then result.Passed+=1 else result.Failures[#result.Failures+1]={Name=name,Detail=tostring(detail)}end end
local function copy(v)return v and Http:JSONDecode(Http:JSONEncode(v))or nil end
local store={Rows={},Calls=0,FailBefore=0,FailAfter=0,Delay=0}
function store:UpdateAsync(key,transform)
 self.Calls+=1
 if self.FailBefore>0 then self.FailBefore-=1;error("QA transient request failure")end
 local waitTime=self.Delay;if waitTime>0 then task.wait(waitTime)end
 local value=transform(copy(self.Rows[key]));if value==nil then return nil end
 self.Rows[key]=copy(value)
 if self.FailAfter>0 then self.FailAfter-=1;error("QA committed write response lost")end
 return copy(value)
end
local modules={};local packets={}
local function service()
 local source=S.DataService:Clone();source.Name="TemporaryPersistenceService"..tostring(#modules+1);source.Parent=S;modules[#modules+1]=source
 local D=require(source);D.Store=store;D.RetryDelays={0,0,0};D.SaveTimeout=2
 D.Remote={FireClient=function(_,p,_,packet)packets[p.UserId]=packet end}
 return D
end
local function player(id)return {UserId=id,Parent=true,SetAttribute=function()end}end
local a,b=player(70001001),player(70001002)
local ok,err=xpcall(function()
 local D=service();D.load(a);D.load(b)
 local da,db=D.Profiles[a].Data,D.Profiles[b].Data
 check("Each user receives an independent profile",da~=db and da.Owned~=db.Owned and da.Cosmetics~=db.Cosmetics and da.ScoreEffects~=db.ScoreEffects and da.Settings~=db.Settings)
 check("Each user has a distinct datastore key",store.Rows.u_70001001~=nil and store.Rows.u_70001002~=nil)
 check("Each loaded session has a unique lock",store.Rows.u_70001001.Lock.Session~=store.Rows.u_70001002.Lock.Session)
 da.Coins=1800;db.Coins=850;da.Owned.Overcharge=true;db.Owned.Curveball=true
 D.equip(a,"Overcharge");D.equip(b,"Curveball")
 check("Player A purchase debits only A",D.purchase(a,"Bubblegum").Status=="Purchased"and da.Coins==1550 and db.Coins==850)
 check("Player B purchase debits only B",D.purchase(b,"OceanBlue").Status=="Purchased"and db.Coins==600 and da.Coins==1550)
 check("Cosmetic inventory does not leak across users",not da.Cosmetics.OceanBlue and not db.Cosmetics.Bubblegum)
 check("Ability inventory does not leak across users",not da.Owned.Curveball and not db.Owned.Overcharge)
 D.equipSkin(a,"Bubblegum");D.equipSkin(b,"OceanBlue");D.setting(a,"SoundVolume",.25)
 check("Skin purchases do not grant effects",not D.equipScoreEffect(a,"Stormforge") and not D.equipScoreEffect(b,"GlacierChoir"))
 check("A effect purchase debits only A",D.purchaseScoreEffect(a,"GlacierChoir").Status=="Purchased" and da.Coins==750 and db.Coins==600)
 check("B effect purchase debits only B",D.purchaseScoreEffect(b,"Stormforge").Status=="Purchased" and db.Coins==350 and da.Coins==750)
 check("Only owned effects equip",D.equipScoreEffect(a,"GlacierChoir") and D.equipScoreEffect(b,"Stormforge") and da.Skin=="Bubblegum" and db.Skin=="OceanBlue")
 check("Unowned equip cannot use another player's inventory",not D.equipSkin(b,"Bubblegum") and not D.equipScoreEffect(a,"Stormforge") and not D.equipScoreEffect(b,"GlacierChoir"))
 check("Profiles carry the owner's equipped score effect",packets[a.UserId].ScoreEffect=="GlacierChoir" and packets[b.UserId].ScoreEffect=="Stormforge")
 check("Profiles are sent only to their owning player",packets[a.UserId].Coins==750 and packets[b.UserId].Coins==350 and packets[a.UserId].Equipped=="Overcharge"and packets[b.UserId].Equipped=="Curveball")
 packets[a.UserId].Owned.Curveball=true
 packets[a.UserId].ScoreEffects.Stormforge=true
 check("Profile packet tables cannot mutate server inventory",da.Owned.Curveball==nil and not D.equipScoreEffect(a,"Stormforge"))
 check("Ordinary playtesters do not get infinite gold",packets[a.UserId].UnlimitedGold==false and packets[b.UserId].UnlimitedGold==false)
 check("Leaving saves and releases A",D.release(a)and store.Rows.u_70001001.Lock==nil and D.Profiles[a]==nil)
 check("Leaving saves and releases B",D.release(b)and store.Rows.u_70001002.Lock==nil and D.Profiles[b]==nil)
 local E=service();E.load(a);E.load(b);da=E.Profiles[a].Data;db=E.Profiles[b].Data
 check("A rejoin restores its own currency and inventory",da.Coins==750 and da.Cosmetics.Bubblegum and not da.Cosmetics.OceanBlue)
 check("B rejoin restores its own currency and inventory",db.Coins==350 and db.Cosmetics.OceanBlue and not db.Cosmetics.Bubblegum)
 check("Each player's score effect survives rejoin",da.ScoreEffect=="GlacierChoir" and db.ScoreEffect=="Stormforge" and not da.ScoreEffects.Stormforge and not db.ScoreEffects.GlacierChoir)
 check("Equipment, passive and settings survive rejoin",da.Equipped=="Overcharge"and db.Equipped=="Curveball"and da.Skin=="Bubblegum"and db.Skin=="OceanBlue"and da.Settings.SoundVolume==.25 and da.Passive==nil)
 local before=store.Calls;da.Coins=711;store.FailBefore=1
 check("Transient save error retries successfully",E.save(a,false)and store.Calls>=before+2 and store.Rows.u_70001001.Coins==711 and E.Profiles[a].Writable)
 store.FailBefore=4;da.Coins=700
 check("Prolonged outage keeps recoverable data in memory",not E.save(a,false)and E.Profiles[a].Writable and not E.Profiles[a].SaveHealthy and da.Coins==700)
 check("New spending pauses until saving recovers",E.purchase(a,"Mint").Status=="Unavailable"and not da.Cosmetics.Mint)
 check("Later save recovers without losing progress",E.save(a,false)and E.Profiles[a].SaveHealthy and store.Rows.u_70001001.Coins==700)
 store.FailAfter=1;before=store.Calls
 check("Lost release response is idempotent",E.release(a)and store.Calls>=before+2 and store.Rows.u_70001001.Lock==nil and store.Rows.u_70001001.Coins==700)
 local F=service();F.load(a);da=F.Profiles[a].Data;da.Coins=650;store.Delay=.15
 local autosaveDone=false;task.spawn(function()F.save(a,false);autosaveDone=true end);task.wait(.03);da.Coins=612
 check("Leaving during autosave writes latest values",F.release(a)and autosaveDone and store.Rows.u_70001001.Coins==612 and store.Rows.u_70001001.Lock==nil)
 store.Delay=0
 local G=service();G.load(a);local snapshot=copy(store.Rows.u_70001001);store.Rows.u_70001001.Lock={Session="another-server",Time=os.time()};G.Profiles[a].Data.Coins=999
 check("Foreign session lock prevents overwrite",not G.save(a,false)and store.Rows.u_70001001.Coins==snapshot.Coins and not G.isLoaded(a))
 check("Lost lock blocks purchases and rewards",G.purchase(a,"Mint").Status=="Unavailable"and G.reward(a,{Hits=10},true)==nil)
 local H=service();local c=player(70001003);store.Rows.u_70001003={Version=3,Coins=789,Owned={DoubleJump=true},Cosmetics={Classic=true}}
 store.FailBefore=4;H.load(c)
 check("Failed load never overwrites saved progress",not H.isLoaded(c)and store.Rows.u_70001003.Coins==789)
 H.Profiles[c].Data.Coins=1;H.release(c)
 check("Leaving after failed load cannot save defaults",store.Rows.u_70001003.Coins==789)
 local I=service();local d=player(70001004);store.Delay=.12
 task.spawn(function()I.load(d)end);task.wait(.02);d.Parent=nil
 check("Leave during load waits then releases acquired lock",I.release(d)and store.Rows.u_70001004.Lock==nil and I.Profiles[d]==nil)
 store.Delay=0
 -- Server shutdown and PlayerRemoving may race; both use the same release path.
 local J=service();local e,f=player(70001005),player(70001006);J.load(e);J.load(f);J.Profiles[e].Data.Coins=321;J.Profiles[f].Data.Coins=654;store.Delay=.1
 task.spawn(function()J.release(e)end);J.shutdown();store.Delay=0
 check("Shutdown saves every remaining user separately",store.Rows.u_70001005.Coins==321 and store.Rows.u_70001006.Coins==654)
 check("Shutdown and leave race releases locks exactly once",store.Rows.u_70001005.Lock==nil and store.Rows.u_70001006.Lock==nil and next(J.Profiles)==nil)
 E.release(b)
 result.Keys={A=store.Rows.u_70001001.Coins,B=store.Rows.u_70001002.Coins,ShutdownA=store.Rows.u_70001005.Coins,ShutdownB=store.Rows.u_70001006.Coins}
end,debug.traceback)
if not ok then result.Failures[#result.Failures+1]={Name="Runtime",Detail=err}end
for _,module in ipairs(modules)do module:Destroy()end
workspace:SetAttribute("DontDropPlayerPersistenceQA",Http:JSONEncode(result))
