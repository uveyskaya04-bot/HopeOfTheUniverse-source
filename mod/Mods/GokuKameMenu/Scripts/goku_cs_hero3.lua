-- Claude 2026-11-07 job 1398 HERO_PASSIVES3, GokuKameMenu part (goku_combat_skills feature, 50 ms). Switches come from the GokuMod
-- bridge (goku_cs_hero2.state): kame_charge / kame_full, en_kale_burst, en_gogeta_soul, en_vegito_wave (all off when the bridge is stale).
--  KAMEHAMEHA USTASI  charge speed x1.3 (kamehameha.lua, through _G.GokuHeroKameCharge), a Kamehameha fired at full charge
--                     (_G.GokuKameRatio >= 0.999, written by kamehameha.lua) deals +20 % (kamehameha_engine hits only)
--  KONTROL KAYBI      every 5 s a small ki burst: every hostile within 5 m takes 2 rush units (no friends: L.hostiles skips companions
--                     friendly to us; bosses skipped by name / IsBoss flags), at most 8 targets
--  SOUL PUNISHER      every 60 s the next beam hit marks its target for 15 s (Mods/GokuKameMenu/hero_strip.txt): GokuMod sets that
--                     companion's DR passive + N to 0; a native NPC carries no mod buff (logged)
--  KILIC KAMEHAMEHA   a melee hit (locked target within 6 m lost health) splashes 15 % of it to other hostiles within 3 m of the target
local M={BURST_EVERY=5,BURST_R=500,BURST_UNITS=2,BURST_MAX=8,SOUL_CD=60,SOUL_T=15,STRIP='Mods/GokuKameMenu/hero_strip.txt',
 WAVE_X=.15,WAVE_R=300,WAVE_MELEE=600,WAVE_GAP=.3,FULL_X=1.2}
local Hub,L,H2
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local T={burstAt=0,soulCd=0,lockKey=nil,lockHp=nil,waveAt=0}
local function boss(a)
 local n='';pcall(function()n=a:GetFullName()end)
 if n:lower():find('boss',1,true)then return true end
 for _,k in ipairs({'IsBoss','IsBoss?','Boss?','bIsBoss'})do if L.prop(a,k)==true then return true end end
 return false
end
M.boss=boss
local function st()return H2 and H2.state()or{}end
function M.init(h,l)Hub,L=h,l
 local ok,m=pcall(require,'goku_cs_hero2');if not ok or type(m)~='table'or not m.beamHooks then L.log('HERO_PASSIVE3: goku_cs_hero2 v2 yok');return end;H2=m
 table.insert(H2.chargeHooks,function()local x=tonumber(st().kame_charge);return finite(x)and x>0 and x or 1 end)
 table.insert(H2.beamHooks,function(src,target)
  local s=st();local d=1
  if src=='kamehameha_engine'and tonumber(s.kame_full)and finite(rawget(_G,'GokuKameRatio'))and _G.GokuKameRatio>=.999 then d=d*tonumber(s.kame_full)end
  if s.en_gogeta_soul=='1'and H2.isBeam(src)and L.valid(target)and os.clock()>=T.soulCd then
   T.soulCd=os.clock()+M.SOUL_CD
   local nm='';pcall(function()nm=target:GetFullName()end)
   local comp=false;pcall(function()comp=require('kamehameha_mana').companionTagged(target)end)
   pcall(function()local f=io.open(M.STRIP,'w');if f then f:write(nm..'\t'..tostring(os.time()+M.SOUL_T)..'\n');f:close()end end)
   L.toast('@hero2@SOUL PUNISHER! rakibin guclenmeleri 15 sn silindi','.9,.5,1',2.5)
   L.log('HERO_PASSIVE Gogeta SOUL PUNISHER '..nm..(comp and' (yoldas DR 15 sn 0)'or' (native NPC: mod guclenmesi yok)'))
  end
  return d
 end)
end
function M.reset()T.lockKey=nil;T.lockHp=nil end
function M.tick(c)
 if not H2 then return end
 local s=st();local now=c.now
 if s.en_kale_burst=='1'and now>=T.burstAt then T.burstAt=now+M.BURST_EVERY
  local list=L.hostiles(c.pawn,M.BURST_R);local n=0;local u=L.unit(c.pawn)*M.BURST_UNITS
  for _,h in ipairs(list)do if n>=M.BURST_MAX then break end;if not boss(h.a)then L.damage(h.a,u);n=n+1 end end
  if n>0 then L.flash(c.pc,.6,1,.3,.15);L.toast('@hero2@KONTROL KAYBI! ki patlamasi','.5,1,.3',1.2);L.log(string.format('HERO_PASSIVE Kale KONTROL KAYBI burst %d hedef dmg=%.3g',n,u))end
 end
 -- melee splash (Vegito)
 local t=c.locked
 if s.en_vegito_wave=='1'and L.valid(t)then
  local key;pcall(function()key=t:GetFullName()end);local hp=L.hp(t)
  if key and key==T.lockKey and finite(hp)and finite(T.lockHp)and hp<T.lockHp and now>=T.waveAt then
   local d;pcall(function()local P=c.pawn:K2_GetActorLocation();local Q=t:K2_GetActorLocation();d=math.sqrt((P.X-Q.X)^2+(P.Y-Q.Y)^2+(P.Z-Q.Z)^2)end)
   if d and d<=M.WAVE_MELEE then T.waveAt=now+M.WAVE_GAP
    local amt=(T.lockHp-hp)*M.WAVE_X;local Q=t:K2_GetActorLocation();local n=0
    for _,h in ipairs(L.hostiles(c.pawn,M.WAVE_MELEE+M.WAVE_R))do
     if h.a~=t and not boss(h.a)then local dq=math.sqrt((h.at.X-Q.X)^2+(h.at.Y-Q.Y)^2+(h.at.Z-Q.Z)^2);local okk,kk=pcall(function()return h.a:GetFullName()end)
      if dq<=M.WAVE_R and okk and kk~=key then L.damage(h.a,amt);n=n+1 end end
    end
    if n>0 then L.log(string.format('HERO_PASSIVE Vegito KILIC KAMEHAMEHA dalga %d hedef dmg=%.3g',n,amt))end
   end
  end
  T.lockKey=key;T.lockHp=hp
 else T.lockKey=nil;T.lockHp=nil end
end
return M
