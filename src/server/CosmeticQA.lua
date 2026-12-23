-- Isolated contract test: real DataService methods with a temporary in-memory store.
local QA={}
function QA.run(check)
 local source=script.Parent.DataService:Clone();source.Name="CosmeticQASandbox";source.Parent=script.Parent
 local D=require(source);local H=game:GetService("HttpService");local C=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
 local attrs={};local p={UserId=880077,Parent=true,SetAttribute=function(_,k,v)attrs[k]=v end};local packets={};local saved={}
 local function copy(v)return H:JSONDecode(H:JSONEncode(v))end
 D.Remote={FireClient=function(_,_,kind,value)packets[#packets+1]=copy(value)end}
 D.Store={UpdateAsync=function(_,key,fn)local nextValue=fn(saved[key]and copy(saved[key]));if nextValue then saved[key]=copy(nextValue)end;return nextValue and copy(nextValue)end}
 local ok,err=xpcall(function()
  D.load(p);local d=D.Profiles[p].Data;d.Coins=10000
  check("Starter inventory has Classic and Riptide",d.Skin=="Classic" and d.Cosmetics.Classic and d.ScoreEffect=="Riptide" and d.ScoreEffects.Riptide)
  check("Unowned skin and score effect rejected",not D.equipSkin(p,"Galaxy") and not D.equipScoreEffect(p,"Eventide"))
  check("Invalid effect IDs have no side effects",not D.equipScoreEffect(p,1) and not D.equipScoreEffect(p,{Id="Eventide"}) and not D.equipScoreEffect(p,"Void") and d.ScoreEffect=="Riptide")
  check("Malformed cosmetic request rejected",D.purchase(p,{Id="Galaxy",Price=0}).Status=="Invalid")
  check("Unknown cosmetic request rejected",D.purchase(p,"NotReal").Status=="Invalid")
  local before=d.Coins;local bought=D.purchase(p,"Galaxy")
  check("Server catalog price debited once",bought.Status=="Purchased"and d.Coins==before-C.ById.Galaxy.Price and d.Cosmetics.Galaxy)
  check("Galaxy only unlocks a balloon",not d.ScoreEffects.Eventide and not D.equipScoreEffect(p,"Eventide") and d.ScoreEffect=="Riptide")
  before=d.Coins;check("Duplicate purchase does not debit",D.purchase(p,"Galaxy").Status=="Owned"and d.Coins==before)
  check("Balloon equipment leaves score effect unchanged",D.equipSkin(p,"Galaxy") and attrs.DDSkin=="Galaxy" and attrs.DDScoreEffect=="Riptide")
  check("Purchases require a real item in the requested category",D.purchase(p,"Stormforge").Status=="Invalid" and D.purchaseScoreEffect(p,"Galaxy").Status=="Invalid" and D.purchaseScoreEffect(p,{Id="Stormforge",Price=0}).Status=="Invalid" and d.Coins==before)
  local score=D.purchaseScoreEffect(p,"Stormforge")
  check("Only the server effect price is debited",score.Status=="Purchased" and score.Price==C.ScoreById.Stormforge.Price and d.Coins==before-score.Price)
  check("Effect purchase does not equip or unlock a balloon",d.ScoreEffects.Stormforge and not d.Cosmetics.Bubblegum and d.Skin=="Galaxy" and d.ScoreEffect=="Riptide")
  check("Purchase response names the effect",packets[#packets].Extra.Cosmetic.Id=="Stormforge" and packets[#packets].Extra.Cosmetic.Status=="Purchased")
  before=d.Coins
  check("Duplicate effect purchase does not debit",D.purchaseScoreEffect(p,"Stormforge").Status=="Owned" and d.Coins==before)
  check("Score equipment leaves balloon unchanged",D.equipScoreEffect(p,"Stormforge") and attrs.DDSkin=="Galaxy" and attrs.DDScoreEffect=="Stormforge")
  check("Effect is in the owner's profile",packets[#packets].ScoreEffect=="Stormforge" and packets[#packets].ScoreEffects.Stormforge)
  d.Coins=0;check("Insufficient coins cannot grant",D.purchase(p,"Golden").Status=="Insufficient" and D.purchaseScoreEffect(p,"Eventide").Status=="Insufficient" and not d.Cosmetics.Golden and not d.ScoreEffects.Eventide and d.Coins==0)
  d.Coins=6000;D.Profiles[p].Writable=false
  check("Unavailable saving blocks both purchases",D.purchase(p,"Golden").Status=="Unavailable" and D.purchaseScoreEffect(p,"Eventide").Status=="Unavailable" and d.Coins==6000)
  D.Profiles[p].Writable=true
  D.setting(p,"VFXQuality","Low");D.setting(p,"VFXIntensity",.35);D.setting(p,"ReducedFlashes",true);D.setting(p,"VFXQuality","invalid")
  check("VFX settings validate enum",d.Settings.VFXQuality=="Low"and d.Settings.VFXIntensity==.35 and d.Settings.ReducedFlashes)
  D.setting(p,"VFXIntensity",0/0);check("Non-finite settings ignored",d.Settings.VFXIntensity==.35)
  D.save(p,true);check("Save releases session lock",saved.u_880077.Lock==nil)
  D.Profiles[p]=nil;D.load(p);d=D.Profiles[p].Data
  check("Purchase and equipment survive save/load",d.Skin=="Galaxy" and d.ScoreEffect=="Stormforge" and d.Cosmetics.Galaxy and d.ScoreEffects.Stormforge and d.Coins==6000)
  check("Rejoin does not grant former bundles",not d.ScoreEffects.Eventide and not d.Cosmetics.Bubblegum)
  check("Visual settings survive save/load",d.Settings.VFXQuality=="Low"and d.Settings.ReducedFlashes)
  local update=D.Store.UpdateAsync;local overlap=true
  D.Store.UpdateAsync=function(store,key,fn)if overlap then overlap=false;task.wait(.15)end;return update(store,key,fn)end
  task.spawn(function()D.save(p,false)end);task.wait(.03);d.Coins=4321;D.save(p,true)
  check("Leave waits for autosave and saves latest inventory",saved.u_880077.Lock==nil and saved.u_880077.Coins==4321)
  D.Profiles[p]=nil;D.load(p)
  local migrated=D.sanitize({Cosmetics={Azure=true,Sunshine=true},Skin="Azure",Trail="Frost"})
  check("Legacy balloon ownership migrates",migrated.Cosmetics.OceanBlue and migrated.Cosmetics.LemonPop and migrated.Skin=="OceanBlue")
  check("Legacy trails migrate to owned score effects",migrated.ScoreEffects.GlacierChoir and migrated.ScoreEffects.Stormforge and migrated.ScoreEffect=="GlacierChoir")
  migrated.ScoreEffect="Stormforge"
  check("New selection overrides previous trail on next join",D.sanitize(migrated).ScoreEffect=="Stormforge")
  migrated.Cosmetics.Galaxy=true
  check("Migration runs once even on a later skin purchase",not D.sanitize(migrated).ScoreEffects.Eventide)
  local prior=D.sanitize({Version=3,Cosmetics={Galaxy=true,Bubblegum=true},Trail="Sakura",ScoreEffect="Eventide"})
  check("Previously equipped effect takes precedence over older trail",prior.ScoreEffect=="Eventide" and prior.ScoreEffects.Stormforge and D.sanitize(prior).ScoreEffect=="Eventide")
  local clean=D.sanitize({Coins=0/0,Skin="Golden",Trail="Golden",Cosmetics={},Trails={Golden=true},ScoreEffects={SolarVerdict=true},ScoreEffect="SolarVerdict"})
  check("Malformed save cannot grant unowned cosmetics",clean.Skin=="Classic" and clean.ScoreEffect=="Riptide" and not clean.ScoreEffects.SolarVerdict)
  saved.u_880077.Lock={Session="foreign-session",Time=os.time()};D.Profiles[p]=nil;D.load(p)
  check("Foreign session lock blocks writes",not D.Profiles[p].Writable and not D.canSpend(p))
 end,debug.traceback)
 D.Profiles[p]=nil;source:Destroy();if not ok then error(err)end
end
return QA
