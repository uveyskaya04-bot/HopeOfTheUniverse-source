-- Claude 2026-11-01 (user 17:17 'kilitli hedefe kameramiz da kilitleniyor ya onun olmamasi icin bir secenek getir'): LOCK_CAMERA.
-- The native lock-on keeps the target (LockONActor, damage, Ikari match, companions) but its loop also turns the camera with
-- Controller:SetControlRotation toward the target. With KILIT KAMERASI: SERBEST those writes on the player's controller are replaced
-- by the current rotation while a target is locked, so the mouse / stick keeps the camera. Saved in Mods/GokuKameMenu/lock_camera.txt.
local M={FILE='Mods/GokuKameMenu/lock_camera.txt',free=false,hits=0}
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
do local ok,f=pcall(io.open,M.FILE,'r');if ok and f then M.free=(f:read('*l')or''):match('^%s*free')~=nil;f:close()end end
function M.label()return M.free and'KILIT KAMERASI: SERBEST'or'KILIT KAMERASI: HEDEFE'end
function M.toggle()
 M.free=not M.free
 local ok,f=pcall(io.open,M.FILE,'w');if ok and f then f:write(M.free and'free'or'follow');f:close()end
 return M.free
end
local function locked(pawn)
 if not valid(pawn)then return false end
 if valid(prop(pawn,'LockONActor'))or prop(pawn,'TargetLocked')==true then return true end
 local ref=prop(pawn,'PlayerReference')
 return valid(ref)and(valid(prop(ref,'LockONActor'))or prop(ref,'TargetLocked')==true)
end
local installed=false
function M.install(log)
 if installed or type(RegisterHook)~='function'then return end;installed=true
 local ok,err=pcall(RegisterHook,'/Script/Engine.Controller:SetControlRotation',function(context,...)
  if not M.free then return end
  local pc=context and context:get();if not valid(pc)then return end
  local ok2,isPlayer=pcall(function()return pc:IsPlayerController()end);if not ok2 or not isPlayer then return end
  if not locked(pc:K2_GetPawn())then return end
  local cur=pc:GetControlRotation()
  for i=1,select('#',...)do
   local p=select(i,...)
   local okv,v=pcall(function()return p:get()end)
   if okv and type(v)=='table'or okv and type(v)=='userdata'then
    local isRot=pcall(function()return v.Pitch+v.Yaw+v.Roll end)
    if isRot and p.set then p:set({Pitch=cur.Pitch,Yaw=cur.Yaw,Roll=cur.Roll});M.hits=M.hits+1;if M.hits==1 then log('LOCK_CAMERA serbest: hedef kamerasi engellendi')end;return end
   end
  end
 end)
 log('LOCK_CAMERA hook ready='..tostring(ok)..(ok and''or(' '..tostring(err)))..' mode='..(M.free and'free'or'follow'))
end
return M
