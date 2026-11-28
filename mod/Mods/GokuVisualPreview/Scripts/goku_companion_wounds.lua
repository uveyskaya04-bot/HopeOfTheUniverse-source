-- Claude 2026-11-21 job 2110 COMPANION_WOUNDS (user 21.11: 'Ayni vucut yaralari ayarlari N+3'tekilerde de bulunacak'): the YARALAR body wounds
--  (goku_wounds.lua, AYARLAR > OYNANIS > GORSEL > YARALAR = Mods/GokuVisualPreview/wounds.txt) on every Numpad 3 hero (friend, enemy, spar):
--   KAPALI          nothing on them either (the original materials stay)
--   HER ZAMAN ACIK  wounds always on
--   SAVASCI         each hero by its OWN HP with the player's thresholds / hysteresis (goku_wounds M.level: above 75 % none, 50-75 % half,
--                   50 % and below full, 2 % back up), about 0.5 s fade per change, each hero on its own.
--  Same wound twins (goku_wounds_data*.lua: material path -> /Game/GokuWounds copy with DamageAlpha), same per-slot dynamic instance, same
--  loaded / retained materials as the player (goku_wounds M.st, M.load). A slot whose material has no twin is never touched (hair, eyes, a
--  hero / form without wound materials = no wounds, no cost).
--  Source of truth: GokuMod goku_companions writes Mods/GokuMod/companion_wounds_live.txt (other Lua state; 10 Hz check, written only on a change,
--  2 s heartbeat): actor \t ground body \t flight body|- \t HP ratio 0.00-1.00 (-1 unknown) \t distance (cm, 10 m steps) \t form.
--  Crash rules (like goku_companion_aura): every tick the actor and each body are found again BY PATH (StaticFindObject, no FindAllOf / world
--  scan) and compared by address with what the wounds were put on; a missing / different object = its records are dropped WITHOUT any call on
--  old handles (they die with their owner). Dynamic instances are never called through a cached handle: the slot's CURRENT material (fresh from
--  the live component) is checked by address / parent first. Map change (Travel.listen) drops everything. Game thread only (Travel.loop).
--  Cost cap: nothing at all while YARALAR is KAPALI and no hero shows wounds; otherwise at most M.MAX heroes (nearest first, within M.RANGE cm),
--  one 100 ms shared-scheduler loop, the file read every 0.1 s, a slot scan only when a hero's look changes (form / costume / flight body) or
--  every M.SCAN s, DamageAlpha written only while it changes.
--  Easy to change: M.MAX / M.RANGE below. Rollback: restore.json of the install job (or YARALAR KAPALI).
local M={VERSION=2110,LIVE='Mods/GokuMod/companion_wounds_live.txt',MAX=4,RANGE=10000,STALE=6,READ=.1,TICK=100,SCAN=2}
M.ents={} -- actor path -> {actorAddr,title,level,target,rate,alpha,written,comps={[body path]={addr,mesh,slots={[i]={addr,orig,w}}}},sig,scanAt,last}
M.stats={ticks=0,finds=0,scans=0,wraps=0,writes=0,restores=0,drops=0,ms=0}
local W,log,Travel
local function L(s)if log then pcall(log,'COMPANION_WOUNDS '..s)end end
local function valid(o)if o==nil then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function full(o)local ok,n=pcall(function()return o:GetFullName()end);return ok and type(n)=='string'and n or''end
local function opath(o)local n=full(o);return(n:match('^%S+%s+(.+)$'))or n end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function addrOf(o)local ok,v=pcall(function()return o:GetAddress()end);if ok then return v end end
local function refind(fullName)
 M.stats.finds=M.stats.finds+1
 if Travel and Travel.refind then return Travel.refind(fullName)end
 local p=type(fullName)=='string'and(fullName:match('^%S+%s+(.+)$')or fullName);if not p or p==''then return nil end
 local ok,o=pcall(StaticFindObject,p);if not ok or o==nil then return nil end
 if valid(o)then return o end
end
-- ---------- pure parts (tests) ----------
-- file text -> stamp, rows
function M.parse(text)
 local stamp,rows=nil,{}
 for line in tostring(text or''):gmatch('[^\r\n]+')do
  local s=line:match('^stamp\t(%d+)')
  if s then stamp=tonumber(s)else
   local a,b,f,h,d,form=line:match('^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]*)$')
   if a then local hp=tonumber(h);if hp and(hp<0 or hp~=hp)then hp=nil end;if hp and hp>1 then hp=1 end
    rows[#rows+1]={actor=a,body=b,fb=(f~='-'and f or nil),hp=hp,dist=tonumber(d)or -1,form=form}end
  end
 end
 return stamp,rows
end
-- the heroes that get wounds (nearest first; distance unknown = last), at most max within range
function M.pick(rows,max,range)
 local list={}
 for _,r in ipairs(rows)do if r.dist<0 or r.dist<=range then list[#list+1]=r end end
 table.sort(list,function(x,y)local dx=x.dist<0 and 1e18 or x.dist;local dy=y.dist<0 and 1e18 or y.dist;if dx~=dy then return dx<dy end;return x.actor<y.actor end)
 local out={};for i=1,math.min(#list,max)do out[list[i].actor]=list[i]end
 return out
end
-- ---------- materials ----------
local function setAlpha(dmi,a)
 local ok=pcall(function()dmi:SetScalarParameterValue(FName('DamageAlpha'),a)end)
 for k,x in pairs(W.PARAMS or{})do pcall(function()
  if type(x)=='table'then dmi:SetVectorParameterValue(FName(k),{R=x[1],G=x[2],B=x[3],A=x[4]or 1})else dmi:SetScalarParameterValue(FName(k),x)end end)end
 M.stats.writes=M.stats.writes+1
 return ok
end
local function parentPath(m)local p=prop(m,'Parent');return valid(p)and opath(p)or nil end
-- one live body (same object as recorded): wrap every slot whose material has a wound twin; a wound DMI already there (ours / put back) is adopted
local function wrap(c,rec,alpha)
 local st=W.st;local n=0;pcall(function()n=c:GetNumMaterials()end)
 M.stats.scans=M.stats.scans+1
 for i=0,n-1 do
  local cur;pcall(function()cur=c:GetMaterial(i)end)
  if valid(cur)then
   local s=rec.slots[i];local ca=addrOf(cur)
   if s and s.addr and ca==s.addr and parentPath(cur)==s.w then -- ours, nothing to do
   else
    local p=opath(cur);local pp=parentPath(cur)
    if pp and st.rev[pp]then rec.slots[i]={addr=ca,orig=st.rev[pp],w=pp};setAlpha(cur,alpha)
    elseif st.map[p]then
     local w=st.map[p];local wm=st.mats[w]
     if valid(wm)then
      local ok,d=pcall(function()return c:CreateDynamicMaterialInstance(i,wm,FName('None'))end)
      if ok and valid(d)then rec.slots[i]={addr=addrOf(d),orig=p,w=w};setAlpha(d,alpha);M.stats.wraps=M.stats.wraps+1 else rec.slots[i]=nil end
     end
    else rec.slots[i]=nil end
   end
  else rec.slots[i]=nil end
 end
end
-- DamageAlpha on the slots that still wear our instance (current material fresh from the component, checked by address)
local function write(c,rec,alpha)
 for i,s in pairs(rec.slots)do
  local cur;pcall(function()cur=c:GetMaterial(i)end)
  if valid(cur)and s.addr and addrOf(cur)==s.addr then setAlpha(cur,alpha)else rec.slots[i]=nil end -- reset by the hero's look code: wrapped again on the next scan
 end
end
-- originals back on a live body (only slots that still wear our instance)
local function restore(c,rec)
 for i,s in pairs(rec.slots)do
  local cur;pcall(function()cur=c:GetMaterial(i)end)
  if valid(cur)and s.addr and addrOf(cur)==s.addr then
   local o=StaticFindObject(s.orig);if valid(o)then pcall(function()c:SetMaterial(i,o)end);M.stats.restores=M.stats.restores+1 end
  end
 end
 rec.slots={}
end
local function anySlot(ent)for _,rec in pairs(ent.comps)do if next(rec.slots)then return true end end;return false end
-- forget a hero WITHOUT touching any of its handles (owner gone / different object / map change)
local function drop(ent,why)
 if anySlot(ent)then M.stats.drops=M.stats.drops+1;L('drop '..tostring(ent.title)..' ('..why..'): handles released untouched')end
 ent.comps={};ent.written=nil
end
-- the live body of a record, or nil when it is gone / another object now
local function liveBody(path,rec)
 local c=refind(path);if not c then return nil end
 if rec.addr and addrOf(c)~=rec.addr then return nil end
 return c
end
-- a hero leaves the list (despawn, death, far, KAPALI done): originals back on bodies that are still the same live objects, else drop
local function release(ent,why)
 local n=0
 for path,rec in pairs(ent.comps)do
  if next(rec.slots)then local c=liveBody(path,rec);if c then restore(c,rec);n=n+1 else rec.slots={}end end
 end
 if n>0 then L('restore '..tostring(ent.title)..' ('..why..')')end
 ent.comps={};ent.written=nil
end
function M.reset()
 -- LoadMap pre-hook (Travel.listen): Lua values only, no game call
 M.ents={};M.rows={};M.readAt=nil;M.resetStamp=os.time()+1
end
M.rows={}
local function readLive(now)
 if M.readAt and now<M.readAt and now>=M.readAt-1 then return M.rows end;M.readAt=now+M.READ
 local text;pcall(function()local f=io.open(M.LIVE,'r');if f then text=f:read('*a');f:close()end end)
 local stamp,r=M.parse(text)
 if not stamp or os.time()-stamp>M.STALE or stamp<(M.resetStamp or 0)then M.rows={}else M.rows=r end -- stale / older than the last map change = nobody
 return M.rows
end
local function syncOne(r,mode,now,dt)
 local ent=M.ents[r.actor]
 local actor=refind(r.actor)
 if not actor then if ent then drop(ent,'actor not found');M.ents[r.actor]=nil end;return end
 local aAddr=addrOf(actor)
 if ent and ent.actorAddr and ent.actorAddr~=aAddr then drop(ent,'other actor at this path');M.ents[r.actor]=nil;ent=nil end
 if not ent then ent={actorAddr=aAddr,title=(r.actor:match('[%.:]([^%.:]+)$')or r.actor),level=0,target=0,alpha=0,comps={},scanAt=-1e9};M.ents[r.actor]=ent end
 -- level / target / fade (each hero its own)
 if mode=='fighter'then
  local lv=W.level(ent.level,r.hp)
  if lv~=ent.level then ent.level=lv;L(string.format('%s SAVASCI seviye %.1f (can %%%.0f)',ent.title,lv,(r.hp or 0)*100))end
 else ent.level=0 end
 local target=W.target(mode,ent.level)
 if target>0 and not(W.load and W.load())then target=0 end
 if target~=ent.target then ent.target=target;ent.rate=math.max(.25,math.abs(target-ent.alpha))/W.FADE end
 local before=ent.alpha;ent.alpha=W.step(ent.alpha,target,dt,ent.rate)
 -- bodies: ground + flight, each found again by path and checked by address
 local want={[r.body]=true};if r.fb then want[r.fb]=true end
 for path,rec in pairs(ent.comps)do if not want[path]then
  if next(rec.slots)then local c=liveBody(path,rec);if c then restore(c,rec)end end;ent.comps[path]=nil end end
 local sig=r.body..'|'..tostring(r.fb)..'|'..tostring(r.form)
 local rescan=sig~=ent.sig or before<=0 or now-ent.scanAt>=M.SCAN or now<ent.scanAt
 if ent.alpha>0 then
  if not rescan and ent.written==ent.alpha then return end -- steady: no body look-up at all
  if rescan then ent.sig=sig;ent.scanAt=now end
  for path in pairs(want)do
   local rec=ent.comps[path];local c=refind(path)
   if not c then if rec then ent.comps[path]=nil end
   else
    local ca=addrOf(c)
    if rec and rec.addr~=ca then rec=nil end -- another object at this path: old records dropped untouched
    local mesh=opath(prop(c,'SkeletalMesh'))
    if not rec or rec.mesh~=mesh then rec={addr=ca,mesh=mesh,slots={}};ent.comps[path]=rec;wrap(c,rec,ent.alpha)
    elseif rescan then wrap(c,rec,ent.alpha)
    elseif ent.written~=ent.alpha then write(c,rec,ent.alpha)end
   end
  end
  ent.written=ent.alpha
 elseif anySlot(ent)then release(ent,'yara yok')end
end
function M.tick()
 if not(W and W.st)then return end
 local now=os.clock();local t0=now;M.stats.ticks=M.stats.ticks+1
 local dt=M.last and(now-M.last)or 0;M.last=now
 local mode=W.mode()
 if mode=='off'and not next(M.ents)then return end -- KAPALI and nobody wears wounds: no file read, no game call
 local want=M.pick(readLive(now),M.MAX,M.RANGE)
 for key,ent in pairs(M.ents)do if not want[key]then release(ent,'Numpad 3 listesinden cikti / oldu / uzakta');M.ents[key]=nil end end
 for _,r in pairs(want)do local ok,e=pcall(syncOne,r,mode,now,dt);if not ok then L('sync '..tostring(e))end end
 if mode=='off'then for key,ent in pairs(M.ents)do if ent.alpha<=0 and not anySlot(ent)then M.ents[key]=nil end end end
 M.stats.ms=M.stats.ms+(os.clock()-t0)
 if not M.perfAt then M.perfAt=now+60 elseif now>=M.perfAt or now<M.perfAt-120 then M.perfAt=now+60
  local n=0;for _ in pairs(M.ents)do n=n+1 end
  if M.stats.wraps+M.stats.writes+M.stats.restores>0 then
   L(string.format('PERF 60 s: %d heroes, %d ticks %.1f ms total, %d path look-ups, %d slot scans, %d wraps, %d alpha writes, %d restores, %d drops',
    n,M.stats.ticks,M.stats.ms*1000,M.stats.finds,M.stats.scans,M.stats.wraps,M.stats.writes,M.stats.restores,M.stats.drops))end
  M.stats={ticks=0,finds=0,scans=0,wraps=0,writes=0,restores=0,drops=0,ms=0}
 end
end
-- opts: wounds (goku_wounds module: mode / level / target / step / st / load / PARAMS / FADE), log, travel (goku_travel_guard)
function M.start(opts)
 if M.started then return end;M.started=true
 W=opts.wounds;log=opts.log;Travel=opts.travel
 if not(W and W.st and W.level and W.step and W.target and W.mode)then L('off: no goku_wounds module');return end
 if Travel and Travel.listen then Travel.listen(M.reset)end
 if Travel and Travel.loop then Travel.loop(M.TICK,function()local ok,e=pcall(M.tick);if not ok then L('tick '..tostring(e))end;return false end,'goku_companion_wounds')
 else L('off: no game-thread scheduler');return end
 L('ready: Numpad 3 heroes use YARALAR too (same setting, SAVASCI by their own HP), max '..M.MAX..' heroes within '..M.RANGE..' cm, source '..M.LIVE)
end
return M
