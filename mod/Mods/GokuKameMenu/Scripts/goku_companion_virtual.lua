-- Claude 2026-11-14 job 1491 VIRTUAL_STATS (user: 'CC Goku'yken Omni God Vegeta spawnladim, ondan milyonlarca kat gucluydum'): the GokuKameMenu
--  side of the Numpad 3 companions' virtual stats. GokuMod keeps every companion's game values (Health / HealthMax / Damage) <= 3e38 but
--  computes the TRUE power like the player's (Lua doubles, uncapped): virtual = game value x k. It publishes k per companion in
--  Mods/GokuMod/companion_virtual_live.txt ('stamp <os.time>' + '<full name>\t<k health>\t<k damage>', rows only for k > 1, rewritten
--  every second while such a companion lives; older than 5 s = no row). Used here by kamehameha_mana api.damage (every hit of ours on a
--  companion is divided by its k: the hit removes the same SHARE of its health as of an uncapped one), goku_cs_punch (power ratio of a
--  companion attacker / target) and goku_tempo (the power comparison of the lock-on target).
local M={FILE='Mods/GokuMod/companion_virtual_live.txt',STALE=5}
local rows,at={},-1e9
local function read()
 local now=os.clock();if now-at<.25 and now>=at then return rows end;at=now
 local t={};local stamp
 pcall(function()local f=io.open(M.FILE,'r');if not f then return end
  for line in f:lines()do local n,a,b=line:match('^(.-)\t([^\t]+)\t?([^\t]*)$');if n=='stamp'then stamp=tonumber(a)elseif n and n~=''then t[n]={k=tonumber(a)or 1,kd=tonumber(b)or 1}end end;f:close()end)
 if not(stamp and math.abs(os.time()-stamp)<=M.STALE)then t={}end
 rows=t;return t
end
M.read=read
local function sane(k)return(type(k)=='number'and k==k and k>=1 and k<math.huge)and k or 1 end
-- health scale, damage scale of an actor (1, 1 for anything that is not a capped companion)
function M.of(a)
 local t=read();if next(t)==nil then return 1,1 end
 local ok,n=pcall(function()return a:GetFullName()end);if not ok or not n then return 1,1 end
 local r=t[n];if not r then return 1,1 end
 return sane(r.k),sane(r.kd)
end
-- a hit amount of ours (player scale) -> the native amount for this target
function M.into(a,amount)local k=M.of(a);if k==1 then return amount end;return amount/k end
return M
