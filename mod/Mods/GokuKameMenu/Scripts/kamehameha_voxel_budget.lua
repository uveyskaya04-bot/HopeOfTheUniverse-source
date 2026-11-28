-- Bounded synchronous edits: no latent output arrays or background Lua calls.
local M={INTERVAL=0,SOFT_TASKS=512, -- Claude 2026-10-22 (user: big crater in <=10 s): no per-cut spacing, several cuts per tick (terrain TICK_BUDGET_MS)
 -- Claude 2026-10-21 (user: dig faster): was 4; logs showed constant waits at 5-9 tasks
 POLL=.1}
M.LIBRARY='/Script/Voxel.Default__VoxelBlueprintLibrary';M.FAIL_LIMIT=10;M.DEGRADED_GAP=.001 -- job 1378 ERRFIX
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function short(e)e=tostring(e):match('^[^\r\n]*')or'';return(e:gsub('%S*%.lua:%d+:%s*',''))end
function M.new(finder,log)
 local b={time=0,next=0,probeAt=0,checkedWorld=nil,blocked=true,notes=0,slowNotes=0}
 function b.tick(dt)b.time=b.time+math.max(0,math.min(.5,type(dt)=='number'and dt or 0))end
 -- Claude 2026-11-07 job 1378 ERRFIX (log 06.11 23:24:29 'voxel_budget.lua:14: UFunction expected 1 parameters, received 2',
 --  mesh=nil queryOK=false): GetTaskCount(World) / IsVoxelWorldMeshLoading(World) take ONE parameter and are called with ':' (the
 --  library CDO is the self), so the signature was right; UE4SS counts self as a parameter only when the self object it was given is
 --  no longer a valid UObject (same message as job 1350's stale actor). Now: the library is found again when the cached object is
 --  not valid, the world is checked first, each query runs in its own pcall; after FAIL_LIMIT failed probes in a row (or when the
 --  functions are missing after a game update) cuts go on throttled (one per tick) instead of waiting forever. Log without position.
 b.finder=finder;b.fails=0
 local function lib()
  if not valid(b.finder)then local ok,o=pcall(StaticFindObject,M.LIBRARY);b.finder=ok and o or nil end
  if not valid(b.finder)then return nil end
  if b.hasQuery==nil then local ok,has=pcall(function()return b.finder.GetTaskCount~=nil and b.finder.IsVoxelWorldMeshLoading~=nil end)
   if ok then b.hasQuery=has==true;if not b.hasQuery then log('KAME_TERRAIN voxel queries GetTaskCount / IsVoxelWorldMeshLoading not found -> throttled cuts (one per tick)')end end end
  return b.finder
 end
 function b.query(world)
  local f=lib();if not f then return false,'voxel library not found'end
  if b.hasQuery==false then return false,'voxel queries missing'end
  local okC,count=pcall(function()return f:GetTaskCount(world)end)
  local okM,mesh=pcall(function()return f:IsVoxelWorldMeshLoading(world)end)
  if okC and okM then return true,count,mesh end
  b.finder=nil -- stale reference: found again on the next probe
  return false,short(okC and mesh or count)
 end
 function b.ready(world)
  if b.time<b.next then return false end
  if not valid(world)then return false end
  local okN,name=pcall(function()return world:GetFullName()end);if not okN then return false end
  if b.checkedWorld~=name or b.time>=b.probeAt then
   b.checkedWorld=name;b.probeAt=b.time+M.POLL
   local ok,count,mesh=b.query(world)
   if ok then
    b.fails=0;b.degraded=false;b.meshBusy=mesh==true
    b.blocked=type(count)~='number'or count~=count or count<0 or count>M.SOFT_TASKS or type(mesh)~='boolean'
   else
    b.fails=b.fails+1;b.meshBusy=false
    b.degraded=b.fails>=M.FAIL_LIMIT or b.hasQuery==false;b.blocked=not b.degraded
    if b.degraded and not b.degradeNoted then b.degradeNoted=true;log('KAME_TERRAIN voxel query unavailable ('..tostring(count)..') -> throttled cuts, one per tick')end
   end
   if b.blocked and b.notes<8 and b.time>=(b.noteAt or 0)then
    b.notes=b.notes+1;b.noteAt=b.time+2
    log('KAME_TERRAIN waiting native voxel work tasks='..tostring(count)..' mesh='..tostring(mesh)..' queryOK='..tostring(ok))
   end
  end
  return not b.blocked
 end
 function b.edited(before,volume)
  b.next=b.time+M.INTERVAL*(b.meshBusy and 2 or 1);b.probeAt=0
  if b.degraded then b.next=b.time+M.DEGRADED_GAP;b.probeAt=b.time+M.POLL end -- job 1378 ERRFIX: throttled mode, one cut per tick
  local ms=math.max(0,(os.clock()-before)*1000)
  if b.slowNotes<8 then
   b.slowNotes=b.slowNotes+1
   log(string.format('KAME_TERRAIN bounded cut voxels=%d clockMs=%.2f',volume,ms))
  end
 end
 return b
end
return M
