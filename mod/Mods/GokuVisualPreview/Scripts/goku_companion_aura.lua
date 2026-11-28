-- Claude 2026-11-20 job 1750 COMPANION_AURA (user 20.11: 'numpad 3 teki herolarinda auralari olucak benim auram f4 ile acik veya kapali
--  olup olmamasina bagli olarak onlarinki de onu takip edicek parlaklik ayarlari da bizim ayarladigimiz kisimla ayni olucak').
--  Every Numpad 3 hero (friend, enemy, spar) gets the player's Sparking Zero aura: the SAME goku_dbsz_aura module instance (same loaded
--  PS_EF_* systems, same rolling copies, same per-part brightness / size / density readers of the AURA tab, same AURA BOYUTU, same
--  aura_flow.txt switches), only the actor / body / form / charge come from the companion. F4 (main.lua auraEnabled) switches every
--  companion aura together with the player's; the menu / cinematic quiet of the player quiets them too.
--  Source of truth: GokuMod goku_companions writes Mods/GokuMod/companion_aura_live.txt (other Lua state; checked at 10 Hz, written only on a change, 2 s
--  heartbeat): actor \t body component \t form \t c|- (ki charge) \t transform target|- \t pelvis offset \t distance \t side.
--  Crash rules: every tick both the actor and the body are found again BY PATH (StaticFindObject, no FindAllOf / world scan) and
--  compared by address with what the aura was built on; a missing / different object = the aura's handles are dropped WITHOUT any call
--  on them (the components die with their owner). Map change (Travel.listen) drops everything the same way. Game thread only (Travel.loop).
--  Cost cap: at most M.MAX heroes (nearest first, within M.RANGE cm), one 100 ms shared-scheduler loop, the file read every 0.1 s.
--  Optional Mods/GokuVisualPreview/companion_aura.txt: on=off | max=4 | range=10000 (re-read every 2 s).
local M={LIVE='Mods/GokuMod/companion_aura_live.txt',CFG='Mods/GokuVisualPreview/companion_aura.txt',ON=true,MAX=4,RANGE=10000,
 STALE=6,READ=.1,TICK=100}
M.ents={} -- actor path -> {active=<aura state>,actorAddr,compPath,compAddr,title,sig}
M.stats={ticks=0,finds=0,syncs=0,reads=0,drops=0,stops=0,ms=0}
local aura,enabledFn,pausedFn,log,Travel
local function L(s)if log then pcall(log,'COMPANION_AURA '..s)end end
local function addrOf(o)local ok,v=pcall(function()return o:GetAddress()end);if ok then return v end end
local function refind(full)
 M.stats.finds=M.stats.finds+1
 if Travel and Travel.refind then return Travel.refind(full)end
 local p=type(full)=='string'and(full:match('^%S+%s+(.+)$')or full);if not p then return nil end
 local ok,o=pcall(StaticFindObject,p);if not ok or o==nil then return nil end
 local okV,v=pcall(function()return o:IsValid()end);if okV and v==true then return o end
end
-- pure: catalog form name (Numpad 3 'OWN_<name>' without the prefix) -> the aura form name the player uses, nil = no SZ aura family
function M.formOf(name,forms)
 if type(name)~='string'or name==''or name=='-'then return nil end
 forms=forms or(aura and aura.forms)or{}
 if forms[name]then return name end
 if name:match('^Goku.')and forms[name:sub(5)]then return name:sub(5)end -- GokuSSB -> SSB, GokuCCGoku -> CCGoku (GokuAFSSJ8 / GokuTBSSJ4 are kept above)
 return nil
end
-- pure: file text -> stamp, rows
function M.parse(text)
 local stamp,rows=nil,{}
 for line in tostring(text or''):gmatch('[^\r\n]+')do
  local s=line:match('^stamp\t(%d+)')
  if s then stamp=tonumber(s)else
   local a,b,f,c,t,o,d,side=line:match('^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)$')
   if a then rows[#rows+1]={actor=a,body=b,form=f,charging=c=='c',trans=t~='-'and t or nil,offset=tonumber(o)or 0,dist=tonumber(d)or -1,side=side}end
  end
 end
 return stamp,rows
end
-- pure: the heroes that get an aura (nearest first; distance unknown = last), at most max within range
function M.pick(rows,max,range)
 local list={}
 for _,r in ipairs(rows)do if r.dist<0 or r.dist<=range then list[#list+1]=r end end
 table.sort(list,function(x,y)local dx=x.dist<0 and 1e18 or x.dist;local dy=y.dist<0 and 1e18 or y.dist;if dx~=dy then return dx<dy end;return x.actor<y.actor end)
 local out={};for i=1,math.min(#list,max)do out[list[i].actor]=list[i]end
 return out
end
local cfgAt
local function readCfg(now)
 if cfgAt and now<cfgAt and now>=cfgAt-4 then return end;cfgAt=now+2
 local on,max,range=true,4,10000
 local ok,f=pcall(io.open,M.CFG,'r')
 if ok and f then for line in f:lines()do local k,v=line:match('^%s*([%a_]+)%s*=%s*(.-)%s*$')
  if k=='on'then on=not(v=='off'or v=='0'or v=='false')
  elseif k=='max'and tonumber(v)then max=math.max(0,math.min(16,math.floor(tonumber(v))))
  elseif k=='range'and tonumber(v)then range=math.max(100,tonumber(v))end end;f:close()end
 if on~=M.ON or max~=M.MAX or range~=M.RANGE then M.ON,M.MAX,M.RANGE=on,max,range;L(string.format('settings on=%s max=%d range=%.0f cm',tostring(on),max,range))end
end
local readAt,rows=nil,{}
local function readLive(now)
 if readAt and now<readAt and now>=readAt-1 then return rows end;readAt=now+M.READ
 M.stats.reads=M.stats.reads+1
 local text;local ok,f=pcall(io.open,M.LIVE,'r');if ok and f then text=f:read('*a');f:close()end
 local stamp,r=M.parse(text)
 if not stamp or os.time()-stamp>M.STALE or stamp<(M.resetStamp or 0)then rows={}else rows=r end -- stale / older than the last map change = nobody
 return rows
end
-- forget an aura WITHOUT touching any of its handles (owner gone / different object / map change)
local function drop(ent,why)
 if ent.active and ent.active.dbszAura then M.stats.drops=M.stats.drops+1;L('drop '..tostring(ent.title)..' ('..why..'): handles released untouched')end
 if ent.active then ent.active.dbszAura=nil;ent.active.actor=nil;ent.active.component=nil end
 ent.compAddr=nil;ent.compPath=nil
end
-- stop an aura cleanly when its body is still the same live object, else drop
local function stopEnt(ent,why)
 local A=ent.active
 if not(A and A.dbszAura)then drop(ent,why);return end
 local comp=ent.compPath and refind(ent.compPath)
 if comp and ent.compAddr and addrOf(comp)==ent.compAddr then
  A.component=comp;A.dbszAura.component=comp;M.stats.stops=M.stats.stops+1
  local ok,e=pcall(aura.stop,A,true);if not ok then L('stop '..tostring(e))end
  A.dbszAura=nil;L('stop '..tostring(ent.title)..' ('..why..')')
 else drop(ent,why..', body gone')end
end
local function stopAll(why)for _,ent in pairs(M.ents)do stopEnt(ent,why)end end
function M.reset()
 -- LoadMap pre-hook (Travel.listen): Lua values only, no game call
 for _,ent in pairs(M.ents)do if ent.active then ent.active.dbszAura=nil;ent.active.actor=nil;ent.active.component=nil end end
 M.ents={};rows={};readAt=nil;M.resetStamp=os.time()+1;M.wasOn=nil
end
local function phaseOf(A)local d=A.dbszAura;return d and d.phase or'off'end
local function syncOne(r,enabled)
 local ent=M.ents[r.actor]
 local actor=refind(r.actor)
 if not actor then if ent then drop(ent,'actor not found');M.ents[r.actor]=nil end;return end
 local aAddr=addrOf(actor)
 if ent and ent.actorAddr and ent.actorAddr~=aAddr then drop(ent,'other actor at this path');ent=nil end
 local comp=refind(r.body)
 if not comp then if ent then stopEnt(ent,'body not found')end;return end
 local cAddr=addrOf(comp)
 if not ent then ent={active={companion=true,form=r.form},actorAddr=aAddr,title=(r.actor:match('[%.:]([^%.:]+)$')or r.actor)};M.ents[r.actor]=ent end
 local A=ent.active
 if ent.compAddr and ent.compAddr~=cAddr then stopEnt(ent,'body switched (flight / ground)')end -- the old body is checked by its own path
 local form=M.formOf(r.form);local trans=r.trans and M.formOf(r.trans)
 A.actor=actor;A.component=comp;A.form=form or r.form;A.charging=r.charging==true;A.transition=trans and{form=trans}or nil;A.brolyOffset=r.offset
 if A.dbszAura then A.dbszAura.component=comp end -- same object (address checked above), fresh handle
 ent.actorAddr=aAddr;ent.compPath=r.body;ent.compAddr=cAddr
 M.stats.syncs=M.stats.syncs+1
 local ok,res=pcall(aura.sync,A,enabled and form~=nil,nil)
 if not ok then L('sync '..tostring(ent.title)..': '..tostring(res));return end
 local sig=tostring(form)..'|'..phaseOf(A)..'|'..tostring(enabled)
 if sig~=ent.sig then ent.sig=sig
  L(string.format('%s %s form=%s family=%s phase=%s aura=%s%s',r.side,ent.title,tostring(r.form),tostring(form and aura.forms[form]),phaseOf(A),enabled and'on'or'off (F4)',form and''or' (no Sparking Zero aura family for this form, like the player)'))end
end
function M.tick()
 if not(aura and aura.ready)then return end
 local t0=os.clock();M.stats.ticks=M.stats.ticks+1
 readCfg(t0)
 local enabled=M.ON and enabledFn()==true
 if M.wasOn~=enabled then M.wasOn=enabled;L('F4 / settings: hero auras '..(enabled and'on'or'off')..' (follows the player aura)')end
 if pausedFn and pausedFn()==true then -- game menu / cinematic: like the player's aura, released at once (no end burst), back afterwards
  if not M.paused then M.paused=true;stopAll('game menu / cinematic');L('paused (game menu / cinematic)')end
  M.stats.ms=M.stats.ms+(os.clock()-t0);return
 elseif M.paused then M.paused=nil;L('resumed')end
 local want=M.pick(readLive(t0),M.MAX,M.RANGE)
 for key,ent in pairs(M.ents)do if not want[key]then stopEnt(ent,'left the Numpad 3 list / dead / far');M.ents[key]=nil end end
 if not enabled then
  -- F4 off: one stop per aura (with its end burst through sync), then no per-tick work at all
  local any=false;for _,ent in pairs(M.ents)do if ent.active.dbszAura then any=true end end
  if not any then M.stats.ms=M.stats.ms+(os.clock()-t0);return end
 end
 for _,r in pairs(want)do syncOne(r,enabled)end
 M.stats.ms=M.stats.ms+(os.clock()-t0)
 if not M.perfAt then M.perfAt=t0+60 elseif t0>=M.perfAt or t0<M.perfAt-120 then M.perfAt=t0+60
  local n=0;for _ in pairs(M.ents)do n=n+1 end
  L(string.format('PERF 60 s: %d heroes, %d ticks %.1f ms total (%.2f ms/tick), %d path look-ups, %d syncs, %d file reads, %d drops, %d stops',n,M.stats.ticks,M.stats.ms*1000,M.stats.ticks>0 and M.stats.ms*1000/M.stats.ticks or 0,M.stats.finds,M.stats.syncs,M.stats.reads,M.stats.drops,M.stats.stops))
  M.stats={ticks=0,finds=0,syncs=0,reads=0,drops=0,stops=0,ms=0}
 end
end
-- opts: aura (goku_dbsz_aura), enabled() (main.lua auraEnabled = F4), paused() (menu / cinematic quiet), log, travel (goku_travel_guard)
function M.start(opts)
 if M.started then return end;M.started=true
 aura=opts.aura;enabledFn=opts.enabled or function()return true end;pausedFn=opts.paused;log=opts.log;Travel=opts.travel
 if not(aura and aura.sync and aura.stop and aura.forms)then L('off: no Sparking Zero aura module');return end
 if Travel and Travel.listen then Travel.listen(M.reset)end
 if Travel and Travel.loop then Travel.loop(M.TICK,function()local ok,e=pcall(M.tick);if not ok then L('tick '..tostring(e))end;return false end,'goku_companion_aura')end
 L('ready: Numpad 3 heroes use the player aura (same AURA settings, F4 follows the player), max '..M.MAX..' heroes within '..M.RANGE..' cm, source '..M.LIVE)
end
return M
