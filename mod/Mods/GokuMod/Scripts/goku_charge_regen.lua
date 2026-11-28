-- Claude 2026-11-06 job 1362 (user: 'sarj olurken canda yeniliyoruz ya, sarj edilen her saniye %3 can yenilensin'):
-- KI_CHARGE_REGEN. Until now the only health regen while charging was the game's own HealthIncrease(PowerUp=true) pulse
-- (about 2 % of the max every ~4 s - see goku_health_reserve.chargeRegenRate) plus goku_health_reserve.tickCharge, which gave the
-- transformed health reserve the same pulse. Now, while the player charges ki (native PowerUp?, read like tickCharge: the active
-- pawn first, then the character), health comes back at exactly RATE = 3 % of the max health per second of charging:
--  * dt = game time (GameplayStatics:GetTimeSeconds, a paused game counts nothing, one hitch counts at most 1 s), clamped to the max;
--  * the native pulse is counted INTO the 3 %: a rise of k native steps since our last write is subtracted from what we still owe
--    (at most 1 s of credit is carried), so the total is 3 %/s and not 3 % + native. Health is never lowered by this module;
--  * same conditions as before: alive (HealthPlayer > 0, not IsDead?), not HealthPowerUpDisable / HealthDisabled?, not paused;
--  * HealthPlayer / HealthMaximumPlayer (doubles since patch 1.45) on any character / form, HP bar refreshed with WidgetHealth();
--  * with a health reserve (CAN_YEDEK) the 3 % is of the total max (native + reserve): native health first, then
--    HealthReserve.healReserve; main.lua then skips HealthReserve.tickCharge so the reserve is not healed twice;
--  * F1 / P vanilla mode (_G.GokuVanilla): off - the game's own charge regen only, as before (tickCharge runs as before).
-- Claude 2026-11-14 job 1485 CHARGE_REGEN_RANK (user approved): the rate is no longer a flat 3 %/s. Health per second of charging =
--  BASE_RATE (5 %) + STEP_RATE (1 point) x the rank of the current form in its hero's ladder: the enabled (not disabled / shelved) rows of
--  main.lua Forms of the same family (familyOf), ordered by their effective multiplier; rank = number of distinct lower powers (Base = 0,
--  equal power = same rank). Computed when the form changes (log CHARGE_REGEN form=.. rank=.. rate=..%/s). RATE stays the fallback
--  of M.advance only. Health only (ki is never written here); native pulse still counted in; Superman heal x2 / Gohan out-of-fight x2
--  watch every health rise, so they still double this regen.
local M={RATE=.03,BASE_RATE=.05,STEP_RATE=.01,DT_MAX=1,TOL=.005,CARRY=1,LOGS=20} -- job 1485: + BASE_RATE / STEP_RATE
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
local function valid(o)return o~=nil and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
-- Claude 2026-11-07 job 1382 STALE_ACTOR: actor identity through IsValid (pcall) + address, name only of valid objects
local function objOk(o)if o==nil then return false end;local t=type(o);if t~='userdata'and t~='table'then return false end
 local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function objAddr(o)local ok,a=pcall(function()return o:GetAddress()end);if ok and type(a)=='number'and a~=0 then return a end end
local function objName(o)if not objOk(o)then return nil end;local ok,n=pcall(function()return o:GetFullName()end);if ok and type(n)=='string'then return n end end
local function sameObj(a,b)if not(objOk(a)and objOk(b))then return false end;local x,y=objAddr(a),objAddr(b)
 if x and y and x==y then return true end;local n=objName(a);return n~=nil and n==objName(b)end
local function objKey(o)local a=objOk(o)and objAddr(o);if a then return'@'..tostring(a)end;return objName(o)end
M.sameObj=sameObj;M.objKey=objKey

-- Pure step. st = one charge's state; now = game seconds; hp, total (the max), step (one native pulse, may be nil) in one unit.
-- Returns the health to add now (>= 0). The caller stores st.hp = the health after its write.
function M.advance(st,now,hp,total,step,rate)
 rate=(finite(rate)and rate>=0 and rate<=1)and rate or M.RATE -- job 1485: per-form rate
 if not st.last or not st.total or math.abs(st.total-total)>total*1e-9 or now<st.last then
  st.last=now;st.total=total;st.hp=hp;st.owed=0;st.t=st.t or 0;return 0
 end
 local dt=math.max(0,math.min(M.DT_MAX,now-st.last));st.last=now;st.t=(st.t or 0)+dt
 local rise=hp-(st.hp or hp)
 if rise>0 and finite(step)and step>0 then
  local k=math.floor(rise/step+.5)
  if k>=1 and math.abs(rise-k*step)<=math.max(step*M.TOL,total*1e-12)then st.owed=st.owed-k*step;st.native=(st.native or 0)+k*step end
 end
 st.owed=math.max(st.owed+rate*total*dt,-rate*total*M.CARRY) -- job 1485
 if st.owed<=0 then return 0 end
 local add=st.owed;st.owed=0;return add
end

-- job 1485: rank of the form `name` in its family ladder (pure). forms = main.lua Forms rows {name, multiplier, disabled}, familyOf(name).
function M.rankOf(forms,familyOf,name)
 if type(forms)~='table'or type(familyOf)~='function'or type(name)~='string'then return 0 end
 local cur;for _,r in ipairs(forms)do if type(r)=='table'and r.name==name then cur=r;break end end
 local p=cur and tonumber(cur.multiplier);if not(finite(p)and p>0)then return 0 end
 local okF,fam=pcall(familyOf,name);if not okF or fam==nil then return 0 end
 local seen,below={},0
 for _,r in ipairs(forms)do if type(r)=='table'and not r.disabled then local v=tonumber(r.multiplier)
  if finite(v)and v>0 and v<p and not seen[v]then local okR,f=pcall(familyOf,r.name);if okR and f==fam then seen[v]=true;below=below+1 end end
 end end
 return below
end
function M.rateFor(rank)rank=tonumber(rank);if not finite(rank)or rank<0 then rank=0 end;return M.BASE_RATE+M.STEP_RATE*math.floor(rank)end
local function pctText(r)return string.format('%g',math.floor(r*1000+.5)/10)end
M.pctText=pctText
function M.new(log,reserve,getPC,opts)
 log=log or function()end;opts=type(opts)=='table'and opts or{} -- job 1485: opts.form() / opts.forms() / opts.family
 local api={st=nil,errors=0,logs=0,rate=M.BASE_RATE,rank=0,formName=nil}
 function api.formRate() -- job 1485: rate of the current form, recomputed (and logged once) when the form changes
  local name;if opts.form then local ok,v=pcall(opts.form);if ok and type(v)=='string'then name=v end end;name=name or'Base'
  if name==api.formName then return api.rate end
  api.formName=name;local rank=0
  if opts.forms and opts.family then local ok,fs=pcall(opts.forms);if ok then local ok2,r=pcall(M.rankOf,fs,opts.family,name);if ok2 and finite(r)then rank=r end end end
  api.rank=rank;api.rate=M.rateFor(rank)
  log(string.format('CHARGE_REGEN form=%s rank=%d rate=%s%%/s',name,rank,pctText(api.rate)))
  return api.rate
 end
 function api.active()return not api.dead and not rawget(_G,'GokuVanilla')end
 local function finish()
  local st=api.st;api.st=nil
  if st and st.total and st.t and st.t>=.5 and api.logs<M.LOGS then api.logs=api.logs+1
   log(string.format('KI_CHARGE_REGEN %.1f s sarj (%s, %s%%/s): +%.1f%% can (mod %.1f%%, native %.1f%%)',st.t,tostring(api.formName or'Base'),pctText(api.rate),((st.healed or 0)+(st.native or 0))/st.total*100,(st.healed or 0)/st.total*100,(st.native or 0)/st.total*100)) -- job 1485
  end
 end
 api.finish=finish
 function api.tick(pc)
  if not api.active()then finish();return end
  api.formRate() -- job 1485
  if not valid(pc)then finish();return end
  local pawn=pc:K2_GetPawn();if not valid(pawn)then finish();return end
  local actor=pawn
  if not finite(prop(pawn,'HealthPlayer'))then local ref=prop(pawn,'PlayerReference');if valid(ref)then actor=ref end end
  local charging=prop(pawn,'PowerUp?');if type(charging)~='boolean'then charging=prop(actor,'PowerUp?')end
  local hp,max=prop(actor,'HealthPlayer'),prop(actor,'HealthMaximumPlayer')
  if charging~=true or not finite(hp)or not finite(max)or hp<=0 or max<=0 or prop(actor,'IsDead?')==true or prop(pawn,'IsDead?')==true
   or prop(actor,'HealthPowerUpDisable')==true or prop(actor,'HealthDisabled?')==true then finish();return end
  local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
  if not valid(gs)or gs:IsGamePaused(pawn)then finish();return end
  local now=gs:GetTimeSeconds(pawn);if not finite(now)then finish();return end
  -- the transformed health reserve of this same character (rare: only past the double range)
  local s=reserve and reserve.snapshot and reserve.snapshot()
  if not(s and finite(s.capacity)and s.capacity>0 and sameObj(s.actor,actor))then s=nil end -- job 1382 STALE_ACTOR
  local unit=s and finite(s.unitScale)and s.unitScale>=1 and s.unitScale or 1
  local total=max/unit+(s and s.capacity or 0)
  local step;if reserve and reserve.chargeRegenRate then local ok,f=pcall(reserve.chargeRegenRate,actor);if ok and finite(f)and f>0 then step=f*max/unit end end
  local key=objKey(actor);if not key then finish();return end -- job 1382 STALE_ACTOR
  local st=api.st;if st and st.actor~=key then finish();st=nil end
  if not st then st={actor=key,healed=0};api.st=st end
  local add=M.advance(st,now,hp/unit,total,step,api.rate) -- job 1485
  if add>0 then
   local toNative=math.min(add,math.max(0,(max-hp)/unit))
   if toNative>0 then
    local nh=math.min(max,hp+toNative*unit)
    if nh>hp then actor:SetPropertyValue('HealthPlayer',nh);local back=prop(actor,'HealthPlayer')
     if finite(back)and back>hp then st.healed=st.healed+(back-hp)/unit;hp=back end
     pcall(function()actor:WidgetHealth()end)
    end
   end
   local rest=add-toNative
   if rest>0 and s and s.spent and s.spent>0 and reserve.healReserve then st.healed=st.healed+(reserve.healReserve(rest)or 0)end
  end
  st.hp=hp/unit
 end
 function api.start()
  -- Claude 2026-11-07 job 1381 REGEN_ASYNC: was a real LoopAsync 100 ms loop (UE4SS async thread, same Lua state as the game-thread
  --  hooks = unsynchronised Lua VM race, crash hash 5E7CB582) + ExecuteInGameThread. Now the game-thread scheduler of
  --  goku_travel_guard (shadowed path of main.lua); same tick, same error accounting. dt is game time, so 3 %/s is unchanged.
  local Travel=require('goku_travel_guard')
  Travel.loop(100,function()
   if api.dead then return true end
   local ok,why=pcall(function()api.tick(getPC())end)
   if ok then api.errors=0 else api.errors=api.errors+1;api.st=nil
    if api.errors<=5 then log('KI_CHARGE_REGEN hata: '..tostring(why))end
    if api.errors>=50 then api.dead=true;log('KI_CHARGE_REGEN kapandi (50 hata ust uste); eski sarj yenilemesi (native + tickCharge) kaldi')end
   end
   return false
  end,'goku_charge_regen')
  log(string.format('KI_CHARGE_REGEN: ki sarji sirasinda saniyede %%%s + forma gore her guclu basamak icin +%%%s can (guc sirasi; native dahil, vanilla modda kapali) -- job 1485',pctText(M.BASE_RATE),pctText(M.STEP_RATE)))
 end
 return api
end
return M
