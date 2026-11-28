-- Claude 2026-11-24 job 2750 SSJ4_CINE (user: 'animasyonlu donusum' ON + Base -> SSJ4 = a cinematic scene after Dragon Ball DAIMA ep. 19,
--  short version ~78 s, every key moment, no other characters (far shots instead), environment damage, data-driven sounds).
-- Architecture = the gokuss3 Base -> SSJ3 scene (main.lua ss3Cine + goku_transform_cam): main.lua owns active.transition; this module only
--  runs while active.transition.ssj4cine is set. It plays parts of our cooked clips (shot table), its own camera actor, the form switches
--  Base -> SSJ -> SSJ2 -> SSJ3 -> SSJ4 through main.lua applyForm (real form meshes; aura / aura sound follow transition.form), eye colour,
--  face script, screen flashes, a flat backdrop, Niagara FX, rocks, small voxel craters and the sound cues of goku_ssj4_cine_data.lua.
-- Start: main.lua changeForm -> M.maybeStart(active, desired, ctx) (only Base -> SSJ4, ground skeleton, animated transformation on,
--  required clips installed, Mods/GokuVisualPreview/ssj4_cine.txt not 'off'); returns false otherwise and main.lua goes on as before.
-- No skip (user 24.11 'hayir sahne devam etsin'): no key ends the scene. HUD hidden for the scene (main.lua F5 mechanism through M.hudApi,
--  the previous state restored on every end). Camera collision: aim -> camera Visibility trace, pulled in before walls. Abort (pawn change, map travel, main.lua
--  stopTransform, any error): everything spawned is destroyed, input / camera / fades / face / voice restored; SSJ4 applied when the
--  player pawn is still there. ASCII only.
-- job 2871 (user: UI -> MUI with the DBSZ transformation scene): the engine plays more than one scene. Each data module names its
--  FROM / TO forms (default Base -> SSJ4) and its own on/off file; D is the running scene's table (picked in M.maybeStart).
local D=require('goku_ssj4_cine_data')
local SCENES={D}
for _,n in ipairs({'goku_uimui_cine_data','goku_ssb_cine_data'})do local ok,U=pcall(require,n);if ok and type(U)=='table'and U.SHOTS then SCENES[#SCENES+1]=U end end -- job 2911: + SSG -> SSB
local M={PATH_K=1.15,QUIET_AFTER=2,BACK_FADE_IN=.25,BACK_FADE_OUT=.35,BACK_FADE_A=.3,FAR_PROBE=600,TRACK_MAX=70,TRACK_RATE=4,FX_LIFE=6,VOICE_CHECK=.5,GROUND_MAX=3000,HOVER_TOL=5,CAM_MIN=120,TRACE_SKIP=150,AURA_DUCK=.2,DEBUG=true,COLLIDE=true,COLLIDE_MARGIN=18,COLLIDE_MIN_DIST=100,COLLIDE_IN=20,COLLIDE_OUT=3,TICK=16,BLEND_IN=.2,BLEND_OUT=.5,AIM_SMOOTH=12,VIEW_CHECK=.5,LOCK_CHECK=.5,MAX_CRATER_PER_TICK=1,MAX_FX=90,D=D}
local log=function()end
local st={}
M.st=st
local function valid(o)if o==nil or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function clock(actor)local ok,v=pcall(function()return require('goku_transform_clock')(actor)end);if ok and type(v)=='number'then return v end;return os.clock()end
local function statics()return StaticFindObject('/Script/Engine.Default__GameplayStatics')end
local function lerp(a,b,u)return a+(b-a)*u end
local function ease(u)u=math.max(0,math.min(1,u));return u*u*(3-2*u)end
local function val(v,u)if type(v)=='table'then return lerp(v[1],v[2],ease(u))end;return v end
M.valid,M.ease,M.val=valid,ease,val
-- settings ----------------------------------------------------------------------------------------------------------------------------
function M.enabled()
 local v;pcall(function()local f=io.open(D.FILE,'r');if f then v=f:read('*l');f:close()end end)
 return not(tostring(v or''):lower():match('^%s*off'))
end
-- pure helpers (tested) ---------------------------------------------------------------------------------------------------------------
function M.shotAt(e)
 local list=D.SHOTS
 for i,s in ipairs(list)do if e>=s.t and e<s.t+s.d then return i,s end end
 if e>=list[#list].t then return #list,list[#list]end
 return 1,list[1]
end
function M.formAt(e)local f=D.FORMS[1].form;for _,r in ipairs(D.FORMS)do if e>=r.t then f=r.form end end;return f end
function M.backdropAt(e)for _,b in ipairs(D.BACKDROP)do if e>=b[1]and e<b[2]then return b[3]end end end
function M.clipFor(key,have)
 local c=D.CLIPS[key];local seen={}
 while c and not seen[key]do seen[key]=true
  if have(c.path)then return key,c end
  key=c.alt;c=key and D.CLIPS[key]
 end
end
-- segment of a shot: clip position at scene time e and its rate
function M.segment(s,e)
 local a=s.anim;local u=math.max(0,math.min(1,(e-s.t)/s.d))
 return a.from+(a.to-a.from)*u,(a.to-a.from)/s.d
end
-- camera of a shot at scene time e: offset (Goku frame) + fov + roll, aim key
-- job 2871 PATH CAMERA (the DBSZ UI -> MUI scene): cam.path = flat rows {t, camera x,y,z, look x,y,z, fov} (t = shot seconds; positions
--  in cm in Goku's frame from his feet: x forward, y his right, z up - the game's own camera keys, BINDING_ORIGIN = the character root).
--  pure: pathAt(path, t) -> camera, look, fov (linear between rows, held outside)
local PW=8
function M.pathAt(P,t)
 local n=#P//PW;if n<1 then return nil end
 local function row(i)local b=(i-1)*PW;return P[b+1],{x=P[b+2],y=P[b+3],z=P[b+4]},{x=P[b+5],y=P[b+6],z=P[b+7]},P[b+8]end
 local t1,c1,l1,f1=row(1);if t<=t1 or n==1 then return c1,l1,f1 end
 local tn,cn,ln,fn=row(n);if t>=tn then return cn,ln,fn end
 local lo,hi=1,n;while hi-lo>1 do local m=(lo+hi)//2;if row(m)<=t then lo=m else hi=m end end
 local ta,ca,la,fa=row(lo);local tb,cb,lb,fb=row(hi);local u=(t-ta)/math.max(1e-6,tb-ta)
 local function L(a,b)return {x=lerp(a.x,b.x,u),y=lerp(a.y,b.y,u),z=lerp(a.z,b.z,u)}end
 return L(ca,cb),L(la,lb),lerp(fa,fb,u)
end
function M.camAt(s,e)
 local c=s.cam;local u=math.max(0,math.min(1,(e-s.t)/s.d))
 if c.path then local cp,lk,fv=M.pathAt(c.path,e-s.t);return {x=cp.x-lk.x,y=cp.y-lk.y,z=cp.z-lk.z},fv,val(c.roll or 0,u),'path',val(c.shake or 0,u),lk end
 local az,el,dist=math.rad(val(c.az or 0,u)),math.rad(val(c.el or 0,u)),val(c.dist or 200,u)
 return {x=math.cos(el)*math.cos(az)*dist,y=math.cos(el)*math.sin(az)*dist,z=math.sin(el)*dist},val(c.fov or 40,u),val(c.roll or 0,u),c.aim or'chest',val(c.shake or 0,u)
end
function M.lookRot(from,to)
 local dx,dy,dz=to.X-from.X,to.Y-from.Y,to.Z-from.Z;local hd=math.sqrt(dx*dx+dy*dy)
 return math.deg(math.atan(dz,hd)),math.deg(math.atan(dy,dx))
end
function M.voicePath(variant,id,lang)
 lang=lang or'US';local n=variant=='00'and('GV_'..lang..'_'..id)or('GV_'..lang..'_'..variant..'_'..id)
 return '/Game/GokuWardrobe/Voice/'..lang..'/'..n..'.'..n
end
function M.soundPath(spec,lang)
 if spec:find('^user:')then local n=spec:sub(6);return '/Game/GokuSSJ4Cine/Audio/'..n..'.'..n end
 local v,id=spec:match('^voice:(%w+):(%w+)$');if v then return M.voicePath(v,id,lang)end
 return spec
end
function M.eyeColor(row,u)
 local cs=row.colors;if #cs==1 then return cs[1]end
 u=math.max(0,math.min(1,u))*(#cs-1);local i=math.min(#cs-1,math.floor(u)+1);local k=u-(i-1)
 local a,b=cs[i],cs[i+1];return {lerp(a[1],b[1],k),lerp(a[2],b[2],k),lerp(a[3],b[3],k)}
end
M.scenes=SCENES
function M.fromOf(d)return d.FROM or'Base'end
function M.toOf(d)return d.TO or'SSJ4'end
-- pure: the scene table for this form change (nil = none)
function M.sceneFor(from,to)for _,d in ipairs(SCENES)do if M.fromOf(d)==from and M.toOf(d)==to then return d end end end
-- gate: a scene starts only for its own FROM -> TO change with the animated transformation on (and its on/off file not 'off')
function M.wants(active,desired,quick)
 local sc=active and M.sceneFor(active.form,desired)
 if not sc then return false,'no scene for this change'end
 local keep=D;D=sc;local on=M.enabled();D=keep
 if quick then return false,'quick transform'end
 if active.transition then return false,'transition running'end
 if not on then return false,'scene file off'end
 return true,nil,sc
end
-- engine side ----------------------------------------------------------------------------------------------------------------------------
local function controller()
 local a=st.active;local pawn=a and a.actor;local c
 pcall(function()c=pawn:GetController()end)
 if valid(c)then return c,pawn end
end
local function camManager()
 local c=controller();if not c then return end
 local m=prop(c,'PlayerCameraManager');if valid(m)then return m end
end
local function spawnCamera(pawn)
 local gs=statics();local cls=StaticFindObject('/Script/Engine.CameraActor')
 local T={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
 local a;pcall(function()a=gs:BeginDeferredActorSpawnFromClass(pawn,cls,T,1,pawn);gs:FinishSpawningActor(a,T)end)
 if not valid(a)then return end
 pcall(function()local c=a:GetPropertyValue('CameraComponent');c:SetPropertyValue('bConstrainAspectRatio',false);st.comp=c end)
 pcall(function()local c=st.comp;c:SetPropertyValue('AspectRatio',16/9);c:SetPropertyValue('bOverrideAspectRatioAxisConstraint',true);c:SetPropertyValue('AspectRatioAxisConstraint',0)end)
 return a
end
local function quat(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
local function feet()
 local l;pcall(function()local v=st.active.component:K2_GetComponentLocation();l={X=v.X,Y=v.Y,Z=v.Z}end);return l
end
local function frame(o,extra) -- Goku frame (fwd, side, up) -> world offset (extra = degrees added to the frame yaw: face tracking)
 local y=st.yaw+(extra or 0)
 local c,s=math.cos(math.rad(y)),math.sin(math.rad(y))
 return {X=o.x*c-o.y*s,Y=o.x*s+o.y*c,Z=o.z}
end
-- off (optional, per shot cam.off = {fwd, side, up} cm): replaces the aim point's own offsets (job 2750b: eye close-ups use the eye centre
--  measured on our meshes at that shot's clip times, so the view looks at the eyes and not into the bangs)
-- job 2780 (in-game test 24.11: close-ups / head shots showed no Goku): a bone position is only trusted when it lies on Goku's body
--  (within BONE_MAX cm of the feet, at least 20 cm above them, and not at the component origin = bone not found); otherwise the aim
--  falls back to the feet + the aim's height. M.aimSrc tells which one was used (debug line).
M.BONE_MAX=400
local function bonePos(name,base)
 local p;pcall(function()local v=st.active.component:GetSocketLocation(FName(name));if v then p={X=v.X,Y=v.Y,Z=v.Z}end end)
 if not p or not base then return nil end
 local dx,dy,dz=p.X-base.X,p.Y-base.Y,p.Z-base.Z
 if dx*dx+dy*dy+dz*dz<1 or dz<20 or dx*dx+dy*dy+dz*dz>M.BONE_MAX*M.BONE_MAX then return nil end
 return p
end
M.bonePos=bonePos
function M.aimPoint(key,off,extra,look)
 local base=feet();if not base then return end
 if key=='path'and look then local o=frame({x=look.x,y=look.y,z=0},extra);M.aimSrc='path';return {X=base.X+o.X,Y=base.Y+o.Y,Z=base.Z+look.z}end -- job 2871
 local a=D.AIM[key]or D.AIM.chest
 if off then a={bone=a.bone,h=a.h,fwd=off[1],side=off[2],up=off[3]}end
 local p=a.bone and bonePos(a.bone,base)
 M.aimSrc=p and'bone'or'fallback'
 if not p then p={X=base.X,Y=base.Y,Z=base.Z+(a.h or 120)}else p.Z=p.Z+(a.up or 0)end
 if not a.bone then p.Z=base.Z+(a.up or a.h or 0)end
 local o=frame({x=a.fwd or 0,y=a.side or 0,z=0},extra);p.X=p.X+o.X;p.Y=p.Y+o.Y
 return p
end
-- job 2780: no camera closer than CAM_MIN cm (the game hides / dithers the player mesh when a camera comes very close; S01 showed only
--  trees): a nearer shot keeps its framing with a longer lens - the camera moves out to CAM_MIN and the fov narrows by the same ratio.
function M.telephoto(off,fov,shake)
 local L=math.sqrt(off.x*off.x+off.y*off.y+off.z*off.z)
 if L<=0 or L>=M.CAM_MIN then return off,fov,shake,L end
 local k=M.CAM_MIN/L
 local f=math.deg(2*math.atan(math.tan(math.rad(fov)/2)/k))
 return {x=off.x*k,y=off.y*k,z=off.z*k},f,shake/k,L
end
function M.bodyYaw()
 local f0=feet();if not f0 then return nil end
 local cl,cr=bonePos('clavicle_l',f0),bonePos('clavicle_r',f0)
 if not(cl and cr)then return nil end
 local rx,ry=cr.X-cl.X,cr.Y-cl.Y;if rx*rx+ry*ry<25 then return nil end
 return math.deg(math.atan(-rx,ry))
end
local function v3(p)return p and string.format('(%.0f,%.0f,%.0f)',p.X,p.Y,p.Z)or'nil'end
local function dbg(s)local raw=rawget(_G,'GokuRawPrint');if raw then pcall(raw,'[GokuVisualPreview] '..s..'\n')else log(s)end end
local function camDebug(s,e,pos,full,d,hit,fov)
 if not M.DEBUG then return end
 st.dbgDone=st.dbgDone or{};local k=s.id;if st.dbgDone[k]or(e-s.t)<math.min(.5,s.d*.5)then return end -- one line per shot, mid-shot
 st.dbgDone[k]=true
 local al,ay,cy,vis='nil','nil','nil','?'
 pcall(function()local v=st.active.actor:K2_GetActorLocation();al=v3(v)end)
 pcall(function()ay=string.format('%.1f',st.active.actor:K2_GetActorRotation().Yaw)end)
 pcall(function()cy=string.format('%.1f',st.active.component:K2_GetComponentRotation().Yaw)end)
 pcall(function()local c=st.active.component;vis=tostring(c:IsVisible())..'/'..tostring(c:GetPropertyValue('bHiddenInGame'))end)
 local f0=feet();local head=bonePos('head',f0)
 -- body facing from the shoulders (right x up), to compare with the frame the shot table assumes
 local body='nil';local cl,cr=bonePos('clavicle_l',f0),bonePos('clavicle_r',f0)
 if cl and cr then local rx,ry=cr.X-cl.X,cr.Y-cl.Y;body=string.format('%.1f',math.deg(math.atan(-rx,ry)))end
 dbg(string.format('SSJ4CAM %s e=%.2f aim=%s src=%s cam=%s dist=%.0f/%.0f hit=%s fov=%.1f actor=%s yaw=%s comp=%s frame=%.1f body=%s feet=%s head=%s vis=%s',
  k,e,v3(st.aim),tostring(M.aimSrc),v3(pos),d or 0,full or 0,hit and string.format('%.0f',hit)or'nil',fov or 0,al,ay,cy,st.yaw or 0,body,v3(f0),v3(head),vis))
end
local function placeCamera(s,e,cut)
 if not valid(st.cam)then return end
 local off,fov,roll,aimKey,shake,look=M.camAt(s,e)
 if look then -- job 2871: the game's camera keys are for its Goku (eyes at D.PATH_EYE cm); scaled to ours (head bone + 4 cm), measured at each cut
  if cut or not st.pathK then local k;local f0=feet();local h=f0 and bonePos('head',f0);if h then k=(h.Z-f0.Z+4.1)/(D.PATH_EYE or 157)end;st.pathK=math.max(.8,math.min(1.4,k or M.PATH_K))end
  local k=st.pathK;off={x=off.x*k,y=off.y*k,z=off.z*k};look={x=look.x*k,y=look.y*k,z=look.z*k}
 end
 local near;off,fov,shake,near=M.telephoto(off,fov,shake)
 -- job 2797 FACE TRACKING (user: 'kamera bazen yuzunu yakalayamiyor'; log: in S01 / S20 / S21 the clip turned the body 30-35 deg away
 --  from the frame): face shots (aim eye / head / mouth) turn with the body facing measured from the shoulders (max TRACK_MAX, eased)
 local faceShot=(aimKey=='eye'or aimKey=='head'or aimKey=='mouth')and s.cam.track~=false
 local tr=0
 if faceShot then
  local by=M.bodyYaw()
  if by then local d=(by-st.yaw+540)%360-180;d=math.max(-M.TRACK_MAX,math.min(M.TRACK_MAX,d))
   if cut or st.track==nil then st.track=d else st.track=st.track+(d-st.track)*math.min(1,M.TRACK_RATE*math.max(0,e-(st.lastE or e)))end
  end
  tr=st.track or 0
 elseif cut then st.track=nil end
 st.trackUsed=tr
 local aim=M.aimPoint(aimKey,s.cam.off,tr,look);if not aim then return end
 if cut or not st.aim then st.aim=aim else
  local k=math.min(1,M.AIM_SMOOTH*math.max(0,e-(st.lastE or e)))
  st.aim={X=lerp(st.aim.X,aim.X,k),Y=lerp(st.aim.Y,aim.Y,k),Z=lerp(st.aim.Z,aim.Z,k)}
 end
 st.lastE=e
 -- job 2799 (user: 'kamera yanlis yere bakiyor' at some places; log: far shots pulled in to a few metres by a hill / tree): at the cut of a
 --  far shot the camera tries other sides of Goku (+-35 / 70 / 110 / 180 deg) until the line to him is clear; that side is kept for the shot
 if cut then st.azAlt=0
  if M.COLLIDE and near>=M.FAR_PROBE then
   for _,da in ipairs({0,35,-35,70,-70,110,-110,180})do
    local r=math.rad(da);local o2={x=off.x*math.cos(r)-off.y*math.sin(r),y=off.x*math.sin(r)+off.y*math.cos(r),z=off.z}
    local w2=frame(o2,tr);local L=math.sqrt(w2.X*w2.X+w2.Y*w2.Y+w2.Z*w2.Z);local s0=math.min(L*.5,M.TRACE_SKIP);local k0=s0/L
    local h=M.trace({X=aim.X+w2.X*k0,Y=aim.Y+w2.Y*k0,Z=aim.Z+w2.Z*k0},{X=aim.X+w2.X,Y=aim.Y+w2.Y,Z=aim.Z+w2.Z})
    if not h or s0+h>=L*.8 then st.azAlt=da;break end
   end
   if st.azAlt~=0 then st.azAlts=(st.azAlts or 0)+1 end
  end
 end
 if st.azAlt and st.azAlt~=0 then local r=math.rad(st.azAlt);off={x=off.x*math.cos(r)-off.y*math.sin(r),y=off.x*math.sin(r)+off.y*math.cos(r),z=off.z}end
 local w=frame(off,tr);local full=math.sqrt(w.X*w.X+w.Y*w.Y+w.Z*w.Z)
 local hit=nil
 if M.COLLIDE and near>=M.COLLIDE_MIN_DIST and full>0 then
  -- job 2780: the trace starts outside Goku (his hair / aura / attached pieces are other actors and stopped it at once -> the camera
  --  sat inside his head); hit distances are measured from the aim point
  local s0=math.min(full*.5,M.TRACE_SKIP);local k0=s0/full
  local a0={X=st.aim.X+w.X*k0,Y=st.aim.Y+w.Y*k0,Z=st.aim.Z+w.Z*k0}
  local h=M.trace(a0,{X=st.aim.X+w.X,Y=st.aim.Y+w.Y,Z=st.aim.Z+w.Z});if h then hit=s0+h end
 end
 local d=M.camDistance(full,cut and nil or st.camDist,cut,e-(st.lastE2 or e),hit)
 st.camDist=d;st.lastE2=e
 local k=full>0 and d/full or 1
 local pos={X=st.aim.X+w.X*k,Y=st.aim.Y+w.Y*k,Z=st.aim.Z+w.Z*k}
 local P,Y=M.lookRot(pos,st.aim)
 if shake>0 then P=P+shake*(math.sin(e*37.1)*.6+math.sin(e*13.7)*.4);Y=Y+shake*(math.sin(e*29.3)*.6+math.sin(e*11.1)*.4);roll=roll+shake*.5*math.sin(e*23.9)end
 pcall(function()st.cam:K2_SetActorTransform({Translation=pos,Rotation=quat(P,Y,roll),Scale3D={X=1,Y=1,Z=1}},false,{},true)end)
 if valid(st.comp)then pcall(function()st.comp:SetFieldOfView(math.max(5,math.min(120,fov)))end)end
 st.camPose={pos=pos,P=P,Y=Y,R=roll,fov=fov}
 camDebug(s,e,pos,full,d,hit,fov)
end
-- camera collision (user 24.11): Visibility line trace aim -> camera; Goku, the scene's rocks / backdrop ignored (FX do not block Visibility).
--  Close-ups (< COLLIDE_MIN_DIST cm) are never traced. Distance: a hit pulls the camera to hit - COLLIDE_MARGIN at once-ish (COLLIDE_IN /s),
--  a cleared path lets it ease back out (COLLIDE_OUT /s); a cut starts at the new value. pure: camDistance(full, prev, cut, dt, hit distance)
function M.camDistance(full,prev,cut,dt,hit)
 local want=full;if hit then want=math.max(math.min(full,30),hit-M.COLLIDE_MARGIN)end
 if cut or not prev then return want end
 dt=math.max(0,math.min(.1,dt or 0))
 local rate=want<prev and M.COLLIDE_IN or M.COLLIDE_OUT
 return prev+(want-prev)*math.min(1,rate*dt)
end
function M.trace(a,b)
 local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');if not valid(sys)then return nil end
 local ignore={st.active.actor}
 for _,x in ipairs(st.actors or{})do if valid(x.a)then ignore[#ignore+1]=x.a end end
 if st.back and valid(st.back.actor)then ignore[#ignore+1]=st.back.actor end
 local hit={};local col={R=0,G=0,B=0,A=0}
 local ok,yes=pcall(function()return sys:LineTraceSingle(st.active.actor,a,b,0,false,ignore,0,hit,true,col,col,0)end)
 st.traces=(st.traces or 0)+1
 if not ok or not yes then return nil end
 local okP,dist=pcall(function()local p=hit.ImpactPoint or hit.Location;return math.sqrt((p.X-a.X)^2+(p.Y-a.Y)^2+(p.Z-a.Z)^2)end)
 if okP and type(dist)=='number'and dist==dist then st.hits=(st.hits or 0)+1;return dist end
end
local function lockInput(on,gone)
 local c,pawn;if not gone then c,pawn=controller()end
 if on then
  if not c then return end
  st.locked=st.locked or{c=c,pawn=pawn}
  pcall(function()pawn:DisableInput(c)end);pcall(function()c:SetIgnoreMoveInput(true)end);pcall(function()c:SetIgnoreLookInput(true)end)
 else
  local l=st.locked;st.locked=nil;if not l then return end
  if not gone then pcall(function()if valid(l.pawn)then l.pawn:EnableInput(l.c)end end)end;pcall(function()if valid(l.c)then l.c:ResetIgnoreMoveInput()end end)
  pcall(function()if valid(l.c)then l.c:ResetIgnoreLookInput()end end)
 end
end
-- animation -------------------------------------------------------------------------------------------------------------------------------
M.missing={} -- paths that did not load once: not asked again this session (no repeated asset-registry loads)
local function load(path)
 if M.missing[path]then return nil end
 local ok,o=pcall(st.ctx.asset,path)
 if ok and valid(o)then return o end
 if not path:find('/Game/GokuForms/',1,true)then M.missing[path]=true end -- preloaded form assets can still be on their way: asked again
 return nil
end
local function have(path)return load(path)~=nil end
-- job 2790 FLIGHT (user 24.11 'neden ucarken calismiyor?'): in flight Goku wears the flight skeleton (SuperheroFlight); the ground
--  clips cannot play on it. Each shot then takes D.FLIGHT: strain shots the flight power-up clip (slowed over the shot), the SSJ4 reveal
--  shots the flight arrival clip (same share of it), calm shots no montage (the native hover idle). pure: flightAnim(shot) -> key,from,to
function M.flightAnim(s)
 local F=D.FLIGHT;if not F then return nil end
 if s.fl then return s.fl[1],s.fl[2],s.fl[3]end -- job 2797: a shot's own flight clip (S17: the SSJ3 completion = flight arrival)
 if F.calmUntil and s.t<F.calmUntil and s.anim.clip~='ot33'then return nil end -- job 2797 (user: the silent charge after the green eyes is unnecessary): Base = hover
 if s.anim.clip=='ot33'then local c=D.CLIPS[F.reveal];local k=c.len/D.CLIPS.ot33.len;return F.reveal,s.anim.from*k,math.min(c.len,s.anim.to*k)end
 if s.body=='strain'then return F.strain,F.strainFrom,F.strainTo end
 return nil
end
-- job 2796: the AnimInstance / montage are never kept (a form switch or another module re-applying the mesh replaces the anim instance;
--  after a GC the old one is gone): the current one is asked from Goku's mesh each time
local function animInst()local i;pcall(function()i=st.active.component:GetAnimInstance()end);return valid(i)and i or nil end
local function stopMontage(blend)local i=animInst();if i then pcall(function()i:Montage_Stop(blend or .2,nil)end)end end
local function playShotAnim(s,e)
 if st.flight then
  local key,from,to=M.flightAnim(s)
  if not key then if st.anim then st.relaxed=s.relax;stopMontage(s.relax or .25)end;st.anim=nil;return end -- job 2809: s.relax = a long blend out of the strain clip into the hover idle (the charge is let go)
  s={id=s.id,t=s.t,d=s.d,anim={clip=key,from=from,to=to}}
 end
 local key,c=M.clipFor(s.anim.clip,have);if not c then st.anim=nil;return end
 local pos,rate=M.segment(s,e)
 if key~=s.anim.clip then pos=math.min(c.len-.05,pos*c.len/D.CLIPS[s.anim.clip].len);rate=rate*c.len/D.CLIPS[s.anim.clip].len end -- stand-in clip: same share of its length
 pos=math.max(0,math.min(c.len-.05,pos))
 local ok,why=pcall(function()
  local inst,mon=st.ctx.playTransform(st.active,c.path)
  pcall(function()inst:Montage_SetPosition(mon,pos)end);pcall(function()inst:Montage_SetPlayRate(mon,math.max(.02,rate))end)
  st.anim={shot=s.id,key=key,path=c.path,rate=math.max(.02,rate)}
 end)
 if not ok then log('SSJ4CINE anim '..tostring(s.id)..': '..tostring(why))end
end
local function keepAnim(s,e)
 local a=st.anim;if not a or a.shot~=s.id then return end
 if st.flight then s={id=s.id,t=s.t,d=s.d,body=s.body,anim=s.anim}end
 if e<(st.animCheck or -1)then return end;st.animCheck=e+.25
 local playing=false;local i=animInst();if i then pcall(function()playing=i:IsAnyMontagePlaying()end)end
 if not playing then st.reasserted=(st.reasserted or 0)+1;playShotAnim(s,e)end
end
-- FX ----------------------------------------------------------------------------------------------------------------------------------------
-- job 2796 GC SAFETY (crashes 24.11 19:27 / 19:59: an engine GC, then EXCEPTION_ACCESS_VIOLATION inside a UE4SS call from Lua): the
--  scene kept the Niagara components it spawned (auto-destroying ones) and called Deactivate on them when their life ended - a
--  component that had finished, destroyed itself and was collected by the GC is a dangling pointer; pcall cannot catch the AV.
--  Now NO FX component is kept: every system is spawned on its own small anchor actor with a life span (FX_LIFE or the event's life);
--  the engine destroys the anchor and its systems, Lua never touches them again. Rocks get a life span too. Kept across frames are
--  only our own actors (camera, backdrop) and components they own (the voice), plus Goku's actor / mesh from main.lua.
local function track(c,life)st.fxSpawned=(st.fxSpawned or 0)+1;return nil end
local function colorize(c,col,scale)
 if not valid(c)or not col then return end
 local lc={R=col[1],G=col[2],B=col[3],A=1}
 for _,n in ipairs({'User.Color','Color','User.ColorEnergy','ColorEnergy','User.Colour','User.Tint'})do pcall(function()c:SetVariableLinearColor(FName(n),lc)end)end
 for _,n in ipairs({'User.EffectSize','EffectSize','User.Scale','Scale'})do pcall(function()c:SetVariableFloat(FName(n),scale or 1)end)end
end
local function ns(key)local p=D.NS[key];if not p then return end;return load(p)end
local function anchor(loc,life)
 local cls=StaticFindObject('/Script/Engine.StaticMeshActor');if not valid(cls)then return nil end
 local a,root
 pcall(function()a=st.active.actor:GetWorld():SpawnActor(cls,loc,{Pitch=0,Yaw=0,Roll=0})end)
 if not valid(a)then return nil end
 pcall(function()a:SetLifeSpan(life or M.FX_LIFE)end)
 pcall(function()root=a:GetPropertyValue('StaticMeshComponent');root:SetMobility(2);root:SetCollisionEnabled(0)end)
 if not valid(root)then pcall(function()a:K2_DestroyActor()end);return nil end
 return a,root
end
M.anchor=anchor
local function spawnAt(key,loc,scale,col,life)
 local sys=ns(key);if not sys then return end
 local nl=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary');local c
 local a,root=anchor(loc,life)
 if root then pcall(function()c=nl:SpawnSystemAttached(sys,root,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=math.random()*360,Roll=0},0,true,true,0,false)end)
 else pcall(function()c=nl:SpawnSystemAtLocation(st.active.actor,sys,loc,{Pitch=0,Yaw=math.random()*360,Roll=0},{X=scale,Y=scale,Z=scale},true,true,0,false)end)end
 if valid(c)then pcall(function()c:SetRelativeScale3D({X=scale,Y=scale,Z=scale})end)end
 colorize(c,col,scale);return track(c,life) -- the component is used in this call only, never kept
end
local function spawnOn(key,z,scale,col,life,rot)
 local sys=ns(key);if not sys then return end
 local nl=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary');local c
 local f=feet();if not f then return end
 local a,root=anchor({X=f.X,Y=f.Y,Z=f.Z},life)
 if not root then return end
 pcall(function()a:K2_AttachToComponent(st.active.component,FName('None'),1,1,1,false)end) -- follows Goku; dies with its life span
 pcall(function()c=nl:SpawnSystemAttached(sys,root,FName('None'),{X=0,Y=0,Z=z or 0},rot or{Pitch=0,Yaw=0,Roll=0},0,true,true,0,false)end)
 if valid(c)then pcall(function()c:SetRelativeScale3D({X=scale,Y=scale,Z=scale})end)end
 colorize(c,col,scale);return track(c,life)
end
local function ring(n,r,i)local a=(i/n)*math.pi*2+st.seed;return math.cos(a)*r,math.sin(a)*r end
local function voxelCut(pos,size)
 st.craters[#st.craters+1]={pos=pos,size=size}
end
-- job 2790: the ground under Goku (trace down GROUND_MAX cm). On foot a missed trace keeps the old behaviour (feet = ground); in flight
--  no ground within 30 m -> the ground FX (rocks, craters, ground waves / rings / dust) are skipped, body and air FX stay.
function M.groundAt(base)
 if not base then return nil end
 local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')
 local z
 if valid(sys)then
  local hit={};local col={R=0,G=0,B=0,A=0};local ign={st.active.actor}
  for _,x in ipairs(st.actors or{})do if valid(x.a)then ign[#ign+1]=x.a end end
  local ok,yes=pcall(function()return sys:LineTraceSingle(st.active.actor,{X=base.X,Y=base.Y,Z=base.Z+50},{X=base.X,Y=base.Y,Z=base.Z-M.GROUND_MAX},0,false,ign,0,hit,true,col,col,0)end)
  if ok and yes then pcall(function()local p=hit.ImpactPoint or hit.Location;z=p.Z end)end
 end
 if not z and not st.flight then z=base.Z end
 if not z then return nil end
 return {X=base.X,Y=base.Y,Z=z}
end
local function ground()
 if st.groundE and st.e<st.groundE then return st.ground end
 st.groundE=(st.e or 0)+2;st.ground=M.groundAt(feet());return st.ground
end
M.ground=ground
local function destructionOn()local v;pcall(function()local f=io.open('Mods/GokuKameMenu/kame_destruction.txt','r');if f then v=f:read('*l');f:close()end end);return v~='off'end
local function runCraters()
 local n=0
 while #st.craters>0 and n<M.MAX_CRATER_PER_TICK do
  local c=table.remove(st.craters,1);n=n+1
  pcall(function()
   local finder=StaticFindObject('/Script/Voxel.Default__VoxelBlueprintLibrary');local sphere=StaticFindObject('/Script/Voxel.Default__VoxelSphereTools')
   if not valid(finder)or not valid(sphere)then return end
   local w=finder:GetVoxelWorldContainingPosition(st.active.actor,c.pos);if not valid(w)then return end
   sphere:RemoveSphere({},{},w,c.pos,c.size,true,false,true,true);st.cuts=(st.cuts or 0)+1
  end)
 end
end
local function debris(ev)
 local mesh=StaticFindObject('/Engine/BasicShapes/Cube.Cube')
 if not valid(mesh)then log('SSJ4CINE debris: no rock mesh');return end
 local mat=StaticFindObject('/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial')
 local base=ground();if not base then st.groundSkipped=(st.groundSkipped or 0)+1;return end -- job 2790: rocks only from a ground (in high flight: none)
 local cls=StaticFindObject('/Script/Engine.StaticMeshActor')
 for i=1,ev.n do
  pcall(function()
   local x,y=ring(ev.n,ev.r*(0.6+math.random()*.8),i)
   local a=st.active.actor:GetWorld():SpawnActor(cls,{X=base.X+x,Y=base.Y+y,Z=base.Z+30},{Pitch=math.random()*90,Yaw=math.random()*360,Roll=0})
   if not valid(a)then return end
   local s=.25+math.random()*.7;a:SetActorScale3D({X=s,Y=s*(.6+math.random()*.6),Z=s*(.5+math.random()*.5)})
   local c=a:GetPropertyValue('StaticMeshComponent');c:SetMobility(2);c:SetStaticMesh(mesh);c:SetCastShadow(true)
   if valid(mat)then pcall(function()local mid=c:CreateDynamicMaterialInstance(0,mat,FName('None'));local k=.18+math.random()*.12;mid:SetVectorParameterValue(FName('Color'),{R=k*1.6,G=k*.75,B=k*.55,A=1})end)end
   c:SetCollisionEnabled(3);pcall(function()c:SetCollisionResponseToChannel(2,0)end);pcall(function()c:SetCollisionResponseToChannel(4,0)end);pcall(function()c:SetCollisionResponseToChannel(0,0)end);c:SetSimulatePhysics(true) -- rocks ignore pawns (ECC_Pawn 2), the camera (4) and visibility (0) channels
   local len=math.sqrt(x*x+y*y);len=len>1 and len or 1
   c:AddImpulse({X=x/len*ev.speed*(.6+math.random()*.6),Y=y/len*ev.speed*(.6+math.random()*.6),Z=ev.up*(.7+math.random()*.6)},FName('None'),true)
   pcall(function()a:SetLifeSpan(6)end);st.rocks=(st.rocks or 0)+1 -- job 2796: not kept; the engine removes it
  end)
 end
end
local function fxEvent(ev,e)
 local f=feet();if not f then return end
 local g=ground();local base=g or f
 local needsGround=(ev.kind=='ns'and(ev.at=='ground'or ev.at=='ring'))or ev.kind=='crater'or ev.kind=='debris'
 if needsGround and not g then st.groundSkipped=(st.groundSkipped or 0)+1;return end
 if ev.kind=='ns'then
  if ev.at=='body'then spawnOn(ev.key,ev.z,ev.scale,ev.color,ev.life)
  elseif ev.at=='ground'then spawnAt(ev.key,{X=base.X,Y=base.Y,Z=base.Z+5},ev.scale,ev.color,ev.life)
  elseif ev.at=='ring'then for i=1,ev.n do local x,y=ring(ev.n,ev.r,i);local o=frame({x=x,y=y,z=0});spawnAt(ev.key,{X=base.X+o.X,Y=base.Y+o.Y,Z=base.Z+5},ev.scale,ev.color,ev.life)end end
 elseif ev.kind=='debris'then debris(ev)
 elseif ev.kind=='crater'then
  if destructionOn()then for i=1,ev.n do local x,y=ring(ev.n,ev.r,i);voxelCut({X=base.X+x,Y=base.Y+y,Z=base.Z-ev.size*.35},ev.size)end end
 elseif ev.kind=='column'then
  if not g then base={X=f.X,Y=f.Y,Z=f.Z-100}end
  for i=0,ev.n-1 do spawnAt(ev.key,{X=base.X,Y=base.Y,Z=base.Z+i*ev.step},ev.scale,ev.color,3)end
  spawnAt('thunder',{X=base.X,Y=base.Y,Z=base.Z},ev.scale,{.8,1.4,4},2)
 end
end
local function fxRepeat(ev,e)
 local f=feet();if not f then return end
 local g=ground();local base=g or f
 if ev.kind=='pillar'and not g then base={X=f.X,Y=f.Y,Z=f.Z-100}end -- job 2790: no ground in reach -> the pillar starts just below Goku
 if ev.kind=='sparks'then base=f end
 if ev.kind=='strikes'then
  local a=math.random()*math.pi*2;local r=ev.rmin+math.random()*(ev.rmax-ev.rmin)
  spawnAt(ev.key,{X=base.X+math.cos(a)*r,Y=base.Y+math.sin(a)*r,Z=base.Z},ev.scale*(.8+math.random()*.5),ev.color,2)
 elseif ev.kind=='pillar'then
  -- job 2780 (user: as 2:04-2:07): the light pillar rises from the ground and widens - thin blue-violet at the start, thick
  --  yellow-white at t2; every step spawns the current top segment and one lower segment at the current width / colour
  local u=math.max(0,math.min(1,(e-ev.t)/math.max(.01,ev.t2-ev.t)))
  local top=math.floor(u*(ev.n-1)+.5);local sc=ev.s0+(ev.s1-ev.s0)*u
  local c={ev.c0[1]+(ev.c1[1]-ev.c0[1])*u,ev.c0[2]+(ev.c1[2]-ev.c0[2])*u,ev.c0[3]+(ev.c1[3]-ev.c0[3])*u}
  spawnAt(ev.key,{X=base.X,Y=base.Y,Z=base.Z+top*ev.step},sc,c,ev.life or 3)
  if top>0 then spawnAt(ev.key,{X=base.X,Y=base.Y,Z=base.Z+math.random(0,top-1)*ev.step},sc,c,ev.life or 3)end
  st.pillarTop=top;st.pillarScale=sc
 elseif ev.kind=='pulse'then
  -- job 2799 (user: the rings around Goku stay until SSJ3 completes and run on through the SSJ4 transformation): a ring every 'every' s,
  --  the keys taken in turn; on the ground under Goku, in flight without ground at his feet
  -- job 2805 (user: not the blue dust under Goku - the yellow streaks that spin around him, sometimes flat, sometimes diagonal, all
  --  the time from the SSJ3 transformation to its end and through the SSJ4 transformation): at='body' = on Goku (follows him), every
  --  third one flat, the others tilted up to ev.tilt degrees; the streaks are NS_ExplosionAura ('auraBurst', gold)
  st.pulseN=(st.pulseN or 0)+1;local k=ev.keys[(st.pulseN-1)%#ev.keys+1]
  if ev.at=='body'then
   local t=ev.tilt or 0;local rot={Pitch=(math.random()*2-1)*t,Yaw=math.random()*360,Roll=(math.random()*2-1)*t}
   if st.pulseN%3==1 then rot.Pitch=0;rot.Roll=0 end
   st.pulseRot=rot;spawnOn(k,ev.z,M.rampVal(ev,e,'scale'),ev.color,ev.life or 3,rot)
  else local at=g or f;spawnAt(k,{X=at.X,Y=at.Y,Z=at.Z+5},M.rampVal(ev,e,'scale'),ev.color,ev.life or 3)end
 elseif ev.kind=='sparks'then
  spawnAt(ev.key,{X=base.X+(math.random()-.5)*70,Y=base.Y+(math.random()-.5)*70,Z=base.Z+(ev.z or(50+math.random()*120))},M.rampVal(ev,e,'scale'),ev.color,2)
 end
end
-- job 2805 (user: the FX grow with the scream): a repeating event with every2 / scale2 goes from every / scale at t to every2 / scale2 at t2
function M.rampVal(ev,e,k)
 local a,b=ev[k],ev[k..'2'];if not b or not ev.t2 then return a end
 local u=math.max(0,math.min(1,(e-ev.t)/math.max(.01,ev.t2-ev.t)));return a+(b-a)*u
end
local function runFx(e)
 for i,ev in ipairs(D.FX)do
  if ev.t2 then
   if e>=ev.t and e<ev.t2 and e>=(st.fxNext[i]or 0)then st.fxNext[i]=e+M.rampVal(ev,e,'every');pcall(fxRepeat,ev,e)end
  elseif not st.fxDone[i]and e>=ev.t then st.fxDone[i]=true;local ok,why=pcall(fxEvent,ev,e);if not ok then log('SSJ4CINE fx '..tostring(ev.key or ev.kind)..': '..tostring(why))end end
 end

 runCraters()
end
-- screen fades / backdrop / eyes / sounds / forms -------------------------------------------------------------------------------------------
local function runFades(e)
 local m=camManager();if not m then return end
 for i,f in ipairs(D.FADES)do
  if not st.fadeDone[i]and e>=f[1]then st.fadeDone[i]=true
   pcall(function()m:StartCameraFade(f[2],f[3],f[4],{R=f[5][1],G=f[5][2],B=f[5][3],A=1},false,f[6]==true)end)
  end
 end
end
-- job 2799 (user: the yellow background must not pop in / out): every backdrop change goes through a soft colour fade of the camera - it
--  rises to BACK_FADE_A in BACK_FADE_IN s with the backdrop's colour (the old one when it goes away), the backdrop switches under it, then
--  the fade clears in BACK_FADE_OUT s. M.backShown = what is on screen (pure state for the tests)
local function lc(c)if type(c)~='table'then return{R=1,G=1,B=1,A=1}end;local m=math.max(c.R or 0,c.G or 0,c.B or 0,1);return{R=(c.R or 0)/m,G=(c.G or 0)/m,B=(c.B or 0)/m,A=1}end
local applyBackdrop
local function runBackdrop(e)
 local want=M.backdropAt(e)
 local tr=st.backTr
 if tr then
  if e>=tr.at and not tr.switched then tr.switched=true;applyBackdrop(tr.want)
   pcall(function()local m=camManager();if m then m:StartCameraFade(M.BACK_FADE_A,0,M.BACK_FADE_OUT,lc(tr.col),false,false)end end)
  end
  if tr.switched and e>=tr.at+M.BACK_FADE_OUT then st.backTr=nil end
  return
 end
 if want~=st.backShown then
  local col=want or st.backShown
  st.backTr={want=want,at=e+M.BACK_FADE_IN,col=col};st.backFades=(st.backFades or 0)+1
  pcall(function()local m=camManager();if m then m:StartCameraFade(0,M.BACK_FADE_A,M.BACK_FADE_IN,lc(col),false,true)end end)
  return
 end
 applyBackdrop(want)
end
applyBackdrop=function(want)
 st.backShown=want;local b=st.back
 if not want then if b and valid(b.actor)and not b.hidden then pcall(function()b.actor:SetActorHiddenInGame(true)end);b.hidden=true end;return end
 if not b then
  b={};st.back=b
  local mesh=StaticFindObject('/Game/GokuSSJ3Cine/FX/SM_SS3Backdrop.SM_SS3Backdrop');local mat=StaticFindObject('/Game/GokuSSJ3Cine/FX/M_SS3Backdrop.M_SS3Backdrop')
  if not valid(mesh)then log('SSJ4CINE backdrop: SM_SS3Backdrop not loaded (no background)');return end
  pcall(function()
   local a=st.active.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),feet(),{Pitch=0,Yaw=0,Roll=0})
   a:SetActorEnableCollision(false);a:SetActorScale3D({X=60,Y=60,Z=60})
   local c=a:GetPropertyValue('StaticMeshComponent');c:SetMobility(2);c:SetStaticMesh(mesh);c:SetCollisionEnabled(0);c:SetCastShadow(false)
   b.actor=a;if valid(mat)then b.mid=c:CreateDynamicMaterialInstance(0,mat,FName('None'))end
  end)
 end
 if not valid(b.actor)then return end
 if b.color~=want then b.color=want;pcall(function()b.mid:SetVectorParameterValue(FName('Color'),want)end)end
 if b.hidden~=false then pcall(function()b.actor:SetActorHiddenInGame(false)end);b.hidden=false end
 pcall(function()b.actor:K2_SetActorLocation(feet(),false,{},true)end)
end
-- both irises: DBSZ eyes are two slots, ..EYE000 and ..EYE001 (one per eye; job 2759 preview: only EYE001 changed = one eye)
local function eyeSlots()
 local list={};local c=st.active.component
 pcall(function()for i=0,c:GetNumMaterials()-1 do local m=c:GetMaterial(i);local n=(valid(m)and m:GetFName():ToString()or''):upper()
  if not n:find('EYB',1,true)then local tag=n:match('(EYE00[01])');if tag then list[#list+1]={i=i,tag=tag}end end end end)
 return list
end
local function eyeMaterial(form,tag)
 local paths=st.ctx.materials and st.ctx.materials[form];if type(paths)~='table'then return end
 for _,p in ipairs(paths)do if tostring(p):upper():find(tag,1,true)then local o=load(p);if o then return o end end end
 if tag~='EYE001'then return eyeMaterial(form,'EYE001')end
end
-- job 2805 (coordinator: the SSJ4 eye colour change did not show - the eyes stayed the SSJ4 material's own yellow): the colour goes to
--  every vector parameter of the eye material (and its parents) whose name says iris / eye colour, besides the old names; the names
--  found are logged once (SSJ4CINE eyes params=...). pure: M.eyeParamNames(list of names) -> names to set
function M.eyeParamNames(found)
 local out,seen={},{}
 local function add(n)if not seen[n]then seen[n]=true;out[#out+1]=n end end
 for _,n in ipairs({'EyeColor','EyeColor2','Color'})do add(n)end
 for _,n in ipairs(found or{})do local u=tostring(n):upper()
  if u:find('IRIS',1,true)or u:find('PUPIL',1,true)or(u:find('EYE',1,true)and(u:find('COL',1,true)or u:find('TINT',1,true)))or u=='TINT'or u=='BASECOLOR'then add(n)end
 end
 return out
end
local function materialVectorNames(mi)
 local names={};local o=mi;local n=0
 while o and valid(o)and n<4 do n=n+1
  pcall(function()o.VectorParameterValues:ForEach(function(_,el)local v=el:get();local nm=v.ParameterInfo.Name:ToString();if nm and nm~=''then names[#names+1]=nm end end)end)
  local p;pcall(function()p=o.Parent end);if not valid(p)or p==o then break end;o=p
 end
 return names
end
local function runEyes(e)
 for i,row in ipairs(D.EYES)do
  local u=(e-row.t)/row.d
  if u>=0 and u<=1.05 then
   local s=st.eye[i]
   if s and s.form~=st.active.form then s=nil end -- job 2796: a form switch replaced the materials; the old MIDs may be collected
   if not s then s={mids={},plain=false,form=st.active.form};st.eye[i]=s
    local found=0
    for _,sl in ipairs(eyeSlots())do
     local mi=eyeMaterial(row.mi,sl.tag);local mid;if mi then found=found+1;pcall(function()mid=st.active.component:CreateDynamicMaterialInstance(sl.i,mi,FName('None'))end)
      if not s.params then local nm=materialVectorNames(mi);s.params=M.eyeParamNames(nm);log('SSJ4CINE eyes params='..table.concat(nm,',')..' set='..table.concat(s.params,','))end end
     if valid(mid)then s.mids[#s.mids+1]=mid else s.plain=true end
    end
    log('SSJ4CINE eyes '..row.mi..' slots='..#s.mids..(found>0 and''or' (no eye material)'))
   end
   local col=M.eyeColor(row,u);local lc={R=col[1],G=col[2],B=col[3],A=1}
   for _,mid in ipairs(s.mids)do for _,n in ipairs(s.params or M.eyeParamNames())do pcall(function()mid:SetVectorParameterValue(FName(n),lc)end)end end
  elseif st.eye[i]and u>1.05 then st.eye[i].mids={} -- past the row: the MIDs are not touched again
  end
 end
end
local function playSound(row)
 local gs=statics();local lang='US';pcall(function()lang=require('goku_voice').lang or'US'end)
 for _,spec in ipairs(row.clips)do
  if st.voiceOn and spec:find('^voice:')then goto nextspec end -- job 2762: the continuous voice track speaks; no DBSZ shout on top
  do
  local p=M.soundPath(spec,lang);local snd=StaticFindObject(p)
  if not valid(snd)and spec:find('^user:')then snd=load(p)end
  if valid(snd)then
   pcall(function()gs:SpawnSound2D(st.active.actor,snd,row.vol or 1,1,0,nil,false,true)end) -- job 2796: auto-destroying cue, never kept
   log('SSJ4CINE sound '..row.slot..' '..spec);return spec
  end
  end
  ::nextspec::
 end
 log('SSJ4CINE sound '..row.slot..(st.voiceOn and' (voice track speaks / no clip)'or' (no clip installed)'))
end
-- job 2762 VOICE: one continuous Goku voice track (the user's own separation, cleaned + mapped to the shot table), started at D.VOICE.t0 on
--  the scene clock (start offset = scene time - t0, so a late first tick stays in sync), stopped with the other scene sounds on every end.
--  Mods/GokuVisualPreview/ssj4_cine_voice.txt = off -> no voice layer (the DBSZ shout cues come back). Missing pak -> same as off.
function M.voiceEnabled()
 local v;pcall(function()local f=io.open(D.VOICE and D.VOICE.FILE or'','r');if f then v=f:read('*l');f:close()end end)
 return not(tostring(v or''):lower():match('^%s*off'))
end
function M.voiceSound()
 local V=D.VOICE;if not V or not V.asset or not M.voiceEnabled()then return nil end
 local snd=StaticFindObject(V.asset)
 if not valid(snd)and V.lib then load(V.lib);snd=StaticFindObject(V.asset)end
 if valid(snd)then return snd end
end
-- job 2796: the voice is an audio component OWNED by our camera actor (attached to it, not auto-destroying) - it cannot be collected while
--  the scene runs, and it dies with the camera. Every VOICE_CHECK s: not playing any more before the end -> started again at the scene
--  clock's second (the sound wave is looked up fresh each time).
local function spawnVoice(e)
 local V=D.VOICE;local gs=statics();local c;local snd=M.voiceSound()
 if not snd then return nil end
 local root;pcall(function()root=st.cam:K2_GetRootComponent()end)
 local off=math.max(0,e-(V.t0 or 0))
 if valid(root)then pcall(function()c=gs:SpawnSoundAttached(snd,root,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,V.vol or 1,1,off,nil,nil,false)end)end
 if not valid(c)then pcall(function()c=gs:SpawnSound2D(st.active.actor,snd,V.vol or 1,1,off,nil,false,false)end)end
 return valid(c)and c or nil
end
local function runVoice(e)
 local V=D.VOICE;if not st.voiceSnd or e<(V.t0 or 0)then return end
 if not st.voiceStarted then
  st.voiceStarted=true;local c=spawnVoice(e);st.voiceComp=c;st.voiceAt=e+M.VOICE_CHECK
  log('SSJ4CINE voice track '..tostring(c~=nil)..string.format(' at %.2f s',e))
 elseif e>=(st.voiceAt or 0)and e<D.LENGTH-1 then
  st.voiceAt=e+M.VOICE_CHECK
  local playing=false;if st.voiceComp then pcall(function()playing=st.voiceComp:IsPlaying()end)end
  if not playing then
   if st.voiceComp then pcall(function()st.voiceComp:Stop()end)end
   st.voiceComp=spawnVoice(e);st.voiceResumes=(st.voiceResumes or 0)+1
   log(string.format('SSJ4CINE voice track resumed at %.2f s (%s)',e,tostring(st.voiceComp~=nil)))
  end
 end
end
local function runSounds(e)
 runVoice(e)
 for i,row in ipairs(D.SOUNDS)do if not st.soundDone[i]and e>=row.t then st.soundDone[i]=true;pcall(playSound,row)end end
end
function M.auraOffAt(e)if st.sAura and st.sAura.ok and D.SCENE_AURA and not D.SCENE_AURA.dbsz then return true end -- job 2922: the scene's own aura replaces the form aura
 for _,r in ipairs(D.AURA_OFF or{})do if e>=r[1]and e<r[2]then return true end end;return false end
local function runForms(e)
 st.t.auraOff=M.auraOffAt(e) or nil
 st.t.auraPhase=D.AURA_PHASE;st.t.auraFamily=M.familyAt(e) -- job 2922: goku_dbsz_aura - calm layers, the scene's colour family
 if st.t.auraFamily~=st.famLogged then st.famLogged=st.t.auraFamily;log(string.format('SSJ4CINE aura family %s at %.2f s (%s)',tostring(st.t.auraFamily),e,st.t.auraOff and'form aura off'or'form aura on, calm layers'))end -- job 2925
 local want=M.formAt(e)
 if want~=st.t.form then
  st.t.form=want
  local ok,why=pcall(st.ctx.applyForm,st.active,want)
  log('SSJ4CINE form '..want..(ok and''or(' failed: '..tostring(why))))
  st.eye={} -- a new mesh / materials: eye instances are made again
  return true -- the caller replays the shot's montage on the new mesh at the shot position
 end
end
local function runFace(i,s)
 if st.faceShot==i then return end;st.faceShot=i
 pcall(function()require('goku_face').playScript(s.face,s.d+.2)end)
end
-- lifecycle -------------------------------------------------------------------------------------------------------------------------------
-- HUD: main.lua sets M.hudApi={hidden=fn, set=fn(bool)} (its F5 hudHidden / syncHud). The scene hides it when it was shown and puts it back
--  at every end (also pawn change / travel / error); a HUD the user had hidden before stays hidden.
local function hudHide()
 st.hudChanged=nil;local api=M.hudApi;if type(api)~='table'then return end
 local ok,h=pcall(api.hidden);if ok and h==false then local ok2=pcall(api.set,true);if ok2 then st.hudChanged=true end end
end
local function hudRestore()
 if not st.hudChanged then return end;st.hudChanged=nil
 local api=M.hudApi;if type(api)=='table'then pcall(api.set,false)end
end
-- job 2790 HOVER: in flight Goku stays where the scene started - movement stopped, flying mode, no gravity, drift put back every tick;
--  the movement state is restored as it was at every end (the player keeps flying)
local function moveComp(pawn)local m;pcall(function()m=pawn:GetPropertyValue('CharacterMovement')end);if not valid(m)then pcall(function()m=pawn.CharacterMovement end)end;return valid(m)and m or nil end
local function hover(on)
 local a=st.active;local pawn=a and a.actor;if not valid(pawn)then return end
 if on then
  local h={};pcall(function()local v=pawn:K2_GetActorLocation();h.loc={X=v.X,Y=v.Y,Z=v.Z}end)
  local m=moveComp(pawn);h.m=m
  if m then
   pcall(function()h.mode=m:GetPropertyValue('MovementMode')end);pcall(function()h.custom=m:GetPropertyValue('CustomMovementMode')end)
   pcall(function()h.grav=m:GetPropertyValue('GravityScale')end)
   pcall(function()m:StopMovementImmediately()end);pcall(function()m:SetMovementMode(5,0)end);pcall(function()m:SetPropertyValue('GravityScale',0)end)
  end
  st.hover=h;log('SSJ4CINE hover on (flight) mode='..tostring(h.mode)..' gravity='..tostring(h.grav))
 elseif st.hover then
  local h=st.hover;st.hover=nil;local m=h.m
  if m and valid(m)then
   pcall(function()m:StopMovementImmediately()end)
   if h.grav~=nil then pcall(function()m:SetPropertyValue('GravityScale',h.grav)end)end
   if h.mode~=nil then pcall(function()m:SetMovementMode(h.mode,h.custom or 0)end)end
  end
  log('SSJ4CINE hover off: movement mode '..tostring(h.mode)..' / gravity '..tostring(h.grav)..' restored')
 end
end
local function holdHover()
 local h=st.hover;if not h or not h.loc then return end
 local pawn=st.active.actor;local v;pcall(function()v=pawn:K2_GetActorLocation()end);if not v then return end
 local dx,dy,dz=v.X-h.loc.X,v.Y-h.loc.Y,v.Z-h.loc.Z
 if dx*dx+dy*dy+dz*dz>M.HOVER_TOL*M.HOVER_TOL then pcall(function()pawn:K2_SetActorLocation(h.loc,false,{},true)end);st.hoverFixes=(st.hoverFixes or 0)+1 end
 if h.m and valid(h.m)then pcall(function()h.m:StopMovementImmediately()end)end
end
M.hover=hover
-- job 2780: the form aura loop (main.lua, AYARLAR > AURA SESI) drowned the voice track in the test; while the scene runs every aura
--  sound volume asked from goku_aura_volume is multiplied by AURA_DUCK (playing loops follow within a second), restored at every end
-- job 2805 (user: after the SSJ4 reveal Goku screams a second time): the form switch's burst clip (main.lua <form>_Burst, base volume .7,
--  a recorded shout) is silent while the scene runs; the aura loop (.3) stays ducked to AURA_DUCK
function M.duckVol(f,b)if type(b)=='number'and math.abs(b-.7)<1e-6 and not D.KEEP_BURST then return 0 end;return f(b)*M.AURA_DUCK end
local function auraDuck(on)
 local ok,AV=pcall(require,'goku_aura_volume');if not ok or type(AV)~='table'then return end
 if on then if not st.avVol then st.avVol=AV.vol;local f=AV.vol;AV.vol=function(b)return M.duckVol(f,b)end end
 elseif st.avVol then AV.vol=st.avVol;st.avVol=nil end
end
M.auraDuck=auraDuck
-- job 2922 SCENE_AURA (user test of 2920: white / yellow streak FX over the whole scene, 'aura renkleri sari veya yesil vs degisim
--  gostermeliyken etrafta sadece abartili efektler var'): the streaks were the scene's NS_ExplosionAura pulses + the form aura's transform
--  layers (wave / burst). Now the scene draws ONE calm body aura of its own - the game's skeletal-mesh ki aura SpiritAura
--  (DynamicAuraVFX2, User.transformcolour / ColorAura + ScaleAura, the same system as the native charge aura) attached to Goku's mesh,
--  recoloured by D.SCENE_AURA.keys (red -> gold -> green -> cyan -> blue at the original moments, 0.4 s blends) - and the form aura is
--  off while it runs. If it cannot be spawned (3 tries), the form aura stays on in its calm (idle) layers with the scene's colour family
--  (D.AURA_PHASE / D.AURA_FAMILY, read by goku_dbsz_aura). Kept: one Niagara component on Goku's own mesh (dies with it), released at the end.
function M.auraColorAt(e,data) -- pure: (scene s[, data table]) -> colour, ScaleAura
 local A=(data or D).SCENE_AURA;if not A then return nil end
 local prev,cur
 for _,k in ipairs(A.keys)do if e>=k[1]then prev,cur=cur,k end end
 if not cur then return nil end
 local c,sc=cur[2],cur[3]or A.scale or 2;local b=A.blend or .4
 if prev and e-cur[1]<b then local u=(e-cur[1])/b;local p,ps=prev[2],prev[3]or A.scale or 2
  c={p[1]+(c[1]-p[1])*u,p[2]+(c[2]-p[2])*u,p[3]+(c[3]-p[3])*u};sc=ps+(sc-ps)*u end
 return c,sc
end
function M.familyAt(e,data)local f;for _,r in ipairs((data or D).AURA_FAMILY or{})do if e>=r[1]then f=r[2]end end;return f end
function M.sceneAuraPaint(c,col,sc)
 local k=(D.SCENE_AURA and D.SCENE_AURA.bright)or 1.5;local lc={R=col[1]*k,G=col[2]*k,B=col[3]*k,A=1}
 for _,n in ipairs({'ColorAura','transformcolour'})do
  pcall(function()c:SetVariableLinearColor(FName('User.'..n),lc)end);pcall(function()c:SetNiagaraVariableLinearColor('User.'..n,lc)end);pcall(function()c:SetVariableLinearColor(FName(n),lc)end)
 end
 pcall(function()c:SetVariableFloat(FName('ScaleAura'),sc)end);pcall(function()c:SetVariableFloat(FName('User.ScaleAura'),sc)end)
end
function M.sceneAuraRun(e)
 local A=D.SCENE_AURA;if not A or not st.active then return end
 local s=st.sAura;if not s then s={tries=0};st.sAura=s end
 if s.ok and e>=(s.checkAt or 0)then s.checkAt=e+.5 -- a new mesh component (pawn / mesh swap): the old system went with the old component
  local nm;pcall(function()nm=st.active.component:GetFullName()end);if nm~=s.compName then st.sAura={tries=0};s=st.sAura;log('SSJ4CINE scene aura: new mesh component, respawn')end
 end
 if not s.ok then
  if s.tries>=3 or e<(s.retryAt or 0)then return end
  s.tries=s.tries+1;s.retryAt=e+1
  local ok,why=pcall(function()
   local sys=load(A.path);assert(sys,'system not loaded')
   local comp=st.active.component;assert(valid(comp),'no mesh')
   local nl=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
   local c=nl:SpawnSystemAttached(sys,comp,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,false,true,0,false)
   assert(valid(c),'spawn failed')
   for _,n in ipairs({'Skeletal Mesh','User.Skeletal Mesh'})do pcall(function()nl:OverrideSystemUserVariableSkeletalMeshComponent(c,n,comp)end)end
   pcall(function()c:Activate(true)end)
   s.c=c;s.ok=true;s.col=nil;pcall(function()s.compName=comp:GetFullName()end)
  end)
  log('SSJ4CINE scene aura '..(ok and('on '..A.path)or('try '..s.tries..' failed: '..tostring(why))))
  if not ok then return end
 end
 local col,sc=M.auraColorAt(e);if not col then return end
 if not s.col or math.abs(col[1]-s.col[1])+math.abs(col[2]-s.col[2])+math.abs(col[3]-s.col[3])>.02 or math.abs(sc-(s.sc or -1))>.05 then
  s.col=col;s.sc=sc;s.paints=(s.paints or 0)+1;if valid(s.c)then M.sceneAuraPaint(s.c,col,sc)end
 end
end
function M.sceneAuraStop(touch)
 local s=st.sAura;st.sAura=nil
 if touch and s and s.c and valid(s.c)then pcall(function()s.c:Deactivate()end);pcall(function()s.c:K2_DestroyComponent(s.c)end)end
end
-- job 2922 HAIR_FLASH (user: 'sac-kas MUI gibi beyaz oldugu kisim eksik') + job 2924 HAIR_FADE (user after 2923: 'sac beyaz olunca gozler de
--  beyaz olsun ve daha smooth bir gecis olsun, hemen beyaz hemen mavi olmasin'): D.HAIR rows {t,t2,form,tags,fin,fout,on} cross-fade the
--  slots of Goku's mesh whose material name holds a tag (HIR hair, EYB brows, EYE000 / EYE001 eyes) from the current form's material to
--  the row form's material (MUI silver / SSB blue): a MID of the current form's material gets every vector / scalar parameter that differs
--  between the two material instances (read from their VectorParameterValues / ScalarParameterValues incl. parents) lerped by
--  w = smoothstep(fade in over fin, hold, fade out over fout); at w = 0 again the form's own material is put back. No form switch. A MID is
--  only written while the slot still holds it (a form switch / another module replacing it = left alone). No differing parameter -> the
--  slot swaps at w = .5 (logged). Log: 'SSJ4CINE fade <form> <tag> slot=<i> params=<n>' and 'SSJ4CINE fade <form> done'.
function M.formMat(form,tag)
 local paths=st.ctx.materials and st.ctx.materials[form];if type(paths)~='table'then return end
 for _,p in ipairs(paths)do if tostring(p):upper():find(tag,1,true)then local o=load(p);if o then return o end end end
end
function M.matParams(mi) -- {vec={name={r,g,b,a}}, sca={name=v}} of a material instance and its parents (the child value wins)
 local out={vec={},sca={}};local o=mi;local n=0
 while o and valid(o)and n<5 do n=n+1
  pcall(function()o.VectorParameterValues:ForEach(function(_,el)local v=el:get();local nm=v.ParameterInfo.Name:ToString();local c=v.ParameterValue
   if nm and nm~=''and out.vec[nm]==nil then out.vec[nm]={c.R,c.G,c.B,c.A}end end)end)
  pcall(function()o.ScalarParameterValues:ForEach(function(_,el)local v=el:get();local nm=v.ParameterInfo.Name:ToString()
   if nm and nm~=''and out.sca[nm]==nil then out.sca[nm]=v.ParameterValue end end)end)
  local p;pcall(function()p=o.Parent end);if not valid(p)or p==o then break end;o=p
 end
 return out
end
function M.fadeDiff(a,b) -- pure: parameters that differ between two param sets -> {{kind,name,from,to}}
 local list={}
 for nm,v in pairs(b.vec)do local f=a.vec[nm];if f and(math.abs(f[1]-v[1])+math.abs(f[2]-v[2])+math.abs(f[3]-v[3])+math.abs((f[4]or 1)-(v[4]or 1)))>1e-3 then list[#list+1]={'v',nm,f,v}end end
 for nm,v in pairs(b.sca)do local f=a.sca[nm];if f and math.abs(f-v)>1e-4 then list[#list+1]={'s',nm,f,v}end end
 table.sort(list,function(x,y)return x[2]<y[2]end);return list
end
function M.fadeW(r,e) -- pure: 0..1 (smoothstep in over fin, hold, out over fout)
 local u=1;local fi,fo=r.fin or 0,r.fout or 0
 if fi>0 then u=math.min(u,(e-r.t)/fi)end;if fo>0 then u=math.min(u,(r.t2-e)/fo)end
 if e<r.t or e>=r.t2 then u=0 end;u=math.max(0,math.min(1,u));return u*u*(3-2*u)
end
function M.hairSlots(tags)
 local list={};local c=st.active.component
 pcall(function()for i=0,c:GetNumMaterials()-1 do local m=c:GetMaterial(i);local n=(valid(m)and m:GetFName():ToString()or''):upper()
  for _,tag in ipairs(tags)do if n:find(tag,1,true)and(tag:find('EYE0',1,true)or not n:find('EYE0',1,true))then list[#list+1]={i=i,tag=tag}end end end end)
 if #list==0 then pcall(function()local sk=st.active.component.SkeletalMesh;local i=0 -- MIDs on the slots: the mesh asset's own slot materials
  sk.Materials:ForEach(function(_,el)local v=el:get();local n='';pcall(function()n=v.MaterialInterface:GetFName():ToString():upper()end)
   for _,tag in ipairs(tags)do if n:find(tag,1,true)then list[#list+1]={i=i,tag=tag}end end;i=i+1 end)end)end
 return list
end
function M.ditherNext(sl,w) -- pure: error-diffusion duty cycle (w=.25 -> every 4th tick the target material); true = target
 if w>=.999 then sl.acc=0;return true end;if w<=.001 then sl.acc=0;return false end
 sl.acc=(sl.acc or 0)+w;if sl.acc>=1 then sl.acc=sl.acc-1;return true end;return false
end
local function fadeOwn(sl)local n;pcall(function()n=st.active.component:GetMaterial(sl.i):GetFullName()end);return n~=nil and n==sl.midName end
local function fadeStart(r)
 local h={form=st.active.form,slots={},on=true,w=0}
 for _,sl in ipairs(M.hairSlots(r.tags))do
  local src,dst=M.formMat(h.form,sl.tag),M.formMat(r.form,sl.tag)
  if src and dst then
   local ps,pd=M.matParams(src),M.matParams(dst);sl.src,sl.dst=src,dst;sl.diff=M.fadeDiff(ps,pd)
   local function cnt(t)local k=0;for _ in pairs(t)do k=k+1 end;return k end;sl.info=string.format(' src=v%d/s%d dst=v%d/s%d',cnt(ps.vec),cnt(ps.sca),cnt(pd.vec),cnt(pd.sca))
   if #sl.diff>0 then pcall(function()local mid=st.active.component:CreateDynamicMaterialInstance(sl.i,src,FName('None'));if valid(mid)then sl.mid=mid;sl.midName=mid:GetFullName()end end)end
   local names={};for k=1,math.min(6,#sl.diff)do names[#names+1]=sl.diff[k][2]end
   log(string.format('SSJ4CINE fade %s %s slot=%d params=%d %s%s%s',r.form,sl.tag,sl.i,#sl.diff,table.concat(names,','),sl.info,sl.mid and' (parameter lerp)'or' (dither cross-fade)'))
   h.slots[#h.slots+1]=sl
  end
 end
 return h
end
local function fadeApply(h,w)
 if not st.active or st.active.form~=h.form then for _,sl in ipairs(h.slots)do sl.mid=nil end;return end -- another form's mesh: nothing of the old slots is touched
 for _,sl in ipairs(h.slots)do
  if sl.mid then
   if fadeOwn(sl)then
    for _,p in ipairs(sl.diff)do local f,t=p[3],p[4]
     if p[1]=='v'then local lc={R=f[1]+(t[1]-f[1])*w,G=f[2]+(t[2]-f[2])*w,B=f[3]+(t[3]-f[3])*w,A=(f[4]or 1)+((t[4]or 1)-(f[4]or 1))*w};pcall(function()sl.mid:SetVectorParameterValue(FName(p[2]),lc)end)
     else local v=f+(t-f)*w;pcall(function()sl.mid:SetScalarParameterValue(FName(p[2]),v)end)end
    end
   else sl.mid=nil end -- the slot was replaced (form switch / another module): our MID is left alone from now on
  else -- job 2925 DITHER (the hair / eye MIs expose no differing parameter in game: params=0): the two materials alternate with a duty cycle = w
   local want=M.ditherNext(sl,w)and sl.dst or sl.src;if sl.cur~=want then sl.cur=want;pcall(function()st.active.component:SetMaterial(sl.i,want)end)end
  end
 end
end
local function fadeEnd(h)
 h.on=false
 if st.active and st.active.form==h.form then
  for _,sl in ipairs(h.slots)do if not sl.mid or fadeOwn(sl)then local m=M.formMat(h.form,sl.tag);if m then pcall(function()st.active.component:SetMaterial(sl.i,m)end)end end;sl.mid=nil end
 end
end
function M.hairRun(e)
 st.hair=st.hair or{}
 for i,r in ipairs(D.HAIR or{})do
  local h=st.hair[i]
  if e>=r.t and e<r.t2 then
   if not h and(not r.on or st.active.form==r.on)then h=fadeStart(r);st.hair[i]=h end
   if h and h.on then
    if st.active.form~=h.form then h.on=false;for _,sl in ipairs(h.slots)do sl.mid=nil end -- form switch inside the row: those materials are gone
    else local w=M.fadeW(r,e);if math.abs(w-h.w)>.01 or(w==1 and h.w~=1)or(w>0 and w<1)then h.w=w;fadeApply(h,w)end end
   end
  elseif h and h.on and e>=r.t2 then fadeApply(h,0);fadeEnd(h);log(string.format('SSJ4CINE fade %s done %.2f-%.2f',r.form,r.t,r.t2))
  end
 end
end
function M.hairRestore()
 for _,h in pairs(st.hair or{})do if h.on then pcall(fadeApply,h,0);pcall(fadeEnd,h)end end
 st.hair={}
end
-- CLAUDE 2901 CINE_VITALS (user 26.11 00:23 'donusum sahnesi boyunca manam veya canim azalmasin'): while a scene of this engine runs (SSJ4,
--  SSB, UI -> MUI) the player's health and Ki never go below the share (value / maximum) they had when it started; a rise is kept
--  (the share follows it up). Shares, not values: the form switches of the scene rescale the maxima. Player pawn + its walking
--  PlayerReference (flight). Nothing is written at the end; the native immunity flags stay as they were.
M.VITALS={{'HealthPlayer','HealthMaximumPlayer'},{'KiMeter','KiMeterMaximum'}}
local function vnum(o,k)local v=prop(o,k);if type(v)=='number'and v==v and math.abs(v)<math.huge then return v end end
function M.vitalsBegin(active)
 st.vit={};st.vitFix=0;local seen={}
 local function add(o)if not valid(o)then return end;local n=o:GetFullName();if seen[n]then return end;seen[n]=true
  local row={o=o,r={}};for _,p in ipairs(M.VITALS)do local c,m=vnum(o,p[1]),vnum(o,p[2]);if c and m and m>0 then row.r[p[1]]=math.max(0,math.min(1,c/m))end end
  if next(row.r)then st.vit[#st.vit+1]=row end end
 add(active.actor)
 pcall(function()local ref=prop(active.actor,'PlayerReference');if valid(ref)and ref:GetWorld():GetFullName()==active.actor:GetWorld():GetFullName()then add(ref)end end)
 log('SSJ4CINE vitals hold on: '..#st.vit..' actor(s) (job 2901)')
end
function M.vitalsHold()
 for _,row in ipairs(st.vit or{})do if valid(row.o)then
  for _,p in ipairs(M.VITALS)do local want=row.r[p[1]];if want then local c,m=vnum(row.o,p[1]),vnum(row.o,p[2])
   if c and m and m>0 then local f=c/m
    if f<want-1e-9 then local ok=pcall(function()row.o:SetPropertyValue(p[1],want*m)end);if ok then st.vitFix=(st.vitFix or 0)+1 end
    elseif f>want then row.r[p[1]]=math.min(1,f)end end end end end end
end
local function cleanup(reason,applySSJ4)
 local active,t=st.active,st.t
 if not t then return end
 st.t=nil;st.endPhase=nil
 if st.vit then log('SSJ4CINE vitals hold off: '..tostring(st.vitFix or 0)..' drops undone (job 2901)')end;st.vit=nil -- CLAUDE 2901 CINE_VITALS
 local gone=reason=='pawn changed' -- job 2796: Goku's actor / mesh may already be destroyed: nothing of it is touched
 if st.back and valid(st.back.actor)then pcall(function()st.back.actor:K2_DestroyActor()end)end
 if not gone then pcall(M.hairRestore);pcall(M.sceneAuraStop,true)else st.sAura=nil;st.hair={} end -- job 2922
 if st.voiceComp then pcall(function()st.voiceComp:Stop()end)end;st.voiceComp=nil -- owned by our camera (alive until below)
 st.fx,st.actors,st.back,st.sounds,st.craters={}, {},nil,{},{}
 if st.anim and not gone then stopMontage(.2)end;st.anim=nil
 pcall(function()local m=camManager();if m then m:StopCameraFade()end end)
 hudRestore()
 auraDuck(false)
 if not gone then hover(false)else st.hover=nil end
 local lc=st.locked and st.locked.c
 lockInput(false,gone)
 if gone then -- the controller's own (new) pawn gets the view back; the old pawn is not touched
  if lc and valid(lc)then pcall(function()local p=lc:K2_GetPawn();if valid(p)then lc:SetViewTargetWithBlend(p,M.BLEND_OUT,0,0,false)end end)end
 else
  local c,pawn=controller()
  if c and valid(pawn)then pcall(function()c:SetViewTargetWithBlend(pawn,M.BLEND_OUT,0,0,false)end)end
 end
 if valid(st.cam)then pcall(function()st.cam:K2_DestroyActor()end)end
 st.cam=nil;st.comp=nil;st.aim=nil;st.camDist=nil
 if active and active.transition==t then active.transition=nil end
 t.form=t.target or M.toOf(D)
 if applySSJ4 and active and valid(active.actor)and active.form~=t.form then local ok,why=pcall(st.ctx.applyForm,active,t.form);if not ok then log('SSJ4CINE final form: '..tostring(why))end end
 pcall(function()require('goku_face').finishTransform()end)
 pcall(function()require('goku_voice').quietUntil=os.clock()+M.QUIET_AFTER end) -- job 2805: no late form-switch shout right after the scene
 pcall(function()st.ctx.immunity.release(active)end)
 pcall(st.ctx.setLock,false)
 st.done=(st.done or 0)+1;st.lastReason=reason
 log('SSJ4CINE end ('..tostring(reason)..') cuts='..tostring(st.cuts or 0)..' reasserted='..tostring(st.reasserted or 0))
 st.active=nil
end
M.cleanup=cleanup
-- main.lua restore()/stopTransform (F2 off, pawn teardown): apply=false - the appearance is being taken down, no form is applied
function M.abort(active,t,reason,apply)
 if st.t and(t==nil or t==st.t)then cleanup(reason or'abort',apply==true and active~=nil and valid(active.actor))end
end
function M.finish(reason)
 if not st.t then return end
 local E=D.END
 if reason=='end'and E and E.clip and not st.endPhase then
  local c=D.CLIPS[E.clip]or{path=E.clip,len=E.seconds}
  st.endPhase={until_=st.e+(E.seconds or 0)}
  pcall(st.ctx.applyForm,st.active,M.toOf(D));st.t.form=M.toOf(D)
  pcall(function()local inst,mon=st.ctx.playTransform(st.active,c.path);pcall(function()inst:Montage_SetPosition(mon,E.from or 0)end);st.anim={shot='END',path=c.path}end)
  log('SSJ4CINE end hook clip '..tostring(E.clip));return
 end
 cleanup(reason,true)
end
local function tick()
 local t=st.t;if not t then return end
 local a=st.active
 if not a or not valid(a.actor)or a.actor:GetFullName()~=st.pawnKey then return cleanup('pawn changed',false)end
 if a.transition~=t then return cleanup('transition replaced',true)end
 local e=clock(a.actor)-st.start;st.e=e
 pcall(M.vitalsHold) -- CLAUDE 2901 CINE_VITALS (end phase too)
 if st.endPhase then
  if e>=st.endPhase.until_ then return cleanup('end hook done',true)end
  local s=D.SHOTS[#D.SHOTS];if D.END.cam then s={t=D.LENGTH,d=math.max(.1,D.END.seconds or 1),cam=D.END.cam}end;placeCamera(s,math.min(e,s.t+s.d),false);return
 end
 if e>=D.LENGTH then return M.finish('end')end
 pcall(M.sceneAuraRun,e) -- job 2922: before runForms (the form aura is off once the scene aura runs)
 local formChanged=runForms(e)
 local i,s=M.shotAt(e);local cut=st.shot~=i
 if cut then st.shot=i;st.shotsSeen=(st.shotsSeen or 0)+1;st.order[#st.order+1]=s.id;playShotAnim(s,e);log(string.format('SSJ4CINE shot %s %.2f %s',s.id,e,s.name))
 elseif formChanged then playShotAnim(s,e)
 else keepAnim(s,e)end
 runFace(i,s)
 placeCamera(s,e,cut)
 if e>=(st.viewAt or -1)then st.viewAt=e+M.VIEW_CHECK
  local c=controller();if c and valid(st.cam)then local same=false;pcall(function()same=c:GetViewTarget():GetFullName()==st.cam:GetFullName()end);if not same then pcall(function()c:SetViewTargetWithBlend(st.cam,0,0,0,false)end)end end -- another camera took the view (game camera module): take it back
  lockInput(true)
 end
 runFades(e);pcall(runBackdrop,e);pcall(runEyes,e);runSounds(e);runFx(e);pcall(M.hairRun,e)
 if st.hover then pcall(holdHover)end
 pcall(function()st.ctx.immunity.ensure(a)end)
end
function M.tick()local ok,why=pcall(tick);if not ok then log('SSJ4CINE tick: '..tostring(why));pcall(cleanup,'error',true)end end
local function startLoop()
 if st.loop then return end;st.loop=true
 local ok,Tr=pcall(require,'goku_travel_guard')
 if ok and type(Tr)=='table'and Tr.loop then Tr.loop(M.TICK,M.tick)
  if Tr.listen then Tr.listen(function()if st.t then hudRestore();st.t=nil;st.cam=nil;st.comp=nil;st.active=nil;st.locked=nil;st.fx={};st.actors={};st.back=nil;st.sounds={};st.craters={};log('SSJ4CINE dropped on travel')end end)end
 else log('SSJ4CINE: no game-thread timer')end
end
-- ctx (main.lua): applyForm(active, form), playTransform(active, path) -> inst, montage, asset(path), setLock(bool), immunity {begin,
--  ensure, release}, materials (formMaterialPaths), log
function M.maybeStart(active,desired,ctx)
 local quick=false;pcall(function()quick=require('goku_quick_transform').enabled()end)
 local ok,why,sc=M.wants(active,desired,quick)
 if not ok then return false end
 D=sc;M.D=sc -- job 2871: this scene's table from here on (stays until the next start)
 ctx=ctx or{};st.ctx=ctx;if ctx.log then log=ctx.log end
 st.flight=(active.flightSkeleton or active.flying)and true or false;st.ground=nil;st.groundE=nil;st.groundSkipped=0;st.hover=nil;st.hoverFixes=0
 for _,k in ipairs(st.flight and D.FLIGHT.required or D.REQUIRED)do if not have(D.CLIPS[k].path)then log('SSJ4CINE off: clip '..k..' not installed -> plain transformation');return false end end
 local pawn=active.actor
 local c;pcall(function()c=pawn:GetController()end);if not valid(c)then log('SSJ4CINE off: no controller');return false end
 st.active=active
 local cam=spawnCamera(pawn);if not valid(cam)then st.active=nil;log('SSJ4CINE off: camera spawn failed -> plain transformation');return false end
 st.cam=cam;st.pawnKey=pawn:GetFullName();st.yaw=0;pcall(function()st.yaw=pawn:K2_GetActorRotation().Yaw end)
 -- job 2780: the shot table's az is in the animation clips' root frame = the mesh component's frame turned +90 (UE mannequin meshes face
 --  +Y); the actor yaw is only the fallback (S03 / S04 came out from behind instead of from the side)
 st.actorYaw=st.yaw;pcall(function()local y=active.component:K2_GetComponentRotation().Yaw;if type(y)=='number'and y==y then st.yaw=y+90 end end)
 st.sAura=nil;st.hair={};st.famLogged=nil -- job 2922 / 2925
 st.dbgDone={};st.backShown=nil;st.backTr=nil;st.azAlt=0;st.pulseN=0
 st.start=clock(pawn);st.e=0;st.shot=nil;st.camDist=nil;st.traces=0;st.hits=0;st.viewAt=nil;st.animCheck=nil;st.faceShot=nil;st.anim=nil;st.order={};st.seed=math.random()*6.28
 st.fx,st.actors,st.sounds,st.craters,st.fxDone,st.fxNext,st.fadeDone,st.soundDone,st.eye={}, {}, {}, {}, {}, {}, {}, {}, {}
 st.back=nil;st.cuts=0;st.reasserted=0;st.voiceStarted=nil;st.voiceComp=nil;st.voiceSnd=M.voiceSound();st.voiceOn=st.voiceSnd~=nil;st.lastSkip=nil;st.endPhase=nil
 local t={ssj4cine=true,form=M.fromOf(D),target=M.toOf(D),start=st.start,finish=st.start+D.LENGTH+30,keep=false,auraOff=M.auraOffAt(0)or nil}
 st.t=t;active.transition=t
 pcall(function()ctx.immunity.begin(active)end)
 pcall(M.vitalsBegin,active) -- CLAUDE 2901 CINE_VITALS
 pcall(ctx.setLock,true)
 pcall(function()c:SetViewTargetWithBlend(cam,M.BLEND_IN,0,0,false)end)
 lockInput(true)
 hudHide()
 auraDuck(true)
 if st.flight then hover(true)end
 pcall(function()local v=require('goku_voice');v.quietUntil=os.clock()+D.LENGTH+(D.END.seconds or 0)+1 end)
 startLoop()
 log(string.format('SSJ4CINE start'..(st.flight and' (flight: hover + flight clips)'or'')..': %d shots, %.1f s, no skip, HUD %s',#D.SHOTS,D.LENGTH,st.hudChanged and'hidden'or'unchanged'))
 M.tick()
 return true
end
function M.active()return st.t~=nil end
function M.setLogger(l)log=l or log end
return M
