-- Stationary knee safeguard only; moving characters use untouched native locomotion.
-- Neither character proportions, movement, attacks nor native AnimBP are replaced.
local M={};local clips={ALS={},Flight={}};local retained,current;local suspectAt,quietUntil=nil,0;local sizes={};local log=function()end
local function valid(o)return o and o:IsValid()end
local function name(o)return valid(o)and o:GetFullName()or''end
local function same(a,b)return valid(a)and valid(b)and name(a)==name(b)end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.preload(logger)
 log=logger or log;if valid(retained)then return true end
 local path='/Game/GokuBrolyBreath/Runtime/BrolyBreathLibrary';local source=StaticFindObject(path..'.BrolyBreathLibrary')
 if not valid(source)then source=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path..'.BrolyBreathLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuBrolyBreath/Runtime'),AssetName=FName('BrolyBreathLibrary'),AssetClass=FName('ObjectLibrary')})end
 assert(valid(source),'Native Broly ground library unavailable')
 retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('BrolyBreathRetained'),0x80,0,false,false,source);assert(valid(retained))
 for _,kind in ipairs({'ALS','Flight'})do for action,asset in pairs({idle='Broly_Idle_Breath'})do
  local p='/Game/GokuBrolyBreath/Animations/'..kind..'/'..asset;clips[kind][action]=StaticFindObject(p..'.'..asset);assert(valid(clips[kind][action]),'Ground animation missing '..p)
 end end
 log('BROLY_STANCE idle-only safeguard; walk/run fully native for ALS + Flight');return true
end
local function stop()
 if current and valid(current.actor)and not current.actor:IsActorBeingDestroyed()and valid(current.ai)and valid(current.montage)then pcall(function()current.ai:Montage_Stop(.12,current.montage)end)end
 current=nil;suspectAt=nil
end
M.stop=stop
local function angle(mesh,side)
 local a=mesh:GetSocketLocation(FName('thigh_'..side));local b=mesh:GetSocketLocation(FName('calf_'..side));local c=mesh:GetSocketLocation(FName('foot_'..side))
 local dot,x,y=0,0,0
 for _,k in ipairs({'X','Y','Z'})do local u,v=a[k]-b[k],c[k]-b[k];dot=dot+u*v;x=x+u*u;y=y+v*v end
 if x<1 or y<1 then return end
 return math.deg(math.acos(math.max(-1,math.min(1,dot/math.sqrt(x*y)))))
end
function M.badPosture(left,right,moving)
 if not left or not right then return false end
 if not moving then return math.min(left,right)<160 end
 return(left<150 and right<150)or(math.min(left,right)<120 and math.max(left,right)<165)
end
function M.sync(active,owner)
 local actor=active and active.actor;local mesh=active and active.component
 if not active or type(active.form)~='string'or not active.form:find('^Broly')or active.form=='BrolyBase'or active.transition or not valid(actor)or not valid(mesh)then return stop()end
 local travel=require('goku_travel_guard');if travel.blocked()or travel.cameraActive()then return stop()end
 local movement=prop(actor,'CharacterMovement');local mode=valid(movement)and prop(movement,'MovementMode')
 if type(mode)~='number'then pcall(function()mode=tonumber(mode:GetValue())end)end
 if mode~=1 and mode~=2 then return stop()end
 local velocity=actor:GetVelocity();if math.abs(velocity.Z)>20 or velocity.X*velocity.X+velocity.Y*velocity.Y>9 then return stop()end
 for _,o in ipairs({owner,actor})do if valid(o)then
  for _,field in ipairs({'bIsCrouched','Blocking','BLOCKING','Blockin','Attacking?','MeleeAttack?','ChargedDef?','ChargingKi','PowerUp?','Transformed?'})do
   if prop(o,field)==true then quietUntil=os.clock()+.4;return stop()end
  end
 end end
 local ai=mesh:GetAnimInstance();if not valid(ai)then return stop()end
 for _,field in ipairs({'IsAiming','Beam?','BeamFire','1HBeam?','Arrow?','ArrowFire','PowerUp?','MachineBlast?','Melee Strikes?'})do
  if prop(ai,field)==true then quietUntil=os.clock()+.4;return stop()end
 end
 local kind=active.flightSkeleton and'Flight'or'ALS';local key=table.concat({name(actor),name(mesh),name(prop(mesh,'SkeletalMesh')),active.form,kind},'|')
 if current and(current.key~=key or not same(current.ai,ai))then stop()end
 local other=ai:GetCurrentActiveMontage()
 if valid(other)and(not current or not same(other,current.montage))then quietUntil=os.clock()+.4;return stop()end
 local action,rate='idle',1
 if current and ai:Montage_IsPlaying(current.montage)then
  if current.action==action then
   if math.abs(current.rate-rate)>math.max(.003,rate*.02) then ai:Montage_SetPlayRate(current.montage,rate);current.rate=rate end
   return
  end
  -- Changing gait preserves the active correction; do not wait for another crouch.
 else
  current=nil
  if os.clock()<quietUntil then suspectAt=nil;return end
  local left,right=angle(mesh,'l'),angle(mesh,'r')
  if not M.badPosture(left,right,false)then suspectAt=nil;return end
 end
 local animation=clips[kind][action];if not valid(animation)then return end
 if current then stop()end
 local slot=kind=='Flight'and'DefaultSlot'or'BaseLayer'
 local montage=ai:PlaySlotAnimationAsDynamicMontage(animation,FName(slot),.18,.12,rate,100000,-1,0)
 if valid(montage)then current={key=key,actor=actor,ai=ai,mesh=mesh,montage=montage,action=action,rate=rate};suspectAt=nil;log('BROLY_STANCE corrected grounded '..action..' '..active.form..' '..kind..' idle-only')end
end
local ok,travel=pcall(require,'goku_travel_guard');if ok and travel.listen then travel.listen(function()stop();quietUntil=0 end)end
return M
