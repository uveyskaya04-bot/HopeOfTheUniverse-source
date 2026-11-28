-- Claude 2026-11-05 job 883 (user 14:11, idea 'Aura sarji ile ki doldurma'): uses the game's OWN ki charge (PowerUp?, no new key).
--  * while charging you are vulnerable: health lost during the charge costs 50 % more (not in UI / MUI forms, never below 1);
--  * when the ki bar fills up DURING a charge -> 'KI DOLU' and the next attack is x2: the first damage of our skills / beams / rush
--    (everything that goes through kamehameha_mana.damage) opens a 3 s x2 window. Unused, it expires after 20 s.
--  Native melee does not go through that path and is not boosted. Off: Mods/GokuKameMenu/combat_kicharge.txt = off.
-- Claude 2026-11-16 job 1530 HP_ONE (user 16:17 'f9 a basip bir onceki forma gidince bazen canim 1 oluyor'): a form step DOWN while charging
--  lowers HealthPlayer to the new (smaller) form maximum in GokuMod (another Lua state). This module saw that as damage taken during the
--  charge and added 50 % of it: CCGoku 1.3e51 -> AFSSJ12 2.1e46 = 'damage' 1.3e51 -> extra 6.5e50 -> max(1, ...) = 1 HP. Not in UI/MUI
--  (ui() skip), only while PowerUp? is on -> 'sometimes'. Now a drop only counts when HealthMaximumPlayer and the form are the same as in
--  the previous 50 ms sample, and for HOLD s after any max/form change nothing counts; the extra can never take more than the drop's
--  50 % and never goes below 1 HP (as before).
local M={EXTRA=.5,X=2,WINDOW=3,EXPIRE=20,HOLD=.6}
local lastMax,lastForm,holdUntil,ignoredLogs=nil,nil,0,0
local Hub,L
local charging,lastHp,armedAt,windowUntil=false,nil,nil,0
function M.init(h,l)Hub,L=h,l
 _G.GokuNextAttackX=function()
  local now=os.clock()
  if now<windowUntil then return M.X end
  if armedAt and now-armedAt<=M.EXPIRE then armedAt=nil;windowUntil=now+M.WINDOW;L.toast('GUCLU SALDIRI x2!','1,.85,.2',1.5);L.log('KICHARGE boost used');return M.X end
  return 1
 end
end
function M.reset()charging=false;lastHp=nil;lastMax=nil;lastForm=nil;holdUntil=0 end
local function ui(form)form=(form or''):gsub('^Black','');return form:find('UI',1,true)~=nil or form:find('Instinct',1,true)~=nil end
function M.tick(c)
 if L.off('kicharge')then armedAt=nil;windowUntil=0;charging=false;return end
 if armedAt and c.now-armedAt>M.EXPIRE then armedAt=nil;L.toast('Ki sarji bonusu bitti','.7,.7,.7',1.5)end
 local on=L.prop(c.owner,'PowerUp?')==true
 local hp=tonumber(L.prop(c.owner,'HealthPlayer'))
 local mx=tonumber(L.prop(c.owner,'HealthMaximumPlayer')) -- job 1530 HP_ONE
 local sameMax=mx~=nil and lastMax~=nil and math.abs(mx-lastMax)<=math.abs(lastMax)*1e-9
 if not sameMax or c.form~=lastForm then holdUntil=c.now+M.HOLD end
 lastMax=mx;lastForm=c.form
 local steady=sameMax and c.now>=holdUntil
 if on then
  if hp and lastHp and hp<lastHp and not steady and ignoredLogs<5 then ignoredLogs=ignoredLogs+1;L.log(string.format('KICHARGE health drop %.4g ignored: max/form changed (form step, not a hit)',lastHp-hp))end
  if hp and lastHp and hp<lastHp and steady and not ui(c.form)then
   local extra=(lastHp-hp)*M.EXTRA;local after=math.max(1,hp-extra)
   if after<hp then pcall(function()c.owner:SetPropertyValue('HealthPlayer',after)end);hp=after end
  end
  lastHp=hp
  local ki,km=tonumber(L.prop(c.owner,'KiMeter')),tonumber(L.prop(c.owner,'KiMeterMaximum'))
  if not charging then charging=true;lastHp=hp;M.startFull=not(ki and km and km>0 and ki<km*.95)end
  if ki and km and km>0 and ki>=km*.999 and not M.startFull and not armedAt and c.now>=windowUntil then
   armedAt=c.now;L.toast('KI DOLU! Siradaki saldiri x2','1,.85,.2',2.5);L.log('KICHARGE armed')
  end
 else charging=false;lastHp=nil end
end
return M
