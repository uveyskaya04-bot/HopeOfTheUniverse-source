-- Claude 2026-11-05 job 763 (user 00:03 'hepsini yap'): FUN v1 for GokuMod. Every feature is pcall-guarded and can be switched off
-- with Mods/GokuMod/fun_<feature>.txt containing 'off' (features: commands, rage, cover, hidden, dummy, dragonballs).
--  commands    Numpad 7 cycles the friends' order: TAKIP (follow) / BEKLE (stay) / SALDIR (attack far threats) / KORU (only near me)
--  rage        losing >= 30 % max health within 3 s -> 10 s OFKE (power x2 through the form refresh path), at most once a minute
--  cover       while our transformation clip plays, the nearest friend steps between us and the nearest enemy (once per transform)
--  hidden      once per fight: Broly fighting > 5 min -> Full Power SSJ; Goku family at <= 1 % health -> UI (even when locked)
--  dummy       Numpad 8 spawns one frozen training dummy 8 m ahead (huge health); its damage per second is shown every 2 s
--  dragonballs 7 orange balls on open-world planets; collect within 4 m; 7 = Shenron, wish with keys 1 / 2 / 3 for 15 s
-- Claude 2026-11-05 job 776 (user 09:01): RAGE only counts real damage (max health steady, 5 s quiet after a form / max change);
--  hidden forms shelved (default off; re-enable with Mods/GokuMod/fun_hidden.txt = on); dragon balls flash every 30 s with
--  NS_Fx_Galaxy04 + a point light (radius by distance, max 15 m), no spots in water, the 7 balls come back 1 h after a wish;
--  ZENKAI (Saiyan passive, job 793 user 10:42/10:53): health fell below 20 % of max (real damage), we survived and healed to 100 % -> +25 % for good (Mods/GokuMod/zenkai.txt,
--  capped at 1e12 against float overflow; off: Mods/GokuMod/fun_zenkai.txt = off).
--  SENZU (job 830, user 12:19): one bean at a time on open-world land, next one 30 min after a pickup; H = full health + Ki;
--  counts for Zenkai only when the low-health phase is already confirmed (Mods/GokuMod/senzu.txt; off: fun_senzu.txt = off).
--  WORLD (job 900, user 14:11): goku_world_fun.lua (Ctrl+1 isinlanma, Ctrl+2 ucan bulut, Ctrl+3 kapsul, kostum parcasi, fan replikleri,
--  savas hasari) runs from here with these helpers. ZENKAI_BLOCK (contract with Kaioken): while zenkai_block.txt "1 <unix until>" /
--  _G.GokuZenkaiBlockUntil is in the future, health loss is ignored by Zenkai / rage and the low-health state is cleared.
-- Claude 2026-11-07 job 1363 ZENKAI_NOFORM (user: 'formlarla can artinca zenkai boost almiyayim'): health that comes back through a
--  form change (transform, fusion, F1/F3, P vanilla), a refilling max-health change or a travel / reload never grants Zenkai: it disarms.
-- Claude 2026-11-07 job 1376 ZENKAI_STATS (user: 'zenkai boost bu 7 stati artirsin'): the 7 stats of the stats page carry the Zenkai
--  (goku_zenkai_stats.lua: Zenkai-free base x Zenkai, ledger zenkai_stats.txt); the FUN multiplier is divided by the factor the stats
--  carry, so the total stays = Zenkai. P vanilla / Zenkai off: Zenkai-free stats, multiplier as before.
local M={}
local Travel=require('goku_travel_guard')
local UEHelpers=require('UEHelpers')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function num(v)v=tonumber(v);if v and v==v and math.abs(v)<math.huge then return v end end
local function readLine(path)local f=io.open(path,'r');if not f then return nil end;local v=f:read('*l');f:close();return v end
local function writeLine(path,v)local f=io.open(path,'w');if f then f:write(tostring(v));f:close()end end
local DEFAULT_OFF={hidden=true} -- job 776: shelved features need the file to say 'on'
-- Claude 2026-11-19 job 1571 ON_CACHE (scan 19.11d, perf): the 250 ms loop asked on() ~7 times per round (one file open each, ~28 / s);
--  the answer is now kept for 1 s per feature (a switch file change applies within 1 s).
local onCache,onAt={},{}
local function on(feature)
 local now=os.clock();local t=onAt[feature]
 if t and now-t<1 and now>=t then return onCache[feature]end
 local v=readLine('Mods/GokuMod/fun_'..feature..'.txt');local r
 if DEFAULT_OFF[feature]then r=v~=nil and v:match('^%s*on')~=nil else r=not(v and v:match('^%s*off'))end
 onCache[feature]=r;onAt[feature]=now;return r end
local function toast(text,r,g,b,sec)
 local f=io.open('Mods/GokuKameMenu/toast.txt','a');if not f then return end
 f:write(string.format('%s|%.2f,%.2f,%.2f|%d\n',text,r or 1,g or 1,b or 1,sec or 3));f:close()
end
M.toast=toast
local function dist2(a,b)local dx,dy,dz=a.X-b.X,a.Y-b.Y,a.Z-b.Z;return dx*dx+dy*dy+dz*dz end
local function fight()
 local s=readLine('Mods/GokuKameMenu/fight_state.txt');if not s then return false,0 end
 local a,b=s:match('^(%d)%s+([%d%.]+)');return a=='1',tonumber(b)or 0
end

-- FUN_POWER: main.lua multiplies the form growth factor by _G.GokuFunPower; boosts are {factor,untilClock}
local boosts={}
local ZENKAI_FILE,ZENKAI_CAP='Mods/GokuMod/zenkai.txt',1e12
local zenkai=math.max(1,math.min(ZENKAI_CAP,tonumber(readLine(ZENKAI_FILE)or'')or 1))
local ZStats=(function()local ok,m=pcall(require,'goku_zenkai_stats');if ok then return m end;print('[GokuMod] ZENKAI_STATS modul: '..tostring(m)..'\n')end)() -- job 1376
local function refreshPower()
 local zk=on('zenkai')and zenkai or 1;_G.GokuFunPowerParts={zenkai=zk} -- job 1393 COMPANION_POWER: full Zenkai for the companions
 local m=zk/(ZStats and ZStats.carried()or 1)*(_G.GokuTreasurePower or 1)*(_G.GokuQuestPower or 1)*(_G.GokuShenronPower or 1)*(_G.GokuMercyPower or 1);local now=os.clock();local keep={} -- job 900 treasure pieces; job 1513 Shenron permanent power
 for _,b in ipairs(boosts)do if now<b.untilAt then m=m*b.factor;keep[#keep+1]=b end end
 boosts=keep;_G.GokuFunPower=m
end
local function boost(factor,seconds,label)boosts[#boosts+1]={factor=factor,untilAt=os.clock()+seconds,label=label};refreshPower()end
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then zenkai=math.max(1,math.min(ZENKAI_CAP,tonumber(readLine(ZENKAI_FILE)or'')or 1));boosts={};refreshPower()end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot

local function player(api)
 local pc=UEHelpers.GetPlayerController();if not valid(pc)then return end
 local pawn=pc:K2_GetPawn();if not valid(pawn)then return end
 local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
 return pc,pawn,owner
end
local function health(owner)
 local hp,max=num(prop(owner,'HealthPlayer')),num(prop(owner,'HealthMaximumPlayer'))
 if hp and max and max>0 then return hp,max end
end
local function lockTarget(pawn,owner)
 local t=prop(owner,'LockONActor');if not valid(t)then t=prop(pawn,'LockONActor')end
 if valid(t)then local h=num(prop(t,'Health'))or num(prop(t,'HealthAI'));if not h or h>0 then return t end end
end

function M.start(api)
 local log=function(s)api.log('FUN '..s)end
 -- Shenron / hidden-form lock bypass (FormUnlocks.allowed is looked up at call time by main.lua)
 local FU=api.formUnlocks;local origAllowed=FU.allowed
 -- Claude 2026-11-15 job 1507 SHENRON_ONE_FORM (user-approved): wish 1 = the NEXT locked form of the CURRENT hero, one at a time.
 --  Granted forms: Mods/GokuMod/shenron_forms.txt (one form name per line, survives restarts). The old all-forms flag
 --  shenron_unlock.txt 'on' is not honoured any more; a wish made with it is converted once into one form (legacyTick).
 local SF='Mods/GokuMod/shenron_forms.txt';local granted={};local sfExists=false
 do local f=io.open(SF,'r');if f then sfExists=true;for l0 in f:lines()do local l=l0:match('^%s*(.-)%s*$')or'';if l~=''and l:sub(1,1)~='#'then granted[l]=true end end;f:close()end end
 local legacy=(not sfExists)and readLine('Mods/GokuMod/shenron_unlock.txt')=='on'
 pcall(function()require('goku_save_slot').onChange(function(ph)if ph~='after'then return end;granted={};sfExists=false;local f=io.open(SF,'r');if f then sfExists=true;for l0 in f:lines()do local l=l0:match('^%s*(.-)%s*$')or'';if l~=''and l:sub(1,1)~='#'then granted[l]=true end end;f:close()end;legacy=(not sfExists)and readLine('Mods/GokuMod/shenron_unlock.txt')=='on' end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
 local DIS={};for _,r in ipairs(api.forms or{})do if type(r)=='table'and r.name and r.disabled then DIS[r.name]=true end end
 FU.allowed=function(name,...)
  if api.forceOnce then return true,0 end
  if granted[name]and not DIS[name]then local ok,n=origAllowed(name,...);if ok then return ok,n end;return true,0 end
  return origAllowed(name,...)
 end
 local function heroFam()local fam;pcall(function()fam=api.familyOf(api.currentForm()or'Base')end);if fam==nil then fam='Goku'end;return fam end
 local function famOf(name)local f;pcall(function()f=api.familyOf(name)end);return f end
 local function nextForm(fam)
  local req=FU.required or{};local list={}
  for i,r in ipairs(api.forms or{})do
   if type(r)=='table'and type(r.name)=='string'and not r.disabled and req[r.name]~=nil and famOf(r.name)==fam then
    local ok,yes=pcall(FU.allowed,r.name)
    if ok and not yes then list[#list+1]={r=r,i=i,lvl=tonumber(req[r.name])or 0,p=tonumber(r.tierMultiplier)or tonumber(r.multiplier)or 0}end
   end
  end
  table.sort(list,function(a,b)if a.lvl~=b.lvl then return a.lvl<b.lvl end;if a.p~=b.p then return a.p<b.p end;return a.i<b.i end)
  return list[1]and list[1].r,#list
 end
 local function grant(name)
  if name then granted[name]=true end;local f=io.open(SF,sfExists and'a'or'w')
  if f then if not sfExists then f:write('# job 1507 Shenron form wishes: one unlocked form name per line\n')end;if name then f:write(name..'\n')end;f:close();sfExists=true end
 end
 local function formTitle(r)return tostring(r.title or r.name)end
 local function wishForm()
  -- Claude 2026-11-18 job 1539 FORM_MASTERY (ACIK): wish 1 / tournament form reward = +1 mastery level on the current form (Base or a
  --  complete form -> the first open, incomplete form of the hero); nothing to train or another hero -> the old next-form wish
  do local FM=package.loaded['goku_form_mastery'];if type(FM)=='table'and FM.wish then local cur;pcall(function()cur=api.currentForm()end)
   local okW,r=pcall(FM.wishBuff or FM.wish,cur or'Base');if okW and type(r)=='table'then log('SHENRON mastery '..tostring(r.mastery));return r end end end -- Claude 2026-11-22 job 2185 MASTERY_BUFF: the 5 min x1.5 mastery speed instead of +1 level
  local fam=heroFam();local r,n=nextForm(fam)
  if not r then return nil,fam..' all open'end
  grant(r.name);log('SHENRON form '..fam..' -> '..r.name..' (lvl '..tostring((FU.required or{})[r.name])..', '..tostring(n-1)..' left locked)')
  return r
 end
 local function legacyTick()
  if not legacy then return end;if not api.currentForm()then return end
  legacy=false;local r,why=wishForm()
  if r then toast('DILEK KABUL: '..formTitle(r)..' formu acildi!',1,.85,.2,6)else grant(nil);log('SHENRON legacy: '..tostring(why))end
 end
 -- Claude 2026-11-15 job 1511 SHENRON_WISH45 / job 1513 SHENRON_POWER: wish 5 rival + armour helpers + the permanent power bonus (M.SR)
 do local okR,m=pcall(require,'goku_shenron_rival');if okR then local okS,e=pcall(m.start,{api=api,log=api.log,toast=toast,refresh=refreshPower, -- job 1516: tournament rewards + dragon crystals
   rewardForm=function()local r=wishForm();return r and(r.mastery or formTitle(r))end, -- job 1539: mastery text when FORM USTALIGI is on
   rewardCostume=function()local okL,CL=pcall(require,'goku_costume_lock');if not okL then return nil end;local fam;pcall(function()fam=api.familyOf(api.currentForm()or'Base')end);if fam=='Black'or fam==nil then fam='Goku'end
    local e=CL.randomUnlock(nil,fam);return e and(tostring(e.hero)..' - '..tostring(e.title))end,
   nextLevel=function()local r=nextForm(heroFam());return r and(FU.required or{})[r.name]end});if okS then M.SR=m else log('SHENRON_RIVAL start '..tostring(e))end
  else log('SHENRON_RIVAL modul '..tostring(m))end end
 local Companions;pcall(function()Companions=require('goku_companions')end)
 local function friends()
  local core=_G.GokuDebugCore;local comp=core and core.companions;local out={}
  if comp and comp.list then for _,e in ipairs(comp.list())do if e.friend and valid(e.actor)then out[#out+1]=e end end end
  return out
 end

 -- 1 COMMANDS ------------------------------------------------------------------------------------------------------------------
 local ORDER={'follow','wait','attack','guard'};local TEXT={follow='TAKIP',wait='BEKLE',attack='SALDIR',guard='KORU'}
 do local v=readLine('Mods/GokuMod/companion_command.txt');if TEXT[v or'']and Companions then Companions.COMMAND=v end end
 pcall(function(f)return require('goku_keybinds').reg('companionCmd',f)end,function()Travel.queue(function()pcall(function() -- CLAUDE 2650 KEYBINDS (no file = Numpad 7)
  if not on('commands')or not Companions then return end
  local cur=Companions.COMMAND or'follow';local n='follow';for i,v in ipairs(ORDER)do if v==cur then n=ORDER[i%#ORDER+1]end end
  Companions.COMMAND=n;writeLine('Mods/GokuMod/companion_command.txt',n)
  toast('YOLDAS EMRI: '..TEXT[n]..(#friends()==0 and' (yoldas yok)'or''),.4,.85,1,3);log('COMMAND '..n)
 end)end)end)

 -- 2..4, 6 tick state
 local hpHist={};local rageAt=-999;local coverDone=false;local wasTransforming=false
 local hidden={fightId=0,done={}};local wasFight=false
 local dummy={};local balls={world=nil,list={},spawnAt=nil,wishUntil=nil}

-- job 776 REAL_DAMAGE: a health drop only counts while max health is steady (1 %) and no form / max change happened in the last 5 s
 local samp={quietUntil=0}
 local function sampleDamage(owner,now)
  local hp,max=health(owner);if not hp then return 0 end
  local form;pcall(function()form=api.currentForm()end)
  if not samp.max or math.abs(max-samp.max)>samp.max*.01 or form~=samp.form then samp.quietUntil=now+5 end
  local dmg=0
  if samp.hp and now>=samp.quietUntil and hp<samp.hp then dmg=samp.hp-hp end
  samp.hp,samp.max,samp.form=hp,max,form
  return dmg,hp,max
 end
 local zen={active=false,lost=0,max=nil,low=false}
 -- job 1363 ZENKAI_NOFORM: armed / pending Zenkai is cancelled by a form change, by a max-health change (> 1 %, not the FUN power
 -- factor of rage / Shenron / Zenkai) that raises the health ratio by > 5 points within 2 s, by a > 5 point refill while the
 -- transformation clip plays, and by travel / reload. Same-form recovery
 -- (senzu, regen, charge regen, reserve) still counts.
 local zf={}
 local function zenDisarm(why)if zen.low or zen.cand then zen.low=false;zen.cand=nil;log('ZENKAI disarmed ('..why..')')end end
 local function zenNoForm(hp,max,now,tr)
  local form=tostring(samp.form);local fp=tonumber(_G.GokuFunPower)or 1;local r=hp/max
  if zf.fp and math.abs(fp-zf.fp)>math.abs(zf.fp)*1e-6 then zf.fpAt=now end
  if zf.max and math.abs(max-zf.max)>zf.max*.01 and now-(zf.fpAt or -99)>3 then
   if not zf.maxAt or now-zf.maxAt>2 then zf.mFrom,zf.rFrom=zf.max,zf.r end
   zf.maxAt=now
  end
  if zf.form and form~=zf.form then zenDisarm('form change '..zf.form..' -> '..form)
  elseif tr and zf.r and r>zf.r+.05 then zenDisarm(string.format('transform refill %.0f %% -> %.0f %% (%s)',zf.r*100,r*100,form))
  elseif zf.maxAt and now-zf.maxAt<=2 and zf.rFrom and r>zf.rFrom+.05 then
   zenDisarm(string.format('max health change %.3g -> %.3g refilled %.0f %% -> %.0f %%',zf.mFrom,max,zf.rFrom*100,r*100));zf.maxAt=nil
  end
  zf.form,zf.max,zf.r,zf.fp=form,max,r,fp
 end
 Travel.listen(function()zenDisarm('travel / reload');zf={}end)
 -- job 900 ZENKAI_BLOCK (contract with Kaioken, job 860): Mods/GokuMod/zenkai_block.txt = "1 <unix until>" and/or _G.GokuZenkaiBlockUntil
 -- (unix seconds); while os.time() < until, health loss is not counted and any low-health / candidate state is cleared.
 local blk={at=-1,untilAt=0}
 local function zenkaiBlocked()
  local t=os.time();local now=os.clock()
  if now-blk.at>=.5 then blk.at=now;blk.untilAt=0
   local s=readLine('Mods/GokuMod/zenkai_block.txt');local on1,u=(s or''):match('^%s*(%d)%s+(%d+)')
   if on1=='1'then blk.untilAt=tonumber(u)or 0 end
  end
  local g=tonumber(_G.GokuZenkaiBlockUntil)
  return t<blk.untilAt or(g~=nil and t<g)
 end
 local function damageTick(owner,now)
  if zenkaiBlocked()then samp.quietUntil=math.max(samp.quietUntil,now+1);zen.cand=nil;zen.low=false end -- job 900 ZENKAI_BLOCK (Kaioken drain)
  local dmg,hp,max=sampleDamage(owner,now);if not hp then return end
  -- RAGE: >= 30 % of max health as real damage within 3 s
  if on('rage')then
   if dmg>0 then hpHist[#hpHist+1]={t=now,d=dmg}end
   while hpHist[1]and now-hpHist[1].t>3 do table.remove(hpHist,1)end
   local sum=0;for _,h in ipairs(hpHist)do sum=sum+(h.d or 0)end
   if hp>0 and sum>=max*.30 and now-rageAt>60 then
    rageAt=now;hpHist={};boost(2,10,'rage')
    toast('OFKE! 10 sn boyunca guc x2',1,.15,.1,4);log(string.format('RAGE real damage %.3g in 3 s of max %.3g',sum,max))
    pcall(function()owner:CameraShake(1.0)end)
   end
  end
  -- ZENKAI (job 793c, user 10:53): health falls below 20 % of max through real damage (confirmed after 5 quiet seconds: no form /
  -- max-health change, no transformation), we stay alive, and when health is back at 100 % all stats grow by 25 % for good.
  if on('zenkai')then
   local tr=false;pcall(function()tr=api.transforming()end)
   zenNoForm(hp,max,now,tr) -- job 1363 ZENKAI_NOFORM
   if hp<=0 then zen.low=false;zen.cand=nil
   else
    if tr or now<samp.quietUntil then zen.cand=nil
    elseif dmg>0 and hp<max*(tonumber(rawget(_G,'GokuZenkaiLow'))or .20)and not zen.low and not zen.cand then zen.cand={t=now,max=max}end
    if zen.cand and not zen.low and now-zen.cand.t>=5 then
     if samp.quietUntil<=zen.cand.t and math.abs(max-zen.cand.max)<=zen.cand.max*.01 then zen.low=true;log(string.format('ZENKAI health below 20 %% confirmed (%.3g of %.3g)',hp,max))end
     zen.cand=nil
    end
    if zen.low and not tr and now>=samp.quietUntil and hp>=max*.999 then
     zen.low=false
     zenkai=math.min(ZENKAI_CAP,zenkai*1.25);writeLine(ZENKAI_FILE,string.format('%.17g',zenkai));refreshPower()
     toast(string.format('ZENKAI! TUM GUC +%%25 (toplam x%.4g)',zenkai),1,.8,.2,6)
     log(string.format('ZENKAI full health again -> x%.6g',zenkai))
     pcall(function()local f=io.open('Mods/GokuMod/zenkai_log.txt','a');if f then f:write(os.date('%Y-%m-%d %H:%M:%S')..' x'..string.format('%.6g',zenkai)..'\n');f:close()end end) -- job 810 stats
    end
   end
  end
 end
 local function coverTick(pawn,owner)
  local tr=false;pcall(function()tr=api.transforming()end)
  if not tr then wasTransforming=false;coverDone=false;return end
  if not wasTransforming then wasTransforming=true;coverDone=false end
  if coverDone or not on('cover')then return end
  local list=friends();if #list==0 then return end
  local P=pawn:K2_GetActorLocation();local enemy=lockTarget(pawn,owner)
  if not enemy then
   local core=_G.GokuDebugCore;local comp=core and core.companions;local best,bd=nil,3000*3000
   for _,t in ipairs(comp and comp.threats or{})do if valid(t)then local q=t:K2_GetActorLocation();local d=dist2(q,P);if d<bd then best,bd=t,d end end end
   enemy=best
  end
  if not valid(enemy)then return end
  local Q=enemy:K2_GetActorLocation();if dist2(Q,P)>3000*3000 then return end
  local best,bd=nil,math.huge;for _,e in ipairs(list)do local A=e.actor:K2_GetActorLocation();local d=dist2(A,P);if d<bd then best,bd=e,d end end
  if not best then return end
  coverDone=true
  local dx,dy=Q.X-P.X,Q.Y-P.Y;local l=math.max(1,math.sqrt(dx*dx+dy*dy));local k=math.min(250,l*.4)/l
  local np={X=P.X+dx*k,Y=P.Y+dy*k,Z=P.Z+20}
  pcall(function()best.actor:K2_SetActorLocation(np,false,{},true)end)
  pcall(function()best.actor:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},true)end)
  local name=(best.hero and best.hero.skin and best.hero.skin.title)or'Yoldas'
  toast(name..' araya girdi!',.4,.85,1,3);log('COVER '..name)
 end

 -- CLAUDE 2441 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): HIDDEN FORMS (shelved, opt-in fun_hidden.txt) removed - no tick, no file read.

 -- 5 DUMMY -------------------------------------------------------------------------------------------------------------------
 local HKEYS={'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','Health','HealthAI'}
 local function dummyHP(a)for _,k in ipairs({'Health','HealthAI'})do local v=num(prop(a,k));if v then return v,k end end end
 local function removeDummy()
  local core=_G.GokuDebugCore
  if dummy.key and core then pcall(core.removeKey,dummy.key)end
  if valid(dummy.actor)then pcall(function()dummy.actor:K2_DestroyActor()end)end
  dummy={}
 end
 pcall(function(f)return require('goku_keybinds').reg('dummy',f)end,function()Travel.queue(function()local ok,e=pcall(function() -- CLAUDE 2650 KEYBINDS (no file = Numpad 8)
  if not on('dummy')then return end
  local core=_G.GokuDebugCore;assert(core,'spawner yok')
  removeDummy()
  core.configure({id='MinorStaff_character',count=1,interval=5,distance=8,limit=200});core.setTeam('enemy')
  local before={};for _,o in ipairs(core.owned())do before[o.key]=true end
  core.once();dummy.pending=os.clock()+6;dummy.before=before
  toast('ANTRENMAN KUKLASI geliyor...',.9,.9,.9,2)
 end);if not ok then log('DUMMY '..tostring(e))end end)end)
 local function dummyTick(now)
  local core=_G.GokuDebugCore;if not core then return end
  if dummy.pending then
   for _,o in ipairs(core.owned())do if not dummy.before[o.key]and valid(o.actor)then
    dummy.actor=o.actor;dummy.key=o.key;dummy.pending=nil
    local a=o.actor
    pcall(function()local names={};local raw=prop(a,'Tags')
     local function add(v)local ok,x=pcall(function()return v:get()end);if ok then v=x end;names[#names+1]=type(v)=='string'and v or v:ToString()end
     if type(raw)=='table'then for _,v in ipairs(raw)do add(v)end elseif raw then raw:ForEach(function(_,v)add(v)end)end
     local tags={};for _,n in ipairs(names)do tags[#tags+1]=FName(n)end;tags[#tags+1]=FName('GokuDummy');a:SetPropertyValue('Tags',tags)end)
    -- huge but still float-precise against our hits: 1000 x our own max health
    local _,pmax=health(select(3,player(api)) or a);dummy.base=math.max(1e6,(pmax or 1e6)*1000)
    for _,k in ipairs(HKEYS)do if num(prop(a,k))then pcall(function()a:SetPropertyValue(k,dummy.base)end)end end
    pcall(function()a:SetLifeSpan(0)end)
    pcall(function()a:SetPropertyValue('CustomTimeDilation',.001)end) -- frozen: no walking, no attacks
    pcall(function()local c=a:GetController();if valid(c)then c:StopMovement()end end)
    local hp=dummyHP(a);dummy.last=hp;dummy.lastAt=now;dummy.sum=0
    toast('ANTRENMAN KUKLASI hazir (Numpad 8: yenisi)',.9,.9,.9,3);log('DUMMY ready '..tostring(o.key))
    break
   end end
   if dummy.pending and now>dummy.pending then dummy.pending=nil;toast('Kukla olusturulamadi',1,.4,.4,3)end
   return
  end
  if not valid(dummy.actor)then dummy.actor=nil;return end
  pcall(function()dummy.actor:SetPropertyValue('CustomTimeDilation',.001)end)
  pcall(function()local c=dummy.actor:GetController();if valid(c)then c:StopMovement()end end)
  local hp=dummyHP(dummy.actor);if not hp then return end
  if dummy.last and hp<dummy.last then dummy.sum=(dummy.sum or 0)+(dummy.last-hp)end
  if hp<dummy.base*.5 then for _,k in ipairs(HKEYS)do if num(prop(dummy.actor,k))then pcall(function()dummy.actor:SetPropertyValue(k,dummy.base)end)end end;hp=dummy.base end
  dummy.last=hp
  if now-(dummy.lastAt or now)>=2 then
   if(dummy.sum or 0)>0 then toast(string.format('KUKLA HASARI: %.3g / sn',dummy.sum/(now-dummy.lastAt)),1,.85,.3,2)end
   dummy.sum=0;dummy.lastAt=now
  end
 end

 -- 6 DRAGON BALLS ------------------------------------------------------------------------------------------------------------
 local COUNT_FILE='Mods/GokuMod/dragonballs.txt'
 -- job 776: dragonballs.txt line 1 = balls held, line 2 = os.time() when a used set comes back (1 h after the wish)
 local function readCount()local f=io.open(COUNT_FILE,'r');if not f then return 0,0 end;local a=tonumber(f:read('*l')or'')or 0;local b=tonumber(f:read('*l')or'')or 0;f:close();return a,b end
 local function collected()return(readCount())end
 local RESPAWN=3600 -- Claude 2026-11-21 job 2183 RESPAWN_RESTORE (user: 'dragonball vs resetlenme surelerini olmasi gerektigi gibi yap'): job 1533 test value 5 s undone (1 h after a wish)
 local function respawnAt()local _,b=readCount();return b end
 local function writeCount(n,at)local f=io.open(COUNT_FILE,'w');if f then f:write(tostring(n)..'\n'..tostring(at or respawnAt()));f:close()end end
 -- job 1533: RESPAWN moved above respawnAt (5 s)
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')
 local mlib=StaticFindObject('/Script/Engine.Default__KismetMaterialLibrary')
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local keep;local held={}
 local function root(o)
  if not valid(keep)then local c=StaticFindObject('/Script/Engine.ObjectLibrary');keep=StaticConstructObject(c,c:GetOuter(),FName('GokuFunRetained'),0x80,0,false,false,nil)end
  held[#held+1]=o;if valid(keep)then keep:SetPropertyValue('Objects',held)end
 end
 local function load(path,class)
  local o=StaticFindObject(path);if valid(o)then return o end
  do local okP,SP=pcall(require,'goku_skill_preload');if okP and type(SP)=='table'then o=SP.get(path,class);if valid(o)then root(o)end;return valid(o)and o or nil end end -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: no blocking load in a fun skill
  if not valid(registry)then return end
  local pk,n=path:match('^(.*)%.([^%.]+)$')
  pcall(function()o=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(pk),PackagePath=FName(pk:match('^(.*)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})end)
  if valid(o)then root(o);return o end
 end
 local mesh,mat
 local function assets()
  if valid(mesh)and valid(mat)then return true end
  mesh=load('/Engine/BasicShapes/Sphere.Sphere','StaticMesh');mat=load('/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial','Material')
  return valid(mesh)and valid(mat)
 end
 local WATER={'water','ocean','sea','lake','river','liquid','pond','wave'}
 local function watery(o)
  if o==nil then return false end
  local n='';pcall(function()if o.Get then o=o:Get()end;n=(o:GetFullName()or''):lower()end)
  for _,w in ipairs(WATER)do if n:find(w,1,true)then return true end end;return false
 end
 local waterBoxes,waterWorld={},nil
 local function scanWater(pc)
  local w=pc:GetWorld();local wn=valid(w)and w:GetFullName()or'';if wn==waterWorld then return end
  waterWorld=wn;waterBoxes={}
  for _,cls in ipairs({'WaterBodyOcean','WaterBodyLake','WaterBodyRiver','WaterBodyCustom','WaterBody','WaterZone','PhysicsVolume'})do
   local ok,list=pcall(FindAllOf,cls)
   if ok and list then for _,a in ipairs(list)do
    if valid(a)and(cls~='PhysicsVolume'or prop(a,'bWaterVolume')==true)then
     pcall(function()local o,e={},{};a:GetActorBounds(false,o,e,false);if num(o.X)and num(e.X)then waterBoxes[#waterBoxes+1]={o=o,e=e}end end)
    end
   end end
  end
 end
 local function inWater(x,y,z)
  for _,b in ipairs(waterBoxes)do
   if math.abs(x-b.o.X)<=b.e.X and math.abs(y-b.o.Y)<=b.e.Y and z<=b.o.Z+b.e.Z then return true end
  end
  return false
 end
 -- job 904 (user 19:18: a ball spawned inside a building): OPEN_SKY + TERRAIN_ONLY. A spawn point must be landscape / voxel terrain
 -- (hit actor or component named voxel / landscape / terrain / planet, not a building or prop) and must see the sky: an upward trace
 -- from 1 m above the point to 300 m up, on the visibility and camera channels, must hit nothing (roof, ceiling, overhang).
 -- groundStats counts the reject reasons per spawn pass. After 3 passes in a row where every candidate was rejected only as
 -- 'structure' (unknown terrain class on this map), the terrain test is relaxed for that map (the sky test always stays).
 local groundStats={};local relaxTerrain={world=nil,passes=0,on=false}
 local TERRAIN={'voxel','landscape','terrain','planet'}
 local function nameOf(o)
  local n='';pcall(function()if o.Get then o=o:Get()end;n=(o:GetFullName()or'')..' '..(o:GetClass():GetFullName()or'')end);return n:lower()
 end
 local function terrainLike(...)
  for _,o in ipairs({...})do if o~=nil then local n=nameOf(o);for _,w in ipairs(TERRAIN)do if n:find(w,1,true)then return true end end end end
  return false
 end
 local function skyClear(pc,pawn,x,y,gz)
  for _,ch in ipairs({0,1})do
   local hit={};local ok,yes=pcall(function()return sys:LineTraceSingle(pc,{X=x,Y=y,Z=gz+100},{X=x,Y=y,Z=gz+30000},ch,false,{pawn},0,hit,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)end)
   if ok and yes then return false end
  end
  return true
 end
 local function count(why)groundStats[why]=(groundStats[why]or 0)+1 end
 local function statsText()local t={};for k,v in pairs(groundStats)do t[#t+1]=k..'='..v end;table.sort(t);groundStats={};return table.concat(t,' ')end
 local groundRaw
 local function ground(pc,pawn,x,y,z)
  local gz,why=groundRaw(pc,pawn,x,y,z)
  if not gz then count(why or'nohit');return nil,why end
  count('ok');return gz
 end
 groundRaw=function(pc,pawn,x,y,z)
  local hit={};local ok,yes=pcall(function()return sys:LineTraceSingle(pc,{X=x,Y=y,Z=z+20000},{X=x,Y=y,Z=z-30000},0,false,{pawn},0,hit,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)end)
  if not(ok and yes and hit.ImpactPoint and num(hit.ImpactPoint.Z))then return nil,'nohit'end
  -- job 776 NO_WATER: never on / under water (hit component, actor or physical material named like water, or inside a water body)
  if watery(hit.Component)or watery(hit.Actor)or watery(hit.HitObjectHandle)or watery(hit.PhysMaterial)then return nil,'water'end
  local gz=hit.ImpactPoint.Z;if inWater(x,y,gz)then return nil,'water'end
  -- a second, visibility-channel trace from the same height: if something water-like sits above the ground, reject
  local hit2={};local ok2,yes2=pcall(function()return sys:LineTraceSingle(pc,{X=x,Y=y,Z=z+20000},{X=x,Y=y,Z=gz-10},1,true,{pawn},0,hit2,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)end)
  if ok2 and yes2 and(watery(hit2.Component)or watery(hit2.Actor)or watery(hit2.PhysMaterial))then return nil,'water'end
  if not(relaxTerrain.on or terrainLike(hit.Actor,hit.Component,hit.HitObjectHandle))then return nil,'structure'end -- job 904
  if not skyClear(pc,pawn,x,y,gz)then return nil,'roof'end -- job 904
  return gz
 end
 -- job 904: called after each spawn pass with the pass result (0 placed = maybe an unknown terrain class)
 local function passDone(pc,label,placed)
  local stats=groundStats;local txt=statsText()
  local w=pc:GetWorld();local wn=valid(w)and w:GetFullName()or''
  if relaxTerrain.world~=wn then relaxTerrain={world=wn,passes=0,on=false}end
  if placed==0 and(stats.structure or 0)>0 and(stats.ok or 0)==0 and(stats.roof or 0)==0 then
   relaxTerrain.passes=relaxTerrain.passes+1
   if relaxTerrain.passes>=3 and not relaxTerrain.on then relaxTerrain.on=true;log('SPAWN terrain test relaxed on this map (only structure rejects)')end
  elseif placed>0 then relaxTerrain.passes=0 end
  log(label..' rejects: '..(txt~=''and txt or'-'))
 end
 local function spawnBall(pc,pawn,P)
  pcall(scanWater,pc)
  for i=1,40 do -- job 904: more candidates per ball; later tries stay nearer (far ground may not be loaded yet)
   local ang=math.random()*math.pi*2;local r=(200+math.random()*(i<=20 and 1300 or 500))*100
   local x,y=P.X+math.cos(ang)*r,P.Y+math.sin(ang)*r;local z=ground(pc,pawn,x,y,P.Z)
   if z then
    local tr={Translation={X=x,Y=y,Z=z+45},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=.8,Y=.8,Z=.8}}
    local cls=StaticFindObject('/Script/Engine.StaticMeshActor')
    local a=gs:BeginDeferredActorSpawnFromClass(pc,cls,tr,1,nil);if not valid(a)then return end
    gs:FinishSpawningActor(a,tr)
    local c=prop(a,'StaticMeshComponent')
    if valid(c)then
     pcall(function()c:SetMobility(2)end);pcall(function()c:SetStaticMesh(mesh)end);pcall(function()c:SetCollisionEnabled(0)end)
     pcall(function()local mid=mlib:CreateDynamicMaterialInstance(pc,mat,FName('None'),0);mid:SetVectorParameterValue(FName('Color'),{R=1,G=.45,B=0,A=1});c:SetMaterial(0,mid)end)
    end
    pcall(function()a:K2_SetActorScale3D({X=.8,Y=.8,Z=.8})end)
    -- job 776 BALL_LIGHT: a point light on the ball, only lit while it flashes (radius by distance, max 15 m)
    local light
    pcall(function()
     local lc=StaticFindObject('/Script/Engine.PointLightComponent')
     light=a:AddComponentByClass(lc,false,{Translation={X=0,Y=0,Z=60},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false)
     if valid(light)then light:SetLightColor({R=1,G=.55,B=.1,A=1},true);light:SetVisibility(false,false)end
    end)
    return {actor=a,pos={X=x,Y=y,Z=z+45},light=valid(light)and light or nil}
   end
  end
 end
 -- Claude 2026-11-05 job 777 (user 09:50 'topu bulunca parlama kaybolsun'): the Galaxy04 flash keeps looping where it was spawned, so
 -- every flash is now kept per ball and removed after 3 s, and at once when the ball is collected or cleared.
 local function killFx(b)if b.glow and valid(b.glow)then pcall(function()b.glow:DeactivateImmediate()end);pcall(function()b.glow:K2_DestroyComponent(b.glow)end)end;b.glow=nil -- Claude 2026-11-22 job 2186 BALL_GLOW
  for _,f in ipairs(b.fx or{})do if valid(f.c)then pcall(function()f.c:DeactivateImmediate()end);pcall(function()f.c:K2_DestroyComponent(f.c)end)end end;b.fx={};if b.light and valid(b.light)then pcall(function()b.light:SetVisibility(false,false)end)end end
 local function clearBalls()for _,b in ipairs(balls.list)do pcall(killFx,b);if valid(b.actor)then pcall(function()b.actor:K2_DestroyActor()end)end end;balls.list={}end
 Travel.listen(function()balls.list={};balls.world=nil;balls.spawnAt=nil;dummy={};hpHist={}end)
 local FLASH_FX='/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04.NS_Fx_Galaxy04'
 local niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
 local flashSys
 -- Claude 2026-11-05 job 791 (user 10:01): reward sound on pickup; SHENRON summon = the sky darkens (directional + sky lights fade to
 -- 15 % over 2 s, restored exactly after the wish) and Shenron rises into the sky in front of the player (owned model if
 -- ZZ_GokuShenron_P is installed, else a rising green energy column of Galaxy04 bursts + a strong green light), then the wish window.
 local okR,RW=pcall(require,'goku_fun_reward');local REWARD_SOUNDS=okR and type(RW)=='table'and RW or{} -- picked by job 791 from the game's sound list
 local rewardSound
 local function playReward(pc)
  if not valid(rewardSound)then for _,p in ipairs(REWARD_SOUNDS)do local o=load(p,'SoundCue')or load(p,'SoundWave');if valid(o)then rewardSound=o;log('DRAGONBALL reward sound '..p);break end end end
  if valid(rewardSound)and valid(gs)then pcall(function()gs:PlaySound2D(pc,rewardSound,1.2,1,0,nil,nil,true)end)end
 end
 local SHENRON_MESH='/Game/GokuShenron/Mesh/SK_Shenron.SK_Shenron'
 local SHENRON_ANIM='/Game/GokuShenron/Anim/A_Shenron_Idle.A_Shenron_Idle' -- job 1512: the pak has no A_Shenron_Rise (utoc), idle clip
 -- Claude 2026-11-15 job 1512 SHENRON_MODEL: the Shenron assets go through goku_skill_preload (idle, low priority; front at 5+ balls)
 local SHENRON_ASSETS={{SHENRON_MESH,'SkeletalMesh'},{SHENRON_ANIM,'AnimSequence'},{'/Game/GokuShenron/Voice/SV_Summon.SV_Summon','SoundWave'},{FLASH_FX,'NiagaraSystem'}}
 local function shenWant(front)pcall(function()local SP=require('goku_skill_preload');for _,r in ipairs(SHENRON_ASSETS)do SP.want(r[1],r[2],front)end;SP.start(UEHelpers,api.log,'GokuMod')end)end
 local function shenReady()local ok,r=pcall(function()return require('goku_skill_preload').has(SHENRON_MESH)end);return ok and r==true end
 shenWant(false)
 local summon
 local function skyLights()
  local out={}
  for _,cls in ipairs({'DirectionalLightComponent','SkyLightComponent'})do
   local ok,list=pcall(FindAllOf,cls)
   for _,c in ipairs(ok and list or{})do if valid(c)then local v=num(prop(c,'Intensity'));if v then out[#out+1]={c=c,v=v}end end end
  end
  return out
 end
 local function setSky(k,rec) -- job 2380: rec = a leaving Shenron (exit fade), default the current summon
  rec=rec or summon
  for _,l in ipairs(rec and rec.lights or{})do if valid(l.c)then pcall(function()l.c:SetIntensity(l.v*k)end)end end
 end
 -- Claude 2026-11-18 job 1545 SHENRON_BIG (user-approved): Shenron 100 m tall (SK_Shenron is 16.6 m -> scale 6.02), always fully above the
 --  ground and in view: candidates 150 / 120 / 180 m ahead of the player (then +-20 / +-40 deg), each needs a dry ground hit under 5 points
 --  of its footprint (centre + 4 at 30 m) and a free line of sight from the player's head to Shenron's chest; the highest of the 5 ground
 --  hits is the floor, and after the idle pose is applied the model is lifted until its bounds' bottom is 1 m above it. Faces the player.
 --  Appear and vanish: the dragon-ball flash (NS_Fx_Galaxy04) + the Numpad 3 transform effect (NS_ShockWave_01) at Shenron's centre;
 --  each effect's live bounds are checked for 2 s and it is shrunk so it stays <= SHEN_FX_MAX (100 m) wide and high. All of it runs in the
 --  250 ms game-thread loop of this module (Travel.loop); handles are checked with valid() and dropped on travel.
 -- CLAUDE 2380 SHENRON_HUGE (user 22.11 20:58 'Shenron'u 10 kat daha buyuk yap ve cat diye spawn olmasin, daha smooth bir sekilde girsin'):
 --  * 10x: 1000 m tall (scale 60.2); spot 1200 / 1000 / 1500 m ahead of the CAMERA yaw (+-20 / +-40 deg): he fills more of the screen than the
 --    100 m one did (head ~40 deg up, fully in view after ~12 deg of looking up); footprint points at +-300 m, ground traces +2 km / -3 km, a second pass accepts water, no hit at all -> player height + 150 m;
 --    bounds bottom 50 m above the highest ground hit. No collision (component + actor), no shadow, never distance-culled, pose always
 --    ticked (the culling bounds follow the pose); effects x10 (clamp 1000 m), centre light 2.5 km radius without shadows.
 --  * DBSZ (WishComeTrue SH000 scene, probe820): Shenron has NO summon / emerge animation there - the scene spawns him already in
 --    A_8001_00_menu_wait and hides the pop with Cascade particles (PS_EF_Wct000_00_50..70), one UE5 Niagara (NS_EF_Wct000_00_80), light
 --    tracks and a stencil-emissive post process: none of it cooks for this UE4 game, and the M_Shenron_* materials (unlit, masked,
 --    constant opacity) have no fade parameter. So the entrance is scripted: sky darkens, SV_Appear + the flash / shock wave, a light
 --    pillar of flash bursts climbs from the ground, and Shenron coils up out of it over SHEN_IN s (scale 2 % -> 100 %, smootherstep,
 --    1.25 turns that slow down to face the player, bounds bottom kept on the floor every frame), then idle + SV_Summon + the wish menu.
 --    Exit = the reverse over SHEN_OUT s (shrinks + turns back into a falling pillar, SV_Leave, the sky comes back), then removed.
 --    Only the entrance / exit run per frame (one 16 ms game-thread loop that stops itself); everything else stays in the 250 ms loop.
 local SHOCK_FX='/Game/Shockwaves/FX/NS_ShockWave_01.NS_ShockWave_01'
 local SHEN_H,SHEN_MESH_H,SHEN_FX_MAX=100000,1660,100000 -- job 2380: 1000 m (was 100 m), effects <= 1000 m
 local SHEN_SCALE=SHEN_H/SHEN_MESH_H
 local SHEN_FX_K=SHEN_H/10000 -- effect start scales relative to the 100 m tuning of job 1586
 local SHEN_D,SHEN_FOOT,SHEN_LIFT,SHEN_LIFT_NOHIT={120000,100000,150000},30000,5000,15000
 local SHEN_IN,SHEN_OUT,SHEN_S0,SHEN_COIL,SHEN_MENU=3.6,2.6,.02,450,.6
 local SHEN_LIGHT_I,SHEN_LIGHT_R=200000000,250000
 local SHEN_APPEAR,SHEN_LEAVE='/Game/GokuShenron/Voice/SV_Appear.SV_Appear','/Game/GokuShenron/Voice/SV_Leave.SV_Leave'
 SHENRON_ASSETS[#SHENRON_ASSETS+1]={SHOCK_FX,'NiagaraSystem'}
 SHENRON_ASSETS[#SHENRON_ASSETS+1]={SHEN_APPEAR,'SoundWave'};SHENRON_ASSETS[#SHENRON_ASSETS+1]={SHEN_LEAVE,'SoundWave'};shenWant(false)
 local shenFx={}
 local leaving={} -- job 2380: Shenrons playing their exit (each removed at its end)
 Travel.listen(function()shenFx={};for _,r in ipairs(leaving)do pcall(setSky,1,r)end;leaving={}end)
 local function point(t)if type(t)=='table'and num(t.X)and num(t.Y)and num(t.Z)then return{X=t.X,Y=t.Y,Z=t.Z}end end
 local function compBounds(c)
  local o,e={},{};local ok,ro,re=pcall(function()return sys:GetComponentBounds(c,o,e,0)end)
  if not ok then return nil end;return point(ro)or point(o),point(re)or point(e)
 end
 local function smooth(x)x=math.max(0,math.min(1,x));return x*x*x*(x*(x*6-15)+10)end -- smootherstep 0..1
 local function sound(path,vol)pcall(function()local v=load(path,'SoundWave')or load(path,'SoundCue');if valid(v)and valid(gs)then gs:PlaySound2D(UEHelpers.GetPlayerController(),v,vol or 1.5,1,0,nil,nil,true)end end)end
 -- spawn both effects at P (the centre); s0 = start scales; live bounds shrink them later (shenFxTick)
 local function shenBurst(pc,P,now,why)
  local n=0
  -- Claude 2026-11-19 job 1586 SHENRON_FX_BIG (user video 19.11 12:28 'shenrondan cikan isik efekti neredeyse kafasinin yarisi kadar'): the
 --  dragon-ball flash (NS_Fx_Galaxy04) showed ~20 m wide at Shenron's centre (about half its head) - at x1 it never reached the 100 m
 --  clamp (no 'SHENRON fx ... -> scale' line in UE4SS.log). It starts at x5 now (~90-100 m, around the whole dragon); the live-bounds
 --  clamp in shenFxTick still shrinks it to <= SHEN_FX_MAX (100 m). The Numpad 3 shock wave already filled the view (x3, unchanged).
 --  job 2380: both x10 with the 10x Shenron (x50 / x30, clamp 1000 m).
 for _,f in ipairs({{FLASH_FX,5.0*SHEN_FX_K},{SHOCK_FX,3.0*SHEN_FX_K}})do
   pcall(function()local sysA=load(f[1],'NiagaraSystem');if not(valid(sysA)and valid(niagara))then return end
    local c=niagara:SpawnSystemAtLocation(pc,sysA,P,{Pitch=0,Yaw=0,Roll=0},{X=f[2],Y=f[2],Z=f[2]},true,true,0,false)
    if valid(c)then shenFx[#shenFx+1]={c=c,s=f[2],fitUntil=now+2,dieAt=now+4,name=f[1]:match('([^%.]+)$')};n=n+1 end end)
  end
  log('SHENRON fx '..why..': '..n..'/2 effects at the centre')
 end
 -- job 2380: one flash burst of the light pillar at height h above the base (kept <= 1000 m by shenFxTick, gone after life s)
 local PILLAR_S=8
 local function pillar(r,h,now,life)
  pcall(function()if not valid(flashSys)then flashSys=load(FLASH_FX,'NiagaraSystem')end;if not(valid(flashSys)and valid(niagara))then return end
   local c=niagara:SpawnSystemAtLocation(UEHelpers.GetPlayerController(),flashSys,{X=r.base.X,Y=r.base.Y,Z=r.base.Z+h},{Pitch=0,Yaw=0,Roll=0},{X=PILLAR_S,Y=PILLAR_S,Z=PILLAR_S},true,true,0,false)
   if valid(c)then shenFx[#shenFx+1]={c=c,s=PILLAR_S,fitUntil=now+2,dieAt=now+(life or 3),name='column'}end end)
 end
 local shenWatchRef -- job 2380: set below (shenWatch), run from the 250 ms loop through shenFxTick
 local function shenFxTick(now)
  if shenWatchRef then pcall(shenWatchRef,now)end
  local keep={}
  for _,f in ipairs(shenFx)do
   if valid(f.c)then
    if now>=f.dieAt or now<f.dieAt-700 then pcall(function()f.c:DeactivateImmediate()end);pcall(function()f.c:K2_DestroyComponent(f.c)end)
    else
     if now<f.fitUntil then local _,ext=compBounds(f.c)
      if ext then local size=2*math.max(ext.X,ext.Y,ext.Z)
       if not f.sized and f.name~='column'then f.sized=true;log(string.format('SHENRON fx %s measured %.0f m at scale %.3g',f.name,size/100,f.s))end -- job 1586: calibration line (once per effect)
       if size>SHEN_FX_MAX then local k=SHEN_FX_MAX/size;f.s=f.s*k;pcall(function()f.c:SetWorldScale3D({X=f.s,Y=f.s,Z=f.s})end)
        if not f.logged then f.logged=true;log(string.format('SHENRON fx %s %.0f m -> scale %.3g (<= %d m)',f.name,size/100,f.s,SHEN_FX_MAX/100))end end
      end
     end
     keep[#keep+1]=f
    end
   end
  end
  shenFx=keep
 end
 -- job 2380: traces reach 2 km up / 3 km down (hills and the planet curve at 1-1.5 km); wet=true accepts water
 local function shenDryGround(pc,pawn,x,y,z,wet)
  local hit={};local ok,yes=pcall(function()return sys:LineTraceSingle(pc,{X=x,Y=y,Z=z+200000},{X=x,Y=y,Z=z-300000},0,false,{pawn},0,hit,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)end)
  if not(ok and yes and hit.ImpactPoint and num(hit.ImpactPoint.Z))then return nil,'nohit'end
  local gz=hit.ImpactPoint.Z
  if not wet then if watery(hit.Component)or watery(hit.Actor)or watery(hit.PhysMaterial)then return nil,'water'end;if inWater(x,y,gz)then return nil,'water'end end
  return gz
 end
 -- CLAUDE 2680 SHENRON_FRONT (user 23.11 23:36 'Shenron elinden geldigince onumde spawnlansin'; UE4SS.log 23:31:07 'SHENRON spot 1200.0 m ahead
 --  (yaw 20) after 4 tries': the straight spot failed the strict test - 5 dry footprint hits AND a free view to the chest - so he came 20 deg to
 --  the side; all 15 dry spots were also tried before any water spot). Now straight ahead along the VIEW yaw wins whenever there is ground:
 --   1. yaw 0 at 1200 / 1000 / 1500 / 800 / 2000 m: ground under the centre (dry, else water) - the highest hit of the 5 footprint points is
 --      the floor (missing side hits no longer reject the spot) - and a free view from the head to his head OR chest: dry first
 --   2. else the best straight spot anyway (free view over water, else hidden by a hill: the 1000 m dragon towers over it), nearest first
 --   3. only when no straight distance has ground at all: +-10 deg, then +-20 deg (1200 / 1000 m), same tests
 --   4. nothing hit: straight ahead, 1200 m, player height ('nohit' -> lifted 150 m, as before)
 --  The view yaw comes from summonStart: PlayerCameraManager camera rotation -> control rotation -> actor rotation -> actor forward vector.
 local function shenSpot(pc,pawn,P,yaw)
  local eye={X=P.X,Y=P.Y,Z=P.Z+170};local tries=0
  local function probe(dy,D)
   tries=tries+1;local a=math.rad(yaw+dy);local x,y=P.X+math.cos(a)*D,P.Y+math.sin(a)*D
   local cz,why=shenDryGround(pc,pawn,x,y,P.Z,false);local dry=cz~=nil
   if not cz and why=='water'then cz=shenDryGround(pc,pawn,x,y,P.Z,true)end
   if not cz then return nil end
   local floor=cz
   for _,o in ipairs({{SHEN_FOOT,0},{-SHEN_FOOT,0},{0,SHEN_FOOT},{0,-SHEN_FOOT}})do local gz=shenDryGround(pc,pawn,x+o[1],y+o[2],P.Z,true);if gz and gz>floor then floor=gz end end
   local see=false
   for _,hk in ipairs({.9,.6})do local hit={}
    local ok,blocked=pcall(function()return sys:LineTraceSingle(pc,eye,{X=x,Y=y,Z=floor+SHEN_H*hk},1,false,{pawn},0,hit,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)end)
    if ok and not blocked then see=true;break end
   end
   return{spot={X=x,Y=y,Z=floor},D=D,dy=dy,dry=dry,see=see,kind=(dry and'dry'or'water')..(see and''or' noview')}
  end
  local straight={}
  for _,D in ipairs({120000,100000,150000,80000,200000})do local c=probe(0,D);if c then if c.see and c.dry then return c.spot,tries,D,0,c.kind end;straight[#straight+1]=c end end
  local pick
  for _,c in ipairs(straight)do if c.see then pick=c;break end end
  if not pick then for _,c in ipairs(straight)do if c.dry then pick=c;break end end end
  pick=pick or straight[1]
  if pick then return pick.spot,tries,pick.D,0,pick.kind end
  do local gz=shenDryGround(pc,pawn,P.X,P.Y,P.Z,true) -- CLAUDE 2900 SHENRON_FRONT2 (user 25.11 23:57 'elinden geldigince onumde spawn olsun'; log 23:56:50 'fallback, no free spot after 13 tries, nohit'): no ground hit anywhere ahead (voxel planet collision is only built near the player) -> still STRAIGHT ahead, floor = the ground under the player (before: +-10 / +-20 deg side spots, then player height)
   if gz then local a=math.rad(yaw);return{X=P.X+math.cos(a)*SHEN_D[1],Y=P.Y+math.sin(a)*SHEN_D[1],Z=gz},tries,SHEN_D[1],0,'underplayer'end end
  for _,dy in ipairs({10,-10,20,-20})do for _,D in ipairs({120000,100000})do local c=probe(dy,D);if c then return c.spot,tries,D,dy,c.kind end end end
  local a=math.rad(yaw);return{X=P.X+math.cos(a)*SHEN_D[1],Y=P.Y+math.sin(a)*SHEN_D[1],Z=P.Z},tries,SHEN_D[1],nil,'nohit'
 end
 -- job 2380: pose of the model at scale fraction f and yaw offset dy; the bounds bottom is put on floor + lift (both ways, every frame)
 local function shenApply(r,f,dy)
  local d=r.model;if not valid(d)then return false end
  local s=SHEN_SCALE*f;r.f=f
  pcall(function()d:SetActorScale3D({X=s,Y=s,Z=s})end)
  pcall(function()d:K2_SetActorRotation({Pitch=0,Yaw=r.face+dy,Roll=0},false)end)
  local o,e={},{};local ok,ro,re=pcall(function()return d:GetActorBounds(false,o,e,false)end)
  local O,E;if ok then O,E=point(ro)or point(o),point(re)or point(e)end
  if O and E then local L=d:K2_GetActorLocation();local want=r.floor+r.lift
   pcall(function()d:K2_SetActorLocation({X=r.base.X,Y=r.base.Y,Z=L.Z+(want-(O.Z-E.Z))},false,{},true)end)end
  return true
 end
 local function lightK(r,k)if valid(r.lightComp)then pcall(function()r.lightComp:SetIntensity(SHEN_LIGHT_I*math.max(0,k))end)end end
 local function shenRemove(r)
  setSky(1,r)
  if valid(r.light)then pcall(function()r.light:K2_DestroyActor()end)end
  if valid(r.model)then pcall(function()r.model:K2_DestroyActor()end)end
 end
 -- job 2380: one frame of the entrance (summon.phase 'in') and of every exit; true = nothing left to animate
 local function shenFrame(now)
  local busy=false
  local r=summon
  if r and r.phase=='in'then
   local t=now-r.tIn
   if t<0 or t>SHEN_IN+5 then t=SHEN_IN end
   if not valid(r.model)then r.phase='idle'
   elseif t>=SHEN_IN then shenApply(r,1,0);lightK(r,1);r.phase='idle';r.liftUntil=now+2
    log(string.format('SHENRON entrance done in %.1f s (%d frames), scale %.3g',t,r.frames or 0,SHEN_SCALE))
   else local k=smooth(t/SHEN_IN);r.frames=(r.frames or 0)+1
    shenApply(r,SHEN_S0+(1-SHEN_S0)*k,SHEN_COIL*(1-k));lightK(r,k)
    if t<SHEN_IN*.7 and now>=(r.nextFx or 0)then r.nextFx=now+.3;pillar(r,SHEN_H*math.min(1,t/(SHEN_IN*.6)),now,3)end
    busy=true
   end
  end
  local keep={}
  for _,x in ipairs(leaving)do
   -- CLAUDE 2900 SHENRON_REVERSE (user 25.11 23:57 'dogarken yerden sarmal bir sekilde cikiyor ya giderken de tersini uygulayip yok olsun'): the exit is
   --  the entrance played backwards: mirror time tr = tr0 -> 0 (tr0 = SHEN_IN, or how far the entrance got), scale / coil / light / pillar /
   --  sky are the SAME functions of tr as in the entrance (he unwinds the 1.25 turns and shrinks down into the ground, the light pillar falls
   --  back from his head to the ground, the sky brightens in the last 2 s), the appear flash + shock wave play at the END (the entrance starts with them)
   local dur=x.tr0 or SHEN_OUT;local u=(now-x.tOut)/dur;if u<0 or u>3 then u=1 end
   if u>=1 or not valid(x.model)then if valid(x.model)then pcall(function()shenBurst(UEHelpers.GetPlayerController(),x.center,now,'vanish')end)end;shenRemove(x);log('SHENRON exit done (entrance reversed), removed')
   else local tr=dur*(1-u);local k=smooth(tr/SHEN_IN)
    shenApply(x,SHEN_S0+(1-SHEN_S0)*k,SHEN_COIL*(1-k));lightK(x,k);setSky(1-.85*math.min(1,tr/2),x)
    if tr<SHEN_IN*.7 and now>=(x.nextFx or 0)then x.nextFx=now+.3;pillar(x,SHEN_H*math.min(1,tr/(SHEN_IN*.6)),now,2)end
    keep[#keep+1]=x
   end
  end
  leaving=keep
  return not busy and #leaving==0
 end
 local frameLoop,frameAt=false,0
 local function shenLoopStart()
  local now=os.clock()
  if frameLoop and now-frameAt<1 and now>=frameAt then return end;frameLoop=true;frameAt=now
  Travel.loop(16,function()
   frameAt=os.clock()
   local ok,done=pcall(shenFrame,frameAt)
   if not ok then log('SHENRON frame '..tostring(done));done=true end
   if done then frameLoop=false;return true end
  end,'GokuFun SHENRON_FRAME')
 end
 -- 250 ms safety: no frame for > 1 s while an entrance / exit is running (loop stopped / blocked) -> step it here and restart the loop
 local function shenWatch(now)
  if not((summon and summon.phase=='in')or #leaving>0)then return end
  if frameLoop and now-frameAt<1 and now>=frameAt then return end
  pcall(shenFrame,now);if(summon and summon.phase=='in')or #leaving>0 then shenLoopStart()end
 end
 shenWatchRef=shenWatch
 local function summonStart(pc,pawn,now)
  local P=pawn:K2_GetActorLocation();local yaw,ysrc=nil,'none'
  -- CLAUDE 2680 SHENRON_FRONT: the view yaw = PlayerCameraManager camera rotation (what the screen shows) -> control rotation -> actor rotation ->
  --  actor forward vector (K2_GetComponentRotation returns nil in this UE4SS, so no component rotation is used)
  pcall(function()local cm=pc.PlayerCameraManager;if valid(cm)then local r=cm:GetCameraRotation();if r and num(r.Yaw)then yaw,ysrc=r.Yaw,'camera'end end end)
  if not yaw then pcall(function()local cr=pc:GetControlRotation();if cr and num(cr.Yaw)then yaw,ysrc=cr.Yaw,'control'end end)end
  if not yaw then pcall(function()local r=pawn:K2_GetActorRotation();if r and num(r.Yaw)then yaw,ysrc=r.Yaw,'actor'end end)end
  if not yaw then pcall(function()local f=pawn:GetActorForwardVector();if f and num(f.X)and num(f.Y)and(f.X~=0 or f.Y~=0)then yaw,ysrc=math.deg(math.atan(f.Y,f.X)),'forward'end end)end
  yaw=yaw or 0
  local mesh=load(SHENRON_MESH,'SkeletalMesh')
  local base,tries,D,dy,kind=shenSpot(pc,pawn,P,yaw)
  local face=math.deg(math.atan(P.Y-base.Y,P.X-base.X))
  local lift=(kind=='nohit')and SHEN_LIFT_NOHIT or SHEN_LIFT
  summon={t0=now,tIn=now,base=base,yaw=yaw,face=face,lift=lift,lights=skyLights(),fx={},nextFx=0,center={X=base.X,Y=base.Y,Z=base.Z+lift+SHEN_H/2},floor=base.Z,phase='in'}
  log(string.format('SHENRON spot %s m ahead%s after %d tries, ground %.0f (%s), view yaw %.1f from %s (job 2680)',tostring(D/100),dy and(' (yaw '..dy..')')or' (fallback, no free spot)',tries,base.Z,tostring(kind),yaw,ysrc))
  pcall(function()
   local lc=StaticFindObject('/Script/Engine.PointLight')
   local tr={Translation={X=base.X,Y=base.Y,Z=base.Z+lift+SHEN_H*.3},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
   local l=gs:BeginDeferredActorSpawnFromClass(pc,lc,tr,1,nil);gs:FinishSpawningActor(l,tr);summon.light=l
   local c=prop(l,'PointLightComponent')or prop(l,'LightComponent')
   if valid(c)then c:SetMobility(2);c:SetLightColor({R=.2,G=1,B=.3,A=1},true);pcall(function()c:SetCastShadows(false)end);c:SetIntensity(0);c:SetAttenuationRadius(SHEN_LIGHT_R);summon.lightComp=c end
  end)
  if valid(mesh)then pcall(function()
   local cls=StaticFindObject('/Script/Engine.SkeletalMeshActor')
   local s0=SHEN_SCALE*SHEN_S0
   local tr={Translation={X=base.X,Y=base.Y,Z=base.Z+lift},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=s0,Y=s0,Z=s0}}
   local d=gs:BeginDeferredActorSpawnFromClass(pc,cls,tr,1,nil)
   local c=prop(d,'SkeletalMeshComponent')
   pcall(function() -- job 2380: before the component registers: never distance-culled, no shadow, pose (and bounds) ticked off screen too
    for k,v in pairs({bNeverDistanceCull=true,bAllowCullDistanceVolume=false,CastShadow=false,bCastDynamicShadow=false,VisibilityBasedAnimTickOption=0})do pcall(function()c:SetPropertyValue(k,v)end)end end)
   gs:FinishSpawningActor(d,tr)
   c:SetSkeletalMesh(mesh,true);pcall(function()c:SetCollisionEnabled(0)end);pcall(function()d:SetActorEnableCollision(false)end)
   pcall(function()c:SetCastShadow(false)end);pcall(function()c:SetCullDistance(0)end)
   local an=load(SHENRON_ANIM,'AnimSequence')
   if valid(an)then pcall(function()c:PlayAnimation(an,true)end)end
   summon.model=d;shenApply(summon,SHEN_S0,SHEN_COIL)
  end)end
  shenBurst(pc,summon.center,now,'appear')
  sound(SHEN_APPEAR,1.3) -- job 2380: the appear SFX of the pak (was unused); SV_Summon now plays when he has formed (summonTick)
  if valid(summon.model)then shenLoopStart()else summon.phase='column';lightK(summon,1)end
  log('SHENRON summon '..(summon.model and'model 1000 m, entrance '..SHEN_IN..' s'or'energy column (mesh not resident)')..' lights='..#summon.lights)
  toast('GOKYUZU KARARIYOR... SHENRON GELIYOR!',.3,1,.4,4)
 end
 -- keep the model's bounds bottom >= floor + lift (the idle pose / pivot may reach below the actor origin); only lifts
 local function shenLift()
  local d=summon and summon.model;if not valid(d)then return end
  local o,e={},{};local ok,ro,re=pcall(function()return d:GetActorBounds(false,o,e,false)end);if not ok then return end
  local O,E=point(ro)or point(o),point(re)or point(e);if not(O and E)then return end
  local low=O.Z-E.Z;local want=summon.floor+(summon.lift or 100)
  if low<want-1 then local L=d:K2_GetActorLocation();pcall(function()d:K2_SetActorLocation({X=L.X,Y=L.Y,Z=L.Z+(want-low)},false,{},true)end)
   if not summon.liftLogged then summon.liftLogged=true;log(string.format('SHENRON lifted %.1f m (bounds bottom above the ground), height %.0f m',(want-low)/100,2*E.Z/100))end end
 end
 local function summonTick(pc,now)
  if not summon then return true end
  local t=now-summon.t0
  setSky(1-.85*math.min(1,t/2))
  if valid(summon.model)then if summon.phase=='idle'and now<(summon.liftUntil or 0)then pcall(shenLift)end
   if summon.phase=='in'and t>SHEN_IN+3 then pcall(shenApply,summon,1,0);lightK(summon,1);summon.phase='idle';summon.liftUntil=now+2;log('SHENRON entrance finished by the 250 ms loop')end
  elseif t<4.5 and now>=summon.nextFx then summon.nextFx=now+.35 -- energy column (no mesh): rises to 1000 m, effects kept <= 1000 m
   local h=math.min(1,t/4)*SHEN_H
   pcall(function()if not valid(flashSys)then flashSys=load(FLASH_FX,'NiagaraSystem')end
    local c=niagara:SpawnSystemAtLocation(pc,flashSys,{X=summon.base.X,Y=summon.base.Y,Z=summon.base.Z+h},{Pitch=0,Yaw=0,Roll=0},{X=.5*SHEN_FX_K,Y=.5*SHEN_FX_K,Z=.5*SHEN_FX_K},true,true,0,false)
    if valid(c)then summon.fx[#summon.fx+1]=c;shenFx[#shenFx+1]={c=c,s=.5*SHEN_FX_K,fitUntil=now+2,dieAt=now+600,name='column'}end end)
  end
  if t>=SHEN_IN and not summon.voiced then summon.voiced=true -- job 810: optional Shenron voice; job 2380: once he has formed
   pcall(function()local v=load('/Game/GokuShenron/Voice/SV_Summon.SV_Summon','SoundWave')or load('/Game/GokuShenron/Voice/SV_Summon.SV_Summon','SoundCue')
    if valid(v)and valid(gs)then gs:PlaySound2D(pc,v,1.5,1,0,nil,nil,true);log('SHENRON voice SV_Summon')end end)
  end
  return t>=SHEN_IN+SHEN_MENU and summon.phase~='in'
 end
 local function summonEnd()
  if not summon then return end
  local r=summon;summon=nil
  local now=os.clock()
  if not valid(r.model)then pcall(function()local pc=UEHelpers.GetPlayerController();if valid(pc)then shenBurst(pc,r.center,now,'vanish')end end)end -- CLAUDE 2900: with the model the vanish burst plays at the END of the reversed entrance
  for _,c in ipairs(r.fx)do if valid(c)then pcall(function()c:DeactivateImmediate()end);pcall(function()c:K2_DestroyComponent(c)end)end end
  if valid(r.model)then -- job 2380: smooth exit (shrinks and turns back into a falling pillar), removed by shenFrame
   sound(SHEN_LEAVE,1.3);local tr0=SHEN_IN;if r.phase=='in'then tr0=math.max(.2,math.min(SHEN_IN,now-(r.tIn or now)))end -- CLAUDE 2900 SHENRON_REVERSE
   r.phase='out';r.tOut=now;r.tr0=tr0;r.outF=r.f or 1;r.nextFx=0;leaving[#leaving+1]=r;shenLoopStart()
   log(string.format('SHENRON exit %.1f s (entrance %.1f s reversed, job 2900)',tr0,SHEN_IN))
  else shenRemove(r)end
 end
 Travel.listen(function()if summon then pcall(setSky,1);summon=nil end end)
 local function wishTick(pc,owner,now)
  if balls.summoning then
   if balls.summonWait then -- job 1512: wait up to 3 s for the Shenron mesh (async preload), then summon (model or column)
    if now<balls.summonWait and now>=balls.summonWait-10 and not shenReady()then return end
    balls.summonWait=nil;local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if pawn then local okS,eS=pcall(summonStart,pc,pawn,now);if not okS then log('SHENRON summon '..tostring(eS))end end
   end
   if not summonTick(pc,now)then return end
   balls.summoning=nil;balls.wishUntil=now+30 -- job 1510: 30 s wish window (was 15 s)
   -- Claude 2026-11-15 job 1510 SHENRON_WISHES3 (user-approved): old wish 2 (health + 5 min power x5) removed; 1 form, 2 armour, 3 costume.
   -- job 1511: + 4 crystals, 5 strong rival. The menu is one vertical block (goku_toast '@menu@', ' // ' = new line, cleared on a wish)
   local w1='1 - SIRADAKI FORM';do local FM=package.loaded['goku_form_mastery'];if type(FM)=='table'and FM.S and FM.S.on and FM.S.init then w1='1 - USTALIK HIZI +%50 (5 dk)'end end -- job 1539; job 2185: was '1 - FORM USTALIGI +1'
   toast('@menu@SHENRON! DILEGINI SEC (30 sn): // '..w1..' // 2 - TAKILI ZIRHLARI GUCLENDIR // 3 - BU KARAKTERIN KOSTUMUNU AC // 4 - 500 KRISTAL // 5 - GUCLU RAKIP CAGIR // 6 - SENZU KESESI (keseyi doldur, maks 3) // 8 - TURNUVA (3 rakip) // 9 - EJDERHA AVI',1,.85,.2,30) -- job 1515: + 6, 7; job 1516: + 8, 9
   return
  end
  local function key(n)local ok,d=pcall(function()return pc:IsInputKeyDown({KeyName=FName(n)})end);return ok and d==true end
  local pick=key('One')and 1 or key('Two')and 2 or key('Three')and 3 or key('Four')and 4 or key('Five')and 5 or key('Six')and 6 or key('Eight')and 8 or key('Nine')and 9 or nil -- job 1511: keys 1-5; job 1515: 6, 7; job 1516: 8, 9
  if not pick and now<balls.wishUntil then return end
  balls.wishUntil=nil;writeCount(0,os.time()+RESPAWN) -- the 7 balls come back in 1 h
  toast('@menu@ ',1,1,1,0) -- job 1511: clear the menu block
  if not pick then pick=2;toast('Dilek secilmedi: zirh dilegi verildi',1,.85,.2,5);log('WISH timeout -> armour')end -- job 1510: timeout = armour
  pcall(summonEnd)
  if pick==4 then -- job 1511: 500 crystals (the costume shop's crystal count); fallback = the armour wish
   local okC,Cr=pcall(require,'goku_crystals');local ok,n=false,nil;if okC and Cr.add then local o2,a,b=pcall(Cr.add,500);if o2 then ok,n=a,b end end
   if ok then toast('DILEK KABUL: 500 kristal! (toplam '..tostring(n)..')',1,.85,.2,6);log('WISH crystals +500 -> '..tostring(n))
   else pick=2;toast('Kristal eklenemedi: zirh dilegi verildi',1,.85,.2,5);log('WISH crystals failed ('..tostring(n)..') -> armour')end
  end
  if pick==5 then -- job 1511: GUCLU RAKIP (goku_shenron_rival); fallback = the armour wish
   local ok,why=false,'modul yok';if M.SR then local o2,a,b=pcall(M.SR.summon,pc,nil,owner);if o2 then ok,why=a,b else why=a end end
   if ok then toast('DILEK KABUL: GUCLU RAKIP geliyor - '..tostring(why)..'!',1,.5,.3,6)
   else pick=2;toast((M.SR and M.SR.active())and'Zaten bir GUCLU RAKIP var: zirh dilegi verildi'or'GUCLU RAKIP cagrilamadi: zirh dilegi verildi',1,.85,.2,5);log('WISH rival failed ('..tostring(why)..') -> armour')end
  end
  if pick==8 or pick==9 then -- Claude 2026-11-15 job 1516: TURNUVA / EJDERHA AVI (goku_shenron_rival); fallback = the armour wish
   local fn=M.SR and(pick==8 and M.SR.tournament or M.SR.dragonHunt);local ok,why=false,'modul yok'
   if fn then local o2,a,b=pcall(fn,pc,nil,owner);if o2 then ok,why=a,b else why=a end end
   if ok then if pick==8 then toast('DILEK KABUL: TURNUVA basliyor! 1. rakip: '..tostring(why),1,.5,.3,6)else toast('DILEK KABUL: EJDERHA AVI basladi!',1,.5,.3,6)end
   else local p0=pick;pick=2;toast(p0==8 and'Turnuva baslatilamadi: zirh dilegi verildi'or'Ejderha cagrilamadi: zirh dilegi verildi',1,.85,.2,5);log('WISH '..(p0==8 and'tournament'or'dragon')..' failed ('..tostring(why)..') -> armour')end
  end
  if pick==6 then -- Claude 2026-11-15 job 1515: SENZU KESESI +5 (senzu.txt count); fallback = the armour wish
   local ok,n,full=false,nil,false;local SMAX=(M.SR and tonumber(M.SR.SENZU_MAX))or 3 -- job 2320: the wish fills the pouch (max 3)
   if M.SR and M.SR.addSenzu then local o2,a,b=pcall(M.SR.addSenzu,SMAX);if o2 then ok,n=a~=nil,a;full=ok and tonumber(b)~=nil and tonumber(b)<=0 end end
   if ok and not full then toast('DILEK KABUL: SENZU KESESI dolduruldu ('..tostring(n)..'/'..SMAX..', H: ye)',.4,1,.3,6);log('WISH senzu fill -> '..tostring(n)..'/'..SMAX)
   elseif full then pick=2;toast('Senzu kesesi zaten dolu: zirh dilegi verildi',1,.85,.2,5);log('WISH senzu pouch full -> armour')
   else pick=2;toast('Senzu eklenemedi: zirh dilegi verildi',1,.85,.2,5);log('WISH senzu failed -> armour')end
  end
  -- Claude 2026-11-18 job 1544 (user-approved): KRISTAL YAGMURU (old wish 7) removed from the mod - no menu line, key 7 does nothing,
  --  no x2 crystal tick (a running rain from crystal_rain.txt is not continued). Wishes 8 / 9 keep their keys.
  if pick==3 then -- job 1170: one random locked costume (uniform); job 1510: fallback = the armour wish when nothing is locked
   local okL,CL=pcall(require,'goku_costume_lock');local e,why=nil,'module'
   local fam;pcall(function()fam=api.familyOf(api.currentForm()or'Base')end);if fam=='Black'or fam==nil then fam='Goku'end -- job 1300: current hero only (Goku/Black share one wardrobe)
   if okL then e,why=CL.randomUnlock(nil,fam)end
   if e then toast('DILEK KABUL: '..tostring(e.hero)..' - '..tostring(e.title)..' acildi!',1,.85,.2,6);log('WISH costume '..e.id)
   else pick=2;toast('Bu karakterin butun kostumleri acik: yerine zirh dilegi verildi',1,.85,.2,5);log('WISH costume none ('..tostring(why)..') -> armour')end
  end
  if pick==1 then -- job 1507: the next locked form of the current hero; job 1510: fallback = the armour wish when every form is open
   local r,why=wishForm()
   if r and r.buff then toast('USTALIK HIZI +%50 - 5:00',1,.85,.2,6) -- Claude 2026-11-22 job 2185 MASTERY_BUFF
   elseif r and r.mastery then toast('DILEK KABUL: '..r.mastery..'!',1,.85,.2,6) -- job 1539
   elseif r then toast('DILEK KABUL: '..formTitle(r)..' formu acildi!',1,.85,.2,6)
   else pick=2;toast('Bu karakterin butun formlari acik: yerine zirh dilegi verildi',1,.85,.2,5);log('WISH form none ('..tostring(why)..') -> armour')end
  end
  if pick==2 then -- armour wish (job 792): full health + Ki as before, then the worn armour pieces (head / upper / lower) +10..20 % (one roll, two decimals)
   local hp,max=health(owner);if max then pcall(function()owner:SetPropertyValue('HealthPlayer',max)end)end
   local km=num(prop(owner,'KiMeterMaximum'));if km then pcall(function()owner:SetPropertyValue('KiMeter',km)end)end
   local worn;if M.SR then pcall(function()worn=M.SR.worn(owner)end)end
   if worn and #worn==0 then pcall(M.SR.grantPower,'DILEK');log('SHENRON armour wish: no armour worn -> permanent power +25 % (job 1513)')
   else
   local pct=math.floor((10+math.random()*10)*100+.5)/100
   writeLine('Mods/GokuMod/armor_boost_request.txt',string.format('%.2f',pct))
   toast(string.format('DILEK KABUL: takili zirhlar %%%.2f guclendi!',pct),1,.85,.2,6);log(string.format('SHENRON armour boost %.2f %%',pct))
   end
  end
  local KIND={'form','armor','costume','crystals','rival','senzu','rain','tournament','dragon'} -- job 1511; job 1515; job 1516
  log('SHENRON wish '..pick..' '..tostring(KIND[pick]))
  pcall(function()local f=io.open('Mods/GokuMod/wish_log.txt','a');if f then f:write(os.date('%Y-%m-%d %H:%M:%S')..' '..pick..' '..tostring(KIND[pick])..'\n');f:close()end end) -- job 810 stats (job 1510: + kind)
 end
 -- job 776 BALL_FLASH: every 30 s each ball flashes with the blast effect NS_Fx_Galaxy04 (small) and its light
 -- Claude 2026-11-22 job 2186 BALL_GLOW (user: 'ejder toplari hep parlasin'): the glow is continuous while a ball lies in the world. Galaxy04
 --  loops by itself (job 777), so ONE kept component per ball (b.glow, spawned again only if it is gone / stopped) and the light always on;
 --  checked once a second per ball (no per-frame spawn): radius / intensity follow the distance as before (3 m nearby -> 15 m from 100 m).
 --  Removed with the ball (pickup, 7 collected, moved, map change) through killFx as before.
 local function flash(pc,b,P,now)
  if not valid(flashSys)then flashSys=load(FLASH_FX,'NiagaraSystem')end
  local d=math.sqrt(dist2(b.pos,P))/100 -- metres
  if valid(flashSys)and valid(niagara)then
   local live=b.glow and valid(b.glow);if live then local okA,act=pcall(function()return b.glow:IsActive()end);if okA and act==false then pcall(function()b.glow:K2_DestroyComponent(b.glow)end);live=false end end -- Claude 2026-11-22 job 2186 BALL_GLOW
   if not live then b.glow=nil;pcall(function()local c=niagara:SpawnSystemAtLocation(pc,flashSys,{X=b.pos.X,Y=b.pos.Y,Z=b.pos.Z+40},{Pitch=0,Yaw=0,Roll=0},{X=.06,Y=.06,Z=.06},true,true,0,false);if valid(c)then b.glow=c end end)end -- Claude 2026-11-22 job 2186 BALL_GLOW: kept, not removed after 3 s
  end
  if b.light and valid(b.light)then pcall(function()
   local radius=math.min(1500,300+d*12) -- job 791 (user 10:01): cm, 3 m nearby -> 15 m from 100 m away
   b.light:SetAttenuationRadius(radius);b.light:SetIntensity(math.min(200000,8000+d*400));b.light:SetVisibility(true,false)
  end)b.lightOff=nil end -- Claude 2026-11-22 job 2186 BALL_GLOW: the light stays on
 end
 -- job 810 RADAR: ball + player positions for the KameMenu radar (other Lua state), every 0.5 s; empty file = no radar
 local LIVE='Mods/GokuMod/dragonballs_live.txt';local liveAt,liveEmpty=0,false
 local function writeLive(now,P)
  if now<liveAt then return end;liveAt=now+.5
  local extra={};pcall(function()if _G.GokuWorldFun then for _,l in ipairs(_G.GokuWorldFun.liveLines()or{})do extra[#extra+1]=l end end end)
  pcall(function()if M.SR and M.SR.liveLines then for _,l in ipairs(M.SR.liveLines())do extra[#extra+1]=l end end end) -- job 1516: dragon / rival = red radar dot (D)
  -- job 900: senzu 'S' / costume piece 'C'
  local nb=(P and on('dragonballs')and not balls.wishUntil)and #balls.list or 0
  if not P and #extra>0 then pcall(function()local _,pw=player(api);if pw then P=pw:K2_GetActorLocation()end end)end
  if not P or(nb==0 and #extra==0)then if not liveEmpty then local f=io.open(LIVE,'w');if f then f:close()end;liveEmpty=true end;return end
  local t={string.format('P %.0f %.0f %.0f',P.X,P.Y,P.Z)}
  if nb>0 then for _,b in ipairs(balls.list)do if b.pos then t[#t+1]=string.format('B %.0f %.0f %.0f',b.pos.X,b.pos.Y,b.pos.Z)end end end
  for _,l in ipairs(extra)do t[#t+1]=l end
  local f=io.open(LIVE,'w');if f then f:write(table.concat(t,'\n')..'\n');f:close()end;liveEmpty=false
 end
 local function ballsTick(pc,pawn,owner,now)
  if not on('dragonballs')then pcall(writeLive,now,nil);return end
  if balls.wishUntil then pcall(writeLive,now,nil)end
  if balls.wishUntil then return wishTick(pc,owner,now)end
  local w=pc:GetWorld();local wn=valid(w)and w:GetFullName()or''
  if wn~=balls.world then balls.world=wn;balls.list={};balls.spawnAt=now+20 end
  if not wn:find('Planet',1,true)then pcall(writeLive,now,nil);return end
  if not balls.resumeChecked then balls.resumeChecked=true -- Claude 2026-11-15 job 1520 (audit #1): 7 balls left in dragonballs.txt (game closed / crash
   -- between the 7th ball and the wish) -> Shenron is summoned again on the first planet tick of the session (before: stuck at 7/7 forever)
   if collected()>=7 then clearBalls();balls.wishUntil=now+60;balls.summoning=true;balls.summonWait=now+3;shenWant(true);log('DRAGONBALLS 7 held from an earlier session -> Shenron');return end
  end
  if balls.spawnAt and now>=balls.spawnAt then
   balls.spawnAt=nil
   local back=respawnAt();if back>0 and os.time()<back then balls.list=balls.list;return end
   if back>0 then writeCount(collected(),0)end
   local need=7-collected()-#balls.list
   if need>0 and assets()then
    local P=pawn:K2_GetActorLocation();local before=#balls.list
    for _=1,need do local ok,b=pcall(spawnBall,pc,pawn,P);if ok and b then balls.list[#balls.list+1]=b end end
    log('DRAGONBALLS spawned '..(#balls.list-before)..' (collected '..collected()..')');pcall(passDone,pc,'DRAGONBALLS',#balls.list-before)
    if #balls.list>before then toast('Bu gezegende '..#balls.list..' EJDERHA TOPU var!',1,.6,.1,4)end
    if 7-collected()-#balls.list>0 then balls.spawnAt=now+(#balls.list>before and 60 or 20)end -- far ground may not be loaded yet: retry the missing ones (sooner after an empty pass)
   elseif need>0 then log('DRAGONBALLS engine sphere unavailable')end
   balls.flashAt=now+5;return
  end
  if not balls.spawnAt and #balls.list==0 and collected()<7 then local back=respawnAt();if back>0 and os.time()>=back then balls.spawnAt=now+1 end end
  if #balls.list==0 then pcall(writeLive,now,nil);return end
  local P=pawn:K2_GetActorLocation();local nearest,nd=nil,math.huge
  pcall(writeLive,now,P)
  for i=#balls.list,1,-1 do local b=balls.list[i]
   if not valid(b.actor)then table.remove(balls.list,i)
   else local d=dist2(b.pos,P)
    if d<400*400 then
     pcall(killFx,b);pcall(function()b.actor:K2_DestroyActor()end);table.remove(balls.list,i)
     local n=collected()+1;writeCount(n);toast('EJDERHA TOPU '..n..'/7',1,.6,.1,4);log('DRAGONBALL '..n)
     pcall(playReward,pc)
     if n>=5 and n<7 then shenWant(true)end -- job 1512: Shenron assets first in the idle queue
     if n>=7 then clearBalls();balls.wishUntil=now+60;balls.summoning=true;balls.summonWait=now+3;shenWant(true)end -- job 1512: summon after the mesh is ready (<= 3 s)
    elseif d<nd then nearest,nd=b,d end
   end
  end
  local doFlash=now>=(balls.flashAt or 0);if doFlash then balls.flashAt=now+30
   -- job 904: a ball that is under a roof / inside a structure (placed before this fix) is moved: removed here, respawned next pass
   for i=#balls.list,1,-1 do local b=balls.list[i]
    if b.pos and not skyClear(pc,pawn,b.pos.X,b.pos.Y,b.pos.Z-45)then
     pcall(killFx,b);pcall(function()b.actor:K2_DestroyActor()end);table.remove(balls.list,i);balls.spawnAt=now+1;log('DRAGONBALL moved: was under a roof')
    end
   end
  end
  for _,b in ipairs(balls.list)do
   if now>=(b.glowAt or 0)then b.glowAt=now+1;pcall(flash,pc,b,P,now)end -- Claude 2026-11-22 job 2186 BALL_GLOW: once a second (was every 30 s)
   if b.fx then for j=#b.fx,1,-1 do local f=b.fx[j];if now>=f.off then if valid(f.c)then pcall(function()f.c:DeactivateImmediate()end);pcall(function()f.c:K2_DestroyComponent(f.c)end)end;table.remove(b.fx,j)end end end
   if b.lightOff and now>=b.lightOff then b.lightOff=nil;pcall(function()b.light:SetVisibility(false,false)end)end
  end
 end

 -- 7 SENZU BEAN (Claude 2026-11-05 job 830, user 12:19) -------------------------------------------------------------------------
 -- At most one bean on the map; the next one may appear 30 min after the last pickup (the first one on the first open-world planet).
 -- Land only (same ground / water test as the dragon balls), small green glow, picked up within 4 m, held max 3 (job 2320; was 1).
 -- H eats it (job 1150; was Numpad 9): health + Ki full. ZENKAI: only when zen.low is already confirmed, the full health from the bean counts
 -- (damageTick gives the +25 % on its next tick); an unconfirmed low-health candidate is dropped so the bean never starts one.
 -- State: Mods/GokuMod/senzu.txt line 1 = held (0/1), line 2 = os.time() from when a new bean may spawn. Off: fun_senzu.txt = off.
 local SENZU_FILE,SENZU_EVERY='Mods/GokuMod/senzu.txt',1800 -- Claude 2026-11-21 job 2183 RESPAWN_RESTORE (user: 'dragonball vs resetlenme surelerini olmasi gerektigi gibi yap'): job 1533 test value 5 s undone (30 min)
 local function senzuRaw()local f=io.open(SENZU_FILE,'r');if not f then return 0,0 end;local h=tonumber(f:read('*l')or'')or 0;local n=tonumber(f:read('*l')or'')or 0;f:close();return math.max(0,math.floor(h)),n end -- job 1515: a count (SENZU KESESI)
 local function senzuWrite(h,n)local f=io.open(SENZU_FILE,'w');if f then f:write(tostring(h)..'\n'..tostring(n));f:close()end end
 local SENZU_MAX=3;_G.GokuSenzuMax=SENZU_MAX -- Claude 2026-11-22 job 2320 SENZU_MAX3 (user 17:29: 've senzu'yu maks 3 yapalim'): the senzu pouch holds at most 3 beans
 local function senzuRead()local h,n=senzuRaw();return math.min(SENZU_MAX,h),n end -- job 2320: every reader sees at most 3
 local function senzuClamp(why)local ok,e=pcall(function()local h,n=senzuRaw();if h>SENZU_MAX then senzuWrite(SENZU_MAX,n);log('SENZU clamp '..h..' -> '..SENZU_MAX..' ('..tostring(why)..')')end end);if not ok then log('SENZU clamp '..tostring(e))end end
 senzuClamp('load');pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then senzuClamp('save slot')end end)end) -- job 2320: a stored count above 3 is cut to 3 (load / save slot change)
 local senzu={world=nil,bean=nil,tryAt=0,fullMsg=0}
 Travel.listen(function()senzu.bean=nil;senzu.world=nil end)
 local function spawnSenzu(pc,pawn,P)
  pcall(scanWater,pc)
  for _=1,30 do -- job 904: more candidates
   local ang=math.random()*math.pi*2;local r=(60+math.random()*340)*100 -- 60..400 m away
   local x,y=P.X+math.cos(ang)*r,P.Y+math.sin(ang)*r;local z=ground(pc,pawn,x,y,P.Z)
   if z then
    local tr={Translation={X=x,Y=y,Z=z+20},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=.25,Y=.25,Z=.35}}
    local cls=StaticFindObject('/Script/Engine.StaticMeshActor')
    local a=gs:BeginDeferredActorSpawnFromClass(pc,cls,tr,1,nil);if not valid(a)then return end
    gs:FinishSpawningActor(a,tr)
    local c=prop(a,'StaticMeshComponent')
    if valid(c)then
     pcall(function()c:SetMobility(2)end);pcall(function()c:SetStaticMesh(mesh)end);pcall(function()c:SetCollisionEnabled(0)end)
     pcall(function()local mid=mlib:CreateDynamicMaterialInstance(pc,mat,FName('None'),0);mid:SetVectorParameterValue(FName('Color'),{R=.25,G=.85,B=.15,A=1});c:SetMaterial(0,mid)end)
    end
    pcall(function()a:K2_SetActorScale3D({X=.25,Y=.25,Z=.35})end)
    local light
    pcall(function()
     local lc=StaticFindObject('/Script/Engine.PointLightComponent')
     light=a:AddComponentByClass(lc,false,{Translation={X=0,Y=0,Z=40},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false)
     if valid(light)then light:SetLightColor({R=.3,G=1,B=.2,A=1},true);light:SetAttenuationRadius(500);light:SetIntensity(15000);light:SetVisibility(true,false)end
    end)
    return {actor=a,pos={X=x,Y=y,Z=z+20},light=valid(light)and light or nil}
   end
  end
 end
 local function senzuTick(pc,pawn,now)
  if not on('senzu')then return end
  local w=pc:GetWorld();local wn=valid(w)and w:GetFullName()or''
  if wn~=senzu.world then senzu.world=wn;senzu.bean=nil;senzu.tryAt=now+25 end -- job 2183: 1533 test value 5 undone
  if not wn:find('Planet',1,true)then return end
  local held,nextAt=senzuRead() -- job 2183: the 1533 wait cut is gone
  if senzu.bean and not valid(senzu.bean.actor)then senzu.bean=nil end
  if not senzu.bean then
   if now<senzu.tryAt or os.time()<nextAt or not assets()then return end
   local P=pawn:K2_GetActorLocation();local ok,b=pcall(spawnSenzu,pc,pawn,P)
   pcall(passDone,pc,'SENZU',(ok and b)and 1 or 0)
   if ok and b then senzu.bean=b;senzu.checkAt=now+30;log(string.format('SENZU spawned %.0f m away',math.sqrt(dist2(b.pos,P))/100));toast('Yakinlarda bir SENZU FASULYESI parliyor!',.4,1,.3,4)
   else senzu.tryAt=now+30 end -- far ground may not be loaded yet
   return
  end
  if now>=(senzu.checkAt or 0)then senzu.checkAt=now+30 -- job 904: a bean under a roof is moved
   if not skyClear(pc,pawn,senzu.bean.pos.X,senzu.bean.pos.Y,senzu.bean.pos.Z-20)then pcall(function()senzu.bean.actor:K2_DestroyActor()end);senzu.bean=nil;senzu.tryAt=now+1;log('SENZU moved: was under a roof');return end
  end
  local P=pawn:K2_GetActorLocation()
  if dist2(senzu.bean.pos,P)<400*400 then
   if held>=SENZU_MAX then if now>=senzu.fullMsg then senzu.fullMsg=now+20;toast('Senzu kesesi dolu ('..held..'/'..SENZU_MAX..')',.4,1,.3,3)end;return end -- job 2320: full pouch = the bean stays on the ground
   pcall(function()senzu.bean.actor:K2_DestroyActor()end);senzu.bean=nil
   held=math.min(SENZU_MAX,held+1);senzuWrite(held,os.time()+math.floor(SENZU_EVERY*(tonumber(rawget(_G,'GokuHeroCooldownX'))or 1))) -- job 1398 ZAMAN YOLCUSU
  ;pcall(playReward,pc)
   toast('SENZU FASULYESI alindi! ('..held..'/'..SENZU_MAX..', H: ye)',.4,1,.3,4);log('SENZU picked up ('..held..'/'..SENZU_MAX..')') -- job 2320
  end
 end
 -- job 1150 (user 22:13): senzu moved from Numpad 9 to H (rush is shelved). Ignored with Ctrl / Shift / Alt held, in photo mode and menus.
 local senzuKeys={}
 local function kdown(pc,n)local k=senzuKeys[n];if not k then k={KeyName=FName(n)};senzuKeys[n]=k end;local ok,d=pcall(function()return pc:IsInputKeyDown(k)end);return ok and d==true end
 pcall(function(f)return require('goku_keybinds').reg('senzu',f)end,function()Travel.queue(function()local ok,e=pcall(function() -- CLAUDE 2650 KEYBINDS (no file = H)
  if not on('senzu')then return end
  local pc,pawn,owner=player(api);if not pc then return end
  if(Travel.photoActive and Travel.photoActive())or prop(pc,'bShowMouseCursor')==true then return end
  if not(package.loaded.goku_keybinds and package.loaded.goku_keybinds.hasMods('senzu'))then -- CLAUDE 2650 KEYBINDS -- CLAUDE 2652 KEYBINDS_LIVE
  for _,m in ipairs({'LeftControl','RightControl','LeftShift','RightShift','LeftAlt','RightAlt'})do if kdown(pc,m)then return end end end
  local held,nextAt=senzuRead()
  if held<1 then toast('Senzu fasulyen yok',.7,.7,.7,2);return end
  local hp,max=health(owner);if not max then return end
  if zen.cand and not zen.low then zen.cand=nil end -- the bean never confirms a Zenkai by itself
  pcall(function()owner:SetPropertyValue('HealthPlayer',max)end)
  local km=num(prop(owner,'KiMeterMaximum'));if km then pcall(function()owner:SetPropertyValue('KiMeter',km)end)end
  _G.GokuSenzuEatenAt=os.clock();senzuWrite(held-1,nextAt);pcall(playReward,pc) -- job 1515: one of the count -- job 1398 hero passives (SENZUSUZ, SAIYAN IYILESMESI)
 
  pcall(function()if _G.GokuWorldFun then _G.GokuWorldFun.repair('senzu')end end) -- job 900 battle damage
  toast('SENZU! Can ve ki tamamen doldu (kalan '..(held-1)..'/'..SENZU_MAX..')',.4,1,.3,4) -- job 2320
  log('SENZU eaten'..(zen.low and' (Zenkai ready: counts as full health)'or''))
 end);if not ok then log('SENZU key '..tostring(e))end end)end)

 -- job 900 WORLD FUN (goku_world_fun.lua)
 local world
 do local ok,e=pcall(function()
  world=require('goku_world_fun').start({api=api,log=api.log,valid=valid,prop=prop,num=num,toast=toast,on=on,readLine=readLine,writeLine=writeLine,
   dist2=dist2,gs=gs,mlib=mlib,niagara=niagara,Travel=Travel,load=load,FLASH_FX=FLASH_FX,ground=ground,scanWater=scanWater,skyClear=skyClear,passDone=passDone,playReward=playReward,
   health=health,fight=fight,friends=friends,player=function()return player(api)end,shapes=function()if assets()then return mesh,mat end end,
   balls=function()return balls end,senzuBean=function()return senzu.bean end,zen=function()return zen end})
 end);if not ok then log('WORLD baslatilamadi '..tostring(e))end end
 if M.SR and M.SR.setFx then pcall(M.SR.setFx,{gs=gs,sys=sys,mlib=mlib,niagara=niagara,load=load,FLASH_FX=FLASH_FX,playReward=playReward,shapes=function()if assets()then return mesh,mat end end})end -- CLAUDE 2370 SHENRON_DROP: engine helpers for the dropped Shenron rewards
 -- Claude 2026-11-21 job 2213 MERHAMET: sparing bonus (goku_mercy_spare: +1 % power per spared enemy, _G.GokuMercyPower in refreshPower)
 local mercySpare;do local okM,m=pcall(require,'goku_mercy_spare');if okM and type(m)=='table'then local okS,e=pcall(m.start,{log=api.log,refresh=refreshPower,Travel=Travel});if okS then mercySpare=m else log('MERCY '..tostring(e))end end end
 local errs={}
 local function guard(name,fn,...)local ok,e=pcall(fn,...);if not ok and errs[name]~=tostring(e)then errs[name]=tostring(e);log(name..' '..tostring(e))end end
 Travel.loop(250,function()
  local pc,pawn,owner=player(api);if not pc then return end
  local now=os.clock()
  if ZStats then guard('ZSTATS',ZStats.tick,api,owner,(on('zenkai')and not _G.GokuVanilla)and zenkai or 1,log)end -- job 1376 ZENKAI_STATS
  refreshPower()
  guard('DAMAGE',damageTick,owner,now)
  if mercySpare then guard('MERCY',mercySpare.tick,pc,pawn,owner,now)end -- job 2213
  guard('COVER',coverTick,pawn,owner)
  guard('SHENRON_FORMS',legacyTick) -- job 1507
  if M.SR then guard('SHENRON_RIVAL',M.SR.tick,pc,pawn,owner,now)end -- job 1511
  -- job 1544: KRISTAL YAGMURU tick removed (crystal rain is out of the mod)
  if M.SR and M.SR.dragonTick then guard('DRAGON_HUNT',M.SR.dragonTick,pc,pawn,owner,now)end -- job 1516
  guard('DUMMY',dummyTick,now)
  guard('BALLS',ballsTick,pc,pawn,owner,now)
  guard('SHENRON_FX',shenFxTick,now) -- job 1545: appear / vanish effects kept <= 100 m
  guard('SENZU',senzuTick,pc,pawn,now)
  if world then guard('WORLD',world.tick,pc,pawn,owner,now)end
 end)
 log('ready (Numpad 7 yoldas emri, Numpad 8 kukla, H senzu)')
end
return M
