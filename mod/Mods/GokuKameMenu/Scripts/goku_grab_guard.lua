-- Claude 2026-11-25 job 2984 GRAB_GUARD (user: 'F'ye basinca rakibi tutup saldiriyor, bazen bunu yapinca yerin altina falan gidiyor').
-- Native grab (ALS_BaseCharacter, dump 2960): AirAttackGrab plays Execution_Attacker_Mage / Execution_Victim_Mage (or
--  anim_superhit_attacker / _victim) and AirGrabTimeline moves an actor every frame with VLerp(actor location -> the AirGrabLerp scene
--  component) + Actor:K2_SetActorLocation (no ground check). ThrowAttack ends in TeleportToLocation. When the grab point is below the
--  terrain surface (opponent knocked into a crater / slope / our voxel craters dig the ground away under him) the lerp puts the capsule
--  inside the ground: the player (or the opponent) is then under the map.
-- Guard (player + the grabbed / locked opponent): a grab window = a grab / execution / superhit / throw montage on the player's mesh +
--  M.AFTER s. In the window every M.MS ms: a downward trace from M.PROBE cm above the actor to its centre; ground found ABOVE the capsule
--  centre (+M.SLACK) = inside the terrain -> put on that surface (+ capsule half height), collision on, walking. A drop of more than
--  M.DROP cm below the last valid ground with no floor under him -> back to the last valid ground. Outside the window nothing is done
--  (flight, cliffs, caves untouched). Log: GRAB_GUARD rescued ..., GRAB_DIAG start/end lines (diagnostic, one per M.DIAG_EVERY s).
local M={MS=50,AFTER=3,PROBE=3000,SLACK=20,DROP=1500,DIAG_EVERY=.5,
 MONTAGES={'execution_attacker','execution_victim','superhit','throw','grab','takedown','finisher'}}
local S={win=0,last=nil,diagAt=0,inWin=false,rescues=0}
M.S=S
local function valid(o)if not o then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local v;pcall(function()v=o:GetPropertyValue(k)end);return v end
local function log(s)print('[GokuKameMenu] '..s..'\n')end
M.log=log
-- pure -------------------------------------------------------------------------------------------------------------------------------
function M.isGrab(name)name=tostring(name or''):lower();if name==''then return false end;for _,k in ipairs(M.MONTAGES)do if name:find(k,1,true)then return true end end;return false end
-- p = actor centre, half = capsule half height, top = Z of the first ground hit tracing down from p+PROBE to p (nil = none),
--  below = Z of ground under p (nil = none within the probe), last = last valid ground point {X,Y,Z = centre}
function M.decide(p,half,top,below,last)
 half=half or 90
 if top and top>p.Z+M.SLACK then return{X=p.X,Y=p.Y,Z=top+half+5},'inside'end
 if last and p.Z<last.Z-M.DROP and not below then return{X=last.X,Y=last.Y,Z=last.Z+5},'fell'end
 return nil
end
-- engine -----------------------------------------------------------------------------------------------------------------------------
local function loc(a)local l;pcall(function()local v=a:K2_GetActorLocation();l={X=v.X,Y=v.Y,Z=v.Z}end);return l end
local function half(a)local h;pcall(function()local c=a:GetPropertyValue('CapsuleComponent');h=c:GetScaledCapsuleHalfHeight()end);return(type(h)=='number'and h>0)and h or 90 end
local function trace(a,from,to)
 local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');if not valid(sys)then return nil end
 local hit={};local col={R=0,G=0,B=0,A=0};local z
 local ok,yes=pcall(function()return sys:LineTraceSingle(a,from,to,0,false,{a},0,hit,true,col,col,0)end)
 if ok and yes then pcall(function()local q=hit.ImpactPoint or hit.Location;z=q.Z end)end
 return z
end
M.trace=trace
local function montageName(a)
 local n;pcall(function()local mesh=a:GetPropertyValue('Mesh');local inst=mesh:GetAnimInstance();local m=inst:GetCurrentActiveMontage();if valid(m)then n=m:GetFName():ToString()end end);return n
end
local function walking(a)local mv=prop(a,'CharacterMovement');local m=valid(mv)and prop(mv,'MovementMode');return m==1 end
local function rescue(a,to,why,who)
 local from=loc(a)
 pcall(function()a:SetActorEnableCollision(true)end)
 pcall(function()a:K2_SetActorLocation(to,false,{},true)end)
 pcall(function()local mv=a:GetPropertyValue('CharacterMovement');mv:SetMovementMode(1,0)end)
 S.rescues=S.rescues+1
 log(string.format('GRAB_GUARD rescued %s (%s): Z %.0f -> %.0f at %.0f, %.0f',who,why,from and from.Z or 0,to.Z,to.X,to.Y))
end
function M.check(a,who,now)
 local p=loc(a);if not p then return end
 local h=half(a)
 local top=trace(a,{X=p.X,Y=p.Y,Z=p.Z+M.PROBE},{X=p.X,Y=p.Y,Z=p.Z})
 local below=trace(a,{X=p.X,Y=p.Y,Z=p.Z+10},{X=p.X,Y=p.Y,Z=p.Z-M.PROBE})
 if now>=S.diagAt then S.diagAt=now+M.DIAG_EVERY
  log(string.format('GRAB_DIAG %s Z=%.0f half=%.0f top=%s below=%s last=%s coll=%s',who,p.Z,h,top and string.format('%.0f',top)or'-',below and string.format('%.0f',below)or'-',
   (who=='player'and S.last)and string.format('%.0f',S.last.Z)or'-',tostring(prop(a,'bActorEnableCollision'))))end
 local to,why=M.decide(p,h,top,below,who=='player'and S.last or nil)
 if to then rescue(a,to,why,who)end
end
function M.step(pc,now)
 local pawn=valid(pc)and prop(pc,'Pawn');if not valid(pawn)then S.inWin=false;return end
 local ch=pawn -- walking: the ALS character; flying: the flight pawn (its own grab / throw montages)
 local name=montageName(ch)
 if M.isGrab(name)then if not S.inWin then S.diagAt=0;log('GRAB_DIAG start montage='..tostring(name))end;S.win=now+M.AFTER;S.inWin=true;S.name=name end
 if S.inWin and now>S.win then S.inWin=false;log('GRAB_DIAG end ('..tostring(S.name)..') rescues='..S.rescues)end
 if not S.inWin then -- outside a grab: remember the last valid ground of the player
  if walking(ch)and now>=(S.lastAt or 0)then S.lastAt=now+.25 -- walking AND a floor right under the feet (not inside the terrain)
   local p=loc(ch);if p then local h=half(ch);local b=trace(ch,{X=p.X,Y=p.Y,Z=p.Z+10},{X=p.X,Y=p.Y,Z=p.Z-h-60});local t=trace(ch,{X=p.X,Y=p.Y,Z=p.Z+M.PROBE},{X=p.X,Y=p.Y,Z=p.Z})
    if b and not(t and t>p.Z+M.SLACK)then S.last=p end end
  end
  return
 end
 M.check(ch,'player',now)
 local foe=prop(ch,'ClosestActor');if not valid(foe)then foe=prop(ch,'LockedOnEnemy')end
 if valid(foe)and foe~=ch then pcall(M.check,foe,'opponent',now)end
end
local okT,Travel=pcall(require,'goku_travel_guard')
if okT and type(Travel)=='table'and Travel.loop and not M.NO_LOOP then
 local okH,helpers=pcall(require,'UEHelpers')
 Travel.listen(function()S.inWin=false;S.last=nil end)
 Travel.loop(M.MS,function()local ok,why=pcall(function()M.step(okH and helpers.GetPlayerController()or nil,os.clock())end);if not ok and not S.err then S.err=true;log('GRAB_GUARD '..tostring(why))end end)
end
return M
