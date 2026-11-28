-- Bind original cooked native materials, preserving UVs/shaders. Cosmetic model fit only.
local M={};local D=require('goku_melee_material_data');local loaded={};local retained;local states={};local ready=false
local swords={NativeSword=true,Saber=true,DojoSword=true,Katana=true,KatanaPair=true,Trunks=true,Janemba=true,Knife=true}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);return ok and v or nil end
local function name(o)local ok,n=pcall(function()return o:GetFullName()end);return ok and n or''end
local function meshkey(c)return name(prop(c,'StaticMesh')):match('(/Game/[^%s]+)')end
local function v(t)return{X=t.X,Y=t.Y,Z=t.Z}end
local function q(t)return{X=t.X,Y=t.Y,Z=t.Z,W=t.W}end
local function copy(t)return{Translation=v(t.Translation),Rotation=q(t.Rotation),Scale3D=v(t.Scale3D)}end
local function near(a,b)return math.abs(a.X-b.X)+math.abs(a.Y-b.Y)+math.abs(a.Z-b.Z)<.0001 end
local function nearq(a,b)return near(a,b)and math.abs(a.W-b.W)<.0001 end
local function mul(a,b)return{X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}end
local function rotate(q,v)
 local x,y,z=2*(q.Y*v.Z-q.Z*v.Y),2*(q.Z*v.X-q.X*v.Z),2*(q.X*v.Y-q.Y*v.X)
 return{X=v.X+q.W*x+q.Y*z-q.Z*y,Y=v.Y+q.W*y+q.Z*x-q.X*z,Z=v.Z+q.W*z+q.X*y-q.Y*x}
end
function M.preload(log)
 if ready then return true end
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');local keep={};local missing={}
 for path,kind in pairs(D.materials)do
  local o=StaticFindObject(path)
  if not valid(o)and valid(registry)then local package,asset=path:match('^(.*)%.([^%.]+)$');pcall(function()o=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(asset),AssetClass=FName(kind)})end)end
  if valid(o)then loaded[path]=o;keep[#keep+1]=o else missing[#missing+1]=path end
 end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary');retained=StaticConstructObject(cls,cls:GetOuter(),FName('GokuMeleeOriginalMaterials'),0x80,0,false,false,nil)
 if valid(retained)then retained:SetPropertyValue('Objects',keep)end
 ready=valid(retained)and #missing==0
 if log then log('MELEE original materials ready='..#keep..' missing='..#missing);for _,path in ipairs(missing)do log('MELEE material missing '..path)end end
 return ready
end
local function row(c)
 local key=name(c);local r=states[key];if not r then r={};states[key]=r end;return r
end
function M.materials(c)
 if not valid(c)then return end
 local profile=D.profiles[meshkey(c)];local r=row(c);local signature=profile and meshkey(c)or'native'
 if r.materialSignature==signature then return end
 if profile then
  for i,path in ipairs(profile.materials)do if not valid(loaded[path])then return end end
  for i,path in ipairs(profile.materials)do c:SetMaterial(i-1,loaded[path])end
  -- Clear surplus overrides from a previously selected multi-material weapon.
  for i=#profile.materials,(r.materialCount or 0)-1 do c:SetMaterial(i,nil)end
  r.materialCount=#profile.materials
 elseif r.materialCount then
  for i=0,r.materialCount-1 do c:SetMaterial(i,nil)end;r.materialCount=nil
 end
 r.materialSignature=signature
end
function M.apply(c,channel,back)
 if not valid(c)then return end;M.materials(c)
 local profile=D.profiles[meshkey(c)];local r=row(c);local flip=profile and channel=='staff'and swords[profile.id]or false;local scale=profile and profile.id=='Trunks'and D.trunks_scale or 1
 if not r.base and not flip and scale==1 then return end
 local now=copy(c:GetRelativeTransform());local base=copy(now)
 if r.applied then
  if nearq(now.Rotation,r.applied.Rotation)then base.Rotation=q(r.base.Rotation)end
  if near(now.Scale3D,r.applied.Scale3D)then base.Scale3D=v(r.base.Scale3D)end
  if near(now.Translation,r.applied.Translation)then base.Translation=v(r.base.Translation)end
 end
 local desired=copy(base)
 if flip then desired.Rotation=mul(base.Rotation,{X=1,Y=0,Z=0,W=0})end
 desired.Scale3D={X=base.Scale3D.X*scale,Y=base.Scale3D.Y*scale,Z=base.Scale3D.Z*scale}
 if back and profile then
  local center=channel=='staff'and{X=0,Y=0,Z=profile.center[3]}or{X=profile.center[1],Y=0,Z=0}
  local old=rotate(base.Rotation,{X=center.X*base.Scale3D.X,Y=center.Y*base.Scale3D.Y,Z=center.Z*base.Scale3D.Z})
  local new=rotate(desired.Rotation,{X=center.X*desired.Scale3D.X,Y=center.Y*desired.Scale3D.Y,Z=center.Z*desired.Scale3D.Z})
  desired.Translation={X=base.Translation.X+old.X-new.X,Y=base.Translation.Y+old.Y-new.Y,Z=base.Translation.Z+old.Z-new.Z}
 end
 if not(near(now.Translation,desired.Translation)and nearq(now.Rotation,desired.Rotation)and near(now.Scale3D,desired.Scale3D))then c:K2_SetRelativeTransform(desired,false,{},false)end
 r.base,r.applied=base,desired
end
local function meshProfile(mesh)return D.profiles[name(mesh):match('(/Game/[^%s]+)')]end
local centers={}
local function center(mesh,channel)
 local profile=meshProfile(mesh);local values=profile and profile.center
 if not values then
  local key=name(mesh);values=centers[key]
  if not values then
   local ok,b=pcall(function()return mesh:GetBounds()end);if not ok or not b then b=prop(mesh,'ExtendedBounds')end
   local origin=b and b.Origin;values=origin and{origin.X,origin.Y,origin.Z}or{0,0,0};centers[key]=values
  end
 end
 return channel=='staff'and{X=0,Y=0,Z=values[3]}or{X=values[1],Y=0,Z=0}
end
local function backEdge(mesh,profile)
 local n=name(mesh)
 return(profile and swords[profile.id]or n:find('/GokuTrunksSword/',1,true)or n:find('/GokuJanembaSword/',1,true))and 0 or 90
end
function M.retarget(t,source,target,channel,back)
 -- Input is already mirrored to the left; undo the right weapon's own fit,
 -- then apply the selected left weapon's fit using the same character/body scale.
 t=copy(t);if name(source)==name(target)then return t end
 local old,new=meshProfile(source),meshProfile(target);local oldScale=old and old.id=='Trunks'and D.trunks_scale or 1;local newScale=new and new.id=='Trunks'and D.trunks_scale or 1
 local oldCenter=back and center(source,channel);local anchor
 if oldCenter then local off=rotate(t.Rotation,{X=oldCenter.X*t.Scale3D.X,Y=oldCenter.Y*t.Scale3D.Y,Z=oldCenter.Z*t.Scale3D.Z});anchor={X=t.Translation.X+off.X,Y=t.Translation.Y+off.Y,Z=t.Translation.Z+off.Z}end
 if channel=='staff'then
  if old and swords[old.id]then t.Rotation=mul(t.Rotation,{X=1,Y=0,Z=0,W=0})end
  if new and swords[new.id]then t.Rotation=mul(t.Rotation,{X=-1,Y=0,Z=0,W=0})end
 elseif back then
  local delta=math.rad(backEdge(target,new)-backEdge(source,old))/2
  t.Rotation=mul(t.Rotation,{X=math.sin(delta),Y=0,Z=0,W=math.cos(delta)})
 end
 local ratio=newScale/oldScale;t.Scale3D={X=t.Scale3D.X*ratio,Y=t.Scale3D.Y*ratio,Z=t.Scale3D.Z*ratio}
 if anchor then
  local c=center(target,channel);local off=rotate(t.Rotation,{X=c.X*t.Scale3D.X,Y=c.Y*t.Scale3D.Y,Z=c.Z*t.Scale3D.Z})
  t.Translation={X=anchor.X-off.X,Y=anchor.Y-off.Y,Z=anchor.Z-off.Z}
 end
 return t
end
local ok,Travel=pcall(require,'goku_travel_guard');if ok and Travel.listen then Travel.listen(function()states={}end)end
return M
