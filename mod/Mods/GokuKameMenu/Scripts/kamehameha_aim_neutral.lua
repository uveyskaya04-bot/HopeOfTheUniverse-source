-- Claude 2026-11-20 job 1860 KAME_AIM_NEUTRAL (user 20.11 22:21 'hala oluyor' + 'biz bu sorunu kamehameha degisikligi yaptiktan sonra aldik';
--  screenshots: SSJ3 charging, upper body + head twisted sideways vs the legs and pitched down; video 19:13 the same while flying).
--  Cause (UE4SS.log 20.11 22:18-22:19, every charge rig=Flight): the Kamehameha is held on the RIGHT mouse button = the game's own AIM input.
--   The flight anim blueprint ABP_Player then runs its aim offset on top of our 'Interaction' slot montage: BODY_UPRIGHT diag / hold lines
--   'abp IsAiming=true AimPitch=-26.9 / -39.3 / -39.7' while the camera pitch is 333 / 320 deg (= -27 / -40) -> the torso and head follow
--   the camera DOWN and (before job 1790 held the legs on the control yaw: yawErr 46.6 / 68.8) SIDEWAYS = the twist. None of our Lua
--   writes those variables. The base game was updated on 20.11 11:42 (FifteenDays-Windows.pak/.ucas/.utoc + Manifest_UFSFiles_Win64.txt,
--   every asset recooked 20.11 08:27 incl. ABP_Player / BP_Player / BP_SuperheroFlightComponent), 40 min before job 1740 - the first play
--   after 1740 was also the first play on the new game build.
--  Fix: while OUR Kamehameha / Galick / Mouth / SBC / Final Flash charges and fires, the aim offset is kept out of the montage:
--   * ABP: IsAiming=false, AimPitch / AimYaw 0 (written every tick, only when they differ; only types the property already has);
--   * 'auto' (default): when the ABP sets IsAiming back to true on M.ESCALATE ticks in a row (it copies it from its aim source every frame),
--     the aim SOURCE is held off too, one step at a time: level 1 = the SuperheroFlightComponent's IsAiming (owner of the flight aim:
--     AimingArmLength, the aim release that sets bOrientRotationToMovement back), level 2 (only if the ABP still comes back) = the pawn's
--     IsAiming. Same rule: only a boolean true is written false. 'pawn' = level 2 from the first tick, 'abp' = level 0 only,
--     'off' = native aim offset (kame_ab.txt aimfix=...).
--   * end (fire end / cancel / menu): every source / ABP value this module set to false goes back to true ONLY while the right mouse
--     button is still held (the native aim continues); otherwise the game's own release already left it false.
--  Stale-handle rule (job 1534): no UObject is kept between ticks (pawn / anim instance / component read fresh each tick, compared by name).
--  Log: KAME_AIMFIX begin / escalate / hold (every M.LOG_EVERY s) / end, with the values the game had before each write.
local M={LOG_EVERY=4,ESCALATE=3,EPS=.5}
M.ABP_NUM={'AimPitch','AimYaw'}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function setp(o,k,v)return(pcall(function()o:SetPropertyValue(k,v)end))end
local function name(o)local ok,v=pcall(function()return o:GetFullName()end);return ok and v or nil end
local helpers,log=nil,function(s)print('[GokuKameMenu] '..s..'\n')end
local S
function M.setup(h,l)helpers=h or helpers;if l then log=l end end
do local ok,T=pcall(require,'goku_travel_guard');if ok and type(T)=='table'and T.listen then T.listen(function()
 if S then local s=S;S=nil;pcall(log,'KAME_AIMFIX dropped on map change (nothing touched)')end end)end end
local function freshPawn()
 if not helpers then return nil end
 local pc;pcall(function()pc=helpers.GetPlayerController()end);if not valid(pc)then return nil end
 local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if not valid(pawn)then return nil,pc end
 return pawn,pc
end
local function animOf(pawn)local a;pcall(function()local m=prop(pawn,'Mesh');if valid(m)then a=m:GetAnimInstance()end end);if valid(a)then return a end end
local function sources(pawn)
 local out={{label='pawn',o=pawn}}
 local f=prop(pawn,'SuperheroFlightComponent');if valid(f)then out[#out+1]={label='flight',o=f}end
 return out
end
local function rmbDown(pc)local d=false;pcall(function()d=pc:IsInputKeyDown({KeyName=FName('RightMouseButton')})==true end);return d end
local function f1(v)if type(v)=='number'then return string.format('%.1f',v)end;return tostring(v)end
local function abpText(a)
 if not a then return'abp=-'end
 local t={'IsAiming='..tostring(prop(a,'IsAiming'))};for _,k in ipairs(M.ABP_NUM)do local v=prop(a,k);if v~=nil then t[#t+1]=k..'='..f1(v)end end
 return'abp '..table.concat(t,' ')
end
function M.active()return S~=nil end
function M.state()return S end
function M.begin(holder,mode)
 mode=mode or'auto'
 if mode=='off'then if S then M.finish(S.holder,'aimfix off')end;log('KAME_AIMFIX off (kame_ab.txt aimfix=off): native aim offset during the charge');return false end
 if S and S.holder==holder then return true end
 if S then M.finish(S.holder,'other beam started')end
 local pawn=freshPawn();if not pawn then return false end
 local key=name(pawn);if not key then return false end
 S={holder=holder,key=key,mode=mode,level=(mode=='pawn')and 2 or 0,streak=0,abpWrites=0,abpBack=0,numWrites=0,srcWrites=0,abpSet=false,srcSet={},logAt=-1,seen={}}
 log(string.format('KAME_AIMFIX begin mode=%s pawn=%s %s (aim offset kept out of the beam montage)',mode,key:match('([^%.:]+)$')or key,abpText(animOf(pawn))))
 M.tick(holder,0)
 return true
end
function M.tick(holder,dt)
 local s=S;if not s or s.holder~=holder then return end
 local pawn=freshPawn();if not pawn or name(pawn)~=s.key then return end
 local a=animOf(pawn)
 if a then
  local aim=prop(a,'IsAiming')
  if aim==true then
   s.seen.abpAim=true
   if s.abpSet then s.abpBack=s.abpBack+1;s.streak=s.streak+1 end
   if setp(a,'IsAiming',false)then s.abpSet=true;s.abpWrites=s.abpWrites+1 end
  elseif aim==false then s.streak=0 end
  for _,k in ipairs(M.ABP_NUM)do local v=prop(a,k)
   if type(v)=='number'and math.abs(v)>M.EPS then s.seen[k]=v;if setp(a,k,0.0)then s.numWrites=s.numWrites+1 end end
  end
 end
 if s.mode=='auto'and s.level<2 and s.streak>=M.ESCALATE then
  s.level=s.level+1;local n=s.streak;s.streak=0
  log(string.format('KAME_AIMFIX escalate to level %d: the ABP set IsAiming back to true %d ticks in a row (copied from its aim source every frame) -> %s IsAiming held false too',s.level,n,s.level==1 and'flight component'or'pawn'))
 end
 if s.level>0 then
  for _,x in ipairs(sources(pawn))do
   if x.label=='flight'or s.level>=2 then local v=prop(x.o,'IsAiming')
    if v==true then if setp(x.o,'IsAiming',false)then s.srcSet[x.label]=true;s.srcWrites=s.srcWrites+1 end end
   end
  end
 end
 local now=os.clock()
 if now>=s.logAt then
  s.logAt=now+M.LOG_EVERY
  log(string.format('KAME_AIMFIX hold mode=%s level=%d game before writes: IsAiming=%s AimPitch=%s AimYaw=%s | abpWrites=%d (set back by the game %d) numWrites=%d srcWrites=%d | now %s',
   s.mode,s.level,tostring(s.seen.abpAim==true),f1(s.seen.AimPitch or 0),f1(s.seen.AimYaw or 0),s.abpWrites,s.abpBack,s.numWrites,s.srcWrites,abpText(a)))
  s.seen={}
 end
end
function M.finish(holder,why)
 local s=S;if not s or(holder~=nil and s.holder~=holder)then return false end
 S=nil
 local back={}
 pcall(function()
  local pawn,pc=freshPawn()
  if not pawn or name(pawn)~=s.key then back[#back+1]='pawn gone/changed: nothing restored';return end
  if not rmbDown(pc)then back[#back+1]='aim released: left to the game';return end
  for _,x in ipairs(sources(pawn))do if s.srcSet[x.label]and prop(x.o,'IsAiming')==false then setp(x.o,'IsAiming',true);back[#back+1]=x.label..'.IsAiming=true'end end
  local a=animOf(pawn);if a and s.abpSet and prop(a,'IsAiming')==false then setp(a,'IsAiming',true);back[#back+1]='abp.IsAiming=true'end
 end)
 log(string.format('KAME_AIMFIX end (%s) mode=%s level=%d abpWrites=%d setBack=%d numWrites=%d srcWrites=%d; %s',tostring(why),s.mode,s.level,s.abpWrites,s.abpBack,s.numWrites,s.srcWrites,#back>0 and table.concat(back,' ')or'-'))
 return true
end
-- CLAUDE 3044 AIM_ARM (user 27.11 19:41 video: Vegito SSJ3 Final Kamehameha in flight - while charging the camera went inside the body /
--  hair): the flight aim (SuperheroFlightComponent IsAiming) pulls the camera to AimingArmLength, far too close for big heroes. From the
--  charge to the end of the beam AimingArmLength is raised to the normal flight arm (SpringArm TargetArmLength read at the start; when the
--  arm is already pulled in, ARM_MULT x the aim length), at least ARM_MIN; the original value is put back at the end / map change.
--  Mods/GokuKameMenu/kame_aim_arm.txt = off turns it off. Ground (ALS) aiming is not touched.
M.ARM_FILE='Mods/GokuKameMenu/kame_aim_arm.txt';M.ARM_MIN=350;M.ARM_MULT=2.5
local AR
local function armOn()local f=io.open(M.ARM_FILE,'r');if not f then return true end;local v=(f:read('*l')or''):lower();f:close();return not v:match('off')end
local function fin(v)return type(v)=='number'and v==v and math.abs(v)<1e7 end
function M.armTarget(aim,arm)aim=tonumber(aim);arm=tonumber(arm);if not fin(aim)then return nil end
 local t=(fin(arm)and arm>aim*1.2)and arm or aim*M.ARM_MULT;return math.max(t,M.ARM_MIN,aim)end
function M.armBegin(holder)
 if AR and AR.holder==holder then return end
 if AR then M.armFinish(AR.holder,'other beam')end
 if not armOn()then return end
 local pawn=freshPawn();if not pawn then return end
 local f=prop(pawn,'SuperheroFlightComponent');if not valid(f)then return end
 local aim=prop(f,'AimingArmLength');if not fin(aim)then return end
 local arm=prop(pawn,'SpringArm');local len=valid(arm)and prop(arm,'TargetArmLength')or nil
 local t=M.armTarget(aim,len);if not t or t<=aim then return end
 AR={holder=holder,f=f,key=name(pawn),orig=aim,target=t}
 setp(f,'AimingArmLength',t)
 log(string.format('KAME_AIM_ARM flight aim arm %.0f -> %.0f (normal arm %s)',aim,t,fin(len)and string.format('%.0f',len)or'?'))
end
function M.armTick(holder)local a=AR;if not a or a.holder~=holder then return end;if not valid(a.f)then AR=nil;return end
 local v=prop(a.f,'AimingArmLength');if fin(v)and math.abs(v-a.target)>1 then setp(a.f,'AimingArmLength',a.target)end end
function M.armFinish(holder,why)local a=AR;if not a or(holder~=nil and a.holder~=holder)then return end;AR=nil
 if valid(a.f)then setp(a.f,'AimingArmLength',a.orig)end;log('KAME_AIM_ARM restored '..string.format('%.0f',a.orig)..' ('..tostring(why)..')')end
do local ok,T=pcall(require,'goku_travel_guard');if ok and type(T)=='table'and T.listen then T.listen(function()AR=nil end)end end
return M
