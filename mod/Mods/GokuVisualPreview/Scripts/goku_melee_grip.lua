-- Cosmetic left-hand and crossed-back copies only. No animation, damage, collision or input hooks.
local Appearance=require('goku_melee_materials')
local M={};local Choices=require('goku_melee_choices');local copies={};local failures={};local current
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);return ok and v or nil end
local function name(o)local ok,n=pcall(function()return o:GetFullName()end);return ok and n or''end
local function v(o)return{X=o.X,Y=o.Y,Z=o.Z}end
local function q(o)return{X=o.X,Y=o.Y,Z=o.Z,W=o.W}end
local function mul(a,b)return{X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}end
local function rotate(q,v)
 local t={X=2*(q.Y*v.Z-q.Z*v.Y),Y=2*(q.Z*v.X-q.X*v.Z),Z=2*(q.X*v.Y-q.Y*v.X)}
 return{X=v.X+q.W*t.X+q.Y*t.Z-q.Z*t.Y,Y=v.Y+q.W*t.Y+q.Z*t.X-q.X*t.Z,Z=v.Z+q.W*t.Z+q.X*t.Y-q.Y*t.X}
end
local function transform(t)return{Translation=v(t.Translation),Rotation=q(t.Rotation),Scale3D=v(t.Scale3D)}end
function M.relative(a,b)
 a,b=transform(a),transform(b);local inv={X=-b.Rotation.X,Y=-b.Rotation.Y,Z=-b.Rotation.Z,W=b.Rotation.W};local d={X=a.Translation.X-b.Translation.X,Y=a.Translation.Y-b.Translation.Y,Z=a.Translation.Z-b.Translation.Z};d=rotate(inv,d)
 return{Translation={X=d.X/b.Scale3D.X,Y=d.Y/b.Scale3D.Y,Z=d.Z/b.Scale3D.Z},Rotation=mul(inv,a.Rotation),Scale3D={X=a.Scale3D.X/b.Scale3D.X,Y=a.Scale3D.Y/b.Scale3D.Y,Z=a.Scale3D.Z/b.Scale3D.Z}}
end
function M.mirror(t)
 t=transform(t);t.Translation.Y=-t.Translation.Y;t.Rotation.X=-t.Rotation.X;t.Rotation.Z=-t.Rotation.Z;return t
end
function M.mode()return Choices.current('grip')end
function M.preload()return true end
function M.observe()end
local function visibility(c,on)
 if not valid(c)then return end
 c:SetHiddenInGame(not on,false);c:SetVisibility(on,false)
end
local function make(actor,key)
 local r=copies[key];if r and valid(r.component)then return r end
 local I={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
 local c=actor:AddComponentByClass(StaticFindObject('/Script/Engine.StaticMeshComponent'),true,I,false);assert(valid(c))
 pcall(function()require('goku_own_parts').mark(c)end) -- job 2250 BACK_WEAPONS
 c:SetCollisionEnabled(0);pcall(function()c:SetGenerateOverlapEvents(false);c:SetComponentTickEnabled(false);c:SetCastShadow(true)end);visibility(c,false)
 r={component=c};copies[key]=r;return r
end
local function enabled(actor,active,channel)
 return Choices.left(channel)~='none'and active and valid(active.actor)and name(actor)==name(active.actor)
end
local function hidden(key)local r=copies[key];if r and valid(r.component)then visibility(r.component,false)end end
local function sync(actor,source,show,body,channel,where,active)
 local key=name(actor)..'|'..channel..'|'..where
 if not(show and enabled(actor,active,channel)and valid(source))then hidden(key);return end
 local sourceMesh=prop(source,'StaticMesh');if not valid(sourceMesh)then hidden(key);return end
 local selected=Choices.left(channel);local mesh=selected=='same'and sourceMesh or Choices.byId(selected,channel);if not valid(mesh)then hidden(key);return end
 local parent,socket,t
 if where=='hand'then
  if not valid(body)or not body:DoesSocketExist(FName('hand_l'))or not body:DoesSocketExist(FName('hand_r'))then hidden(key);return end
  parent,socket=body,'hand_l'
 else parent=source:GetAttachParent();socket='None';if not valid(parent)then hidden(key);return end end
 local r=make(actor,key);local c=r.component
 local signature=name(mesh)..'|'..name(sourceMesh)..'|'..name(parent)..'|'..name(prop(body,'SkeletalMesh'))..'|'..name(source)..'|'..tostring(active.form)..'|'..tostring(active.brolyCostume)..'|'..tostring(active.costume)
 if where=='back'then
  -- The primary back mesh already owns its character-size fitting and diagonal pose.
  -- Reflect that exact relative transform to obtain the opposite diagonal of the X.
  t=Appearance.retarget(M.mirror(source:GetRelativeTransform()),sourceMesh,mesh,channel,true);t.Translation.X=t.Translation.X-2
 else
  if r.signature~=signature then
   local world=transform(source:K2_GetComponentToWorld());local hand=body:GetSocketTransform(FName('hand_r'),0)
   r.transform=Appearance.retarget(M.mirror(M.relative(world,hand)),sourceMesh,mesh,channel,false)
  end
  t=r.transform
 end
 if r.signature~=signature then
  c:SetStaticMesh(mesh);c:K2_AttachToComponent(parent,FName(socket),2,2,2,false)
  local materials=prop(source,'OverrideMaterials');if materials then pcall(function()c:SetPropertyValue('OverrideMaterials',materials)end)end
  r.signature=signature
 end
 Appearance.materials(c)
 c:K2_SetRelativeTransform(t,false,{},false);visibility(c,true)
end
local function guarded(actor,source,show,body,channel,where,active)
 local ok,e=pcall(sync,actor,source,show,body,channel,where,active);if not ok then
  local key=name(actor)..'|'..channel..'|'..where;pcall(hidden,key)
  if not failures[key]then failures[key]=true;print('[GokuDualWeapon] '..tostring(e)..'\n')end
 end
end
function M.hand(actor,source,show,body,channel,active)guarded(actor,source,show,body,channel,'hand',active)end
function M.back(actor,source,show,channel,active)guarded(actor,source,show,nil,channel,'back',active)end
function M.stop()for key in pairs(copies)do pcall(hidden,key)end end
function M.begin(active)
 local signature=name(active and active.actor)..'|'..Choices.left('staff')..'|'..Choices.left('sword');if signature~=current then M.stop();current=signature end
end
local ok,Travel=pcall(require,'goku_travel_guard');if ok and Travel.listen then Travel.listen(function()M.stop();copies={};failures={};current=nil end)end
return M
