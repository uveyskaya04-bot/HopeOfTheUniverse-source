-- Claude 2026-11-05 job 760 FIGHT (user 23:53/23:59): one place that follows the fight from goku_tempo.comparison (locked / strongest
-- enemy within range, PR = sqrt(maxHP * best damage) for both sides):
--  * RIVAL_LABEL  top-right "RAKIP: %40" (weaker) / "RAKIP: x12" (stronger); off with Mods/GokuKameMenu/rival_label.txt = off
--  * TAUNTS       request file Mods/GokuVisualPreview/taunt_request.txt "<seq> weak|strong|victory" (GokuVisualPreview plays the line):
--                 on a new target and then every 25-45 s; enemy <= 75 % of us -> weak (mocking), enemy stronger than us -> strong
--  * FIGHT_STATE  Mods/GokuKameMenu/fight_state.txt "<inFight 0|1> <secondsInFight> <enemy/me or ->" every 1 s (GokuMod reads it)
--  * SUMMARY      fight = a comparison exists; it ends 12 s after the last one; fights of 15 s or more show SAVAS OZETI
-- job 900 WORLD: goku_world_kame (Ctrl+4 scouter label, weak targets flee / beg, strong ones taunt) runs from this tick.
local okW,World=pcall(require,'goku_world_kame');if not okW then World=nil end
local M={LABEL_FILE='Mods/GokuKameMenu/rival_label.txt',TAUNT_FILE='Mods/GokuVisualPreview/taunt_request.txt',STATE_FILE='Mods/GokuKameMenu/fight_state.txt',
 DODGE_FILE='Mods/GokuVisualPreview/instinct_stats.txt',END_AFTER=12,MIN_FIGHT=15,WEAK=.75}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local log=function()end
local fight,seq=nil,0
local labelOn,labelCheck=true,-99
local function readLine(path)local f=io.open(path,'r');if not f then return nil end;local s=f:read('*l');f:close();return s end
local function write(path,s)local f=io.open(path,'w');if f then f:write(s);f:close()end end
do local s=readLine(M.TAUNT_FILE);seq=tonumber(s and s:match('^(%d+)'))or 0 end
function M.fmtRatio(r) -- r = enemy / me
 if not finite(r)or r<=0 then return nil end
 if r<1 then return string.format('RAKIP: %%%d',math.max(1,math.floor(r*100+.5)))end
 if r>=1e6 then return string.format('RAKIP: x%.2e',r)end
 local s=string.format('%.3g',r);return'RAKIP: x'..s
end
function M.tauntKind(r)if not finite(r)then return end;if r<=M.WEAK then return'weak'end;if r>1 then return'strong'end end
-- job 1120 shelved them, job 1230 (user 23:03) brought them back: power-based weak/strong taunts of OUR hero; they play only if Mods/GokuKameMenu/taunts.txt starts with "on" (victory stays)
local tauntOn,tauntAt=false,-99
local function powerTauntsOn()local t=os.clock();if t-tauntAt>2 then tauntAt=t;local v=readLine('Mods/GokuKameMenu/taunts.txt');tauntOn=not(v~=nil and v:lower():match('^%s*off')~=nil)end;return tauntOn end -- job 1230 (user 23:03): our hero's power taunts are back ON by default; only 'off' stops them
M.powerTauntsOn=powerTauntsOn
local function taunt(kind)if not kind then return end;if kind~='victory'and not powerTauntsOn()then return end;seq=seq+1;write(M.TAUNT_FILE,seq..' '..kind);log('FIGHT taunt '..kind)end
local function hpOf(a)
 if not valid(a)then return end
 for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then return v end end
end
local function dodges()local s=readLine(M.DODGE_FILE);return tonumber(s and s:match('^(%d+)'))or 0 end
local function formNow()local ok,f=pcall(function()return require('special_beams').form()end);return ok and f or nil end
local function clock(t)local s=math.floor(t+.5);return string.format('%d:%02d',math.floor(s/60),s%60)end
local function short(n)
 if not finite(n)then return'0'end
 if n>=1e12 then return string.format('%.2e',n)elseif n>=1e9 then return string.format('%.1fB',n/1e9)elseif n>=1e6 then return string.format('%.1fM',n/1e6)elseif n>=1e3 then return string.format('%.1fK',n/1e3)end
 return tostring(math.floor(n))
end
local function summary(f)
 local dur=f.last-f.start
 local forms={};for _,n in ipairs(f.formOrder)do forms[#forms+1]=(n:gsub('^Vegeta',''):gsub('^Broly','Broly '))end
 local lines={'SAVAS OZETI','Sure: '..clock(dur),'Verilen hasar: '..short(f.dmg),'Yenilen dusman: '..f.kills,
  'Kacinilan saldiri: '..math.max(0,dodges()-f.dodge0),'Formlar: '..(#forms>0 and table.concat(forms,', ')or'-')}
 local A=package.loaded['goku_achievements'];if A and A.recentAt and A.recentAt>=f.startClock then lines[#lines+1]='Basarim: '..tostring(A.recent)end
 pcall(function()require('goku_toast').panel(table.concat(lines,'\n'),8)end)
 log('FIGHT summary '..table.concat(lines,' | '))
end
-- job 810 STATS: all-time totals in Mods/GokuKameMenu/fight_stats.txt ("fights N", "longest S", "damage D", "kills K")
M.STATS_FILE='Mods/GokuKameMenu/fight_stats.txt'
function M.readStats()
 local t={fights=0,longest=0,damage=0,kills=0}
 local f=io.open(M.STATS_FILE,'r');if f then for l in f:lines()do local k,v=l:match('^(%a+)%s+([%d%.eE%+%-]+)');if k and t[k]and tonumber(v)then t[k]=tonumber(v)end end;f:close()end
 return t
end
local function saveStats(f)
 local t=M.readStats();local dur=f.last-f.start
 t.fights=t.fights+1;if dur>t.longest then t.longest=dur end;t.damage=t.damage+(f.dmg or 0);t.kills=t.kills+(f.kills or 0)
 write(M.STATS_FILE,string.format('fights %d\nlongest %.0f\ndamage %.6g\nkills %d\n',t.fights,t.longest,t.damage,t.kills))
end
local function tick()
 local now=os.clock()
 local T=package.loaded['goku_tempo'];local c=T and T.comparison
 local r=c and finite(c.enemy)and finite(c.player)and c.player>0 and c.enemy/c.player or nil
 -- label
 if now-labelCheck>2 then labelCheck=now;labelOn=(readLine(M.LABEL_FILE)or''):match('off')==nil end
 local wl;if World then local ok,v=pcall(World.label,c,r,now);if ok then wl=v end end -- job 900 scouter
 pcall(function()require('goku_toast').label(wl or(labelOn and c and M.fmtRatio(r))or nil)end)
 if World then pcall(World.tick,c,r,now)end -- job 900 flee / taunt
 -- Claude 2026-11-18 job 1534 STALE_HANDLE (crash 18.11 13:33:11, right after 'FIGHT taunt weak'): the previous target was kept in
 --  fight.actor and only read again when the target changed (valid(fight.actor) on an enemy that had died ~40 s earlier and could be
 --  freed by the GC). Now it is checked every tick (250 ms) and dropped at the first invalid answer; after a pause (> 1 s) it is dropped.
 if fight and fight.actor~=nil then
  if fight.seenAt and(now-fight.seenAt>1 or now<fight.seenAt)then fight.actor=nil;fight.gone=nil
  elseif not valid(fight.actor)then fight.actor=nil;fight.gone=true end
 end
 if fight then fight.seenAt=now end
 if c then
  if not fight then fight={start=now,startClock=now,last=now,dmg=0,kills=0,forms={},formOrder={},dodge0=dodges(),nextTaunt=now+math.random(25,45),killed={}};log('FIGHT start')end
  fight.last=now
  if c.target~=fight.target then fight.target=c.target;fight.nextTaunt=now+math.random(25,45);taunt(M.tauntKind(r))
  elseif now>=fight.nextTaunt then fight.nextTaunt=now+math.random(25,45);taunt(M.tauntKind(r))end
  local a=c.actor;local hp=hpOf(a);local key=valid(a)and a:GetFullName()or nil
  if key and key==fight.actorKey then fight.actor=a -- job 1534: the fresh handle of the same target
   if hp and fight.hp and hp<fight.hp then fight.dmg=fight.dmg+(fight.hp-hp)end
   if hp and hp<=0 and not fight.killed[key]then fight.killed[key]=true;fight.kills=fight.kills+1 end
  else
   if fight.actorKey and not fight.killed[fight.actorKey]and fight.hp and fight.maxSeen and fight.hp<=fight.maxSeen*.2 and fight.gone==true then fight.kills=fight.kills+1;fight.killed[fight.actorKey]=true end
   fight.actorKey=key;fight.actor=a;fight.maxSeen=hp;fight.gone=nil;fight.seenAt=now
  end
  fight.hp=hp;if hp and(not fight.maxSeen or hp>fight.maxSeen)then fight.maxSeen=hp end
 elseif fight then
  if fight.actorKey and not fight.killed[fight.actorKey]and fight.hp and fight.maxSeen and fight.hp<=fight.maxSeen*.2 and fight.gone==true then fight.kills=fight.kills+1;fight.killed[fight.actorKey]=true end
  if now-fight.last>=M.END_AFTER then
   if fight.last-fight.start>=M.MIN_FIGHT then pcall(summary,fight);taunt('victory')end
   pcall(saveStats,fight)
   log('FIGHT end');fight=nil
  end
 end
 if fight and now-(fight.formAt or 0)>=1 then fight.formAt=now;local fm=formNow();if fm and not fight.forms[fm]then fight.forms[fm]=true;fight.formOrder[#fight.formOrder+1]=fm end end
 if now-(M.stateAt or 0)>=1 then M.stateAt=now
  write(M.STATE_FILE,(fight and'1'or'0')..' '..(fight and math.floor(now-fight.start)or 0)..' '..(r and string.format('%.6g',r)or'-'))
 end
end
M.tick=tick
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 if World then pcall(World.start,log)end
 require('goku_travel_guard').loop(250,function()local ok,why=pcall(tick);if not ok then log('FIGHT tick: '..tostring(why))end end)
end
return M
