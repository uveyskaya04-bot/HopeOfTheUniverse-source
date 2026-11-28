-- CLAUDE 1281 SKILL_ORIGIN (user 06.11 09:15 'bazi skiller olmamasi gereken yerlerden cikiyor (basak veya kasik bolgesinden)').
-- The pawn's native Mesh is only parked at the rendered body's root (Goku-sized skeleton); on Broly / bigger heroes its
-- hand_r / head sit at the visible body's crotch or chest. GokuVisualPreview's goku_skill_origins attaches TransformBody
-- (and the parked Mesh) to the RENDERED mesh, so their attach parent is the visible body. Hands come from it; if it has
-- no hand sockets, a chest point in front is used; the pelvis/root is never used. Goku (no wardrobe body) = native Mesh.
local M={}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function name(o)local ok,v=pcall(function()return o:GetFullName()end);return ok and v or''end
local function has(c,s)local ok,v=pcall(function()return c:DoesSocketExist(FName(s))end);return ok and v==true end
local function skeletal(c)
 if not valid(c)then return false end
 local m=prop(c,'SkeletalMesh');return valid(m)
end
M.logged={}
function M.log(s)print('[GokuKameMenu] '..s..'\n')end
-- Returns the visible body component (or nil when the native mesh already is the visible body).
function M.mesh(pawn,native)
 if not valid(pawn)then return end
 native=native or prop(pawn,'Mesh')
 for _,field in ipairs({'TransformBody','Mesh'})do
  local c=prop(pawn,field)
  if valid(c)then
   local p;pcall(function()p=c:GetAttachParent()end)
   if skeletal(p)and name(p)~=name(native)and name(p)~=name(c)then
    local visible=true;pcall(function()visible=p:IsVisible()end)
    if visible then return p end
   end
  end
 end
end
-- The component and socket a hand effect should attach to.
function M.handComponent(pawn,native)
 local v=M.mesh(pawn,native)
 if v and has(v,'hand_r')then return v,'hand_r'end
 if v then
  local key=name(prop(v,'SkeletalMesh'))
  if not M.logged[key]then M.logged[key]=true;M.log('SKILL_ORIGIN visible body has no hand_r, chest fallback: '..key)end
  return v,nil
 end
 return native,'hand_r'
end
local function chest(pawn,v)
 local base;pcall(function()base=pawn:K2_GetActorLocation()end)
 local f={X=1,Y=0,Z=0};pcall(function()f=pawn:GetActorForwardVector()end)
 local z
 if v and has(v,'head')then local h;pcall(function()h=v:GetSocketLocation(FName('head'))end);if h then z=h.Z-30 end end
 if not base then return end
 return{X=base.X+f.X*35,Y=base.Y+f.Y*35,Z=z or base.Z+45}
end
-- World point of one hand (socket 'hand_l' / 'hand_r'); visible body first, then chest, then native.
function M.hand(pawn,native,socket)
 socket=socket or'hand_r'
 local v=M.mesh(pawn,native)
 if v then
  if has(v,socket)then local p;pcall(function()p=v:GetSocketLocation(FName(socket))end);if p and p.X then return p end end
  if socket=='hand_l'and has(v,'hand_r')then local p;pcall(function()p=v:GetSocketLocation(FName('hand_r'))end);if p and p.X then return p end end
  local c=chest(pawn,v);if c then return c end
 end
 local p;pcall(function()p=native:GetSocketLocation(FName(socket))end)
 if p and p.X then return p end
 return chest(pawn,nil)
end
return M
