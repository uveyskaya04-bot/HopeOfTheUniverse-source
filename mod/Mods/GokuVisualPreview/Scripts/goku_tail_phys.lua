-- Claude 2026-11-12 job 1440b TAIL_PHYS (coordinator task 12.11 14:56 "SSJ4 kuyruguna DBSZ tarzi kuyruk animasyonu"; user feedback ->
-- four modes, user approved 1440b-i). Goku SSJ4, Original look only.
-- Mods/GokuVisualPreview/tail_physics.txt = off | free | wave | alive (no file / anything else = alive = internal kind 's'), row KUYRUK: KAPALI / SERBEST / DALGA / CANLI.
--  KAPALI : the old rigid tail (original SSJ4 mesh, nothing attached).
--  SERBEST: the SSJ4 body without its static tail (/Game/GokuTailPhys/SSJ4/Mesh/Goku_SSJ4NT_ALS|Flight: same skeletons, same 18 slots)
--           + a separate tail mesh on its own small skeleton (root, pelvis, tail_01..tail_10, tail_tip) attached to the body component.
--           ABP_GokuTail5_SSJ4 (final5): CopyPoseFromMesh (attach parent) -> AnimDynamics chain (component space, joint limits, plane
--           behind the pelvis); idle force TailForce written here every tick.
--  DALGA  : ABP_GokuTail8_SSJ4 (v3) = the same chain with the twist around the bone axis locked + additive layers after the simulation
--           (alphas written here, smoothed in the AnimBP): CurlAlpha = slight back/up curl (breathes over 7 s), WaveAlpha = S-wave base ->
--           tip 8..18 deg (bursts 1.6-3.4 s, random amplitude, 2-6 s calm), FlickAlpha = tip flick (0.35 s every 5-9 s while calm).
--  CANLI  : ABP_GokuTail9_SSJ4 (v4, S rest pose) = the same twist-locked chain + CurlAlpha = the resting S (A_TailS on the measured hang: base back +
--           up, middle down, outer half up, tip curl), WaveAlpha = soft ripple 4..8 deg (2.5-5 s, 0.8-2.5 s calm), FlickAlpha = gentle
--           tip curl (0.6 s every 3-6 s).
--  In DALGA and S every alpha fades out with speed (0.5 m/s -> 4 m/s): running / flying = the physics trail.
-- The game skeletons and anim classes are never touched. (1440: SSJ4 Original only; 1450: + every body listed in goku_tail_forms.lua.)
-- job 1450 TAIL_ROLLOUT (coordinator 13.11: "ayni sistemi kuyruklu tum formlara"): every other tailed body listed in goku_tail_forms.lua
-- (generated from the 1450 survey) gets the same four modes. The new tails (pak ZZ_GokuTailRoll_P, /Game/GokuTailPhys/Roll) are built on
-- the pilot tail skeleton, so ABP_GokuTail5/8/9_SSJ4 drive them unchanged. Per body: 'nt' = a tail-less copy is swapped in (like SSJ4),
-- 'hide' = the tail has its own material slots -> those slots get M_GokuTailHidden while the physics tail is on (restored when off).
-- The tail copies the body's current material for its slots (recolors / costumes follow). Bodies not listed keep the old static tail.
-- job 1502 TAIL_COLOR (KUYRUK RENGI: NORMAL / FORMA GORE, goku_tail_color.lua): FORMA GORE paints the tails with the hair colour of the form
-- (dynamic M_GokuTailTint, fur shading kept); NORMAL = the body material as before. The Ctrl+Shift+2 tail (Mods/GokuMod/tail.txt = on, written by
-- goku_oozaru.lua; its own SK_SaiyanTail model was never shipped) is now the pilot tail on every body WITHOUT a tail of its own, natural brown fur
-- in NORMAL, same KUYRUK modes (KAPALI = SERBEST for it); never on bodies that have their own tail.
local M={VERSION=1502,FILE='Mods/GokuVisualPreview/tail_physics.txt',TAIL_ON='Mods/GokuMod/tail.txt',TAIL_OFF='Mods/GokuMod/fun_oozaru.txt'}
local TC=nil
local ROOT='/Game/GokuTailPhys'
M.ORIG={ALS='/Game/GokuForms/SSJ4/Mesh/Goku_SSJ4_ALS.Goku_SSJ4_ALS',Flight='/Game/GokuForms/SSJ4/Mesh/Goku_SSJ4_Flight.Goku_SSJ4_Flight'}
M.NT={ALS=ROOT..'/SSJ4/Mesh/Goku_SSJ4NT_ALS.Goku_SSJ4NT_ALS',Flight=ROOT..'/SSJ4/Mesh/Goku_SSJ4NT_Flight.Goku_SSJ4NT_Flight'}
-- SSJ4FIX-BEGIN Claude 2026-11-23 job 2630 GOKU_SSJ4FIX (user 19:19 'ssj4'un sag belinde bi gocuk var', approved 20:34): the SSJ4 trousers had a cave
--  (10-13 cm) under the sash on the character's right; pak ZZ_GokuSSJ4Fix_P = the same SSJ4 body with that spot filled from the mirrored side
--  (Goku_SSJ4Fix_<rig>) + its tail-less copy (Goku_SSJ4NT_Fix_<rig>); materials / slots / weights / skeletons unchanged. Without the pak or with
--  Mods/GokuVisualPreview/ssj4_bel.txt = old the old meshes stay. Rollback: restore.json of job 2631.
M.FIX={PAK='../../Content/Paks/~mods/ZZ_GokuSSJ4Fix_P.utoc',OFF='Mods/GokuVisualPreview/ssj4_bel.txt',LIB='/Game/GokuSSJ4Fix/Runtime/GokuSSJ4FixLibrary.GokuSSJ4FixLibrary',
 BODY={ALS='/Game/GokuSSJ4Fix/Mesh/Goku_SSJ4Fix_ALS.Goku_SSJ4Fix_ALS',Flight='/Game/GokuSSJ4Fix/Mesh/Goku_SSJ4Fix_Flight.Goku_SSJ4Fix_Flight'},NT={ALS='/Game/GokuSSJ4Fix/Mesh/Goku_SSJ4NT_Fix_ALS.Goku_SSJ4NT_Fix_ALS',Flight='/Game/GokuSSJ4Fix/Mesh/Goku_SSJ4NT_Fix_Flight.Goku_SSJ4NT_Fix_Flight'}}
M.NT0={ALS=M.NT.ALS,Flight=M.NT.Flight}
-- SSJ4FIX-END
-- the pak carries exactly one of these (job 1440b-h picks the tail rig whose offline AnimBP run stayed intact)
M.TAILS={ROOT..'/SSJ4/Tail3C/SK_GokuTail3C_SSJ4.SK_GokuTail3C_SSJ4',ROOT..'/SSJ4/Tail3U/SK_GokuTail3U_SSJ4.SK_GokuTail3U_SSJ4'}
M.ABPS={free=ROOT..'/Anim/ABP_GokuTail5_SSJ4.ABP_GokuTail5_SSJ4_C',wave=ROOT..'/Anim/ABP_GokuTail8_SSJ4.ABP_GokuTail8_SSJ4_C',s=ROOT..'/Anim/ABP_GokuTail9_SSJ4.ABP_GokuTail9_SSJ4_C'}
M.LIB=ROOT..'/Runtime/GokuTailPhysLibrary.GokuTailPhysLibrary'
-- idle wave (cm/s^2, world space): side / forward / up amplitudes and periods; fades to 25 % while moving faster than 3 m/s
M.WAVE={side=90,fwd=40,up=30,ps=2.6,pf=1.7,pu=3.1}
local function valid(o)return o and o:IsValid()end
local function full(o)return valid(o)and o:GetFullName()or''end
local function opath(o)return(full(o):match('^%S+%s+(.+)$'))or''end
local log=function(s)print('[GokuTailPhys] '..tostring(s)..'\n')end
local mode,checkAt='s',-1
function M.mode()
 local now=os.clock()
 if now>=checkAt or now<checkAt-5 then
  checkAt=now+1
  local f=io.open(M.FILE,'r');local v=f and f:read('*l');if f then f:close()end
  v=(v or''):lower();mode=v:match('off')and'off'or v:match('free')and'free'or v:match('wave')and'wave'or's'
 end
 return mode
end
function M.enabled()return M.mode()~='off'end
-- layer state machines (mirrored by make_schedules.py for the offline previews): wave = DALGA (v3), s = CANLI (v4 S)
M.LIVE={
 wave={calm0=1.5,wave={1.6,3.4},amp={.45,1},calm={2,6},flick0=4,flick={5,9},flickOn=.35,famp={.5,1},flickCalmOnly=true,curl=function(t)return .75+.15*math.sin(2*math.pi*t/7)end},
 s={calm0=1.0,wave={2.5,5},amp={.6,1},calm={.8,2.5},flick0=2.5,flick={3,6},flickOn=.6,famp={.6,1},flickCalmOnly=false,curl=function(t)return .92+.08*math.sin(2*math.pi*t/7)end}}
local live={}
local function rnd(r)return r[1]+(r[2]-r[1])*math.random()end
function M.alive(kind,dt,sp)
 local P=M.LIVE[kind];local s=live[kind]
 if not s then s={mode='calm',timer=P.calm0,amp=0,flickT=P.flick0,flickOn=0,famp=0,t=0};live[kind]=s end
 s.t=s.t+dt;local k=math.max(0,math.min(1,1-(sp-50)/350))
 s.timer=s.timer-dt;s.flickT=s.flickT-dt;s.flickOn=math.max(0,s.flickOn-dt)
 if s.timer<=0 then
  if s.mode=='calm'then s.mode='wave';s.timer=rnd(P.wave);s.amp=rnd(P.amp)else s.mode='calm';s.timer=rnd(P.calm)end
 end
 if s.flickT<=0 then
  if k>.5 and(s.mode=='calm'or not P.flickCalmOnly)then s.flickT=rnd(P.flick);s.flickOn=P.flickOn;s.famp=rnd(P.famp)else s.flickT=.8 end
 end
 return P.curl(s.t)*k,(s.mode=='wave'and s.amp or 0)*k,(s.flickOn>0 and s.famp or 0)*k
end
-- SSJ4FIX: fixed SSJ4 meshes (optional pak)
function M.fixLoad(asset,class)
 local ok,why=pcall(function()
  local f=io.open(M.FIX.PAK,'rb');if not f then error('ZZ_GokuSSJ4Fix_P yok')end;f:close()
  local g=io.open(M.FIX.OFF,'r');if g then local v=(g:read('*l')or''):lower();g:close();if v:find('old',1,true)then error('ssj4_bel.txt=old')end end
  local s=asset(M.FIX.LIB)
  M.fixKeep=StaticConstructObject(class,s:GetOuter(),FName('GokuSSJ4FixRetained'),0x80,0,false,false,s);assert(valid(M.fixKeep),'retention failed')
  local b={ALS=StaticFindObject(M.FIX.BODY.ALS),Flight=StaticFindObject(M.FIX.BODY.Flight)};local n={ALS=StaticFindObject(M.FIX.NT.ALS),Flight=StaticFindObject(M.FIX.NT.Flight)}
  assert(valid(b.ALS)and valid(b.Flight)and valid(n.ALS)and valid(n.Flight),'fixed meshes missing')
  M.fix=b;M.fixNT=n;M.NT={ALS=M.FIX.NT.ALS,Flight=M.FIX.NT.Flight}
 end)
 if not ok then M.fix=nil;M.fixNT=nil end
 log('SSJ4FIX '..(ok and'ready: SSJ4 bel duzeltmesi (ZZ_GokuSSJ4Fix_P)'or('off: '..tostring(why))))
 return ok
end
function M.preload(asset,class,logger)
 if logger then log=logger end
 pcall(M.fixLoad,asset,class) -- SSJ4FIX
 local ok,why=pcall(function()
  local s=asset(M.LIB)
  M.keep=StaticConstructObject(class,s:GetOuter(),FName('GokuTailPhysRetained'),0x80,0,false,false,s)
  assert(valid(M.keep),'retention failed')
  for _,p in ipairs(M.TAILS)do if not valid(M.mesh)then M.mesh=StaticFindObject(p)end end
  M.cls={free=StaticFindObject(M.ABPS.free),wave=StaticFindObject(M.ABPS.wave),s=StaticFindObject(M.ABPS.s)}
  M.nt={ALS=StaticFindObject(M.NT.ALS),Flight=StaticFindObject(M.NT.Flight)}
  assert(valid(M.mesh)and valid(M.cls.free)and valid(M.cls.wave)and valid(M.cls.s)and valid(M.nt.ALS)and valid(M.nt.Flight),'tail assets missing')
  M.ready=true
 end)
 log('TAIL_PHYS '..(ok and('ready: SSJ4 kuyruk fizigi (ZZ_GokuTailPhys_P), mod='..M.mode())or('off: '..tostring(why))))
 if ok then M.preloadRoll(asset,class)
  local okC,C=pcall(require,'goku_tail_color');if okC and type(C)=='table'and C.preload then TC=C;M.TC=C;pcall(C.preload,asset,class,log)else log('TAIL_COLOR module: '..tostring(C))end -- job 1502
 end
 return ok
end
-- job 1450: the rollout table + pak (optional: without it only the SSJ4 pilot works)
M.R={bodies={},nt={},tails={},n=0}
function M.preloadRoll(asset,class)
 local okD,D=pcall(require,'goku_tail_forms')
 if not okD or type(D)~='table'or type(D.bodies)~='table'then log('TAIL_ROLL tablo yok: '..tostring(D));return false end
 do local okN,N=pcall(require,'goku_trunks_ns_data');if okN and type(N)=='table'and type(N.map)=='table'and not D.__trunksNS then D.__trunksNS=true;for o,x in pairs(N.map)do local e=D.bodies[o];if e and not D.bodies[x]then local c={};for k,v in pairs(e)do c[k]=v end;if c.nt and N.map[c.nt]then c.nt=N.map[c.nt]end;D.bodies[x]=c end end end end -- job 2258 TRUNKS_NO_SHEATH: the sheath-free twins (and their no-tail twins) keep the tail rows
 do local okF,F=pcall(require,'goku_face_fix');if okF and type(F)=='table'and F.patchTail then F.patchTail(D)end end -- FACE_FIX (jobs 3020+): the face twins keep the tail rows
 local ok,why=pcall(function()
  local s=asset(D.LIB)
  M.keepRoll=StaticConstructObject(class,s:GetOuter(),FName('GokuTailRollRetained'),0x80,0,false,false,s)
  assert(valid(M.keepRoll),'retention failed')
  if D.HIDDEN then M.R.hidden=StaticFindObject(D.HIDDEN)end
  M.R.cls={}
  for cl,t in pairs(D.ABPS or{})do local c={free=StaticFindObject(t.free or''),wave=StaticFindObject(t.wave or''),s=StaticFindObject(t.s or'')};if valid(c.free)and valid(c.wave)and valid(c.s)then M.R.cls[cl]=c end end
  if D.PILOT then M.R.cls.pilot=M.R.cls[D.PILOT] end -- job 1460: the SSJ4 pilot tail also gets the no-stretch AnimBPs
  local n,bad=0,0
  for orig,e in pairs(D.bodies)do
   local tm=M.R.tails[e.tail];if tm==nil then tm=StaticFindObject(D.tails[e.tail]or'')or false;M.R.tails[e.tail]=tm end
   local good=valid(tm)
   if e.nt then local o=StaticFindObject(e.nt);good=good and valid(o);if good then e.ntObj=o;M.R.nt[e.nt]=orig end end
   if e.hide then good=good and valid(M.R.hidden)end
   good=good and M.R.cls[e.abp or'short']~=nil
   if good then e.tailObj=tm;M.R.bodies[orig]=e;n=n+1 else bad=bad+1 end
  end
  M.R.n=n;log('TAIL_ROLL hazir: '..n..' govde'..(bad>0 and(' ('..bad..' eksik varlik, eski kuyruk kalir)')or''))
 end)
 if not ok then log('TAIL_ROLL kapali: '..tostring(why))end
 return ok
end
-- applyForm hook: Original SSJ4 body -> the same body without the static tail (only while the physics tail is on)
function M.bodyFor(form,active,mesh)
 local p=opath(mesh)
 if M.fix and(p==M.ORIG.ALS or p==M.ORIG.Flight)then -- SSJ4FIX: tail physics on -> the fixed NT, else the fixed body
  local rig=p==M.ORIG.ALS and'ALS'or'Flight'
  if M.ready and not M.failed and M.enabled()and valid(M.nt and M.nt[rig])then return M.nt[rig]end
  return M.fix[rig]
 end
 if not M.ready or M.failed or not M.enabled()then return nil end
 if p==M.ORIG.ALS then return M.nt.ALS elseif p==M.ORIG.Flight then return M.nt.Flight end
 local e=M.R.bodies[p];if e and e.ntObj and valid(e.ntObj)then return e.ntObj end
 return nil
end
function M.drop()
 local t=M.tail;M.tail=nil
 if t and valid(t.actor)then pcall(function()t.actor:K2_DestroyActor()end)end
end
local function attach(active,c,tmesh,e,attached)
 tmesh=tmesh or M.mesh;attached=attached==true
 local t=M.tail;local want=M.mode();if want=='off'then want='free'end
 if t and valid(t.actor)and valid(t.comp)and t.parent==full(c)and t.kind==want and t.mesh==tmesh and t.attached==attached then t.actor:SetLifeSpan(5);return t end
 M.drop()
 local actor=active.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),c:K2_GetComponentLocation(),{Pitch=0,Yaw=0,Roll=0})
 assert(valid(actor),'tail actor spawn failed');actor:SetLifeSpan(5);actor:SetActorEnableCollision(false)
 local comp=actor:GetPropertyValue('SkeletalMeshComponent');assert(valid(comp),'tail component missing')
 comp:SetCollisionEnabled(0);comp:SetSkeletalMesh(tmesh,true);comp:SetAnimClass(((e and M.R.cls[e.abp or'short'])or M.R.cls.pilot or M.cls)[want])
 actor:K2_AttachToComponent(c,FName('None'),2,2,2,false)
 comp:SetVisibility(true,false)
 M.tail={actor=actor,comp=comp,parent=full(c),forceOK=true,kind=want,mesh=tmesh,e=e,fresh=true,attached=attached}
 log('TAIL_PHYS kuyruk takildi ('..({free='SERBEST',wave='DALGA',s='CANLI'})[want]..(attached and', Ctrl+Shift+2'or'')..'): '..opath(c:GetPropertyValue('SkeletalMesh')))
 return M.tail
end
-- job 1450: the tail wears the body's current materials for its slots (e.slots = body slot index per tail slot, 0-based)
-- job 1502: FORMA GORE -> the tint (hair colour of the form) instead; the Ctrl+Shift+2 tail is always tinted (brown in NORMAL)
local function tailSlots(t)local n=1;pcall(function()n=t.comp:GetNumMaterials()end);return math.max(1,math.min(8,n or 1))end
local function follow(t,c,e,active)
 local now=os.clock();if now<(t.matAt or 0)then return end
 t.matAt=now+.5;t.mats=t.mats or{}
 local col=TC and TC.byForm()and TC.hair(active)or nil
 if t.attached then
  col=col or(TC and TC.brown())
  for slot=0,tailSlots(t)-1 do if TC then TC.paint(t,slot,nil,'PILOT',col)end end
  return
 end
 if not e or not e.slots then -- pilot SSJ4 tail: tint or its own mesh material (override cleared)
  if col then for slot=0,tailSlots(t)-1 do TC.paint(t,slot,nil,'PILOT',col)end;t.tinted=true
  elseif t.tinted then t.tinted=false;for slot=0,tailSlots(t)-1 do pcall(function()t.comp:SetMaterial(slot,nil)end)end end
  return
 end
 for j,i in ipairs(e.slots)do
  local m=(M.saved and M.saved[i])or c:GetMaterial(i)
  if valid(m)and(not M.R.hidden or full(m)~=full(M.R.hidden))then
   if col and TC.paint(t,j-1,m,e.tail,col)then t.mats[j]=nil
   elseif full(t.mats[j])~=full(m)then t.comp:SetMaterial(j-1,m);t.mats[j]=m end
  end
 end
end
-- job 1502: Ctrl+Shift+2 tail wanted (file state cached 1 s)
local attCache={t=-1,v=false}
local function rdl(p)local f=io.open(p,'r');local v=f and f:read('*l');if f then f:close()end;return(v or''):lower()end
function M.attachWanted()
 if not TC or not TC.ready or not valid(M.mesh)then return false end
 local now=os.clock();if now<attCache.t and now>=attCache.t-5 then return attCache.v end
 attCache={t=now+1,v=rdl(M.TAIL_ON):match('^%s*on')~=nil and rdl(M.TAIL_OFF):match('^%s*off')==nil}
 return attCache.v
end
-- 'hide' bodies: the tail slots -> M_GokuTailHidden (originals kept in M.saved for restore / follow)
local function hideSlots(c,e)
 local now=os.clock();if now<(M.hideAt or 0)and M.savedFor==full(c)then return end
 M.hideAt=now+.5;if M.savedFor~=full(c)then M.saved={};M.savedFor=full(c)end
 for _,i in ipairs(e.hide)do
  local m=c:GetMaterial(i)
  if valid(m)and full(m)~=full(M.R.hidden)then M.saved[i]=m;c:SetMaterial(i,M.R.hidden)end
 end
end
local function restoreSlots()
 local c=M.savedComp;if M.saved and c and valid(c)and M.savedFor==full(c)then for i,m in pairs(M.saved)do if valid(m)then pcall(function()c:SetMaterial(i,m)end)end end end
 M.saved=nil;M.savedFor=nil;M.savedComp=nil
end
-- job 1460 (user: the tail sometimes stretches very long in CANLI / DALGA): the AnimBPs now keep every bone at its rest length; here the
-- simulation is reset (ResetAnimInstanceDynamics) when the tail was just attached, when the body mesh changed (form / costume / tail-less
-- copy), when the body jumped further than its velocity explains (teleport, vanish, travel: > 5 m), or after a long pause (> 0.4 s:
-- loading, hidden, frame spike); alphas are clamped to 0..1 and the idle force to 200.
M.RESET={jump=500,pause=.4,force=200}
local function clamp(x,a,b)if x~=x then return a end;return math.max(a,math.min(b,x))end
local function resetSim(t,why)
 local ok=pcall(function()t.comp:ResetAnimInstanceDynamics(2)end)
 t.resets=(t.resets or 0)+1
 if not ok and not t.resetWarned then t.resetWarned=true;log('TAIL_PHYS ResetAnimInstanceDynamics yok ('..tostring(why)..')')end
end
-- TAILTIME-BEGIN Claude 2026-11-23 job 2670 TAIL_TIME (user 21:42 'kuyruklar oyunun hizina bagli ... zamani yavaslatip hareket edersem
--  ... saga sola bin kere hizlica donuyor'): the tail is its own SkeletalMeshActor, so its AnimDynamics chain ran on the WORLD clock.
--  ZAMAN (GokuKameMenu goku_tempo) slows the world to 1/r (UE4SS.log 21:41:47 world=2.78338e-06) and gives only the player
--  CustomTimeDilation r, so the player kept normal speed while the tail got a sim step r times shorter: the body's normal motion per
--  step became enormous velocities -> the chain whipped / spun left and right. Now the tail actor copies the CustomTimeDilation of the
--  actor that owns the body mesh every tick (tail time = player time; at normal speed that is 1 = no write, the old behaviour).
--  No reset on a dilation change (a reset snaps the tail to its pose mid-motion): if goku_tempo writes after this tick, the tail runs one
--  frame on the old value - entering: one tiny step; release: one long step that AnimDynamics clamps to MaxPhysicsDeltaTime. Teleports,
--  body changes and pauses keep the job 1460 resets. A sharp change (>= TIME.jump x) is only logged (at most every 5 s).
M.TIME={jump=20,min=1e-4,max=1e7}
local function playerDil(active,c)
 local v
 pcall(function()local o=c:GetOwner();if valid(o)then v=o:GetPropertyValue('CustomTimeDilation')end end)
 if type(v)~='number'then pcall(function()v=active.actor:GetPropertyValue('CustomTimeDilation')end)end
 if type(v)~='number'or v~=v or v<=0 then return 1 end
 return math.max(M.TIME.min,math.min(M.TIME.max,v))
end
local function timeSync(active,t,c)
 local d=playerDil(active,c);local prev=t.dil or 1
 if math.abs(d-prev)<=1e-6*math.max(d,prev)then return end
 local ok=pcall(function()t.actor:SetPropertyValue('CustomTimeDilation',d)end)
 if not ok and not t.dilWarned then t.dilWarned=true;log('TAIL_PHYS kuyruk zamani yazilamadi (CustomTimeDilation)')end
 t.dil=d
 if math.max(d/prev,prev/d)>=M.TIME.jump then
  local now=os.clock();if now>=(M.timeLogAt or 0)or now<(M.timeLogAt or 0)-30 then M.timeLogAt=now+5;log(string.format('TAIL_PHYS zaman: kuyruk oyuncu hizinda (x%.6g)',d))end
 end
end
-- TAILTIME-END
local function drive(active,t,c)
 pcall(timeSync,active,t,c) -- TAILTIME
 local hidden=false;
pcall(function()hidden=c:GetPropertyValue('bHiddenInGame')==true or not c:IsVisible()end)
 if t.hidden~=hidden then t.hidden=hidden;pcall(function()t.comp:SetHiddenInGame(hidden,false)end)end
 if not t.forceOK or hidden then return end
 local ok=pcall(function()
  local inst=t.comp:GetAnimInstance();if not valid(inst)then return end
  local a=active.actor;local r=a:GetActorRightVector();local fw=a:GetActorForwardVector();local v=a:GetVelocity()
  local sp=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z);if sp~=sp then sp=0 end
  local now=os.clock();local raw=t.last and(now-t.last)or 0;local dt=clamp(raw,0,.5);t.last=now
  local L=a:K2_GetActorLocation();local body=opath(c:GetPropertyValue('SkeletalMesh'))
  local why=nil
  if t.fresh then why='yeni'elseif t.body~=body then why='govde'elseif raw>M.RESET.pause then why='duraklama'
  elseif t.loc then local dx,dy,dz=L.X-t.loc.X,L.Y-t.loc.Y,L.Z-t.loc.Z;local moved=math.sqrt(dx*dx+dy*dy+dz*dz);if moved-sp*raw>M.RESET.jump then why='sicrama'end end
  t.fresh=false;t.body=body;t.loc={X=L.X,Y=L.Y,Z=L.Z}
  if why then resetSim(t,why)end
  local k=math.max(.25,math.min(1,1-sp/300));local W=M.WAVE;local x=os.clock()
  local s=math.sin(2*math.pi*x/W.ps)*W.side*k;local f=math.sin(2*math.pi*x/W.pf+1)*W.fwd*k;local u=math.sin(2*math.pi*x/W.pu+2)*W.up*k
  local F={X=r.X*s+fw.X*f,Y=r.Y*s+fw.Y*f,Z=r.Z*s+fw.Z*f+u};local m=math.sqrt(F.X*F.X+F.Y*F.Y+F.Z*F.Z)
  if m~=m then F={X=0,Y=0,Z=0}elseif m>M.RESET.force then local q=M.RESET.force/m;F={X=F.X*q,Y=F.Y*q,Z=F.Z*q}end
  inst:SetPropertyValue('TailForce',F)
  if(t.kind=='wave'or t.kind=='s')and t.alphaOK~=false then
   local ca,wa,fa=M.alive(t.kind,dt,sp);ca,wa,fa=clamp(ca,0,1),clamp(wa,0,1),clamp(fa,0,1)
   local okA=pcall(function()inst:SetPropertyValue('CurlAlpha',ca);inst:SetPropertyValue('WaveAlpha',wa);inst:SetPropertyValue('FlickAlpha',fa)end)
   if not okA then t.alphaOK=false;log('TAIL_PHYS '..t.kind..' katmanlari yazilamadi (SERBEST gibi devam)')end
  end
 end)
 if not ok then t.forceOK=false;log('TAIL_PHYS idle force off (TailForce yazilamadi)')end
end
-- every Visual tick (game thread), after changeForm / updateAura
function M.sync(active,applyForm,logger)
 if logger then log=logger end
 if not M.ready or M.failed or not active or not valid(active.component)or not valid(active.actor)then restoreSlots();return M.drop()end
 local ok,why=pcall(function()
  local c=active.component;local cur=opath(c:GetPropertyValue('SkeletalMesh'))
  local isNT=cur==M.NT.ALS or cur==M.NT.Flight or cur==M.NT0.ALS or cur==M.NT0.Flight;local isOrig=cur==M.ORIG.ALS or cur==M.ORIG.Flight or(M.fix~=nil and(cur==M.FIX.BODY.ALS or cur==M.FIX.BODY.Flight))
  local oldOrig=M.fix~=nil and(cur==M.ORIG.ALS or cur==M.ORIG.Flight or cur==M.NT0.ALS or cur==M.NT0.Flight) -- SSJ4FIX: an old (dented) SSJ4 mesh is still worn
  local e=nil
  if not isNT and not isOrig then
   local o=M.R.nt[cur];if o then e=M.R.bodies[o];isNT=e~=nil else e=M.R.bodies[cur];if e then if e.nt then isOrig=true end end end
  end
  local want=M.enabled()
  if M.savedFor and M.savedFor~=full(c)then M.saved=nil;M.savedFor=nil;M.savedComp=nil end
  if(want and isOrig)or(not want and isNT)or oldOrig then -- SSJ4FIX: oldOrig -> re-apply once (bodyFor gives the fixed mesh)
   M.drop()
   local now=os.clock()
   if(e~=nil or active.form=='SSJ4')and now>=(M.reapplyAt or 0)then
    M.reapplyAt=now+2;log('TAIL_PHYS '..(want and string.upper(M.mode())or'KAPALI')..': '..tostring(active.form)..' govdesi yeniden uygulaniyor');applyForm(active,active.form)
   end
   return
  end
  if e and e.hide then
   if not want then restoreSlots();return M.drop()end
   M.savedComp=c;hideSlots(c,e)
  elseif not isNT then restoreSlots()
   if e==nil and not isOrig and M.attachWanted()then local t=attach(active,c,M.mesh,nil,true);follow(t,c,nil,active);drive(active,t,c);return end -- job 1502 Ctrl+Shift+2 tail
   return M.drop()end
  local t=attach(active,c,e and e.tailObj,e);follow(t,c,e,active);drive(active,t,c)
 end)
 if ok then M.errors=0 else
  M.errors=(M.errors or 0)+1;log('TAIL_PHYS sync: '..tostring(why))
  if M.errors>=5 then M.failed=true;M.drop();restoreSlots();log('TAIL_PHYS cok hata: bu oturumda kapali (eski kuyruk geri gelir)')
   pcall(function()local p=opath(active.component:GetPropertyValue('SkeletalMesh'));if valid(active.component)and(p:find('Goku_SSJ4NT_',1,true)or M.R.nt[p])then applyForm(active,active.form)end end)end
 end
end
do local okT,Travel=pcall(require,'goku_travel_guard');if okT and type(Travel)=='table'and Travel.listen then Travel.listen(function()M.tail=nil;M.saved=nil;M.savedFor=nil;M.savedComp=nil end)end end
return M
