-- Claude 2026-11-21 job 2213 MERHAMET_BONUS (user: 'goku bu ayar acikken her affettigi kisi basina %1 guclenecek: gokunun kilitlendigi rakip
--  %11 caninin altina indiginde VS biter ve karakter oradan uzaklasirsa uygulanacak'; 'iyiligin siniri olmaz' = no total cap).
--  GokuMod state, 250 ms (started by goku_fun). Only while MERHAMET (Mods/GokuMod/mercy.txt) is ACIK or BOSSLAR HARIC.
--  A SPARE: the player's lock target (LockONActor, not a Numpad 3 companion / training dummy; a boss never in BOSSLAR HARIC) is seen
--  alive under 11 % of its max health -> armed. Counted when, still alive, the VS is over (GokuKameMenu goku_fight fight_state.txt '0',
--  i.e. no fight signal for its 12 s) AND the player is more than 30 m away, or the target leaves the world alive after the VS ended.
--  Death (health <= 0 / dead flags) cancels it. One actor once per session; at most 5 spares a minute (more wait, nothing is lost).
--  Each spare = +1 % power, additive: x(1 + 0.01 n), no cap (only the float guard 1e12 like Zenkai); _G.GokuMercyPower is multiplied in
--  by goku_fun refreshPower with Zenkai / treasure / quest / Shenron, so health, ki and damage follow. Count: Mods/GokuMod/mercy_power.txt
--  (line 1 = n) - per save (job 2181 list), reset with ILERLEMEYI SIFIRLA / Dimensional Reset. Log 'MERCY spared <class> n=<n> bonus=+<x>%'.
local M={MODE_FILE='Mods/GokuMod/mercy.txt',FILE='Mods/GokuMod/mercy_power.txt',FIGHT='Mods/GokuKameMenu/fight_state.txt',
 ARM=.25,ARM_MIN=.01,AWAY=3000,PER_MIN=5,STEP=.01,CAP=1e12,TICK=.25}
local function valid(o)if o==nil then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
local function fname(a)local ok,n=pcall(function()return a:GetFullName()end);return ok and n or''end
local function tagged(a,t)local ok,v=pcall(function()return a:ActorHasTag(FName(t))end);return ok and v==true end
local function loc(a)local ok,v=pcall(function()return a:K2_GetActorLocation()end);if ok and v and finite(v.X)then return{X=v.X,Y=v.Y,Z=v.Z}end end
local function line(p)local ok,v=pcall(function()local f=io.open(p,'r');if not f then return nil end;local t=f:read('*l');f:close();return t end);return ok and v or nil end
-- ---------------------------------------------------------------- pure (mock tested)
function M.parseMode(s)s=tostring(s or''):lower();if s:match('^%s*noboss')or s:match('^%s*boss')then return'noboss'end;if s:match('^%s*on')then return'on'end;return'off'end
function M.factor(n)n=tonumber(n)or 0;if not finite(n)or n<0 then n=0 end;return math.min(M.CAP,1+M.STEP*math.floor(n))end
function M.pct(n)n=tonumber(n)or 0;if not finite(n)or n<0 then n=0 end;return math.floor(n)end
-- Claude 2026-11-22 job 2216 MERHAMET_FIX (user: '%11 alti cok zor'): a spare counts when the locked enemy is left alive between 1 % and 25 % of its max health (both
--  inclusive) when the VS ends and the player is 30 m away; MERHAMET's floor stays 10 %, so with it on the window is 10-25 %.
function M.armable(hp,mx)hp,mx=tonumber(hp),tonumber(mx);return finite(hp)and finite(mx)and mx>0 and hp>0 and hp>=mx*M.ARM_MIN*(1-1e-12)and hp<=mx*M.ARM*(1+1e-12)end
-- rate guard: times = clock list of earlier spares -> true when one more is allowed now
function M.rateOk(times,now)local n=0;for _,t in ipairs(times or{})do if now-t<60 and now>=t then n=n+1 end end;return n<M.PER_MIN end
-- e = {alive=bool, gone=bool (left the world), fight=bool (VS on), far=bool (> AWAY)} -> 'spare' | 'cancel' | nil (wait)
function M.decide(e)
 if e.dead then return'cancel'end
 if e.gone then if e.alive and e.window~=false and not e.fight then return'spare'end;return'cancel'end
 if not e.fight and e.far then if e.window==false then return nil end;return'spare'end -- job 2216: outside 1-25 % at that moment: no spare (yet)
end
function M.fightOn(s)return tostring(s or''):match('^%s*1')~=nil end
-- ---------------------------------------------------------------- state / file
local S={armed={},spared={},times={},n=0,modeAt=-1e9,mode='off'}
M.state=S
function M.load()local n=tonumber((line(M.FILE)or''):match('^%s*(%d+)'))or 0;S.n=n;_G.GokuMercyPower=M.factor(n);return n end
function M.count()return S.n end
local function save()local f=io.open(M.FILE,'w');if f then f:write(string.format('%d\n',S.n));f:close();return true end;return false end
function M.mode(now)now=now or os.clock();if now-S.modeAt>=1 or now<S.modeAt then S.modeAt=now;S.mode=M.parseMode(line(M.MODE_FILE))end;return S.mode end
M.BOSS_FIELDS={'Boss?','Subboss?','Boss Music?','bIsBoss','IsBoss','bBoss','bIsRaidBoss'};M.BOSS_TAGS={'Boss','boss','BOSS','RaidBoss','MiniBoss','SubBoss'}
function M.isBoss(a)
 local okN,N=pcall(require,'goku_npc_power');if okN and type(N)=='table'and N.isBoss then local ok,v=pcall(N.isBoss,a);if ok then return v==true end end
 for _,k in ipairs(M.BOSS_FIELDS)do if prop(a,k)==true then return true end end
 for _,t in ipairs(M.BOSS_TAGS)do if tagged(a,t)then return true end end
 return(fname(a):match('^(%S+)')or''):lower():find('boss',1,true)~=nil
end
local function hp(a)
 local h=tonumber(prop(a,'HealthAI'));if finite(h)then return h,tonumber(prop(a,'HealthMaximumAI'))end
 h=tonumber(prop(a,'Health'));if finite(h)then return h,tonumber(prop(a,'HealthMax'))or tonumber(prop(a,'HealthMaximum'))or tonumber(prop(a,'MaxHealth'))end
end
local function isDead(a)return prop(a,'dead?')==true or prop(a,'IsDead?')==true or prop(a,'IsDead')==true or prop(a,'AIHealthEmpty')==true end
local function toast(s)local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(string.format('%s|%.2f,%.2f,%.2f|%d\n',s,1,.75,.85,5));f:close()end end
local log=function()end
-- Claude 2026-11-21 job 2214 MERHAMET_EXEMPT: story / quest / wave NPCs are never spared (goku_mercy_exempt, the same file in GokuKameMenu)
local exMod
function M.exempt(a)if exMod==nil then local ok,m=pcall(require,'goku_mercy_exempt');exMod=ok and type(m)=='table'and m or false;if exMod then exMod.log=function(s)log(s)end end end;return exMod and exMod.exempt(a)or false end
local function spare(e,now,why)
 S.n=S.n+1;S.times[#S.times+1]=now;S.spared[e.name]=true;save();_G.GokuMercyPower=M.factor(S.n)
 local cls=e.name:match('^(%S+)')or'?'
 log(string.format('MERCY spared %s n=%d bonus=+%d%% (%s)',cls,S.n,M.pct(S.n),why))
 toast(string.format('MERHAMET: bir rakibi affettin (+%%1 guc, toplam +%%%d)',M.pct(S.n)))
 if M.refresh then pcall(M.refresh)end
end
function M.tick(pc,pawn,owner,now)
 local mode=M.mode(now)
 if mode=='off'then S.armed={};return end
 -- arm: the lock target under 11 %
 local t=prop(owner,'LockONActor');if not valid(t)then t=prop(pawn,'LockONActor')end
 if valid(t)and not tagged(t,'GokuCompanion')and not tagged(t,'GokuDummy')then
  local n=fname(t)
  if n~=''and not S.spared[n]and not S.armed[n]and not(mode=='noboss'and M.isBoss(t))and not M.exempt(t)then -- job 2214
   local h,mx=hp(t);if M.armable(h,mx)and not isDead(t)then S.armed[n]={a=t,name=n,at=now};log('MERCY armed '..(n:match('^(%S+)')or'?')..string.format(' at %.1f %%',h/mx*100))end
  end
 end
 if next(S.armed)==nil then return end
 local fightOn=M.fightOn(line(M.FIGHT));local P=loc(pawn)
 for n,e in pairs(S.armed)do
  local st={fight=fightOn}
  if mode=='noboss'and valid(e.a)and M.isBoss(e.a)then S.armed[n]=nil
  else
   if not valid(e.a)or e.a:IsActorBeingDestroyed()then st.gone=true;st.alive=e.alive==true;st.window=e.window
   else local h,mx=hp(e.a);st.dead=isDead(e.a)or not(finite(h)and h>0);e.alive=not st.dead;e.window=M.armable(h,mx);st.window=e.window
    local q=loc(e.a);st.far=P~=nil and q~=nil and((P.X-q.X)^2+(P.Y-q.Y)^2+(P.Z-q.Z)^2)>M.AWAY*M.AWAY end
   local d=M.decide(st)
   if d=='cancel'then S.armed[n]=nil;log('MERCY cancelled '..(n:match('^(%S+)')or'?')..(st.dead and' (died)'or' (gone during the fight)'))
   elseif d=='spare'then if M.rateOk(S.times,now)then S.armed[n]=nil;spare(e,now,st.gone and'left the world'or'far away')end end
  end
 end
end
function M.start(ctx)
 log=ctx.log or log;M.refresh=ctx.refresh;M.load()
 pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then S.armed={};M.load();if M.refresh then pcall(M.refresh)end end end)end) -- job 2181 per save
 local Travel=ctx.Travel or require('goku_travel_guard')
 Travel.listen(function()for n,e in pairs(S.armed)do e.a=nil end end) -- map change: an armed actor left with the level counts only if the VS had ended (gone + alive)
 log(string.format('MERCY bonus ready: %d spared (+%d %%)',S.n,M.pct(S.n)))
 return M
end
return M
