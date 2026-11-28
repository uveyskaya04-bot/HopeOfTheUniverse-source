-- Claude 2026-11-05 job 884 (user 14:11): DODGE watcher for AFTERIMAGE / COUNTER. Emits Hub event 'dodge' {source,target} when
--  * the UI/MUI auto dodge succeeds (Mods/GokuVisualPreview/instinct_stats.txt success count goes up), or
--  * PERFECT DODGE: the locked enemy (within 15 m) starts a new attack montage and in the next 0.8 s the player moves fast
--    (a burst to > 900 cm/s and +500 over its speed at the attack start: dash / step / boost) and loses no health.
-- Cheap: only the locked enemy is watched (one property read per tick); the stats file is read every 0.25 s.
local M={NEAR=1500,WINDOW=.8,SPEED=900,COOLDOWN=1.2}
local Hub,L
local lastSucc,fileAt=nil,0
local lastMontage,watch,lastEmit=nil,nil,-99
local SKIP={'hit','damage','dead','death','down','stun','react','knock','guard','idle','taunt','spawn','fly'}
function M.init(h,l)Hub,L=h,l end
function M.reset()watch=nil;lastMontage=nil end
local function emit(src,tgt,now)if now-lastEmit<M.COOLDOWN then return end;lastEmit=now;Hub.emit('dodge',{source=src,target=tgt,at=now});L.log('DODGE event '..src)end
local function montageName(a)
 local n;pcall(function()local m=L.prop(a,'Mesh'):GetAnimInstance():GetCurrentActiveMontage();if L.valid(m)then n=m:GetFName():ToString()end end);return n
end
local function attackLike(n)n=(n or''):lower();if n==''then return false end;for _,s in ipairs(SKIP)do if n:find(s,1,true)then return false end end;return true end
local function hpOf(owner)return tonumber(L.prop(owner,'HealthPlayer'))end
local function speed(pawn)local ok,v=pcall(function()local v=pawn:GetVelocity();return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)end);return ok and v or 0 end
function M.tick(c)
 if L.off('afterimage')and L.off('counter')then return end
 -- 1) UI / MUI auto dodge successes
 if c.now>=fileAt then fileAt=c.now+.25
  local f=io.open('Mods/GokuVisualPreview/instinct_stats.txt','r');local s=f and f:read('*l');if f then f:close()end
  local n=tonumber(s and s:match('^(%d+)'))
  if n then if lastSucc and n>lastSucc then emit('instinct',c.locked,c.now)end;lastSucc=n end
 end
 -- 2) perfect dodge against the locked enemy
 local t=c.locked;if not L.valid(t)then watch=nil;lastMontage=nil;return end
 local mn=montageName(t)
 if mn~=lastMontage then lastMontage=mn
  if attackLike(mn)then
   local ok,d=pcall(function()local P=c.pawn:K2_GetActorLocation();local q=t:K2_GetActorLocation();return math.sqrt((P.X-q.X)^2+(P.Y-q.Y)^2+(P.Z-q.Z)^2)end)
   if ok and d<=M.NEAR then watch={t0=c.now,hp=hpOf(c.owner),moved=false,target=t,name=mn,v0=speed(c.pawn)}end
  end
 end
 local w=watch;if not w then return end
 local hp=hpOf(c.owner);if hp and w.hp and hp<w.hp-1e-6 then watch=nil;return end -- got hit
 if not w.moved and speed(c.pawn)>=math.max(M.SPEED,w.v0+500)then w.moved=true end -- a burst, not steady flight
 if c.now-w.t0>=M.WINDOW then watch=nil;if w.moved then emit('perfect',w.target,c.now)end end
end
return M
