-- Photo-only render props. Never spawn Character/AI classes or alter a real NPC.
local Catalog=require('goku_photo_npc_catalog')
do local ok,own=pcall(require,'goku_photo_own_catalog');if ok and type(own)=='table'then for i=#own,1,-1 do table.insert(Catalog,1,own[i])end end end -- OWN_CHARS (user 31.10 22:15)
-- CLAUDE FACE_FIX (jobs 3020+): catalogue characters wear our meshes WITH the DBSZ face morphs where such a copy exists (face-only copies of
-- goku_face_map / goku_face_map2 = same look, and the goku_face_fix twins), and their mouth slots get the teeth material (M_GokuMouth).
local FaceSwap={}
do
 for _,n in ipairs({'goku_face_map','goku_face_map2'})do pcall(function() -- text only (these files also run loader code that must not run twice)
  local f=io.open('Mods/GokuVisualPreview/Scripts/'..n..'.lua','r');if not f then return end;local t=f:read('*a');f:close();local sec=t:match('\n face=%{(.-)\n %},');if not sec then return end
  for o,rest in sec:gmatch('%["([^"]+)"%]=([^\n]+)')do local p=rest:match('^"([^"]+)"')
   if p then FaceSwap[o]=p else local q,sl=rest:match('^{"([^"]+)",{([%d,]+)}}');if q then local l={};for d in sl:gmatch('%d+')do l[#l+1]=tonumber(d)end;FaceSwap[o]={q,l}end end end end)end
 local okF,F=pcall(dofile,'Mods/GokuVisualPreview/Scripts/goku_face_fix.lua');if okF and type(F)=='table'and type(F.map)=='table'then for o,x in pairs(F.map)do if not FaceSwap[o]then FaceSwap[o]=x end end end
end
local M={MAX=8,presets={'ORIJINAL','BAS SOLA','BAS SAGA','EGIL','KOLLARI AC','ELLER YUKARI'}};local serial=0
local function valid(o)if not o then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end -- POSE_VALID
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);return ok and v or nil end
local function each(a,fn)
 if type(a)=='table'then for _,v in ipairs(a)do fn(v)end
 elseif a then a:ForEach(function(_,v)local ok,o=pcall(function()return v:get()end);fn(ok and o or v)end)end
end
local function quat(r)
 local p,y,z=math.rad(r.Pitch or 0)/2,math.rad(r.Yaw or 0)/2,math.rad(r.Roll or 0)/2
 local sp,cp,sy,cy,sr,cr=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(z),math.cos(z)
 return {X=cr*sp*sy-sr*cp*cy,Y=-cr*sp*cy-sr*cp*sy,Z=cr*cp*sy-sr*sp*cy,W=cr*cp*cy+sr*sp*sy}
end
local function transform(p,r,s)return {Translation={X=p.X,Y=p.Y,Z=p.Z},Rotation=quat(r),Scale3D={X=s or 1,Y=s or 1,Z=s or 1}}end
function M.search(query)
 local out={};query=(query or''):lower()
 for _,r in ipairs(Catalog)do if r.search:find(query,1,true)then out[#out+1]=r end end
 return out
end
function M.new(pc,log)
 local world=pc:GetWorld();local worldName=world:GetFullName();local groups={};local assets={}
 local mathlib=StaticFindObject('/Script/Engine.Default__KismetMathLibrary')
 local function load(path,class)
  if valid(assets[path])then return assets[path]end
  local o=StaticFindObject(path)
  if not valid(o)then local package,n=path:match('^(.*)%.([^%.]+)$');o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})end
  assert(valid(o),'Native photo asset unavailable: '..tostring(path))
  local expected=StaticFindObject('/Script/Engine.'..class);assert(valid(expected)and o:IsA(expected),'Wrong native photo asset type: '..tostring(path))
  assets[path]=o;return o
 end
 local function liveParts(row)
  for _,actor in ipairs(FindAllOf(row.id..'_C')or{})do
   if valid(actor)and not actor:GetFullName():find('Default__',1,true)and actor:GetWorld():GetFullName()==worldName and not actor:IsActorBeingDestroyed()then
    local parts={};local base=actor:GetTransform()
    each(actor:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.SkeletalMeshComponent')),function(c)
     if valid(c)and c:IsVisible()and prop(c,'bHiddenInGame')~=true and valid(prop(c,'SkeletalMesh'))then
      local mats={};for i=0,c:GetNumMaterials()-1 do mats[i+1]=c:GetMaterial(i)end
      parts[#parts+1]={mesh=prop(c,'SkeletalMesh'),materials=mats,relative=mathlib:MakeRelativeTransform(c:K2_GetComponentToWorld(),base),master=c}
     end
    end)
    if #parts>0 then return parts,base.Scale3D end
   end
  end
 end
 local function templateParts(row)
  local parts={}
  for _,p in ipairs(row.parts)do
   local materials={};for i,path in pairs(p.materials)do if path then materials[i]=load(path,'MaterialInterface')end end
   local t=transform(p.location,p.rotation,1);t.Scale3D=p.scale
   local meshPath=p.mesh;local fx=FaceSwap[p.mesh] -- CLAUDE FACE_FIX: the copy WITH face morphs (slot map = original material index per copy slot)
   if fx then local okS=pcall(function()local np,sl=fx,nil;if type(fx)=='table'then np,sl=fx[1],fx[2]end;local mesh=load(np,'SkeletalMesh')
     if sl then local m2={};for i,o in ipairs(sl)do if type(o)=='number'then m2[i]=materials[o]else m2[i]=load(o,'MaterialInterface')end end;materials=m2 end
     parts[#parts+1]={mesh=mesh,materials=materials,relative=t}end);if okS then meshPath=nil end end
   if meshPath then parts[#parts+1]={mesh=load(p.mesh,'SkeletalMesh'),materials=materials,relative=t}end
  end
  return parts
 end
 local api={groups=groups,catalog=Catalog}
 local function place(g)
  local parent=transform(g.pos,{Pitch=0,Yaw=g.yaw,Roll=0},g.scale)
  local b=g.baseScale or{X=1,Y=1,Z=1};parent.Scale3D={X=b.X*g.scale,Y=b.Y*g.scale,Z=b.Z*g.scale}
  for _,p in ipairs(g.parts)do if valid(p.actor)then p.actor:K2_SetActorTransform(mathlib:ComposeTransforms(p.relative,parent),false,{},true)end end
 end
 function api.add(id)
  assert(#groups<M.MAX,'En fazla8 fotograf karakteri')
  assert(pc:GetWorld():GetFullName()==worldName,'Photo world changed')
  local row;for _,r in ipairs(Catalog)do if r.id==id then row=r;break end end;assert(row,'Unknown native NPC')
  local pawn=pc:K2_GetPawn();assert(valid(pawn),'Photo owner unavailable')
  local raw=pawn:K2_GetActorLocation();local rot=pawn:K2_GetActorRotation();local y=math.rad(rot.Yaw)
  local g={id=id,title=row.title,pos={X=raw.X+math.cos(y)*220,Y=raw.Y+math.sin(y)*220,Z=raw.Z},yaw=rot.Yaw+180,scale=1,parts={}}
  local ok,e=pcall(function()
   local source,baseScale=liveParts(row);if not source then source=templateParts(row)end;g.baseScale=baseScale;assert(#source>0 and #source<=20,'Unsupported composite character')
   for _,p in ipairs(source)do
    local actor=world:SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),g.pos,{Pitch=0,Yaw=g.yaw,Roll=0});assert(valid(actor),'Photo prop spawn failed')
    local owned={actor=actor,relative=p.relative,master=p.master};g.parts[#g.parts+1]=owned
    actor:SetLifeSpan(15);actor:SetActorEnableCollision(false);actor:SetReplicates(false);actor:SetPropertyValue('bCanBeDamaged',false)
    local c=prop(actor,'SkeletalMeshComponent');assert(valid(c),'Photo mesh component unavailable');owned.component=c
    c:SetCollisionEnabled(0);c:SetSimulatePhysics(false);c:SetSkeletalMesh(p.mesh,true);c:SuspendClothingSimulation();c:SetTickableWhenPaused(true)
    for i,m in pairs(p.materials)do c:SetMaterial(i-1,m)end
    if not valid(p.master)then pcall(function()local mouth=StaticFindObject('/Game/GokuTeeth/M_GokuMouth.M_GokuMouth');if not valid(mouth)then return end -- CLAUDE FACE_FIX: teeth on catalogue characters
     c:GetMaterialSlotNames():ForEach(function(_,e)local nm=e:get():ToString();if nm:find('MTH',1,true)then local i=c:GetMaterialIndex(FName(nm));if type(i)=='number'and i>=0 then c:SetMaterial(i,mouth)end end end)end)end
    if valid(p.master)then c:SetMasterPoseComponent(p.master,true)end
    c:SetVisibility(true,false);c:SetHiddenInGame(false,false)
   end
   place(g)
  end)
  if not ok then for _,p in ipairs(g.parts)do if valid(p.actor)then pcall(function()p.actor:K2_DestroyActor()end)end end;error(e)end
  groups[#groups+1]=g;log('PHOTO_NPC render prop '..id..' parts='..#g.parts)
  pcall(function()local C=require('goku_photo_costumes');local n=#groups;local k=C.remembered(id,api.costumes(n));if k and k>1 then api.setCostume(n,k)end end) -- PHOTO_COSTUME_MEMORY
  return #groups
 end
 function api.move(index,x,y,z,yaw,scale)
  local g=assert(groups[index],'No selected photo character')
  for _,n in ipairs({x,y,z,yaw,scale})do assert(type(n)=='number'and n==n and math.abs(n)<1e9,'Invalid photo transform')end
  assert(scale>=.1 and scale<=5,'Scale outside photo range')
  g.pos={X=x,Y=y,Z=z};g.yaw=yaw;g.scale=scale;place(g)
 end
 function api.pose(index,path,time)
  local g=assert(groups[index]);local animation=load(path,'AnimSequence');local sk=prop(animation,'Skeleton');local applied=0
  for _,p in ipairs(g.parts)do
   local c=p.component;local mesh=prop(c,'SkeletalMesh')
   if valid(c)and valid(mesh)and valid(sk)and mesh:GetSkeleton():GetFullName()==sk:GetFullName()then
    c:SetMasterPoseComponent(nil,true);c:PlayAnimation(animation,false);c:SetPlayRate(0);c:SetPosition(math.max(0,math.min(prop(animation,'SequenceLength')or 0,time or 0)),false);applied=applied+1
   end
  end
  return applied>0
 end
 function api.preset(index,which)
  local g=assert(groups[index]);assert(M.presets[which],'Unknown photo pose');local changes=0
  for _,p in ipairs(g.parts)do
   local c=p.component
   p.presetActive=which~=1
   if which==1 then
    if valid(p.poseable)then p.poseable:SetVisibility(false,false)end
    if g.player and valid(p.master)then c:SetMasterPoseComponent(p.master,true)end
    c:SetVisibility(true,false)
   else
    if not valid(p.poseable)then
     local identity=transform({X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},1)
     p.poseable=p.actor:AddComponentByClass(StaticFindObject('/Script/Engine.PoseableMeshComponent'),true,identity,false)
     assert(valid(p.poseable),'Native pose component unavailable')
     p.poseable:K2_AttachToComponent(c,FName('None'),2,2,2,false);p.poseable:SetSkeletalMesh(prop(c,'SkeletalMesh'),true);p.poseable:SetCollisionEnabled(0);p.poseable:SetTickableWhenPaused(true);p.poseable:SetComponentTickEnabled(true);p.poseable:SetPropertyValue('VisibilityBasedAnimTickOption',0)
     for mi=0,c:GetNumMaterials()-1 do p.poseable:SetMaterial(mi,c:GetMaterial(mi))end
    end
    local pose=p.poseable;pose:CopyPoseFromSkeletalComponent(valid(p.master)and p.master or c)
    local names={};for i=0,pose:GetNumBones()-1 do local name=pose:GetBoneName(i):ToString();names[name:lower()]=name end
    local function bone(candidates,pitch,yaw,roll)
     for _,name in ipairs(candidates)do local actual=names[name];if actual then
      local old=pose:GetBoneTransformByName(FName(actual),1)
      local a,b=quat({Pitch=pitch,Yaw=yaw,Roll=roll}),old.Rotation
      local rotation={X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
      pose:SetBoneTransformByName(FName(actual),{Rotation=rotation,Translation={X=old.Translation.X,Y=old.Translation.Y,Z=old.Translation.Z},Scale3D={X=old.Scale3D.X,Y=old.Scale3D.Y,Z=old.Scale3D.Z}},1);changes=changes+1;return
     end end
    end
    if which==2 then bone({'head','head1','b_head','cc_base_head'},0,-35,0)
    elseif which==3 then bone({'head','head1','b_head','cc_base_head'},0,35,0)
    elseif which==4 then bone({'spine_01','spine1','spine','cc_base_spine01'},25,0,0)
    elseif which==5 then bone({'upperarm_l','upperarm_l1','arm_l','cc_base_l_upperarm'},0,0,-55);bone({'upperarm_r','upperarm_r1','arm_r','cc_base_r_upperarm'},0,0,55)
    elseif which==6 then bone({'upperarm_l','upperarm_l1','arm_l','cc_base_l_upperarm'},0,0,-115);bone({'upperarm_r','upperarm_r1','arm_r','cc_base_r_upperarm'},0,0,115)end
    pose:SetVisibility(true,false);c:SetVisibility(false,false)
   end
  end
  g.poseRevision=(g.poseRevision or 0)+1
  return which==1 or changes>0
 end
 -- Claude 2026-10-30 (user 21:48): PLAYER_COPY render copy of the player's visible meshes (same pose); the real ones are hidden meanwhile.
 function api.addPlayer(pawn)
  for i,g in ipairs(groups)do if g.player then return i end end
  assert(valid(pawn),'Photo owner unavailable')
  local base=pawn:GetTransform();local source={}
  each(pawn:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.SkeletalMeshComponent')),function(c)
   if valid(c)and c:IsVisible()and prop(c,'bHiddenInGame')~=true and valid(prop(c,'SkeletalMesh'))then
    local mats={};for i=0,c:GetNumMaterials()-1 do mats[i+1]=c:GetMaterial(i)end
    source[#source+1]={mesh=prop(c,'SkeletalMesh'),materials=mats,relative=mathlib:MakeRelativeTransform(c:K2_GetComponentToWorld(),base),master=c}
   end
  end)
  if #source==0 then -- PLAYER_FALLBACK
   local seen={}
   local function addc(c)if valid(c)and not seen[c:GetFullName()]and valid(prop(c,'SkeletalMesh'))then seen[c:GetFullName()]=true;local mats={};for i=0,c:GetNumMaterials()-1 do mats[i+1]=c:GetMaterial(i)end;source[#source+1]={mesh=prop(c,'SkeletalMesh'),materials=mats,relative=mathlib:MakeRelativeTransform(c:K2_GetComponentToWorld(),base),master=c}end end
   each(pawn:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.SkeletalMeshComponent')),function(c)
    if valid(c)then pcall(function()log(string.format('PHOTO_POSE part %s visible=%s hidden=%s mesh=%s',c:GetFName():ToString(),tostring(c:IsVisible()),tostring(prop(c,'bHiddenInGame')),valid(prop(c,'SkeletalMesh'))and prop(c,'SkeletalMesh'):GetFName():ToString()or'nil'))end)end
   end)
   for _,k in ipairs({'VisualMesh','Mesh'})do local c=prop(pawn,k);if valid(c)and prop(c,'bHiddenInGame')~=true then addc(c);if #source>0 then break end end end
   if #source==0 then each(pawn:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.SkeletalMeshComponent')),function(c)if prop(c,'bHiddenInGame')~=true then addc(c)end end)end
   log('PHOTO_POSE player fallback parts='..#source)
  end
  assert(#source>0 and #source<=20,'Karakterin modeli bulunamadi')
  local raw=pawn:K2_GetActorLocation();local rot=pawn:K2_GetActorRotation()
  local g={id='PLAYER',title='KARAKTERIM',player=true,pos={X=raw.X,Y=raw.Y,Z=raw.Z},yaw=rot.Yaw,scale=1,parts={},baseScale=base.Scale3D}
  local ok,e=pcall(function()
   for _,p in ipairs(source)do
    local actor=world:SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),g.pos,{Pitch=0,Yaw=g.yaw,Roll=0});assert(valid(actor),'Photo prop spawn failed')
    local owned={actor=actor,relative=p.relative,master=p.master};g.parts[#g.parts+1]=owned
    actor:SetActorEnableCollision(false);actor:SetReplicates(false);actor:SetPropertyValue('bCanBeDamaged',false)
    local c=prop(actor,'SkeletalMeshComponent');assert(valid(c),'Photo mesh component unavailable');owned.component=c
    c:SetCollisionEnabled(0);c:SetSimulatePhysics(false);c:SetSkeletalMesh(p.mesh,true);pcall(function()c:SuspendClothingSimulation()end);c:SetTickableWhenPaused(true)
    for i,m in pairs(p.materials)do c:SetMaterial(i-1,m)end
    c:SetMasterPoseComponent(p.master,true);c:SetVisibility(true,false);c:SetHiddenInGame(false,false)
   end
   place(g)
   for _,p in ipairs(g.parts)do if valid(p.master)then p.master:SetVisibility(false,false);p.hidMaster=true end end
  end)
  if not ok then for _,p in ipairs(g.parts)do if valid(p.actor)then pcall(function()p.actor:K2_DestroyActor()end)end;if p.hidMaster and valid(p.master)then pcall(function()p.master:SetVisibility(true,false)end)end end;error(e)end
  groups[#groups+1]=g;log('PHOTO_POSE player copy parts='..#g.parts);return #groups
 end
 -- skill / transformation clip frozen at a fraction (0..1) of its length; parts on another skeleton follow the posed body
 function api.posePercent(index,path,fraction)
  local g=assert(groups[index]);local candidates={path}
  if path:find('/ALS/',1,true)then candidates[#candidates+1]=path:gsub('/ALS/','/Flight/')
  elseif path:find('/Flight/',1,true)then candidates[#candidates+1]=path:gsub('/Flight/','/ALS/')end
  local matches={};local used={};local posed
  for _,candidate in ipairs(candidates)do
   local ok,animation=pcall(load,candidate,'AnimSequence')
   if ok then local sk=prop(animation,'Skeleton')
    for _,p in ipairs(g.parts)do local c=p.component;local mesh=prop(c,'SkeletalMesh')
     if not used[p]and valid(c)and valid(mesh)and(function()local ok,r=pcall(function()local ms=mesh:GetSkeleton():GetFullName();if valid(sk)then return ms==sk:GetFullName()end;return candidate:find('/ALS/',1,true)~=nil and ms:find('ALS_Mannequin_Skeleton',1,true)~=nil end);return ok and r==true end)()then
      used[p]=true;matches[#matches+1]={part=p,animation=animation,path=candidate}
     end
    end
   end
  end
  if #matches==0 then log('PHOTO_POSE no compatible ALS/Flight clip for '..g.title..' '..path);return false end
  g.poseRevision=(g.poseRevision or 0)+1
  for _,row in ipairs(matches)do
   local p=row.part;local c=p.component;local animation=row.animation;local len=prop(animation,'SequenceLength')or 0
   local t=math.max(0,math.min(len,len*(fraction or 0)))
   c:SetMasterPoseComponent(nil,true);c:SetPropertyValue('bPauseAnims',false);c:SetComponentTickEnabled(true);c:SetTickableWhenPaused(true)
   c:PlayAnimation(animation,false);c:SetPlayRate(0);c:SetPosition(t,false);c:SetPropertyValue('VisibilityBasedAnimTickOption',0)
   if valid(p.poseable)then p.poseable:SetVisibility(false,false)end;c:SetVisibility(true,false);p.presetActive=false
   if not posed then posed=c end
   log(string.format('PHOTO_POSE target=%s clip=%s t=%.2f/%.2f',g.title,row.path,t,len))
  end
  for _,p in ipairs(g.parts)do if not used[p]and valid(p.component)then
   p.presetActive=false;if valid(p.poseable)then p.poseable:SetVisibility(false,false)end
   pcall(function()p.component:SetMasterPoseComponent(posed,true)end);p.component:SetVisibility(true,false)
  end end
  return true
 end
 -- PHOTO_COSTUMES (user 01.11 00:48): own characters can change costume (mesh + materials of the render copy).
 function api.costumes(index)
  local g=groups[index];if not g or g.player then return{}end
  if not g.costumeList then local ok,C=pcall(require,'goku_photo_costumes');g.costumeList=ok and C.list(g.id)or{}end
  return g.costumeList
 end
 function api.setCostume(index,k)
  local g=assert(groups[index],'No selected photo character');local e=assert(api.costumes(index)[k],'Kostum yok')
  local mesh=load(e.mesh,'SkeletalMesh');local mats={};for i,m in ipairs(e.materials)do mats[i]=load(m,'MaterialInterface')end
  for _,p in ipairs(g.parts)do
   for _,c in ipairs({p.component,p.poseable})do
    if valid(c)then c:SetSkeletalMesh(mesh,true);for i,m in ipairs(mats)do c:SetMaterial(i-1,m)end end
   end
  end
  g.costumeIndex=k;g.poseRevision=(g.poseRevision or 0)+1;log('PHOTO_COSTUME '..g.title..' -> '..e.title);return true
 end
 function api.remove(index)
  local g=table.remove(groups,index);if not g then return end
  if g.player then for _,p in ipairs(g.parts)do if p.hidMaster and valid(p.master)then pcall(function()p.master:SetVisibility(true,false)end)end end end
  for _,p in ipairs(g.parts)do if valid(p.actor)then pcall(function()p.actor:K2_DestroyActor()end)end end
 end
 function api.close(travel)
  if not travel and valid(pc)and pc:GetWorld():GetFullName()==worldName then for i=#groups,1,-1 do api.remove(i)end end
  groups={};api.groups=groups;assets={};world=nil;pc=nil
 end
 return api
end
return M
