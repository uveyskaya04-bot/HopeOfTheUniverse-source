-- Claude 2026-10-24 (user 13:48 "oyunda hoverboard ucma skilli var onu flying nimbus ile degistir ... ne zaman hoverboarda
-- binsem oyun takindigim skinlere gecip var olan modeli hice sayiyor"):
-- The hoverboard (BP_Hoverboard_C) is its own pawn with its OWN rider: costume parts BodyMesh / Arms / Hands / Head / Hair / Beard /
-- LowerBody (the equipped native skin) following the hidden 'SkeletalMesh' component that runs HoverBoard_AnimBP. The Goku look
-- lives on your walking pawn, so the board showed the native skin.
--  * Rider: a Goku SkeletalMeshComponent (the mesh + materials currently on your walking pawn, i.e. the active form) is added on the
--    board, following the board's animated rider pose (master pose), and the native costume parts are hidden.
--  * Board: the hoverboard mesh is replaced by the Flying Nimbus (SM_FlyingNimbus, GokuNimbus_P); the sci-fi thruster effects
--    are hidden. Board physics / controls stay native.
local M={enabled=true,NIMBUS='/Game/GokuNimbus/SM_FlyingNimbus',NIMBUS_SCALE={X=1,Y=1,Z=1},NIMBUS_Z=-10}
local log=function(s)print('[GokuBoard] '..s..'\n')end
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function name(o)local ok,v=pcall(function()return o:GetFullName()end);return ok and v or''end
local nimbus,retained
function M.preload(logger)
 log=logger or log
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local function load(n,class)
  local path='/Game/GokuNimbus/'..n;local o=StaticFindObject(path..'.'..n)
  if not valid(o) and valid(registry)then
   pcall(function()o=registry:GetAsset({ObjectPath=FName(path..'.'..n),PackageName=FName(path),PackagePath=FName('/Game/GokuNimbus'),AssetName=FName(n),AssetClass=FName(class)})end)
  end
  return o
 end
 if not valid(retained)then
  local src=load('GokuNimbusLibrary','ObjectLibrary')
  if valid(src)then retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuNimbusRetained'),0x80,0,false,false,src)end
 end
 nimbus=load('SM_FlyingNimbus','StaticMesh')
 log('BOARD Flying Nimbus '..(valid(nimbus)and'ready'or'MISSING'))
 return valid(nimbus)
end
local COSTUME={'BodyMesh','Arms','Hands','Head','Hair','Beard','LowerBody'}
local FX={'ParticleSystem','ParticleSystem1','Boost','Niagara'}
local boards={}   -- per board: {goku=comp, srcMesh=name, nimbusDone=bool}
-- the Goku body to copy: your walking pawn's mesh (the Goku look stays on it while it is parked during the ride)
local function gokuSource()
 local best
 for _,a in ipairs(FindAllOf('MannequinCharacter_C')or{})do
  if valid(a)and not name(a):find('Default__',1,true)then
   local m=prop(a,'Mesh');local sk=valid(m)and prop(m,'SkeletalMesh')
   if valid(sk)then local n=name(sk);if n:find('Goku',1,true)then return m,sk end;best=best or m end
  end
 end
 return nil,nil
end
local function hide(c)pcall(function()if c:IsVisible()then c:SetVisibility(false,false)end end)end
local function syncRider(b,st)
 local leader=prop(b,'SkeletalMesh');if not valid(leader)then return end
 local src,sk=gokuSource();if not valid(sk)then if not st.noSrc then st.noSrc=true;log('BOARD no Goku body found on the walking pawn')end;return end
 local body=prop(b,'BodyMesh')
 if not valid(st.goku)then
  local ok,why=pcall(function()
   local I={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
   local c=b:AddComponentByClass(StaticFindObject('/Script/Engine.SkeletalMeshComponent'),true,I,false)
   -- same place / scale as the native costume parts (they all share BodyMesh's relative transform under the leader's parent)
   local parent=valid(body)and body or leader
   c:K2_AttachToComponent(parent,FName('None'),2,2,2,false)
   pcall(function()c:SetCollisionEnabled(0)end)
   st.goku=c
  end)
  if not ok or not valid(st.goku)then if not st.err then st.err=true;log('BOARD rider component: '..tostring(why))end;return end
  log('BOARD Goku rider added on '..(name(b):match('[^.]+$')or'?'))
 end
 local c=st.goku;local sn=name(sk)
 if st.srcMesh~=sn then
  pcall(function()c:SetSkeletalMesh(sk,true)end)
  pcall(function()local n=src:GetNumMaterials();for i=0,n-1 do local mi=src:GetMaterial(i);if valid(mi)then c:SetMaterial(i,mi)end end end)
  local okp=pcall(function()c:SetMasterPoseComponent(leader,true)end)
  if not okp then pcall(function()c:SetLeaderPoseComponent(leader,true)end)end
  st.srcMesh=sn;log('BOARD rider mesh '..(sn:match('[^.]+$')or sn))
 end
 pcall(function()if not c:IsVisible()then c:SetVisibility(true,false)end end)
 for _,k in ipairs(COSTUME)do local p=prop(b,k);if valid(p)then hide(p)end end
end
-- the native board mesh may carry the rider parts as children (its scale is non-uniform): it is only hidden (no propagation)
-- and the Nimbus is an own component on the board's root at the board's place.
local function syncNimbus(b,st)
 if not valid(nimbus)then return end
 local board=prop(b,'StaticMesh')
 if valid(board)then hide(board)end
 if not valid(st.nimbus)then
  local ok,why=pcall(function()
   local root=prop(b,'RootComponent')
   local I={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
   local c=b:AddComponentByClass(StaticFindObject('/Script/Engine.StaticMeshComponent'),true,I,false)
   c:K2_AttachToComponent(root,FName('None'),2,2,2,false)
   pcall(function()c:SetCollisionEnabled(0)end)
   c:SetStaticMesh(nimbus)
   local z=M.NIMBUS_Z;pcall(function()if valid(board)then z=board:GetPropertyValue('RelativeLocation').Z+M.NIMBUS_Z end end)
   c:K2_SetRelativeTransform({Translation={X=0,Y=0,Z=z},Rotation={X=0,Y=0,Z=0,W=1},Scale3D=M.NIMBUS_SCALE},false,{},false)
   st.nimbus=c
  end)
  log('BOARD Flying Nimbus on the board '..(ok and 'ok' or tostring(why)))
 end
 for _,k in ipairs(FX)do local p=prop(b,k);if valid(p)then hide(p);pcall(function()p:Deactivate()end)end end
end
function M.tick()
 if not M.enabled then return end
 local pc;pcall(function()pc=FindFirstOf('PlayerController')end);if not valid(pc)then return end
 local pawn=pc.Pawn;if not valid(pawn)then return end
 local pn=name(pawn)
 if not pn:find('BP_Hoverboard_C',1,true)then return end
 local st=boards[pn];if not st then st={};boards[pn]=st end
 pcall(syncNimbus,pawn,st)
 local ok,why=pcall(syncRider,pawn,st);if not ok and not st.err2 then st.err2=true;log('BOARD rider: '..tostring(why))end
end
local ok,Travel=pcall(require,'goku_travel_guard')
if ok and Travel.listen then Travel.listen(function()boards={}end)end
if ok and Travel.loop then Travel.loop(150,function()local o,w=pcall(M.tick);if not o then log('BOARD tick '..tostring(w))end end)
elseif type(LoopInGameThreadWithDelay)=='function'then LoopInGameThreadWithDelay(150,function()pcall(M.tick)end)end
return M
