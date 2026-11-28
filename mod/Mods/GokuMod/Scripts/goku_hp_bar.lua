-- Claude 2026-11-12 job 1427b HP_BAR_FORMS (user 10:32: 'SSJ'ye donustum, canim gidince can barinda giden kisim siyah gozukmeliydi;
--  taban formunda sorun yok ama form degistirince can azalinca sadece sayi degisiyor').
-- Cause: the native player HUD (Player_HUD_C) draws the red bar from its OWN double 'StartingHealth' (set once by SetStartingHealth()
--  when the HUD is built = the Base max health), not from HealthMaximumPlayer. Our forms raise HealthMaximumPlayer / HealthPlayer
--  (x50 .. x1e135), so HealthPlayer / StartingHealth stays >= 1 (clamped = full bar) until the form has lost ~98 % or more; only the
--  number (it shows HealthPlayer) moved. Base worked because Base max == StartingHealth.
-- Fix: keep Player_HUD_C.StartingHealth equal to the HUD owner's HealthMaximumPlayer (the same double the mod writes, same units),
--  checked every 250 ms on the game thread (goku_travel_guard scheduler) and right after every form apply (main.lua calls M.sync).
--  Only the HUD's display field is written: HealthPlayer / HealthMaximumPlayer are never touched, so Zenkai (save stats), regen,
--  Broly / Kale DR passives, Ultra Ego, the health reserve and companion bars (not Player_HUD_C) see nothing new.
--  A HUD whose binding does not follow StartingHealth (diagnostic: Get_HealthBar_Percent_0 vs HealthPlayer / max) falls back to
--  healthbar:SetPercent(HealthPlayer / max) every tick (logged once).
-- Claude 2026-11-12 job 1431b KI_BAR_FORMS (user 12:48 'Ki bari ile ilgili bir sorun gormedim ama loglari kontrol et'): logs show
--  main.lua apply() scales KiMeterMaximum with the form factor too (Base 4.81e11 -> SSJ 4.81e12 -> 1.2e21 .. 9.6e45), while the
--  same HUD keeps its own double 'StartingKi' (SetStartingKi(), once = Base max) -> in a form the Ki bar sat full until Ki fell below
--  the Base max. Same safe pattern: Player_HUD_C.StartingKi is kept == owner KiMeterMaximum (display field only; KiMeter /
--  KiMeterMaximum are never written, Zenkai / charge regen / Ki passives untouched). Isolated in its own pcall (HP path unchanged).
--  Diagnostic, info only (no fallback): once Ki is below 98 %, GetPercent_0 is compared with KiMeter / max -> 'KI_BAR dogrulandi'
--  or 'KI_BAR ... StartingKi ile gitmiyor'.
local M={VERSION=1431,TICK_MS=250,REFIND=2,REL=1e-9,MISMATCH=.02,LOGS=12}
local function finite(n)return type(n)=='number'and n==n and n>-math.huge and n<math.huge end
local function valid(o)if o==nil then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function num(o,k)local v=prop(o,k);v=tonumber(v);if finite(v)then return v end end
local function fullName(o)local ok,n=pcall(function()return o:GetFullName()end);if ok and type(n)=='string'then return n end end

-- pure: does the HUD maximum need a write? starting = HUD StartingHealth, maxHp = owner HealthMaximumPlayer
function M.needs(starting,maxHp)
 if not finite(maxHp)or maxHp<=0 then return false end
 if not finite(starting)or starting<=0 then return true end
 return math.abs(starting-maxHp)>maxHp*M.REL
end
-- pure: the bar ratio the HUD should show
function M.ratio(hp,maxHp)
 if not finite(hp)or not finite(maxHp)or maxHp<=0 then return nil end
 return math.max(0,math.min(1,hp/maxHp))
end
-- pure: binding diagnostic (true = the native bar follows hp / max)
function M.follows(percent,hp,maxHp)
 local r=M.ratio(hp,maxHp);percent=tonumber(percent)
 if not r or not finite(percent)then return nil end
 return math.abs(math.max(0,math.min(1,percent))-r)<=M.MISMATCH
end
local function fmt(n)if not finite(n)then return tostring(n)end;return string.format('%.6g',n)end

function M.new(log,getPC)
 log=log or function()end
 local api={hud=nil,findAt=-1e9,logs=0,fallback=false,checked=0,dead=false,errors=0,writes=0,kiWrites=0,kiLogs=0,kiErr=0}
 -- job 1431b: Ki bar max (StartingKi) = owner KiMeterMaximum; never writes KiMeter / KiMeterMaximum
 local function syncKi(hud,owner)
  local km=num(owner,'KiMeterMaximum');if not km or km<=0 then return end
  local ki=num(owner,'KiMeter')
  local st=num(hud,'StartingKi')
  if M.needs(st,km)then
   local okB,before=pcall(function()return hud:GetPercent_0()end)
   local ok,why=pcall(function()hud:SetPropertyValue('StartingKi',km)end)
   if not ok then api.kiErr=api.kiErr+1;if api.kiErr<=3 then log('KI_BAR StartingKi yazilamadi: '..tostring(why))end;return end
   api.kiWrites=api.kiWrites+1
   if api.kiLogs<M.LOGS then api.kiLogs=api.kiLogs+1
    log(string.format('KI_BAR ki bari maksimumu %s -> %s (Ki %s, oran %%%.1f; native bar onceden %s)',fmt(st),fmt(km),fmt(ki),
     (M.ratio(ki,km)or 1)*100,okB and fmt(tonumber(before))or'?'))end
  end
  local r=M.ratio(ki,km)
  if api.kiVerdict==nil and r and r<1-M.MISMATCH then
   local okP,p=pcall(function()return hud:GetPercent_0()end)
   local f=okP and M.follows(p,ki,km)
   if f==true then api.kiVerdict=true;log(string.format('KI_BAR dogrulandi: Ki bari %%%.1f = Ki / maks',tonumber(p)*100))
   else api.kiVerdict=false;log(string.format('KI_BAR native Ki bari (GetPercent_0) StartingKi ile gitmiyor (bar %s, Ki orani %.4f) - yalniz bilgi',tostring(p),r))end
  end
 end
 local function ownerOf(hud,pc)
  local a=prop(hud,'As ALS Base Character');if valid(a)then return a end
  local p=valid(pc)and prop(pc,'Pawn');if not valid(p)then return nil end
  local r=prop(p,'PlayerReference');if valid(r)then return r end
  return p
 end
 local function findHud(pc)
  local now=os.clock()
  if valid(api.hud)then local ok,v=pcall(function()return api.hud:IsInViewport()end);if ok and v then return api.hud end end
  api.hud=nil
  if now-api.findAt<M.REFIND and now>=api.findAt then return nil end;api.findAt=now
  local ok,list=pcall(FindAllOf,'Player_HUD_C');if not ok or type(list)~='table'then return nil end
  local pcName=valid(pc)and fullName(pc)
  for _,w in pairs(list)do
   if valid(w)then local okV,inV=pcall(function()return w:IsInViewport()end)
    if okV and inV then local okO,o=pcall(function()return w:GetOwningPlayer()end)
     if not okO or not valid(o)or not pcName or fullName(o)==pcName then api.hud=w;api.checked=0;return w end end end
  end
 end
 -- actor (optional) = the ALS character main.lua just wrote; its WidgetHUD is preferred
 function api.sync(actor)
  if api.dead then return end
  local pc=getPC and getPC()
  local hud=valid(actor)and prop(actor,'WidgetHUD')
  if not valid(hud)then hud=findHud(pc)else api.hud=hud end
  if not valid(hud)then return end
  local owner=valid(actor)and actor or ownerOf(hud,pc)
  if not valid(owner)then return end
  local kok,kwhy=pcall(syncKi,hud,owner);if not kok then api.kiErr=api.kiErr+1;if api.kiErr<=3 then log('KI_BAR hata: '..tostring(kwhy))end end
  local mx=num(owner,'HealthMaximumPlayer');if not mx or mx<=0 then return end
  local hp=num(owner,'HealthPlayer')
  local st=num(hud,'StartingHealth')
  if M.needs(st,mx)then
   local ok,why=pcall(function()hud:SetPropertyValue('StartingHealth',mx)end)
   if not ok then api.writeErr=(api.writeErr or 0)+1;if api.writeErr<=3 then log('HP_BAR StartingHealth yazilamadi: '..tostring(why))end;return end
   api.writes=api.writes+1;api.checked=0
   pcall(function()owner:WidgetHealth()end)
   if api.logs<M.LOGS then api.logs=api.logs+1
    log(string.format('HP_BAR can bari maksimumu %s -> %s (Can %s, bar %%%.1f)',fmt(st),fmt(mx),fmt(hp),(M.ratio(hp,mx)or 1)*100))end
  end
  -- diagnostic on the first 3 ticks after a write / new HUD: does the native binding follow hp / StartingHealth?
  if api.checked<3 and not api.fallback then api.checked=api.checked+1
   local okP,p=pcall(function()return hud:Get_HealthBar_Percent_0()end)
   local f=okP and M.follows(p,hp,mx)
   if f==false and M.ratio(hp,mx)and M.ratio(hp,mx)<1-M.MISMATCH then api.fallback=true
    log(string.format('HP_BAR native bar StartingHealth ile gitmiyor (bar %s, can orani %.4f) -> healthbar SetPercent yedek yolu acik',tostring(p),M.ratio(hp,mx)))
   elseif f==true and api.checked==1 and api.writes>0 and(api.okLogged or 0)<2 then api.okLogged=(api.okLogged or 0)+1
    log(string.format('HP_BAR dogrulandi: bar %%%.1f = Can / maks',tonumber(p)*100))end
  end
  if api.fallback then local r=M.ratio(hp,mx);local bar=prop(hud,'healthbar')
   if r and valid(bar)and r~=api.lastR then api.lastR=r;pcall(function()bar:SetPercent(r)end)end end
 end
 function api.start()
  local Travel=require('goku_travel_guard')
  -- Claude 2026-11-19 job 1582 HUD_TRAVEL (scan 19.11f): the cached Player_HUD_C widget (api.hud) belonged to the old world; after a map
  --  change the 250 ms tick called valid() + IsInViewport on it first (stale-handle crash pattern). Forgotten on a map change (Lua only);
  --  the new HUD is found as before (FindAllOf at most every 2 s). No feature change.
  Travel.listen(function()api.hud=nil;api.findAt=-1e9;api.lastR=nil;api.checked=0 end)
  Travel.loop(M.TICK_MS,function()
   if api.dead then return true end
   local ok,why=pcall(api.sync,nil)
   if ok then api.errors=0 else api.errors=api.errors+1;api.hud=nil
    if api.errors<=5 then log('HP_BAR hata: '..tostring(why))end
    if api.errors>=50 then api.dead=true;log('HP_BAR kapandi (50 hata ust uste); native can bari eski haliyle')end
   end
   return false
  end,'goku_hp_bar')
  log('HP_BAR: form degisince can bari maksimumu formun maks canina esitleniyor (job 1427b); KI_BAR: Ki bari maksimumu da (job 1431b)')
 end
 return api
end
return M
