-- Recovery guard for sub-1%-HP impacts; never edits health/damage values.
local M={owners={}};local ownerName,untilTime
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.harmless(owner,now)
 if owner and owner:IsValid()and owner:GetFullName()==ownerName then untilTime=now+.18 end
end
function M.tick(owner,hp,max,previous,meshes,now)
 if not owner or not owner:IsValid()then return end
 local name=owner:GetFullName()
 M.owner=owner;M.lastHP=hp;M.maxHP=max;M.owners={[name]=true}
 for _,mesh in ipairs(meshes or {})do pcall(function()M.owners[mesh:GetOwner():GetFullName()]=true end)end
 if name~=ownerName then ownerName=name;untilTime=nil;return end
 if type(previous)=='number'and type(hp)=='number'and type(max)=='number'and max>0 then
  local drop=previous-hp
  if drop>0 then
   if hp>0 and drop<max*.01 then untilTime=now+.18 else untilTime=nil end
  end
 end
 if not untilTime or now>untilTime then return end
 if prop(owner,'Stunned')==true then owner:SetPropertyValue('Stunned',false)end
 for _,mesh in ipairs(meshes or {})do
  pcall(function()
   local ai=mesh:GetAnimInstance();if not ai or not ai:IsValid()then return end
   local m=ai:GetCurrentActiveMontage();if not m or not m:IsValid()then return end
   local n=m:GetFullName():lower()
   if n:find('stun',1,true)or n:find('hitreact',1,true)or n:find('hit_react',1,true)or n:find('flinch',1,true)then ai:Montage_Stop(.025,m)end
  end)
 end
end
local function unwrap(v)local ok,o=pcall(function()return v:get()end);return ok and o or v end
if type(RegisterHook)=='function'then
 M.hooked=pcall(RegisterHook,'/Script/Engine.AnimInstance:Montage_Play',function(context,montage)
  pcall(function()
   local ai,m=unwrap(context),unwrap(montage)
   if not ai or not m or not M.owner or not M.owner:IsValid()then return end
   local a=ai:GetOwningActor();if not a or not M.owners[a:GetFullName()]then return end
   local n=m:GetFullName():lower()
   if not(n:find('stun',1,true)or n:find('hitreact',1,true)or n:find('hit_react',1,true)or n:find('flinch',1,true))then return end
   local hp=prop(M.owner,'HealthPlayer');local drop=type(hp)=='number'and type(M.lastHP)=='number'and M.lastHP-hp or -1
   if drop>0 and type(M.maxHP)=='number'and drop<M.maxHP*.01 then
    montage:set(nil) -- Native Montage_Play sees no montage: no first-frame hitstun.
   end
  end)
 end)
end

return M
