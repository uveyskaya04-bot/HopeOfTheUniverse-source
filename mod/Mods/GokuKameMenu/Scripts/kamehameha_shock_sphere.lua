-- Claude 2026-10-21/22: shock-wave sphere for >=75% Kamehameha detonations (user requests 23:47 / 00:36).
-- A second ball next to the native atomic fireball: almost white in the middle, transparent towards its
-- rim (M_ShockSphere: unlit translucent two-sided, outside 1-Fresnel, inside a faint haze), growing at the
-- speed of sound (343 m/s) from the blast centre. It fades as it grows and ends at 20x the crater radius;
-- passing the player it keeps going (it is seen from inside). Sound is tied to the ball: a low rumble
-- rises in volume/pitch while the front approaches the listener, and the shock-wave hit sound + camera
-- shake fire when the front actually reaches the listener (onArrive). Characters the front passes are
-- pushed away (LaunchCharacter), never damaged.
-- v3 Claude 2026-10-22 (user 21:02): the old rumble and the hit sound are replaced. A shock "hitbox" (a smaller shock ball)
-- leaves the blast centre and homes on the player at the speed of sound; it carries the two new sounds and their timing
-- is recomputed every tick from the remaining distance until it hits:
--   ShockImpact   (15.2 s, explosion at the start, impact part 6-7 s): starts with the blast, its 6.0 s mark is kept on the
--                 moment of impact (playback rate within 0.6-1.6x, otherwise it is re-cut: started later / looped back);
--   ShockApproach (4.3 s): starts when the hit is <=4 s away so that its 4.0 s mark lands on the impact.
-- At the impact the ball bursts (grows and fades), camera shake as before (feedback.arriveSilent), no old hit sound.
local M={SPEED=34300,SEEK_R=600,MAX_FACTOR_NOTE="80 keeps the pre-21:02 reach (crater 4x smaller)",BURST=.6,IMPACT_AT=6.0,APPROACH_AT=4.0,RATE_MIN=.6,RATE_MAX=1.6,
 IMPACT='/Game/GokuShockAudio/ShockImpact.ShockImpact',APPROACH='/Game/GokuShockAudio/ShockApproach.ShockApproach',MAX_FACTOR=80,START_OPACITY=.85,PUSH_SPEED=4500,PUSH_UP=.35,SCAN=48,MAX_WAVES=2,
 RUMBLE='/Game/GokuNuclearVariants/Explosion_Variant_05.Explosion_Variant_05',RUMBLE_MIN=.05,RUMBLE_MAX=1.2,FADE=2.5}
-- Claude 2026-10-30 (user 19:27): SUN_SPHERE visual = native statue-portal sky spheres instead of the white ball (tune EffectSize here).
M.SUN=true;M.SUN_PATH='/Game/ExplosionEffect/Niagara/NS_sUN_Explosion05';M.SUN_PER=1000;M.SUN_MIN=3;M.SUN_MAX=250
M.SUN_COLOR={R=.4773,G=.4267,B=1,A=1};M.SUN_SCALECOLOR=10
function M.sunSize(maxRadius)return math.max(M.SUN_MIN,math.min(M.SUN_MAX,maxRadius/M.SUN_PER))end
local function valid(o)return o and o:IsValid()end
local function finite(x)return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function same(a,b)return valid(a) and valid(b) and a:GetFullName()==b:GetFullName()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.radiusAt(age,max)return math.min(max,math.max(0,age)*M.SPEED)end
function M.opacity(fraction)local f=math.max(0,math.min(1,fraction));return M.START_OPACITY*(1-f)^1.5 end
function M.push(distance,max)
 local f=math.max(0,math.min(1,distance/math.max(1,max)))
 return M.PUSH_SPEED*(1-f)^.5
end
-- Approach loudness/pitch from how much of the initial gap is already closed (0..1).
function M.rumble(closed)
 local c=math.max(0,math.min(1,closed))
 return M.RUMBLE_MIN+(M.RUMBLE_MAX-M.RUMBLE_MIN)*c*c,.75+.4*c
end
-- playback control for a sound whose mark `at` must coincide with the impact `remaining` seconds from now.
-- returns rate, and a new start offset when the sound has to be re-cut (nil = keep playing).
function M.sync(pos,at,remaining,rmin,rmax)
 rmin=rmin or M.RATE_MIN;rmax=rmax or M.RATE_MAX
 if remaining<=0 then return 1,(math.abs(pos-at)>.25)and at or nil end
 local need=at-pos
 if need<=0 then return 1,at-remaining>0 and math.max(0,at-remaining)or 0 end
 local r=need/remaining
 if r>rmax then return 1,math.max(0,at-remaining)end
 if r<rmin then
  if need<1.0 and remaining>3 then return rmin,math.max(0,pos-2.5)end -- far away: loop the build-up back
  return rmin,nil
 end
 return r,nil
end
function M.new(log)
 local s={};local mesh,mat,retained;local waves={}
 local sounds,sound -- defined below, used by prepare (startup preload of the shock sounds)
 local g=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local function load(name,class)
  local path='/Game/GokuShockSphere/'..name;local o=StaticFindObject(path..'.'..name)
  do local okP,SP=pcall(require,'goku_skill_preload');if okP and type(SP)=='table'then if name:find('Library',1,true)then return nil end;return SP.get(path..'.'..name,class)end end -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: no blocking load in the blast (job 1501: no library)
  if not valid(o)then
   local r=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if valid(r)then pcall(function()o=r:GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName('/Game/GokuShockSphere'),AssetName=FName(name),AssetClass=FName(class)})end)end
  end
  return o
 end
local sunSystem,sunRetained,sunPath,fxLive={},nil,nil,{} -- BLAST_FX_CHOICE: system cache per path
 -- Claude 2026-10-30 (user 21:31 'efekt bitmiyor'): FX_SWEEP own real-time cleanup timer, independent of the beam/detonation tick.
 local fxGuard=false;local gsFx=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local function sweepFx()
  for i=#fxLive,1,-1 do local e=fxLive[i];local now
   pcall(function()if valid(e.ctx)then now=gsFx:GetRealTimeSeconds(e.ctx)end end)
   if now and e.t0 and now-e.t0>e.age then e.age=now-e.t0 end
   if not e.stopped and e.age>=e.once and valid(e.c)then e.stopped=true;pcall(function()e.c:Deactivate()end)end
   if e.age>=e.life or not valid(e.c)then
    if valid(e.c)then pcall(function()e.c:DeactivateImmediate()end);pcall(function()e.c:SetVisibility(false,true)end);pcall(function()e.c:DestroyComponent()end)end
    table.remove(fxLive,i)
   end
  end
 end
 -- Claude 2026-11-07 job 1381 REGEN_ASYNC: was a real LoopAsync 100 ms loop on the UE4SS async thread (Lua VM race); now the game-thread
 --  scheduler of goku_travel_guard, same 100 ms sweep.
 do local okT,Travel=pcall(require,'goku_travel_guard')
  if okT and type(Travel)=='table'and type(Travel.loop)=='function'then
   Travel.loop(100,function()if #fxLive==0 then return false end;pcall(sweepFx);return false end,'kamehameha_shock_sphere')
  end
 end
 local function sun(path)
  path=path or M.SUN_PATH
  if valid(sunSystem[path])then return sunSystem[path]end
  local p=path;local n=p:match('[^/]+$');local o=StaticFindObject(p..'.'..n)
  if not valid(o)then pcall(function()o=require('goku_skill_preload').get(p..'.'..n,'NiagaraSystem')end)end -- job 1492 SKILL_PRELOAD (was a registry / LoadAsset load in the blast)
  if valid(o)then
   sunSystem[path]=o
   pcall(function()local cls=StaticFindObject('/Script/Engine.ObjectLibrary');local list={};for _,v in pairs(sunSystem)do if valid(v)then list[#list+1]=v end end
    if not valid(sunRetained)then sunRetained=StaticConstructObject(cls,cls:GetOuter(),FName('GokuSunSphereRetained'),0x80,0,false,false,nil)end;sunRetained:SetPropertyValue('Objects',list)end)
  end
  return sunSystem[path]
 end
 function s.prepare()
  if M.SUN then for _,c in ipairs(require('blast_fx_choice').selected())do pcall(sun,c[1])end end -- BLAST_MULTI preload
  if valid(mesh) and valid(mat)then return true end
  if not valid(retained)then
   local src=load('GokuShockSphereLibrary','ObjectLibrary')
   if valid(src)then retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuShockSphereRetained'),0x80,0,false,false,src)end
  end
  if not valid(mesh)then mesh=load('SM_ShockSphere','StaticMesh')end
  if not valid(mat)then mat=load('M_ShockSphere','Material')end
  pcall(sound,M.IMPACT);pcall(sound,M.APPROACH)
  return valid(mesh) and valid(mat)
 end
 local function stopSound(c)if valid(c)then pcall(function()c:Stop();c:DestroyComponent()end)end end
 sounds={}
 sound=function(path)
  local o=sounds[path];if valid(o)then return o end
  o=StaticFindObject(path)
  if not valid(o)then pcall(function()o=require('goku_skill_preload').get(path,'SoundWave')end);if valid(o)then sounds[path]=o end;return valid(o)and o or nil end -- job 1492 SKILL_PRELOAD
  if not valid(o)then
   local n=path:match('%.(.+)$');local pk=path:match('^(.-)%.')
   local r=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if valid(r)then pcall(function()o=r:GetAsset({ObjectPath=FName(path),PackageName=FName(pk),PackagePath=FName('/Game/GokuShockAudio'),AssetName=FName(n),AssetClass=FName('SoundWave')})end)end
  end
  if valid(o)then sounds[path]=o end;return o
 end
 local function retire(w)
  if valid(w.actor)then pcall(function()w.actor:K2_DestroyActor()end)end
  if valid(w.seeker)then pcall(function()w.seeker:K2_DestroyActor()end)end
  stopSound(w.sound);w.sound=nil
  -- the impact sound keeps its tail after the hit; only cut it when the wave is retired early
  if not w.arrived then stopSound(w.impact);stopSound(w.approach)end
 end
 local function apply(w)
  local scale=math.max(w.r,100)/50 -- engine sphere: 50 cm radius
  w.comp:SetWorldScale3D({X=scale,Y=scale,Z=scale})
  if valid(w.mid)then w.mid:SetScalarParameterValue(FName('Opacity'),M.opacity(w.r/w.max))end
 end
local function listenerPos(w)
  local p
  pcall(function()local cam=prop(w.pc,'PlayerCameraManager');if valid(cam)then p=cam:GetCameraLocation()end end)
  if not p and valid(w.context)then pcall(function()p=w.context:K2_GetActorLocation()end)end
  return p
 end
 local function listener(w)
  local p
  pcall(function()local cam=prop(w.pc,'PlayerCameraManager');if valid(cam)then p=cam:GetCameraLocation()end end)
  if not p and valid(w.context)then pcall(function()p=w.context:K2_GetActorLocation()end)end
  if p then local dx,dy,dz=p.X-w.center.X,p.Y-w.center.Y,p.Z-w.center.Z;return math.sqrt(dx*dx+dy*dy+dz*dz)end
 end
 -- Claude 2026-11-20 job 1810 FX_LATE: age0 = seconds since the blast when the sphere starts late (kamehameha_detonation retries the start
 --  while the mesh / material are not resident; M.assetsMissing tells it why start returned false); the front starts at that radius.
 function s.start(owner,center,maxRadius,exclude,onArrive,gain,age0)
  if not finite(maxRadius) or maxRadius<=0 then return false end
  if not s.prepare()then M.assetsMissing=true;if not finite(age0)then log('KAME_SHOCK sphere assets missing')end;return false end
  M.assetsMissing=false
  while #waves>=M.MAX_WAVES do local old=table.remove(waves,1);if old.onArrive and not old.arrived then old.arrived=true;pcall(old.onArrive)end;retire(old)end
  local world=owner.actor:GetWorld()
  local actor=world:SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),center,{Pitch=0,Yaw=0,Roll=0})
  assert(valid(actor),'shock sphere actor spawn failed')
  local a0=finite(age0)and math.max(0,math.min(5,age0))or 0 -- job 1810
  local w={audioGain=gain or 1,actor=actor,center={X=center.X,Y=center.Y,Z=center.Z},max=maxRadius,r=M.radiusAt(a0,maxRadius),age=a0,context=owner.actor,pc=owner.pc,world=world,pushed={},targets={},cursor=1,pushedCount=0,onArrive=onArrive}
  local ok,why=pcall(function()
   local c=actor:GetPropertyValue('StaticMeshComponent');assert(valid(c),'no mesh component')
   c:SetMobility(2);c:SetCollisionEnabled(0);c:SetCastShadow(false);c:SetStaticMesh(mesh)
   w.comp=c;w.mid=c:CreateDynamicMaterialInstance(0,mat,FName('None'))
   apply(w)
  end)
  if not ok then retire(w);error(why)end
  if M.SUN then
   local sok,swhy=pcall(function()
    local C=require('blast_fx_choice') -- BLAST_MULTI: every ticked effect, each once
    if C.clean()then w.comp:SetVisibility(false,true);w.hidden=true end -- clean test: white sphere aside (SHOCK_HIDDEN)
    local lib=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary');local names={}
    local list=C.selected()
    if C.seqOn()then local i=C.seqNext();list={C.LIST[i]} -- SIRAYLA_TEST: one effect per detonation, name on screen
     pcall(function()require('blast_fx_label').show(string.format('TEST %d/%d: %s',i,#C.LIST,C.short(C.LIST[i])),7)end)end
    for _,choice in ipairs(list)do
     local one,why=pcall(function()
      local sys=sun(choice[1]);assert(valid(sys),choice[1]..' not loaded')
      local o=C.opt(choice);local kind=choice[2];local amount=C.amount(kind,maxRadius,choice,M.lastBlast);local k=kind=='actor'and amount or 1
      local nc=lib:SpawnSystemAtLocation(owner.actor,sys,center,{Pitch=0,Yaw=0,Roll=0},{X=k,Y=k,Z=k},true,false,0,false)
      assert(valid(nc),'spawn failed')
      if kind=='size'then
       for _,n in ipairs({'EffectSize','User.EffectSize'})do pcall(function()nc:SetVariableFloat(FName(n),amount)end)end
       for _,n in ipairs({'ScaleColor','User.ScaleColor'})do pcall(function()nc:SetVariableFloat(FName(n),M.SUN_SCALECOLOR)end)end
       if choice[1]==M.SUN_PATH then for _,n in ipairs({'Color','User.Color'})do pcall(function()nc:SetVariableLinearColor(FName(n),M.SUN_COLOR)end)end end
      elseif kind=='scale'then
       for _,n in ipairs({'Scale','User.Scale','scale','User.scale'})do pcall(function()nc:SetVariableFloat(FName(n),amount)end)end
      end
      for _,e in ipairs(o.disable or{})do pcall(function()nc:SetEmitterEnable(FName(e),false)end)end
      nc:Activate(true)
      local t0;pcall(function()t0=gsFx:GetRealTimeSeconds(owner.actor)end)
      fxLive[#fxLive+1]={c=nc,age=0,once=o.once or C.ONCE,life=o.life or C.LIFE,ctx=owner.actor,t0=t0} -- FX_SWEEP real time
      names[#names+1]=string.format('%s=%.1f',C.short(choice),amount)
     end)
     if not one then names[#names+1]=C.short(choice)..' FAILED '..tostring(why)end
    end
    w.sunName=#names>0 and table.concat(names,' ')or'KAPALI';w.sunSize=#names
   end)
   if not sok then log('KAME_SHOCK blast fx unavailable: '..tostring(swhy))else log(string.format('KAME_SHOCK blast fx %s amount=%.1f (white sphere kept)',tostring(w.sunName),w.sunSize or 0))end
  end
  local function excluded(a)for _,e in ipairs(exclude or{})do if same(a,e)then return true end end;return false end
  local found,list=pcall(FindAllOf,'Character')
  for _,a in ipairs(found and list or{})do
   pcall(function()if valid(a) and same(a:GetWorld(),world) and not excluded(a) and not a:IsActorBeingDestroyed()then w.targets[#w.targets+1]=a end end)
  end
  w.gap0=listener(w)
  -- the hitbox: a smaller shock ball homing on the player, carrying the synchronised sounds
  if w.gap0 and w.gap0<maxRadius then
   pcall(function()
    local a=world:SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),center,{Pitch=0,Yaw=0,Roll=0})
    if not valid(a)then return end
    local c=a:GetPropertyValue('StaticMeshComponent');c:SetMobility(2);c:SetCollisionEnabled(0);c:SetCastShadow(false);c:SetStaticMesh(mesh)
    local mid=c:CreateDynamicMaterialInstance(0,mat,FName('None'))
    local k=M.SEEK_R/50;c:SetWorldScale3D({X=k,Y=k,Z=k})
    if valid(mid)then mid:SetScalarParameterValue(FName('Opacity'),M.START_OPACITY)end
    w.seeker,w.seekComp,w.seekMid=a,c,mid;w.seekPos={X=center.X,Y=center.Y,Z=center.Z}
    if w.hidden then c:SetVisibility(false,true)end -- clean test: the hitbox ball stays invisible too
   end)
   local snd=sound(M.IMPACT)
   do local okD,D=pcall(require,'goku_db_sfx');if okD and type(D)=='table'and D.muteShock()then snd=nil;w.dbMuted=true end end -- Claude 2026-11-21 job 2130 DB_SFX: SESLER DRAGON BALL = no ShockImpact (one A + one B per blast)
   if valid(snd)and valid(g)then
    pcall(function()w.impact=g:SpawnSound2D(owner.actor,snd,w.audioGain,1,0,nil,false,true)end)
    w.impactPos=0;w.ic={pos=0,rate=1}
   end
  end
  waves[#waves+1]=w
  log(string.format('KAME_SHOCK sphere started max=%.0fm (%.1fs at 343 m/s) listener=%sm hitbox=%s impactSound=%s pushTargets=%d',maxRadius/100,maxRadius/M.SPEED,w.gap0 and string.format('%.0f',w.gap0/100) or '?',tostring(valid(w.seeker)),tostring(valid(w.impact)),#w.targets))
  return true
 end
 -- SHOCK_RETIRE (crash 04.11 19:00:22, UE4SS ProcessEvent on a freed actor): the sweep used to revisit every target for the whole
 -- 46 s sphere, even ones already pushed or destroyed (a beam-killed Destroyer flung out of the world was garbage collected while the
 -- sphere still called IsActorBeingDestroyed on it). A target is now dropped from the list for good the first time it is invalid,
 -- being destroyed, or pushed, so no stale handle is ever touched again.
 local function sweep(w)
  local n=math.min(M.SCAN,#w.targets)
  for _=1,n do
   if #w.targets==0 then return end
   if w.cursor>#w.targets then w.cursor=1 end
   local i=w.cursor;local a=w.targets[i];local drop=true
   pcall(function()
    if not valid(a) or a:IsActorBeingDestroyed()then return end
    local p=a:K2_GetActorLocation();local dx,dy,dz=p.X-w.center.X,p.Y-w.center.Y,p.Z-w.center.Z
    local d=math.sqrt(dx*dx+dy*dy+dz*dz)
    if d>w.r then drop=false;return end
    w.pushedCount=w.pushedCount+1
    local str=M.push(d,w.max);if d<1 then dx,dy,dz,d=0,0,1,1 end
    a:LaunchCharacter({X=dx/d*str,Y=dy/d*str,Z=math.abs(dz/d)*str*.3+str*M.PUSH_UP},true,true)
   end)
   if drop then w.targets[i]=w.targets[#w.targets];w.targets[#w.targets]=nil else w.cursor=i%#w.targets+1 end
  end
 end
 local function steer(c,cur,at,remaining,rmin,rmax,dt)
  -- advance our own playhead estimate, then retime / re-cut
  local rate,cut=M.sync(cur.pos,at,remaining,rmin,rmax)
  if cut then pcall(function()c:Play(cut)end);cur.pos=cut end
  if math.abs((cur.rate or 1)-rate)>.01 then pcall(function()c:SetPitchMultiplier(rate)end);cur.rate=rate end
 end
 local function seek(w,dt)
  if w.arrived then
   -- burst at the player, then remove the hitbox
   if valid(w.seekComp)then
    w.burst=(w.burst or 0)+dt;local f=math.min(1,w.burst/M.BURST)
    local k=(M.SEEK_R*(1+3*f))/50;pcall(function()w.seekComp:SetWorldScale3D({X=k,Y=k,Z=k})end)
    if valid(w.seekMid)then pcall(function()w.seekMid:SetScalarParameterValue(FName('Opacity'),M.START_OPACITY*(1-f))end)end
    if f>=1 then pcall(function()w.seeker:K2_DestroyActor()end);w.seeker=nil;w.seekComp=nil end
   end
   return
  end
  if not w.seekPos then return end
  local p=listenerPos(w);if not p then return end
  local dx,dy,dz=p.X-w.seekPos.X,p.Y-w.seekPos.Y,p.Z-w.seekPos.Z
  local d=math.sqrt(dx*dx+dy*dy+dz*dz)
  local step=M.SPEED*dt
  if d<=math.max(step,M.SEEK_R*.5)then
   w.arrived=true;w.burst=0
   if w.onArrive then local ok,why=pcall(w.onArrive);if not ok then log('KAME_SHOCK arrival '..tostring(why))end end
   if valid(w.impact)and w.impactPos then steer(w.impact,w.ic,M.IMPACT_AT,0)end
   log(string.format('KAME_SHOCK hitbox reached the player after %.1fs',w.age))
   return
  end
  w.seekPos={X=w.seekPos.X+dx/d*step,Y=w.seekPos.Y+dy/d*step,Z=w.seekPos.Z+dz/d*step}
  if valid(w.seeker)then pcall(function()w.seeker:K2_SetActorLocation(w.seekPos,false,{},true)end)end
  local remaining=(d-M.SEEK_R*.5)/M.SPEED
  -- impact sound: its 6 s mark on the hit
  if valid(w.impact)then
   w.ic=w.ic or{pos=0,rate=1};w.ic.pos=w.ic.pos+dt*(w.ic.rate or 1)
   steer(w.impact,w.ic,M.IMPACT_AT,remaining)
  end
  -- approach sound: from 4 s before the hit, its 4 s mark on the hit
  if not w.approach and remaining<=M.APPROACH_AT then
   local snd=(not w.dbMuted)and sound(M.APPROACH)or nil -- job 2130: no ShockApproach either when the blast was a DB one
   if valid(snd)and valid(g)then
    local off=math.max(0,M.APPROACH_AT-remaining)
    pcall(function()w.approach=g:SpawnSound2D(w.context,snd,w.audioGain,1,off,nil,false,true)end)
    w.ac={pos=off,rate=1}
   end
  elseif valid(w.approach)and w.ac then
   w.ac.pos=w.ac.pos+dt*(w.ac.rate or 1)
   steer(w.approach,w.ac,M.APPROACH_AT,remaining,.75,1.35)
  end
 end
 function s.tick(dt)
  pcall(function()require('blast_fx_label').tick((type(dt)=='number'and dt==dt)and math.max(0,math.min(.5,dt))or 0)end) -- SIRAYLA_TEST caption
  for i=#fxLive,1,-1 do local e=fxLive[i];e.age=e.age+((type(dt)=='number'and dt==dt)and math.max(0,math.min(.5,dt))or 0) -- BLAST_ONCE: stop spawning after `once`, remove after `life`
   end;pcall(sweepFx) -- FX_SWEEP from the tick as well
  dt=finite(dt) and math.max(0,math.min(.5,dt)) or 0
  for i=#waves,1,-1 do
   local w=waves[i]
   local current=valid(w.actor) and valid(w.context) and same(w.world,w.context:GetWorld())
   if not current then retire(w);table.remove(waves,i)
   else
    if w.r<w.max then
     w.age=w.age+dt;w.r=M.radiusAt(w.age,w.max)
     pcall(apply,w);sweep(w)
    end
    local ok,why=pcall(seek,w,dt);if not ok and not w.err then w.err=true;log('KAME_SHOCK hitbox '..tostring(why))end
    -- keep everything until the sphere is full grown and the hitbox has hit / burst
    if w.r>=w.max and(w.arrived or not w.seekPos)and not valid(w.seeker)then
     log(string.format('KAME_SHOCK sphere finished pushed=%d arrived=%s',w.pushedCount,tostring(w.arrived==true)))
     retire(w);table.remove(waves,i)
    end
   end
  end
 end
 function s.stop()for i=#waves,1,-1 do retire(waves[i]);table.remove(waves,i)end end
 -- Claude 2026-11-19 job 1578 BEAM_FX_TRAVEL (scan 19.11f): the shock spheres (actor, seeker, context) and the blast FX
 --  sweep list (component, context) are dropped on a map change (Lua only); s.tick / the 100 ms sweep no longer read the old world.
 do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and T.listen then T.listen(function()waves={};fxLive={} end)end end
 return s
end
return M
