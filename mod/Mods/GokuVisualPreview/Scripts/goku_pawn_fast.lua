-- Claude 2026-11-22 job 2195 SPAWN_HIDE (user 00:15 'olmadi' after 2194; log: 8 native parts hidden at the possession tick, no re-open lines,
--  yet the native body is still seen): the frames must come BEFORE the controller possesses the new flight pawn. A NotifyOnNewObject on the
--  BP_Player_C class (registered only once that class is loaded, so later instances are runtime spawns on the game thread; the callback
--  only queues ExecuteInGameThread, no UObject call inside it) hides the new pawn's own mesh parts at construction (visibility + hidden in
--  game, originals recorded for the snapshot / restore) and keeps them hidden every tick until it is possessed (then enable / consume as
--  before) or M.GIVEUP s pass (restored). Kill switch: Mods/GokuVisualPreview/spawn_hide.txt = off.
--  PAWN_PROBE: at every swap the PARKED pawn (ground Mannequin on takeoff, flight pawn on landing) and the new pawn are logged at +0 / +100 /
--  +300 ms (actor hidden, our mesh visible, number of VISIBLE native parts) so a video can be matched to the log; 'spawn->possess N ms'.
-- Claude 2026-11-21 job 2194 PAWN_FAST2 (user 23:5x: 'hala bozuk'; log 23:49-23:53): 2193 found '0 native parts' at every swap: the component
--  array of this UE4SS holds UObjects directly and x:get() on a UObject returns an invalid object instead of an error, so every part was
--  dropped. Now each element is tried as a UObject first (main.lua eachComponent rule). Pre-hidden parts also get SetHiddenInGame(true)
--  (original recorded, M.originalHidden for the snapshot). Cost (PERF 296-432 ms/min, 106 ms SLOW_LOOP = the first enable at load ran
--  inside this loop): the per-frame re-hide is gone (main.lua job 2194 HIDE_LOCK: hidden parts carry bHiddenInGame, so the game's
--  SetVisibility(true) on dash / teleport can no longer show them); the poll is 33 ms and compares the pawn ADDRESS (no name string)
--  except when it changed; the first enable after a load is left to the 120 ms loop (no hand-off before our hero was taken once).
-- Claude 2026-11-21 job 2193 PAWN_FAST (user: 'ucusa gecince oyunun ana karakteri anlik olarak cikip kapaniyor').
-- Cause (UE4SS.log 21:08:55 / 21:14:08 / 21:18:40 / 21:18:42): every takeoff the game SPAWNS A NEW flight pawn BP_Player_C (new number each
--  time: _2147476335, _2147470772, _2147463424 ...) with the game's own CC4 body / head / hair / beard and possesses it. GokuVisualPreview only
--  noticed the new pawn on its 120 ms LoopAsync poll + ExecuteInGameThread round, so the native body was on screen for up to ~8 frames until
--  enable() put our mesh on it ('PAWN GECISI ... -> BP_Player_C' then 'Goku acik' 2-3 ms later; the FORM_APPLY 140 ms later is only the
--  form re-check, the mesh is already ours). Landing goes back to the parked MannequinCharacter (snapshot resume, already ours). Mid-flight
--  FlashDash / teleport montages switch UPPERBODY / Head / Hair / Beard visible again ('ANIMASYONUN ACTIGI PARCA GIZLENDI', 21:09:59,
--  21:14:52), re-hidden only on the next 120 ms round.
-- Fix: a 16 ms game-thread loop (Travel.loop, native timer; no FindAllOf, no hook) compares controller.Pawn with our hero by NAME.
--  * New pawn our hero can take (main's player() check) and no parked snapshot: FIRST its own mesh components are hidden (their original
--    visibility is recorded here by component path), THEN main's handoff() runs enable() in the same frame. enable() asks M.original() so the
--    snapshot keeps the TRUE original visibility (F2 eski gorunus still brings the native look back) and M.consume() re-shows the main mesh
--    (now ours). enable() failing (e.g. the first takeoff after a load, anim class not ready) keeps the native parts hidden and is retried
--    every 50 ms; after M.GIVEUP s without success the parts are restored (never an invisible player) and the 120 ms loop's 2 s retry goes on.
--  * Parked pawn (landing): handoff() at once (snapshot resume), nothing pre-hidden.
--  * Our hero is the pawn: the parts enable() hid are re-hidden in the same frame if the game showed them (dash / teleport montages).
--  * Hero not selected (F2 / vanilla) or the Goku package not ready: pre-hidden parts restored, nothing else done. Map change: dropped
--    (objects die with the world, never touched). Every restore looks the component up again BY PATH (no old handle).
local M={STEP_MS=33,RETRY=.05,GIVEUP=3,SPAWN_CLASS='/Game/SuperheroFlight/Blueprints/Characters/BP_Player.BP_Player_C',
 SPAWN_FILE='Mods/GokuVisualPreview/spawn_hide.txt',PROBE_AT={0,.1,.3},PROBE_MAX=60,EQUIP={'wing','bow','arrow','sword','staff','weapon','energyball'}}
function M.equipment(name)name=tostring(name or''):lower();local part=name:match('%.([^%.]+)$')or name
 for _,w in ipairs(M.EQUIP)do if part:find(w,1,true)then return true end end;return false end
function M.new(o)
 -- o = {log, travel, valid, controller(), wanted(), ready(), menuOpen(), state(), parked(), eligible(pawn), handoff(), clock()}
 local log=o.log or function()end;local Travel=o.travel;local valid=o.valid;local clock=o.clock or os.clock
 local api={};local S={last=nil,lastAddr=nil,taken=false,actor=nil,vis={},hig={},count=0,since=nil,nextAt=0,logged={}}
 api.S=S
 local SP={reg=false,regAt=-1e9,armed=false,on=true,fileAt=-1e9,watch={},spawnedAt={},probes={},probeLines=0}
 api.SP=SP
 local function short(n)return tostring(n or'?'):match('([^%.:]+)$')or'?'end
 local function fname(x)local ok,v=pcall(function()return x:GetFullName()end);if ok and type(v)=='string'then return v end end
 function api.original(actorName,compName)if S.actor==actorName then return S.vis[compName]end end
 function api.originalHidden(actorName,compName)if S.actor==actorName then return S.hig[compName]end end
 function api.restore(reason)
  if not S.actor then return end;local back=0
  for path,v in pairs(S.vis)do local c=Travel.refind(path);if c and pcall(function()c:SetVisibility(v,false);if S.hig[path]~=nil then c:SetHiddenInGame(S.hig[path],false)end end)then back=back+1 end end
  log(string.format('PAWN_FAST restored %d native parts of %s (%s)',back,tostring(S.actor):match('([^%.:]+)$')or'?',reason))
  S.actor=nil;S.vis={};S.hig={};S.count=0;S.since=nil
 end
 -- enable() succeeded on actorName: the main mesh (now ours) gets its original visibility back; the record is dropped
 function api.consume(actorName,mainComponent)
  if S.actor~=actorName then return end
  local path=fname(mainComponent);local v=path and S.vis[path]
  if v~=nil then pcall(function()mainComponent:SetVisibility(v,false);local h=S.hig[path];if h~=nil then mainComponent:SetHiddenInGame(h,false)end end)end
  if SP.spawnedAt[actorName]then log(string.format('PAWN_FAST spawn->possess %s %.0f ms',short(actorName),(clock()-SP.spawnedAt[actorName])*1000));SP.spawnedAt[actorName]=nil end
  SP.watch[actorName]=nil
  if not S.logged[actorName]then S.logged[actorName]=true;log(string.format('PAWN_FAST %s: %d native parts hidden before our mesh (%.0f ms)',tostring(actorName):match('([^%.:]+)$')or'?',S.count,(clock()-(S.since or clock()))*1000))end
  S.actor=nil;S.vis={};S.hig={};S.count=0;S.since=nil
 end
 function api.drop()SP.watch={};SP.spawnedAt={};SP.probes={};S.actor=nil;S.vis={};S.hig={};S.count=0;S.since=nil;S.last=nil;S.nextAt=0 end
 local function preHide(pawn,name)
  if S.actor and S.actor~=name then api.restore('pawn changed')end
  S.actor=name;S.since=S.since or clock()
  for _,cn in ipairs({'SkeletalMeshComponent','StaticMeshComponent'})do
   local cls=StaticFindObject('/Script/Engine.'..cn)
   if valid(cls)then
    local ok,list=pcall(function()return pawn:K2_GetComponentsByClass(cls)end)
    local items={}
    local function add(x)if x==nil then return end;local okv,alive=pcall(function()return x:IsValid()end)
     if okv then if alive then items[#items+1]=x end;return end
     local okg,v=pcall(function()return x:get()end);if okg and v~=nil then items[#items+1]=v end end
    if ok and list then if type(list)=='table'and type(list.ForEach)~='function'then for _,x in pairs(list)do add(x)end
     else pcall(function()list:ForEach(function(_,x)add(x)end)end)end end
    for _,c in ipairs(items)do
     local path=valid(c)and fname(c)
     if path and not M.equipment(path)then
      local mesh;pcall(function()mesh=c:GetPropertyValue(cn=='SkeletalMeshComponent'and'SkeletalMesh'or'StaticMesh')end)
      local mp=valid(mesh)and fname(mesh)or''
      if not mp:find('/Game/Goku',1,true)then
       if S.vis[path]==nil then local vis=false;pcall(function()vis=c:IsVisible()end);S.vis[path]=vis;S.count=S.count+1
        local h;pcall(function()h=c:GetPropertyValue('bHiddenInGame')end);if type(h)=='boolean'then S.hig[path]=h end end
       pcall(function()c:SetVisibility(false,false);c:SetHiddenInGame(true,false)end)
      end
     end
    end
   end
  end
 end
 local function nativeVisible(actor)
  local nat,ours=0,0
  for _,cn in ipairs({'SkeletalMeshComponent','StaticMeshComponent'})do
   local cls=StaticFindObject('/Script/Engine.'..cn)
   if valid(cls)then local ok,list=pcall(function()return actor:K2_GetComponentsByClass(cls)end)
    local function one(c)local okv,alive=pcall(function()return c:IsValid()end);if not okv then local okg,v=pcall(function()return c:get()end);if okg then c=v end;okv,alive=pcall(function()return c:IsValid()end)end
     if not(okv and alive)then return end;local path=fname(c)or'';if M.equipment(path)then return end
     local vis,hig=false,false;pcall(function()vis=c:IsVisible()end);pcall(function()hig=c:GetPropertyValue('bHiddenInGame')==true end)
     if vis and not hig then local mesh;pcall(function()mesh=c:GetPropertyValue(cn=='SkeletalMeshComponent'and'SkeletalMesh'or'StaticMesh')end)
      if(valid(mesh)and fname(mesh)or''):find('/Game/Goku',1,true)then ours=ours+1 else nat=nat+1 end end end
    if ok and list then if type(list)=='table'and type(list.ForEach)~='function'then for _,x in pairs(list)do one(x)end else pcall(function()list:ForEach(function(_,x)one(x)end)end)end end
   end
  end
  return nat,ours
 end
 local function probeNow(name,label,dt)
  if SP.probeLines>=M.PROBE_MAX then return end
  local a=Travel.refind(name);SP.probeLines=SP.probeLines+1
  if not a then log(string.format('PAWN_PROBE %s %s +%.0fms gone',label,short(name),dt*1000));return end
  local hid=false;pcall(function()hid=a:GetPropertyValue('bHidden')==true end)
  local nat,ours=nativeVisible(a)
  log(string.format('PAWN_PROBE %s %s +%.0fms actorHidden=%s visibleNative=%d visibleOurs=%d',label,short(name),dt*1000,tostring(hid),nat,ours))
 end
 local function probe(name,label)if name and SP.probeLines<M.PROBE_MAX then SP.probes[#SP.probes+1]={name=name,label=label,t0=clock(),i=1}end end
 local function runProbes()
  if #SP.probes==0 then return end
  local now=clock();local keep={}
  for _,p in ipairs(SP.probes)do
   while p.i<=#M.PROBE_AT and now-p.t0>=M.PROBE_AT[p.i]do pcall(probeNow,p.name,p.label,now-p.t0);p.i=p.i+1 end
   if p.i<=#M.PROBE_AT then keep[#keep+1]=p end
  end
  SP.probes=keep
 end
 -- game thread: a new BP_Player_C instance (queued by the NotifyOnNewObject callback)
 local function spawnStep(obj,pass)
  if not SP.armed then return end
  if not valid(obj)then return end
  local name=fname(obj);if not name or name:find('Default__',1,true)or not name:find(':PersistentLevel.',1,true)then return end
  local st=o.state();if st and st.actorName==name then return end
  local first=SP.spawnedAt[name]==nil
  if first then local nat=0;pcall(function()nat=nativeVisible(obj)end);SP.spawnedAt[name]=clock();SP.firstNat=nat end
  preHide(obj,name);SP.watch[name]=clock()+M.GIVEUP
  if first then log(string.format('PAWN_FAST spawn %s: %d native parts hidden at construction (visible before: %d)',short(name),S.count,SP.firstNat or 0))end
  if pass<3 then pcall(ExecuteInGameThread,function()local ok,e=pcall(spawnStep,obj,pass+1);if not ok then log('PAWN_FAST spawn step '..tostring(e))end end)end
 end
 local function onNew(obj) -- NO UObject call here (may not be the game thread): only a flag and a queued game-thread step
  if not SP.armed then return end
  pcall(ExecuteInGameThread,function()local ok,e=pcall(spawnStep,obj,1);if not ok then log('PAWN_FAST spawn step '..tostring(e))end end)
 end
 local function spawnTick(now)
  if now-SP.fileAt>=2 or now<SP.fileAt then SP.fileAt=now;local f=io.open(M.SPAWN_FILE,'r');local v=f and f:read('*l');if f then f:close()end;SP.on=not(type(v)=='string'and v:lower():match('^%s*off'))end
  SP.armed=SP.on and S.taken and o.ready()and o.wanted()and not(Travel.blocked and Travel.blocked())
  if SP.on and not SP.reg and S.taken and now-SP.regAt>=5 and type(NotifyOnNewObject)=='function'then
   SP.regAt=now
   local cls=StaticFindObject(M.SPAWN_CLASS)
   if valid(cls)then -- class loaded: later instances are runtime spawns
    local ok,e=pcall(NotifyOnNewObject,M.SPAWN_CLASS,onNew)
    SP.reg=ok;log('PAWN_FAST spawn watch '..(ok and'on (NotifyOnNewObject BP_Player_C)'or('unavailable: '..tostring(e))))
   end
  end
  for name,deadline in pairs(SP.watch)do
   if S.actor~=name then SP.watch[name]=nil
   elseif now>=deadline then SP.watch[name]=nil;api.restore('spawned pawn not possessed in '..M.GIVEUP..' s')
   else local a=Travel.refind(name);if a then preHide(a,name)else SP.watch[name]=nil;S.actor=nil;S.vis={};S.hig={};S.count=0;S.since=nil end end
  end
 end
 local function addr(x)local ok,a=pcall(function()return x:GetAddress()end);if ok and a~=nil then return a end end
 function api.tick()
  local now0=clock();pcall(spawnTick,now0);runProbes()
  if not o.ready()or not o.wanted()then if S.actor then api.restore('hero off')end;S.last=nil;S.lastAddr=nil;return end
  local pc=o.controller();if not valid(pc)then return end
  local pawn;pcall(function()pawn=pc.Pawn end);if pawn==nil then return end
  local a=addr(pawn)
  if a~=nil and a==S.lastAddr and not(S.actor and not SP.watch[S.actor])then return end -- same pawn as last time (a watched spawn is handled in spawnTick)
  if not valid(pawn)then return end
  local name=fname(pawn);if not name then return end
  local st=o.state()
  if st and st.actorName==name then
   S.taken=true
   if S.actor==name then api.consume(name,st.component)end
   S.last=name;S.lastAddr=a;return
  end
  if not S.taken then S.lastAddr=nil;return end -- the first enable after a load stays in main's 120 ms loop (heavy, once)
  if name~=S.last then S.last=name;S.nextAt=0 end
  S.lastAddr=nil
  local dying=false;pcall(function()dying=pawn:IsActorBeingDestroyed()end);if dying then return end
  local now=clock();if now<S.nextAt then return end
  if o.menuOpen()then return end
  if not o.eligible(pawn)then if S.actor==name then api.restore('unsupported pawn')end;S.nextAt=now+1;return end
  local parked=o.parked()
  if not(parked and parked[name])then
   if S.actor==name and S.since and now-S.since>=M.GIVEUP then api.restore('our mesh not ready after '..M.GIVEUP..' s');S.nextAt=now+2;return end
   preHide(pawn,name)
  end
  if st then log('PAWN GECISI: '..tostring(st.actorName)..' -> '..name..' (33 ms)');probe(st.actorName,'parked');probe(name,'new')end
  o.handoff()
  local after=o.state()
  if not(after and after.actorName==name)then S.nextAt=now+M.RETRY end
 end
 function api.start()
  if api.started then return end;api.started=true
  Travel.listen(api.drop)
  Travel.loop(M.STEP_MS,function()local ok,e=pcall(api.tick);if not ok then if S.err~=tostring(e)then S.err=tostring(e);log('PAWN_FAST error '..S.err)end;pcall(api.restore,'error')end end,'goku_pawn_fast')
  log('PAWN_FAST on (spawn watch + 33 ms address poll; PAWN_PROBE at swaps)')
 end
 return api
end
return M
