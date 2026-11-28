-- Native voxel edits, bounded to one queued edit per game tick. No map saves rewritten.
local Progress=require('kamehameha_blast_progress')
local Budget=require('kamehameha_voxel_budget')
local Circle=require('kamehameha_circle')
local Scorch=require('kamehameha_scorch')
local M={enabled=true,HITBOX_MULTIPLIER=2.5,MAX_CUTS_PER_TICK=24,TICK_BUDGET_MS=9};local file='Mods/GokuKameMenu/kame_destruction.txt'
-- Claude 2026-11-20 job 1780 CRATER_SMOOTH / CRATER_HITCH (user 20.11 'krater derinligi iyi ama katman katman yapiyor ve o katmanlar
--  kaybolmuyor / ve ara sira takilmalar oluyor'): the crater is native voxel edits (TrimSphere), no actors / meshes / decals.
--  * shape: kamehameha_circle.lua 1780 (overlapping layers + cone-tilted floors = one smooth bowl, no floating sheets / terraces);
--  * ground probes: before the first cut, PROBE_DIRS x #PROBE_RINGS downward line traces (PROBES_PER_TICK per tick, voxel world hits
--    only, trees / buildings skipped) measure how high the terrain rises above the impact plane, so a hillside inside the crater is cut
--    down to the bowl too instead of being left as a roof (capped at LIFT_MAX_CM);
--  * hitch: per game tick at most MAX_CUTS_PER_TICK cuts inside TICK_BUDGET_MS, and a cut is not started when the measured average cut
--    time would pass the budget (old: 24 cuts / 9 ms checked only AFTER each 3-9 ms cut = 12-18 ms of game thread per frame for
--    seconds); the voxel mesher backlog limit (voxel_budget SOFT_TASKS) is lowered so cuts wait while the remesher catches up;
--  * caps: at most MAX_CRATER_JOBS craters dig at once (a new one stops the OLDEST; bands finish inside-out, so it stays a clean smaller
--    bowl), at most MAX_CUTS_PER_CRATER cuts per crater; nothing is spawned, so nothing has to fade / be destroyed; the edits live only
--    in the loaded map (no save rewritten) and are gone after a map change / reload. On travel the queue and the counters are dropped.
M.MAX_CUTS_PER_TICK=4;M.TICK_BUDGET_MS=5;M.MAX_CRATER_JOBS=3;M.MAX_CUTS_PER_CRATER=2400;M.SOFT_TASKS=128
M.LIFT_MAX_CM=6000;M.DROP_MAX_CM=20000;
-- Claude 2026-11-20 job 1810 CRATER_COLUMN (user 20.11 'en genis olan kisimlarindan yukariya cizdigim gibi dumduz bi 150 metre daha
--  ilerlesin'): above the impact plane the crater goes on as a vertical cylinder of the rim radius, Circle.COLUMN_RATIO x the rim radius
--  high (200 m crater -> 150 m; it scales with the crater like the cone does). Where the probed ground inside the circle is higher than
--  that, the column follows it up to COLUMN_MAX_FACTOR x (300 m) so no hill top is left hanging over the emptied cylinder (1 = a strict
--  150 m column). The ground probes now see up to that height (they started 110 m up, 'cap 60m'); a probe that hits nothing (it started
--  inside a mountain) is traced once more from PROBE_HIGH_CM. Column cuts come first (top layer down, see Circle.column), then the 1780
--  cone, which now only takes the ground up to Circle.CONE_LIFT x its cut radius above the plane; flat ground = no column cut. Same tick
--  budget (MAX_CUTS_PER_TICK / TICK_BUDGET_MS, the column cuts have the cone's cut radius); at most MAX_COLUMN_CUTS column cuts per crater
--  (on top of MAX_CUTS_PER_CRATER for the cone).
M.COLUMN=true;M.COLUMN_MAX_FACTOR=2;M.MAX_COLUMN_CUTS=3000;M.PROBE_HIGH_CM=200000
-- Claude 2026-11-21 job 2150 COLUMN_500 (user 21.11 'kamehameha patlamasi kendi uzerindeki yeri dumduz yukari cikacak sekilde yok edecegi
--  sey calismiyor ve yukariya dogru olacak yok etmeyi 500 metreye cikar'): the 1810 column was never cut (live log 21.11 12:37-12:41: every
--  crater 'ground probes=85 traces=91 highest=0m ... no ground above the plane, cone only', 'column 0'). Cause: a probe hit counted as
--  ground only when its hit actor resolved to the voxel world; in UE5 the FHitResult has no Actor and HitObjectHandle.Actor / Component are
--  weak pointers the UE4SS 3.0.1 bridge does not resolve here, so every hit fell into 'no actor -> 0' (1 trace each, highest exactly 0 m).
--  Now: a hit whose actor cannot be resolved counts as ground at its ImpactPoint (a resolved non-voxel actor = tree / building / pawn is
--  still looked through); when most probes give no usable height (no hit / bridge error, > PROBE_FALLBACK of them) the whole cylinder is
--  cut (FULL; then the cone digs first); the column is COLUMN_HEIGHT_CM x (crater / full crater) high (200 m crater -> 500 m, was 150 m, strict: COLUMN_MAX_FACTOR 1, the old
--  300 m 'higher ground' cap is gone, the probes start 50 m above it), radius = the rim radius as in 1810; MAX_COLUMN_CUTS 3000 -> 8000.
--  Cone (bowl 200 m / 78 m), FX and sounds unchanged; same per-tick budget (TICK_BUDGET_MS / MAX_CUTS_PER_TICK), the column cuts are spread
--  over the ticks like the cone. Log: 'ground probes=.. voxel=.. unresolved=.. other=.. nohit=.. err=..' + 'column r=..m h=500m cuts=..'.
M.COLUMN_HEIGHT_CM=50000;M.COLUMN_MAX_FACTOR=1;M.MAX_COLUMN_CUTS=8000;M.PROBE_FALLBACK=.5
-- Claude 2026-11-21 job 2150 BEAM_PIERCE (user 21.11 'bizim skiller topragi vs delip geciyordu ya o yok etme hitboxini 2 kat buyut'): the
--  tunnel a beam bores through terrain below 75 % charge (t.drill, RemoveSphere every 0.12 s at the beam end) has DRILL_SCALE x the old
--  radius (350 cm x charge x 1.5 -> x 2: up to 3.9 m -> 7.9 m at 74 %); damage hitbox (HITBOX_MULTIPLIER) unchanged. Log BEAM_PIERCE once per beam.
M.DRILL_SCALE=2;M.DRILL_SPACING=.75;M.DRILL_SPACING_MAX=1.5;M.DRILL_MAX_PER_CALL=6;M.DRILL_BACKLOG=12;M.DRILL_REAIM_DEG=2;M.DRILL_LOG_EVERY=1
M.PROBE_RINGS={0,.15,.3,.45,.6,.75,.9,1.0};M.PROBE_DIRS=12;M.PROBES_PER_TICK=12;M.PROBE_RETRIES=3
do local f=io.open(file,'r');if f then M.enabled=f:read('*l')~='off';f:close()end end
function M.toggle()M.enabled=not M.enabled;local f=io.open(file,'w');if f then f:write(M.enabled and 'on'or'off');f:close()end end
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end -- job 1378 ERRFIX: stale-safe
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.drillRadius(charge)return 350*math.max(0,math.min(1,charge or 0))*1.5*(M.DRILL_SCALE or 1)end -- job 2150 BEAM_PIERCE x2
M.CRATER_SCALE=1 -- Claude 2026-10-21: user wants the original crater size back (1/5 was a misunderstanding)
-- Claude 2026-10-21 23:31: user: 100% crater at 4/10 size -> dig radius capped at 0.4 x 1920 m = 768 m
-- (smaller craters below that are unchanged), centre depth 65 m, cone profile.
M.CRATER_MAX_CM=192000*.4
-- Claude 2026-10-21 23:47: user: crater 50% smaller (100% = 384 m), depth 150 m, still a cone.
-- Depth scales with the crater so smaller charges keep the same cone slope (150 m at 384 m).
M.CRATER_SCALE=.26;M.FULL_DEPTH=7800;M.FULL_DIG=192000*.4*.26 -- Claude 2026-10-22 09:43 (user: option 2, dig in <=10 s): 100% crater 200 m radius, 78 m deep, same cone slope
function M.digRadius(radius)return math.min(radius,M.CRATER_MAX_CM)*M.CRATER_SCALE end
function M.craterDepth(radius)return math.min(M.FULL_DEPTH,M.FULL_DEPTH*radius/M.FULL_DIG)end
function M.craterProfile(distance,radius)
 -- Cone (user wants the cone back): depth falls linearly from the centre to the rim.
 return math.max(0,1-math.max(0,distance)/radius)
end
-- Crater orientation belongs to the world's ground frame, never the hit ray
-- or a steep local hillside normal. ActorUp also respects rotated worlds.
function M.craterUp(w)
 local ok,v=pcall(function()return w:GetActorUpVector()end)
 if ok and v then
  local x,y,z=v.X,v.Y,v.Z
  if type(x)=='number'and type(y)=='number'and type(z)=='number'and x==x and y==y and z==z then
   local len=math.sqrt(x*x+y*y+z*z)
   if len>1e-6 and len<math.huge then return{X=x/len,Y=y/len,Z=z/len}end
  end
 end
 return{X=0,Y=0,Z=1}
end
-- job 1780: weak hit handles resolved at once (never kept)
local function resolved(v)
 if v==nil then return end
 -- Claude 2026-11-22 job 2282 AACTOR_TYPE (user 15:44 'duzelt'; found by job 2281): UE4SS 3.0.1 types actors 'AActor' (components 'UObject'),
 --  so the old kind=='UObject' test dropped every hit ACTOR: no obstacle / impact actor, 'Beam contact: none'. Any object type is accepted
 --  now (IsValid decides); TrivialObject / plain values never pass.
 local ok,kind=pcall(function()return v:type()end);if not ok or kind=='TrivialObject'then return end
 if kind~='FWeakObjectPtr'then local okV,yes=pcall(function()return v:IsValid()end);return okV and yes==true and v or nil end
 local got,o=pcall(function()return v:Get()end)
 if got and o then local typed,ty=pcall(function()return o:type()end);if typed and ty~='TrivialObject'then local okV,yes=pcall(function()return o:IsValid()end);if okV and yes==true then return o end end end
end
local function hitActor(hit)
 local ok,a=pcall(function()return resolved(hit.HitObjectHandle and hit.HitObjectHandle.Actor)end);if ok and a then return a end
 a=resolved(hit.Actor);if a then return a end
 local c=resolved(hit.Component);if c then local got,o=pcall(function()return c:GetOwner()end);if got then return resolved(o)end end
end
-- job 1780: height of the terrain above (+) / below (-) the impact plane (cm along the crater up) at a probe, from the voxel world only;
--  0 (= old behaviour there) when nothing is hit
-- job 2150: returns height, traces, kind ('voxel' | 'unresolved' = a hit whose actor the bridge cannot resolve: ground at its ImpactPoint |
--  'other' = only resolved non-voxel actors | 'nohit' | 'err'); only 'voxel' / 'unresolved' are a measured height
local function impactHeight(hit,center,n)
 local okP,h=pcall(function()local p=hit.ImpactPoint;return(p.X-center.X)*n.X+(p.Y-center.Y)*n.Y+(p.Z-center.Z)*n.Z end)
 if okP and type(h)=='number'and h==h and h>-math.huge and h<math.huge then return h end
end
function M.probeHeight(sys,context,w,wname,center,n,offset,ignore,cap)
 cap=type(cap)=='number'and cap>0 and cap or M.LIFT_MAX_CM -- job 1810: the column height (cm), the old 60 m without it
 local top=cap+5000;local high=false
 local a={X=center.X+offset.X+n.X*top,Y=center.Y+offset.Y+n.Y*top,Z=center.Z+offset.Z+n.Z*top}
 local b={X=center.X+offset.X-n.X*M.DROP_MAX_CM,Y=center.Y+offset.Y-n.Y*M.DROP_MAX_CM,Z=center.Z+offset.Z-n.Z*M.DROP_MAX_CM}
 local col={R=0,G=0,B=0,A=0};local traces=0
 for _=1,M.PROBE_RETRIES do
  local hit={};traces=traces+1
  local ok,yes=pcall(function()return sys:LineTraceSingle(context,a,b,0,false,ignore,0,hit,true,col,col,0)end)
  if not ok then return 0,traces,'err'end
  if not yes then
   -- job 1810: no hit at all = the trace may have started inside a mountain (back faces are not hit): once more from far above
   if not high and M.COLUMN and(M.PROBE_HIGH_CM or 0)>top then high=true;top=M.PROBE_HIGH_CM
    a={X=center.X+offset.X+n.X*top,Y=center.Y+offset.Y+n.Y*top,Z=center.Z+offset.Z+n.Z*top}
   else return 0,traces,'nohit'end
  else
  local actor=hitActor(hit);local name
  if actor then local okN,s=pcall(function()return actor:GetFullName()end);if okN then name=s end end
  if not actor or not name or name==wname then -- job 2150: unresolved hit (UE5 weak handles) = ground at the impact point
   local h=impactHeight(hit,center,n)
   if h then return math.max(-M.DROP_MAX_CM,math.min(cap,h)),traces,(actor and name==wname)and'voxel'or'unresolved'end
   return 0,traces,'err'
  end
  ignore[#ignore+1]=actor -- a tree / building / pawn above the ground: look through it
  end
 end
 return 0,traces,'other'
end
function M.new(log)
 local t={};local queue={};local failed={};local craterJobs=0;local editTick=0;local nextJobId=0
 Budget.SOFT_TASKS=math.min(Budget.SOFT_TASKS or 512,M.SOFT_TASKS) -- job 1780: cuts wait while the voxel mesher has a backlog
 local avgCutMs=6 -- job 1780: running average of one native cut (predicts the tick budget)
 local avgDrillMs=2 -- job 2150: the same for the small tunnel / carve spheres (the crater average kept them to 1 per tick)
 local finder=StaticFindObject('/Script/Voxel.Default__VoxelBlueprintLibrary')
 local sphere=StaticFindObject('/Script/Voxel.Default__VoxelSphereTools')
 local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local mathlib=StaticFindObject('/Script/Engine.Default__KismetMathLibrary')
 local budget=Budget.new(finder,log)
 local scorch=Scorch.new(sphere,log)
 local planetClass;local planetRuns={};local cityRuns={};local regionalJobs={};local planet
 local function world(o,p)
  if valid(finder)then
   local w=finder:GetVoxelWorldContainingPosition(o.actor,p);if valid(w)then return w end
   for _,z in ipairs({-50,50,-200,200})do
    w=finder:GetVoxelWorldContainingPosition(o.actor,{X=p.X,Y=p.Y,Z=p.Z+z});if valid(w)then return w end
   end
  end
 end
 local function sameWorld(a,b)return valid(a)and valid(b)and a:GetWorld():GetFullName()==b:GetWorld():GetFullName()end
 local function enqueue(e)if #queue<80 then queue[#queue+1]=e end end
 -- Claude 2026-11-19 job 1578 BEAM_FX_TRAVEL (scan 19.11f): the crater queue, the regional city / planet jobs (owner actor,
 --  cities) and the planet / city run lists are dropped on a map change (Lua only). t.tick no longer reads the old world's actors and a
 --  reloaded map with the same planet actor name is not treated as already destroyed.
 do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and T.listen then T.listen(function()queue={};regionalJobs={};planetRuns={};cityRuns={};craterJobs=0 end)end end -- job 1780: craterJobs reset too (old: a travel during a dig leaked the counter -> 'crater queue full' after 8)
 function t.tick(dt)
  editTick=editTick+1;budget.tick(dt)
  -- Claude 2026-11-07 job 1378 ERRFIX: the cached voxel library / sphere tools objects are found again when not valid (stale)
  if not valid(finder)then finder=StaticFindObject('/Script/Voxel.Default__VoxelBlueprintLibrary')end
  if not valid(sphere)then sphere=StaticFindObject('/Script/Voxel.Default__VoxelSphereTools')end
  for _,job in ipairs(queue)do if job.circle then job.age=job.age+math.max(0,math.min(.5,dt or 0))end end
  for i=#regionalJobs,1,-1 do
   local job=regionalJobs[i];job.age=job.age+math.max(0,math.min(.5,dt or 0))
   if not valid(job.owner.actor)or job.owner.actor:GetWorld():GetFullName()~=job.worldName then table.remove(regionalJobs,i)
   else
    local reach=job.radius*Progress.fraction(math.max(job.age,job.effect and job.effect.age or 0))
    local c=job.cities[job.next]
    if c and c.distance<=reach then
     job.next=job.next+1
     pcall(function()if sameWorld(c.actor,job.owner.actor)and not c.actor:IsActorBeingDestroyed()and not cityRuns[c.actor:GetFullName()]then c.actor:DESTROYCITY();cityRuns[c.actor:GetFullName()]=c.actor end end)
    elseif not c and reach>=job.radius then
     if job.planet then local ok,why=pcall(planet,job.owner,job.beam,job.world,job.center);if not ok then log('KAME_PLANET '..tostring(why))end end
     table.remove(regionalJobs,i)
    end
   end
  end
  -- Claude 2026-10-22 (user: the big crater must be dug in 10 s at most): several native cuts per game
  -- tick inside a fixed time budget instead of one cut per tick.
  local function one()
    local e=queue[1];if not e then return false end
    if not valid(e.world)then table.remove(queue,1);if e.circle then craterJobs=craterJobs-1 end;return false end
    if e.circle then
     if e.age<e.startAfter then table.remove(queue,1);queue[#queue+1]=e;return #queue>1 end
     -- job 1780: ground probes first (a few traces per tick), then the cuts
     if e.probe and not e.probe.done then
      local pr=e.probe;local okP,whyP=pcall(function()
       if not valid(pr.sys)then pr.sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')end
       if not valid(pr.sys)or not valid(e.context)then pr.done=true;return end
       local wname=e.world:GetFullName();local n=0;pr.ignore={e.context} -- actors looked through are kept for this tick only (no stale handles)
       while pr.i<=#pr.list and n<M.PROBES_PER_TICK do
        local s=pr.list[pr.i];local h,tr,kind=M.probeHeight(pr.sys,e.context,e.world,wname,pr.center,pr.n,s.offset,pr.ignore,pr.cap)
        pr.h[s.j]=pr.h[s.j]or{};pr.h[s.j][s.k]=h;if h>pr.max then pr.max=h end;pr.traces=pr.traces+tr;pr.i=pr.i+1;n=n+tr
        kind=kind or'voxel';pr.kinds[kind]=(pr.kinds[kind]or 0)+1;if kind~='voxel'and kind~='unresolved'then pr.unknown[#pr.unknown+1]=s end -- job 2150
       end
       if pr.i>#pr.list then pr.done=true end
      end)
      if not okP then pr.done=true;log('KAME_TERRAIN ground probe error '..tostring(whyP))end
      -- job 2150: most probes without a usable height (no hit / bridge error / an unprobed rest) -> FULL: the whole column (every probe without a
      --  height = ground up to the column top), so the cylinder is cut even when the traces cannot be read
      if pr.done and not pr.checked then pr.checked=true
       for i=pr.i,#pr.list do pr.unknown[#pr.unknown+1]=pr.list[i]end
       if M.COLUMN and e.columnInfo and #pr.list>0 and #pr.unknown>(M.PROBE_FALLBACK or .5)*#pr.list then pr.full=true
        for _,s in ipairs(pr.unknown)do pr.h[s.j]=pr.h[s.j]or{};pr.h[s.j][s.k]=pr.cap end;pr.max=math.max(pr.max,pr.cap)end
      end
      if pr.done then log(string.format('KAME_TERRAIN crater#%d ground probes=%d traces=%d voxel=%d unresolved=%d other=%d nohit=%d err=%d%s highest=%.0fm vs the impact plane (cap %.0fm)%s',e.id,#pr.list,pr.traces, -- job 2150 probe kinds
       pr.kinds.voxel or 0,pr.kinds.unresolved or 0,pr.kinds.other or 0,pr.kinds.nohit or 0,pr.kinds.err or 0,pr.full and' FULL (most probes unreadable: whole column)'or'',pr.max/100,(pr.cap or M.LIFT_MAX_CM)/100,
       e.columnInfo and string.format('; column %.0fm x %.0fm up -> %s',e.columnInfo.radiusCm/100,e.columnInfo.nominalCm/100,(e.columnHeight and e.columnHeight()>0)and string.format('cut up to %.0fm',e.columnHeight()/100)or'no ground above the plane, cone only')or''))end
      table.remove(queue,1);queue[#queue+1]=e;return false
     end
     if (e.cuts or 0)-(e.colCuts or 0)>=M.MAX_CUTS_PER_CRATER then
      table.remove(queue,1);craterJobs=math.max(0,craterJobs-1)
      log(string.format('KAME_TERRAIN crater#%d stopped at the cut cap %d',e.id,M.MAX_CUTS_PER_CRATER));return false
     end
    end
    local function retire()table.remove(queue,1);if e.circle then craterJobs=math.max(0,craterJobs-1)end end
    local function yieldJob()if queue[1]==e then table.remove(queue,1);queue[#queue+1]=e end end
    if not valid(e.world)then retire();return false end
    local done=false;local edited=false
    local ok,why=pcall(function()
     if not e.world:IsCreated()then done=true;return end
     if e.context and(not valid(e.context)or e.context:GetWorld():GetFullName()~=e.world:GetWorld():GetFullName())then done=true;return end
     if e.circle and not budget.ready(e.world)then return end
     if e.radius then if e.bore then e.bore.borePending=math.max(0,(e.bore.borePending or 1)-1)end -- job 2150 BEAM_PIERCE_SYNC backlog
      local before=os.clock();sphere:RemoveSphere({}, {},e.world,e.position,e.radius,true,false,true,true);edited=true
      avgDrillMs=avgDrillMs*.8+math.max(0,(os.clock()-before)*1000)*.2 -- job 2150: own running average of a tunnel / carve cut
     elseif e.circle then
      if e.paint then
       local paint=e.paint;e.paint=nil
       local before=os.clock();scorch.paint(e.world,paint.cut)
       budget.edited(before,math.ceil((2*paint.cut.radius+6)^3))
       done=paint.last==true;return
      end
      local cut,last
      if e.pending then cut,last=e.pending.cut,e.pending.last else cut,last=e.circle()end
      if cut and cut.layer==1 and cut.radial>cut.outer*Progress.fraction(e.age*Circle.SPEED/20)then e.pending={cut=cut,last=last};return end
      e.pending=nil
      if cut then
       local before=os.clock()
       -- Native TrimSphere removes only above its plane, never below the
       -- current depth. Round cuts work with any impact surface normal.
       if cut.kind=='sphere'then sphere:RemoveSphere({}, {},e.world,cut.world,cut.radiusCm,true,false,true,true) -- job 1810 column bulk (world cm, like the drill / sphere carve)
       else sphere:TrimSphere({}, {},e.world,cut.position,cut.normal,cut.radius,0,false,false,false,false,true)end;edited=true
       if cut.column then e.colCuts=(e.colCuts or 0)+1 end
       local ms=math.max(0,(os.clock()-before)*1000);e.cuts=(e.cuts or 0)+1;e.nativeMs=(e.nativeMs or 0)+ms;if ms>(e.maxMs or 0)then e.maxMs=ms end -- job 1780 stats
       avgCutMs=avgCutMs*.8+ms*.2
       budget.edited(before,math.ceil((2*cut.radius+6)^3))
       if cut.bandDone and (e.age>=(e.noteAt or 0)or cut.radial==0)then e.noteAt=e.age+5;log(string.format('KAME_TERRAIN crater#%d filled band radius=%.0fm depth=%.1fm',e.id,cut.radial*e.cmPerVoxel/100,cut.depth*e.cmPerVoxel/100))end
      end
      -- Claude 2026-10-22: burn paint is off (Scorch.ENABLED=false): no empty paint tick after every cut
      if cut and not cut.column and Scorch.ENABLED~=false then e.paint={cut=cut,last=last};done=false else done=last==true end
     end
    end)
    if e.circle and done and ok and(e.cuts or 0)>0 then log(string.format('KAME_TERRAIN crater#%d done cuts=%d (column %d) nativeMs=%.0f maxCutMs=%.1f ticks=%d seconds=%.1f',e.id,e.cuts or 0,e.colCuts or 0,e.nativeMs or 0,e.maxMs or 0,editTick-(e.tick0 or editTick),e.age))end -- job 1780 / 1810
    if not e.circle or done or not ok then retire()else yieldJob()end
    if not ok and not failed[tostring(why)]then failed[tostring(why)]=true;log('KAME_TERRAIN native edit error '..tostring(why))end
    return edited
  end
  local t0=os.clock()
  for i=1,M.MAX_CUTS_PER_TICK do
   -- job 1780: do not START a cut that would pass the tick budget (the first one always runs)
   if i>1 and (os.clock()-t0)*1000+((queue[1]and queue[1].radius)and avgDrillMs or avgCutMs)>M.TICK_BUDGET_MS then break end -- job 2150: the next cut's own kind
   if not one()then break end
   if (os.clock()-t0)*1000>=M.TICK_BUDGET_MS then break end
  end
 end
 function t.prepare(o)
  if valid(planetClass)then return end
  local path='/Game/Star_Creator/Star_Creator/StarCreator_Update_1/Blueprints/BP_PLANETEXPLOSION'
  -- CLAUDE 1950 PRELOAD_NOMISS: the preload cache first (a raw StaticFindObject of a class that is not loaded yet cost 15-40 ms on every
  --  charge start until the idle preload had it); same result: the class when it is resident, else nil + queued
  do local okP,SP=pcall(require,'goku_skill_preload');if okP and type(SP)=='table'and SP.get then pcall(function()planetClass=SP.get(path..'.BP_PLANETEXPLOSION_C','BlueprintGeneratedClass')end);return end end
  planetClass=StaticFindObject(path..'.BP_PLANETEXPLOSION_C')
  if not valid(planetClass)then pcall(function()planetClass=require('goku_skill_preload').get(path..'.BP_PLANETEXPLOSION_C','BlueprintGeneratedClass')end);return end -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: no blocking class load in the beam
  if not valid(planetClass)then
   local helpers=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if valid(helpers)then
    local ok,c=pcall(function()return helpers:GetAsset({ObjectPath=FName(path..'.BP_PLANETEXPLOSION_C'),PackageName=FName(path),PackagePath=FName(path:match('^(.*)/[^/]+$')),AssetName=FName('BP_PLANETEXPLOSION_C'),AssetClass=FName('BlueprintGeneratedClass')})end)
    if ok then planetClass=c end
   end
  end
 end
 planet=function(o,beam,w,center)
  local actor=beam.impactActor
  if valid(actor)and actor:GetFullName():find('BP_Planet_Terran',1,true)then
   local key=actor:GetFullName();if planetRuns[key]and valid(planetRuns[key])then return end
   -- Native DestructionPlanet starts HitWaves, waits3s and then fractures.
   actor:DestructionPlanet(center);planetRuns[key]=actor
   log('KAME_PLANET native Terran wave/fracture sequence');pcall(function()require('goku_achievements').earn('PLANET_DESTROYER','GEZEGEN YOK EDICI')end);return -- job 760
  end
  if not valid(w)then log('KAME_PLANET no editable/native planet at impact');return end
  local key=w:GetFullName();if planetRuns[key]and valid(planetRuns[key])then return end
  if not valid(planetClass)then log('KAME_PLANET native animation class unavailable; planet kept');return end
  local raw=w:K2_GetActorLocation();local location={X=raw.X,Y=raw.Y,Z=raw.Z};local scale={X=4500,Y=4500,Z=4500}
  pcall(function()
   local b=finder:GetBounds(w);local lo={X=b.Min.X,Y=b.Min.Y,Z=b.Min.Z};local hi={X=b.Max.X,Y=b.Max.Y,Z=b.Max.Z}
   local v=w:LocalToGlobalFloatBP(lo);local a={X=v.X,Y=v.Y,Z=v.Z};v=w:LocalToGlobalFloatBP(hi);local z={X=v.X,Y=v.Y,Z=v.Z}
   local k=math.max(100,math.min(25000,math.max(math.abs(z.X-a.X),math.abs(z.Y-a.Y),math.abs(z.Z-a.Z))/100))
   scale={X=k,Y=k,Z=k}
  end)
  local function transform()return mathlib:MakeTransform(location,{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1})end
  local fx=gameplay:BeginDeferredActorSpawnFromClass(o.actor,planetClass,transform(),1,o.actor)
  if not valid(fx)then log('KAME_PLANET native explosion actor spawn failed; planet kept');return end
  fx:SetPropertyValue('VoxelWorld',w);fx:SetPropertyValue('Scale',scale);fx:SetPropertyValue('Location',location)
  -- Construction and BeginPlay receive the real world before their timelines run.
  gameplay:FinishSpawningActor(fx,transform());planetRuns[key]=fx
  log('KAME_PLANET native BP_PLANETEXPLOSION timeline started; deletion belongs to its native timeline')
  pcall(function()require('goku_achievements').earn('PLANET_DESTROYER','GEZEGEN YOK EDICI')end) -- job 760
 end
 -- Claude 2026-10-22 (user: planet / sun must delete a SPHERE as big as they are at impact): the ball's
 -- sphere is filled with native RemoveSphere cuts no bigger than the 64^3-voxel edit bound, inner cuts
 -- first, queued like the drill cuts (several per tick inside TICK_BUDGET_MS).
 function t.carveSphere(o,center,radius)
  local w=world(o,center);if not valid(w)or not valid(sphere)then log('KAME_TERRAIN sphere carve: no editable voxel ground');return 0 end
  local voxel=prop(w,'VoxelSize');if type(voxel)~='number'or voxel<=0 then voxel=100 end
  local cut=math.min(radius,28*voxel);local step=cut*1.12;local inner=math.max(0,radius-cut*.15)
  local list={}
  local n=math.ceil(inner/step)
  for i=-n,n do for j=-n,n do for k=-n,n do
   local x,y,z=i*step,j*step,k*step;local d=math.sqrt(x*x+y*y+z*z)
   if d<=inner+1 then list[#list+1]={d=d,p={X=center.X+x,Y=center.Y+y,Z=center.Z+z}}end
  end end end
  if #list==0 then list[1]={d=0,p={X=center.X,Y=center.Y,Z=center.Z}}end
  table.sort(list,function(a,b)return a.d<b.d end)
  local added=0
  for _,c in ipairs(list)do if #queue<2000 then queue[#queue+1]={context=o.actor,world=w,position=c.p,radius=cut};added=added+1 end end
  log(string.format('KAME_TERRAIN sphere carve radius=%.0fm cuts=%d cut=%.0fm voxel=%.0fcm',radius/100,added,cut/100,voxel))
  return added
 end
 -- Claude 2026-11-21 job 2150 BEAM_PIERCE_SYNC (user 21.11 'bizim skillerin toprak delme hizi animasyonun ilerleme hiziyla bir olsun'): the
 --  tunnel front follows the VISIBLE beam front. Old: one sphere every 0.12 s at the hit point (+0.35 r), so the tunnel grew ~1.35 r per
 --  0.12 s (~25-60 m/s) while the beam front grows 200 m/s (Mana Wave short shot 500 m/s): the beam stood at the rock face and bored slowly,
 --  and terrain between the visible end (visualRange 100-160 m x manaK) and the hit range (195 m x manaK) was bored where no beam was shown.
 --  Now (engine passes the hit distance): every call plans spheres along the beam line from the rock face (hit) up to the visible front
 --  min(beam.distance, beam.visualRange) - the front of the beam as drawn without the rock - spaced DRILL_SPACING x r (overlap, ridge
 --  < 0.08 r), at most DRILL_MAX_PER_CALL per call; when that is more than the budget runs per tick (measured tunnel-cut cost) or the queue lags (> DRILL_BACKLOG pending) the spacing grows up to
 --  DRILL_SPACING_MAX x r (fewer, still overlapping spheres) instead of lagging. A new aim line (direction > DRILL_REAIM_DEG or origin moved
 --  > r) starts again at the rock face. Rock beyond the visible end is not bored. Same per-tick budget (TICK_BUDGET_MS / MAX_CUTS_PER_TICK).
 --  Log 'BEAM_PIERCE sync front=<m> beam=<m>' once per DRILL_LOG_EVERY s. Without the hit distance (old engine) = old single cut.
 function t.drill(o,beam,position,direction,hitLength)
  -- Below75% the beam drills; high-charge shots stop at the impact surface.
  if (beam.charge or 0)>=.75 then return end
  -- Radius and diameter share the same1.5 ratio; no fixed100cm hole floor.
  local radius=M.drillRadius(beam.charge) -- job 2171 BEAM_SIZE_VISUAL: the pierce radius depends on the charge only again (ISIN BOYUTU is visual only; 2170 had sizeCharge / sizeMul)
  if radius<=0 then return end
  if not beam.pierceLogged then beam.pierceLogged=true;log(string.format('BEAM_PIERCE r=%.2fm->%.2fm (x%.1f, charge %.0f%%)',radius/(M.DRILL_SCALE or 1)/100,radius/100,M.DRILL_SCALE or 1,(beam.charge or 0)*100))end -- job 2150
  local now=os.clock();pcall(function()local v;if valid(gameplay)then v=gameplay:GetRealTimeSeconds(o.actor)else v=o.actor:GetGameTimeSinceCreation()end;if type(v)=='number'and v==v then now=v end end)
  local L=tonumber(hitLength)
  if not L or L~=L or L<0 or L==math.huge then -- old call: one cut per 0.12 s at the hit point
   if beam.drillAt and now-beam.drillAt<.12 then return end
   beam.drillAt=now
   local w=world(o,position);if not valid(w)or not valid(sphere)then return end
   enqueue({context=o.actor,world=w,position={X=position.X+direction.X*radius*.35,Y=position.Y+direction.Y*radius*.35,Z=position.Z+direction.Z*radius*.35},radius=radius});return
  end
  local start={X=position.X-direction.X*L,Y=position.Y-direction.Y*L,Z=position.Z-direction.Z*L}
  local b=beam.bore
  if b then
   local d=direction.X*b.dir.X+direction.Y*b.dir.Y+direction.Z*b.dir.Z
   local dx,dy,dz=start.X-b.start.X,start.Y-b.start.Y,start.Z-b.start.Z
   if d<math.cos(math.rad(M.DRILL_REAIM_DEG))or dx*dx+dy*dy+dz*dz>radius*radius or L>b.last+radius then b=nil -- new aim line / face beyond the bored part
   elseif L<b.last-2*radius then b.stuckAt=b.stuckAt or now;if now-b.stuckAt>.6 then b=nil end -- a bored part still blocks after 0.6 s (dropped cut): bore again from the face
   else b.stuckAt=nil end
  end
  local visible=math.min(tonumber(beam.distance)or L,tonumber(beam.visualRange)or math.huge) -- the front as drawn without the rock
  if L>visible+1 then return end -- the rock face is beyond the visible end of the beam: nothing bored there
  if not b or now-(b.worldAt or 0)>.5 or not valid(b.world)then
   local w=world(o,position);if not valid(w)or not valid(sphere)then return end
   if not b then b={dir={X=direction.X,Y=direction.Y,Z=direction.Z},start=start,last=L+radius*.35-radius*M.DRILL_SPACING,cuts=0}end
   b.world=w;b.worldAt=now
  end
  beam.bore=b;b.start=start;b.dir={X=direction.X,Y=direction.Y,Z=direction.Z}
  local want=visible-radius*.5 -- last centre: the full-width tunnel reaches the visible front
  if want<L+radius*.35 then want=L+radius*.35 end
  local need=want-b.last
  if need>1 then
   local pending=beam.borePending or 0
   local step=radius*M.DRILL_SPACING
   local n=math.ceil(need/step)
   -- cuts the budget can run per tick (measured cost of a tunnel cut): more ground per call than that -> longer steps, not a lagging front
   local perTick=math.max(1,math.min(M.MAX_CUTS_PER_TICK,math.floor(M.TICK_BUDGET_MS/math.max(.1,avgDrillMs))))
   if n>perTick or pending>M.DRILL_BACKLOG then step=math.min(radius*M.DRILL_SPACING_MAX,math.max(step,need/perTick));n=math.ceil(need/step)end
   n=math.min(n,M.DRILL_MAX_PER_CALL)
   for i=1,n do
    local c=math.min(want,b.last+step);if #queue>=80 then break end
    enqueue({context=o.actor,world=b.world,position={X=start.X+direction.X*c,Y=start.Y+direction.Y*c,Z=start.Z+direction.Z*c},radius=radius,bore=beam})
    beam.borePending=(beam.borePending or 0)+1;b.last=c;b.cuts=b.cuts+1
   end
  end
  if now>=(beam.syncLogAt or 0)then beam.syncLogAt=now+M.DRILL_LOG_EVERY
   log(string.format('BEAM_PIERCE sync front=%.0fm beam=%.0fm face=%.0fm r=%.2fm cuts=%d pending=%d',(b.last+radius*.5)/100,visible/100,L/100,radius/100,b.cuts,beam.borePending or 0))end
 end
 function t.blast(o,beam,center,radius,effect)
  local w=world(o,center)
  if M.enabled and beam.charge>=.75 and #regionalJobs<4 then
   local cities={};local ok,found=pcall(FindAllOf,'CityDestruction_C')
   for _,city in ipairs(ok and found or{})do pcall(function()
    if sameWorld(city,o.actor)and not city:IsActorBeingDestroyed()and not cityRuns[city:GetFullName()]then
     local p=city:K2_GetActorLocation();local dx,dy,dz=p.X-center.X,p.Y-center.Y,p.Z-center.Z;local d=math.sqrt(dx*dx+dy*dy+dz*dz)
     local comp=prop(city,'Sphere');if valid(comp)then d=math.max(0,d-comp:GetScaledSphereRadius())end
     if d<=radius then cities[#cities+1]={actor=city,distance=d}end
    end
   end)end
   table.sort(cities,function(a,b)return a.distance<b.distance end)
   regionalJobs[#regionalJobs+1]={owner=o,beam=beam,world=w,worldName=o.actor:GetWorld():GetFullName(),center=center,radius=radius,cities=cities,next=1,age=0,effect=effect,planet=beam.charge>=1-1e-6}
  end
  -- A charge-scaled bowl replaces the old flat two-metre excavation.
  if not valid(w)or not valid(sphere)then log('KAME_TERRAIN impact is not editable voxel ground');return end
  -- job 1780: at most MAX_CRATER_JOBS craters dig at once; a new crater stops the OLDEST one (its finished inner bands stay a clean bowl)
  while craterJobs>=M.MAX_CRATER_JOBS do
   local oldest
   for i,q in ipairs(queue)do if q.circle and(not oldest or q.id<queue[oldest].id)then oldest=i end end
   if not oldest then craterJobs=0;break end
   local q=table.remove(queue,oldest);craterJobs=math.max(0,craterJobs-1)
   log(string.format('KAME_TERRAIN crater#%d stopped early for a new crater (cap %d at once): %d cuts done',q.id,M.MAX_CRATER_JOBS,q.cuts or 0))
  end
  if #queue>=80 then log('KAME_TERRAIN crater queue full');return end
  local n=M.craterUp(w)
  local axis=math.abs(n.Z)<.9 and{X=0,Y=0,Z=1}or{X=0,Y=1,Z=0}
  local u={X=axis.Y*n.Z-axis.Z*n.Y,Y=axis.Z*n.X-axis.X*n.Z,Z=axis.X*n.Y-axis.Y*n.X}
  local len=math.sqrt(u.X*u.X+u.Y*u.Y+u.Z*u.Z);u={X=u.X/len,Y=u.Y/len,Z=u.Z/len}
  local v={X=n.Y*u.Z-n.Z*u.Y,Y=n.Z*u.X-n.X*u.Z,Z=n.X*u.Y-n.Y*u.X}
  -- Claude 2026-10-21: user asked the circular dig at 1/5 size; blast damage/FX radius unchanged.
  local digRadius=M.digRadius(radius)
  -- job 1780: ground probe plan (polar grid in world space) + lift(ring, angle) = highest probe around that cut (cm above the plane)
  local colNominal=digRadius*(Circle.COLUMN_RATIO or .75);local colCap=colNominal*math.max(1,M.COLUMN_MAX_FACTOR or 1) -- job 1810
  if M.COLUMN_HEIGHT_CM then colNominal=M.COLUMN_HEIGHT_CM*math.min(1,digRadius/M.FULL_DIG);colCap=colNominal*math.max(1,M.COLUMN_MAX_FACTOR or 1)end -- job 2150: 500 m at the full 200 m crater, smaller craters in proportion
  local probe={i=1,list={},h={},max=-M.DROP_MAX_CM,traces=0,kinds={},unknown={},ignore={},center={X=center.X,Y=center.Y,Z=center.Z},n=n,cap=(M.COLUMN and Circle.column)and colCap or M.LIFT_MAX_CM}
  for j,f in ipairs(M.PROBE_RINGS)do
   local dirs=f==0 and 1 or M.PROBE_DIRS
   for k=1,dirs do local a=2*math.pi*(k-1)/M.PROBE_DIRS;local r=digRadius*f
    probe.list[#probe.list+1]={j=j,k=k,offset={X=(u.X*math.cos(a)+v.X*math.sin(a))*r,Y=(u.Y*math.cos(a)+v.Y*math.sin(a))*r,Z=(u.Z*math.cos(a)+v.Z*math.sin(a))*r}}
   end
  end
  local function lift(r,R,a)
   local f=R>0 and r/R or 0;local best;local rings=M.PROBE_RINGS;local reach=(M.PROBE_RINGS[3]or .3)-(M.PROBE_RINGS[2]or .15)
   local k0=math.floor((a%(2*math.pi))/(2*math.pi)*M.PROBE_DIRS+.5)
   for j,fj in ipairs(rings)do if math.abs(fj-f)<=reach*1.5 then local row=probe.h[j]
    if row then for dk=-1,1 do local k=fj==0 and 1 or((k0+dk)%M.PROBE_DIRS)+1;local h=row[k];if h and(not best or h>best)then best=h end end end
   end end
   return best or 0
  end
  -- job 1810: the column (above the plane) first, then the cone; the column height is known once the probes are done
  local column,cinfo,colHeight
  if M.COLUMN and Circle.column then
   colHeight=function()
    if not probe.done then return 0 end
    if probe.max<=cinfo.coneLiftCm then return 0 end -- no ground above the cone's part: no column cut at all
    return math.min(colCap,math.max(0,probe.max)+cinfo.maxRadius*cinfo.cmPerVoxel)
   end
   column,cinfo=Circle.column(w,center,n,u,v,digRadius,colHeight,lift)
   cinfo.radiusCm=digRadius;cinfo.nominalCm=colNominal
  end
  local cone,shape=Circle.new(w,center,n,u,v,digRadius,M.craterDepth(digRadius),M.craterProfile,lift,cinfo and{liftMaxCm=cinfo.coneLiftCm}or nil)
  craterJobs=craterJobs+1;nextJobId=nextJobId+1
  local job
  local colDone=column==nil
  local function cursor()
   -- job 2150: FULL (heights unreadable) = the bowl first, then the whole column (no minute of air cuts before the crater shows)
   if probe.full and not colDone then local c,last=cone();if c then return c,false end;if not last then return nil,false end end
   if not colDone then
    if (job.colCuts or 0)>=M.MAX_COLUMN_CUTS then colDone=true;log(string.format('KAME_TERRAIN crater#%d column stopped at the cut cap %d',job.id,M.MAX_COLUMN_CUTS))
     log(string.format('KAME_TERRAIN crater#%d column r=%.0fm h=%.0fm cuts=%d (cut cap)',job.id,digRadius/100,colNominal/100,job.colCuts or 0)) -- job 2150
    else
     local c,last=column()
     if last then colDone=true;if(cinfo.bulk+cinfo.wall)>0 then log(string.format('KAME_TERRAIN crater#%d column done: %d bulk + %d wall cuts, up to %.0fm above the impact plane, %.1fs',job.id,cinfo.bulk,cinfo.wall,(cinfo.height or 0)/100,job.age))end
      log(string.format('KAME_TERRAIN crater#%d column r=%.0fm h=%.0fm cuts=%d (bulk %d + wall %d, ground up to %.0fm%s) %.1fs',job.id,digRadius/100,colNominal/100,cinfo.bulk+cinfo.wall,cinfo.bulk,cinfo.wall,(cinfo.height or 0)/100,probe.full and', FULL'or'',job.age))end -- job 2150
     if c then return c,false end
     if not last then return nil,false end
    end
   end
   return cone()
  end
  -- Each radial band is opened and excavated to its conical floor first.
  -- Preserve a slow start, with the requested30% higher progression rate.
  job={id=nextJobId,context=o.actor,world=w,circle=cursor,cmPerVoxel=digRadius/shape.radius,age=0,startAfter=.2/Circle.SPEED,probe=probe,cuts=0,colCuts=0,tick0=editTick,columnInfo=cinfo,columnHeight=colHeight}
  enqueue(job)
  log(string.format('KAME_TERRAIN cone crater#%d queued radius=%.0fm centerDepth=%.0fm speed=81.9x fairJobs=%d; world-up center-filled volume, burn paint off; job 1780 smooth bowl (layer step %.1fm, cone floors), %d ground probes, budget %dms/%d cuts per tick; job 1810 column %s',nextJobId,digRadius/100,M.craterDepth(digRadius)/100,craterJobs,(shape.layerStep or 0)*digRadius/shape.radius/100,#probe.list,M.TICK_BUDGET_MS,M.MAX_CUTS_PER_TICK,
   cinfo and string.format('r=%.0fm h=%.0fm (job 2150: strict, cap %.0fm, probes from %.0fm)',digRadius/100,colNominal/100,colCap/100,(colCap+5000)/100)or'off'))
 end
 return t
end
return M
