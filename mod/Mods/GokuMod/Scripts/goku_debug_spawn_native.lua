local Catalog=require('goku_debug_catalog')
local Core=require('goku_debug_spawn_core')
local Travel=require('goku_travel_guard')
local Companions=require('goku_companions') -- COMPANIONS
local M={};local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function set(o,k,v)if prop(o,k)~=v then o:SetPropertyValue(k,v)end end
function M.new(helpers,log,hooks)
 local rows={};for _,r in ipairs(Catalog)do rows[r.id]=r end
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local ai=StaticFindObject('/Script/AIModule.Default__AIBlueprintHelperLibrary')
 local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')
 local cache,refs={},{};local retention;local lastNow=0
 local comp=Companions.new(helpers,log,hooks or{}) -- COMPANIONS
 local function load(path)
  if valid(cache[path])then return cache[path]end
  local c=StaticFindObject(path)
  if not valid(c)then assert(valid(registry),'NPC yukleyici hazir degil');local package,n=path:match('^(.*)%.([^%.]+)$');c=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName('BlueprintGeneratedClass')})end
  assert(valid(c),'NPC sinifi yuklenemedi')
  if not valid(retention)then local class=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(class));local outer=class:GetOuter();assert(valid(outer));retention=StaticConstructObject(class,outer,FName('GokuDebugSpawnClasses'),0x80,0,false,false,nil);assert(valid(retention))end
  refs[#refs+1]=c;cache[path]=c
  if #refs>32 then local old=table.remove(refs,1);for k,v in pairs(cache)do if v==old then cache[k]=nil end end end
  retention:SetPropertyValue('Objects',refs);return c
 end
 -- CLAUDE 1721 SPAWN_CTX (PERF 20.11: goku_debug_spawn_native 3.2-5.2 s / 60 s): the 50 ms spawner round read the player context
 --  3x (now() + context() + running(), ~13 engine calls each) while any NPC / companion it spawned is alive. Inside one round the
 --  first answer is reused (same game-thread callback, same frame); outside a round context() reads it fresh as before.
 local memoOn,memo=false,nil
 local function contextNow()
  if Travel.blocked()then return end
  local pc=helpers.GetPlayerController();if not valid(pc)then return end
  local w=pc:GetWorld();local pawn=pc:K2_GetPawn()
  if not valid(w)or not valid(pawn)or pawn:IsActorBeingDestroyed()then return end
  local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
  if not valid(prop(owner,'SaveBuffer'))then return end
  local p=pawn:K2_GetActorLocation();local r=pawn:K2_GetActorRotation()
  return {pc=pc,pawn=pawn,world=w:GetFullName(),pos={X=p.X,Y=p.Y,Z=p.Z},yaw=tonumber(r.Yaw)or 0}
 end
 local function context()
  if memoOn and memo~=nil then return memo or nil end
  local c=contextNow();if memoOn then memo=c or false end;return c
 end
 -- CLAUDE 1721: the photo-mode answer of this state's 50 ms scheduler round (<= 0.2 s old, like job 1572); no fresh round -> marker read
 local function photoNow()local t=os.clock();local at=Travel.camAt;if type(at)=='number'and t>=at and t-at<.2 then return Travel.photoCache==true end;return Travel.photoActive()end
 local function same(a,world)local w=valid(a)and a:GetWorld();return valid(w)and w:GetFullName()==world end
 local function now()local ctx=context();if ctx then lastNow=gs:GetRealTimeSeconds(ctx.pc)end;return lastNow end
 local function controller(a,friend,aggro) -- job 1350: aggro = the player pawn for an enemy DB character
  local c=a:GetController();if not valid(c)then a:SpawnDefaultController();c=a:GetController()end
  assert(valid(c),'NPC AI denetleyicisi baslamadi')
  set(c,'realm?',friend);set(c,'gaurd',friend);set(c,'AIAllies',false)
  c:SetPropertyValue('SeenActor',nil);a:SetPropertyValue('SeenActorAI',nil)
  c:StopMovement();if not valid(ai)then ai=StaticFindObject('/Script/AIModule.Default__AIBlueprintHelperLibrary')end
  local bb=valid(ai)and ai:GetBlackboard(c)
  if valid(bb)then bb:SetValueAsBool(FName('CanSeePlayer'),false);bb:SetValueAsBool(FName('CanSeeAI'),false);bb:ClearValue(FName('AIReference'))end
  if aggro and not friend and valid(bb)and valid(aggro)then pcall(function()bb:SetValueAsBool(FName('CanSeePlayer'),true);bb:SetValueAsBool(FName('Agro'),true);bb:SetValueAsObject(FName('AIReference'),aggro)end)end
  return c
 end
 local function spawn(b,index,count,ctx)
  local live=context();assert(live and not Travel.blocked()and live.world==ctx.world,'Dunya degisti')
  assert(valid(gs)and valid(sys),'NPC olusturma sistemi hazir degil')
  local friend=b.team=='friend';local hero=b.hero and comp.plan(b,function(id)local r=rows[id];if r then return load(r.class_path),r end end) -- COMPANIONS
  local row=hero and hero.template or assert(rows[b.id]);local class=load(row.class_path)
  local control=load('/Game/AdvancedLocomotionV3/AI_Logic/Dajir_Logic/'..(friend and'Realm_Controller_Child.Realm_Controller_Child_C'or'Dajir_Controller.Dajir_Controller_C'))
  local columns=math.ceil(math.sqrt(count));local col=(index-1)%columns;local line=math.floor((index-1)/columns)
  local y=math.rad(ctx.yaw);local forward=b.distance*100+line*350;local right=(col-(columns-1)/2)*350
  local p={X=ctx.pos.X+math.cos(y)*forward-math.sin(y)*right,Y=ctx.pos.Y+math.sin(y)*forward+math.cos(y)*right,Z=ctx.pos.Z+150}
  -- Snap the capsule to terrain where available; sky/space preserves native falling/flying.
  local hit={};local ok,yes=pcall(function()return sys:LineTraceSingle(live.pc,{X=p.X,Y=p.Y,Z=p.Z+3000},{X=p.X,Y=p.Y,Z=p.Z-10000},0,false,{live.pawn},0,hit,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)end)
  if ok and yes and hit.ImpactPoint and tonumber(hit.ImpactPoint.Z)then p.Z=hit.ImpactPoint.Z+120 end
  local angle=math.rad(ctx.yaw+180)/2;local tr={Translation=p,Rotation={X=0,Y=0,Z=math.sin(angle),W=math.cos(angle)},Scale3D={X=1,Y=1,Z=1}}
  local a=gs:BeginDeferredActorSpawnFromClass(live.pc,class,tr,2,nil);assert(valid(a),'NPC olusturulamadi')
  local c
  local success,e=pcall(function()
   if ok and yes and hit.ImpactPoint and tonumber(hit.ImpactPoint.Z)then
    local cap=prop(a,'CapsuleComponent');if valid(cap)then tr.Translation.Z=hit.ImpactPoint.Z+cap:GetScaledCapsuleHalfHeight()+5 end
   end
   a:SetPropertyValue('RealmAlly',friend);a:SetPropertyValue('AREA','');a:SetPropertyValue('AIControllerClass',control);a:SetPropertyValue('AutoPossessAI',3)
   local tags={};local native=prop(a,'Tags')
   local function add(v)local ok,x=pcall(function()return v:get()end);if ok then v=x end;local n=type(v)=='string'and v or v:ToString();local key=n:lower();if key~='enemy'and key~='player'and key~='ally'then tags[#tags+1]=FName(n)end end
   if type(native)=='table'then for _,v in ipairs(native)do add(v)end elseif native then native:ForEach(function(_,v)add(v)end)end
   tags[#tags+1]=FName('GokuDebugSpawn');tags[#tags+1]=FName(friend and'ally'or'enemy');tags[#tags+1]=FName('attackable');a:SetPropertyValue('Tags',tags)
   if hero then comp.before(a,hero,friend);tags[#tags+1]=FName('GokuCompanion');tags[#tags+1]=FName('GokuNpcPowerTier_v2_1000');a:SetPropertyValue('Tags',tags)end -- COMPANIONS2 NPC_POWER skips companions
   gs:FinishSpawningActor(a,tr);assert(not Travel.blocked()and same(a,ctx.world)and not a:IsActorBeingDestroyed(),'NPC baslatilamadi / dunya degisti')
   a:SetPropertyValue('RealmAlly',friend);c=controller(a,friend,hero and live.pawn);a:SetLifeSpan(900);c:SetLifeSpan(900)
   if hero then comp.after(a,c,hero,friend)end
  end)
  if not success then if not Travel.blocked()and same(a,ctx.world)then local own=a:GetController();a:K2_DestroyActor();if valid(own)then own:K2_DestroyActor()end end;error(e)end
  return {actor=a,controller=c,world=ctx.world,key=a:GetFullName(),team=b.team,title=hero and hero.skin.title or row.title} -- SPAWN_DELETE_LIST
 end
 local ops={known=function(id)return rows[id]~=nil or comp.known(id)end,context=context,now=now,spawn=spawn,log=log}
 function ops.running()local c=context();return c and not gs:IsGamePaused(c.pc)and not photoNow()end -- CLAUDE 1721: was Travel.photoActive()
 function ops.alive(o)
  if o.team=='friend'and same(o.actor,o.world)then pcall(comp.friendlyApply,o.actor)end -- COMPANION_MENU friendly-fire switch for every friend
  if not same(o.actor,o.world)then return false end
  do local ok,dying=pcall(function()return o.actor:IsActorBeingDestroyed()end);if not ok or dying==true then return false end end -- job 1357
  if comp.managedAlive then local okM,m=pcall(comp.managedAlive,o.actor);if okM and m then return true end end -- job 1441: a companion goku_companions still runs (back from 0 by DR / senzu / IKINCI SANS) gets no 12 s death lifespan
  local h=tonumber(prop(o.actor,'Health'));if h and h<=0 then o.actor:SetLifeSpan(12);if valid(o.controller)then o.controller:SetLifeSpan(12)end;return false end;return true
 end
 function ops.remove(o)
  if not same(o.actor,o.world)then return end
  pcall(function()if comp.forget then comp.forget(o.actor)end end) -- job 1441: deleted from the list = no safety respawn
  if valid(o.controller)then o.controller:StopMovement()end;o.actor:K2_DestroyActor()
  if valid(o.controller)and same(o.controller,o.world)then o.controller:K2_DestroyActor()end
 end
 -- COMPANION_TRAVEL (user 01.11 11:14): friends taken along through fast travel / map change - remembered before the old world goes
 -- (Lua tables only, no game calls inside the LoadMap hook), spawned again as friends 4 s after the player is back in a ready world.
 local travelers,travelAt
 local core=Core.new(ops);Travel.listen(function()if comp.roster and #comp.roster>0 then travelers=comp.roster;travelAt=nil end;comp.roster={};core.reset();comp.reset();cache={};refs={};if valid(retention)then retention:SetPropertyValue('Objects',{})end end)
 local started=false
 local compError
 function core.startTimer()if started then return end;started=true;Travel.loop(33,function()local ok,e=pcall(comp.tick);if not ok and tostring(e)~=compError then compError=tostring(e);log('COMPANION '..compError)end end);Travel.loop(50,function()memoOn=true;memo=nil;local ok,e=pcall(core.tick);memoOn=false;memo=nil;if not ok then core.stop();log('DEBUG_SPAWN '..tostring(e))end end) -- CLAUDE 1721 SPAWN_CTX
  Travel.loop(500,function()
   if not travelers or Travel.blocked()or not context()then return end
   if not travelAt then travelAt=os.time()+4;return end
   if os.time()<travelAt then return end
   local list=travelers;travelers=nil;local n=0
   for _,t in ipairs(list)do local ok,e=pcall(function()core.configure(t);core.setTeam('friend');core.once()end);if ok then n=n+1 else log('COMPANION_TRAVEL '..tostring(t.title)..': '..tostring(e))end end
   log('COMPANION_TRAVEL '..n..'/'..#list..' yoldas yeni dunyada geri geliyor')
  end)
 end
 core.catalog=Catalog;core.companions=comp;return core
end
return M
