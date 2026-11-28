-- Claude 2026-11-07 job 1397 HERO_PASSIVES2 core (GokuMod state, player only). One place for the new hero passives of jobs 1397-1399:
--  * switches   goku_hero_passives_list (key -> Mods/GokuMod/hp_<key>.txt, 'off' = off, default on), read at most every 2 s;
--               FORM PASIFLERI off (Mods/GokuMod/fun_passives.txt) and P / F1 vanilla (_G.GokuVanilla) turn every one off
--  * fight      the fight of goku_fight (GokuKameMenu fight_state.txt '<0|1> <seconds> <enemy/me ratio>', 12 s grace period); a new
--               fight starts on 0 -> 1 (or when the seconds counter falls), it ends when the file says 0 again
--  * hits       a hit WE landed = the lock-on target's health went down between two 200 ms samples (one per sample)
--  * hooks      goku_power_extras.tick (200 ms) -> M.tick; formChanged; the damage factor (M.damage) and a dirty flag (M.takeDirty);
--               goku_costume_passives.stat -> M.stat (per damage stat); main.lua BROLY / Kale refund -> M.liveDR; Trunks crit -> M.critExtra
--  * bridge     Mods/GokuMod/hero_passive_state.txt 'key value' lines for GokuKameMenu (beam factor, counter) and GokuVisualPreview
--               (dodge penalty, Gogeta counter), stamped (os.time) so a stale file counts as off; written on change, at least every 2 s
--  * modules    goku_hero_passives2 (1397), goku_hero_passives3 (1398), goku_hero_passives4 (1399), goku_hero_passives5 (1400); a missing one is skipped
-- job 1398 (core v2): + companion view (_G.GokuCompanionView from goku_companions, 0.5 s), absorb (health given back after a hit, the
--  largest request wins), attack speed factor (M.rate -> goku_power_extras PlayRate), forced crit (M.forceCrit), DR row title.
-- Every value is a double; health writes stay below the companion 3e38 cap (the player is a double too). No scans, no real async.
local M={VERSION=1398,STATE_FILE='Mods/GokuMod/hero_passive_state.txt',FIGHT_FILE='Mods/GokuKameMenu/fight_state.txt',
 DR_FILE='Mods/GokuMod/companion_dr_live.txt',MODS={'goku_hero_passives2','goku_hero_passives3','goku_hero_passives4','goku_hero_passives5'},BAND=1.10}
local okL,List=pcall(require,'goku_hero_passives_list');if not okL then List={LIST={},BY={},file=function(k)return'Mods/GokuMod/hp_'..k..'.txt'end}end
M.List=List
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function valid(o)if type(o)~='userdata'and type(o)~='table'then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function line(p)local ok,v=pcall(function()local f=io.open(p,'r');if not f then return nil end;local s=f:read('*l');f:close();return s end);if ok then return v end end
M.finite,M.valid,M.prop,M.line=finite,valid,prop,line
-- logging: 'HERO_PASSIVE <hero> <title> ...', at most 30 lines per passive key and one per 1.5 s per key
local logs={}
function M.log(key,text)
 local r=logs[key]or{n=0,at=-10};logs[key]=r;local now=os.clock()
 if r.n>=30 or(now-r.at<1.5 and now>=r.at)then return end;r.n=r.n+1;r.at=now
 local p=List.BY[key];print('[GokuMod] HERO_PASSIVE '..(p and(p.hero..' '..p.title)or key)..' '..tostring(text)..'\n')
end
-- toast in its own in-place slot, throttled per key (default 1.5 s)
local toasts={}
function M.toast(key,text,rgb,sec,gap)
 local now=os.clock();local at=toasts[key];if at and now-at<(gap or 1.5)and now>=at then return end;toasts[key]=now
 pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write('@hero2@'..text..'|'..(rgb or'1,.8,.35')..'|'..tostring(sec or 2.5)..'\n');f:close()end end)
end
-- switches
local sw,swAt={},-10
local master=true
local function readSwitches()
 local now=os.clock();if now-swAt<2 and now>=swAt then return end;swAt=now
 master=((line('Mods/GokuMod/fun_passives.txt')or''):lower():find('off',1,true))==nil
 sw={};for _,p in ipairs(List.LIST or{})do sw[p.key]=((line(List.file(p.key))or''):lower():match('^%s*off'))==nil end
end
function M.master()readSwitches();return master and not rawget(_G,'GokuVanilla')end
function M.on(key)readSwitches();if not master or rawget(_G,'GokuVanilla')then return false end;return sw[key]~=false end
function M.forceRead()swAt=-10 end
-- live state shared by the modules
local S={form=nil,fam=nil,hp=nil,mx=nil,ratioHp=1,fight={id=0,on=false,secs=0,ratio=nil},fightAt=-10,lock=nil,dirty=false,pas=true}
M.S=S
function M.markDirty()S.dirty=true end
local mods
function M.mods()
 if mods then return mods end
 mods={}
 for _,n in ipairs(M.MODS)do local ok,m=pcall(require,n)
  if ok and type(m)=='table'then mods[#mods+1]=m;if m.init then pcall(m.init,M)end
  elseif not tostring(m):find('not found',1,true)then print('[GokuMod] HERO_PASSIVE module '..n..': '..tostring(m)..'\n')end
 end
 return mods
end
local function each(fn,...)for _,m in ipairs(M.mods())do if m[fn]then local ok,e=pcall(m[fn],M,...);if not ok then M.log('error_'..fn,tostring(e))end end end end
M.each=each
-- fight state (1 s)
function M.parseFight(s)
 if type(s)~='string'then return nil end
 local a,b,c=s:match('^%s*(%d)%s+(%-?[%d%.]+)%s*(%S*)');if not a then return nil end
 return a=='1',tonumber(b)or 0,tonumber(c)
end
local function readFight(now)
 if now-S.fightAt<1 and now>=S.fightAt then return end;S.fightAt=now
 local on,secs,ratio=M.parseFight(line(M.FIGHT_FILE));if on==nil then return end
 local F=S.fight
 if on and(not F.on or secs+2<(F.secs or 0))then
  if F.on then each('fightEnd',F.id)end
  F.id=F.id+1;F.on=true;F.secs=secs;F.ratio=ratio;F.startAt=now;S.dirty=true;each('fightStart',F.id)
 elseif on then F.secs=secs;F.ratio=ratio
 elseif F.on then F.on=false;F.ratio=nil;S.dirty=true;each('fightEnd',F.id)end
end
M.readFight=readFight
-- stronger target: the fight ratio (enemy / me, same sqrt(maxHP) x sqrt(best damage) rating as goku_tempo / punch job 1386) above +10 %
function M.stronger()local r=S.fight.ratio;return S.fight.on and finite(r)and r>M.BAND end
function M.weaker()local r=S.fight.ratio;return S.fight.on and finite(r)and r>0 and r<1/M.BAND end
local function health(a)for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then return v,k end end end
M.health=health
local function lockOf(actor,pawn)local t=prop(actor,'LockONActor');if not valid(t)and pawn then t=prop(pawn,'LockONActor')end;if valid(t)then return t end end
M.lockOf=lockOf
-- companion DR pool of an actor (GokuMod goku_companion_dr live file, 0.5 s cache): pct, native scale
local drLive,drAt={},-10
function M.drOf(a)
 local now=os.clock()
 if now-drAt>.5 or now<drAt then drAt=now;local t={}
  pcall(function()local f=io.open(M.DR_FILE,'r');if f then for l in f:lines()do local n,p,s=l:match('^(.-)\t([^\t]+)\t([^\t]+)');if n then t[n]={pct=tonumber(p),s=tonumber(s),title=l:match('^.-\t[^\t]+\t[^\t]+\t(.*)$')}end end;f:close()end end)
  drLive=t end
 local ok,n=pcall(function()return a:GetFullName()end);if not ok then return nil end;return drLive[n]
end
-- bridge file
local bridge={last=nil,at=-10}
local function writeBridge(now)
 local t={on=M.master()and'1'or'0',form=tostring(S.form or'-'),fight=tostring(S.fight.id)..' '..(S.fight.on and'1'or'0')}
 each('bridge',t)
 local keys={};for k in pairs(t)do keys[#keys+1]=k end;table.sort(keys)
 local body={};for _,k in ipairs(keys)do body[#body+1]=k..' '..tostring(t[k])end;body=table.concat(body,'\n')
 if body==bridge.last and now-bridge.at<2 and now>=bridge.at then return end
 bridge.last=body;bridge.at=now
 pcall(function()local f=io.open(M.STATE_FILE,'w');if f then f:write('stamp '..os.time()..'\n'..body..'\n');f:close()end end)
end
-- 200 ms from goku_power_extras.tick (after the main.lua BROLY / Kale refund of this sample)
function M.tick(actor,pc,pawn,n,f,hp,mx,now,pas)
 now=now or os.clock()
 S.pas=pas~=false;S.actor=actor;S.pc=pc;S.pawn=pawn;S.form=n;S.fam=f
 local lastHp,lastMx=S.hp,S.mx
 S.hp,S.mx=hp,mx
 if finite(hp)and finite(mx)and mx>0 then S.ratioHp=math.max(0,hp/mx)end
 readFight(now)
 -- hits we landed on the lock-on target
 local t=pawn and lockOf(actor,pawn)
 if t then local h=health(t);local ok,key=pcall(function()return t:GetFullName()end)
  if h and ok then
   local L=S.lock
   if L and L.key==key and h<L.h then each('onHit',t,L.h-h,h)end
   S.lock={key=key,h=h}
  else S.lock=nil end
 else S.lock=nil end
 -- health we lost since the last sample (same max): 'onHurt' (after the DR refund)
 if finite(lastHp)and finite(hp)and finite(lastMx)and finite(mx)and mx>0 and math.abs(mx-lastMx)<=mx*1e-6 and hp<lastHp then
  local taken=lastHp-hp;local back=0
  for _,m in ipairs(M.mods())do if m.absorb then local ok,x=pcall(m.absorb,M,taken,hp,mx);if ok and finite(x)and x>back then back=x end end end -- job 1398
  if back>0 and hp>0 and valid(actor)then back=math.min(back,taken);local nh=math.min(mx,hp+back);pcall(function()actor:SetPropertyValue('HealthPlayer',nh);actor:WidgetHealth()end);S.hp=nh;hp=nh;taken=taken-back end
  if taken>0 then each('onHurt',taken,hp,mx)end
 end
 each('tick',now)
 writeBridge(now)
end
function M.formChanged(from,to)S.form=to;each('formChanged',from,to)end
function M.damage()local d=1;for _,m in ipairs(M.mods())do if m.damage then local ok,x=pcall(m.damage,M);if ok and finite(x)and x>0 then d=d*x end end end;return d end
function M.stat(s)local d=1;for _,m in ipairs(M.mods())do if m.stat then local ok,x=pcall(m.stat,M,s);if ok and finite(x)and x>0 then d=d*x end end end;return d end
function M.liveDR(name,r)for _,m in ipairs(M.mods())do if m.liveDR then local ok,x=pcall(m.liveDR,M,name,r);if ok and finite(x)then r=math.max(0,math.min(.99,x))end end end;return r end
function M.critExtra(t,d,n)local x=d;for _,m in ipairs(M.mods())do if m.critExtra then local ok,v=pcall(m.critExtra,M,t,d,n);if ok and finite(v)and v>x then x=v end end end;return x end
function M.rate()local d=1;for _,m in ipairs(M.mods())do if m.rate then local ok,x=pcall(m.rate,M);if ok and finite(x)and x>0 then d=d*x end end end;return math.max(.5,math.min(2,d))end
function M.forceCrit(t,n)for _,m in ipairs(M.mods())do if m.forceCrit then local ok,x=pcall(m.forceCrit,M,t,n);if ok and x then return true end end end;return false end
-- companions around the player (goku_companions view): list of {friend, title, form, d (cm), hp, dead, actor}
function M.companions()local v=rawget(_G,'GokuCompanionView');return type(v)=='table'and v or{}end
function M.friendNear(maxD,pred)for _,c in ipairs(M.companions())do if c.friend and not c.dead and(c.d or 1e9)<=maxD and(not pred or pred(c))then return c end end end
function M.takeDirty()local d=S.dirty;S.dirty=false;return d end
-- F3 card lines: hero -> list. One passive on: title + detail line; more: titles only (<= 24 chars each). Off passives are not shown.
function M.cardLines()
 local by={}
 for _,p in ipairs(List.LIST or{})do if p.hero~='Herkes'and M.on(p.key)then by[p.hero]=by[p.hero]or{};table.insert(by[p.hero],p)end end
 local out={}
 for hero,ps in pairs(by)do local t={}
  if #ps==1 then t[1]=ps[1].title;t[2]=ps[1].detail else for _,p in ipairs(ps)do t[#t+1]=p.title end end
  out[hero]=t
 end
 return out
end
return M
