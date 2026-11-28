-- Claude 2026-11-21 job 2213 MERHAMET (user: 'Merhamet (bundan daha iyisin <3): Goku kimseyi canini %10 altina dusurmez / sadece bosslarda
--  gecersiz / kapali'). AYARLAR > OYNANIS > DOVUS row MERHAMET: KAPALI / ACIK / BOSSLAR HARIC = Mods/GokuMod/mercy.txt (off | on | noboss,
--  no file = KAPALI). A GLOBAL setting (not in the job 2181 per-save list). GokuKameMenu state; COMBAT_SKILLS feature (50 ms hub tick).
--  ACIK: damage of the player's hero never takes an enemy under 10 % of its max health. BOSSLAR HARIC: the same, bosses (goku_npc_power
--  isBoss signals) are hit / killed normally. KAPALI: nothing here runs (every entry returns at once, amounts untouched).
--  * Lua damage (every skill / beam / explosion / rush / punch tier / finisher / clash / DBSZ heavy / Genkidama ... = kamehameha_mana
--    api.damage): M.gate cuts the hit to (health - 10 % floor) AFTER the x2 ki / hero beam factors. At / under the floor a hit does no damage
--    but still sends the native hit notification (ALS HealthAIDecrease(0) with exact health restore, Dajir HealthSet(false)): hit reaction.
--    An enemy already under 10 % from another cause takes nothing more from us (it is never healed either).
--    Attacker context: goku_cs_punch wraps the punches of Numpad 3 companions in M.otherBegin / otherEnd (their area hits, orbit defeats),
--    so only the player's own hits are cut. Companion beams / rush / skills run in GokuMod (own damage route): never touched.
--  * native hits (vanilla melee / ki blasts / staff / sword / game skills - Blueprint code, no hooks in this UE4SS):
--    ALS NPCs (HealthAI): job 2210-2212 bytecode: HealthAIDecrease only marks AIHealthEmpty under 0; the projectile route decides death
--      0.3 s later (Delay -> HealthAI > 0 ?). Ledger: a drop caused by the player that crosses the floor is put back to
--      min(health before, floor) at once (16 ms loop while such an enemy is near), AIHealthEmpty cleared.
--    Dajir NPCs (Health): death is synchronous (Health <= 0 -> CheckDead in the hit), but HealthDecrease honours 'Invincible'. An enemy whose
--      health is within one estimated player hit of the floor (3 x the player's best native damage stat) is held Invincible while the player
--      is within 30 m; the player's melee moves on it are re-applied through Lua (owner MeleeDamage, x2 heavy, cut to the floor).
--      Invincible is only set where it was false and restored exactly (a Blueprint that clears it itself takes it back: not touched again).
--    Insect NPCs (Health): ledger like ALS.
--    Attribution: a drop is the player's unless a Numpad 3 companion attacked within 0.6 s and stands closer to the target than the player.
--  Logs: MERCY ... (at most 60 lines a session).
local M={FILE='Mods/GokuMod/mercy.txt',FLOOR=.10,MODES={'off','on','noboss'},CACHE=1,
 RANGE=6000,HOLD_R=3000,HIT_R=600,EST_K=3,SCAN=1,MAX=32,WIN=.6}
M.TEXT={off='MERHAMET: KAPALI',on='MERHAMET: ACIK',noboss='MERHAMET: BOSSLAR HARIC'}
local function valid(o)if o==nil then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function set(o,k,v)return pcall(function()o:SetPropertyValue(k,v)end)end
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
local function fname(a)local ok,n=pcall(function()return a:GetFullName()end);return ok and n or''end
local function tagged(a,t)local ok,v=pcall(function()return a:ActorHasTag(FName(t))end);return ok and v==true end
local function loc(a)local ok,v=pcall(function()return a:K2_GetActorLocation()end);if ok and v and finite(v.X)then return{X=v.X,Y=v.Y,Z=v.Z}end end
local function d2(a,b)return(a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2 end
local logN=0
function M.log(s)if logN>=60 then return end;logN=logN+1;local f=rawget(_G,'GokuMercyLog')or M.logger;if f then pcall(f,s..(logN==60 and' (son MERCY satiri)'or''))end end
-- ---------------------------------------------------------------- pure rules (mock tested)
function M.parse(s)
 s=tostring(s or''):lower()
 if s:match('^%s*noboss')or s:match('^%s*boss')then return'noboss'end
 if s:match('^%s*on')then return'on'end
 return'off'
end
function M.next(m)for i,v in ipairs(M.MODES)do if v==m then return M.MODES[i%#M.MODES+1]end end;return'on'end
-- the most a hit of ours may take: health - floor (never < 0); nil = unknown health (hit unchanged)
function M.room(hp,mx,k)
 hp,mx=tonumber(hp),tonumber(mx)
 if not(finite(hp)and finite(mx)and mx>0)then return nil end
 return math.max(0,hp-mx*(tonumber(k)or M.FLOOR))
end
function M.clamp(amount,hp,mx,k)
 local r=M.room(hp,mx,k);if r==nil then return amount end
 if amount~=amount then return r end
 return math.min(amount,r)
end
-- ledger: health before / now of a drop caused by us -> health to write back (nil = fine): never below min(before, floor)
function M.ledger(before,now,mx,k)
 before,now,mx=tonumber(before),tonumber(now),tonumber(mx)
 if not(finite(before)and finite(now)and finite(mx)and mx>0)or now>=before then return nil end
 local keep=math.min(before,mx*(tonumber(k)or M.FLOOR))
 if now<keep then return keep end
end
-- Dajir hold band: health within one estimated hit of the floor
function M.inBand(hp,mx,est,k)
 hp,mx,est=tonumber(hp),tonumber(mx),tonumber(est)or 0
 if not(finite(hp)and finite(mx)and mx>0)then return false end
 if not finite(est)then est=math.huge end
 return hp-mx*(tonumber(k)or M.FLOOR)<=est*M.EST_K
end
-- attribution: player / companion distances (cm^2, nil = none) + companion attacked recently
function M.byPlayer(pd2,cd2,compRecent)
 if compRecent and cd2 and(not pd2 or cd2<pd2)then return false end
 return true
end
-- ---------------------------------------------------------------- setting
local cache={at=-1e9,mode='off'}
function M.read()local ok,v=pcall(function()local f=io.open(M.FILE,'r');if not f then return nil end;local t=f:read('*l');f:close();return t end);return M.parse(ok and v or nil)end
function M.mode()
 local now=os.clock();if now-cache.at<M.CACHE and now>=cache.at then return cache.mode end
 cache.at=now;cache.mode=M.read();return cache.mode
end
function M.invalidate()cache.at=-1e9 end
-- same signals as GokuMod goku_npc_power.isBoss (other Lua state)
M.BOSS_FIELDS={'Boss?','Subboss?','Boss Music?','bIsBoss','IsBoss','bBoss','bIsRaidBoss'}
M.BOSS_TAGS={'Boss','boss','BOSS','RaidBoss','MiniBoss','SubBoss'}
function M.isBoss(a)
 for _,k in ipairs(M.BOSS_FIELDS)do if prop(a,k)==true then return true end end
 for _,t in ipairs(M.BOSS_TAGS)do if tagged(a,t)then return true end end
 local c=fname(a):match('^(%S+)')or'';return c:lower():find('boss',1,true)~=nil
end
M.ctx=0
function M.otherBegin()M.ctx=M.ctx+1 end
function M.otherEnd()M.ctx=math.max(0,M.ctx-1)end
function M.other(fn,...)M.otherBegin();local r=table.pack(pcall(fn,...));M.otherEnd();if not r[1]then error(r[2],0)end;return table.unpack(r,2,r.n)end
-- Claude 2026-11-21 job 2214 MERHAMET_EXEMPT: story / quest / wave NPCs are never protected (goku_mercy_exempt, the same file in GokuMod)
local exMod
function M.ex()if exMod==nil then local ok,m=pcall(require,'goku_mercy_exempt');exMod=ok and type(m)=='table'and m or false;if exMod then exMod.log=function(s)M.log(s)end end end;return exMod or nil end
-- does mercy protect this target from the player right now?
-- Claude 2026-11-22 job 2216 MERHAMET_FIX PERF (COMBAT_PERF 22.11: mercy 117-265 ms / min): the exemption and boss answer is read once per actor (full name), the
--  companion / dummy tags stay live (our own tags can come after the spawn); the scan measures the distance before any of it.
local static,staticN={},0
function M.static(a)local n=fname(a);local s=static[n];if s then return s end
 if staticN>=3000 then static={};staticN=0 end
 local Ex=M.ex();s={exempt=Ex~=nil and Ex.exempt(a)==true,boss=M.isBoss(a)};static[n]=s;staticN=staticN+1;return s end
function M.staticReset()static={};staticN=0 end
function M.applies(a,mode)
 mode=mode or M.mode();if mode=='off'or not valid(a)then return false end
 if tagged(a,'GokuCompanion')or tagged(a,'GokuDummy')then return false end
 local s=M.static(a);if s.exempt then return false end -- job 2214: story / quest / wave NPC -> normal damage, can die (job 2216: cached)
 if mode=='noboss'and s.boss then return false end
 return true
end
local paths={ALS='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C',
 Dajir='/Game/AdvancedLocomotionV3/Blueprints/Dajir_Character.Dajir_Character_C',Insect='/Game/AdvancedLocomotionV3/Blueprints/Insect_Character.Insect_Character_C'}
local classes={}
function M.kind(a)
 if not valid(a)then return end
 for _,k in ipairs({'Dajir','Insect','ALS'})do
  if not valid(classes[k])then local ok,c=pcall(StaticFindObject,paths[k]);classes[k]=ok and c or nil end
  local ok,yes=pcall(function()return valid(classes[k])and a:IsA(classes[k])end);if ok and yes then return k end
 end
end
function M.health(a,kind)
 kind=kind or M.kind(a)
 if kind=='ALS'then return tonumber(prop(a,'HealthAI')),tonumber(prop(a,'HealthMaximumAI')),'HealthAI'end
 if kind=='Dajir'or kind=='Insect'then return tonumber(prop(a,'Health')),tonumber(prop(a,'HealthMax'))or tonumber(prop(a,'HealthMaximum'))or tonumber(prop(a,'MaxHealth')),'Health'end
end
-- ---------------------------------------------------------------- Lua damage gate (kamehameha_mana api.damage)
-- -> nil (unchanged) | 'cut', amount | 'spared', health  (spared: no damage, hit notification sent)
M.held={} -- full name -> hold record (Dajir Invincible held by us)
function M.heldBy(a)local r=M.held[fname(a)];return r~=nil and r.set==true end
function M.gate(target,amount,options,kind)
 if M.ctx>0 then return nil end
 local mode=M.mode();if mode=='off'then return nil end
 if not M.applies(target,mode)then return nil end
 local hp,mx=M.health(target,kind)
 local room=M.room(hp,mx);if room==nil or not(hp>0)then return nil end -- dead / empty: the raw route refuses it as before
 if amount<=room then return nil end
 M.touch(target)
 if room>0 then if(M.cutN or 0)<20 then M.cutN=(M.cutN or 0)+1;M.log(string.format('MERCY hit cut %.6g -> %.6g (%s, floor %.6g)',amount,room,fname(target):match('^(%S+)')or'?',mx*M.FLOOR))end;return'cut',room end
 kind=kind or M.kind(target)
 if kind=='ALS'then
  if prop(target,'CannotCrush')==true and not(options and(options.explosion or options.pierce))then return nil end
  pcall(function()target:HealthAIDecrease(0)end) -- hit reaction; CriticalStun(0) takes 1 point: restored exactly
  if valid(target)then set(target,'HealthAI',hp)end
 elseif kind=='Dajir'then pcall(function()target:HealthSet(false)end)end
 if(M.spN or 0)<20 then M.spN=(M.spN or 0)+1;M.log('MERCY hit spared ('..(fname(target):match('^(%S+)')or'?')..' at / under 10 %)')end
 return'spared',hp
end
-- ---------------------------------------------------------------- native guard (hub tick + 16 ms ledger loop)
local S={t={},scanAt=-1e9,rec={sig=nil},fast=false,lastMode='off'}
M.state=S
function M.touch(a)local n=fname(a);if n~=''and not S.t[n]then S.t[n]={a=a,name=n}end end
local function release(r,why)
 if r and r.set and valid(r.a)then
  if prop(r.a,'Invincible')==true then set(r.a,'Invincible',r.inv0==true)end
 end
 if r then r.set=false end
end
function M.releaseAll(why)
 local n=0;for k,r in pairs(M.held)do if r.set then n=n+1 end;release(r,why)end;M.held={}
 if n>0 then M.log('MERCY hold released x'..n..' ('..tostring(why)..')')end
end
local function hold(e)
 local r=M.held[e.name];if r and(r.bp or r.set)then return end
 local iv=prop(e.a,'Invincible');if iv==nil then return end
 if iv==true then M.held[e.name]={a=e.a,bp=true};return end -- the Blueprint's own invincibility: never touched
 if set(e.a,'Invincible',true)then M.held[e.name]={a=e.a,set=true,inv0=false}end
end
local function unhold(name,why)local r=M.held[name];if r then release(r,why);M.held[name]=nil end end
local function bestNative(owner,pawn)
 local b=0
 for _,o in ipairs({owner,pawn})do if valid(o)then for _,k in ipairs({'MeleeDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','BeamDamage','ExtinctionDamage'})do
  local v=tonumber(prop(o,k));if finite(v)and v>b then b=v end end end end
 return b
end
-- player melee montage edge (same words as goku_cs_punch classify)
local function montage(a)local ok,n=pcall(function()local m=prop(a,'Mesh');local ai=m:GetAnimInstance();local x=ai:GetCurrentActiveMontage();if not valid(x)then return nil end;return x:GetFName():ToString()end);if ok then return n end end
local function classify(n)local P=package.loaded['goku_cs_punch'];if P and P.classify then local ok,c=pcall(P.classify,n);if ok then return c end end
 n=tostring(n or''):lower();if n:find('heavy',1,true)or n:find('kick',1,true)then return'heavy'end;if n:find('attack',1,true)or n:find('punch',1,true)or n:find('combo',1,true)then return'attack'end end
local function compsRecent(now)
 local P=package.loaded['goku_cs_punch'];local out={}
 if P and P.state and P.state.attackers then for k,r in pairs(P.state.attackers)do if not r.player and r.lastAttack and now-r.lastAttack<=M.WIN and now>=r.lastAttack then
  for _,a in ipairs(r.actors or{})do local p=loc(a);if p then out[#out+1]=p end end end end end
 return out
end
local function attribution(q,P,comps)
 if not q then return true end
 local pd=P and d2(P,q);local cd
 for _,c in ipairs(comps)do local x=d2(c,q);if not cd or x<cd then cd=x end end
 return M.byPlayer(pd,cd,#comps>0)
end
local function dead(e)
 if e.kind=='ALS'then return prop(e.a,'IsDead?')==true end
 return prop(e.a,'dead?')==true
end
local function ledgerStep(ctx,now)
 local P=ctx and ctx.pawn and loc(ctx.pawn);local comps=nil;local any=false
 for n,e in pairs(S.t)do
  if e.kind~='Dajir'and valid(e.a)and not e.a:IsActorBeingDestroyed()then
   any=true
   local hp,mx,key=M.health(e.a,e.kind)
   if finite(hp)and finite(mx)and mx>0 then
    if e.last and hp<e.last and not dead(e)then
     comps=comps or compsRecent(now)
     if attribution(loc(e.a),P,comps)then
      local fix=M.ledger(e.last,hp,mx)
      if fix then set(e.a,key,fix);if e.kind=='ALS'then set(e.a,'AIHealthEmpty',false)elseif e.kind=='Insect'then pcall(function()e.a:HealthSet(false)end)end
       if(M.ledN or 0)<20 then M.ledN=(M.ledN or 0)+1;M.log(string.format('MERCY native hit kept at the floor: %s %.6g -> %.6g (was %.6g)',fname(e.a):match('^(%S+)')or'?',hp,fix,e.last))end
       hp=fix end
     end
    end
    e.last=hp;e.mx=mx
   end
  end
 end
 return any
end
local function fastLoop()
 if M.mode()=='off'then S.fast=false;return true end
 local ok,any=pcall(ledgerStep,S.ctx,os.clock())
 if not ok or not any then S.fast=false;return true end
end
local function scan(ctx,now,mode)
 local P=loc(ctx.pawn);if not P then return end
 local keep={};local n=0;local me=fname(ctx.owner);local pn=fname(ctx.pawn)
 local cache=package.loaded['goku_cs_punch']and package.loaded['goku_cs_punch'].state and package.loaded['goku_cs_punch'].state.scanCache
 -- FindAllOf walks every UObject (job 1534 PERF): one class per scan (rotating; the first scan takes all three), the other classes' entries
 --  stay while valid and in range; goku_cs_punch's fresh scan cache is used when it has one
 local CL={'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'};local todo=CL
 if S.scanned then S.ci=(S.ci or 0)%#CL+1;todo={CL[S.ci]};local skip={[CL[S.ci]]=true}
  for nm,e in pairs(S.t)do if n<M.MAX and not skip[e.cls or'']and valid(e.a)then local q=loc(e.a);if q and d2(P,q)<=M.RANGE*M.RANGE then e.d2=d2(P,q);keep[nm]=e;n=n+1 end end end end
 S.scanned=true
 for _,cls in ipairs(todo)do
  local list=nil;local c=cache and cache[cls];if c and c.list and now-(c.t or -1e9)<1.5 and now>=(c.t or 0)then list=c.list end
  if not list then local ok,all=pcall(FindAllOf,cls);list=ok and all or{}end
  for _,a in ipairs(list)do if n>=M.MAX then break end
   if valid(a)then local nm=fname(a)
    if nm~=me and nm~=pn and not keep[nm]then local q=loc(a) -- job 2216 PERF: distance first
     if q and d2(P,q)<=M.RANGE*M.RANGE and M.applies(a,mode)then local old=S.t[nm];local e=old or{a=a,name=nm};e.a=a;e.cls=cls;e.kind=e.kind or M.kind(a);e.d2=d2(P,q);keep[nm]=e;n=n+1 end end end end
 end
 for nm,_ in pairs(S.t)do if not keep[nm]then unhold(nm,'out of range')end end
 S.t=keep
end
function M.tick(ctx)
 local mode=M.mode()
 if mode=='off'then if S.lastMode~='off'then M.releaseAll('KAPALI');S.t={};S.lastMode='off'end;return end
 if S.lastMode~=mode then S.lastMode=mode;M.log('MERCY mode '..mode);if mode=='noboss'then for nm,r in pairs(M.held)do if valid(r.a)and M.isBoss(r.a)then unhold(nm,'boss')end end end end
 if ctx.menu then return end
 local now=ctx.now or os.clock();S.ctx=ctx
 if now-S.scanAt>=M.SCAN or now<S.scanAt then S.scanAt=now;pcall(scan,ctx,now,mode)end
 local P=loc(ctx.pawn);local estV=nil;local function est()if estV==nil then estV=bestNative(ctx.owner,ctx.pawn)end;return estV end -- job 2216 PERF: only with a Dajir near
 -- player melee edge -> re-applied on the nearest held Dajir in reach
 local mn=montage(ctx.owner~=ctx.pawn and ctx.pawn or ctx.owner)or montage(ctx.owner);local c=classify(mn)
 local edge=(c=='attack'or c=='heavy')and mn~=S.rec.sig;S.rec.sig=(c=='attack'or c=='heavy')and mn or nil
 local best,bd=nil,nil
 local alsNear=false
 for nm,e in pairs(S.t)do
  if not valid(e.a)or e.a:IsActorBeingDestroyed()or dead(e)then unhold(nm,'gone');S.t[nm]=nil
  elseif e.kind=='Dajir'then
   local hp,mx=M.health(e.a,'Dajir');local q=loc(e.a);local near=P and q and d2(P,q)<=M.HOLD_R*M.HOLD_R
   local r=M.held[nm];if r and r.set and prop(e.a,'Invincible')==false then r.set=false;r.bp=true;M.log('MERCY hold given back to the Blueprint ('..(nm:match('^(%S+)')or'?')..')')end
   if near and finite(hp)and hp>0 and M.inBand(hp,mx,est())then hold(e)elseif r and r.set then unhold(nm,near and'band'or'far')end
   if edge and M.heldBy(e.a)and P and q then local x=d2(P,q);if x<=M.HIT_R*M.HIT_R and(not bd or x<bd)then best,bd=e,x end end
   -- non-lethal native overshoot (not held)
   if finite(hp)and finite(mx)and e.last and hp<e.last and hp>0 and not M.heldBy(e.a)then
    local fix=M.ledger(e.last,hp,mx);if fix and attribution(q,P,compsRecent(now))then set(e.a,'Health',fix);pcall(function()e.a:HealthSet(false)end);hp=fix end end
   e.last=hp
  else alsNear=true end
 end
 if best then
  local L=package.loaded['goku_cs_lib']or require('goku_cs_lib')
  local dmg=tonumber(prop(ctx.owner,'MeleeDamage'))or est();if c=='heavy'then dmg=dmg*2 end
  if finite(dmg)and dmg>0 then local ok,got=pcall(L.damage,best.a,dmg);if(M.convN or 0)<20 then M.convN=(M.convN or 0)+1;M.log(string.format('MERCY melee on a held %s re-applied: %.6g (applied %s)',best.name:match('^(%S+)')or'?',dmg,tostring(ok and got)))end end
 end
 if alsNear then pcall(ledgerStep,ctx,now);if not S.fast then S.fast=true;local okT,Travel=pcall(require,'goku_travel_guard');if okT then Travel.loop(16,fastLoop,'goku_cs_mercy_ledger')else S.fast=false end end end
end
function M.reset()M.releaseAll('map');M.staticReset();do local Ex=M.ex();if Ex then pcall(Ex.reset)end end;S.t={};S.scanAt=-1e9;S.scanned=false;S.rec={sig=nil}end
function M.init(hub,L)M.logger=function(s)if L and L.log then L.log(s)end end end
-- ---------------------------------------------------------------- AYARLAR row
function M.row(rd,wr)
 return{key='mercy',text=function()return M.TEXT[M.mode()]end,on=function()return M.mode()~='off'end,file=M.FILE,
  flip=function()local n=M.next(M.mode());if wr then wr(M.FILE,n)else local f=io.open(M.FILE,'w');if f then f:write(n);f:close()end end;M.invalidate()end}
end
return M
