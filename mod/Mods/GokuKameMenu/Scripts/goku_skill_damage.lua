-- Claude 2026-11-23 job 2420 SKILL_DMG (user 00:12 'hepsini 10 kat zayiflat'): ONE damage factor for every player skill the mod adds.
--  Default x0.1 (10 x weaker). Identical copy in GokuKameMenu/Scripts and GokuMod/Scripts (two Lua states, one file):
--  Mods/GokuKameMenu/skill_damage.txt = plain factor (x0.01 - x10); no file / bad value = M.SKILL_DMG. Read again every 1 s.
--  Applied ONCE at the source of each formula (the amount, the log and the damage popup all carry it):
--   GokuKameMenu kamehameha_engine b.damage (Kamehameha + every special beam: Final Flash x5, Big Bang x4, Final Kamehameha x3, Galick,
--   Gigantic / mouth beam, SBC ...), kamehameha_detonation release blast, goku_rush blow, goku_cs_lib L.unit (GENKIDAMA, KARSI SALDIRI,
--   Kale patlamasi, FORM BITIRICI taban), dbsz_avatar heavyHit (DBSZ vuruslari), goku_colossal written projectile Damage;
--   GokuMod goku_companion_duo player beam (CIFT SALDIRI). kamehameha_mana.damage itself is NOT scaled (no double application).
--  Not scaled: native attacks, companions / Numpad 3 rival / Shenron rival, NPC difficulty, passives' percentages, %-of-health hits.
local M={SKILL_DMG=0.1,MIN=0.01,MAX=10,FILE='Mods/GokuKameMenu/skill_damage.txt',REREAD=1}
M.DEFAULT=M.SKILL_DMG
local cache,readAt=nil,-1e9
local function clean(v)
 v=tonumber(v);if not v or v~=v or v==math.huge or v==-math.huge or v<=0 then return nil end
 return math.max(M.MIN,math.min(M.MAX,v))
end
function M.parse(s)
 if type(s)~='string'then return nil end
 local t=s:match('^%s*[xX]?%s*([%d%.,]+)');if not t then return nil end
 return clean((t:gsub(',','.')))
end
function M.factor()
 local now=os.clock()
 if cache and now>=readAt and now-readAt<M.REREAD then return cache end
 readAt=now;local v
 pcall(function()local f=io.open(M.FILE,'r');if f then v=M.parse(f:read('*a'));f:close()end end)
 cache=v or clean(M.SKILL_DMG)or 1;return cache
end
function M.scale(x)
 if type(x)~='number'or x~=x then return x end
 return x*M.factor()
end
function M.set(x)
 x=clean(x);if not x then return false end
 local s=string.format('%.4f',x):gsub('0+$',''):gsub('%.$','')
 local f=io.open(M.FILE,'w');if not f then return false end
 f:write(s..'\n');f:close();cache=x;readAt=os.clock();return true
end
function M.reload()cache=nil;readAt=-1e9 end
return M
