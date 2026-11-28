-- Claude 2026-11-14 job 1492 SKILL_PRELOAD (user: 'bunlarin aynisi ekledigimiz diger skillerde de oluyor' - the Kamehameha charge freeze
--  of job 1490 also happens with the other skills). One rule for every skill module of this Lua state: an asset is NEVER loaded inside a
--  skill's input / charge / fire path. M.get(path,class) only looks (cache -> StaticFindObject) and, when the asset is not resident, puts
--  it in the queue and returns nil (the caller skips that FX / clip this time). The queue is loaded HERE, one asset per STEP seconds, only
--  while the player is idle (no montage on the pawn or its PlayerReference, no photo / camera mode, >= SETTLE s after a world load), and
--  every loaded or found asset is kept alive in one ObjectLibrary (ASSET_RETAIN pattern) so the garbage collector never drops it (a dropped
--  asset meant a new blocking load at a later use = the 'now and then' freezes). Same file in GokuKameMenu and GokuMod (separate Lua
--  states, separate queue and keeper each). Log: SKILL_PRELOAD (<state>).
local M={queue={},queued={},done={},cache={},held={},heldSet={},STEP=.25,SETTLE=6,n=0,ms=0,maxMs=0,maxPath=nil,missing=0,tag='?'}
local log=function()end
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function short(p)return tostring(p):match('[^%./]+$')or tostring(p)end
M.short=short
-- Claude 2026-11-19 job 1680 PRELOAD_DEFER (user 22:13 'takilma'; UE4SS.log 22:13:22 'loaded A_Shenron_Idle 3504 ms (idle)'): UE4SS 3.0.1 has no
--  async load for Lua, so one big asset in the idle queue still stalls the game for its whole load. A background entry (want without front)
--  whose path is DEFERRED is no longer loaded at session start; it is loaded only when a skill really asks for it (get / want front, e.g.
--  Shenron at 5+ dragon balls). Deferred = M.DEFER (A_Shenron_Idle) + every asset whose idle load took more than M.SLOW_MS once - those
--  are remembered in Mods/<state>/skill_preload_defer.txt (one path per line; delete the file = preload everything again).
M.DEFER={['/Game/GokuShenron/Anim/A_Shenron_Idle.A_Shenron_Idle']=true};M.SLOW_MS=300;M.deferred=0
local deferRead=false
-- Claude 2026-11-20 job 1810 PRELOAD_PIN / PRELOAD_URGENT / PRELOAD_SPREAD (UE4SS.log 20.11 21:05:06: the first Kamehameha detonation of the
--  session had no atomic cloud ('Native town atomic system unavailable') and no shock sphere ('KAME_SHOCK sphere assets missing'):
--  NS_Atomic_Bomb_Emitter_System, SM_ShockSphere, Explosion_Space / Explosion_Shockwave had once taken > SLOW_MS, so job 1680 put them in
--  skill_preload_defer.txt; the charge asked for them (front), but the queue only loads while the player is idle - the charge / beam
--  montage kept it busy until after the detonation, then NS_Atomic_Bomb_Emitter_System loaded (533 ms) right after the blast):
--  * M.pin(path, class): an asset a skill cannot do without (detonation FX, shock sphere, blast sounds). Never deferred (the defer file
--    is ignored for it, never written for it), queued first at the session start, so it is resident long before the first shot;
--  * urgent: a pinned asset that a skill asks for (get / want front) after the start is loaded at the next step even while the player is
--    busy (charging), one per URGENT_GAP s - the charge is the last moment before the detonation needs it;
--  * spread: the background (not front) queue waits SPREAD x the last load's time after every real load, and stops while the loads of
--    the last 60 s add up to MINUTE_MS (front / urgent entries are not held back), so the idle preload no longer puts seconds of loading
--    into one minute. Already resident assets ('kept') cost nothing and are not held back.
M.PIN={};M.URGENT_GAP=.5;M.SPREAD=4;M.MINUTE_MS=1500;M.recent={};M.urgentN=0
-- CLAUDE 1840 PRELOAD_GAMEGATE (user 20.11 'oyun su an cok takiliyor normal mi?'; UE4SS.log 20.11 22:14:36-22:15:37: PERF goku_skill_preload
--  5723 ms/28 (GokuMod, SV_Summon 5501 ms - in the MAIN MENU) then 5391 ms/240 (GokuKameMenu) + 2653 ms/237 (GokuMod) in the first minute
--  of play, while the loads themselves added up to only ~700 ms ('queue empty ... 702 ms of loading'): every 0.25 s tick with a waiting
--  queue paid the engine checks (player / montage state, residency look-up) = 11-33 ms per tick, and BOTH Lua states had their own
--  1500 ms / 60 s budget (3 s per minute together):
--  * menu (no pawn yet, or the main-menu DefaultPawn): background entries load one per STEP with NO spread pause and NO minute cap - the
--    main menu is the cheap moment, the queue should be empty before the player can move;
--  * gameplay: one background entry (loaded OR already resident) per GAME_GAP s at most, after a real load SPREAD x its time, and between
--    two steps the tick returns BEFORE any engine call (no idle check, no StaticFindObject); MINUTE_MS is now per Lua state 750 ms, so
--    GokuKameMenu + GokuMod together stay <= 1500 ms per 60 s;
--  * front (a skill asked) and urgent pinned entries are never held back (unchanged), deferred ones stay deferred (unchanged);
--  * SKILL_PRELOAD_PERF (<state>) 60 s: ticks / waited / idle-check / residency / loads / keep ms - one line per 60 s while it costs
--    more than PERF_MS (max 30 lines), so the next log shows where the time goes.
M.MINUTE_MS=750;M.GAME_GAP=1;M.inGame=true;M.PERF_MS=150;M.pf={ticks=0,gated=0,idleMs=0,findMs=0,loadMs=0,keepMs=0,getN=0,getMiss=0,getMs=0,getSkip=0}
-- CLAUDE 2431 PRELOAD_PACE (user 23.11 01:37 'simdiki takilmalarin sebebi ne'; UE4SS.log 01:35:48 SKILL_PRELOAD_PERF 'loads 4447 ... gameplay,
--  120 queued'): the session start still had 120 background assets left when play began, drained in GAMEPLAY one per ~1 s (each load
--  is a blocking LoadObject on the game thread, up to ~100 ms). Now in gameplay: one background entry per GAME_GAP = 2 s (was 1 s) and at
--  most MINUTE_MS = 400 ms of loading per 60 s per Lua state (was 750); while the native Ki skill menu is on screen (GokuKameMenu main.lua
--  sets _G.GokuKiMenuShown, at most KI_MENU_FRESH s old) the queue runs at menu speed (one per STEP, no spread / cap) - a menu is the cheap
--  moment. Front (a skill asked) / urgent pinned entries, deferral, pins and the main-menu full speed are unchanged.
M.MINUTE_MS=400;M.GAME_GAP=2;M.KI_MENU_FRESH=1
-- CLAUDE 1950 PRELOAD_NOMISS (user 21.11 'oyun ara sira takiliyor ve kamehameha sarj almak icin bastigimda hafif bir sey takiliyor';
--  UE4SS.log 21.11 00:27:50-00:28:03): in this UE4SS build a StaticFindObject that does NOT find the object (asset not loaded yet) costs
--  15-40 ms on the game thread, a hit well under 1 ms: SKILL_PRELOAD_PERF 00:28:59 'residency 693' for ~75 checks (~9 ms each) and
--  00:29:59 'residency 957' for ~53 (~18 ms each); 'loads 909' with ~23 loads that themselves took 2-3 ms each = ~37 ms of lookup per
--  load. The Kamehameha charge start asks M.get for ~14 detonation sounds (kamehameha_blast_feedback.prepare); while the 10 nuclear
--  variants were still queued every charge paid one miss each: 'SLOW_LOOP kamehameha_runtime 234 ms' (00:27:50), '146 ms' (00:28:00),
--  FACE_GAP 182 / 250 ms at the orb start; the charges after 00:29 (all resident) had no gap at all. Now:
--  * M.get / M.has: a queued path is looked up at most ONCE (q.looked) and at most one such first look-up per LOOK_GAP s in this Lua state
--    (a pinned path always gets its one look-up); otherwise nil at once (the caller skips that FX this time, as before) and the entry is
--    moved to the front as before (the idle step then finds / loads it). A path whose idle
--    load found nothing (cache false) is looked up again at most every FALSE_GAP s (was: every call);
--  * tick: a background head that was just found not resident is not looked up again for MISS_TTL s (was: every gated step), and the load
--    step of an entry known to be missing goes straight to the registry GetAsset (it returns the object when it is resident) - one lookup
--    instead of two or three per asset;
--  * SKILL_PRELOAD_PERF adds 'get' (look-ups / misses / ms / skipped). Order, pins, urgency, spread and the minute cap are unchanged.
M.NOMISS=true;M.LOOK_GAP=.5;M.FALSE_GAP=30;M.MISS_TTL=2;M.lookAt=-1e9
-- CLAUDE 2160 PRELOAD_NOFIND (user 21.11 'dururken bile ~3 saniyede bir donuyor, eskiden donmuyordu'; UE4SS.log 21.11 13:10:54-13:15:01:
--  168 queued (45 pinned, 35 of them the job 2130/2131 Dragon Ball clips, loaded first), only ~8 loaded in the menu, the other ~120
--  drained in GAMEPLAY one per ~2.5 s; SKILL_PRELOAD_PERF 'residency 772 / 499 / 521 / 801' ms per 60 s against 'loads 56 / 21 / 18 / 23'
--  = ~25 ms per background step, every ~2.5 s, until 'queue empty' at 13:15:01): the residency StaticFindObject of the background head
--  is a MISS for an asset not loaded yet (15-40 ms in this UE4SS build, job 1950), while the registry GetAsset that loads it took 0-2 ms.
--  Now a queued entry with a known class never pays that look-up: the step goes straight to the registry GetAsset (it returns the object
--  at once when it is already resident), in the menu and in gameplay. Order, pins, urgency, gates, spread and the minute cap unchanged.
M.NOFIND=true
local function deferFile()return'Mods/'..tostring(M.tag)..'/skill_preload_defer.txt'end
local function readDefer()
 if deferRead or M.tag=='?'then return end;deferRead=true
 local ok,f=pcall(io.open,deferFile(),'r');if not ok or not f then return end
 for line in f:lines()do local p=line:match('^%s*(/%S+)%s*$');if p then M.DEFER[p]=true end end;f:close()
end
local function rememberSlow(path,ms)
 if M.DEFER[path]or M.PIN[path]then return end;M.DEFER[path]=true -- job 1810: a pinned asset is never deferred
 pcall(function()local f=io.open(deferFile(),'a');if f then f:write(path..'\n');f:close()end end)
 log(string.format('SKILL_PRELOAD (%s) %s took %.0f ms: not preloaded any more, loaded only when a skill needs it (%s)',M.tag,short(path),ms,deferFile()))
end
-- '/Game/X/NS_Y' -> '/Game/X/NS_Y.NS_Y' (object paths stay)
function M.full(path)
 if type(path)~='string'or path==''then return nil end
 if path:find('.',1,true)then return path end
 local n=path:match('[^/]+$');return n and(path..'.'..n)or path
end
-- the class the registry needs when the caller did not say it
function M.guess(path)
 local n=(path:match('%.([^%.]+)$')or path:match('[^/]+$')or'')
 if n:find('Library$')then return'ObjectLibrary'end
 if n:find('_C$')then return'BlueprintGeneratedClass'end
 if n:find('^NS_')then return'NiagaraSystem'end
 if n:find('^PS_')or n:find('^P_')then return'ParticleSystem'end
 if n:find('_Montage$')then return'AnimMontage'end
 if n:find('^A_')then return'AnimSequence'end
 if n:find('^SM_')then return'StaticMesh'end
 if n:find('^MI_')then return'MaterialInstanceConstant'end
 if n:find('^M_')then return'Material'end
 return nil
end
local keep
local function retain(o)
 if not valid(o)then return end
 local ok,id=pcall(function()return o:GetAddress()end);if not ok or not id then ok,id=pcall(function()return o:GetFullName()end)end
 if not ok or not id or M.heldSet[id]then return end;M.heldSet[id]=true
 pcall(function()
  if not valid(keep)then local c=StaticFindObject('/Script/Engine.ObjectLibrary');keep=StaticConstructObject(c,c:GetOuter(),FName('GokuSkillPreloadRetained_'..M.tag),0x80,0,false,false,nil)end
  M.held[#M.held+1]=o;if valid(keep)then keep:SetPropertyValue('Objects',M.held)end
 end)
end
M.retain=retain
-- background entry (startup list); front=true puts it first (a skill asked for it)
function M.want(path,class,front)
 path=M.full(path);if not path or M.done[path]then return end
 readDefer();if not front and M.DEFER[path]and not M.PIN[path]then if not M.deferredSet then M.deferredSet={}end;if not M.deferredSet[path]then M.deferredSet[path]=true;M.deferred=M.deferred+1 end;return end -- job 1680 PRELOAD_DEFER
 local q=M.queued[path]
 local urgent=front==true and M.PIN[path]~=nil and M.started==true -- job 1810: a skill needs a pinned asset now
 if q then if urgent then q.urgent=true end;if front and not q.front then q.front=true;for i,r in ipairs(M.queue)do if r==q then table.remove(M.queue,i);table.insert(M.queue,1,q);break end end end;return end
 q={path=path,class=class or M.guess(path),front=front==true,urgent=urgent};M.queued[path]=q
 if front then table.insert(M.queue,1,q)else M.queue[#M.queue+1]=q end
 M.idleAt=nil
end
function M.add(list)for _,r in ipairs(list or{})do if type(r)=='table'then M.want(r[1],r[2])else M.want(r)end end end
-- job 1810: pinned assets (see PRELOAD_PIN above); queued first
function M.pin(list)
 for _,r in ipairs(list or{})do local path,class=r,nil;if type(r)=='table'then path,class=r[1],r[2]end
  path=M.full(path);if path and not M.PIN[path]then M.pinN=(M.pinN or 0)+1;M.PIN[path]=M.pinN;M.want(path,class,true)end end -- rank = list order (urgent loads go by it)
end
-- non-blocking lookup for the skill path: the asset, or nil + queued (front) when it is not resident yet
-- CLAUDE 1950 PRELOAD_NOMISS: one timed StaticFindObject; may this call look the path up? (see the 1950 note above)
local function look(path)
 local pf=M.pf;local t0=os.clock();local o=StaticFindObject(path);local ok=valid(o)
 pf.getN=(pf.getN or 0)+1;pf.getMs=(pf.getMs or 0)+(os.clock()-t0)*1000;if not ok then pf.getMiss=(pf.getMiss or 0)+1 end
 if ok then return o end;return nil
end
local function mayLook(path)
 if not M.NOMISS then return true end
 local now=os.clock()
 if M.cache[path]==false then local at=(M.falseAt or{})[path];if at and now>=at and now-at<M.FALSE_GAP then return false end;M.falseAt=M.falseAt or{};M.falseAt[path]=now;return true end
 local q=M.queued[path];if not q then return true end
 if q.looked then return false end
 if M.PIN[path]then q.looked=true;return true end -- pinned (detonation FX / sounds): always one look-up, never held back
 if now>=M.lookAt and now-M.lookAt<M.LOOK_GAP then return false end
 M.lookAt=now;q.looked=true;return true
end
M.mayLook=mayLook
function M.get(path,class)
 path=M.full(path);if not path then return nil end
 local o=M.cache[path];if valid(o)then return o end
 if not mayLook(path)then M.pf.getSkip=(M.pf.getSkip or 0)+1;if M.cache[path]==false then return nil end;M.want(path,class,true);return nil end -- CLAUDE 1950: no second miss
 o=look(path) -- CLAUDE 1950: timed
 if valid(o)then M.cache[path]=o;retain(o);return o end
 if M.cache[path]==false then return nil end -- the idle load found nothing (pak not installed): no retry loop
 if not M.queued[path]and(M.skipLogs or 0)<20 then M.skipLogs=(M.skipLogs or 0)+1;log('SKILL_PRELOAD ('..M.tag..') not ready yet, skipped this time, '..(M.PIN[path]and M.started and'loading it at the next step (pinned, urgent): 'or'loading it when idle: ')..short(path))end
 M.done[path]=nil;M.want(path,class,true)
 do local q=M.queued[path];if q then q.looked=true;q.missAt=os.clock()end end -- CLAUDE 1950: just missed: no second look-up from get, the step goes straight to the registry
 return nil
end
-- resident? (no queueing; a found asset is kept)
function M.has(path)
 path=M.full(path);if not path then return false end
 local o=M.cache[path];if valid(o)then return true end
 if not mayLook(path)then M.pf.getSkip=(M.pf.getSkip or 0)+1;return false end -- CLAUDE 1950
 o=look(path);if valid(o)then M.cache[path]=o;retain(o);return true end;return false
end
-- every listed asset resident? (missing ones are queued first)
function M.ready(paths,class)
 local all=true
 for _,p in ipairs(paths or{})do if not M.get(p,class)then all=false end end
 return all
end
local function idle(helpers)
 local pc
 if helpers and helpers.GetPlayerController then pcall(function()pc=helpers.GetPlayerController()end)end
 if not valid(pc)then pcall(function()pc=require('UEHelpers').GetPlayerController()end)end
 if not valid(pc)then return false end
 local cam=false;pcall(function()cam=require('goku_travel_guard').cameraActive()==true end);if cam then return false end
 local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if not valid(pawn)then if not M.pawnSeen then M.inGame=false end;return not M.pawnSeen end -- job 1501: title / start menus (before the first world) count as idle
 M.pawnSeen=true
 do local menu=false;pcall(function()menu=pawn:GetClass():GetFName():ToString()=='DefaultPawn'end) -- CLAUDE 1840: the main menu's DefaultPawn = menu phase
  if not menu then pcall(function()menu=pawn:GetFullName():find('/MainMenu/',1,true)~=nil end)end;M.inGame=not menu end
 M.kiMenu=false;if M.inGame and rawget(_G,'GokuKiMenuShown')==true and os.clock()-(tonumber(rawget(_G,'GokuKiMenuShownAt'))or -1e9)<M.KI_MENU_FRESH then M.inGame=false;M.kiMenu=true end -- CLAUDE 2431 PRELOAD_PACE: Ki menu = menu speed
 for _,who in ipairs({pawn,prop(pawn,'PlayerReference')})do
  if valid(who)then local busy=false;pcall(function()busy=prop(who,'Mesh'):GetAnimInstance():IsAnyMontagePlaying()==true end);if busy then return false end end
 end
 return true
end
local registry
local function load(q)
 local o,loaded=nil,false
 local known=(M.NOFIND and q.class~=nil)or(M.NOMISS and q.class and q.missAt and os.clock()>=q.missAt and os.clock()-q.missAt<M.MISS_TTL) -- CLAUDE 2160 PRELOAD_NOFIND -- CLAUDE 1950: just missed -> straight to GetAsset
 if not known then o=StaticFindObject(q.path);if valid(o)then return o,false end end
 local t0=os.clock()
 if q.class then
  if not valid(registry)then registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')end
  local pk,n=q.path:match('^(.*)%.([^%.]+)$')
  if valid(registry)and pk then pcall(function()o=registry:GetAsset({ObjectPath=FName(q.path),PackageName=FName(pk),PackagePath=FName(pk:match('^(.*)/[^/]+$')or pk),AssetName=FName(n),AssetClass=FName(q.class)})end)end
 end
 if not valid(o)and type(LoadAsset)=='function'then pcall(function()o=LoadAsset(q.path)end)end
 local ms=(os.clock()-t0)*1000;M.ms=M.ms+ms;if ms>M.maxMs then M.maxMs=ms;M.maxPath=short(q.path)end
 loaded=true;return o,loaded,ms
end
local function recentMs(now)
 local sum,keep=0,{}
 for _,r in ipairs(M.recent)do if now-r.t<60 and now>=r.t then keep[#keep+1]=r;sum=sum+r.ms end end
 M.recent=keep;return sum
end
-- CLAUDE 1840: one SKILL_PRELOAD_PERF line per 60 s while the preload costs more than PERF_MS in that window
local function perfLine(now)
 local pf=M.pf;if not pf.since or now<pf.since then pf.since=now;return end
 if now-pf.since<60 then return end
 local tot=pf.idleMs+pf.findMs+pf.loadMs+pf.keepMs
 if (tot+(pf.getMs or 0))>=M.PERF_MS and(M.perfLogs or 0)<30 then M.perfLogs=(M.perfLogs or 0)+1
  log(string.format('SKILL_PRELOAD_PERF (%s) 60 s: %.0f ms = idle check %.0f + residency %.0f + loads %.0f + keep %.0f; %d ticks, %d waited without an engine call; %s, %d queued | get %d look-ups (%d missed) %.0f ms, %d skipped (job 1950) | %d residency look-ups skipped (job 2160)',
   M.tag,tot,pf.idleMs,pf.findMs,pf.loadMs,pf.keepMs,pf.ticks,pf.gated,M.inGame and'gameplay'or'menu',#M.queue,pf.getN or 0,pf.getMiss or 0,pf.getMs or 0,pf.getSkip or 0,pf.noFind or 0))end
 M.pf={ticks=0,gated=0,idleMs=0,findMs=0,loadMs=0,keepMs=0,getN=0,getMiss=0,getMs=0,getSkip=0,since=now}
end
M.perfLine=perfLine
function M.tick(helpers)
 local now=os.clock()
 perfLine(now) -- CLAUDE 1840
 if not M.worldAt then M.worldAt=now end
 if now-M.worldAt<M.SETTLE and now>=M.worldAt then return end
 if #M.queue==0 then return end
 local pf=M.pf;pf.ticks=pf.ticks+1
 do local head=M.queue[1] -- CLAUDE 1840 PRELOAD_GAMEGATE: a background head in gameplay waits for its step with no engine call at all
  if M.inGame and not head.front and not head.urgent and M.gateAt and now<M.gateAt and now>=M.gateAt-600 then pf.gated=pf.gated+1;return end end
 local q,how
 local isIdle;do local t1=os.clock();isIdle=idle(helpers);pf.idleMs=pf.idleMs+(os.clock()-t1)*1000 end -- CLAUDE 1840: timed
 if not isIdle then
  -- job 1810 PRELOAD_URGENT: only a pinned asset a skill asked for, one per URGENT_GAP s
  if M.urgentAt and now>=M.urgentAt and now-M.urgentAt<M.URGENT_GAP then return end
  local best;for i,r in ipairs(M.queue)do if r.urgent and(not best or(M.PIN[r.path]or 1e9)<(M.PIN[M.queue[best].path]or 1e9))then best=i end end
  if not best then if M.inGame then M.gateAt=now+M.GAME_GAP/2 end;return end -- CLAUDE 1840: busy + nothing urgent = next look in 0.5 s (urgent / front heads skip the gate)
  q=table.remove(M.queue,best) -- the pin order: atomic cloud / colossal / shock sphere before the sounds
  M.urgentAt=now;how='urgent, player busy'
 else
  local head=M.queue[1]
  if not head.front and not head.urgent and M.inGame then -- CLAUDE 1840: spread / minute cap only in gameplay (menu = full speed)
   -- job 1810 PRELOAD_SPREAD: background entries wait after a real load and while the last 60 s already loaded MINUTE_MS
   local resident=false
   if M.NOFIND and head.class then resident=false;pf.noFind=(pf.noFind or 0)+1 -- CLAUDE 2160 PRELOAD_NOFIND: no StaticFindObject miss
   elseif M.NOMISS and head.missAt and now>=head.missAt and now-head.missAt<M.MISS_TTL then resident=false -- CLAUDE 1950: found missing < MISS_TTL s ago: no new miss
   else do local t2=os.clock();pcall(function()resident=valid(StaticFindObject(head.path))end);pf.findMs=pf.findMs+(os.clock()-t2)*1000 end;if not resident then head.missAt=now end end
   if not resident then
    if M.nextAt and now<M.nextAt and now>=(M.lastAt or 0)then M.gateAt=M.nextAt;return end -- CLAUDE 1840: wait without engine calls
    if recentMs(now)>=M.MINUTE_MS then local first=now;for _,r in ipairs(M.recent)do if r.t<first then first=r.t end end;M.gateAt=now+math.max(M.GAME_GAP,first+60-now);return end
   end
  end
  q=table.remove(M.queue,1);how=M.inGame and'idle'or(M.kiMenu and'idle, Ki menu'or'idle, menu') -- CLAUDE 2431
 end
 M.queued[q.path]=nil
 local o,loaded,ms;do local t3=os.clock();o,loaded,ms=load(q);pf.loadMs=pf.loadMs+(os.clock()-t3)*1000 end;M.done[q.path]=true -- CLAUDE 1840: timed
 if loaded then M.recent[#M.recent+1]={t=now,ms=ms or 0};M.lastAt=now;M.nextAt=now+(ms or 0)/1000*M.SPREAD end
 if M.inGame and not q.front and not q.urgent then M.gateAt=os.clock()+math.max(M.GAME_GAP,loaded and(ms or 0)/1000*M.SPREAD or 0)end -- CLAUDE 1840: next background step
 if q.urgent then M.urgentN=M.urgentN+1 end
 if loaded and(ms or 0)>M.SLOW_MS then rememberSlow(q.path,ms)end -- job 1680
 if valid(o)then M.cache[q.path]=o;do local t4=os.clock();retain(o);pf.keepMs=pf.keepMs+(os.clock()-t4)*1000 end;M.n=M.n+1 -- CLAUDE 1840: timed
  if(M.okLogs or 0)<40 or(ms or 0)>50 then -- job 1501: every step over 50 ms is logged
  M.okLogs=(M.okLogs or 0)+1;log(string.format('SKILL_PRELOAD (%s) %s %s%s (%s)',M.tag,loaded and'loaded'or'kept',short(q.path),loaded and string.format(' %.0f ms',ms or 0)or'',how))end
 else M.cache[q.path]=false;M.missing=M.missing+1;if M.missing<=20 then log('SKILL_PRELOAD ('..M.tag..') missing (not installed?) '..q.path)end end
 if #M.queue==0 then log(string.format('SKILL_PRELOAD (%s) queue empty: %d assets ready and kept, %d missing, %.0f ms of loading done while idle (longest %.0f ms %s)',
  M.tag,M.n,M.missing,M.ms,M.maxMs,tostring(M.maxPath)))end
end
function M.status()return string.format('%d ready, %d queued, %d missing, %.0f ms total, longest %.0f ms (%s)',M.n,#M.queue,M.missing,M.ms,M.maxMs,tostring(M.maxPath))end
function M.start(helpers,logger,tag)
 if M.started then return end;M.started=true;log=logger or log;M.tag=tag or M.tag
 local Travel=require('goku_travel_guard')
 Travel.listen(function()M.worldAt=nil;M.gateAt=nil;for p,o in pairs(M.cache)do if o~=false and not valid(o)then M.cache[p]=nil end end end) -- kept assets stay kept across worlds (1840: + gate)
 Travel.loop(math.floor(M.STEP*1000),function()local ok,e=pcall(M.tick,helpers);if not ok and not M.err then M.err=true;log('SKILL_PRELOAD ('..M.tag..') '..tostring(e))end end,'goku_skill_preload')
 do local keep={};for _,q in ipairs(M.queue)do if not q.front and(readDefer()or true)and M.DEFER[q.path]and not M.PIN[q.path]then M.queued[q.path]=nil;M.deferred=M.deferred+1 else keep[#keep+1]=q end end;M.queue=keep end -- job 1680: entries queued before the tag was known
 local pinned=0;for _ in pairs(M.PIN)do pinned=pinned+1 end
 log('SKILL_PRELOAD ('..M.tag..') started: '..#M.queue..' assets queued, one per '..M.STEP..' s while idle, '..M.deferred..' deferred until a skill needs them, '..pinned..' pinned first (job 1810; background loads spread: '..M.SPREAD..' x the last load, max '..M.MINUTE_MS..' ms per 60 s; job 1840: menu = full speed, gameplay = one per '..M.GAME_GAP..' s, no engine call between)')
end
return M
