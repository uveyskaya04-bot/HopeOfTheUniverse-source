-- Claude 2026-10-22 (user request 00:36): the club-like straight smash skill shows SM_GreatHammer on the
-- pawn's native "Staff" component (ALS_BaseCharacter and BP_Player: Staff_GEN_VARIABLE, scale 1.5,
-- NoCollision - purely visual, the hit itself is not driven by the mesh). Goku now swings his Power Pole
-- (red shaft, gold ends) and every Goku Black form swings the Black ki scythe instead. Only the mesh of
-- that one component changes; the skill, its animation, timing and damage stay native.
-- Assets (/Game/GokuStaffWeapons, GokuStaffWeapons_P) are loaded once at startup (finishPreload), never
-- during gameplay; sync() is a lookup + SetStaticMesh on the game thread.
-- v2 (user 17:50): the pole belongs to STAFF ATTACK (meleetype "staff", PLAYER_STAFF_0x montages), not to the hammer
-- melee. Both skills share the native Staff component (SM_GreatHammer); now the Power Pole / Black scythe is shown only
-- while the selected melee is "staff" (kept visible during the PLAYER_STAFF montages) and the hammer comes back for
-- every other melee type.
-- v3 (user 18:27): the montages' own yellow energy staff (AnimNotify_PlayNiagaraEffect NS_Staff in PLAYER_STAFF_0x /
-- Teleport_Staff) is switched off while the staff combo runs, so only the Power Pole / scythe is seen; and the pole is
-- held at its end (shifted along the shaft by the 37 cm tail) so the back end no longer swings through the body.
-- v4 (user 21:30): the energy staff is removed at the asset (GokuNoEnergyStaff_P: empty NS_Staff); the pole is also
-- shown during the Teleport_Staff heavy finisher (montage name match is case-insensitive now).
-- v5 (user 21:53): Black scythe blade turned 180 deg around the shaft. v6 (user 21:56): Black scythe on the back.
-- v9 (user 22:21): pole / scythe centered on the back and glued to spine_03.
local M={enabled=true,NS='NS_Staff',GRIP={pole=37.5,scythe=33},FLIP_SCYTHE=true,HAMMER='/Game/Weapon_Pack/Mesh/Weapons/Weapons_Kit/SM_GreatHammer.SM_GreatHammer'}
local D='/Game/GokuStaffWeapons/'
local choices=require("goku_melee_choices")
local dual=require("goku_melee_grip")
local appearance=require("goku_melee_materials")
local Own do local ok,m=pcall(require,'goku_own_parts');Own=ok and type(m)=='table'and m or{mark=function()end,show=function(c,on)pcall(function()c:SetVisibility(on,false)end)end}end -- job 2250 BACK_WEAPONS: our components are never hidden by main.lua's native-part hider
local meshes={};local retained;local done={};local reported={}
local log=function(s)print('[GokuStaff] '..s..'\n')end
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function name(o)local ok,v=pcall(function()return o:GetFullName()end);return ok and v or''end
function M.isBroly(form)return type(form)=='string' and form:find('^Broly')~=nil end
function M.isBlack(form)return type(form)=='string' and form:find('^Black')~=nil end
-- Only the native hammer (or our own two meshes) is ever replaced.
function M.replaceable(full)return full:find('/GokuMeleeCatalog/',1,true)~=nil or full:find('SM_GreatHammer',1,true)~=nil or full:find('/GokuStaffWeapons/',1,true)~=nil end
function M.preload(logger)
 log=logger or log
 choices.preload(log)
 appearance.preload(log)
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local function load(n,class)
  local path=D..n;local o=StaticFindObject(path..'.'..n)
  if not valid(o) and valid(registry)then
   pcall(function()o=registry:GetAsset({ObjectPath=FName(path..'.'..n),PackageName=FName(path),PackagePath=FName('/Game/GokuStaffWeapons'),AssetName=FName(n),AssetClass=FName(class)})end)
  end
  return o
 end
 if not valid(retained)then
  local src=load('GokuStaffWeaponsLibrary','ObjectLibrary')
  if valid(src)then retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuStaffWeaponsRetained'),0x80,0,false,false,src)end
 end
 meshes.pole=load('SM_PowerPole','StaticMesh');meshes.scythe=load('SM_BlackScythe','StaticMesh')
 meshes.hammer=StaticFindObject(M.HAMMER)
 if not valid(meshes.hammer) and valid(registry)then
  local package,asset=M.HAMMER:match('^(.*)%.([^%.]+)$')
  pcall(function()meshes.hammer=registry:GetAsset({ObjectPath=FName(M.HAMMER),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(asset),AssetClass=FName('StaticMesh')})end)
 end
 log('STAFF Power Pole '..(valid(meshes.pole)and'ready'or'MISSING')..', Black scythe '..(valid(meshes.scythe)and'ready'or'MISSING'))
 return valid(meshes.pole) and valid(meshes.scythe)
end
local function swap(actor,want)
 local c=prop(actor,'Staff');if not valid(c)then return end
 local key=name(c);local wantName=name(want)
 if done[key]==wantName then return end
 local cur=prop(c,'StaticMesh');local curName=valid(cur)and name(cur)or''
 if curName==wantName then done[key]=wantName;return end
 if not M.replaceable(curName)then
  if not reported[key]then reported[key]=true;log('STAFF left alone (not the native hammer): '..curName)end
  done[key]=wantName;return
 end
 c:SetStaticMesh(want);done[key]=wantName
 log('STAFF '..(wantName:find('GreatHammer',1,true)and'Inferno Hammer'or wantName:find('Scythe',1,true)and'Black scythe'or'Power Pole')..' on '..name(actor))
end
local lastType
local base={}
local function rad(d)return math.rad(d or 0)end
-- local +Z of a rotator (UE FRotationMatrix Z axis)
local function zaxis(r)
 local P,Y,R=rad(r.Pitch),rad(r.Yaw),rad(r.Roll)
 local CP,SP,CY,SY,CR,SR=math.cos(P),math.sin(P),math.cos(Y),math.sin(Y),math.cos(R),math.sin(R)
 return -(CR*SP*CY+SR*SY),(CY*SR-CR*SP*SY),CR*CP
end
M.zaxis=zaxis
local function grip(c,want)
 local key=name(c)
 if not base[key]then
  local l,r,sc=prop(c,'RelativeLocation'),prop(c,'RelativeRotation'),prop(c,'RelativeScale3D')
  if not l or not r then return end
  local s0={X=1,Y=1,Z=1};pcall(function()if type(sc.X)=='number' and type(sc.Y)=='number' and type(sc.Z)=='number' then s0={X=math.abs(sc.X),Y=math.abs(sc.Y),Z=sc.Z}end end)
  base[key]={l={X=l.X,Y=l.Y,Z=l.Z},r={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},s=s0,shift=0,flip=false}
 end
 local b=base[key];local wn=name(want)
 local scythe=wn:find('BlackScythe',1,true)~=nil
 local shift=wn:find('PowerPole',1,true)and M.GRIP.pole or scythe and M.GRIP.scythe or 0
 -- v5 (user 21:53): the Black scythe blade faced the wrong way - turn it 180 deg around the shaft (local Z).
 -- Scale (-1,-1,1) is a pure rotation (determinant +1), so normals / culling stay correct.
 local flip=scythe and M.FLIP_SCYTHE
 if b.shift==shift and b.flip==flip then return end
 local x,y,z=zaxis(b.r)
 pcall(function()c:K2_SetRelativeLocation({X=b.l.X+x*shift,Y=b.l.Y+y*shift,Z=b.l.Z+z*shift},false,{},false)end)
 local k=flip and -1 or 1
 pcall(function()c:SetRelativeScale3D({X=b.s.X*k,Y=b.s.Y*k,Z=b.s.Z})end)
 b.shift,b.flip=shift,flip
end
local function staffMontage(actor)
 local mesh=prop(actor,'Mesh');if not valid(mesh)then return false end
 local ok,ai=pcall(function()return mesh:GetAnimInstance()end);if not ok or not valid(ai)then return false end
 local good,m=pcall(function()return ai:GetCurrentActiveMontage()end)
 return good and valid(m) and name(m):upper():find('STAFF',1,true)~=nil -- v4: Teleport_Staff (heavy finisher) too
end
-- the montage notify spawns NS_Staff attached to the body mesh: hide + stop it while the staff combo plays
local function killEnergyStaff(actor)
 local mesh=prop(actor,'Mesh');if not valid(mesh)then return end
 local kids={}
 pcall(function()mesh:GetChildrenComponents(true,kids)end)
 if next(kids)==nil and staffMontage(actor)then
  -- fallback: every Niagara component (only while a staff montage plays)
  local all=FindAllOf and FindAllOf('NiagaraComponent')
  if all then local owner=name(actor);for _,c in ipairs(all)do if valid(c)then local o;pcall(function()o=c:GetOwner()end);if valid(o)and name(o)==owner then kids[#kids+1]=c end end end end
 end
 for _,k in pairs(kids)do
  local c=k;pcall(function()if type(k)=='userdata' and k.get then c=k:get()end end)
  if valid(c)then
   local a;pcall(function()a=c:GetAsset()end)
   if valid(a)and name(a):find(M.NS,1,true)then
    pcall(function()if c:IsVisible()then c:SetVisibility(false,true)end end)
    pcall(function()c:Deactivate()end)
   end
  end
 end
end
local forced={}
-- v6 (user 21:56): Goku Black - while STAFF ATTACK is the selected melee, the scythe hangs on his back and only goes to
-- the hand while a staff attack montage plays. Own StaticMeshComponent on the pawn, attached to the capsule (actor root:
-- X forward, Z up) so its place does not depend on bone axes; NoCollision, purely visual. Tune with M.BACK.
-- v7 (user 22:02, screenshot): diagonal across the back - lower end at the left hip, blade end over the right shoulder
-- (positive Roll turns the shaft (+Z) towards the pawn's right, +Y). Location and rotation are set separately now.
M.BACK={X=-26,Y=0,Z=18,Pitch=0,Yaw=0,Roll=45,scale=1.5}
local backs={}
-- v8 (log 22:11: rot read back P0 Y0 R0 - the rotator-taking calls are ignored in this UE4SS build, vectors work):
-- the rotation is written as a quaternion through K2_SetRelativeTransform, falling back to writing RelativeRotation and
-- re-applying the location (which refreshes the component transform).
local function quat(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
M.quat=quat
local function qmul(a,b)
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
M.qmul=qmul
-- v12 (user 22:40): on the back the scythe blade points to Goku's right: the mesh is first turned M.BACK_SCYTHE_YAW
-- around its own shaft (blade = local +X -> +Y), then tilted by the diagonal, so the blade hangs down-right from the
-- top end. No mirror scale on the back (the in-hand flip is unchanged).
M.BACK_SCYTHE_YAW=90
local function rotOf(c)local r;pcall(function()local v=c:GetPropertyValue('RelativeRotation');r={v.Pitch,v.Yaw,v.Roll}end);return r end
local function place(c,k)
 local b=M.BACK;k=k or 1
 pcall(function()c:K2_SetRelativeTransform({Translation={X=b.X,Y=b.Y,Z=b.Z},Rotation=quat(b.Pitch,b.Yaw,b.Roll),Scale3D={X=b.scale*k,Y=b.scale*k,Z=b.scale}},false,{},false)end)
 local r=rotOf(c)
 if not r or math.abs((r[3]or 0)-b.Roll)>1 or math.abs((r[1]or 0)-b.Pitch)>1 or math.abs((r[2]or 0)-b.Yaw)>1 then
  pcall(function()c:SetPropertyValue('RelativeRotation',{Pitch=b.Pitch,Yaw=b.Yaw,Roll=b.Roll})end)
  pcall(function()c:SetRelativeScale3D({X=b.scale*k,Y=b.scale*k,Z=b.scale})end)
  pcall(function()c:K2_SetRelativeLocation({X=b.X,Y=b.Y,Z=b.Z+.01},false,{},false)end)
  pcall(function()c:K2_SetRelativeLocation({X=b.X,Y=b.Y,Z=b.Z},false,{},false)end)
 end
end
-- v9 (user 22:21, video): the middle of the pole / scythe sits on the middle of the back, and it is glued to the back
-- (follows the spine like part of the skin) instead of the capsule, so running / flying poses no longer leave it floating.
-- Layout: holder SceneComponent -> bone spine_03 of the pawn's Mesh (ALS and UE4 mannequin both have it); the weapon
-- mesh is a child of the holder with the diagonal rotation, and offset so the CENTER of the mesh bounds is the holder.
-- The holder is first placed relative to the capsule (M.BACK X/Y/Z = middle of the back) and re-attached to the bone
-- keeping its world transform only while the pawn stands still (speed < M.STILL), so the bone offset is taken from a
-- neutral pose; until then it stays on the capsule.
M.BACK.X,M.BACK.Z=-24,38;M.BONE='spine_03';M.STILL=40
local holders={}
local function qrot(q,v)
 local tx,ty,tz=2*(q.Y*v.Z-q.Z*v.Y),2*(q.Z*v.X-q.X*v.Z),2*(q.X*v.Y-q.Y*v.X)
 return {X=v.X+q.W*tx+(q.Y*tz-q.Z*ty),Y=v.Y+q.W*ty+(q.Z*tx-q.X*tz),Z=v.Z+q.W*tz+(q.X*ty-q.Y*tx)}
end
M.qrot=qrot
local centers={}
local function center(m)
 local key=name(m);if centers[key]then return centers[key]end
 local o={X=0,Y=0,Z=0}
 pcall(function()local bb=m:GetBounds();if type(bb.Origin.X)=='number'then o={X=bb.Origin.X,Y=bb.Origin.Y,Z=bb.Origin.Z}end end)
 if o.X==0 and o.Y==0 and o.Z==0 then pcall(function()local bb=m:GetPropertyValue('ExtendedBounds');if type(bb.Origin.X)=='number'then o={X=bb.Origin.X,Y=bb.Origin.Y,Z=bb.Origin.Z}end end)end
 centers[key]=o;log(string.format('STAFF %s bounds center %.1f,%.1f,%.1f',key:match('[^.]+$')or key,o.X,o.Y,o.Z));return o
end
local function speed(a)local v=0;pcall(function()local u=a:GetVelocity();v=math.sqrt(u.X*u.X+u.Y*u.Y+u.Z*u.Z)end);return v end
local function backComp(a,make)
 local key=name(a);local c=backs[key];local h=holders[key]
 if valid(c)and valid(h)then return c,h end
 backs[key]=nil;holders[key]=nil;if not make then return end
 local root=prop(a,'RootComponent');if not valid(root)then return end
 local ok,why=pcall(function()
  local I={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
  h=a:AddComponentByClass(StaticFindObject('/Script/Engine.SceneComponent'),true,I,false)
  h:K2_AttachToComponent(root,FName('None'),2,2,2,false)
  h:K2_SetRelativeLocation({X=M.BACK.X,Y=M.BACK.Y,Z=M.BACK.Z},false,{},false)
  c=a:AddComponentByClass(StaticFindObject('/Script/Engine.StaticMeshComponent'),true,I,false)
  Own.mark(c) -- job 2250
  c:K2_AttachToComponent(h,FName('None'),2,2,2,false)
  pcall(function()c:SetCollisionEnabled(0)end)
  c:SetVisibility(false,false)
 end)
 if not ok or not valid(c)or not valid(h)then if not reported.back then reported.back=true;log('STAFF back holster: '..tostring(why))end;return end
 backs[key],holders[key]=c,h
 log('STAFF back holster ready on '..key)
 return c,h
end
local glued={}
local shown,pending={},{}
-- v10 (user 22:30 video): one glue could be taken mid-turn / with the ALS spine twisted towards the camera, which left
-- the diagonal mirrored. Now every time the weapon goes back onto the back it is re-glued from the capsule reference
-- (capsule snap -> back offset -> bone keep-world, all in one tick, so nothing accumulates), but only when the pawn is
-- still AND the camera looks the way the body faces (|yaw diff| < M.FACING); otherwise the previous glue is kept.
M.FACING=60;M.FORCE_AFTER=3
local why={}
local function facing(a)
 local d=0
 local ok=pcall(function()
  local ctrl=a:GetController();local cr=ctrl:GetControlRotation();local ar=a:K2_GetActorRotation()
  d=math.abs(((cr.Yaw-ar.Yaw)+540)%360-180)
 end)
 return ok and d<M.FACING,d
end
-- Broly uses the actual Inferno Hammer. Size comes from the visible body bones,
-- not the hair/cloth bounds; costumes with a different body get their own profile.
local bodySizes=require("goku_broly_body_sizes")
local brolyProfiles={}
local function bone(c,n)
 local ok,v=pcall(function()
  if not c:DoesSocketExist(FName(n))then return end
  local p=c:GetSocketLocation(FName(n));return {X=p.X,Y=p.Y,Z=p.Z}
 end)
 return ok and v or nil
end
local function length(a,b)
 if not a or not b then return end
 return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)
end
local function torso(c)
 local a,b,d=bone(c,'spine_01'),bone(c,'spine_02'),bone(c,'spine_03')
 local x,y=length(a,b),length(b,d);if x and y and x+y>1 then return x+y end
end
local function width(c)return length(bone(c,'upperarm_l'),bone(c,'upperarm_r'))end
local function clamp(v,a,b)return math.max(a,math.min(b,v))end
local function brolyProfile(active,a)
 if not M.isBroly(active and active.form)then return end
 local visible=active.component;local native=prop(a,'Mesh')
 if not valid(visible)or not valid(native)or name(a)~=name(active.actor)then return end
 local key=table.concat({name(a),name(prop(visible,'SkeletalMesh')),name(prop(native,'SkeletalMesh')),tostring(active.form),tostring(active.brolyCostume)},'|')
 local b=brolyProfiles[key];if b then b.mesh=visible;return b end
 local meshPath=name(prop(visible,'SkeletalMesh')):match('(/Game/[^%s]+)')
 local reference=bodySizes.meshes[meshPath or'']
 local vt,nt,vw,nw=reference and reference.torso or torso(visible),bodySizes.nativeTorso,reference and reference.width or width(visible),bodySizes.nativeWidth
 if not vt or not nt or not vw or not nw or nw<1 then return end
 local tall,wide=clamp(vt/nt,.6,2.5),clamp(vw/nw,.6,2.5)
 b={key=key,mesh=visible,scale=M.BACK.scale*clamp(math.sqrt(tall*wide),.65,2.5),back=24*wide}
 brolyProfiles[key]=b
 log(string.format('STAFF Broly hammer body %s / %s torso %.3f width %.3f scale %.3f',tostring(active.form),tostring(active.brolyCostume),tall,wide,b.scale))
 return b
end
M.brolyProfile=brolyProfile
local function glue(a,h,profile)
 local key=name(a)
 if profile then
  local p=bone(profile.mesh,M.BONE);if not p then return false end
  local ok=pcall(function()
   local forward=a:GetActorForwardVector()
   h:K2_AttachToComponent(prop(a,'RootComponent'),FName('None'),2,2,2,false)
   h:K2_SetWorldLocation({X=p.X-forward.X*profile.back,Y=p.Y-forward.Y*profile.back,Z=p.Z-forward.Z*profile.back},false,{},false)
   h:K2_AttachToComponent(profile.mesh,FName(M.BONE),1,1,1,false)
  end)
  return ok
 end
 local function no(reason)local w=why[key]or{n=0,t=0};why[key]=w;local t=os.clock();if w.n<8 and t-w.t>2 then w.n=w.n+1;w.t=t;log('STAFF back holster not glued yet ('..reason..') on '..(key:match('[^.]+$')or key))end;return false end
 local v=speed(a);if v>M.STILL then return no(string.format('moving %.0f',v))end
 local good,d=facing(a)
 local since=pending[key]and type(pending[key])=='number'and os.clock()-pending[key]or 0
 if not good and since<M.FORCE_AFTER then return no(string.format('camera yaw diff %.0f',d or -1))end
 local mesh=prop(a,'Mesh');local root=prop(a,'RootComponent');if not valid(mesh)or not valid(root)then return false end
 local ok=pcall(function()
  h:K2_AttachToComponent(root,FName('None'),2,2,2,false)
  h:K2_SetRelativeLocation({X=M.BACK.X,Y=M.BACK.Y,Z=M.BACK.Z},false,{},false)
  h:K2_AttachToComponent(mesh,FName(M.BONE),1,1,1,false)
 end)
 glued[key]=(glued[key]or 0)+1
 if glued[key]<=6 then
  local info='?';pcall(function()local l,r=h:GetPropertyValue('RelativeLocation'),h:GetPropertyValue('RelativeRotation');info=string.format('loc %.1f,%.1f,%.1f rot P%.1f Y%.1f R%.1f',l.X,l.Y,l.Z,r.Pitch,r.Yaw,r.Roll)end)
  log(string.format('STAFF back holster glued to %s on %s ok=%s yawdiff=%.0f (%s)',M.BONE,key:match('[^.]+$')or key,tostring(ok),d or -1,info))
 end
 return ok
end
-- v7 (user 22:02): Goku's Power Pole gets the same back holster; the back mesh follows the form (pole / scythe)
local backMesh={}
local function backSync(a,show,want,profile)
 local c,h=backComp(a,show);if not valid(c)then return end
 local ak=name(a)
 local profileKey=profile and profile.key or 'native'
 if show and (not shown[ak]or shown[ak]~=profileKey)then pending[ak]=os.clock()end
 shown[ak]=show and profileKey or nil
 if show and pending[ak]then local ok,done=pcall(glue,a,h,profile);if ok and done then pending[ak]=nil end end
 if show and valid(want)then
  local key=name(c);local wn=name(want);local signature=wn..'|'..profileKey
  if backMesh[key]~=signature then
   local scythe=wn:find('BlackScythe',1,true)~=nil;local k=1;local b=M.BACK;local scale=profile and profile.scale or b.scale
   pcall(function()c:SetStaticMesh(want)end)
   local q=quat(b.Pitch,b.Yaw,b.Roll);if scythe then q=qmul(q,quat(0,M.BACK_SCYTHE_YAW,0))end;local o=center(want)
   -- v11 (user 22:36 'still in front of me'): center only along the shaft (local Z). The scythe bounds center is 35 cm
   -- off the shaft (towards the blade), which pushed the shaft 52 cm forward through / in front of the body.
   local off=qrot(q,{X=0,Y=0,Z=-o.Z*scale})
   pcall(function()c:K2_SetRelativeTransform({Translation=off,Rotation=q,Scale3D={X=scale*k,Y=scale*k,Z=scale}},false,{},false)end)
   backMesh[key]=signature
  end
 end
 if show then Own.show(c,true) else pcall(function()if c:IsVisible()~=show then c:SetVisibility(show,false)end end) end -- job 2250: a hidden-in-game lock cannot keep the holster invisible
 return c
end
-- Called with goku_voice.sync (~120 ms): active.form, active.actor (flight pawn), owner (ALS pawn).
function M.sync(active,owner)
 dual.begin(active)
 if not M.enabled or not valid(meshes.pole) or not valid(meshes.scythe)then return end
 if not valid(meshes.hammer)then meshes.hammer=StaticFindObject(M.HAMMER)end
 local mt=valid(owner)and prop(owner,'meleetype?')or nil
 if type(mt)~='string'then pcall(function()mt=mt:ToString()end)end
 local staff=type(mt)=='string' and mt:lower()=='staff'
 if mt~=lastType then lastType=mt;log('STAFF melee type '..tostring(mt)..(staff and' -> Power Pole'or' -> native hammer'))end
 local broly=M.isBroly(active and active.form)
 local want=staff and(broly and meshes.hammer or M.isBlack(active and active.form)and meshes.scythe or meshes.pole)or meshes.hammer
 if staff then want=choices.override('staff')or want end
 if not valid(want)then return end
 for _,a in ipairs({owner,active and active.actor})do
  if valid(a)then
   local ok,why=pcall(swap,a,want);if not ok and not reported.err then reported.err=true;log('STAFF swap: '..tostring(why))end
   local sc=prop(a,'Staff');if valid(sc)then pcall(grip,sc,want)end
   if staff then pcall(killEnergyStaff,a)end
   local c=prop(a,'Staff')
   if valid(c)then
    local key=name(c)
    if staff and staffMontage(a)then pcall(function()if not c:IsVisible()then c:SetVisibility(true,false);forced[key]=true end end)
    elseif forced[key]then forced[key]=nil;pcall(function()c:SetVisibility(false,false)end)end
   end
   local inHand=false;if staff then pcall(function()inHand=staffMontage(a)or(valid(c)and c:IsVisible()==true)end)end
   local sign=StaticFindObject('/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.GokuCostumeViltrumiteUISign')
   local dark=StaticFindObject('/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.GokuCostumeViltrumiteUI')
   local hideBack=not broly and ((valid(sign)and prop(sign,'bIsFullyLoaded')==true)or(valid(dark)and prop(dark,'bIsFullyLoaded')==true))
   local profile=brolyProfile(active,a)
   local show=staff and not inHand and not hideBack and (not broly or profile~=nil)
   local ok,back=pcall(backSync,a,show or false,want,profile)
   local body=profile and profile.mesh or(active and active.actor and name(a)==name(active.actor)and active.component)or prop(a,'Mesh')
   pcall(appearance.apply,c,'staff',false)
   if ok and back then pcall(appearance.apply,back,'staff',true)end
   dual.hand(a,c,staff and inHand,body,'staff',active)
   dual.back(a,ok and back or nil,show or false,'staff',active)
  end
 end
end
local ok,Travel=pcall(require,'goku_travel_guard')
if ok and Travel.listen then Travel.listen(function()done={};reported={};backs={};backMesh={};holders={};glued={};shown={};pending={};brolyProfiles={}end)end
return M
