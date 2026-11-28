-- Claude 2026-11-20 job 1770 KAME_BODY_UPRIGHT (user 20.11 19:13 video 'kamera karsiya bakmasina ragmen goku farkli bir yone dogrulup butun
--  posturu bozuyor'): while a Kamehameha / Galick / Mouth / SBC / Final Flash charges and fires, the shooter's BODY (actor) now
--  * faces the camera's yaw (the same camera the beam aims with, FollowCamera, else the control rotation),
--  * stays upright: actor pitch and roll 0 (M.MAX_PITCH clamps an intended pitch; 0 = none), mesh relative pitch / roll 0,
--  * after a locked (>=75 %) shot keeps the LOCK yaw (the beam direction is fixed; the camera stays free).
--  Cause (UE4SS.log 19:11-19:14: every charge rig=Flight, mesh Goku_SSJ_Flight, no Lua line ever set the pawn's rotation during the charge;
--  video: the camera looking down = Goku pitched toward the ground, photo mode = body leaned / twisted): the flight pawn (BP_Player_C,
--  SuperheroFlight) turns the actor with the controller (pitch / roll included) and with its movement while the charge montage plays.
--  The engine's lock also copied the actor's PITCH / ROLL into the held lock rotation. Nothing here changes the beam: its direction
--  still comes from the camera (kamehameha_engine trajectory) and the lock rule (>=75 %) is unchanged.
--  The pawn flags this touches (bUseControllerRotationYaw / Pitch / Roll, CharacterMovement bOrientRotationToMovement /
--  bUseControllerDesiredRotation, ALS RotationMode) are saved at the start and restored at the end (cancel, menu, hitch, completed)
--  - only where the value is still the one written here, so a mode change by the game in between is kept.
--  Stale-handle rule (job 1534): no UObject handle is kept between ticks; the pawn is read fresh each tick and compared by name,
--  the restore finds a swapped / old pawn again by its path (goku_travel_guard.refind). A map change drops everything untouched.
--  Log: BODY_UPRIGHT begin / lock / hold (max 1 per s) / foreign (another writer tilted it again) / end.
-- job 1790 BODY_UPRIGHT2 (coordinator 20.11 20:2x; user 20:20 'kamehameha full sarj aldim ve atesserken kamera modunu ac kapa yaptim sonra
--  bir daha atesslemek icin sarj oldugumda yine bu postur sorunu cikiyor', screenshot: SSJ3 charging, upper body twisted sideways vs the legs).
--  Cause 1 (UE4SS.log 20:14-20:20, every begin): actor=(-) control=(-) camera=(-) meshWorld=(-) while property structs read fine
--   (meshRel / LastVelocityRotation): rot() accepted only type 'number' fields, the UFunction return values (K2_GetActorRotation /
--   GetControlRotation / K2_GetComponentRotation) did not pass, so tick() returned before writing: no 'hold' line, fixes=0 in every end
--   line - 1770 never set a rotation, it only flipped flags. Now rot() takes tonumber() fields and every read falls back to a property
--   (RootComponent.RelativeRotation / PlayerController.ControlRotation); the begin line names the source (ufn / root / prop).
--  Cause 2: the 'originals' were re-read at every begin, after an end that had 'kept the game's new bOrientRotationToMovement=true'
--   (20:18:43 -> next begin 20:18:49 orient=true): the defaults drifted from charge to charge. Now the pawn's flags are captured ONCE per
--   pawn (M.defaults[path], at its first begin, before anything is written) and every end writes exactly those defaults back.
--  Cause 3 (twist): the flight ABP aims the upper body with the CONTROL rotation (diag: IsAiming=true AimPitch=-20.6); with no actor
--   rotation written the legs stayed on the old yaw. The body yaw now follows the control yaw (= what the ABP aims with and what
--   ucrYaw would follow natively; the camera yaw only when no control rotation is readable), so the aim offset stays ~0; the hold line
--   logs control / camera / actor yaw, aimYaw (control - actor) and the ABP aim variables as proof.
--  Photo mode: the runtime ends the charge / beam (cancel 'interrupted' / 'menu' / 'hitch') -> finish() writes the defaults back; the next
--   charge starts from those defaults (no drift). Log every 4 s (log throttle: 8 lines per tag per 30 s).
local M={MAX_PITCH=0,TOL=.3,FOREIGN=2,LOG_EVERY=4}
M.defaults={} -- job 1790: pawn path -> {flag=value,RotationMode=n} captured once per pawn (plain values only)
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function name(o)local ok,v=pcall(function()return o:GetFullName()end);return ok and v or nil end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function norm(a)a=(a+180)%360;if a<0 then a=a+360 end;return a-180 end
local function rot(r)if r==nil then return nil end;local ok,p,y,ro=pcall(function()return tonumber(r.Pitch),tonumber(r.Yaw),tonumber(r.Roll)end);if ok and finite(p)and finite(y)and finite(ro)then return{Pitch=p,Yaw=y,Roll=ro}end end -- job 1790: tonumber (UFunction return fields)
local function fmt(r)if not r then return'(-)'end;return string.format('(%.1f,%.1f,%.1f)',r.Pitch,r.Yaw,r.Roll)end
local helpers,log=nil,function(s)print('[GokuKameMenu] '..s..'\n')end
local S -- active state: {holder,key,rig,saved={},written={},lockYaw,fixes,foreign,wrote,logAt,...}
M.diagDone={}
function M.setup(h,l)helpers=h or helpers;if l then log=l end end
local function travel()local ok,T=pcall(require,'goku_travel_guard');if ok and type(T)=='table'then return T end end
do local T=travel();if T and T.listen then T.listen(function()
 if S then local s=S;S=nil;pcall(log,'BODY_UPRIGHT dropped on map change (pawn '..tostring(s.key)..', nothing touched)')end
end)end end
local function freshPawn()
 if not helpers then return nil end
 local pc;pcall(function()pc=helpers.GetPlayerController()end);if not valid(pc)then return nil end
 local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if not valid(pawn)then return nil,pc end
 return pawn,pc
end
-- job 1790: every read has a property fallback and names its source
local function actorRot(pawn)
 local r;pcall(function()r=rot(pawn:K2_GetActorRotation())end);if r then return r,'ufn'end
 local root=prop(pawn,'RootComponent');if valid(root)then r=rot(prop(root,'RelativeRotation'));if r then return r,'root'end end
 return nil,'-'
end
local function controlRot(pc)
 if not valid(pc)then return nil,'-'end
 local r;pcall(function()r=rot(pc:GetControlRotation())end);if r then return r,'ufn'end
 r=rot(prop(pc,'ControlRotation'));if r then return r,'prop'end
 return nil,'-'
end
local function cameraRot(pawn,pc)
 local cam=prop(pawn,'FollowCamera')
 local r;if valid(cam)then pcall(function()r=rot(cam:K2_GetComponentRotation())end)end
 if r then return r,'camera'end
 return controlRot(pc)
end
local function aimText(pawn)
 local a;pcall(function()local m=prop(pawn,'Mesh');if valid(m)then a=m:GetAnimInstance()end end)
 if not valid(a)then return'abp=-'end
 local t={}
 for _,k in ipairs({'IsAiming','AimPitch','AimYaw','AimOffset','LookYaw','Yaw','Pitch'})do local v=prop(a,k)
  if type(v)=='number'then t[#t+1]=k..'='..string.format('%.1f',v)elseif type(v)=='boolean'then t[#t+1]=k..'='..tostring(v)end end
 return'abp '..(#t>0 and table.concat(t,' ')or'-')
end
local FLAGS={{'pawn','bUseControllerRotationYaw'},{'pawn','bUseControllerRotationPitch'},{'pawn','bUseControllerRotationRoll'},
 {'move','bOrientRotationToMovement'},{'move','bUseControllerDesiredRotation'}}
local function target(pawn,kind)if kind=='pawn'then return pawn end;local m=prop(pawn,'CharacterMovement');if valid(m)then return m end end
local function wanted(k,locked)
 if k=='bUseControllerRotationYaw'then return not locked end -- unlocked: the native per-frame yaw follows the camera; locked: we hold the lock yaw
 return false
end
local function applyFlags(pawn,s,tick)
 for _,f in ipairs(FLAGS)do
  local o=target(pawn,f[1]);local k=f[2]
  if o then
   local cur=prop(o,k)
   if type(cur)=='boolean'then
    if s.saved[k]==nil then s.saved[k]=cur end -- job 1790: s.saved = this pawn's defaults (filled once, before any write)
    local w=wanted(k,s.lockYaw~=nil)
    if cur~=w then
     pcall(function()o:SetPropertyValue(k,w)end);s.written[k]=w
     if tick and s.flagLogged~=k then s.flagLogged=k;log('BODY_UPRIGHT foreign flag: '..k..' was set back to '..tostring(cur)..' by the game, written '..tostring(w)..' again')end
    else s.written[k]=w end
   end
  end
 end
 -- ALS ground character: 0 = VelocityDirection (turns to the movement), 1 = LookingDirection (faces the camera), 2 = Aiming
 local rm=prop(pawn,'RotationMode')
 if type(rm)=='number'then
  if s.saved.RotationMode==nil then s.saved.RotationMode=rm end;s.savedRM=s.saved.RotationMode -- job 1790 per-pawn default
  if rm==0 then pcall(function()pawn:SetPropertyValue('RotationMode',1)end);s.wroteRM=1 end
 end
end
local function flagText(pawn)
 local t={}
 for _,f in ipairs(FLAGS)do local o=target(pawn,f[1]);t[#t+1]=f[2]:gsub('bUseControllerRotation','ucr'):gsub('bOrientRotationToMovement','orient'):gsub('bUseControllerDesiredRotation','desired')..'='..tostring(o and prop(o,f[2]))end
 local rm=prop(pawn,'RotationMode');if rm~=nil then t[#t+1]='alsRotationMode='..tostring(rm)end
 return table.concat(t,' ')
end
local function meshInfo(pawn)
 local m=prop(pawn,'Mesh');if not valid(m)then return nil end
 local rel=rot(prop(m,'RelativeRotation'));local w;pcall(function()w=rot(m:K2_GetComponentRotation())end)
 return m,rel,w
end
local function velText(pawn)
 local v;pcall(function()v=pawn:GetVelocity()end)
 local mm;local mv=prop(pawn,'CharacterMovement');if valid(mv)then mm=prop(mv,'MovementMode')end
 if v and finite(v.X)then return string.format('vel=%.0f mode=%s',math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z),tostring(mm))end
 return'vel=? mode='..tostring(mm)
end
-- One-time (per class, per session) list of the flight anim blueprint / flight component variables that can lean or twist the body
-- (names with Lean / Pitch / Roll / Yaw / Aim / Tilt / Bank / Rot / Twist): proof material for the next video, read only.
local function diag(o,label)
 if not valid(o)then return end
 local cls;pcall(function()cls=o:GetClass()end);local cn=name(cls)or label
 if M.diagDone[cn]then return end;M.diagDone[cn]=true
 local out,n={},0
 pcall(function()cls:ForEachProperty(function(p)
  if n>=40 then return end
  local pn;pcall(function()pn=p:GetFName():ToString()end)
  if type(pn)=='string'and(pn:find('Lean')or pn:find('Pitch')or pn:find('Roll')or pn:find('Yaw')or pn:find('Aim')or pn:find('Tilt')or pn:find('Bank')or pn:find('Rot')or pn:find('Twist'))then
   local v=prop(o,pn);local s
   if type(v)=='number'then s=string.format('%.2f',v)elseif type(v)=='boolean'then s=tostring(v)else local r=rot(v);if r then s=fmt(r)end end
   if s then n=n+1;out[#out+1]=pn..'='..s end
  end
 end)end)
 log('BODY_UPRIGHT diag '..label..' '..tostring(cn)..': '..(#out>0 and table.concat(out,' ')or'no lean/pitch/roll/aim variables readable'))
end
local function restore(s,why)
 local pawn=freshPawn()
 local how='current pawn'
 if not pawn or name(pawn)~=s.key then
  local T=travel();pawn=T and T.refind and T.refind(s.key)or nil;how='found again by path'
 end
 if not pawn then log('BODY_UPRIGHT end ('..why..'): pawn '..tostring(s.key)..' is gone, nothing to restore');return end
 local back,kept,changed={},{},{} -- job 1790: changed = flags the game had set otherwise (written back to the default)
 for _,f in ipairs(FLAGS)do
  local k=f[2];local o=target(pawn,f[1])
  if o and s.saved[k]~=nil and s.written[k]~=nil then
   local cur=prop(o,k)
   -- job 1790: always back to the pawn's defaults (the old 'keep the game's new value' rule let the defaults drift charge by charge)
   if cur~=s.saved[k]then pcall(function()o:SetPropertyValue(k,s.saved[k])end)end;back[#back+1]=k..'='..tostring(s.saved[k])
   if cur~=s.written[k]then changed[#changed+1]=k..'='..tostring(cur)end
  end
 end
 if s.wroteRM then
  local cur=prop(pawn,'RotationMode')
  if cur==s.wroteRM then pcall(function()pawn:SetPropertyValue('RotationMode',s.savedRM)end);back[#back+1]='RotationMode='..tostring(s.savedRM)
  else kept[#kept+1]='RotationMode='..tostring(cur)end -- ALS: Aiming (2) chosen by the game meanwhile is kept (unchanged rule)
 end
 local ar=actorRot(pawn)
 log(string.format('BODY_UPRIGHT end (%s, %s): restored pawn defaults %s%s; actor=%s fixes=%d foreign=%d',why,how,#back>0 and table.concat(back,' ')or'nothing',
  (#changed>0 and(' | the game had changed '..table.concat(changed,' ')..' meanwhile (back to default now)')or'')..(#kept>0 and(' | kept the game\'s new '..table.concat(kept,' '))or''),fmt(ar),s.fixes or 0,s.foreign or 0))
end
function M.finish(holder,why)
 local s=S;if not s or(holder~=nil and s.holder~=holder)then return false end
 S=nil;local ok,e=pcall(restore,s,why or'cleanup');if not ok then pcall(log,'BODY_UPRIGHT end error '..tostring(e))end
 return true
end
function M.begin(holder,rig)
 if S and S.holder~=holder then M.finish(S.holder,'other beam started')end
 local pawn,pc=freshPawn();if not pawn then return false end
 local key=name(pawn);if not key then return false end
 if S and S.key==key then return true end -- same charge, keep the saved originals
 if S then M.finish(S.holder,'pawn changed')end
 local d=M.defaults[key];local fresh=d==nil;if fresh then d={};M.defaults[key]=d end -- job 1790: once per pawn
 local s={holder=holder,key=key,rig=rig or'?',saved=d,written={},fixes=0,foreign=0,logAt=-1}
 local ar,asrc=actorRot(pawn)
 local cr,csrc=controlRot(pc)
 local cam,msrc=cameraRot(pawn,pc)
 local _,rel,mw=meshInfo(pawn)
 log(string.format('BODY_UPRIGHT begin rig=%s pawn=%s actor=%s[%s] control=%s[%s] camera=%s[%s] meshRel=%s meshWorld=%s %s | before: %s | defaults %s',
  s.rig,key:match('([^%.:]+)$')or key,fmt(ar),asrc,fmt(cr),csrc,fmt(cam),msrc,fmt(rel),fmt(mw),velText(pawn),flagText(pawn),fresh and'captured now'or'kept from the first charge of this pawn'))
 S=s
 applyFlags(pawn,s,false)
 log('BODY_UPRIGHT set: '..flagText(pawn)..' (body yaw = camera yaw, pitch / roll 0, max pitch '..M.MAX_PITCH..')')
 do local a;pcall(function()local m=prop(pawn,'Mesh');if valid(m)then a=m:GetAnimInstance()end end);pcall(diag,a,'anim')end
 pcall(diag,prop(pawn,'SuperheroFlightComponent'),'flight')
 M.tick(holder,0)
 return true
end
-- Locked (>=75 %) shot: the body keeps this yaw while the camera stays free.
function M.lock(holder,yaw)
 local s=S;if not s or s.holder~=holder or not finite(yaw)then return false end
 s.lockYaw=norm(yaw);s.logAt=-1 -- the next tick logs the locked hold at once
 local pawn=freshPawn();if pawn and name(pawn)==s.key then applyFlags(pawn,s,false)end
 log(string.format('BODY_UPRIGHT lock yaw=%.1f (beam direction fixed; body upright, ucrYaw off while locked)',s.lockYaw))
 return true
end
function M.tick(holder,dt)
 local s=S;if not s or s.holder~=holder then return end
 local pawn,pc=freshPawn();if not pawn or name(pawn)~=s.key then return end -- swapped pawn: restored at finish by path
 local ar=actorRot(pawn);if not ar then if not s.noRead then s.noRead=true;log('BODY_UPRIGHT no actor rotation readable (ufn / root); nothing written')end;return end
 local cam=cameraRot(pawn,pc)
 local ctl=controlRot(pc)
 local yaw=s.lockYaw or(ctl and ctl.Yaw)or(cam and cam.Yaw)or ar.Yaw -- job 1790: control yaw first (what the ABP aims with)
 local pitch=0
 if M.MAX_PITCH>0 and cam then pitch=math.max(-M.MAX_PITCH,math.min(M.MAX_PITCH,norm(cam.Pitch)))end
 local dp,dr,dy=math.abs(norm(ar.Pitch-pitch)),math.abs(norm(ar.Roll)),math.abs(norm(ar.Yaw-yaw))
 if s.wrote and(dp>M.FOREIGN or dr>M.FOREIGN)then
  s.foreign=s.foreign+1
  if s.foreign==1 or s.foreign%120==0 then log(string.format('BODY_UPRIGHT foreign #%d: actor tilted again to %s after our write (%s; %s)',s.foreign,fmt(ar),velText(pawn),flagText(pawn)))end
 end
 applyFlags(pawn,s,true)
 local wrote=false
 if dp>M.TOL or dr>M.TOL or dy>M.TOL then
  pcall(function()pawn:K2_SetActorRotation({Pitch=pitch,Yaw=yaw,Roll=0},true)end);s.fixes=s.fixes+1;wrote=true
 end
 s.wrote=true
 local m,rel,mw=meshInfo(pawn)
 if m and rel and(math.abs(norm(rel.Pitch))>1 or math.abs(norm(rel.Roll))>1)then
  pcall(function()m:K2_SetRelativeRotation({Pitch=0,Yaw=rel.Yaw,Roll=0},false,{},false)end)
  s.meshFixes=(s.meshFixes or 0)+1
  if s.meshFixes==1 then log('BODY_UPRIGHT mesh relative rotation was tilted '..fmt(rel)..' -> pitch / roll 0')end
 end
 local now=os.clock()
 if now>=s.logAt then
  s.logAt=now+M.LOG_EVERY
  log(string.format('BODY_UPRIGHT hold actor %s -> (%.1f,%.1f,0.0)%s control=%s camera=%s yawErr=%.1f aimYaw(control-actor before write)=%.1f meshRel=%s meshWorld=%s fixes=%d foreign=%d %s %s',
   fmt(ar),pitch,yaw,s.lockYaw and' LOCK'or'',fmt(ctl),fmt(cam),dy,ctl and norm(ctl.Yaw-ar.Yaw)or 0,fmt(rel),fmt(mw),s.fixes,s.foreign,velText(pawn),aimText(pawn)))
 end
 return wrote
end
function M.active()return S~=nil end
function M.state()return S end
return M
