-- Claude 2026-11-05 job 1021 WATCHDOG (user 19:03 'oyun takildi'): every loop callback and queued key action runs under a Lua
-- instruction-count hook; a callback still running after M.WATCHDOG_SEC (8 s) of wall time is aborted with an error (counted by the
-- error watch, so a module that keeps spinning is switched off). Only armed M.WATCHDOG_AFTER (180 s) after this Lua state started, so
-- the long startup preloads are never cut. The hook only fires every 200k Lua instructions, so the cost is negligible.
-- Per-VM world boundary. Never run an old queued action in a replacement world.
-- Claude 2026-11-05 job 1000 PERF (user 16:50 '2 yap'): M.loop timers of 100 ms or more (multiples of 50 ms) now share ONE 50 ms
-- game-thread timer per Lua state instead of one native timer each; faster loops (16/30/33/50 ms ...) keep their own native timer so
-- their timing is unchanged. Every loop callback runs in pcall (one module's error can no longer reach the others) and is timed with
-- os.clock; every 60 s UE4SS.log gets one line "[GokuTravel] PERF <state> native=N shared=M | top 5 module ms/calls".
-- Unchanged: the interval of every loop, the skip while a map loads / photo mode is open, "return true" stops a loop.
-- Claude 2026-11-05 job 1001 ERROR_WATCH (user 16:50 '6 yap'): every loop error and every Travel.queue (key) error is counted per
-- module. The log line "[GokuTravel] HATA <modul>: ..." (same text at most once per 10 s) feeds the in-game error indicator
-- (goku_error_watch). A module whose loops fail 20 times within 60 s is switched off for this session: its loops stop and a toast
-- "MODUL KAPATILDI: <modul>" shows (once). Hubs (combat skills, main.lua passives) report through M.report(name, err) -> true = stop it.
local M={epoch=0,loading=false,readyAt=0,armed=false,listeners={}}
local nativeQueue=ExecuteInGameThread
local photoMarker
-- Claude 2026-11-07 job 1379 GUARD_MARKER (log 14:00:54 'goku_travel_guard.lua:20: attempt to call a string value (method 'IsValid')'):
--  a cached marker handle went stale (its IsValid resolved to a string). Every marker check now goes through pcall + type check;
--  an error / odd value drops the handle and StaticFindObject runs again; still nothing -> the marker counts as off (false).
local function markerOk(o)
 if o==nil then return false end;local t=type(o);if t~='userdata'and t~='table'then return false end
 local ok,v=pcall(function()return o:IsValid()end);return ok and v==true
end
local function marker(cur,path)
 if markerOk(cur)then return cur end
 local ok,o=pcall(StaticFindObject,path);if ok and markerOk(o)then return o end
 return nil
end
local function markerOn(o)
 if not o then return false end
 local ok,v=pcall(function()return o:GetPropertyValue('bIsFullyLoaded')end);return ok and v==true
end
function M.photoActive()
 photoMarker=marker(photoMarker,'/Game/GokuPhoto/Runtime/GokuPhotoLibrary.GokuPhotoFrozen')
 return markerOn(photoMarker)
end
local cameraMarker,debugMarker
-- Input guards use this; normal live-world timers must still run.
-- Claude 2026-11-18 job 1534 KEY_THREAD (crash 18.11 13:33, log review): RegisterKeyBind callbacks run on UE4SS's input thread and most of
--  them asked cameraActive() first = StaticFindObject + IsValid + GetPropertyValue off the game thread. The real check now runs only on
--  the game thread (every 50 ms scheduler round, M.cameraRefresh) and cameraActive() returns that cached answer (pure Lua, any thread).
local function cameraNow()
 local photo=M.photoActive();M.photoCache=photo==true
 debugMarker=marker(debugMarker,'/Script/Engine.GokuDebugMenuActive')
 if markerOn(debugMarker)then return true end
 if photo then return true end
 cameraMarker=marker(cameraMarker,'/Game/GokuPhoto/Runtime/GokuPhotoLibrary.GokuPhotoCameraActive')
 return markerOn(cameraMarker)
end
M.camCache=false;M.photoCache=false;M.camAt=-1
function M.cameraRefresh()local ok,v=pcall(cameraNow);M.camCache=ok and v==true;M.camAt=os.clock();return M.camCache end
function M.cameraActive()return M.camCache==true end
-- job 1534 STALE_HANDLE: a UObject handle that was not checked for a while can point at freed memory (IsValid itself reads it, pcall
--  does not catch the access violation). M.refind(fullName) looks the object up again by its path - the old handle is never touched.
function M.pathOf(fullName)if type(fullName)~='string'then return nil end;return fullName:match('^%S+%s+(.+)$')or fullName end
function M.refind(fullName)
 local p=M.pathOf(fullName);if not p or p==''then return nil end
 local ok,o=pcall(StaticFindObject,p);if not ok or o==nil then return nil end
 local okV,v=pcall(function()return o:IsValid()end);if okV and v==true then return o end
 return nil
end
function M.arm() M.armed=true end
function M.blocked() return M.loading or os.time()<M.readyAt end
function M.reset()
 for _,f in ipairs(M.listeners)do local ok,e=pcall(f);if not ok then print('[GokuTravel] reset: '..tostring(e)..'\n')end end
end
function M.listen(f) M.listeners[#M.listeners+1]=f end

-- job 1000 scheduler ----------------------------------------------------------------------------------------------------------
local STATE=(function()
 local ok,i=pcall(debug.getinfo,1,'S');local s=ok and i and i.source or''
 return s:match('Mods[\\/]([%w_]+)[\\/]')or'Lua'
end)()
-- name of the module that registered a loop / queued an action: the first stack frame outside the helper files
local SKIP_SRC={goku_travel_guard=true,goku_extras_u=true}
local function caller(level)
 if not(debug and debug.getinfo)then return'?'end
 for l=(level or 3),12 do
  local i=debug.getinfo(l,'S');if not i then break end
  local s=i.short_src or i.source or''
  local n=s:match('([%w_]+)%.lua')
  if n and not SKIP_SRC[n]then return n end
 end
 return'?'
end
M.caller=caller
local S={shared={},native=0,base=nil,stats={},since=os.clock(),lastPrint={}}
M.sched=S
M.STATE=STATE
-- job 1001 error watch: count per module, print rate-limited, switch a module off after 20 errors in 60 s
M.ERR_LIMIT=20;M.ERR_WINDOW=60
S.errs={};S.disabled={};S.errTotal=0
local function toast(text)
 pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(text..'|1,.3,.25|8\n');f:close()end end)
end
function M.report(name,err)
 name=tostring(name or'?');S.errTotal=S.errTotal+1
 if type(err)~='string'then local ok,s=pcall(tostring,err);err=(ok and type(s)=='string')and s or('<'..type(err)..' error value>')end -- job 1378 ERRFIX
 local now=os.clock()
 local key=name..tostring(err)
 if not(S.lastPrint[key]and now-S.lastPrint[key]<10)then
  S.lastPrint[key]=now
  print('[GokuTravel] HATA '..name..': '..tostring(err)..'\n')
 end
 if S.disabled[name]then return true end
 local w=S.errs[name];if not w then w={};S.errs[name]=w end
 w[#w+1]=now
 while #w>0 and now-w[1]>M.ERR_WINDOW do table.remove(w,1)end
 if #w>=M.ERR_LIMIT then
  S.disabled[name]=true
  for _,x in ipairs(S.shared)do if x.name==name then x.dead=true end end
  print('[GokuTravel] MODUL KAPATILDI '..name..' ('..#w..' hata / '..M.ERR_WINDOW..' s) state='..STATE..'\n')
  toast('MODUL KAPATILDI: '..name..' (cok hata, oturum boyunca kapali)')
  return true
 end
 return false
end
function M.disabled(name)return S.disabled[name]==true end
function M.errorCounts()local out={};for k,w in pairs(S.errs)do out[k]=#w end;return out,S.errTotal end
function M.onError(e,err)
 if M.report(e.name,err)then e.dead=true end
end
M.WATCHDOG_SEC=8;M.WATCHDOG_AFTER=180
local BOOT=os.clock()
local function guarded(fn)
 if not(debug and debug.sethook)or os.clock()-BOOT<M.WATCHDOG_AFTER then return pcall(fn)end
 local prev={debug.gethook()}
 if prev[1]then return pcall(fn)end -- someone else owns the hook (nested call): leave it alone
 local limit=os.clock()+M.WATCHDOG_SEC
 debug.sethook(function()if os.clock()>limit then debug.sethook();error('WATCHDOG: '..M.WATCHDOG_SEC..' s asildi (sonsuz dongu?)',2)end end,'',200000)
 local ok,r=pcall(fn)
 debug.sethook()
 return ok,r
end
M.guarded=guarded
-- CLAUDE 1690 SLOW_LOOP (user 20.11 'yuzler takiliyor'): a loop callback / queued action that holds the game thread >= M.SLOW_LOOP s is named
--  in the log (max 1 line per module per 10 s, 80 per Lua state) and kept in M.lastSlow (goku_face names it in FACE_GAP).
M.SLOW_LOOP=.1
local function slow(name,dur)
 local now=os.clock();M.lastSlow={name=tostring(name),ms=dur*1000,at=now}
 S.slowAt=S.slowAt or{};S.slowN=S.slowN or 0
 if S.slowN<80 and not(S.slowAt[name]and now-S.slowAt[name]<10)then S.slowAt[name]=now;S.slowN=S.slowN+1
  print(string.format('[GokuTravel] SLOW_LOOP %s %.0f ms on the game thread (state=%s)\n',tostring(name),dur*1000,STATE))end
end
M.slow=slow
-- CLAUDE 2430 HITCH_PROBE / HOOK_TIME (user 23.11 01:37 'simdiki takilmalarin sebebi ne'; UE4SS.log 01:35-01:40: FACE_GAP 150-209 ms every
--  ~10-25 s 'no Lua callback of this state over 100 ms' - but FACE_GAP only sees the loops of the GokuVisualPreview state, and RegisterHook
--  callbacks (spawn / sound / Delay / montage / attach hooks, 30+ of them) were never timed at all):
--  * every timed piece of this Lua state (loop callback, queued action, hook callback) >= 2 ms is kept in a small ring (48 entries);
--  * the 50 ms scheduler round measures the time since its previous round; a round that comes >= HITCH_MS late (and < 5 s: not a load /
--    pause) logs 'HITCH <state>: <gap> ms ..., own Lua in it <ms> (top 3 pieces)' + this state's Lua heap (max 1 line per 5 s, 60 per state).
--    All three states log their own share, so the same moment shows whether Lua (which state / module / hook) or the engine (GC, world
--    streaming, physics spawns, asset loads) held the frame;
--  * RegisterHook of this state is wrapped (once): every hook callback is timed into the PERF line as 'hook <module>:<function>' - arguments
--    and return values are passed through unchanged (select('#') keeps the exact argument count);
--  * one 'HITCH_PERF <state> 60 s' line per minute with gaps (count, max, own Lua in them, slowest own piece, heap).
--  Nothing is skipped or delayed by this - it only measures.
M.HITCH_MS=140;M.HITCH_LOG_GAP=5;M.HITCH_LOGS=60;M.HITCH_KEEP=.002
local H={ring={},ri=0,RN=48,last=nil,n=0,max=0,own=0,logs=0,logAt=-1e9,since=os.clock(),slowName=nil,slowMs=0,heapAt=nil}
M.hitch=H
local FR={n=512,i=0,t={},d={},nm={}} -- CLAUDE 2435: every piece (also < 2 ms) in a fixed ring of parallel arrays (no table per piece)
M.fr=FR
function M.note(name,dur,t1)
 FR.i=FR.i%FR.n+1;FR.t[FR.i]=t1;FR.d[FR.i]=dur;FR.nm[FR.i]=name -- CLAUDE 2435
 if dur>H.slowMs then H.slowMs=dur;H.slowName=name end
 if dur<M.HITCH_KEEP then return end
 H.ri=H.ri%H.RN+1;H.ring[H.ri]={t=t1,d=dur,n=tostring(name)}
end
local note=M.note
function M.stateTag()
 if STATE~='Lua'then return STATE end
 local L=package.loaded
 if L.goku_face then return'GokuVisualPreview'end
 if L.goku_combat_skills or L.kamehameha_engine then return'GokuKameMenu'end
 if L.goku_npc_power or L.form_radial then return'GokuMod'end
 return STATE
end
local function heapMB()local ok,k=pcall(collectgarbage,'count');return(ok and tonumber(k)or 0)/1024 end
-- CLAUDE 2435 HITCH_PROBE2 (coordinator 23.11 02:22 log: HITCH every ~5.1 s in all three states at once, 140-170 ms, 'own Lua 0 ms';
--  HITCH_PERF 02:25:15 = 12 gaps / 60 s in every state; Lua heap swings +-10-15 MB per 5 s): the probe now also tells
--  * 'ran just before': every piece of this state (loops, queued actions, hook callbacks - also the cheap ones that can start engine
--    work) that ended within 350 ms before the late round and runs less than 2x per second (a 5 s task shows up here by name);
--  * 'Lua heap in the gap': heap change of this state between the two rounds (a large minus = a Lua GC cycle finished in the gap);
--  * UE_GC probe (GokuMod state only, first 40 collections): a small unreferenced transient object; when the engine garbage collector
--    runs it disappears -> 'UE_GC probe collected (N s after the previous)' with its time, and the HITCH line names the age of the last
--    UE GC; KismetSystemLibrary:CollectGarbage / ExecuteConsoleCommand calls of the game are hooked (counted + logged, first 20).
--  Measuring only; nothing is skipped or delayed.
M.GC_PROBE=true;M.GC_PROBE_MAX=40;M.BEFORE_S=.35;M.RARE_RATE=2
local G={made=0,path=nil,last=nil,count=0,sum=0,hooked=false,ue={}}
M.gc=G
local function gcMake()
 local c=StaticFindObject('/Script/Engine.ObjectLibrary');if not c then return end
 local okV,v=pcall(function()return c:IsValid()end);if not(okV and v)then return end
 local pkg;pcall(function()local p=StaticFindObject('/Engine/Transient');if p and p:IsValid()then pkg=p end end)
 G.made=G.made+1
 local o=StaticConstructObject(c,pkg or c:GetOuter(),FName('GokuGcProbe_'..G.made),0x40,0,false,false,nil)
 local okN,n=pcall(function()return o:GetFullName()end);if okN and type(n)=='string'then G.path=M.pathOf(n);G.madeAt=os.clock()end
end
local function ueHook(path,label,withCmd)
 local raw=M.rawRegisterHook or RegisterHook;if type(raw)~='function'then return end
 pcall(raw,path,function(_,_w,cmd)
  local now=os.clock();G.ue[label]=(G.ue[label]or 0)+1;M.note('ue:'..label,0,now)
  if(G.ueLogs or 0)<20 then G.ueLogs=(G.ueLogs or 0)+1;local c='';if withCmd then pcall(function()c=' "'..tostring(cmd:get():ToString())..'"'end)end
   print(string.format('[GokuTravel] UE_CALL %s%s (job 2435)\n',label,c))end
 end)
end
function M.gcRound(now)
 if not M.GC_PROBE or G.count>=M.GC_PROBE_MAX or M.stateTag()~='GokuMod'then return end
 if not G.hooked then G.hooked=true;ueHook('/Script/Engine.KismetSystemLibrary:CollectGarbage','CollectGarbage');ueHook('/Script/Engine.KismetSystemLibrary:ExecuteConsoleCommand','ExecuteConsoleCommand',true)end
 if not G.path then pcall(gcMake);return end
 local alive=false;pcall(function()local o=StaticFindObject(G.path);alive=o~=nil and o:IsValid()==true end)
 if alive then return end
 G.count=G.count+1;local since=G.last and(now-G.last)or(G.madeAt and now-G.madeAt)
 if G.last then G.sum=G.sum+(now-G.last)end;G.last=now;G.path=nil
 print(string.format('[GokuTravel] UE_GC probe collected (%s s after the previous; #%d) (job 2435)\n',since and string.format('%.2f',since)or'?',G.count))
 pcall(gcMake)
end
function M.beforeList(last,now)
 local out,seen={},{};local span=now-(M.sched.since or now);if span<1 then span=1 end
 for i=1,#FR.t do local t=FR.t[i]
  if t and t>last-M.BEFORE_S and t<=now then local nm=FR.nm[i]
   if not seen[nm]then seen[nm]=true;local st=M.sched.stats[nm];local rate=st and st.n/span or 0
    if rate<M.RARE_RATE and #out<6 then out[#out+1]=string.format('%s %.1fms@%+.0f',tostring(nm),(FR.d[i]or 0)*1000,(t-last)*1000)end end end end
 return out
end
function M.hitchCheck(now)
 local last=H.last;H.last=now
 local hk=0;do local okK,k=pcall(collectgarbage,'count');hk=okK and tonumber(k)or 0 end;local hkPrev=H.hk;H.hk=hk -- CLAUDE 2435
 pcall(M.gcRound,now) -- CLAUDE 2435
 if not last or now<last then return end
 local gap=now-last
 if gap*1000<M.HITCH_MS or gap>5 then return end
 local okB,before=pcall(M.beforeList,last,now);if not okB then before={}end -- CLAUDE 2435
 local dHeap=hkPrev and(hk-hkPrev)/1024 or 0
 local own,parts=0,{}
 for i=1,#H.ring do local r=H.ring[i];if r and r.t>last and r.t<=now then own=own+r.d;parts[#parts+1]=r end end
 table.sort(parts,function(a,b)return a.d>b.d end)
 H.n=H.n+1;if gap>H.max then H.max=gap end;H.own=H.own+own
 if H.logs<M.HITCH_LOGS and(now-H.logAt>=M.HITCH_LOG_GAP or now<H.logAt)then H.logAt=now;H.logs=H.logs+1
  local top={};for i=1,math.min(3,#parts)do top[#top+1]=string.format('%s %.0f',parts[i].n,parts[i].d*1000)end
  local heap=heapMB();local dh=H.heapAt and(heap-H.heapAt)or 0;H.heapAt=heap
  local gcAge=G.last and string.format('%.1f s ago',now-G.last)or(M.stateTag()=='GokuMod'and'none seen yet'or'see GokuMod')
  print(string.format('[GokuTravel] HITCH %s: %.0f ms between two 50 ms rounds, own Lua in it %.0f ms%s | Lua heap %.1f MB (%+.1f), in the gap %+.2f MB | ran just before: %s | last UE GC %s (job 2430/2435)\n',
   M.stateTag(),gap*1000,own*1000,#top>0 and(' ('..table.concat(top,', ')..')')or'',heap,dh,dHeap,#before>0 and table.concat(before,', ')or'-',gcAge))
 end
end
function M.hitchPerf(now)
 if now-H.since<60 and now>=H.since then return end
 if H.n>0 then print(string.format('[GokuTravel] HITCH_PERF %s 60 s: %d gaps >= %d ms (max %.0f ms), own Lua in them %.0f ms; slowest own piece %s %.0f ms; Lua heap %.1f MB | UE GC seen %d (avg every %s s), CollectGarbage %d, console %d (job 2430/2435)\n',
  M.stateTag(),H.n,M.HITCH_MS,H.max*1000,H.own*1000,tostring(H.slowName),H.slowMs*1000,heapMB(),G.count,G.count>1 and string.format('%.2f',G.sum/(G.count-1))or'-',G.ue.CollectGarbage or 0,G.ue.ExecuteConsoleCommand or 0))end
 H.since=now;H.n=0;H.max=0;H.own=0;H.slowMs=0;H.slowName=nil
end
if type(RegisterHook)=='function'and not rawget(_G,'GokuHookTimed')then
 local raw=RegisterHook;_G.GokuHookTimed=true;M.rawRegisterHook=raw
 local function done(st,name,t0,...)local t1=os.clock();local d=t1-t0;st.t=st.t+d;st.n=st.n+1;note(name,d,t1);return...end -- CLAUDE 2435: every hook piece goes to the fast ring
 local function wrap(cb,name)
  if type(cb)~='function'then return cb end
  return function(...)
   local st=S.stats[name];if not st then st={t=0,n=0};S.stats[name]=st end
   return done(st,name,os.clock(),cb(...))
  end
 end
 RegisterHook=function(path,...)
  local fn=type(path)=='string'and(path:match('[:%.]([%w_]+)$')or path)or'?'
  local okC,who=pcall(caller,2);local name='hook '..tostring(okC and who or'?')..':'..fn
  local n=select('#',...);local a={...}
  for i=1,n do a[i]=wrap(a[i],name)end
  return raw(path,table.unpack(a,1,n))
 end
end
local function run(e)
 if e.dead then return true end
 local t0=os.clock()
 local ok,r=guarded(e.cb)
 local st=S.stats[e.name];if not st then st={t=0,n=0};S.stats[e.name]=st end
 st.t=st.t+(os.clock()-t0);st.n=st.n+1
 do local t1=os.clock();local d=t1-t0;if d>=M.SLOW_LOOP then slow(e.name,d)end;M.note(e.name,d,t1)end -- job 1690 / CLAUDE 2430 HITCH_PROBE: kept for the HITCH line
 if not ok then M.onError(e,r);return e.dead==true end
 return r==true
end
M.run=run
local function perf(now)
 if now-S.since<60 then return end
 local list={}
 for k,v in pairs(S.stats)do list[#list+1]={k=k,t=v.t,n=v.n}end
 table.sort(list,function(a,b)return a.t>b.t end)
 local parts={}
 for i=1,math.min(5,#list)do local x=list[i];parts[#parts+1]=string.format('%s %.1fms/%d',x.k,x.t*1000,x.n)end
 print(string.format('[GokuTravel] PERF %s native=%d shared=%d | %s\n',STATE,S.native,#S.shared,table.concat(parts,', ')))
 S.stats={};S.since=now
end
M.perf=perf
local function baseTick()
 local now=os.clock()
 perf(now)
 pcall(M.hitchPerf,now) -- CLAUDE 2430
 if M.blocked() then M.hitch.last=nil;return end -- CLAUDE 2430: a load is not a hitch
 pcall(M.hitchCheck,now) -- CLAUDE 2430 HITCH_PROBE
 M.cameraRefresh() -- job 1534: photo / camera / debug state once per round on the game thread (cameraActive() reads this; not while a map loads)
 if M.photoCache then return end -- one check per 50 ms for every shared loop
 local list=S.shared
 local i=1
 while i<=#list do
  local e=list[i]
  if now>=e.due then
   e.due=e.due+e.sec;if e.due<now then e.due=now+e.sec end
   if run(e)then table.remove(list,i)else i=i+1 end
  else i=i+1 end
 end
end
M.baseTick=baseTick
local function ensureBase()
 if S.base then return end
 S.base=LoopInGameThreadWithDelay(50,function()
  local ok,e=pcall(baseTick);if not ok then print('[GokuTravel] scheduler: '..tostring(e)..'\n')end
 end)
end
-- Claude 2026-11-07 job 1378 ERRFIX (log 06.11 23:52:52 'HATA form_radial: attempt to call a boolean value' = pcall of a non-function):
--  queue / loop refuse a callback that is not a function: one line naming the caller module and a short stack, nothing is scheduled.
local function badCallback(kind,callback,name)
 local who=tostring(name or caller(4));local key=kind..who;local now=os.clock()
 S.badCb=S.badCb or{};if S.badCb[key]and now-S.badCb[key]<10 then return end;S.badCb[key]=now
 local tb='';if debug and debug.traceback then tb=tostring(debug.traceback('',3)):gsub('%s+',' '):sub(1,400)end
 print('[GokuTravel] '..kind..' callback is a '..type(callback)..' (not a function) from '..who..' state='..STATE..' |'..tb..'\n')
end
function M.loop(ms,callback,name)
 assert(type(LoopInGameThreadWithDelay)=='function','Updated UE4SS game-thread timers required')
 if type(callback)~='function'then badCallback('loop',callback,name);return nil end -- job 1378 ERRFIX
 name=name or caller(3)
 ms=tonumber(ms)or 100
 local e={name=name,cb=callback,ms=ms}
 if ms>=100 and ms%50==0 then
  e.sec=ms/1000;e.due=os.clock()+e.sec
  S.shared[#S.shared+1]=e
  ensureBase()
  return e
 end
 S.native=S.native+1
 local handle
 handle=LoopInGameThreadWithDelay(ms,function()
  -- job 1379 GUARD_MARKER (14:00:54 photoActive error escaped here -> UE4SS dropped the timer, 14:01:28 'Ref was not function', GokuMod
  --  stopped): the whole dispatcher runs in pcall; an error is logged (max once per 10 s per module) and only this round is skipped.
  local okT,stop=pcall(function()
   perf(os.clock())
   -- Claude 2026-11-19 job 1572 PHOTO_CACHE (scan 19.11d, perf): the photo check of a native loop uses the answer the 50 ms scheduler
   --  round stored on the game thread (M.photoCache, at most 0.2 s old); only without a fresh round (no shared loop) the marker is read here.
   --  ~20 F1/F2 wheels poll every 25 ms: this was one marker IsValid + GetPropertyValue per loop per round.
   local now=os.clock();local photo
   if S.base and now-M.camAt>=0 and now-M.camAt<.2 then photo=M.photoCache==true else photo=M.photoActive()end
   if M.blocked() or photo then return false end
   return run(e)
  end)
  if not okT then
   local now=os.clock();S.tickErr=S.tickErr or{}
   if not(S.tickErr[e.name]and now-S.tickErr[e.name]<10)then S.tickErr[e.name]=now;local ok2,s=pcall(tostring,stop);print('[GokuTravel] loop dispatcher '..tostring(e.name)..' (round skipped): '..(ok2 and type(s)=='string'and s or type(stop))..'\n')end
   return
  end
  if stop then S.native=S.native-1;CancelDelayedAction(handle) end
 end)
 return handle
end
-- loops registered per module (for the PERF report and the key guide / debugging)
function M.loops()
 local out={}
 for _,e in ipairs(S.shared)do out[#out+1]={name=e.name,ms=e.ms,shared=true,dead=e.dead}end
 return out,S.native
end
function M.queue(callback,name)
 if type(callback)~='function'then badCallback('queue',callback,name);return end -- job 1378 ERRFIX
 if M.blocked()then return end -- job 1534: no reset listeners on the caller's thread (key callbacks); the LoadMap pre-hook already reset
 local epoch=M.epoch
 name=name or caller(3)
 local method=EngineTickAvailable and EGameThreadMethod and EGameThreadMethod.EngineTick or nil
 return nativeQueue(function()
  -- 1585 second reset removed | if M.blocked() or epoch~=M.epoch then M.reset();return end
  -- Claude 2026-11-19 job 1585 QUEUE_NO_RESET (scan, user-approved): a queued action from an older world (epoch changed) or one that
  --  reaches the game thread while a map loads / settles is DROPPED without calling M.reset(). The epoch / loading state only changes
  --  in the LoadMap pre-hook below, which already sent every listener the map-change signal once; the old second M.reset() here
  --  repeated it late, in the new world, where some listeners touched old-world handles. The stale action itself never runs (as before).
  if M.blocked() or epoch~=M.epoch then return end
  local t0=os.clock() -- job 1690 SLOW_LOOP
  local ok,err=guarded(callback)
  do local t1=os.clock();local d=t1-t0 -- CLAUDE 2430: a slow queued action names its source line ('main (key/queue main.lua:311)'), every piece goes to the HITCH ring
   if d>=M.SLOW_LOOP then local src='';pcall(function()local i=debug.getinfo(callback,'S');src=' '..(tostring(i.short_src):match('([%w_]+%.lua)')or'?')..':'..tostring(i.linedefined)end);slow(tostring(name)..' (key/queue'..src..')',d)end
   pcall(M.note,tostring(name)..' (queue)',d,t1)end
  -- job 1021 watchdog; job 1001: a key action error is counted for its module (keys are never switched off)
  if not ok then M.report(name,err)end
 end,method)
end
if type(RegisterLoadMapPreHook)=='function' and type(RegisterLoadMapPostHook)=='function' then
 RegisterLoadMapPreHook(function()
  if not M.armed then return end
  M.loading=true;M.epoch=M.epoch+1;M.reset()
  print('[GokuTravel] suspend before LoadMap epoch='..M.epoch..'\n')
 end)
 RegisterLoadMapPostHook(function()
  if not M.loading then return end
  M.loading=false;M.readyAt=os.time()+3
  print('[GokuTravel] new world; resume after settling epoch='..M.epoch..'\n')
 end)
end
return M
