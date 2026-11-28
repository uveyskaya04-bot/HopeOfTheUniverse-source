-- Claude 2026-10-29 (user 10:09 'gallick gunda razulun saldirisi yerine mana wave animasyonu'):
-- Galick Gun visuals use the native 9 Days Mana Wave (ProjectileBeamBlast) systems instead of Razul's NS_Beam:
--   charge / muzzle : /Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Energy_1   (User.Color, User.HitLifeTime, User.Scale)
--   beam            : /Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Ray_5      (User.Color, User.RayLifeTime, BeamEnd world point)
--   impact          : /Game/Beam_VFX_Pack/VFX/Infinite_Beam_Group/Infinite_Beam_1/NS_Infinite_Impact_1 (User.Color)
-- Same interface as kamehameha_razul.new(); visuals only (hit box, damage, Ki, timing stay in the engine).
-- Falls back to the Razul module when the native systems are not resident.
local M={}
local function valid(o) return o and o:IsValid() end
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
local function clamp(v) return math.max(0,math.min(1,v or 0)) end
-- job 1860 KAME_AB: Mods/GokuKameMenu/kame_ab.txt 'sphere=off' turns the 1740/1741 sphere off (charge and fire), 'relay=off' the 1790 relay.
local okAB,AB=pcall(require,'kame_ab');if not okAB or type(AB)~='table'then AB={on=function()return true end,get=function()return nil end}end
local PATHS={
 orb='/Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Energy_1',
 ray='/Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Ray_5',
 hit='/Game/Beam_VFX_Pack/VFX/Infinite_Beam_Group/Infinite_Beam_1/NS_Infinite_Impact_1'}
-- Native Mana Wave component values (ProjectileBeamBlast defaults): ray colour x70 HDR, ray scale (1.42,.96,.90),
-- muzzle NS_Energy_1 Scale .5 at component scale .435.
M.RAY_HDR=70;M.ORB_HDR=10;M.HIT_HDR=4
M.RAY_SCALE={X=1.4232907,Y=0.963506,Z=0.8987556}
M.MIN_FRACTION=.25
-- MANAWAVE_GROW (user 01.11 15:56 '%75 ve ustu olunca sonsuza kadar uzamasi gerekiyor ama animasyonu olmuyor'): NS_Ray_5 has no user
-- end-point parameter (only User.Color / User.RayLifeTime); its ribbon is built in component space, so the visible length was fixed by
-- the component's X scale whatever BeamEnd we set. From 75% charge the X scale now follows the engine's growing beam length
-- (RAY_BASE_LEN = visible length at the native scale; the native BeamEnd marker sits at 8568 uu) and the ray never times out.
M.RAY_BASE_LEN=8568;M.GROW_FROM=.75
-- MANAWAVE_LONG (user 15:59): under 75% the visible ray is up to 2.5x the native length (never past the engine's beam front)
M.SHORT_X=2.5
-- MANAWAVE_SPHERE (job 1740, user 20.11 'elimde ki beyaz parlak kure varya onu bizim mana wave secenegine ekle (isin boyutuyla dogru orantida
--  buyusun)'): the big bright white sphere at the hands in the stuck-beam screenshot (20.11 11:59) was this skill's own NS_Energy_1
--  (the muzzle, User.HitLifeTime 30) after ~19-20 s of simulated age at world scale .435*(.6+10)=4.61 (beam scale w=10, 100 % Kamehameha).
--  A normal shot only shows the first seconds of its 30 s life (small / thin), so the sphere was never seen. Now every MANA WAVE beam
--  (Kamehameha / Final Flash / Gigantic Cannon in MANA WAVE, Galick Gun / Mouth Beam) gets an extra NS_Energy_1 'sphere' held at that
--  age (DesiredAge mode; fallback: one AdvanceSimulationByTime), at the charge anchor while charging and at the beam start while firing,
--  world scale = SPHERE_K x beam scale (direct proportion; w=10 -> 4.61 = the screenshot), beam colour x RAY_HDR like the muzzle,
--  stopped with the beam / charge orb. Visual only: hit box, damage, Ki and timing unchanged. M.SPHERE=false turns it off.
M.SPHERE=true;M.SPHERE_K=.461;M.SPHERE_AGE=19.5;M.SPHERE_LIFE=30;M.SPHERE_SEEK=1/30
-- job 1741 MANAWAVE_SPHERE2 (user 20.11 12:3x 'sanirim olmadi' / 'sarj alirken bu efekt cikip gokunun posturunu bozuyor', screenshot: KAMEHAMEHA 5 %
--  with the sphere filling half the screen over Goku): the aged NS_Energy_1 is far bigger per unit of component scale than the muzzle, so even the
--  5 % charge size (0.461 x 1.64 = 0.76) swallowed Goku at the 3 m charge camera. The sphere is now FIRE ONLY (M.SPHERE_CHARGE=false: the charge
--  shows the old charge orb only); while firing it is unchanged (0.461 x beam scale, 100 % = 4.61 = the stuck-beam screenshot, the camera is pulled
--  back then). New log lines: MANAWAVE_SPHERE_SPAWN / MANAWAVE_SPHERE_SIZE (max 1 per s, only on a change) / MANAWAVE_SPHERE_STOP.
M.SPHERE_CHARGE=false
-- Claude 2026-11-21 job 2133 MANAWAVE_SPHERE3 (user: 'mana wave secenegindeki bu kure %75 sarja kadar isinin %75'i kadar olsun'): a shot under 75 %
--  charge gets a sphere of 75 % of the beam: world scale = SPHERE_LOW_K x the ray's own thickness scale (NS_Ray_5 Y / Z = RAY_SCALE.Y / Z x w,
--  mean .931 w) x SPHERE_VIS = .698 x w; 75 % and above unchanged (SPHERE_K .461 x w). SPHERE_VIS = visible sphere diameter per unit scale over
--  visible ray thickness per unit scale; 1 = the raw scale ratio (not measured in game yet): each of the first 5 shots logs both components'
--  local bounds (MANAWAVE_SPHERE_BOUNDS, 0.5 s after the shot) so SPHERE_VIS can be set from the real visible sizes. One rule for the spawn,
--  every place() update (the relays re-spawn ray / muzzle only, the sphere keeps this size) and the (disabled) charge sphere.
M.SPHERE_LOW_K=.75;M.SPHERE_LOW_UNTIL=.75;M.SPHERE_VIS=1;M.BOUNDS_LOGS=5;M.BOUNDS_AFTER=.5
local okSS,SS=pcall(require,'manawave_sphere_size');if not okSS or type(SS)~='table'then SS={mul=function()return 1 end,on=function()return true end}end;M.SS=SS -- Claude 2026-11-21 job 2138 MANA_SPHERE_SIZE: AYARLAR 'MANA WAVE KURESI' x0 - x5 (x1 = unchanged, x0 = no sphere); multiplies only the final sphere size
function M.sphereK(ratio)if(tonumber(ratio)or 0)<M.SPHERE_LOW_UNTIL then return M.SPHERE_LOW_K*(M.RAY_SCALE.Y+M.RAY_SCALE.Z)/2*M.SPHERE_VIS end;return M.SPHERE_K end
-- job 1790 MANAWAVE_RELAY (user 20.11 20:2x 'mana wave secenekli skillimizde %75-%100 arasinda atesledigi surece animasyon devam etmeliydi',
--  screenshot: a short detached ray chunk with frozen dark streaks over the terrain). Cause: from 75 % charge MANAWAVE_GROW (01.11) wrote
--  User.RayLifeTime = 1e6 into the running NS_Ray_5 as soon as the beam passed 85 m (~0.15 s after the shot). Every age-driven curve of the
--  ray (its ribbon flow, wisps, colour / size over life) then runs 33000x slower: the ray freezes in its first-frame shape and the wisps never
--  die (the dark streaks); under 75 % the ray keeps the 30 s lifetime and animates (that is the look the user accepts). Now no lifetime
--  switch any more (RAY_LIFE 30 like under 75 %), and while a >=75 % shot fires a fresh NS_Ray_5 (+ NS_Energy_1 muzzle) relays the old one every
--  RELAY_EVERY s (old kept RELAY_OVERLAP s, then destroyed), so the ray always shows its first seconds = always animating, never times out.
--  Ray / muzzle stay at the beam start (hand anchor) and BeamEnd / X scale = beam length every tick, as before. Hit box, damage, Ki, timing,
--  sphere and the RAZUL look unchanged. Log: MANAWAVE_RELAY (each relay, max 1 per s) / MANAWAVE_ALIVE (every 4 s while >=75 % fires).
M.RAY_LIFE=30;M.RELAY=true;M.RELAY_FROM=.75;M.RELAY_EVERY=4;M.RELAY_OVERLAP=.5;M.RELAY_MUZZLE=true;M.ALIVE_EVERY=4 -- ALIVE every 4 s: the log throttle keeps 8 lines per tag per 30 s
-- Claude 2026-11-21 job 2139 MANAWAVE_SEGMENTS (user: 'broly de %75 ustu mana wave secenekli isinimiz sonsuza kadar gidiyor eyw ama yol aldikca inceliyor, bu hicbir
--  skilde olmasin'): from 75 % charge the one NS_Ray_5 was stretched along X to the whole beam length (MANAWAVE_LEN scaleX 1.42 -> 90 over 10 s,
--  X scale up to 64x the width scale), so the ray's own shape (wisps, flow, taper) was spread over kilometres and the beam got thinner the further
--  it went. Now the ray is never stretched past SEG_GROW (x2 = 171 m, the look of a short shot): longer beams are tiled with more NS_Ray_5
--  segments of that same size, end to end along the beam (SEG_OVERLAP 10 % hides the seams), same width w (= the 2170 beam size) and colour
--  as the first one, so the width stays the start width over the whole length. Each segment is relayed like the first ray (job 1790: fresh
--  NS_Ray_5 every RELAY_EVERY s, staggered by birth), at most SEG_PER_TICK spawns per tick, up to SEG_MAX rays (72 x 154 m > the 10 km locked
--  range; past that the last one stretches). Under 75 % and >=75 % beams up to 171 m: exactly as before (one ray). Log: MANAWAVE_SEGMENTS.
M.SEG=true;M.SEG_GROW=2;M.SEG_OVERLAP=.1;M.SEG_MAX=72;M.SEG_MIN=.05;M.SEG_PER_TICK=2
-- Claude 2026-11-22 job 2350 MANAWAVE_CONTINUOUS (user 17:42 'mana wave'de basili tutuldugu surece ilerliyor ama parca parca', screenshot: the ray at
--  the hands, then 3 short comet-shaped pieces with big empty gaps along the same line). Cause: one NS_Ray_5 is not a solid bar over its
--  RAY_BASE_LEN x scale: it is a comet / cone, thick and bright at its start and tapering away well before its nominal end (the visible ray
--  is ~5k-8k of the 8.6k marker even natively, ProjectileBeamBlast IncreaseBeamLength), so the 2139 tiles laid end to end every 90 % of
--  their nominal length (SEG_OVERLAP .1) only touched with their thin, dim tails; from a distance the tails vanish and the beam falls apart
--  into separate heads. Now the tiles are dense: a fresh ray every SEG_STEP (25 %) of the ray length, so every point of the beam lies in
--  the thick first quarter of some ray (the next head always starts where the last head ends) = one continuous column of constant width
--  from the hands to the tip at any length. To keep the count / cost down each tile is SEG_GROW x3 (257 m; the 2.5x short-shot look,
--  never the km-long stretch of 2139's complaint) and the tiles are re-placed only when the hand origin / aim moved (SEG_EPS uu,
--  SEG_DIR_EPS) or a tile is new / resized, with one location call each (NS_Ray_5 has no end-point parameter: BeamEnd is set once at
--  spawn). They are still recomputed from the CURRENT hand origin and aim on every move (the beam follows the aim while held, as before).
--  Width w, colour, relay (job 1790), impact at contact, sphere, hit box, damage, Ki and shots under 75 % unchanged. Log: MANAWAVE_SEGMENTS.
--  All tiles are full size (the last head reaches the beam front; its dim tail may run past it, like the native ray's).
M.SEG_GROW=3;M.SEG_STEP=.25;M.SEG_MAX=160;M.SEG_PER_TICK=3;M.SEG_EPS=4;M.SEG_DIR_EPS=2e-5
function M.new(log,options)
 options=options or{}
 local fallback=require('kamehameha_razul').new(log,options)
 local niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
 local systems={}
 local function asset(path)
  local o=systems[path];if valid(o)then return o end
  o=StaticFindObject(path..'.'..path:match('[^/]+$'))
  if not valid(o)then pcall(function()require('goku_kame_preload').want(path..'.'..path:match('[^/]+$'))end) end -- job 1490 KAME_PRELOAD: no blocking load in the beam
  if valid(o)then systems[path]=o;return o end
 end
 local r={}
 local reported
 local function own()
  local ok=valid(niagara)and valid(asset(PATHS.orb))and valid(asset(PATHS.ray))
  if reported~=ok then reported=ok;log(ok and'MANAWAVE_FX ready (NS_Energy_1 + NS_Ray_5 + NS_Infinite_Impact_1)'or'MANAWAVE_FX native systems not resident; Razul fallback')end
  return ok
 end
 function r.available() return own() or fallback.available() end
 r.form=fallback.form;r.color=fallback.color;r.stopNow=fallback.stopNow
 local function vscale() local k=options.visualScale and options.visualScale();return type(k)=='number'and k>0 and k or 1 end
 local function fraction(ratio) return M.MIN_FRACTION+(1-M.MIN_FRACTION)*clamp(ratio) end
 local function lc(c,k) return {R=c.R*k,G=c.G*k,B=c.B*k,A=1} end
 function r.orbScale(ratio) return (.35+1.15*clamp(ratio))*vscale() end
 -- job 2170 BEAM_SIZE: options.beamSize (engine, AYARLAR ISIN BOYUTU) rescales the charge -> size fraction; none / error = fraction(ratio) as before
 local function sized(ratio)local f=options.beamSize;if type(f)=='function'then local ok,v=pcall(f,ratio,fraction);if ok and type(v)=='number'and v==v and v>0 and v<math.huge then return v end end;return fraction(ratio)end
 function r.beamScale(ratio)if options.matchRazulScale then return fallback.beamScale(ratio)end;return sized(ratio)*vscale()end -- job 2170 BEAM_SIZE (was fraction(ratio)); ray Y/Z, muzzle, impact, sphere follow w
 local function colour(c,actor,k)
  local col=lc(r.color(actor),k)
  for _,n in ipairs({'User.Color','Color'})do pcall(function()c:SetVariableLinearColor(FName(n),col)end)end
 end
 -- job 1740 MANAWAVE_SPHERE helpers
 function r.sphereScale(ratio) return M.sphereK(ratio)*r.beamScale(ratio)*M.SS.mul() end -- job 2138: x MANA WAVE KURESI -- job 2133: 75 % of the beam under 75 % charge
 local sphereMode
 local function ageLock(c)
  local mode='none'
  if pcall(function()c:SetAgeUpdateMode(1)end)then
   pcall(function()c:SetSeekDelta(M.SPHERE_SEEK)end)
   if pcall(function()c:SetDesiredAge(M.SPHERE_AGE)end)then mode='desired-age'end
  end
  if mode=='none'and pcall(function()c:AdvanceSimulationByTime(M.SPHERE_AGE,M.SPHERE_SEEK)end)then mode='advance'end
  if sphereMode~=mode then sphereMode=mode;log(string.format('MANAWAVE_SPHERE NS_Energy_1 sphere age %s (%.1f s of %.0f s), world scale = %.3f x beam scale',mode,M.SPHERE_AGE,M.SPHERE_LIFE,M.SPHERE_K))end
  return mode
 end
 local function sphereSetup(c,actor,k)
  pcall(function()c:SetVariableFloat(FName('User.HitLifeTime'),M.SPHERE_LIFE);c:SetVariableFloat(FName('User.Scale'),.5)end)
  colour(c,actor,M.RAY_HDR)
  pcall(function()c:SetWorldScale3D(vec(k,k,k))end)
 end
 -- Charge: attached to the same anchor as the charge orb (hand_r +10 Y, the mouth for Mouth Beam); Gigantic Cannon's two-hand charge
 -- (one orb per hand) gets no charge sphere, its sphere starts with the beam.
 function r.startChargeSphere(mesh,actor)
  if not M.SPHERE or not M.SPHERE_CHARGE or not AB.on('sphere')or(options.twoHands and options.twoHands())or not own()then return nil end -- job 1741: fire only
  local socket,offset='hand_r',vec(0,10,0);if options.chargeAnchor then local s,p=options.chargeAnchor(mesh);if s then socket,offset=s,p end end
  local c;pcall(function()c=niagara:SpawnSystemAttached(asset(PATHS.orb),mesh,FName(socket),offset,{Pitch=0,Yaw=0,Roll=0},0,false,false,0,true)end)
  if not valid(c)then return nil end
  sphereSetup(c,actor,r.sphereScale(0))
  pcall(function()c:Activate(true)end);ageLock(c)
  return{comp=c}
 end
 function r.updateChargeSphere(s,actor,ratio)
  if type(s)~='table'or not valid(s.comp)then return false end
  colour(s.comp,actor,M.RAY_HDR)
  local k=r.sphereScale(ratio);pcall(function()s.comp:SetWorldScale3D(vec(k,k,k))end)
  return true
 end
 function r.stopSphere(s)
  if type(s)~='table'then return end
  local c=s.comp;s.comp=nil
  if c then fallback.stopNow(c);log('MANAWAVE_SPHERE_STOP charge sphere destroyed')end -- job 1741
 end
 -- NS_Energy_1 is Mana Wave's muzzle/flame, not a palm-sized charge ball.
 -- Charge uses the existing spherical NS_Energy with this skill's purple tint.
 function r.startCharge(mesh,actor)return{razul=fallback.startCharge(mesh,actor)}end
 function r.updateCharge(fx,actor,ratio)
  return type(fx)=='table'and fx.razul and fallback.updateCharge(fx.razul,actor,ratio)or false
 end
 local function place(fx,start,direction,rotation,length,ratio,hitLen)
  local front=vec(start.X+direction.X*length,start.Y+direction.Y*length,start.Z+direction.Z*length)
  local w=r.beamScale(ratio)
  local grow=1;if(ratio or 0)>=M.GROW_FROM then grow=math.max(1,(length or 0)/M.RAY_BASE_LEN)
  else grow=math.max(1,math.min(M.SHORT_X,(length or 0)/M.RAY_BASE_LEN))end
  fx.tiled=M.SEG and(ratio or 0)>=M.GROW_FROM and(length or 0)>M.RAY_BASE_LEN*M.SEG_GROW or false;if fx.tiled then grow=M.SEG_GROW end;fx.grow=grow -- Claude 2026-11-21 job 2139 MANAWAVE_SEGMENTS: the first ray keeps the short-shot size
  -- job 1790: the 1e6 lifetime switch froze the ray (MANAWAVE_RELAY above); kept as a comment only:
  -- if grow>1 and(ratio or 0)>=M.GROW_FROM and not fx.endless then fx.endless=true;pcall(function()fx.ray:SetVariableFloat(FName('User.RayLifeTime'),1e6)end)end
  pcall(function()fx.ray:K2_SetWorldLocationAndRotation(start,rotation,false,{},true)end)
  pcall(function()fx.ray:SetWorldScale3D(vec(M.RAY_SCALE.X*grow,M.RAY_SCALE.Y*w,M.RAY_SCALE.Z*w))end)
  local rayEnd=front;if fx.tiled then local d=M.RAY_BASE_LEN*grow;rayEnd=vec(start.X+direction.X*d,start.Y+direction.Y*d,start.Z+direction.Z*d)end -- Claude 2026-11-21 job 2139
  for _,n in ipairs({'BeamEnd','User.BeamEnd'})do pcall(function()fx.ray:SetVariableVec3(FName(n),rayEnd)end)end
  if valid(fx.muzzle)then pcall(function()fx.muzzle:K2_SetWorldLocationAndRotation(start,rotation,false,{},true)end);pcall(function()fx.muzzle:SetWorldScale3D(vec(.435*(.6+w),.435*(.6+w),.435*(.6+w)))end)end
  local hitAt=front;if hitLen and length and hitLen<length then hitAt=vec(start.X+direction.X*hitLen,start.Y+direction.Y*hitLen,start.Z+direction.Z*hitLen)end -- Claude 2026-11-21 job 2139 MANAWAVE_THROUGH: the impact stays at the contact
  if valid(fx.hit)then pcall(function()fx.hit:K2_SetWorldLocationAndRotation(hitAt,rotation,false,{},true)end);pcall(function()fx.hit:SetWorldScale3D(vec(w*1.5,w*1.5,w*1.5))end)end
  if valid(fx.sphere)then local k=M.sphereK(ratio)*w*M.SS.mul();pcall(function()fx.sphere:K2_SetWorldLocationAndRotation(start,rotation,false,{},true)end);pcall(function()fx.sphere:SetWorldScale3D(vec(k,k,k))end) -- job 1740 MANAWAVE_SPHERE
   local now=os.clock();if not fx.sphereK then fx.sphereK=k elseif math.abs(k-fx.sphereK)>fx.sphereK*.02 and now>=(fx.sphereLogAt or 0)then fx.sphereLogAt=now+1;fx.sphereK=k;log(string.format('MANAWAVE_SPHERE_SIZE charge=%.0f%% w=%.2f sphere=%.2f',(ratio or 0)*100,w,k))end end -- job 1741 (logged size kept: a change shows within 1 s)
 end
 -- job 1790 MANAWAVE_RELAY helpers (no UObject kept beyond the beam token; the world comes from the shooter actor of this tick)
 local function spawnOn(ctx,path,start,rotation)
  local c;pcall(function()c=niagara:SpawnSystemAtLocation(ctx,asset(path),start,rotation,vec(1,1,1),false,false,0,true)end)
  if valid(c)then return c end
 end
 local function retireDue(fx,now,all)
  local keep={}
  for _,e in ipairs(fx.retire or{})do if all or now>=e.at then fallback.stopNow(e.c)else keep[#keep+1]=e end end
  fx.retire=keep
 end
 local function relay(fx,actor,start,rotation,ratio)
  local now=os.clock()
  retireDue(fx,now,false)
  if not M.RELAY or not AB.on('relay')or(ratio or 0)<M.RELAY_FROM or not valid(actor)then return end -- job 1860 KAME_AB relay
  fx.relayAt=fx.relayAt or(fx.rayAt or now)+M.RELAY_EVERY
  if now<fx.relayAt then return end
  fx.relayAt=now+M.RELAY_EVERY
  local ray=spawnOn(actor,PATHS.ray,start,rotation)
  if not ray then fx.relayFail=(fx.relayFail or 0)+1;if fx.relayFail==1 then log('MANAWAVE_RELAY NS_Ray_5 respawn failed; the current ray is kept')end;return end
  pcall(function()ray:SetVariableFloat(FName('User.RayLifeTime'),M.RAY_LIFE)end);colour(ray,actor,M.RAY_HDR)
  local old=fx.ray;fx.ray=ray;fx.rays=(fx.rays or 1)+1;fx.rayAt=now
  if old then fx.retire[#fx.retire+1]={c=old,at=now+M.RELAY_OVERLAP}end
  if M.RELAY_MUZZLE and fx.muzzle then
   local m=spawnOn(actor,PATHS.orb,start,rotation)
   if m then
    pcall(function()m:SetVariableFloat(FName('User.HitLifeTime'),30);m:SetVariableFloat(FName('User.Scale'),.5)end);colour(m,actor,M.RAY_HDR)
    fx.retire[#fx.retire+1]={c=fx.muzzle,at=now+M.RELAY_OVERLAP};fx.muzzle=m;fx.muzzles=(fx.muzzles or 1)+1
   end
  end
  fx.activate=true
  if now>=(fx.relayLogAt or 0)then fx.relayLogAt=now+1;log(string.format('MANAWAVE_RELAY ray#%d muzzle#%d at %.1fs of fire (charge=%.0f%%): fresh NS_Ray_5 / NS_Energy_1, old kept %.1fs',fx.rays,fx.muzzles or 1,now-(fx.firedAt or now),(ratio or 0)*100,M.RELAY_OVERLAP))end
 end
 -- job 2139 MANAWAVE_SEGMENTS (see M.SEG): extra NS_Ray_5 rays after the first one, each SEG_GROW long, placed / relayed every update
 -- Claude 2026-11-22 job 2350 MANAWAVE_CONTINUOUS (see M.SEG_STEP): a tile every SEG_STEP x the ray length (was 90 %), re-placed only on a move
 local function segments(fx,actor,start,direction,rotation,length,ratio)
  fx.segs=fx.segs or{}
  local L=M.RAY_BASE_LEN*M.SEG_GROW;local step=L*M.SEG_STEP;local need=0
  if fx.tiled then need=math.max(0,math.min(M.SEG_MAX-1,math.ceil((length or 0)/step)-1))end -- the last head (first SEG_STEP of a tile) reaches the front
  while #fx.segs>need do local s=table.remove(fx.segs);fallback.stopNow(s.c)end
  local now=os.clock()
  local w=r.beamScale(ratio)
  local q=fx.segPose;local moved=(not q)or fx.segW~=w
  if not moved then local e,d=M.SEG_EPS,M.SEG_DIR_EPS;moved=math.abs(start.X-q[1])>e or math.abs(start.Y-q[2])>e or math.abs(start.Z-q[3])>e or math.abs(direction.X-q[4])>d or math.abs(direction.Y-q[5])>d or math.abs(direction.Z-q[6])>d end
  if moved then fx.segPose={start.X,start.Y,start.Z,direction.X,direction.Y,direction.Z};fx.segW=w end
  if need>0 then
   local born=0;local relayOn=M.RELAY and AB.on('relay')
   for i=1,need do
    local s=fx.segs[i];local off=i*step
    local g=M.SEG_GROW;if i==M.SEG_MAX-1 then g=math.max(g,((length or 0)-off)/(M.RAY_BASE_LEN*M.SEG_STEP))end -- full-size tiles (a shrunk last tile had a short head = a gap at the tip); past the cap the last one stretches
    local p
    if((not s)or(relayOn and now-s.at>=M.RELAY_EVERY))and born<M.SEG_PER_TICK and valid(actor)then
     p=vec(start.X+direction.X*off,start.Y+direction.Y*off,start.Z+direction.Z*off)
     local c=spawnOn(actor,PATHS.ray,p,rotation)
     if c then born=born+1;pcall(function()c:SetVariableFloat(FName('User.RayLifeTime'),M.RAY_LIFE)end);colour(c,actor,M.RAY_HDR)
      if s then fx.retire[#fx.retire+1]={c=s.c,at=now+M.RELAY_OVERLAP,off=off}end -- off: a relayed tile keeps following the aim in its overlap
      s={c=c,at=now,new=true};fx.segs[i]=s;fx.segSpawned=(fx.segSpawned or 0)+1
     elseif not s then fx.segFail=(fx.segFail or 0)+1;if fx.segFail==1 then log('MANAWAVE_SEGMENTS NS_Ray_5 spawn failed; the beam ends at the last ray')end end
    end
    if not s then break end
    if moved or s.new then -- a new tile is always placed (a spawn hook may have moved it), an old one only when the hands / aim moved
     p=p or vec(start.X+direction.X*off,start.Y+direction.Y*off,start.Z+direction.Z*off)
     pcall(function()s.c:K2_SetWorldLocationAndRotation(p,rotation,false,{},true)end);fx.segCalls=(fx.segCalls or 0)+1
    end
    if s.new or s.g~=g or s.w~=w then s.g=g;s.w=w;pcall(function()s.c:SetWorldScale3D(vec(M.RAY_SCALE.X*g,M.RAY_SCALE.Y*w,M.RAY_SCALE.Z*w))end);fx.segCalls=(fx.segCalls or 0)+1 end
    if s.new then s.new=nil
     local d=M.RAY_BASE_LEN*g;local e=vec(p.X+direction.X*d,p.Y+direction.Y*d,p.Z+direction.Z*d)
     for _,n in ipairs({'BeamEnd','User.BeamEnd'})do pcall(function()s.c:SetVariableVec3(FName(n),e)end)end
     pcall(function()s.c:Activate(true)end)
    end
   end
  end
  if moved then for _,e in ipairs(fx.retire or{})do if e.off then local p=vec(start.X+direction.X*e.off,start.Y+direction.Y*e.off,start.Z+direction.Z*e.off);pcall(function()e.c:K2_SetWorldLocationAndRotation(p,rotation,false,{},true)end)end end end
  local n=#fx.segs;fx.segMax=math.max(fx.segMax or 0,n)
  if n~=(fx.segLogged or 0)and now>=(fx.segLogAt or 0)then fx.segLogAt=now+1;fx.segLogged=n;log(string.format('MANAWAVE_SEGMENTS %d rays of %.0fm every %.0fm (x%.2f each, width w=%.2f along the whole beam, continuous) len=%.0fm',n+1,L/100,step/100,M.SEG_GROW,w,(length or 0)/100))end
 end
 function r.startBeam(world,actor,start,direction,rotation,ratio)
  if not own()then return {razul=fallback.startBeam(world,actor,start,direction,rotation,ratio)} end
  local fx={}
  fx.ray=niagara:SpawnSystemAtLocation(world,asset(PATHS.ray),start,rotation,vec(1,1,1),false,false,0,true)
  assert(valid(fx.ray),'NS_Ray_5 spawn failed')
  pcall(function()fx.ray:SetVariableFloat(FName('User.RayLifeTime'),30)end)
  colour(fx.ray,actor,M.RAY_HDR)
  pcall(function()fx.muzzle=niagara:SpawnSystemAtLocation(world,asset(PATHS.orb),start,rotation,vec(1,1,1),false,false,0,true)end)
  -- Claude 2026-10-29 (user 17:06/17:11 'sadece renk ayarini koru'): the hand ball (NS_Energy_1 muzzle) uses the beam's
  -- own colour value (same colour x RAY_HDR as NS_Ray_5) and follows it every update; its size is unchanged.
  if valid(fx.muzzle)then pcall(function()fx.muzzle:SetVariableFloat(FName('User.HitLifeTime'),30);fx.muzzle:SetVariableFloat(FName('User.Scale'),.5)end);colour(fx.muzzle,actor,M.RAY_HDR)end
  if M.SPHERE and AB.on('sphere')and M.SS.on()then pcall(function()fx.sphere=niagara:SpawnSystemAtLocation(world,asset(PATHS.orb),start,rotation,vec(1,1,1),false,false,0,true)end);if valid(fx.sphere)then sphereSetup(fx.sphere,actor,r.sphereScale(ratio))else fx.sphere=nil end end -- job 1740 MANAWAVE_SPHERE
  local hit=asset(PATHS.hit)
  if valid(hit)then pcall(function()fx.hit=niagara:SpawnSystemAtLocation(world,hit,start,rotation,vec(1,1,1),false,false,0,true)end);if valid(fx.hit)then colour(fx.hit,actor,M.HIT_HDR)end end
  place(fx,start,direction,rotation,1,ratio)
  for _,k in ipairs({'ray','muzzle','hit','sphere'})do if valid(fx[k])then pcall(function()fx[k]:Activate(true)end)end end
  if valid(fx.sphere)then ageLock(fx.sphere);log(string.format('MANAWAVE_SPHERE_SPAWN fire charge=%.0f%% w=%.2f sphere=%.2f factor=%.3f size x%.2f',(ratio or 0)*100,r.beamScale(ratio),r.sphereScale(ratio),M.sphereK(ratio),M.SS.mul()))end -- job 1740 MANAWAVE_SPHERE / 1741 log
  log('MANAWAVE_FX native Mana Wave visual started')
  fx.firedAt=os.clock();fx.rayAt=fx.firedAt;fx.rays=1;fx.muzzles=1;fx.retire={} -- job 1790 MANAWAVE_RELAY
  return fx
 end
 function r.updateBeam(fx,actor,start,direction,rotation,length,ratio,hitLen) -- Claude 2026-11-21 job 2139: hitLen = contact distance when the beam passes through (engine)
  if type(fx)~='table'then return false end
  if fx.razul then return fallback.updateBeam(fx.razul,actor,start,direction,rotation,length,ratio)end
  if not valid(fx.ray)then return false end
  colour(fx.ray,actor,M.RAY_HDR);if valid(fx.muzzle)then colour(fx.muzzle,actor,M.RAY_HDR)end;if valid(fx.sphere)then colour(fx.sphere,actor,M.RAY_HDR)end -- job 1740
  relay(fx,actor,start,rotation,ratio) -- job 1790 MANAWAVE_RELAY
  if valid(fx.sphere)and valid(fx.ray)and not fx.boundsDone and(M.boundsN or 0)<M.BOUNDS_LOGS and os.clock()-(fx.firedAt or os.clock())>=M.BOUNDS_AFTER then fx.boundsDone=true;M.boundsN=(M.boundsN or 0)+1 -- job 2133 MANAWAVE_SPHERE_BOUNDS (diagnostic, log only)
   local function lb(c)local mn,mx={},{};local ok=pcall(function()c:GetLocalBounds(mn,mx)end);if ok and tonumber(mn.X)and tonumber(mx.X)then return(mx.X-mn.X),(mx.Y-mn.Y),(mx.Z-mn.Z)end end
   local rx,ry,rz=lb(fx.ray);local sx,sy,sz=lb(fx.sphere)
   log(string.format('MANAWAVE_SPHERE_BOUNDS charge=%.0f%% local ray %s / sphere %s (x component scale: ray Y/Z %.2f/%.2f, sphere %.2f)',(ratio or 0)*100,
    ry and string.format('%.0fx%.0fx%.0f',rx,ry,rz)or'?',sx and string.format('%.0fx%.0fx%.0f',sx,sy,sz)or'?',M.RAY_SCALE.Y*r.beamScale(ratio),M.RAY_SCALE.Z*r.beamScale(ratio),r.sphereScale(ratio)))
  end
  place(fx,start,direction,rotation,length,ratio,hitLen)
  segments(fx,actor,start,direction,rotation,length,ratio) -- Claude 2026-11-21 job 2139 MANAWAVE_SEGMENTS
  if fx.activate then fx.activate=nil;for _,k in ipairs({'ray','muzzle'})do if valid(fx[k])then pcall(function()fx[k]:Activate(true)end)end end end -- job 1790: placed first, then activated (like startBeam)
  if (ratio or 0)>=.75 and os.clock()>=(fx.lenAt or 0)then fx.lenAt=os.clock()+1;log(string.format('MANAWAVE_LEN %.0fm charge=%.0f%% scaleX=%.2f rays=%d%s',length/100,(ratio or 0)*100,M.RAY_SCALE.X*(fx.grow or 1),1+#(fx.segs or{}),hitLen and hitLen<length and string.format(' contact=%.0fm (beam goes on)',hitLen/100)or''))end -- MANAWAVE_LEN diag (job 2139: rays / contact)
  if (ratio or 0)>=.75 and os.clock()>=(fx.aliveAt or 0)then fx.aliveAt=os.clock()+M.ALIVE_EVERY -- job 1790 MANAWAVE_ALIVE: proof that the ray lives, animates (age < relay period) and starts at the hands
   local now=os.clock();local act,mact,gap='?','?',-1
   pcall(function()act=tostring(fx.ray:IsActive())end);if valid(fx.muzzle)then pcall(function()mact=tostring(fx.muzzle:IsActive())end)end
   pcall(function()local p=fx.ray:K2_GetComponentLocation();local dx,dy,dz=tonumber(p.X)-start.X,tonumber(p.Y)-start.Y,tonumber(p.Z)-start.Z;gap=math.sqrt(dx*dx+dy*dy+dz*dz)end)
   log(string.format('MANAWAVE_ALIVE fire %.1fs ray#%d age=%.1fs active=%s startGap=%.0fuu muzzle#%d active=%s nextRelay=%.1fs retiring=%d len=%.0fm',
    now-(fx.firedAt or now),fx.rays or 1,now-(fx.rayAt or now),act,gap,fx.muzzles or 1,mact,M.RELAY and math.max(0,(fx.relayAt or now)-now)or -1,#(fx.retire or{}),length/100))
  end
  return true
 end
 function r.stop(fx)
  if type(fx)~='table'or fx.IsValid then return fallback.stop(fx)end
  if fx.razul then return fallback.stop(fx.razul)end
  local hadSphere=fx.sphere~=nil
  retireDue(fx,0,true) -- job 1790: relayed rays / muzzles still in their overlap
  if fx.segs then local n=fx.segMax or 0;for _,s in ipairs(fx.segs)do fallback.stopNow(s.c)end;fx.segs=nil;if n>0 then log(string.format('MANAWAVE_SEGMENTS end: up to %d rays, %d spawned',n+1,fx.segSpawned or 0))end end -- Claude 2026-11-21 job 2139
  if fx.rays and fx.rays>1 then log(string.format('MANAWAVE_RELAY end: %d rays / %d muzzles over %.1fs of fire',fx.rays,fx.muzzles or 1,os.clock()-(fx.firedAt or os.clock())))end
  for _,k in ipairs({'orb','ray','muzzle','hit','sphere'})do if fx[k]then fallback.stopNow(fx[k])end end -- job 1740: + MANAWAVE_SPHERE
  if hadSphere then fx.sphere=nil;log('MANAWAVE_SPHERE_STOP beam sphere destroyed')end -- job 1741
 end
 return r
end
return M
