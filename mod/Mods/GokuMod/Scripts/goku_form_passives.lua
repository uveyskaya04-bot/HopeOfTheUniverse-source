-- Claude 2026-11-05 job 850 FORM_PASSIVES (user 12:19 / 12:21), used by GokuMod main.lua for the player only.
-- BROLY_PASSIVE: every Broly form above Base, sorted by its power multiplier, reduces damage taken: 1st (Ikari) 5 %,
--   each next stronger form +5 % (cap 90 %). main.lua refunds that share of every health loss it sees (200 ms watch).
-- ULTRA_EGO: Vegeta Ultra Ego forms get +3 % damage power per 1 % missing health (x = 1 + 0.03 * missing%), damage stats only;
--   max health, current health and Ki are never touched by it.
local M={}
M.STEP=.05;M.CAP=.90;M.UE_PER_PCT=.03
M.ULTRA_EGO={VegetaUltraEgo2=true,VegetaMasteredUltraEgo=true}
M.SAME_AS_BROLY={'Kale','Kefla'} -- job 1332: heroes with the Broly damage-reduction passive
M.SPEED_LADDER={'Caulifla'} -- job 1332 (user 17:55): speed +5 % per form step (movement, flight, attack PlayRate)
function M.speedBonus(name)return(M.speed or{})[name]or 0 end
-- Claude 2026-11-07 job 1395 GOKU_PASSIVE (user 21:31 / 21:48): Goku family (main.lua Goku table rows, Black excluded):
--  speed ladder +3 % per form step by multiplier (Base 0 %, the UI / MUI forms keep their place), applied by goku_costume_passives like
--  Caulifla's (walk / run / fly speed + attack PlayRate, PlayRate cap x1.35); and a FLAT 20 % UI dodge per incoming hit in every Goku
--  form except UI / MUI / MUI2 / MUI3 (they keep their full instinct). The dodge runs in GokuVisualPreview goku_instinct.lua (same list).
M.GOKU_STEP=.03;M.GOKU_DODGE=.20
M.GOKU_FORMS={Base=true,SSJ=true,SSJ2=true,SSJ3=true,SSJ4=true,SSJ5=true,SSJ6=true,SSJ6Primal=true,SSJ7Hell=true,SSG=true,SSB=true,SSB2=true,SSB3=true,SSB4=true,UI=true,MUI=true,MUI2=true,MUI3=true,UltraDivine=true,CCGoku=true,GokuAFSSJ8=true,GokuAFSSJ9=true,GokuAFSSJ12=true,GokuTBSSJ4=true,GokuAFSSJ10=true}
M.GOKU_UI={UI=true,MUI=true,MUI2=true,MUI3=true}
function M.isGoku(name)return M.GOKU_FORMS[name]==true end
function M.gokuDodge(name)if M.GOKU_FORMS[name]and not M.GOKU_UI[name]then return M.GOKU_DODGE end;return 0 end
local reduction={};M.order={}
function M.init(forms)
 local rows={}
 local idx={} -- job 1105: equal multipliers keep the data order (Blue before SSJ5), so the passive order is stable
 for i,r in ipairs(forms or{})do if type(r.name)=='string'and r.name:find('^Broly')and tonumber(r.multiplier)and r.multiplier>1 then rows[#rows+1]=r;idx[r]=i end end
 table.sort(rows,function(a,b)if a.multiplier~=b.multiplier then return a.multiplier<b.multiplier end return idx[a]<idx[b]end)
 reduction={};M.order={}
 for i,r in ipairs(rows)do local v=math.min(M.CAP,M.STEP*i);reduction[r.name]=v;M.order[i]={name=r.name,title=r.title,multiplier=r.multiplier,reduction=v}end
 -- job 1332 (user 14:08): Kale / Caulifla / Kefla get the same passive, each hero on its own ladder (Base 0, +5 % per form by multiplier)
 M.orders={}
 for _,fam in ipairs(M.SAME_AS_BROLY)do
  local fr={}
  for i,r in ipairs(forms or{})do if type(r.name)=='string'and r.name:find('^Vegeta'..fam)and r.name~='Vegeta'..fam..'Base'and tonumber(r.multiplier)and r.multiplier>1 then fr[#fr+1]=r;idx[r]=i end end -- Base = 0 % (a fusion Base is > 1)
  table.sort(fr,function(a,b)if a.multiplier~=b.multiplier then return a.multiplier<b.multiplier end return idx[a]<idx[b]end)
  M.orders[fam]={}
  for i,r in ipairs(fr)do local v=math.min(M.CAP,M.STEP*i);reduction[r.name]=v;M.orders[fam][i]={name=r.name,title=r.title,multiplier=r.multiplier,reduction=v}end
 end
 -- job 1332 (user 17:55): Caulifla SPEED ladder, same rule (Base 0, +5 % per form by multiplier, stable): goku_costume_passives applies it
 M.speed={};M.speedOrder={}
 for _,fam in ipairs(M.SPEED_LADDER)do
  local fr={}
  for i,r in ipairs(forms or{})do if type(r.name)=='string'and r.name:find('^Vegeta'..fam)and r.name~='Vegeta'..fam..'Base'and tonumber(r.multiplier)and r.multiplier>1 then fr[#fr+1]=r;idx[r]=i end end
  table.sort(fr,function(a,b)if a.multiplier~=b.multiplier then return a.multiplier<b.multiplier end return idx[a]<idx[b]end)
  for i,r in ipairs(fr)do M.speed[r.name]=M.STEP*i;M.speedOrder[#M.speedOrder+1]={name=r.name,speed=M.STEP*i}end
 end
 -- job 1395 GOKU_PASSIVE: Goku speed ladder (Base 0, +3 % per form by multiplier, equal values keep the data order)
 M.gokuOrder={}
 do local gr={}
  for i,r in ipairs(forms or{})do if M.isGoku(r.name)and tonumber(r.multiplier)then gr[#gr+1]=r;idx[r]=i end end
  table.sort(gr,function(a,b)if a.multiplier~=b.multiplier then return a.multiplier<b.multiplier end return idx[a]<idx[b]end)
  for i,r in ipairs(gr)do local v=M.GOKU_STEP*(i-1);M.speed[r.name]=v;M.speedOrder[#M.speedOrder+1]={name=r.name,speed=v};M.gokuOrder[i]={name=r.name,title=r.title,multiplier=r.multiplier,speed=v,dodge=M.gokuDodge(r.name)}end
 end
 return M.order
end
function M.brolyReduction(name)return reduction[name]or 0 end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
function M.ultraEgoFactor(name,hp,maximum)
 if not M.ULTRA_EGO[name]or not finite(hp)or not finite(maximum)or maximum<=0 then return 1 end
 local missing=math.max(0,math.min(100,(1-math.max(0,hp)/maximum)*100))
 return 1+M.UE_PER_PCT*missing
end
function M.toast(text,rgb,sec)
 -- job 1033: one in-place line for the Broly passive and one for Ultra Ego (no stacking)
 if type(text)=='string'then if text:find('^Pasif:')then text='@passive@'..text elseif text:find('^Ultra Ego:')then text='@ue@'..text end end
 pcall(function()local t=io.open('Mods/GokuKameMenu/toast.txt','a');if t then t:write(text..'|'..(rgb or'1,1,1')..'|'..tostring(sec or 3)..'\n');t:close()end end)
end
return M
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: GokuAFSSJ9 added like GokuAFSSJ8 (comment after the final statement)
-- Claude 2026-11-11 job 1413c GOKU_SSJ12: GokuAFSSJ12 added like GokuAFSSJ9 (comment after the final statement)
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
