-- Claude 2026-10-24 (user 12:23 "enerji sword skilini de ayni mantikla trunksun kilici ile degistir"): the SWORD melee skill
-- (meleetype "sword", PLAYER_SWORD_0x / Teleport_Attack_Sword montages) shows Future Trunks' sword (DBSZ 0080, SM_TrunksSword
-- in GokuTrunksSword_P) instead of the yellow energy sword - same idea as goku_staff_weapon (Power Pole):
--  * the pawn's native "Sword" StaticMeshComponent (SwordMesh, hidden in game, scale 0.5, on the hand) gets SM_TrunksSword and is
--    shown while a sword montage plays;
--  * the energy blade (NS_Sword: the pawn's NS_Sword component and any NS_Sword the montage notifies attach) is hidden + stopped
--    while the sword melee is selected;
--  * otherwise, while SWORD is the selected melee, the sword hangs diagonally on the back (own component, glued to spine_03 the
--    same way as the staff holster), Trunks style.
-- Skill logic, animation, timing and damage stay native. The mesh is loaded once at startup (preload), never during gameplay.
-- v2 (user 13:17 video: 'sirtindayken kilic kininda olacak ve saldirirken gozukmuyor'): on the back the sheathed sword
-- (SM_TrunksSwordSheathed: sword + DBSZ scabbard); in the hand our OWN mesh component, attached to the native Sword component
-- (same hand socket + scale), shown while a sword attack plays - the native component itself is left untouched. The energy blade
-- is also searched among every Niagara component the pawn owns. Montage names are logged while the sword melee is selected.
local M={enabled=true,NS='NS_Sword',MESH='/Game/GokuTrunksSword/SM_TrunksSword'}
local log=function(s)print('[GokuSword] '..s..'\n')end
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function name(o)local ok,v=pcall(function()return o:GetFullName()end);return ok and v or''end
local mesh,sheathed,retained,janembaRetained
local trunksMesh,trunksSheathed,janembaMesh
local reported={}
function M.preload(logger)
 log=logger or log
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local function load(n,class,folder)
  folder=folder or'/Game/GokuTrunksSword'
  local path=folder..'/'..n;local o=StaticFindObject(path..'.'..n)
  if not valid(o) and valid(registry)then
   pcall(function()o=registry:GetAsset({ObjectPath=FName(path..'.'..n),PackageName=FName(path),PackagePath=FName(folder),AssetName=FName(n),AssetClass=FName(class)})end)
  end
  return o
 end
 if not valid(retained)then
  local src=load('GokuTrunksSwordLibrary','ObjectLibrary')
  if valid(src)then retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuTrunksSwordRetained'),0x80,0,false,false,src)end
 end
 mesh=load('SM_TrunksSword','StaticMesh');sheathed=load('SM_TrunksSwordSheathed','StaticMesh')
 if not valid(sheathed)then sheathed=mesh end
 trunksMesh,trunksSheathed=mesh,sheathed
 local jlib=load('GokuJanembaSwordLibrary','ObjectLibrary','/Game/GokuJanembaSword')
 if valid(jlib)and not valid(janembaRetained)then janembaRetained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),jlib:GetOuter(),FName('GokuJanembaSwordRetained'),0x80,0,false,false,jlib)end
 janembaMesh=load('SM_JanembaSword','StaticMesh','/Game/GokuJanembaSword')
 log('SWORD Janemba '..(valid(janembaMesh)and'ready'or'MISSING'))
 log('SWORD Trunks sword '..(valid(mesh)and'ready'or'MISSING')..', sheathed '..(valid(sheathed)and sheathed~=mesh and'ready'or'MISSING'))
 return valid(mesh)
end
local choices=require("goku_melee_choices")
local dual=require("goku_melee_grip")
local appearance=require("goku_melee_materials")
local Own do local ok,m=pcall(require,'goku_own_parts');Own=ok and type(m)=='table'and m or{mark=function()end,show=function(c,on)pcall(function()c:SetVisibility(on,false)end)end}end -- job 2250 BACK_WEAPONS: our components are never hidden by main.lua's native-part hider
local lastMontage={}
local function swordMontage(actor)
 local m=prop(actor,'Mesh');if not valid(m)then return false end
 local ok,ai=pcall(function()return m:GetAnimInstance()end);if not ok or not valid(ai)then return false end
 local good,mt=pcall(function()return ai:GetCurrentActiveMontage()end)
 local n=good and valid(mt) and name(mt) or ''
 local key=name(actor)
 if n~=lastMontage[key]then lastMontage[key]=n;if n~=''then log('SWORD montage '..n)end end
 local u=n:upper()
 return u:find('SWORD',1,true)~=nil or u:find('ATTACK_COMBO',1,true)~=nil or u:find('AIR_ATTACK',1,true)~=nil
end
M.swordMontage=swordMontage
local function stopNiagara(c)
 pcall(function()if c:IsVisible()then c:SetVisibility(false,true)end end)
 pcall(function()c:Deactivate()end)
end
-- the energy blade: the pawn's own NS_Sword component + every NS_Sword attached under the body mesh by the montage notifies
local scanAt={}
local function killEnergySword(actor)
 local own=prop(actor,'NS_Sword');if valid(own)then stopNiagara(own)end
 local key=name(actor)
 if os.clock()>=(scanAt[key]or 0)then
  scanAt[key]=os.clock()+0.4
  pcall(function()
   for _,c in ipairs(FindAllOf('NiagaraComponent')or{})do
    if valid(c)then
     local o;pcall(function()o=c:GetOwner()end)
     if valid(o)and name(o)==key then local a;pcall(function()a=c:GetAsset()end);if valid(a)and name(a):find(M.NS,1,true)then stopNiagara(c)end end
    end
   end
  end)
 end
 local body=prop(actor,'Mesh');if not valid(body)then return end
 local kids={}
 pcall(function()body:GetChildrenComponents(true,kids)end)
 for _,k in pairs(kids)do
  local c=k;pcall(function()if type(k)=='userdata' and k.get then c=k:get()end end)
  if valid(c)then
   local a;pcall(function()a=c:GetAsset()end)
   if valid(a)and name(a):find(M.NS,1,true)then stopNiagara(c)end
  end
 end
end
local hands={};local handInfo={};local handProfiles={}
local bodyFit=require("goku_staff_weapon")
local function attachInfo(c)
 local p,sock='?','?';pcall(function()p=name(c:GetAttachParent())end);pcall(function()sock=c:GetAttachSocketName():ToString()end)
 return (p:match('[^.]+$')or p)..' @'..sock
end
local function quat0(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
-- v3 (log 13:24: no hand sword was ever made - prop 'Sword' gave nothing): the anchor is looked up among the pawn's components
-- (name contains 'Sword', not ours), else the body mesh hand socket.
local anchors={}
local function findAnchor(actor)
 local key=name(actor);local a=anchors[key];if valid(a)then return a,anchors[key..'#s']end
 local c=prop(actor,'Sword')
 if not valid(c)then
  pcall(function()
   -- job 1023: ipairs over the UE4SS TArray userdata never ends; ForEach (or a 64-entry bound for a plain table)
   local list=actor:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.StaticMeshComponent'))
   local function test(k)
    if valid(c)then return end
    local x=k;pcall(function()if k.get then x=k:get()end end)
    local n='';pcall(function()n=x:GetFName():ToString()end)
    if valid(x)and n:lower():find('sword',1,true)and not n:find('ClaudeSword',1,true)then c=x end
   end
   local fe;pcall(function()fe=list and list.ForEach end)
   if type(fe)=='function'then list:ForEach(function(_,k)test(k)end)elseif type(list)=='table'then for i=1,math.min(#list,64)do test(list[i])end end
  end)
 end
 local sock='None'
 if not valid(c)then c=prop(actor,'Mesh');sock='hand_r'end
 anchors[key]=c;anchors[key..'#s']=sock
 log('SWORD hand anchor '..(valid(c)and(name(c):match('[^.]+$')or'?')or'NONE')..' socket '..sock)
 return c,sock
end
local function handSword(actor,show,profile)
 local anchor,sock
 if profile then anchor=profile.mesh;sock='hand_r'else anchor,sock=findAnchor(actor)end
 if not valid(anchor)then return end
 local key=name(actor);local c=hands[key]
 if not valid(c)then
  if not show then return end
  local ok,why=pcall(function()
   local I={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
   c=actor:AddComponentByClass(StaticFindObject('/Script/Engine.StaticMeshComponent'),true,I,false)
   Own.mark(c) -- job 2250
   c:K2_AttachToComponent(anchor,FName(sock),2,2,2,false)
   -- v3.1 (user 13:39 'yerde calisiyor ama havada calismiyor'): the flight pawn (BP_Player) has no Sword component - the mesh
   -- goes straight on its hand_r socket with the native Sword component's relative transform (loc -8.5,2.5,-0.6, pitch 90, x0.5).
   if sock~='None'then c:K2_SetRelativeTransform({Translation={X=-8.483,Y=2.509,Z=-0.556},Rotation=quat0(90,0,0),Scale3D={X=.5,Y=.5,Z=.5}},false,{},false)end
   pcall(function()c:SetCollisionEnabled(0)end)
   c:SetStaticMesh(mesh)
  end)
  if not ok or not valid(c)then if not reported.hand then reported.hand=true;log('SWORD hand component: '..tostring(why))end;return end
  hands[key]=c
  if not handInfo[key]then handInfo[key]=true;local ns=prop(actor,'NS_Sword')
   log('SWORD hand sword ready; native Sword on '..attachInfo(anchor)..(valid(ns)and(', NS_Sword on '..attachInfo(ns))or''))end
 end
 local signature=name(anchor)..'|'..sock..'|'..(profile and profile.key or 'native')
 if handProfiles[key]~=signature then
  c:K2_AttachToComponent(anchor,FName(sock),2,2,2,false)
  if sock~='None'then c:K2_SetRelativeTransform({Translation={X=-8.483,Y=2.509,Z=-0.556},Rotation=quat0(90,0,0),Scale3D={X=profile and .65 or .5,Y=profile and .65 or .5,Z=profile and .65 or .5}},false,{},false)
  else c:K2_SetRelativeTransform({Translation={X=0,Y=0,Z=0},Rotation=quat0(0,0,0),Scale3D={X=1,Y=1,Z=1}},false,{},false)end
  handProfiles[key]=signature
 end
 if name(prop(c,'StaticMesh'))~=name(mesh)then c:SetStaticMesh(mesh)end
 pcall(function()c:SetHiddenInGame(not show,false)end)
 pcall(function()if c:IsVisible()~=show then c:SetVisibility(show,false)end end)
end
-- ---------------- back holster (same glue as the staff holster) ----------------
local function quat(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
-- holder on the capsule at the middle of the back; the sword mesh (blade +X, guard Z) is turned so the blade points down to the
-- left hip and the hilt sticks out over the right shoulder (Trunks), centered on the back.
M.BACK={X=-24,Y=0,Z=38,scale=0.5,Pitch=-90,Yaw=0,Roll=0,Tilt=-40,EDGE=90}   -- v3 (user 13:27): EDGE turns the blade edge to the side
M.BONE='spine_03';M.STILL=40;M.FACING=60;M.FORCE_AFTER=3
-- Claude 2026-11-23 job 2453 KNIGHT_SHIELD (user 12:22 sketch 'bu kilic sadece sol elde veya sadece sag elde kullanildiginda o kalkan da sirtta olacak'):
-- KNIGHT SWORD (Tundra statue sword, ZZ_GokuKnightSword_P) in exactly ONE hand -> the statue shield on the upper back (child of the sword back
-- holder on spine_03, top edge at the shoulder line, point at mid-back; numbers from job 2464 on Goku_ALS: shield ~65x90 cm, top 10 cm higher (user 12:44, 12:48, 12:51); UP lifts the back sword so its guard clears the shield), the back sword lies diagonally under
-- it, BETWEEN the back and the shield (user 12:41; pushed OUT cm off the back, MIRROR = hilt over the right shoulder as in the sketch). Shield stays while the sword is drawn; dual knight
-- swords / other weapons / no sword melee -> no shield. Own component (goku_own_parts), so HIDE_LOCK and the skill-socket code leave it alone.
M.KNIGHT={X=-7.3,Y=0,Z=-17.7,OUT=0.8,UP=10,MIRROR=true}
local edgeProfiles=require('goku_melee_material_data').profiles
local edged={NativeSword=true,Saber=true,DojoSword=true,Katana=true,KatanaPair=true,Trunks=true,Janemba=true,Knife=true}
function M.backEdge(full)
 local profile=edgeProfiles[(full or''):match('(/Game/[^%s]+)')]
 if profile and edged[profile.id]or(full or''):find('/GokuTrunksSword/',1,true)or(full or''):find('/GokuJanembaSword/',1,true)then return 0 end
 return M.BACK.EDGE
end
-- Claude 2026-11-22 job 2251 TRUNKS_EDGE (user 14:47 'trunksun kilicinin keskin tarafi sirta bakiyordu'): the DBSZ Trunks sword
-- (/GokuTrunksSword/, plain + sheathed = the DEFAULT sword on the back) has its blade WIDTH on mesh Z (source FBX: guard +-34 cm and
-- blade +-9 cm on Z, blade 6 cm thick on Y), unlike the catalog blades of the 2026-10-29 edge pass (width on Y) - so twist 0 turned
-- one edge into the back. 90 deg lays the flat blade / scabbard on the back (edges left / right, as in the 2026-10-24 v3 layout); the
-- sign sends the scabbard's off-axis strap pieces (bounds origin Y) towards the body instead of floating behind it.
M.TRUNKS_TWIST=90
local twistLogged={}
function M.backTwist(m)
 local full=name(m)
 if full:find('/GokuTrunksSword/',1,true)then
  local oy=0;pcall(function()local bb=m:GetBounds();if type(bb.Origin.Y)=='number'then oy=bb.Origin.Y end end)
  local t=oy>0.5 and -M.TRUNKS_TWIST or M.TRUNKS_TWIST
  if not twistLogged[full]then twistLogged[full]=true;log(string.format('SWORD back twist %d (job 2251 TRUNKS_EDGE: flat on the back, edges sideways) %s',t,full:match('[^.]+$')or full))end
  return t
 end
 return M.backEdge(full)
end

local backs,holders,shown,pending,glued={}, {}, {}, {}, {}
local function speed(a)local v=0;pcall(function()local u=a:GetVelocity();v=math.sqrt(u.X*u.X+u.Y*u.Y+u.Z*u.Z)end);return v end
local function facing(a)
 local d=0
 local ok=pcall(function()local cr=a:GetController():GetControlRotation();local ar=a:K2_GetActorRotation();d=math.abs(((cr.Yaw-ar.Yaw)+540)%360-180)end)
 return ok and d<M.FACING,d
end
local function qmul(a,b)
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
local function qrot(q,v)
 local tx,ty,tz=2*(q.Y*v.Z-q.Z*v.Y),2*(q.Z*v.X-q.X*v.Z),2*(q.X*v.Y-q.Y*v.X)
 return {X=v.X+q.W*tx+(q.Y*tz-q.Z*ty),Y=v.Y+q.W*ty+(q.Z*tx-q.X*tz),Z=v.Z+q.W*tz+(q.X*ty-q.Y*tx)}
end
local function setBackShape(c,profile,knight)
  -- blade straight down (pitch -90 turns +X to -Z), then tilted across the back (roll around the pawn's forward axis)
  local b=M.BACK;local scale=b.scale*(profile and 1.3 or 1);local q=qmul(quat(0,0,b.Tilt),qmul(quat(b.Pitch,b.Yaw,b.Roll),quat(0,0,M.backTwist(sheathed)))) -- job 2251
  local cx=60;pcall(function()local bb=sheathed:GetBounds();if type(bb.Origin.X)=='number'then cx=bb.Origin.X end end)
  local off=qrot(q,{X=cx*scale,Y=0,Z=0});off={X=-off.X,Y=-off.Y,Z=-off.Z}   -- the middle of the sword sits on the holder
  if knight then -- job 2453 KNIGHT_SHIELD: under the shield (mirrored diagonal, pushed off the back)
   if M.KNIGHT.MIRROR then q={X=-q.X,Y=q.Y,Z=-q.Z,W=q.W};off.Y=-off.Y end
   off.X=off.X-M.KNIGHT.OUT*(profile and 1.3 or 1);off.Z=off.Z+(M.KNIGHT.UP or 0)*(profile and 1.3 or 1)
  end
  c:K2_SetRelativeTransform({Translation=off,Rotation=q,Scale3D={X=scale,Y=scale,Z=scale}},false,{},false)
end
local function backComp(a,make)
 local key=name(a);local c,h=backs[key],holders[key]
 if valid(c)and valid(h)then
  if name(prop(c,'StaticMesh'))~=name(sheathed)then c:SetStaticMesh(sheathed)end
  return c,h
 end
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
  c:SetStaticMesh(sheathed)
  setBackShape(c)
  c:SetVisibility(false,false)
 end)
 if not ok or not valid(c)or not valid(h)then if not reported.back then reported.back=true;log('SWORD back holster: '..tostring(why))end;return end
 backs[key],holders[key]=c,h;log('SWORD back holster ready on '..(key:match('[^.]+$')or key))
 return c,h
end
local function glue(a,h,profile)
 local key=name(a)
 if profile then
  local ok=pcall(function()
   local p=profile.mesh:GetSocketLocation(FName(M.BONE));local forward=a:GetActorForwardVector()
   h:K2_AttachToComponent(prop(a,'RootComponent'),FName('None'),2,2,2,false)
   h:K2_SetWorldLocation({X=p.X-forward.X*profile.back,Y=p.Y-forward.Y*profile.back,Z=p.Z-forward.Z*profile.back},false,{},false)
   h:K2_AttachToComponent(profile.mesh,FName(M.BONE),1,1,1,false)
  end)
  return ok
 end
 if speed(a)>M.STILL then return false end
 local good=facing(a);local since=type(pending[key])=='number' and os.clock()-pending[key] or 0
 if not good and since<M.FORCE_AFTER then return false end
 local body=prop(a,'Mesh');local root=prop(a,'RootComponent');if not valid(body)or not valid(root)then return false end
 local ok=pcall(function()
  h:K2_AttachToComponent(root,FName('None'),2,2,2,false)
  h:K2_SetRelativeLocation({X=M.BACK.X,Y=M.BACK.Y,Z=M.BACK.Z},false,{},false)
  h:K2_AttachToComponent(body,FName(M.BONE),1,1,1,false)
 end)
 glued[key]=(glued[key]or 0)+1;if glued[key]<=3 then log('SWORD back holster glued to '..M.BONE..' ok='..tostring(ok))end
 return ok
end
local backProfiles={}
local function backSync(a,show,profile,knight)
 local c,h=backComp(a,show);if not valid(c)then return end
 local ak=name(a)
 local signature=(profile and profile.key or 'native')..'|'..name(sheathed)..(knight and'|knight'or'') -- job 2453
 if show and (not shown[ak]or shown[ak]~=signature)then pending[ak]=os.clock()end
 shown[ak]=show and signature or nil
 if show and backProfiles[ak]~=signature then setBackShape(c,profile,knight);backProfiles[ak]=signature end
 if show and pending[ak]then local ok,done=pcall(glue,a,h,profile);if ok and done then pending[ak]=nil end end
 if show then Own.show(c,true) else pcall(function()if c:IsVisible()~=show then c:SetVisibility(show,false)end end) end -- job 2250
 return c
end
-- job 2453 KNIGHT_SHIELD: the shield component (one per pawn) on the sword back holder
local shields,shieldSig={},{}
local function shieldSync(a,want,profile)
 local key=name(a);local s=shields[key]
 local sm=want and choices.shield and choices.shield()or nil
 if not valid(sm)then if valid(s)then Own.show(s,false)end;return end
 local c,h=backComp(a,true);if not valid(h)then return end
 if not valid(s)then
  local I={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
  s=a:AddComponentByClass(StaticFindObject('/Script/Engine.StaticMeshComponent'),true,I,false);if not valid(s)then return end
  Own.mark(s);pcall(function()s:SetCollisionEnabled(0)end)
  shields[key]=s;shieldSig[key]=nil;log('SWORD knight shield ready on '..(key:match('[^.]+$')or key))
 end
 local f=profile and 1.3 or 1;local sig=name(h)..'|'..f
 if shieldSig[key]~=sig then
  s:K2_AttachToComponent(h,FName('None'),2,2,2,false)
  s:K2_SetRelativeTransform({Translation={X=M.KNIGHT.X*f,Y=M.KNIGHT.Y*f,Z=M.KNIGHT.Z*f},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=f,Y=f,Z=f}},false,{},false)
  shieldSig[key]=sig
 end
 if name(prop(s,'StaticMesh'))~=name(sm)then s:SetStaticMesh(sm)end
 Own.show(s,true)
 return s
end
M.shieldSync=shieldSync
local lastType
local forced={}
-- Called with goku_voice.sync (~120 ms): active.form, active.actor (flight pawn), owner (ALS pawn).
function M.sync(active,owner)
 dual.begin(active)
 if not M.enabled or not valid(mesh)then return end
 local black=active and type(active.form)=='string'and active.form:sub(1,5)=='Black'
 local broly=active and type(active.form)=='string'and active.form:find('^Broly')~=nil
 local nextMesh=black and valid(janembaMesh)and janembaMesh or trunksMesh
 local nextBack=black and valid(janembaMesh)and janembaMesh or trunksSheathed
 local chosen=choices.override('sword');if chosen then nextMesh,nextBack=chosen,chosen end
 if name(mesh)~=name(nextMesh)then log('SWORD appearance '..name(nextMesh))end
 mesh,sheathed=nextMesh,nextBack
 local mt=valid(owner)and prop(owner,'meleetype?')or nil
 if type(mt)~='string'then pcall(function()mt=mt:ToString()end)end
 local sword=type(mt)=='string' and mt:lower():find('sword',1,true)~=nil
 if mt~=lastType then lastType=mt;log('SWORD melee type '..tostring(mt)..(sword and' -> Trunks sword'or''))end
 for _,a in ipairs({owner,active and active.actor})do
  if valid(a)then
   local profile=broly and bodyFit.brolyProfile(active,a)or nil
   local primary=not broly or profile~=nil
   local inHand=sword and primary and swordMontage(a)
   if sword then pcall(killEnergySword,a)end
   local hk=name(a)
   if sword or forced[hk]then
    local ok,why=pcall(handSword,a,inHand,profile);if not ok and not reported.hand then reported.hand=true;log('SWORD hand: '..tostring(why))end
    forced[hk]=inHand or nil
   end
   local knight=sword and primary and choices.knightOneHand~=nil and choices.knightOneHand() -- job 2453 KNIGHT_SHIELD
   local ok,back=pcall(backSync,a,sword and primary and not inHand,profile,knight)
   pcall(shieldSync,a,knight,profile)
   local body=profile and profile.mesh or(active and active.actor and name(a)==name(active.actor)and active.component)or prop(a,'Mesh')
   pcall(appearance.apply,hands[name(a)],'sword',false)
   if ok and back then pcall(appearance.apply,back,'sword',true)end
   dual.hand(a,hands[name(a)],inHand,body,'sword',active)
   dual.back(a,ok and back or nil,sword and primary and not inHand,'sword',active)
  end
 end
end
local ok,Travel=pcall(require,'goku_travel_guard')
if ok and Travel.listen then Travel.listen(function()anchors={};handProfiles={};backProfiles={};forced={};hands={};handInfo={};lastMontage={};scanAt={};reported={};backs={};holders={};shown={};pending={};glued={};shields={};shieldSig={}end)end
return M
