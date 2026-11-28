-- Claude 2026-11-06 job 1355 (user): COMPANION_DR - damage reduction for the DB characters spawned from the Numpad 3 menu (friends
-- and enemies alike). Two menu values per spawn: HASAR AZALTMA N % (0 .. cap) and SINIR X % (presets 50 .. 99.999999, free input).
-- Effective DR = min(passive + N, X); passive = the character's own CURRENT form passive (Broly ladder, Kale / Kefla ladder from
-- goku_form_passives, same table the player uses), read again on every sample so form changes follow at once.
-- F1 / P vanilla mode (_G.GokuVanilla): min(N, X), no mod passive.
-- Works like the player's BROLY_PASSIVE refund in main.lua: every companion tick the health loss since the last sample (same form,
-- same max health) is refunded down to (1 - DR) of it; percent maths in doubles ((100 - X) / 100), so X = 99.999999 keeps 1e-8 of a
-- hit (a float health may round that to 0 - accepted). Our own beams / rush / duo hits are reduced at the source (goku_companion_skills
-- damage) and move the baseline, so they are never reduced twice and a one-shot from our beams is reduced before it can kill.
-- Last used values: Mods/GokuMod/companion_dr.txt ("N X").
-- job 1358 (user 22:27 'sanirim hasar azaltma calismadi'): the refund above came AFTER the hit and only for a companion that still
-- lived; the player's hits are ~1e16 x its health, so every hit was a one-shot and nothing was ever refunded (no 'COMPANION_DR <form>'
-- line in the 22:22-22:27 log). Now the reduction works BEFORE the hit for EVERY damage source (our beams / rush / combat skills in
-- GokuKameMenu, the game's own melee and skills, companion skills): the native health pool is kept at real health / keep (HealthMax and
-- Health x 1/keep, keep = (100 - DR) / 100 in doubles), so a hit of D removes D * keep of the real health, the bar ratio is unchanged and
-- the hit still kills when D * keep >= real health (honest maths: 2.3e28 x 1e-8 = 2.3e20 > 1e20 -> dies). M.pre returns 1 (no double
-- reduction), M.real gives the real health. Live values for GokuKameMenu's hit log: Mods/GokuMod/companion_dr_live.txt.
local M={FILE='Mods/GokuMod/companion_dr.txt',DEF_N=0,DEF_X=99,MAX_X=99.999999,
 STEPS_N={0,10,20,30,40,50,60,70,80,90,95,99,99.9,99.99,99.999999},
 CAPS={50,75,90,95,99,99.9,99.99,99.999999}}
local okP,FP=pcall(require,'goku_form_passives')
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function set(o,k,v)pcall(function()o:SetPropertyValue(k,v)end)end
local function close(a,b)return finite(a)and finite(b)and math.abs(a-b)<=math.max(1e-6,math.abs(b)*1e-6)end
-- "99,9" / "%99.9" / " 99.9 " -> 99.9 ; nil when not a number
function M.parse(s)
 if type(s)=='number'then return finite(s)and s or nil end
 if type(s)~='string'then return nil end
 local t=s:gsub('%%',''):gsub(',','.'):gsub('%s','');local v=tonumber(t);return finite(v)and v or nil
end
function M.fmt(v)
 v=tonumber(v)or 0;local s=string.format('%.6f',v):gsub('0+$',''):gsub('%.$','');if s=='-0'then s='0'end;return s
end
function M.clampX(x)x=M.parse(x);if not x then return nil end;return math.max(0,math.min(M.MAX_X,x))end
function M.clampN(n,x)n=M.parse(n);if not n then return nil end;return math.max(0,math.min(x or M.MAX_X,n))end
local saved
function M.load()
 if saved then return saved.n,saved.x end
 local n,x
 pcall(function()local f=io.open(M.FILE,'r');if f then local l=f:read('*l')or'';f:close();local a,b=l:match('^%s*(%S+)%s+(%S+)');n=M.parse(a);x=M.parse(b)end end)
 x=M.clampX(x)or M.DEF_X;n=M.clampN(n,x)or M.DEF_N;saved={n=n,x=x};return n,x
end
function M.save(n,x)
 x=M.clampX(x)or M.DEF_X;n=M.clampN(n,x)or M.DEF_N;saved={n=n,x=x}
 pcall(function()local f=io.open(M.FILE,'w');if f then f:write(string.format('%.10g %.10g',n,x));f:close()end end)
 return n,x
end
-- the form the companion shows now (OWN_<name> id -> <name>)
function M.formName(e)
 local h=e and e.hero;if not h then return nil end
 local id=(h.form=='trans'and h.trans and h.trans.id)or h.id
 return type(id)=='string'and(id:match('^OWN_(.+)$')or id)or nil
end
-- passive DR in percent (0 in vanilla mode)
function M.passive(e)
 if _G.GokuVanilla or not okP or type(FP)~='table'or type(FP.brolyReduction)~='function'then return 0 end
 local name=M.formName(e);if not name then return 0 end
 local ok,r=pcall(FP.brolyReduction,name);r=ok and tonumber(r)or 0
 return math.floor(math.max(0,r)*100*1e6+.5)/1e6
end
-- effective percent, passive, N, X
function M.effective(e)
 local h=e and e.hero or{}
 local x=M.clampX(h.drCap);local n=M.clampN(h.drN,x)
 if not x or not n then local dn,dx=M.load();x=x or dx;n=M.clampN(n or dn,x)end
 local p=M.passive(e)
 do local G=rawget(_G,'GokuHeroDRHook');if type(G)=='function'and not _G.GokuVanilla then local ok,a,b=pcall(G,e,p,n,x);if ok and type(a)=='number'and type(b)=='number'and a==a and b==b then p,n=math.max(0,a),math.max(0,b)end end end -- job 1398 hero passives (Soul Punisher strip, Cheelai)
 return math.min(p+n,x),p,n,x
end
-- share of a hit that still lands: (100 - pct) / 100, never below 0
function M.keep(e)local pct=M.effective(e);return math.max(0,(100-pct)/100),pct end
function M.describe(e)
 local pct,p,n,x=M.effective(e)
 return string.format('Hasar azaltma: %%%s (%s%%%s + %%%s, sinir %%%s)',M.fmt(pct),_G.GokuVanilla and'vanilla, pasif 'or'pasif ',M.fmt(p),M.fmt(n),M.fmt(x))
end
function M.toast(text,rgb,sec)
 pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(text..'|'..(rgb or'.4,.85,1')..'|'..tostring(sec or 4)..'\n');f:close()end end)
end
-- job 1358: native pool = real x scale (scale = 1 / keep, capped so the pool stays below NATIVE_MAX)
M.NATIVE_MAX=3.0e38;M.LIVE_FILE='Mods/GokuMod/companion_dr_live.txt';M.LOG_GAP=.5;M.LOG_MAX=60
local live,liveDirty,liveAt={},false,-1e9
local hitLogs=0
local function flushLive(now)
 for n,r in pairs(live)do if now-r.at>5 or now<r.at-5 then live[n]=nil;liveDirty=true end end
 if not liveDirty or(now-liveAt<.5 and now>=liveAt)then return end
 liveDirty=false;liveAt=now
 pcall(function()local f=io.open(M.LIVE_FILE,'w');if f then for n,r in pairs(live)do f:write(string.format('%s\t%.10g\t%.17g\t%s\n',n,r.pct,r.s,r.title))end;f:close()end end)
end
-- real health of a companion from a native value (nil-safe)
function M.real(e,v)local s=e and e.drS;if finite(v)and finite(s)and s>0 then return v/s end;return v end
function M.scaleOf(e)return(e and finite(e.drS)and e.drS>0)and e.drS or 1 end
local function writePool(a,hp,mx)
 set(a,'HealthMax',mx);set(a,'Health',hp)
 if mx<9e18 then set(a,'HealthMax64',math.floor(mx));set(a,'Health64',math.floor(math.max(0,hp)))end
 if hp>0 then pcall(function()a:HealthSet(false)end)end
end
local function title(e)return tostring(e.hero and e.hero.skin and e.hero.skin.title or M.formName(e)or'?')end
local function hitLog(e,log,now,force)
 local acc=e.drAcc;if not acc or not log then return end
 if not force and now-(e.drLogAt or -1e9)<M.LOG_GAP and now>=(e.drLogAt or -1e9)then return end
 e.drAcc=nil;e.drLogAt=now
 if hitLogs>=M.LOG_MAX and not acc.dead then if hitLogs==M.LOG_MAX then hitLogs=hitLogs+1;pcall(log,'COMPANION_DR hit: further hit lines not logged this session')end;return end
 hitLogs=hitLogs+1
 local s=acc.s;local line=string.format('COMPANION_DR hit sample %s -%s%%: %s%.6g -> %s%.6g hp %.6g%s',title(e),M.fmt(acc.pct),acc.dead and'>='or'',acc.d,acc.dead and'>='or'',acc.d/s,acc.hp,
  acc.n>1 and(' ('..acc.n..' samples)')or'')
 if acc.dead then line=line..string.format(' OLDU: azaltilmis vurus >= can %.6g (%%%s azaltma yetmedi)',acc.before,M.fmt(acc.pct))end
 pcall(log,line)
end
-- one sample for a living companion (called every companion tick before its health is used); keeps the native pool scaled, logs the
-- hits it measured, returns the REAL health
function M.tick(e,a,log)
 local hp=tonumber(prop(a,'Health'));local mx=tonumber(prop(a,'HealthMax'))
 if not finite(hp)or not finite(mx)or mx<=0 then return hp end
 local keep,pct=M.keep(e);do local bk=tonumber(e.balKeep);if bk and bk>0 and bk<1 then keep=keep*bk end end;do local ck=tonumber(e.cpKeep);if ck and ck>0 and ck<1 then keep=keep*ck end end;local form=M.formName(e);local now=os.clock() -- job 1455 GUC DENGESI: player hits limited
 if e.drForm and e.drForm~=form and e.drShown and math.abs((e.drShownPct or -1)-pct)>1e-9 then -- form change: show the new value once
  e.drShownPct=pct;M.toast(title(e)..' - '..M.describe(e))
 end
 e.drForm=form
 local s=e.drS;local realMax,realHp
 if finite(s)and s>0 and close(mx,e.drNMax)then
  realMax,realHp=mx/s,hp/s
  local last=e.drHp
  if finite(last)and hp<last then -- a hit since the last sample: native loss = the TRUE amount (at most the pool when it killed)
   local acc=e.drAcc or{d=0,n=0,s=s,pct=pct,before=last/s};acc.d=acc.d+(last-hp);acc.n=acc.n+1;acc.hp=math.max(0,realHp);acc.s=s;acc.pct=pct
   if hp<=0 then acc.dead=true end;e.drAcc=acc
  end
 else
  realMax,realHp=mx,hp;s=nil -- written by someone else (spawn / form / power / spar): these are real values
 end
 hitLog(e,log,now,hp<=0)
 if hp>0 then
  local want=(keep>0)and(1/keep)or 1
  if realMax*want>M.NATIVE_MAX then want=math.max(1,M.NATIVE_MAX/realMax)
   if not e.drCapLogged and log then e.drCapLogged=true;pcall(log,string.format('COMPANION_DR %s: health %.6g x %.6g would pass %.3g, scale capped at x%.6g (effective DR %%%s)',title(e),realMax,1/keep,M.NATIVE_MAX,want,M.fmt(100-100/want)))end
  end
  if not s or math.abs(want-s)>s*1e-9 then
   if math.abs(want-1)>1e-12 then
    writePool(a,realHp*want,realMax*want)
    local bm=tonumber(prop(a,'HealthMax'));local bh=tonumber(prop(a,'Health'))
    e.drNMax=finite(bm)and bm or realMax*want;hp=finite(bh)and bh or realHp*want
   elseif s then writePool(a,realHp,realMax);e.drNMax=tonumber(prop(a,'HealthMax'))or realMax;hp=tonumber(prop(a,'Health'))or realHp
   else e.drNMax=mx end
   if log and(e.drLoggedS==nil or math.abs(e.drLoggedS-want)>want*1e-9)then e.drLoggedS=want
    pcall(log,string.format('COMPANION_DR pool %s -%s%%: real hp %.6g / %.6g, native x%.10g = %.6g (a hit counts x%.10g)',title(e),M.fmt(pct),realHp,realMax,want,realMax*want,1/want))end
   e.drS=want;s=want
  end
 end
 e.drHp=hp
 local n=e.drName;if not n then local okN,x=pcall(function()return a:GetFullName()end);if okN and type(x)=='string'then n=x;e.drName=x end end -- Claude 2026-11-19 job 1548 COMPANION_PERF E: the name once per companion (was GetFullName every tick)
 if n then local r=live[n]
  if not r or r.pct~=pct or r.s~=(s or 1)then live[n]={pct=pct,s=s or 1,title=title(e),at=now};liveDirty=true else r.at=now end
 end
 flushLive(now)
 return M.real(e,hp)
end
-- job 1359 (log 22:46:46: an enemy GOKU - SSB vanished, no 'COMPANION_DR hit' line): goku_companions samples LIVING companions only,
-- so a hit that killed in one go never reached M.tick (Broly Full Power ~1e26 x keep 1e-4 = 1e22 > real hp 1e20). Called once on the
-- first tick a companion is found dead: the lethal hit from the last sample ('... OLDU'), or why it could not be measured.
function M.final(e,a,log)
 if not log or not e or e.drFinal then return end;e.drFinal=true
 local hp=tonumber(prop(a,'Health'));local mx=tonumber(prop(a,'HealthMax'));local s=e.drS;local last=e.drHp;local now=os.clock()
 local _,pct=M.keep(e)
 if finite(s)and s>0 and finite(last)and finite(hp)and hp<last and close(mx,e.drNMax)then
  local acc=e.drAcc or{d=0,n=0,s=s,pct=pct,before=last/s};acc.d=acc.d+(last-hp);acc.n=acc.n+1;acc.hp=math.max(0,hp/s);acc.s=s;acc.pct=pct
  acc.dead=true;e.drAcc=acc;hitLog(e,log,now,true);return
 end
 if e.drAcc then e.drAcc.dead=true;hitLog(e,log,now,true)end
 local function g(v)return finite(v)and string.format('%.6g',v)or'?'end
 pcall(log,string.format('COMPANION_DR hit sample %s -%s%%: OLDU, son vurus olculemedi (son can %s, simdi native %s / %s, olcek x%s, dead?=%s)',
  title(e),M.fmt(pct),finite(last)and g(M.real(e,last))or'?',g(hp),g(mx),finite(s)and g(s)or'-',tostring(prop(a,'dead?'))))
end
-- Claude 2026-11-14 job 1491 VIRTUAL_STATS: a companion's TRUE health / damage are Lua doubles computed like the player's (no clamp, at most
--  1e300); the game keeps min(virtual, NATIVE_MAX). k = virtual / game (1 below the cap). virtual(v) -> game value, virtual value, k;
--  vk(e) -> k health, k damage of the companion's CURRENT form; inFactor(target, attacker) = factor on a native hit amount: the attacker
--  companion's k damage / the target companion's k health (a nil side = 1: the player / an NPC are already on the uncapped scale).
M.VMAX=1e300
function M.virtual(v)v=tonumber(v)or 1;if v~=v then v=1 end;v=math.min(M.VMAX,math.max(1,v));local n=math.min(M.NATIVE_MAX,v);return n,v,v/n end
function M.vk(e)local st=e and e.hero and e.hero.stats;local k=tonumber(st and st.vk)or 1;local kd=tonumber(st and st.vdk)or 1
 if not(finite(k)and k>=1)then k=1 end;if not(finite(kd)and kd>=1)then kd=1 end;return k,kd end
function M.inFactor(target,attacker)local k=1;if target then k=M.vk(target)end;local kd=1;if attacker then local _,d=M.vk(attacker);kd=d end;return kd/k end
-- Claude 2026-11-14 job 1500 VIRTUAL_POLL: native hits (this UE4SS cannot hook HealthDecrease) are scaled AFTER the fact, every companion
--  tick: drop / k. Our own already scaled hits are recognised by the health they left (e.vExp in GokuMod, companion_vexpect.txt from
--  GokuKameMenu). A lethal native hit is estimated (est) and undone when drop / k would not have killed.
M.VEXP_FILE='Mods/GokuMod/companion_vexpect.txt';M.vLogs=0
local vexpRows,vexpAt={},-1e9
local function vexpRead()local now=os.clock();if now-vexpAt<.02 and now>=vexpAt then return vexpRows end;vexpAt=now
 local t={};pcall(function()local f=io.open(M.VEXP_FILE,'r');if not f then return end;for line in f:lines()do local n,v=line:match('^(.-)\t([^\t]+)');if n then t[n]=tonumber(v)end end;f:close()end)
 vexpRows=t;return t end
local function sameV(a,b)return finite(a)and finite(b)and math.abs(a-b)<=math.max(1e-6,math.abs(b)*1e-9)end
function M.vExpect(e,v)if e then e.vExp=tonumber(v)end end
-- pure: corrected game health after a native drop prev -> hp with health scale k (est = the estimated hit when it killed); nil = untouched
function M.vFix(prev,hp,k,est)
 if not(finite(prev)and finite(hp)and finite(k)and k>1 and hp<prev)then return nil end
 local drop=prev-math.max(0,hp);if hp<=0 and finite(est)and est>drop then drop=est end
 return math.max(0,prev-drop/k)
end
local function revive(e,a)
 set(a,'dead?',false);for _,k in ipairs({'IsDead','IsDead?','AIHealthEmpty'})do if prop(a,k)==true then set(a,k,false)end end
 pcall(function()a:ResetRagdoll()end);pcall(function()local m=prop(a,'Mesh');m:SetSimulatePhysics(false);m:GetAnimInstance():Montage_Stop(.1,nil)end)
 pcall(function()local c=prop(a,'CapsuleComponent');c:SetCollisionEnabled(3)end)
 pcall(function()local cm=prop(a,'CharacterMovement');if tonumber(prop(cm,'MovementMode'))==0 then cm:SetMovementMode(1,0)end end)
 pcall(function()a:SetLifeSpan(e.friend and 0 or 900)end);pcall(function()if e.controller and e.controller:IsValid()then e.controller:SetLifeSpan(e.friend and 0 or 900)
  local cur=a:GetController();if not(cur and cur:IsValid())then e.controller:Possess(a)end end end)
end
function M.vPoll(e,a,log,est)
 local k=M.vk(e);local hp=tonumber(prop(a,'Health'));local mx=tonumber(prop(a,'HealthMax'))
 if not(finite(hp)and finite(mx)and mx>0)then e.vHp=nil;return end
 local prev,pmx=e.vHp,e.vMx;e.vHp,e.vMx=hp,mx
 if k<=1 or not prev or not close(mx,pmx)or not(hp<prev)then e.vExp=nil;return end
 if e.vExp and sameV(hp,e.vExp)then e.vExp=nil;return end -- our own scaled hit (GokuMod)
 local okN,n=pcall(function()return a:GetFullName()end);if okN and n and sameV(hp,vexpRead()[n])then return end -- our own scaled hit (GokuKameMenu)
 local ev=nil;if hp<=0 and type(est)=='function'then local okE,v=pcall(est);if okE then ev=tonumber(v)end end
 local want=M.vFix(prev,hp,k,ev);if not want or want<=0 then return end -- lethal even on the virtual scale: the death stands
 local dead=hp<=0 or prop(a,'dead?')==true
 set(a,'Health',want);if mx<9e18 then set(a,'Health64',math.floor(want))end
 if dead then revive(e,a)end;pcall(function()a:HealthSet(false)end)
 e.vHp=want;e.drHp=nil
 if log and M.vLogs<40 then M.vLogs=M.vLogs+1;pcall(log,string.format('COMPANION_VIRTUAL native hit on %s: game -%.4g -> -%.4g (x1/%.4g)%s, health %.4g',title(e),prev-math.max(0,hp),prev-want,k,
  dead and string.format(' REVIVED (one-shot, estimated hit %.4g)',ev or(prev-math.max(0,hp)))or'',want))end
end
-- our own hits (beams / rush / duo) on a companion: factor for the amount + a callback (job 1358: the scaled pool already reduces every
-- hit -> 1; the old factor only before the first sample)
function M.pre(e)
 if e and finite(e.drS)and e.drS>0 then return 1,function()end end
 return M.keep(e),function()end
end
return M
