-- Claude 2026-11-05 job 885 (user 14:11, idea 'Kacis + karsi saldiri zinciri'): after a dodge (goku_cs_dodge) with an enemy locked within
-- 25 m: short slow motion (world x0.3 for 0.6 s) and 1.2 s to press Alt+4 -> you appear behind that enemy, face it and land a heavy blow
-- (the strike clip of the hero's chosen RUSH ATTACK, 8 rush units, knock-back). Cooldown 3 s. Off: Mods/GokuKameMenu/combat_counter.txt = off.
local M={RANGE=2500,SLOW=.3,SLOW_TIME=.6,WINDOW=1.2,COOLDOWN=3,UNITS=8,BEHIND=220}
local Hub,L
local open,lastAt=nil,-99
function M.init(h,l)Hub,L=h,l end
function M.reset()open=nil end
M.on={}
function M.on.dodge(d)
 if L.off('counter')then return end
 local c=Hub.ctx;if not c then return end
 local now=os.clock();if now-lastAt<M.COOLDOWN then return end
 local t=L.valid(d.target)and d.target or c.locked;if not L.valid(t)then return end
 local ok,dist=pcall(function()local P=c.pawn:K2_GetActorLocation();local q=t:K2_GetActorLocation();return math.sqrt((P.X-q.X)^2+(P.Y-q.Y)^2+(P.Z-q.Z)^2)end)
 if not ok or dist>M.RANGE then return end
 open={target=t,untilAt=now+M.WINDOW}
 L.slowmo(c.pc,M.SLOW,M.SLOW_TIME)
 L.toast('KARSI SALDIRI: Alt+4','1,.5,.2',1.2)
end
local function strikeClip(c)
 local ok,R=pcall(require,'goku_rush');if not ok then return end
 pcall(R.preload)
 local id=c.hero and R.selected(c.hero);local def=id and R.data.skills[id];if not def or not def.HT then return end
 local mesh=L.prop(c.pawn,'Mesh');if not L.valid(mesh)then return end;local kind=L.kindOf(mesh)
 local a=L.find(R.ROOT..'/Animations/'..kind..'/'..def.HT.a..'.'..def.HT.a,'AnimSequence')
 if a then L.playClip(mesh,a,kind,def.HT.r or 1,1)end
end
function M.tick(c)
 local o=open;if not o then return end
 if c.now>o.untilAt or not L.valid(o.target)then open=nil;return end
 if not c.altEdge[4]or c.menu then return end
 open=nil;lastAt=c.now;L.slowTick(true)
 local t=o.target
 local ok,why=pcall(function()
  local q=t:K2_GetActorLocation();local F=t:GetActorForwardVector()
  local dest=L.vec(q.X-F.X*M.BEHIND,q.Y-F.Y*M.BEHIND,q.Z)
  c.pawn:K2_SetActorLocation(dest,false,{},true)
  L.face(c.pawn,q)
 end)
 if not ok then L.log('COUNTER teleport '..tostring(why))end
 strikeClip(c)
 local amount=L.unit(c.pawn)*M.UNITS;L.damage(t,amount);L.push(c.pawn,t,2600,.25)
 L.flash(c.pc,1,.85,.6,.25)
 L.toast('KARSI SALDIRI!','1,.5,.2',1.5)
 L.log(string.format('COUNTER hit dmg=%.3g',amount))
end
-- Claude 2026-11-07 job 1397 HERO_PASSIVES2 Gogeta KUSURSUZ FUZYON: the same teleport-behind strike, started at once (no window, no key,
-- not tied to the shelved Alt+4 switch); called by goku_cs_hero2 after goku_instinct dodged the first hit of a fight
function M.instant(c,t)
 if not(c and L and L.valid(t)and L.valid(c.pawn))then return false end
 open=nil;lastAt=c.now
 local ok,why=pcall(function()local q=t:K2_GetActorLocation();local F=t:GetActorForwardVector();c.pawn:K2_SetActorLocation(L.vec(q.X-F.X*M.BEHIND,q.Y-F.Y*M.BEHIND,q.Z),false,{},true);L.face(c.pawn,q)end)
 if not ok then L.log('COUNTER instant teleport '..tostring(why))end
 pcall(strikeClip,c)
 local amount=L.unit(c.pawn)*M.UNITS;L.damage(t,amount);L.push(c.pawn,t,2600,.25);L.flash(c.pc,1,.85,.6,.25)
 L.log(string.format('COUNTER instant (job 1397 Gogeta KUSURSUZ FUZYON) dmg=%.3g',amount))
 return true
end
return M
