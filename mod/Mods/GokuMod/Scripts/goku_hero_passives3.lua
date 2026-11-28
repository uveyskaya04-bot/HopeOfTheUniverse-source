-- Claude 2026-11-07 job 1398 HERO_PASSIVES3 (user 22:32 'ekle'): 14 more hero passives (GokuMod part; driven by goku_hero_core v2).
--  Goku     KAMEHAMEHA USTASI   bridge kame_charge 1.3 + kame_full 1.2 (GokuKameMenu: kamehameha.lua charge speed, full-charge beams)
--  Goku     ISINLANMA REFLEKSI  health < 15 % -> teleport 2.5 m behind the lock-on target (like Ctrl+1), facing it; 60 s cooldown
--  Vegeta   FINAL FLASH         ki > 90 % -> beams +30 % (bridge beam_x)
--  Vegeta   PRENSIN DAYANIKLILIGI  bridge endure 1: goku_instinct keeps 1 HP on a lethal hit (25 %, once per 2 min, not the 1 % UI floor)
--  Gohan    AKADEMIK DOVUSCU    the same lock-on target for > 30 s in a fight -> +15 % damage
--  Trunks   ZAMAN YOLCUSU       _G.GokuHeroCooldownX = 0.5: senzu respawn (goku_fun) and the Ctrl+1 transmission wait halved
--  Trunks   KILIC KOMBOSU       5 hits in a row on the same target -> the 6th hit is a sure crit (goku_power_extras crit path)
--  Broly    DURDURULAMAZ        health < 50 % -> bridge no_react 1: goku_instinct clears hit reactions / stun at once (knock-back launch
--                               itself cannot be undone from Lua: approximation)
--  Kale     KONTROL KAYBI       Berserk forms (VegetaKaleBerserk*): bridge en_kale_burst -> GokuKameMenu ki burst every 5 s
--  Caulifla KIBIRLI DAHI        weaker target (ratio < 1/1.1) +20 % damage; stronger target: dodge chance +10 points (bridge dodge_pen -0.1)
--  Kefla    CIFTE SAIYAN        3 s after a form change every health loss is given back (absorb)
--  Gogeta   SOUL PUNISHER       bridge en_gogeta_soul: GokuKameMenu marks the next beam target every 60 s, its companion DR (passive +
--                               menu N) is 0 for 15 s through _G.GokuHeroDRHook (goku_companion_dr); a native NPC has no mod buff (logged)
--  Vegito   KILIC KAMEHAMEHA    bridge en_vegito_wave: GokuKameMenu melee hits splash 15 % in 3 m (friends / bosses skipped)
--  (Herkes SENZUSUZ removed in job 1543, user-approved: no automatic full health after a fight without a senzu)
local M={VERSION=1398,TRANS_LOW=.15,TRANS_CD=60,TRANS_BACK=250,FF_KI=.90,FF_X=.30,SCHOLAR_T=30,SCHOLAR_X=.15,COMBO=5,BROLY_LOW=.50,
 GENIUS_X=.20,GENIUS_DODGE=.10,KEFLA_T=3,STRIP_FILE='Mods/GokuKameMenu/hero_strip.txt',STRIP_T=15}
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local T={transCd=0,lockKey=nil,lockSince=0,scholar=false,combo=nil,comboN=0,forceKey=nil,keflaUntil=0,genius=0,strip={},stripAt=-10,noSenzuFight=nil}
M.T=T
local function fam(C)return C.S.fam end
local function isGoku(n)local ok,FP=pcall(require,'goku_form_passives');return ok and type(FP)=='table'and FP.isGoku and FP.isGoku(n)end
function M.init(C)
 -- Soul Punisher: companion DR passive + N = 0 while its full name is marked (GokuKameMenu hero_strip.txt '<name>\t<os.time until>')
 _G.GokuHeroDRHook=function(e,p,n,x)
  local now=os.clock()
  if now-T.stripAt>.5 or now<T.stripAt then T.stripAt=now;local t={}
   pcall(function()local f=io.open(M.STRIP_FILE,'r');if f then for l in f:lines()do local nm,u=l:match('^(.-)\t(%d+)');if nm then t[nm]=tonumber(u)end end;f:close()end end);T.strip=t end
  local ok,nm=pcall(function()return e.actor:GetFullName()end)
  if ok and T.strip[nm]and os.time()<=T.strip[nm]then return 0,0 end
  local hooks=rawget(_G,'GokuHeroDRHooks');if type(hooks)=='table'then for _,h in ipairs(hooks)do local ok2,a,b=pcall(h,e,p,n,x);if ok2 and finite(a)and finite(b)then p,n=a,b end end end
  return p,n
 end
end
function M.fightStart(C,id)T.lockKey=nil;T.scholar=false;T.combo=nil;T.comboN=0;T.forceKey=nil;T.noSenzuFight={id=id,at=os.clock()}end
function M.fightEnd(C,id)
 local F=T.noSenzuFight;T.noSenzuFight=nil;if T.scholar then T.scholar=false;C.markDirty()end
 local _=F -- job 1543: SENZUSUZ (full health after a fight without a senzu) removed
end
function M.formChanged(C,from,to)if from~=to and C.on('kefla_double')and C.S.fam=='Kefla'then T.keflaUntil=os.clock()+M.KEFLA_T;C.toast('kefla_double','CIFTE SAIYAN: 3 sn hasar yok','1,.5,.8',2,0)end end
function M.absorb(C,taken,hp,mx)
 if os.clock()<T.keflaUntil and C.on('kefla_double')then C.log('kefla_double',string.format('donusum korumasi: %.4g geri',taken));return taken end
 return 0
end
function M.onHit(C,t,loss)
 local ok,key=pcall(function()return t:GetFullName()end);if not ok then return end
 if fam(C)=='Trunks'and C.on('trunks_combo')then
  if T.combo==key then T.comboN=T.comboN+1 else T.combo=key;T.comboN=1 end
  if T.comboN>=M.COMBO and T.forceKey~=key then T.forceKey=key;C.log('trunks_combo',T.comboN..' isabet -> 6. vurus kritik')end
 end
end
function M.forceCrit(C,t,n)
 if not C.on('trunks_combo')then return false end
 local ok,key=pcall(function()return t:GetFullName()end)
 if ok and T.forceKey==key then T.forceKey=nil;T.comboN=0;C.toast('trunks_combo','KILIC KOMBOSU! garanti kritik','1,.85,.2',1.5,0);return true end
 return false
end
local function teleportBehind(C)
 local pawn=C.S.pawn;local t=pawn and C.lockOf(C.S.actor,pawn);if not t then return false end
 local ok=pcall(function()
  local q=t:K2_GetActorLocation();local F=t:GetActorForwardVector()
  do local P0=pawn:K2_GetActorLocation();if math.abs(q.Z-P0.Z)>6000 or(q.X-P0.X)^2+(q.Y-P0.Y)^2>30000^2 then error('target out of reach (under the world?)')end end -- job 1454: never under the map
  pawn:K2_SetActorLocation({X=q.X-F.X*M.TRANS_BACK,Y=q.Y-F.Y*M.TRANS_BACK,Z=q.Z+40},false,{},true)
  local P=pawn:K2_GetActorLocation();local yaw=math.deg(math.atan(q.Y-P.Y,q.X-P.X))
  pcall(function()pawn:K2_SetActorRotation({Pitch=0,Yaw=yaw,Roll=0},false)end)
 end)
 return ok
end
function M.tick(C,now)
 local S=C.S;local f=fam(C);local a=S.actor
 -- Goku teleport reflex
 if isGoku(S.form)and C.on('goku_transmission')and now>=T.transCd and finite(S.hp)and S.hp>0 and(S.ratioHp or 1)<M.TRANS_LOW and S.fight.on then
  if teleportBehind(C)then T.transCd=now+M.TRANS_CD;C.toast('goku_transmission','ANLIK ISINLANMA REFLEKSI!','.6,.9,1',2,0);C.log('goku_transmission',string.format('can %%%.0f -> kilitli rakibin arkasi',(S.ratioHp or 0)*100))end
 end
 -- Gohan scholar: same lock target for 30 s in a fight
 local sch=false
 if f=='Gohan'and C.on('gohan_scholar')and S.fight.on and S.lock then
  if T.lockKey~=S.lock.key then T.lockKey=S.lock.key;T.lockSince=now end
  sch=now-T.lockSince>=M.SCHOLAR_T
 end
 if sch~=T.scholar then T.scholar=sch;C.markDirty();if sch then C.toast('gohan_scholar',string.format('AKADEMIK DOVUSCU +%%%d',math.floor(M.SCHOLAR_X*100+.5)),'1,.85,.3',2,0);C.log('gohan_scholar','ayni rakip 30 sn -> +%15')end end
 -- Caulifla genius (weaker +20 %), cached so a change re-applies
 local g=(f=='Caulifla'and C.on('caulifla_genius')and C.weaker())and M.GENIUS_X or 0
 if g~=T.genius then T.genius=g;C.markDirty()end
 -- Trunks cooldowns
 _G.GokuHeroCooldownX=(f=='Trunks'and C.on('trunks_traveler'))and .5 or nil
end
function M.damage(C)
 local d=1;local f=fam(C)
 if T.scholar and f=='Gohan'and C.on('gohan_scholar')then d=d*(1+M.SCHOLAR_X)end
 if T.genius>0 and f=='Caulifla'then d=d*(1+T.genius)end
 return d
end
function M.bridge(C,t)
 local S=C.S;local f=fam(C);local a=S.actor;local beam=tonumber(t.beam_x)or 1
 if f=='Vegeta'and C.on('vegeta_finalflash')then local ki,km=tonumber(C.prop(a,'KiMeter')),tonumber(C.prop(a,'KiMeterMaximum'));if finite(ki)and finite(km)and km>0 and ki/km>M.FF_KI then beam=beam*(1+M.FF_X)end end
 t.beam_x=string.format('%.6g',beam)
 if isGoku(S.form)and C.on('goku_kame')then t.kame_charge='1.3';t.kame_full='1.2'end
 if f=='Vegeta'and C.on('vegeta_endure')then t.endure='1'end
 if(f=='Broly'and C.on('broly_unstoppable')and(S.ratioHp or 1)<M.BROLY_LOW)then t.no_react='1'end
 if f=='Kale'and C.on('kale_lostcontrol')and tostring(S.form):find('^VegetaKaleBerserk')then t.en_kale_burst='1'end
 if f=='Caulifla'and C.on('caulifla_genius')and C.stronger()then t.dodge_pen=tostring((tonumber(t.dodge_pen)or 0)-M.GENIUS_DODGE)end
 if f=='Gogeta'and C.on('gogeta_soul')then t.en_gogeta_soul='1'end
 if f=='Vegito'and C.on('vegito_swordkame')then t.en_vegito_wave='1'end
end
return M
