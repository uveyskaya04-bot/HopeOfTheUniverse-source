-- Claude 2026-11-22 job 2230 AURA_LIGHT (user 22.11 01:03 / 01:15, approved diagrams aura_isik_mesafe.png + aura_isik_akici.png:
--  'auranin akisindaki gibi sabit degil akici bir isik'): the player's Sparking Zero aura lights the surroundings (ground, walls, nearby
--  characters) with ONE movable point light in the aura colour, alive like the aura itself.
--  * Source of truth = goku_dbsz_aura on the player's state (main.lua): active.dbszAura exists only while our aura is really drawn
--    (F4 on, an aura form or a ki charge; Base without aura = none). Its phase gives idle / charge / transform, its cfg.colors.LightSmokeColor
--    (the same table the aura systems and the native tint use; Broly's uniqueNative first) gives the colour.
--  * Off: AURA ISIGI = KAPALI (Mods/GokuVisualPreview/aura_light.txt 'off'), F4 off (main's auraEnabled, else the shared variable
--    GokuAuraF4 of job 2221), no hero / F1 vanilla, game menu or cinematic quiet of main.lua, a cutscene (the controller's bCinematicMode,
--    or a CineCameraActor view target), no aura. Photo mode: Travel.loop skips the rounds, the light stays as it was (frozen, still lit).
--  * Light: legacy falloff (bUseInverseSquaredFalloff=false, LightFalloffExponent=2 -> (1-(d/R)^2)^2), no shadows, radius idle 8 m,
--    charge 15 m, transform flash 25 m and x3 intensity decaying over 1.5 s. Flicker = smooth value noise (idle 7 Hz +-12 %, charge
--    11 Hz +-22 %), breathing (0.8 Hz +-10 % / 1.6 Hz +-15 %) on the intensity, radius +-6 % / +-9 %, the source slides +-30 cm along
--    the body with the breathing, spring follow (0.2 s lag), x AURA ISIGI PARLAKLIK (aura_light_bright.txt, x0.25 - x3, 0.25 steps).
--  * Cost: ONE PointLight actor per world, spawned the first time it is needed and reused (hidden while off; never one per frame, at most
--    M.MAX_SPAWNS per world); 33 ms game-thread loop (Travel.loop, native timer); per lit round 1 socket read + up to 3 setters (each
--    skipped when the change is tiny; the radius at 15 Hz unless a flash runs). Own Lua time is measured: one 'AURA_LIGHT PERF' line a
--    minute; above M.BUDGET ms/s the loop drops to 15 Hz by itself. No FindAllOf, no hook.
--  * Handles: the light actor's path is kept; on a map change (Travel.listen) the handle is dropped without any call (it dies with the
--    world); every second it is found again BY PATH and compared by address. The hero's body comes fresh from main's state every round.
--  Optional (read only, never written): Mods/GokuVisualPreview/aura_light_tune.txt lines base=3 charge=4.5 flash=3 idle_r=800
--  charge_r=1500 flash_r=2500 height=0 (cm, added to the chest) hz=30 - for tuning without a reinstall (re-read every 5 s).
--  Undo: delete the AURA_LIGHT block in main.lua (or AURA ISIGI = KAPALI).
local M={STEP_MS=33,FILE='Mods/GokuVisualPreview/aura_light.txt',BRIGHT_FILE='Mods/GokuVisualPreview/aura_light_bright.txt',
 TUNE_FILE='Mods/GokuVisualPreview/aura_light_tune.txt',CLASS='/Script/Engine.PointLight',
 BASE=3,CHARGE=4.5,FLASH=3,IDLE_R=800,CHARGE_R=1500,FLASH_R=2500,FLASH_T=1.5,HEIGHT=0,
 IDLE={fhz=7,famp=.12,bhz=.8,bamp=.10,ramp=.06},CHG={fhz=11,famp=.22,bhz=1.6,bamp=.15,ramp=.09},
 SLIDE=30,LAG=.2,SNAP=1500,FADE_IN=.25,FADE_OUT=.2,HOLD=.35,BLEND=.3,SOCKET='spine_03',CHEST_Z=120,
 SCENE_DT=.5,MIN_MUL=.25,MAX_MUL=3,MUL_STEP=.25,MAX_SPAWNS=4,SPAWN_RETRY=2,BUDGET=1.0,FALLBACK_INV=8000,SOURCE_R=25}
M.version=2230
-- pure helpers --------------------------------------------------------------------------------------------------------------------------
function M.clamp(x,a,b)if x<a then return a elseif x>b then return b end;return x end
function M.roundMul(x)x=tonumber(x);if not x or x~=x or math.abs(x)==math.huge then return 1 end
 x=math.floor(x/M.MUL_STEP+.5)*M.MUL_STEP;return M.clamp(x,M.MIN_MUL,M.MAX_MUL)end
function M.settingOn(text)return not(tostring(text or''):lower():match('^%s*off'))end
function M.parseMul(text)local v=tonumber((tostring(text or''):match('[%d%.]+')));if not v then return 1 end;return M.roundMul(v)end
-- the light's own radial falloff (UE legacy lights): (1 - (d/R)^2)^2, 0 at and beyond R
function M.falloff(d,R)if R<=0 then return 0 end;local x=1-(d/R)^2;if x<=0 then return 0 end;return x*x end
-- the transformation flash envelope: 1 at t=0, 0 from FLASH_T on, smooth decay
function M.flashEnv(t)if not t or t<0 or t>=M.FLASH_T then return 0 end;local x=1-t/M.FLASH_T;return x*x end
-- smooth value noise in [-1, 1] (deterministic table, smoothstep between the knots)
local NOISE={};do local s=2230;for i=0,255 do s=(s*1103515245+12345)%2147483648;NOISE[i]=(s/2147483648)*2-1 end end
function M.noise(x)local i=math.floor(x);local f=x-i;f=f*f*(3-2*f);local a=NOISE[i%256];local b=NOISE[(i+1)%256];return a+(b-a)*f end
function M.mix(a,b,w)return a+(b-a)*w end
-- colour of the aura form: Broly's uniqueNative, else the aura cfg's LightSmokeColor (same table the aura systems use), peak = 1
function M.colorOf(form,cfg,shared,profiles,forms)
 local rgb=shared and shared.uniqueNative and shared.uniqueNative[form]
 if not rgb and cfg and cfg.colors then rgb=cfg.colors.LightSmokeColor end
 if not rgb and profiles and forms then local donor=(shared and shared.donors and shared.donors[form])or form
  local p=profiles.profiles and profiles.profiles[forms[form]or forms[donor]or'']; rgb=p and p.colors and p.colors.LightSmokeColor end
 if not rgb then return{1,1,1}end
 local peak=math.max(rgb[1],rgb[2],rgb[3],1e-3);return{rgb[1]/peak,rgb[2]/peak,rgb[3]/peak}
end
-- what the light should do now: mode = off | idle | charge | transform, reason, form
function M.decide(s)
 if not s.setting then return'off','setting'end
 if not s.f4 then return'off','f4'end
 if not s.ready or not s.wanted then return'off','hero-off'end
 if not s.state then return'off','no-state'end
 if s.paused then return'off','menu'end
 if s.scene then return'off','cutscene'end
 local d=s.state.dbszAura
 if not d then return'off','no-aura'end
 if d.phase=='charge'then return'charge','aura',d.form end
 if d.phase=='transform'then return'transform','aura',d.form end
 return'idle','aura',d.form
end
-- one animation step (pure): A = animation record, dt seconds, mode, now, tune T -> intensity, radius, slide (cm)
function M.step(A,dt,mode,now,T)
 T=T or M
 local lit=mode~='off'
 local wantCharge=(mode=='charge'or mode=='transform')and 1 or 0 -- transform: charge-level base, plus the flash
 local k=1-math.exp(-dt/M.BLEND)
 A.w=(A.w or 0)+(wantCharge-(A.w or 0))*k
 local w=A.w
 local P={fhz=M.mix(M.IDLE.fhz,M.CHG.fhz,w),famp=M.mix(M.IDLE.famp,M.CHG.famp,w),bhz=M.mix(M.IDLE.bhz,M.CHG.bhz,w),
  bamp=M.mix(M.IDLE.bamp,M.CHG.bamp,w),ramp=M.mix(M.IDLE.ramp,M.CHG.ramp,w)}
 A.np=(A.np or 0)+P.fhz*dt;A.bp=((A.bp or 0)+2*math.pi*P.bhz*dt)%(2*math.pi)
 local baseI=M.mix(T.BASE,T.CHARGE,w);local baseR=M.mix(T.IDLE_R,T.CHARGE_R,w)
 if A.Rb==nil then A.Rb=baseR;A.Ib=baseI end
 A.Rb=A.Rb+(baseR-A.Rb)*k;A.Ib=A.Ib+(baseI-A.Ib)*k
 local fade=lit and dt/M.FADE_IN or -dt/M.FADE_OUT
 A.vis=M.clamp((A.vis or 0)+fade,0,1)
 local e=M.flashEnv(A.flashAt and(now-A.flashAt)or nil)
 local breath=math.sin(A.bp)
 local I=A.Ib*(1+P.famp*M.noise(A.np))*(1+P.bamp*breath)*(1+(T.FLASH-1)*e)
 local R=A.Rb*(1+P.ramp*breath);R=R+(T.FLASH_R-R)*e
 return I*A.vis,R,M.SLIDE*breath,e,A.vis
end
-- spring follow (pure): position record p, target t, dt -> new position (snaps on teleports / the first round)
function M.follow(p,t,dt)
 if not p then return{X=t.X,Y=t.Y,Z=t.Z},true end
 local dx,dy,dz=t.X-p.X,t.Y-p.Y,t.Z-p.Z
 if dx*dx+dy*dy+dz*dz>M.SNAP*M.SNAP then return{X=t.X,Y=t.Y,Z=t.Z},true end
 local k=1-math.exp(-dt/M.LAG);return{X=p.X+dx*k,Y=p.Y+dy*k,Z=p.Z+dz*k},false
end
function M.parseTune(text)
 local T={BASE=M.BASE,CHARGE=M.CHARGE,FLASH=M.FLASH,IDLE_R=M.IDLE_R,CHARGE_R=M.CHARGE_R,FLASH_R=M.FLASH_R,HEIGHT=M.HEIGHT,HZ=30}
 local map={base='BASE',charge='CHARGE',flash='FLASH',idle_r='IDLE_R',charge_r='CHARGE_R',flash_r='FLASH_R',height='HEIGHT',hz='HZ'}
 for line in tostring(text or''):gmatch('[^\r\n]+')do local key,v=line:match('^%s*([%a_]+)%s*=%s*([%-%d%.]+)')
  if key and map[key:lower()]and tonumber(v)then T[map[key:lower()]]=tonumber(v)end end
 T.BASE=M.clamp(T.BASE,0,1000);T.CHARGE=M.clamp(T.CHARGE,0,1000);T.FLASH=M.clamp(T.FLASH,1,10)
 T.IDLE_R=M.clamp(T.IDLE_R,100,10000);T.CHARGE_R=M.clamp(T.CHARGE_R,100,10000);T.FLASH_R=M.clamp(T.FLASH_R,100,20000)
 T.HEIGHT=M.clamp(T.HEIGHT,-200,200);T.HZ=(T.HZ>=20)and 30 or 15
 return T
end
-- runtime -------------------------------------------------------------------------------------------------------------------------------
function M.new(o)
 -- o = {state(), enabled() (F4), paused(), wanted(), ready(), controller(), aura (goku_dbsz_aura), valid, log, travel, clock, read(path)}
 local log=o.log or function()end;local Travel=o.travel;local clock=o.clock or os.clock
 local valid=o.valid or function(x)if x==nil then return false end;local ok,v=pcall(function()return x:IsValid()end);return ok and v==true end
 local read=o.read or function(p)local ok,f=pcall(io.open,p,'r');if not ok or not f then return nil end;local s=f:read('a');f:close();return s end
 local shared,profiles;pcall(function()shared=require('goku_shared_aura')end);pcall(function()profiles=require('goku_aura_profiles')end)
 local api={};local S={light=nil,comp=nil,path=nil,addr=nil,spawns=0,spawnAt=-1e9,shown=false,A={},pos=nil,last=nil,mode='off',reason='init',
  form=nil,rgb=nil,setAt=-1e9,setting=true,mul=1,tuneAt=-1e9,T=M.parseTune(nil),checkAt=0,inv=false,tick=0,
  sent={I=nil,R=nil,P=nil,C=nil},ue=0,spawnCalls=0,perfAt=nil,perfT=0,perfN=0,half=false,lastPhase=nil,lastForm=nil,offSince=nil,err=nil}
 api.S=S
 local function L(s)pcall(log,'AURA_LIGHT '..s)end
 local function addrOf(x)local ok,v=pcall(function()return x:GetAddress()end);if ok then return v end end
 local function fname(x)local ok,v=pcall(function()return x:GetFullName()end);if ok and type(v)=='string'then return v end end
 local function ue(f)S.ue=S.ue+1;return pcall(f)end
 function api.drop()S.sockComp=nil;S.light=nil;S.comp=nil;S.path=nil;S.addr=nil;S.spawns=0;S.spawnAt=-1e9;S.shown=false;S.pos=nil;S.sent={};S.inv=false end
 local function settings(now)
  if now-S.setAt<1 and now>=S.setAt then return end;S.setAt=now
  local on=M.settingOn(read(M.FILE));local mul=M.parseMul(read(M.BRIGHT_FILE))
  if on~=S.setting or mul~=S.mul then L(string.format('setting %s x%s',on and'ACIK'or'KAPALI',tostring(mul)))end
  S.setting=on;S.mul=mul
  if now-S.tuneAt>=5 or now<S.tuneAt then S.tuneAt=now;local t=read(M.TUNE_FILE);local T=M.parseTune(t);if t and not S.tuneLogged then S.tuneLogged=true
   L(string.format('tune file: base=%g charge=%g flash=%g radius %g / %g / %g cm height %g hz %d',T.BASE,T.CHARGE,T.FLASH,T.IDLE_R,T.CHARGE_R,T.FLASH_R,T.HEIGHT,T.HZ))end;S.T=T end
 end
 local function f4On()
  if o.enabled then local ok,v=pcall(o.enabled);if ok then return v==true end end
  local ok,v=pcall(function()return ModRef:GetSharedVariable('GokuAuraF4')end);return not(ok and v=='off')
 end
 -- cutscene: the controller in cinematic mode, or its view target is a CineCameraActor (a level sequence camera; the transform /
 --  skill / photo cameras of this mod are plain CameraActor and keep the light); checked every M.SCENE_DT s, the answer kept in between
 local function sceneOn(now,st)
  if S.sceneAt and now-S.sceneAt<M.SCENE_DT and now>=S.sceneAt then return S.scene end
  S.sceneAt=now;local on=false
  local pc;pcall(function()pc=o.controller()end)
  if valid(pc)then
   local ok,v=pcall(function()return pc:GetPropertyValue('bCinematicMode')end);on=ok and v==true
   if not on and st and st.actor then
    local view;ue(function()view=pc:GetViewTarget()end)
    if view~=nil and addrOf(view)~=addrOf(st.actor)then local cn='';ue(function()cn=view:GetClass():GetFName():ToString()end)
     on=tostring(cn):find('CineCamera',1,true)~=nil end -- a level sequence camera; our own cameras (transform / skill / photo) are plain CameraActor
   end
  end
  if on~=S.scene then L('cutscene '..(on and'on: light off'or'off'))end
  S.scene=on;return on
 end
 local function setProp(c,k,v)return pcall(function()c:SetPropertyValue(k,v)end)end
 local function spawn(at)
  if S.spawns>=M.MAX_SPAWNS then return false end
  local now=clock();if now-S.spawnAt<M.SPAWN_RETRY and now>=S.spawnAt then return false end
  S.spawnAt=now;S.spawns=S.spawns+1;S.spawnCalls=S.spawnCalls+1
  local pc;pcall(function()pc=o.controller()end);if not valid(pc)then L('spawn: no controller');return false end
  local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');local cls=StaticFindObject(M.CLASS)
  if not valid(gs)or not valid(cls)then L('spawn: GameplayStatics / PointLight class missing');return false end
  local tr={Translation={X=at.X,Y=at.Y,Z=at.Z},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
  local a;local ok,why=pcall(function()a=gs:BeginDeferredActorSpawnFromClass(pc,cls,tr,1,nil)end)
  if not ok or not valid(a)then L('spawn failed: '..tostring(why));return false end
  local c;pcall(function()c=a:GetPropertyValue('PointLightComponent')end);if not valid(c)then pcall(function()c=a:GetPropertyValue('LightComponent')end)end
  if valid(c)then -- before registration: the render proxy is created with these
   setProp(c,'Mobility',2);setProp(c,'CastShadows',false);setProp(c,'bUseInverseSquaredFalloff',false);setProp(c,'LightFalloffExponent',2)
   setProp(c,'AttenuationRadius',M.IDLE_R);setProp(c,'Intensity',0);setProp(c,'SourceRadius',M.SOURCE_R);setProp(c,'bVisible',false)
  end
  pcall(function()gs:FinishSpawningActor(a,tr)end)
  if not valid(c)then pcall(function()c=a:GetPropertyValue('PointLightComponent')end);if not valid(c)then pcall(function()c=a:GetPropertyValue('LightComponent')end)end end
  if not valid(c)then L('spawn: no light component');pcall(function()a:K2_DestroyActor()end);return false end
  pcall(function()c:SetMobility(2)end);pcall(function()c:SetCastShadows(false)end)
  pcall(function()c:SetUseInverseSquaredFalloff(false)end);pcall(function()c:SetLightFalloffExponent(2)end)
  pcall(function()c:SetSourceRadius(M.SOURCE_R)end);pcall(function()c:SetVisibility(false,false)end)
  local inv;pcall(function()inv=c:GetPropertyValue('bUseInverseSquaredFalloff')end);S.inv=(inv==true)
  S.light=a;S.comp=c;S.path=fname(a);S.addr=addrOf(a);S.shown=false;S.sent={};S.checkAt=now+1
  L(string.format('light ready %s (spawn %d/%d in this world)%s',tostring(S.path):match('([^%.:]+)$')or'?',S.spawns,M.MAX_SPAWNS,
   S.inv and' - legacy falloff refused, inverse-square fallback x'..M.FALLBACK_INV or' - legacy falloff exponent 2, no shadows'))
  return true
 end
 local function lightOk(now)
  if not S.light then return false end
  if not valid(S.light)or not valid(S.comp)then S.light=nil;S.comp=nil;return false end
  if now>=S.checkAt or now<S.checkAt-2 then S.checkAt=now+1 -- every second: found again by path, same address
   local again=Travel and Travel.refind and S.path and Travel.refind(S.path)
   if not again or addrOf(again)~=S.addr then L('light lost (actor gone), handle dropped');S.light=nil;S.comp=nil;S.path=nil;S.shown=false;return false end
  end
  return true
 end
 local function chest(st)
  local comp=st.component;if not valid(comp)then return nil end
  local a=addrOf(comp)
  if a==nil or a~=S.sockComp then -- a new body (pawn swap / costume): check once whether it has the chest socket
   S.sockComp=a;local p,base
   ue(function()base=comp:K2_GetComponentLocation()end);ue(function()p=comp:GetSocketLocation(FName(M.SOCKET))end)
   S.noSocket=not(p and base and math.abs(p.X-base.X)+math.abs(p.Y-base.Y)+math.abs(p.Z-base.Z)>=1)
   L('body '..(S.noSocket and'without '..M.SOCKET..': chest = mesh origin + '..M.CHEST_Z..' cm'or'chest socket '..M.SOCKET))
  end
  local p
  if S.noSocket then ue(function()p=comp:K2_GetComponentLocation()end);if p then p={X=p.X,Y=p.Y,Z=p.Z+M.CHEST_Z}end
  else ue(function()p=comp:GetSocketLocation(FName(M.SOCKET))end)end
  if p then return{X=p.X,Y=p.Y,Z=p.Z}end
 end
 local function hide()
  if S.shown and S.comp then ue(function()S.comp:SetVisibility(false,false)end);S.shown=false end
 end
 function api.tick()
  local t0=clock();S.tick=S.tick+1
  local ok,e=pcall(function()
   local now=clock()
   if(S.T.HZ<30 or S.half)and S.tick%2==1 then return end -- 15 Hz: every other round (dt below spans both)
   local dt=S.last and M.clamp(now-S.last,0,.1)or M.STEP_MS/1000;S.last=now
   settings(now)
   local st;pcall(function()st=o.state()end)
   local s={setting=S.setting,f4=f4On(),ready=(not o.ready)or o.ready()==true,wanted=(not o.wanted)or o.wanted()==true,state=st,
    paused=o.paused and o.paused()==true or false,scene=false}
   if s.setting and s.f4 and st and st.dbszAura then s.scene=sceneOn(now,st)end
   local mode,reason,form=M.decide(s)
   -- a short hold when only the aura record is missing (pawn swap / aura restart): no blink
   if mode=='off'and reason=='no-aura'and S.mode~='off'then S.offSince=S.offSince or now;if now-S.offSince<M.HOLD then mode=S.mode;form=S.form end else S.offSince=nil end
   if mode~='off'then
    local d=st and st.dbszAura
    local phase=d and d.phase or S.lastPhase
    if phase=='transform'and S.lastPhase~='transform'then S.A.flashAt=now;L('flash: transformation ('..tostring(form)..')')
    elseif form and S.lastForm and form~=S.lastForm and(not S.A.flashAt or now-S.A.flashAt>1)then S.A.flashAt=now;L('flash: form '..tostring(S.lastForm)..' -> '..tostring(form))end
    S.lastPhase=phase;S.lastForm=form or S.lastForm
    if d and d.cfg then S.rgb=M.colorOf(form or d.form,d.cfg,shared,profiles,o.aura and o.aura.forms)
    elseif not S.rgb then S.rgb=M.colorOf(form,nil,shared,profiles,o.aura and o.aura.forms)end
   else S.lastPhase=nil end
   if mode~=S.mode or reason~=S.reason then L(string.format('%s -> %s (%s)%s',S.mode,mode,reason,form and(' form '..form)or''));S.mode=mode;S.reason=reason end
   S.form=form
   local I,R,slide,env,vis=M.step(S.A,dt,mode,now,S.T)
   if vis<=0 then hide();if mode=='off'then S.pos=nil end;return end
   if not st or not valid(st.component)then hide();return end
   local target=chest(st);if not target then hide();return end
   target.Z=target.Z+slide+S.T.HEIGHT
   if not lightOk(now)then if not spawn(target)then return end end
   local pos,snapped=M.follow(S.pos,target,dt);S.pos=pos
   local c=S.comp
   local P=S.sent.P
   if snapped or not P or math.abs(P.X-pos.X)+math.abs(P.Y-pos.Y)+math.abs(P.Z-pos.Z)>.5 then
    ue(function()S.light:K2_SetActorLocation(pos,false,{},true)end);S.sent.P=pos end
   local rgb=S.rgb or{1,1,1};local C=S.sent.C
   if not C or math.abs(C[1]-rgb[1])+math.abs(C[2]-rgb[2])+math.abs(C[3]-rgb[3])>.01 then
    ue(function()c:SetLightColor({R=rgb[1],G=rgb[2],B=rgb[3],A=1},true)end);S.sent.C={rgb[1],rgb[2],rgb[3]}end
   local Iout=I*S.mul*(S.inv and M.FALLBACK_INV or 1)
   if not S.sent.I or math.abs(Iout-S.sent.I)>.005*math.max(S.sent.I,1e-3)then ue(function()c:SetIntensity(Iout)end);S.sent.I=Iout end
   if(env>0 or S.tick%2==0 or not S.sent.R)and(not S.sent.R or math.abs(R-S.sent.R)>.005*S.sent.R)then ue(function()c:SetAttenuationRadius(R)end);S.sent.R=R end
   if not S.shown then ue(function()c:SetVisibility(true,false)end);S.shown=true end
  end)
  if not ok then local m=tostring(e);if m~=S.err then S.err=m;L('error '..m)end;pcall(hide)end
  local t1=clock();S.perfT=S.perfT+(t1-t0);S.perfN=S.perfN+1
  if not S.perfAt then S.perfAt=t1 elseif t1-S.perfAt>=60 or t1<S.perfAt then
   local span=math.max(t1-S.perfAt,1e-3);local msps=S.perfT*1000/span
   L(string.format('PERF %.3f ms/s (%d rounds, %d UE calls, %d spawns, rate %d Hz, mode %s)',msps,S.perfN,S.ue,S.spawnCalls,(S.half or S.T.HZ<30)and 15 or 30,S.mode))
   if msps>M.BUDGET and not S.half then S.half=true;L(string.format('PERF above %.1f ms/s: 15 Hz from now on',M.BUDGET))end
   S.perfAt=t1;S.perfT=0;S.perfN=0;S.ue=0
  end
 end
 function api.start()
  if api.started then return end;api.started=true
  if Travel and Travel.listen then Travel.listen(api.drop)end
  if Travel and Travel.loop then Travel.loop(M.STEP_MS,function()api.tick()end,'goku_aura_light')end
  L('on (one movable point light, aura colour, idle '..(M.IDLE_R/100)..' m / charge '..(M.CHARGE_R/100)..' m / flash '..(M.FLASH_R/100)..' m, '..M.STEP_MS..' ms loop; file '..M.FILE..')')
 end
 return api
end
function M.start(o)local api=M.new(o);api.start();M.api=api;return api end
-- Claude 2026-11-22 job 2260 CHARGE_TINT: AYARLAR > AURA > OYUN SARJ AURASI (goku_charge_tint.lua, the game's own ki charge aura in the form colour) starts
--  together with the aura light and gets the same options (state / F4 / aura module / travel / log). Delete this block to undo.
do local start0=M.start
 function M.start(o)local api=start0(o)
  local ok,t=pcall(require,'goku_charge_tint')
  if ok and type(t)=='table'then local okS,why=pcall(t.start,o);if not okS then pcall(o.log,'CHARGE_TINT start: '..tostring(why))end
  else pcall(o.log,'CHARGE_TINT module: '..tostring(t))end
  return api end
end
return M
