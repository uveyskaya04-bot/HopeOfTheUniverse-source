-- Claude 2026-10-29 (user 10:09): while Final Flash charges,
--   * sparks in the skill's colour surround Vegeta (native NS_ElectricitySpark bursts, the same system the SSJ3
--     scene uses), denser and larger as the charge grows;
--   * the camera shakes with the charge percentage (native ALS CameraShake, Mana Wave uses 0.05 while firing).
-- Visual/camera only: input, Ki, timing and damage are untouched.
local M={SPARK='/Game/ImpactParticlesVol1/VFX/NS_ElectricitySpark.NS_ElectricitySpark',SHAKE_INTERVAL=.12,SHAKE_MIN=.004,SHAKE_MAX=.09}
local function valid(o) return o and o:IsValid() end
local function clamp(v) return math.max(0,math.min(1,v or 0)) end
function M.new(log)
 local c={};local system,nextSpark,shakeAge,reported,last=nil,0,0,{},nil
 local niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
 local function once(k,msg)if not reported[k]then reported[k]=true;log(msg)end end
 local function spark()
  if valid(system)then return system end
  system=StaticFindObject(M.SPARK)
  if not valid(system)then pcall(function()system=require('goku_skill_preload').get(M.SPARK,'NiagaraSystem')end)end -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: no blocking load in the charge
  return valid(system)and system or nil
 end
 function c.reset()nextSpark=0;shakeAge=0;last=nil end
 function c.tick(o,ratio,color,shaker,dt)
  ratio=clamp(ratio);local t0=os.clock();if not(type(dt)=='number'and dt>0)then dt=last and math.min(.25,t0-last)or .016 end;last=t0
  -- camera shake proportional to the charge
  shakeAge=shakeAge+dt
  if valid(shaker)and shakeAge>=M.SHAKE_INTERVAL then
   shakeAge=0;local k=M.SHAKE_MIN+(M.SHAKE_MAX-M.SHAKE_MIN)*ratio
   local ok,why=pcall(function()shaker:CameraShake(k)end);if not ok then once('shake','FF_CHARGE shake unavailable: '..tostring(why))end
  end
  -- sparks around the body
  local now=os.clock();if now<nextSpark then return end
  nextSpark=now+(.32-.24*ratio)*(.75+math.random()*.5)
  local sys=spark();if not sys or not valid(niagara)then once('spark','FF_CHARGE spark system not resident');return end
  local l;pcall(function()local v=o.actor:K2_GetActorLocation();l={X=v.X,Y=v.Y,Z=v.Z}end);if not l then return end
  local col={R=(color and color.R or 1)*4,G=(color and color.G or .78)*4,B=(color and color.B or .03)*4,A=1}
  for _=1,(ratio>.5 and 2 or 1)do
   local a=math.random()*math.pi*2;local rad=35+math.random()*(45+40*ratio)
   local p={X=l.X+math.cos(a)*rad,Y=l.Y+math.sin(a)*rad,Z=l.Z-70+math.random()*170}
   local s=.35+.55*ratio;local fx
   pcall(function()fx=niagara:SpawnSystemAtLocation(o.actor,sys,p,{Pitch=math.random()*360,Yaw=math.random()*360,Roll=0},{X=s,Y=s,Z=s},true,true,0,false)end)
   if valid(fx)then
    for _,n in ipairs({'User.Color','Color','User.ColorEnergy','ColorEnergy'})do pcall(function()fx:SetVariableLinearColor(FName(n),col)end)end
    once('ok','FF_CHARGE sparks active (NS_ElectricitySpark)')
   end
  end
 end
 return c
end
return M
