local TransformClock=require('goku_transform_clock')
-- Claude 2026-10-23 (user 01:04): DBSZ cinematic camera for the form changes.
-- The transformation itself (DBSZ intro clip -> mesh change -> form release clip) is run by main.lua (active.transition);
-- this module only follows it: while the intro plays the view cuts to the original Sparking ZERO form-change camera path,
-- at the mesh change it cuts to the target form's DBSZ arrival camera (LSCAM_*_actFRMC3 / FRMC2_OT), and when that path
-- ends (or the player starts moving) the view blends back to the normal game camera.
-- Paths: goku_transform_cam_data.lua (30 Hz samples of the original LevelSequences, character-feet frame, +X = facing).
-- The camera is an own CameraActor (SetViewTargetWithBlend), positioned every frame on a game-thread timer from the
-- visible Goku mesh (feet) and the pawn yaw. FOV from the DBSZ focal length (CineCamera filmback M.SENSOR mm).
-- v2 (user 09:26, gokuss3 mod): main.lua may name the camera of a transition itself (t.camIntro / t.camRelease) - used for the
-- mod's Base -> SSJ3 35 s scene (SS3MOD_FRMC1) and every SSJ3 arrival (SS3MOD_FRMC3).
local M={enabled=true,TICK=16,SENSOR=23.76,BLEND_IN=.15,BLEND_OUT=.45,MOVE_ABORT=350,MAX_TAIL=4.0}
local data=require('goku_transform_cam_data')
local BrolyCinematics=require('goku_broly_cinematics')
local VegetaCinematics=require('goku_vegeta_cinematics')
for id,path in pairs(VegetaCinematics.cameras)do data.cams[id]=path end
for id,path in pairs(BrolyCinematics.cameras)do data.cams[id]=path end
for alias,source in pairs(BrolyCinematics.camera_aliases)do data.cams[alias]=assert(data.cams[source],'Source UI camera missing')end
local log=function()end
local function valid(o)if not o then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end -- CLAUDE 2559 TCAM_VALID (24.11 11:30 'attempt to call a TrivialObject value (method IsValid)': a stale cached object is now simply invalid)
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
-- target form -> DBSZ camera ids (intro while the shared intro clip plays, release after the mesh change)
local INTRO='0000_41_actFRMC1'   -- matches the A_0000_41 1IN intro clip every ground transformation uses (3.5 s)
local INTRO_BY={UI='0000_50_actFRMC1'}
local FLIGHT_INTRO='0000_21_actFRMC1'
local RELEASE={SSJ='0000_41_actFRMC2_OT',SSJ2='0000_22_actFRMC3',SSJ3='0000_23_actFRMC3',SSJ4='0000_33_actFRMC3',SSJ5='0000_33_actFRMC3',
 SSJ6='0000_33_actFRMC3',SSJ6Primal='0000_33_actFRMC3',SSJ7Hell='0000_23_actFRMC3',GokuAFSSJ8='0000_23_actFRMC3',GokuAFSSJ9='0000_23_actFRMC3',GokuAFSSJ12='0000_23_actFRMC3',GokuTBSSJ4='0000_33_actFRMC3',GokuAFSSJ10='0000_23_actFRMC3',SSG='0000_21_actFRMC3',SSB='0000_11_actFRMC3',SSB2='0000_11_actFRMC3',
 SSB3='0000_11_actFRMC3',SSB4='0000_11_actFRMC3',UltraDivine='0000_11_actFRMC3',CCGoku='0000_11_actFRMC3',UI='0000_50_actFRMC2_OT',MUI='0000_51_actFRMC3',
 MUI2='0000_51_actFRMC3',MUI3='0000_51_actFRMC3',BlackRose='0800_01_actFRMC3',BlackRose2='0800_01_actFRMC3',BlackRose3='0800_01_actFRMC3'}
M.INTRO,M.RELEASE,M.INTRO_BY=INTRO,RELEASE,INTRO_BY
local donors={}
pcall(function()local b=require('goku_black_assets');donors=b.donors or {}end)
local function releaseFor(form)return RELEASE[form]or RELEASE[donors[form]or'']or'0000_21_actFRMC3'end
local function introFor(form,flying)if flying then return FLIGHT_INTRO end;return INTRO_BY[form]or INTRO_BY[donors[form]or'']or INTRO end
local function quat(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
local st={}
local gameplay
local function statics()if not valid(gameplay)then gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')end;return gameplay end
local function controller()
 local a=st.active;local pawn=a and a.actor
 local c;pcall(function()c=pawn:GetController()end)
 if valid(c)then return c,pawn end
end
local function camera(pawn)
 if valid(st.cam)then return st.cam end
 local gs=statics();local cls=StaticFindObject('/Script/Engine.CameraActor')
 local T={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
 local a;local ok,why=pcall(function()a=gs:BeginDeferredActorSpawnFromClass(pawn,cls,T,1,pawn);gs:FinishSpawningActor(a,T)end)
 if not ok or not valid(a)then st.retryAt=os.clock()+3;if (st.fails or 0)<3 then st.fails=(st.fails or 0)+1;log('TCAM spawn failed: '..tostring(why))end;return end
 pcall(function()local c=a:GetPropertyValue('CameraComponent');c:SetPropertyValue('bConstrainAspectRatio',false);st.comp=c end)
 -- v6: DBSZ shots are framed for 16:9 - keep their vertical field of view on wider screens (21:9 cut off heads and feet)
 pcall(function()local c=st.comp;c:SetPropertyValue('AspectRatio',16/9);c:SetPropertyValue('bOverrideAspectRatioAxisConstraint',true);c:SetPropertyValue('AspectRatioAxisConstraint',0)end)
 st.cam=a;log('TCAM camera ready');return a
end
local function sample(cam,t)
 local s=cam.s;local f=t*data.rate;local i=math.floor(f);local u=f-i
 if i<0 then return s[1]end
 if i>=#s-1 then return s[#s]end
 local a,b=s[i+1],s[i+2];local r={}
 for k=1,7 do r[k]=a[k]+(b[k]-a[k])*u end
 return r
end
local function place(t)
 local cam=st.path;if not cam or not valid(st.cam)then return end
 local a=st.active;local mesh=a and a.component;local pawn=a and a.actor
 if not valid(mesh)or not valid(pawn)then return end
 local s=sample(cam,t)
 local loc,yaw
 pcall(function()local l=mesh:K2_GetComponentLocation();loc={X=l.X,Y=l.Y,Z=l.Z}end)
 pcall(function()yaw=pawn:K2_GetActorRotation().Yaw end)
 if not loc or not yaw then return end
 if not st.yaw then st.yaw=yaw end
 yaw=st.yaw -- DBSZ cameras are authored for a character standing still: keep the yaw the shot started with
 local c,sn=math.cos(math.rad(yaw)),math.sin(math.rad(yaw))
 local w={X=loc.X+s[1]*c-s[2]*sn,Y=loc.Y+s[1]*sn+s[2]*c,Z=loc.Z+s[3]+(M.ZOFF[st.id or '']or 0)}
 local P,Y=s[4],s[5]+yaw
 -- v7 (user 20:59 'bazen cok yukariya ya da cok asagiya bakiyor'): the mod's scene camera is aimed at Goku's REAL head - its height
 -- follows the head bone and the view looks at the point the original shot aimed at (relative to a DBSZ head at 258 cm), so the
 -- retargeted clip's crouch / rise no longer puts Goku out of the frame.
 if M.LOOK[st.id or ''] then
  local h;pcall(function()local v=mesh:GetSocketLocation(FName('head'));h={X=v.X,Y=v.Y,Z=v.Z}end)
  if h then
   local yr=math.rad(s[5]);local fx,fy=math.cos(yr),math.sin(yr);local along=-(s[1]*fx+s[2]*fy);local aim=M.HEAD
   if along>10 then aim=s[3]+along*math.tan(math.rad(s[4]))end
   local off=math.max(-140,math.min(40,aim-M.HEAD))
   w.Z=h.Z+(s[3]-M.HEAD)
   -- Broly is not the 258cm source Goku used by the generic camera correction.
   -- Keep the authored orbit/lens, but frame his actual upper chest and head.
   local form=a.transition and a.transition.form or a.form
   if type(form)=='string'and (form:find('^Broly')or form:find('^Vegeta'))then
    local span=35
    pcall(function()local chest=mesh:GetSocketLocation(FName('spine_03'));span=math.sqrt((h.X-chest.X)^2+(h.Y-chest.Y)^2+(h.Z-chest.Z)^2)end)
    span=math.max(15,math.min(80,span))
    off=math.max(-span*.55,math.min(span*.15,aim-M.HEAD))
    w.Z=h.Z+math.max(-span*1.1,math.min(span*1.1,s[3]-M.HEAD))
   end
   local dx,dy,dz=h.X-w.X,h.Y-w.Y,h.Z+off-w.Z;local hd=math.sqrt(dx*dx+dy*dy)
   if hd>5 then Y=math.deg(math.atan(dy,dx));P=math.deg(math.atan(dz,hd))end
  end
 end
 pcall(function()st.cam:K2_SetActorTransform({Translation=w,Rotation=quat(P,Y,s[6]),Scale3D={X=1,Y=1,Z=1}},false,{},true)end)
 if valid(st.comp)then
  local fov=math.deg(2*math.atan(M.SENSOR/(2*math.max(1,s[7]))))
  pcall(function()st.comp:SetFieldOfView(math.max(5,math.min(120,fov)))end)
 end
end
-- v3 (user 13:43 'sekans bozuk'): during the gokuss3 35 s scene (SS3MOD_*) the player's attack / block / move input is switched
-- off so nothing interrupts it; switched back on when the scene camera ends (or the pawn changes).
local function lockInput(on)
 local c,pawn=controller()
 if on then
  if st.locked or not c then return end
  st.locked={c=c,pawn=pawn}
  pcall(function()pawn:DisableInput(c)end);pcall(function()c:SetIgnoreMoveInput(true)end)
  log('TCAM input locked for the scene')
 else
  local l=st.locked;st.locked=nil;if not l then return end
  pcall(function()if valid(l.pawn)then l.pawn:EnableInput(l.c)end end);pcall(function()if valid(l.c)then l.c:ResetIgnoreMoveInput()end end)
  log('TCAM input unlocked')
 end
end
-- v4 (user 19:57 'videodaki gibi'): the screen effects of the mod's MS_3011_00_actFRMC1 at their own times - blackout-in + flash
-- (LSG_Scr_03 BlackoutIn / ScrDemo FlashLife 0-1.5 s), the charge burst flash (PS_EF_Cge00 11.0 s), the darkened background
-- (BP_SSMapBackGroundActor 13.0-35.27 s, approximated by a light dim) and the final burst (31.82 s), via the camera manager fade.
-- v5 (user 20:26 video): no dim any more - main.lua v8 puts the yellow / black backdrop behind Goku; flashes at the video's cuts
M.SS3FX={{0,1,0,.42,{R=0,G=0,B=0}},{.42,.85,0,.55,{R=1,G=1,B=1}},{11.0,.8,0,.6,{R=1,G=.95,B=.75}},{26.3,.9,0,.35,{R=1,G=1,B=.7}},
 {31.3,1,0,.5,{R=1,G=.97,B=.8}},{35.0,0,1,.3,{R=1,G=.92,B=.85}},{35.3,1,0,.45,{R=1,G=.92,B=.85}},{36.0,'stop'}}
-- v6 (user 20:29 video: Goku out of the shot, the camera looked at the sky): the mod's cam-skiiL3 aims at its look-at target ~90 cm
-- above a DBSZ Goku's head height (face shots aim at z 255-263, wide shots at ~240), so in our feet frame the path is lowered by 90 cm.
M.ZOFF={SS3MOD_FRMC1=-95}
M.LOOK={SS3MOD_FRMC1=true};M.HEAD=258
for id in pairs(BrolyCinematics.cameras)do M.LOOK[id]=true end
for id in pairs(VegetaCinematics.cameras)do M.LOOK[id]=true end
for id in pairs(BrolyCinematics.camera_aliases)do M.LOOK[id]=true end
local function camManager()
 local c=controller();if not c then return end
 local m;pcall(function()m=c:GetPropertyValue('PlayerCameraManager')end);if valid(m)then return m end
end
local function fx(e)
 local m=camManager();if not m then return end
 for _,ev in ipairs(M.SS3FX)do
  if e>=ev[1]and(st.fxDone or 0)<_ then
   st.fxDone=_
   if ev[2]=='stop'then pcall(function()m:StopCameraFade()end)
   else pcall(function()m:StartCameraFade(ev[2],ev[3],ev[4],{R=ev[5].R,G=ev[5].G,B=ev[5].B,A=1},false,ev[6]==true)end)end
  end
 end
end
local function begin(id,why)
 local cam=data.cams[id];if not cam then log('TCAM missing path '..tostring(id));return end
 local c,pawn=controller();if not c then return end
 if not camera(pawn)then return end
 local first=not st.path
 st.path=cam;st.id=id;st.t0=TransformClock(st.active.actor);st.pawnKey=pawn:GetFullName()
 if st.fxDone and id~='SS3MOD_FRMC1' then st.fxDone=nil;pcall(function()local m=camManager();if m then m:StopCameraFade()end end)end
 if id=='SS3MOD_FRMC1' then st.fxDone=0 end
 if first then st.yaw=nil end
 place(0)
 if first then pcall(function()c:SetViewTargetWithBlend(st.cam,M.BLEND_IN,0,0,false)end)end
 if tostring(id):find('^SS3MOD')or tostring(id):find('^GMSSJ')or VegetaCinematics.cameras[tostring(id)]or BrolyCinematics.cameras[tostring(id)]or BrolyCinematics.camera_aliases[tostring(id)]then pcall(lockInput,true)end -- v8: Goku (Mid) SSJ scene too
 st.count=(st.count or 0)+1
 if st.count<=20 then log('TCAM '..why..' '..id..string.format(' (%.2fs)',cam.seconds))end
end
local function finish(reason)
 pcall(lockInput,false)
 if st.fxDone then st.fxDone=nil;pcall(function()local m=camManager();if m then m:StopCameraFade()end end)end
 if not st.path then return end
 st.path=nil;st.id=nil;st.phase=nil;st.form=nil;st.yaw=nil
 local c,pawn=controller()
 if c and valid(pawn)then pcall(function()c:SetViewTargetWithBlend(pawn,M.BLEND_OUT,0,0,false)end)end
 if (st.count or 0)<=20 then log('TCAM back to game camera ('..tostring(reason)..')')end
end
local function speed(p)local v=0;pcall(function()local u=p:GetVelocity();v=math.sqrt(u.X*u.X+u.Y*u.Y)end);return v end
local function tick()
 if not M.enabled then return end
 local a=st.active;if not a then return end
 local t=a.transition
 if t and t.ssj4cine then -- CLAUDE 2750 SSJ4_CINE: goku_ssj4_cine owns the camera, fades and input lock of its scene
  if st.path or st.locked then pcall(lockInput,false);st.path=nil;st.id=nil;st.phase=nil;st.yaw=nil;st.fxDone=nil end
  st.form=t.form;return
 end
 if t then
  if (not st.path and os.clock()>=(st.retryAt or 0) and st.form~=t.form) or (st.path and st.form~=t.form) then st.form=t.form;st.phase=nil;begin(t.camIntro or introFor(t.form,a.flightSkeleton or a.flying),'intro '..tostring(t.form))end
  if t.phase=='release' and st.phase~='release' then st.phase='release';begin(t.camRelease or releaseFor(t.form),'release '..tostring(t.form))end
 end
 if st.path then
  local pawn=a.actor
  if not valid(pawn)or pawn:GetFullName()~=st.pawnKey then return finish('pawn changed')end
  local e=TransformClock(pawn)-st.t0
  if not t then
   if e>=st.path.seconds or e>M.MAX_TAIL then return finish('path end')end
   if speed(pawn)>M.MOVE_ABORT then return finish('player moving')end
  elseif e>=st.path.seconds then e=st.path.seconds end
  if st.fxDone and st.id=='SS3MOD_FRMC1' then pcall(fx,e) end
  place(e)
 end
end
function M.sync(active)
 st.active=active
 if st.started then return end
 st.started=true
 local ok,Tr=pcall(require,'goku_travel_guard')
 if not ok or not Tr.loop then log('TCAM: no game-thread timer');return end
 Tr.loop(M.TICK,function()local good,why=pcall(tick);if not good then log('TCAM tick: '..tostring(why));pcall(finish,'error')end end)
 if Tr.listen then Tr.listen(function()pcall(lockInput,false);st.path=nil;st.cam=nil;st.comp=nil;st.active=nil;st.phase=nil;st.form=nil end)end
 log('TCAM ready: DBSZ form-change cameras ('..(function()local n=0;for _ in pairs(data.cams)do n=n+1 end;return n end)()..' paths)')
end
function M.setLogger(l)log=l or log end
return M
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: GokuAFSSJ9 added like GokuAFSSJ8 (comment after the final statement)
-- Claude 2026-11-11 job 1413c GOKU_SSJ12: GokuAFSSJ12 added like GokuAFSSJ9 (comment after the final statement)
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
