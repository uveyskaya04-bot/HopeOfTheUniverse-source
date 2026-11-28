-- Claude 2026-11-05 job 760 BEAM_CLASH (user 23:59 'isinlar carpisiyor ama biri digerini itmiyor'): rough v1. While our beam fires
-- (goku_beam_state.phase=='fire', set by kamehameha_engine) and the compared / locked enemy (goku_tempo.comparison.actor) is within
-- 80 m in front of us and plays a beam-like montage, a 4 s clash starts: mash the LEFT MOUSE button. 12 presses (or our power >= 2x)
-- wins: the enemy loses 30 % of its max health through the same native damage path as the beam (kamehameha_mana.damage).
-- Cooldown 20 s. Off: Mods/GokuKameMenu/beam_clash.txt = off.
local M={FILE='Mods/GokuKameMenu/beam_clash.txt',RANGE=8000,SECONDS=4,PRESSES=12,COOLDOWN=20,DAMAGE=.3,
 PATTERN={'beam','blast','ray','kame','wave','laser','cannon'}}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local log=function()end
local clash,coolUntil,offCheck,off=nil,0,-99,false
local mana
local function toast(t,c,s)pcall(function()require('goku_toast').push(t,c,s)end)end
function M.beamLike(name)
 name=(name or''):lower()
 for _,p in ipairs(M.PATTERN)do if name:find(p,1,true)then return true end end
 return false
end
local function montageOf(a)
 local mesh=prop(a,'Mesh');if not valid(mesh)then return end
 local inst=mesh:GetAnimInstance();if not valid(inst)then return end
 local m=inst:GetCurrentActiveMontage();if not valid(m)then return end
 return m:GetFName():ToString()
end
local function inFront(me,a)
 local p=me:K2_GetActorLocation();local q=a:K2_GetActorLocation()
 local dx,dy,dz=q.X-p.X,q.Y-p.Y,q.Z-p.Z;local d=math.sqrt(dx*dx+dy*dy+dz*dz)
 if d>M.RANGE or d<1 then return false end
 local f=me:GetActorForwardVector();return (f.X*dx+f.Y*dy+f.Z*dz)/d>.5
end
local function maxHealth(a)
 for _,k in ipairs({'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})do local v=prop(a,k);if finite(v)and v>0 then return v end end
end
local function pressed(pc)local ok,v=pcall(function()return pc:IsInputKeyDown({KeyName=FName('LeftMouseButton')})end);return ok and v==true end
local function resolve(now)
 local c=clash;clash=nil;coolUntil=now+M.COOLDOWN
 local win=c.presses>=M.PRESSES or c.auto
 log(string.format('BEAM_CLASH end presses=%d auto=%s win=%s',c.presses,tostring(c.auto),tostring(win)))
 if not win then toast('RAKIP USTUN GELDI',{R=1,G=.4,B=.3},3);return end
 local a=c.target
 if valid(a)and not a:IsActorBeingDestroyed()then
  mana=mana or require('kamehameha_mana').new(log)
  local amount=(maxHealth(a)or c.hp0 or 0)*M.DAMAGE
  local ok,loss,route=pcall(mana.damage,{},a,amount)
  log('BEAM_CLASH damage '..tostring(ok)..' loss='..tostring(loss)..' route='..tostring(route))
 end
 toast('ISINI GERI ITTIN!',{R=.4,G=1,B=.5},3)
end
local function tick()
 local now=os.clock()
 if now-offCheck>3 then offCheck=now;local f=io.open(M.FILE,'r');off=false;if f then off=((f:read('*l')or''):match('off'))~=nil;f:close()end end
 local S=package.loaded['goku_beam_state'];local T=package.loaded['goku_tempo']
 if clash then
  if valid(clash.pc)then local p=pressed(clash.pc);if p and not clash.was then clash.presses=clash.presses+1 end;clash.was=p end
  if now>=clash.untilT or not(S and S.phase=='fire')then resolve(now)end
  return
 end
 if off or now<coolUntil or not(S and S.phase=='fire'and S.owner)then return end
 local c=T and T.comparison;local a=c and c.actor;local me=S.owner.actor;local pc=S.owner.pc
 if not(valid(a)and valid(me)and valid(pc))then return end
 if not inFront(me,a)then return end
 local name=montageOf(a);if not M.beamLike(name)then return end
 clash={target=a,pc=pc,untilT=now+M.SECONDS,presses=0,was=pressed(pc),auto=finite(c.player)and finite(c.enemy)and c.player>=2*c.enemy,hp0=prop(a,'Health')or prop(a,'HealthAI')}
 log('BEAM_CLASH start vs '..a:GetFName():ToString()..' montage='..tostring(name))
 toast('ISIN CARPISMASI! SOL TIKA HIZLI BAS',{R=1,G=.85,B=.2},M.SECONDS)
end
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 require('goku_travel_guard').loop(50,function()local ok,why=pcall(tick);if not ok then clash=nil;log('BEAM_CLASH tick: '..tostring(why))end end)
end
return M
