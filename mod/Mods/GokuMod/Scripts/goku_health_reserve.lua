-- Extra transformed capacity is a reserve, not an out-of-range native int32.
local M={}
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.new(log)
 local state;local regenClock;local ready=false;local init;local nextInit=0;local reports=0
 log=log or function()end
 local api={}
 function api.ensure()
  if ready then return true end
  if os.clock()<nextInit then return false end;nextInit=os.clock()+5
  local ok,why=pcall(function()
   init=init or assert(package.loadlib('Mods/GokuMod/Scripts/ReserveBridge.dll','GokuReserveInit'))
   init();assert(GokuReserveBridgeReady,'native final-damage guard not ready');ready=true
  end)
  if not ok then if reports<3 then reports=reports+1;log('CAN_YEDEK bekliyor: '..tostring(why))end end
  return ready
 end
 -- Prepare without changing the ledger; commit only after the stat transaction succeeds.
 function api.plan(actor,totalMaximum,nativeMaximum,hp,oldMaximum,unitScale)
  unitScale=unitScale or 1
  assert(finite(totalMaximum)and totalMaximum>=1 and finite(unitScale)and unitScale>=1,'invalid total health')
  local nativeUnits=nativeMaximum/unitScale
  local capacity=math.max(0,totalMaximum-nativeUnits)
  if capacity>0 and not api.ensure()then return nil end
  local oldCapacity,oldSpent,oldRemaining=0,0,0
  if state and(state.actor==nil or valid(state.actor)and state.actor:GetFullName()==actor:GetFullName())then
   local ratio=(state.unitScale or 1)/unitScale
   oldCapacity=state.capacity*ratio;oldSpent=state.spent*ratio;oldRemaining=math.max(0,state.capacity-state.spent)*ratio
  end
  local bounded=math.max(0,math.min(oldMaximum,hp));local missing=oldSpent+(oldMaximum-bounded)/unitScale
  local oldTotal=oldMaximum/unitScale+oldCapacity
  if totalMaximum<oldTotal then
   local remaining=oldRemaining+bounded/unitScale
   missing=math.max(0,totalMaximum-math.min(totalMaximum,remaining))
  end
  local spent=math.min(capacity,missing);local nativeHP
  if missing<=capacity then nativeHP=nativeMaximum
  else nativeHP=math.max(0,nativeUnits-(missing-capacity))*unitScale end
  nativeHP=math.min(nativeMaximum,nativeHP)
  return nativeHP,{actor=actor,capacity=capacity,spent=spent,unitScale=unitScale,compensation=0,maximum=totalMaximum,nativeMaximum=nativeMaximum}
 end
 function api.commit(plan)
  if not state or not valid(state.actor)or not valid(plan.actor)or state.actor:GetFullName()~=plan.actor:GetFullName()or state.capacity~=plan.capacity or state.unitScale~=plan.unitScale then regenClock=nil end
  state=plan
 end
 function api.remaining()return state and math.max(0,state.capacity-state.spent)*(state.unitScale or 1)or 0 end
 function api.snapshot()return state end
 function api.clear(travel)
  regenClock=nil
  if travel and state then state.actor=nil else state=nil end
 end
 -- Same native HealthIncrease(PowerUp=true) cadence and relative recovery, extended to the reserve.
 local primes={InfusorWalkerKod=true,InfusorWalkerMuzaya=true,InfusorWalkerFury=true,InfusorWalkerSoul=true,InfusorWalkerSharp=true,Chargewalkers=true}
 local function clamp(v,lo,hi)return math.max(lo,math.min(hi,v))end
 function api.chargeRegenRate(actor)
  local maximum=prop(actor,'HealthMaximumPlayer');local damage=prop(actor,'BigProjectileDamage')
  if not finite(maximum)or maximum<=0 or not finite(damage)then return end
  local prime=primes[prop(actor,'CurrentPrime')]==true
  local maxStep=clamp(math.floor(damage/(prime and 5 or 15)),prime and 500 or 80,prime and 20000 or 2100)
  local step=clamp(math.floor(maximum/(prime and 30 or 50)),prime and 5 or 1,maxStep)
  local minRate=prop(actor,'HealthRechargeMinRate');if not finite(minRate)or minRate<=0 then minRate=.07 end
  local period=clamp(5.5-damage,math.min(4,minRate),4)
  return step/maximum,period
 end
 function api.healReserve(amount)
  local s=state;if not s or not finite(amount)or amount<=0 or s.spent<=0 then return 0 end
  local healed=math.min(s.spent,amount)
  local adjusted=-healed-(s.compensation or 0);local sum=s.spent+adjusted
  s.compensation=(sum-s.spent)-adjusted;s.spent=clamp(sum,0,s.capacity)
  if s.spent==0 then s.compensation=0 end
  return healed
 end
 function api.tickCharge(pc)
  local s=state
  if not ready or not s or s.capacity<=0 or s.spent<=0 or not valid(s.actor)or s.actor:IsActorBeingDestroyed()or not valid(pc)then regenClock=nil;return end
  local pawn=pc:K2_GetPawn();if not valid(pawn)then regenClock=nil;return end
  local ref=prop(pawn,'PlayerReference')
  local own=pawn:GetFullName()==s.actor:GetFullName()or valid(ref)and ref:GetFullName()==s.actor:GetFullName()
  local charging=prop(pawn,'PowerUp?');if type(charging)~='boolean'then charging=prop(s.actor,'PowerUp?')end
  local hp=prop(s.actor,'HealthPlayer')
  if not own or charging~=true or not finite(hp)or hp<=0 or prop(s.actor,'IsDead?')==true or prop(pawn,'IsDead?')==true
   or prop(s.actor,'HealthPowerUpDisable')==true or prop(s.actor,'HealthDisabled?')==true then regenClock=nil;return end
  local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
  if not valid(gs)or gs:IsGamePaused(pawn)then regenClock=nil;return end
  local now=gs:GetTimeSeconds(pawn);if not finite(now)then regenClock=nil;return end
  local fraction,period=api.chargeRegenRate(s.actor);if not fraction then regenClock=nil;return end
  if not regenClock then regenClock={last=now,elapsed=0};return end
  local dt=clamp(now-regenClock.last,0,1);regenClock.last=now;regenClock.elapsed=regenClock.elapsed+dt
  local pulses=math.floor(regenClock.elapsed/period);if pulses<=0 then return end
  regenClock.elapsed=regenClock.elapsed-pulses*period
  api.healReserve(s.capacity*fraction*pulses)
 end
 function api.subtract(address,a,b)
  local s=state
  if not ready or not s or not valid(s.actor)or s.actor:GetAddress()~=address or s.actor:IsActorBeingDestroyed()then return end
  if not finite(b)or b<=0 or(not GokuReserveBridgeDouble and b%1~=0) or prop(s.actor,'HealthPlayer')~=a or a<=0 then return end
  local left=math.max(0,s.capacity-s.spent);if left<=0 then return end
  local unit=s.unitScale or 1
  local taken=math.min(left*unit,b);local remaining=math.max(0,b-taken)
  -- V3 restores the typed scratch synchronously before publishing native damage.
  -- Double health uses HealthMaximumPlayer; legacy int32 uses HealthINT; neither persists.
  -- No outcome is committed if publishing the native subtraction argument failed.
  s.actor:SetPropertyValue(GokuReserveBridgeDouble and 'HealthMaximumPlayer'or'HealthINT',GokuReserveBridgeDouble and remaining or math.floor(remaining))
  local adjusted=taken/(s.unitScale or 1)-s.compensation;local sum=s.spent+adjusted;s.compensation=(sum-s.spent)-adjusted;s.spent=math.min(s.capacity,sum)
  if reports<20 then reports=reports+1;log(string.format('CAN_YEDEK hasar=%.0f yedekten=%.0f cana=%.0f kalan=%.6g',b,taken,remaining,api.remaining()))end
 end
 _G.GokuReserveSubtract=function(address,a,b)
  local ok,why=pcall(api.subtract,address,a,b)
  if not ok then log('CAN_YEDEK damage guard: '..tostring(why))end
 end
 return api
end
return M
