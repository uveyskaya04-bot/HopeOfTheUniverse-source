-- Claude 2026-11-05 job 884 (user 14:11, idea 'Afterimage'): on every dodge (goku_cs_dodge: UI/MUI auto dodge or a perfect dodge) a frozen
-- copy of the body stays where the player was for 2 s (PoseableMesh snapshot of the body and its attached parts, same materials).
-- Enemies within 30 m that were after the player target the copy for those 2 s, then go back to the player.
-- Cooldown 1.5 s, at most 2 copies. Off: Mods/GokuKameMenu/combat_afterimage.txt = off.
local M={LIFE=2,RANGE=3000,COOLDOWN=1.5,MAX=2,PARTS=12}
local Hub,L
local images={};local lastAt=-99;local warned
function M.init(h,l)Hub,L=h,l end
local function destroy(im)
 for _,r in ipairs(im.retarget or{})do if L.valid(r.a)then pcall(function()
  local s=L.prop(r.a,'SeenActorAI');local still=not L.valid(s);if not still then pcall(function()still=s:GetFullName()==im.name end)end
  if still and L.valid(r.back)then r.a:SetPropertyValue('SeenActorAI',r.back)end end)end end
 if L.valid(im.actor)then pcall(function()im.actor:K2_DestroyActor()end)end
end
function M.reset()for _,im in ipairs(images)do pcall(destroy,im)end;images={}end
local function copyMesh(actor,src,cls,T,poseSrc) -- poseSrc: the body (bone names match; a leader-pose follower has no pose of its own)
 local sm=L.prop(src,'SkeletalMesh')or L.prop(src,'SkinnedAsset');if not L.valid(sm)then return false end
 local c;pcall(function()c=actor:AddComponentByClass(cls,false,T,false)end);if not L.valid(c)then return false end
 local okM=pcall(function()c:SetSkinnedAssetAndUpdate(sm,true)end);if not okM then okM=pcall(function()c:SetSkeletalMesh(sm,true)end)end
 if not okM then return false end
 pcall(function()c:K2_SetWorldTransform(src:K2_GetComponentToWorld(),false,{},true)end)
 pcall(function()local n=src:GetNumMaterials();for i=0,n-1 do local m=src:GetMaterial(i);if L.valid(m)then c:SetMaterial(i,m)end end end)
 local okP=pcall(function()c:CopyPoseFromSkeletalComponent(poseSrc or src)end)
 return okP
end
local function spawnImage(c)
 local mesh=L.prop(c.pawn,'Mesh');if not L.valid(mesh)then return nil end
 local cls=StaticFindObject('/Script/Engine.PoseableMeshComponent');local acls=StaticFindObject('/Script/Engine.Actor')
 if not L.valid(cls)or not L.valid(acls)then return nil,'classes'end
 local P=c.pawn:K2_GetActorLocation()
 local T={Translation=L.vec(P.X,P.Y,P.Z),Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
 local a;pcall(function()a=L.gs():BeginDeferredActorSpawnFromClass(c.pc,acls,T,1,nil);L.gs():FinishSpawningActor(a,T)end)
 if not L.valid(a)then return nil,'actor'end
 local ok=copyMesh(a,mesh,cls,T);local parts=0
 pcall(function()
  local kids=mesh:GetChildrenComponents(true);local skc=StaticFindObject('/Script/Engine.SkinnedMeshComponent')
  L.each(kids,function(k)
   if parts>=M.PARTS then return end
   local isSk=false;pcall(function()isSk=k:IsA(skc)and k:IsVisible()end)
   if isSk and copyMesh(a,k,cls,T,mesh)then parts=parts+1 end
  end)
 end)
 if not ok then pcall(function()a:K2_DestroyActor()end);return nil,'pose copy failed'end
 return a,parts
end
M.on={}
function M.on.dodge(d)
 if L.off('afterimage')then return end
 local now=os.clock();if now-lastAt<M.COOLDOWN then return end;lastAt=now
 local c=Hub.ctx;if not c then return end
 local tname;pcall(function()tname=d.target:GetFullName()end)
 while #images>=M.MAX do destroy(table.remove(images,1))end
 local a,info=spawnImage(c)
 if not a then if not warned then warned=true;L.log('AFTERIMAGE copy failed: '..tostring(info))end;return end
 local im={actor=a,untilAt=now+M.LIFE,retarget={}};pcall(function()im.name=a:GetFullName()end)
 for _,e in ipairs(L.hostiles(c.pawn,M.RANGE))do
  local s=L.prop(e.a,'SeenActorAI')
  local mine=L.valid(s)and(s:GetFullName()==c.pawn:GetFullName()or s:GetFullName()==c.owner:GetFullName())
  local isT=false;pcall(function()isT=tname~=nil and e.a:GetFullName()==tname end)
  if mine or isT then pcall(function()e.a:SetPropertyValue('SeenActorAI',a)end);im.retarget[#im.retarget+1]={a=e.a,back=L.valid(s)and s or c.owner}end
 end
 images[#images+1]=im
 L.toast('AFTERIMAGE!','.8,.9,1',1.2)
 L.log('AFTERIMAGE ('..d.source..') parts='..tostring(info)..' retargeted='..#im.retarget)
end
function M.tick(c)
 if #images==0 then return end
 local keep={}
 for _,im in ipairs(images)do if c.now>=im.untilAt or not L.valid(im.actor)then destroy(im)else keep[#keep+1]=im end end
 images=keep
end
return M
