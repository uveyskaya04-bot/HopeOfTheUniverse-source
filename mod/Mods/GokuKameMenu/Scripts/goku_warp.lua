-- Claude 2026-10-22 v3 (user 09:44): no warp. In flight, one Space = the normal boost; two quick Spaces =
-- fly 4x faster than that boost. The boost speed is the flight component's SprintFlySpeed /
-- SprintAcceleration (set by BP_Player NormalSpeed); they are multiplied by 4 and the sprint is held on
-- (SetSprintEvent(true) + IsSprintBtnPressed). Two quick Spaces again, landing or leaving the flight
-- pawn = back to the normal boost values.
local Travel=require('goku_travel_guard')
local M={DOUBLE=.35,FACTOR=4}
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local helpers,log
local lastTap,queued=-99,false
local fast -- {pawn,key,flight,base,baseAccel,speed,accel}
local function flightPawn()
 local pc=helpers.GetPlayerController();if not valid(pc)then return end
 local pawn=pc:K2_GetPawn();if not valid(pawn)then return end
 if not pawn:GetFullName():find('BP_Player_C',1,true)then return end
 return pawn
end
local function stop(reason)
 local f=fast;fast=nil;if not f then return end
 if valid(f.flight)then pcall(function()f.flight:SetPropertyValue('SprintFlySpeed',f.base);f.flight:SetPropertyValue('SprintAcceleration',f.baseAccel);f.flight:SetSprintEvent(false)end)end
 if valid(f.pawn)then pcall(function()f.pawn:SetPropertyValue('IsSprintBtnPressed',false)end)end
 log('FAST FLIGHT off ('..reason..')')
end
local function start(pawn)
 local flight=prop(pawn,'SuperheroFlightComponent');if not valid(flight)then log('FAST FLIGHT: no flight component');return end
 local base,accel=prop(flight,'SprintFlySpeed'),prop(flight,'SprintAcceleration')
 if type(base)~='number'or base<=0 then log('FAST FLIGHT: no boost speed');return end
 if type(accel)~='number'or accel<=0 then accel=base*4 end
 fast={pawn=pawn,key=pawn:GetFullName(),flight=flight,base=base,baseAccel=accel,speed=base*M.FACTOR,accel=accel*M.FACTOR,check=0}
 flight:SetPropertyValue('SprintFlySpeed',fast.speed);flight:SetPropertyValue('SprintAcceleration',fast.accel)
 pawn:SetPropertyValue('IsSprintBtnPressed',true);flight:SetSprintEvent(true)
 log(string.format('FAST FLIGHT on: boost %.0f -> %.0f (x%d)',base,fast.speed,M.FACTOR))
end
local function toggle()
 if fast then stop('double Space');return end
 local pawn=flightPawn();if pawn then start(pawn)end
end
local function watch()
 local f=fast;if not f then return end
 local pawn=flightPawn()
 if not pawn or pawn:GetFullName()~=f.key then fast=nil;log('FAST FLIGHT off (left flight)');return end
 if os.clock()<f.check then return end
 f.check=os.clock()+.25
 local cur=prop(f.flight,'SprintFlySpeed')
 if type(cur)=='number'and math.abs(cur-f.speed)>1 then
  -- the game wrote a new boost speed (stat change / its own sprint restart): scale that one
  if cur<f.speed*.9 and cur>0 then f.base=cur;f.speed=cur*M.FACTOR end
  pcall(function()f.flight:SetPropertyValue('SprintFlySpeed',f.speed);f.flight:SetPropertyValue('SprintAcceleration',f.accel)end)
 end
 if prop(pawn,'IsSprintBtnPressed')~=true then pcall(function()pawn:SetPropertyValue('IsSprintBtnPressed',true);f.flight:SetSprintEvent(true)end)end
end
function M.start(h,logger)
 helpers=h;log=logger or function(s)print('[GokuFastFlight] '..s..'\n')end
 require('goku_keybinds').reg('fastFlight',function() -- CLAUDE 2650 KEYBINDS (no file = Space)
  if Travel.cameraActive()then return end
  local now=os.clock()
  if now-lastTap<=M.DOUBLE then lastTap=-99;queued=true else lastTap=now end
 end)
 Travel.loop(30,function()
  if queued then queued=false;local ok,why=pcall(toggle);if not ok then log('FAST FLIGHT error: '..tostring(why))end end
  if fast then local ok,why=pcall(watch);if not ok then fast=nil;log('FAST FLIGHT watch: '..tostring(why))end end
 end)
 Travel.listen(function()fast=nil end)
 log('FAST FLIGHT double Space ready (x'..M.FACTOR..' boost)')
end
return M
