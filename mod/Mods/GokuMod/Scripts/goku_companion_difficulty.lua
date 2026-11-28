-- Claude 2026-11-06 job 1350 (user: 'dusman olsun dost olsun butun statlari bizden aliyor ama yapay zekalari savasta cok zayif'):
-- COMPANION_DIFFICULTY - one aggression level for every DB character spawned from the Numpad 3 menu (friends and enemies alike):
-- melee speed (native body time dilation while it fights in melee, only within 3 m - job 1352), dash-in distance / interval, gap
-- between beams (15-25 s x beamScale, never under 15 s for long beams and 0.6 s bursts alike - job 1352), chance that the next beam is
-- a 0.6 s short burst, and the time between Sparking Zero rush attacks. NORMAL = the friend values before job 1350
-- (melee x2, dash from 18 m every 2.5 s, rush every 20-40 s). Saved in Mods/GokuMod/companion_difficulty.txt (KOLAY / NORMAL / ZOR /
-- EFSANE). F1 vanilla mode (_G.GokuVanilla) always plays NORMAL; the saved choice comes back when vanilla mode ends.
local M={FILE='Mods/GokuMod/companion_difficulty.txt',NAMES={'KOLAY','NORMAL','ZOR','EFSANE'},DEFAULT=2,CACHE=2}
M.LEVELS={
 KOLAY ={melee=1.5, dashD=2500,dashEvery=4,  beamScale=1.5, burst=.25,rushMin=30,rushMax=50},
 NORMAL={melee=2,   dashD=1800,dashEvery=2.5,beamScale=1,   burst=.35,rushMin=20,rushMax=40},
 ZOR   ={melee=2.25,dashD=1500,dashEvery=1.8,beamScale=.75, burst=.45,rushMin=10,rushMax=20},
 EFSANE={melee=2.5, dashD=1200,dashEvery=1.2,beamScale=.5,  burst=.55,rushMin=6, rushMax=12},
}
local saved,readAt
local function clock()local ok,t=pcall(os.clock);return ok and t or 0 end
local function load()
 local t=clock();if saved and readAt and t-readAt<M.CACHE and t>=readAt then return saved end;readAt=t
 local v;pcall(function()local f=io.open(M.FILE,'r');if f then v=f:read('*l');f:close()end end)
 v=v and v:upper():match('%u+');saved=M.DEFAULT
 for i,n in ipairs(M.NAMES)do if n==v then saved=i end end
 return saved
end
-- saved index 1..4 (what the menu shows)
function M.index()return load()end
-- the level that plays now: NORMAL while 9 Days vanilla mode is on
function M.name()if _G.GokuVanilla then return M.NAMES[M.DEFAULT]end;return M.NAMES[load()]end
function M.get()local n=M.name();return M.LEVELS[n],n end
function M.labels()local out={};for i,n in ipairs(M.NAMES)do out[i]='ZORLUK: '..n end;return out end
-- Claude 2026-11-07 job 1365 ENEMY_AI_X5 (user: 'AI'in yakin dovus agresifligini bayagi artir en az 5 kat'): enemies and the sparring
--  partner play the level values x AGGRO: dash-in from dashD / 5 (min 4.5 m) every dashEvery / 5 (min 0.3 s), next melee combo after
--  MELEE_GAP / 5 idle (only within the 3 m reach of job 1352); body time dilation (melee) as the level. Friends keep the level values.
-- job 1365 ENEMY_BEAM: 'RAKIP ISIN: ACIK/KAPALI' (Numpad 3) in Mods/GokuMod/companion_enemy_beam.txt (on / off, default on).
M.AGGRO=5
M.MELEE_GAP={KOLAY=2.5,NORMAL=2,ZOR=1.6,EFSANE=1.2}
M.BEAM_FILE='Mods/GokuMod/companion_enemy_beam.txt'
function M.enemy(L)
 local _,n=M.get();L=L or M.LEVELS[n]or M.LEVELS.NORMAL;local k=M.AGGRO;local out={}
 for key,v in pairs(L)do out[key]=v end
 out.dashD=math.max(450,(tonumber(L.dashD)or 1800)/k);out.dashEvery=math.max(.3,(tonumber(L.dashEvery)or 2.5)/k)
 out.meleeGap=(M.MELEE_GAP[n]or 2)/k;out.aggro=k
 return out
end
local beamOn,beamAt
function M.enemyBeam()
 local t=clock();if beamOn~=nil and beamAt and t-beamAt<M.CACHE and t>=beamAt then return beamOn end;beamAt=t
 local v;pcall(function()local f=io.open(M.BEAM_FILE,'r');if f then v=f:read('*l');f:close()end end)
 v=tostring(v or''):lower();beamOn=not(v:find('off',1,true)or v:find('kapali',1,true)or v:match('^%s*0'))
 return beamOn
end
function M.setEnemyBeam(on)
 on=on and true or false;pcall(function()local f=io.open(M.BEAM_FILE,'w');if f then f:write(on and'on'or'off');f:close()end end)
 beamOn=on;beamAt=clock();return on
end
-- Claude 2026-11-07 job 1374 ENEMY_RUSH (user: 'rakip rush kapatma secenegi'): 'RAKIP RUSH: ACIK/KAPALI' (Numpad 3) in
--  Mods/GokuMod/companion_enemy_rush.txt (on / off, default on) - enemies and the sparring partner; friends unchanged.
M.RUSH_FILE='Mods/GokuMod/companion_enemy_rush.txt'
local rushOn,rushAt
function M.enemyRush()
 local t=clock();if rushOn~=nil and rushAt and t-rushAt<M.CACHE and t>=rushAt then return rushOn end;rushAt=t
 local v;pcall(function()local f=io.open(M.RUSH_FILE,'r');if f then v=f:read('*l');f:close()end end)
 v=tostring(v or''):lower();rushOn=not(v:find('off',1,true)or v:find('kapali',1,true)or v:match('^%s*0'))
 return rushOn
end
function M.setEnemyRush(on)
 on=on and true or false;pcall(function()local f=io.open(M.RUSH_FILE,'w');if f then f:write(on and'on'or'off');f:close()end end)
 rushOn=on;rushAt=clock();return on
end
-- Claude 2026-11-08 job 1410b ENEMY_DIFFICULTY_POWER (user 13:02 'zorlukta sadece canlari artiyor hasarlari degil'): the level also
--  gives the Numpad 3 ENEMIES one power factor, the same on health and damage (melee 'Damage', beams / rush / passive bursts =
--  h.stats.damage): KOLAY x0.5, NORMAL x1 (as before), ZOR x2, EFSANE x4. F1 vanilla mode plays NORMAL (x1). Friends and the
--  sparring partner (a friend spawn) keep x1. goku_companions applies it once per stats build (from the player base), so nothing compounds.
-- Claude 2026-11-14 job 1471 (user): ZORLUK = only the AI now; health / damage of the rival come from its form power, GUC %, HASAR AZALTMA
--  and GUC DENGESI. The table stays (x1 for every level) so goku_companions keeps working unchanged.
M.POWER={KOLAY=1,NORMAL=1,ZOR=1,EFSANE=1} -- job 1471 (was KOLAY .5 / NORMAL 1 / ZOR 2 / EFSANE 4, job 1410b)
function M.enemyPower()
 local _,n=M.get();local f=tonumber(M.POWER[n])or 1
 if not(f==f and f>0 and f<math.huge)then f=1 end
 return f,n
end
function M.set(i)
 i=math.max(1,math.min(#M.NAMES,math.floor(tonumber(i)or M.DEFAULT)))
 pcall(function()local f=io.open(M.FILE,'w');if f then f:write(M.NAMES[i]);f:close()end end)
 saved=i;readAt=clock();return M.NAMES[i]
end
return M
