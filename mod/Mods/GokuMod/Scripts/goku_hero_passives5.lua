-- Claude 2026-11-07 job 1400 HERO_PASSIVES5 (user 22:40 dorduncu liste, Broly 'Kakarot!' haric; 22:41 + Cheelai): 18 hero passives
-- (GokuMod part, goku_hero_core v2).
--  Goku     GUCLU RAKIP HEYECANI  stronger target: +5 % damage and attack speed every 15 s / (1 + log10 ratio), max +50 %, reset at fight end
--  Goku     IKINCI SANS        a non-boss lock-on target that first drops below 10 % health is set back to 10 % and knocked down
--                              (once per target; senzu / treasure drop chance: no drop table to raise - not changed)
--  Vegeta   PRENSIN KIBRI      fight started against a weaker target: +30 % while it stays weaker; first 5 s of a fight: no dodge
--  Vegeta   ASLA DIZ COKMEM    every 20 % of max health lost -> the next hit we land is doubled (the same loss again on the target)
--  Gohan    AILESI ICIN        a friendly companion lost health -> +20 % damage for 10 s
--  Gohan    BARISCIL ALIM      out of a fight native health / ki rises count twice; the first hit of a fight gives 20 % back to the target
--  Trunks   KARARLI SAVASCI    health < 25 %: a crit ignores the target DR completely (native extra = 2 d s - d)
--  Trunks   BABASININ OGLU     a friendly Vegeta companion within 40 m -> +15 % for us and its damage x1.15
--  Broly    MASUM GUC          out of a fight the Broly DR ladder is 0; in a fight DR x2 (cap 80 %, a higher ladder value is kept) and
--                              the EFSANEVI OFKE bonus x2
--  Broly    CHEELAININ DOSTLUGU a friendly companion within 30 m: half of our DR goes to its DR (companion cap X still applies) and +15 %;
--                              a friend defeated (dead, not deleted) -> 20 s KONTROLSUZ OFKE: x2 and 10 % splash in 3 m (GokuKameMenu,
--                              friends included, the player not), once per 60 s
--  Kale     ABLA SEVGISI       a friendly Caulifla companion within 40 m -> +25 % (the 1398 bursts never hit friends anyway)
--  Kale     UTANGAC            the lock-on target faces us (its forward . (us - it) > 0.5) -> -10 %, from behind (< -0.5) -> +30 %
--  Caulifla DOGAL YETENEK      the first time ever in a form (Mods/GokuMod/hp_caulifla_seen.txt) -> that form +20 % for 2 min
--  Caulifla SABIRSIZ           in a fight 10 s without a hit -> -2 % per second (max -30 %), the next hit resets it
--  Kefla    KENDINI BEGENMIS   a finished combo (3+ hits, then 1.5 s pause) -> +5 % power (max +30 %), any hit taken resets it
--  Gogeta   SOGUKKANLI         bridge no_react 1 (goku_instinct clears hit reactions / stun)
--  Vegito   FAZLA EMIN         health > 75 %: +20 % damage, dodge chance -10 points
--  Vegito   KALICI FUZYON      _G.GokuVegitoPermanent (main.lua FUSION_LIMIT skips the 5 min end); every 3 min 5 s of attack speed
--                              x0.9 + 'Goku ve Vegeta tartisiyor!'
local M={VERSION=1400,EX_STEP=.05,EX_T=15,EX_CAP=.50,SEC_HP=.10,ARR_X=.30,ARR_T=5,KNEE=.20,FAM_X=.20,FAM_T=10,PEACE_BACK=.20,RES_HP=.25,
 FATHER_X=.15,FRIEND_D=4000,CHEELAI_D=3000,CHEELAI_X=.15,RAGE_T=20,RAGE_CD=60,SIS_X=.25,BACK_X=.30,FRONT_X=.10,NAT_X=.20,NAT_T=120,
 IMP_T=10,IMP_STEP=.02,IMP_CAP=.30,VAIN_STEP=.05,VAIN_CAP=.30,VAIN_GAP=1.5,CONF_HP=.75,CONF_X=.20,CONF_DODGE=.10,ARGUE_EVERY=180,ARGUE_T=5,
 SEEN='Mods/GokuMod/hp_caulifla_seen.txt'}
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local T={ex=0,exAt=nil,spared={},arrogant=false,knees=0,lostAcc=0,famUntil=0,friendHp={},peace=nil,firstHit=false,father=false,cheelai=false,
 rageUntil=0,rageCd=0,downSeen=nil,sister=false,back=1,seen=nil,natForm=nil,natUntil=0,lastHit=nil,imp=0,vain=0,combo=0,comboAt=-10,
 argueAt=nil,argueUntil=0}
M.T=T
local function fam(C)return C.S.fam end
local function isGoku(n)local ok,FP=pcall(require,'goku_form_passives');return ok and type(FP)=='table'and FP.isGoku and FP.isGoku(n)end
local function famOf(n)local ok,PE=pcall(require,'goku_power_extras');if ok and type(PE)=='table'and PE.family then return PE.family(n)end end
local function P4()local m=package.loaded['goku_hero_passives4'];return type(m)=='table'and m or nil end
local function maxHealth(C,a)for _,k in ipairs({'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})do local v=tonumber(C.prop(a,k));if finite(v)and v>0 then return v end end end
local function setHealth(a,k,v)if k=='Health64'then v=math.floor(v)end;pcall(function()a:SetPropertyValue(k,v)end)end
-- pure (tested)
function M.exciteEvery(r)if not finite(r)or r<=1 then return nil end;return M.EX_T/math.max(1,1+math.log(r,10))end
function M.facing(fx,fy,dx,dy)local l=math.sqrt(dx*dx+dy*dy);if l<1 then return 0 end;return(fx*dx+fy*dy)/l end
function M.innocentDR(r,inFight)if not inFight then return 0 end;return math.max(r,math.min(.80,2*r))end
function M.init(C)
 -- Cheelai: half of our current DR (percent) added to a friendly companion within 30 m (goku_companion_dr effective, cap X applies)
 local hooks=rawget(_G,'GokuHeroDRHooks');if type(hooks)~='table'then hooks={};_G.GokuHeroDRHooks=hooks end
 hooks[#hooks+1]=function(e,p,n,x)
  if not(e and e.friend and not e.spar)or not T.cheelai or fam(C)~='Broly'or not C.on('broly_cheelai')then return p,n end
  local ok,FP=pcall(require,'goku_form_passives');local r=ok and FP.brolyReduction and FP.brolyReduction(C.S.form)or 0
  r=C.liveDR(C.S.form,r)
  return p,n+math.max(0,r)*100/2
 end
end
function M.fightStart(C,id)
 T.ex=0;T.exAt=nil;T.spared={};T.knees=0;T.lostAcc=0;T.firstHit=true;T.lastHit=os.clock();T.imp=0
 T.arrogant=fam(C)=='Vegeta'and C.on('vegeta_arrogance')and C.weaker();T.fightAt=os.clock();C.markDirty()
 if T.arrogant then C.toast('vegeta_arrogance','PRENSIN KIBRI +%30','.4,.6,1',2,0)end
end
function M.fightEnd(C,id)T.ex=0;T.arrogant=false;T.imp=0;T.firstHit=false;C.markDirty()end
function M.formChanged(C,from,to)
 if fam(C)=='Caulifla'and C.on('caulifla_natural')and to then
  if not T.seen then T.seen={};pcall(function()local f=io.open(M.SEEN,'r');if f then for l in f:lines()do T.seen[l]=true end;f:close()end end)end
  if not T.seen[to]then T.seen[to]=true;pcall(function()local f=io.open(M.SEEN,'a');if f then f:write(to..'\n');f:close()end end)
   T.natForm=to;T.natUntil=os.clock()+M.NAT_T;C.markDirty();C.toast('caulifla_natural','DOGAL YETENEK: yeni form +%20 2 dk','1,.5,.8',2.5,0);C.log('caulifla_natural','ilk kez '..to)end
 end
end
function M.onHurt(C,taken,hp,mx)
 if T.vain>0 then T.vain=0;C.markDirty()end;T.combo=0
 if fam(C)=='Vegeta'and C.on('vegeta_knees')then T.lostAcc=T.lostAcc+taken/mx
  while T.lostAcc>=M.KNEE do T.lostAcc=T.lostAcc-M.KNEE;T.knees=T.knees+1;C.toast('vegeta_knees','ASLA DIZ COKMEM: siradaki vurus x2','.4,.6,1',2,0)end end
end
function M.onHit(C,t,loss,h)
 local now=os.clock();local f=fam(C)
 local ok,key=pcall(function()return t:GetFullName()end)
 T.lastHit=now;if T.imp>0 then T.imp=0;C.markDirty()end
 -- Kefla combo
 if now-T.comboAt>M.VAIN_GAP then T.combo=0 end;T.combo=T.combo+1;T.comboAt=now
 local hp,k=C.health(t)
 -- Gohan peace: first hit of a fight -20 %
 if T.firstHit and C.S.fight.on then T.firstHit=false
  if f=='Gohan'and C.on('gohan_peace')and hp then setHealth(t,k,hp+loss*M.PEACE_BACK);hp=hp+loss*M.PEACE_BACK;C.log('gohan_peace','ilk vurus -%20')end end
 -- Vegeta knees: the same loss again
 if f=='Vegeta'and C.on('vegeta_knees')and T.knees>0 and hp and hp>0 then T.knees=T.knees-1;local nh=math.max(0,hp-loss);setHealth(t,k,nh);hp=nh
  C.toast('vegeta_knees','ASLA DIZ COKMEM! x2','.4,.6,1',1,0);C.log('vegeta_knees',string.format('x2: +%.4g',loss))end
 -- Goku second chance
 if isGoku(C.S.form)and C.on('goku_second')and ok and not T.spared[key]and hp then
  local mx=maxHealth(C,t);local okB,boss=pcall(function()return require('goku_npc_power').isBoss(t)end)
  if mx and hp<mx*M.SEC_HP and not(okB and boss)then T.spared[key]=true
   setHealth(t,k,mx*M.SEC_HP);pcall(function()t:SetPropertyValue('Stunned',true)end);pcall(function()t:LaunchCharacter({X=0,Y=0,Z=250},false,true)end)
   C.toast('goku_second','IKINCI SANS: rakip %10 canla kaldi','1,.75,.2',2,0);C.log('goku_second',key..' %10 canla birakildi')end
 end
end
function M.critExtra(C,t,d,n)
 if fam(C)~='Trunks'or not C.on('trunks_resolve')or(C.S.ratioHp or 1)>=M.RES_HP then return d end
 local row=C.drOf(t);if not row or not finite(row.s)or row.s<=1 then return d end
 C.log('trunks_resolve',string.format('kritik DR tamamen yok sayildi (x%.6g)',row.s));return 2*d*row.s-d
end
function M.liveDR(C,name,r)
 if fam(C)=='Broly'and C.on('broly_innocent')then return M.innocentDR(r,C.S.fight.on)end
 return r
end
function M.tick(C,now)
 local S=C.S;local f=fam(C);local a=S.actor
 -- Goku excitement
 if isGoku(S.form)and C.on('goku_excite')and C.stronger()then local ev=M.exciteEvery(S.fight.ratio)
  if not T.exAt then T.exAt=now+ev elseif now>=T.exAt and T.ex<M.EX_CAP then T.exAt=now+ev;T.ex=math.min(M.EX_CAP,T.ex+M.EX_STEP);C.markDirty()
   C.toast('goku_excite',string.format('GUCLU RAKIP HEYECANI +%%%d',math.floor(T.ex*100+.5)),'1,.75,.2',1.5,0)end
 else T.exAt=nil end
 -- Gohan family: a friend lost health
 if f=='Gohan'and C.on('gohan_family')then
  for _,c in ipairs(C.companions())do if c.friend and C.valid(c.actor)then local ok,key=pcall(function()return c.actor:GetFullName()end)
   if ok then local last=T.friendHp[key];if finite(last)and finite(c.hp)and c.hp<last then if now>=T.famUntil then C.toast('gohan_family','AILESI ICIN! +%20 10 sn','1,.85,.3',2,0)end;T.famUntil=now+M.FAM_T;C.markDirty()end;T.friendHp[key]=c.hp end end end
 end
 -- Gohan peace: out of a fight native rises x2
 if f=='Gohan'and C.on('gohan_peace')and not S.fight.on and C.valid(a)then
  local hp,mx=tonumber(C.prop(a,'HealthPlayer')),tonumber(C.prop(a,'HealthMaximumPlayer'));local ki,km=tonumber(C.prop(a,'KiMeter')),tonumber(C.prop(a,'KiMeterMaximum'))
  local L=T.peace
  if L and finite(hp)and finite(L.hp)and hp>L.hp and finite(mx)and hp<mx then local nh=math.min(mx,hp+(hp-L.hp));pcall(function()a:SetPropertyValue('HealthPlayer',nh)end);hp=nh end
  if L and finite(ki)and finite(L.ki)and ki>L.ki and finite(km)and ki<km then local nk=math.min(km,ki+(ki-L.ki));pcall(function()a:SetPropertyValue('KiMeter',nk)end);ki=nk end
  T.peace={hp=hp,ki=ki}
 else T.peace=nil end
 -- friends near: father (Vegeta), sister (Caulifla), Cheelai (any friend 30 m)
 local p4=P4()
 local fa=f=='Trunks'and C.on('trunks_father')and C.friendNear(M.FRIEND_D,function(c)return famOf(c.form)=='Vegeta'end)~=nil
 local si=f=='Kale'and C.on('kale_sister')and C.friendNear(M.FRIEND_D,function(c)return famOf(c.form)=='Caulifla'end)~=nil
 local ch=f=='Broly'and C.on('broly_cheelai')and C.friendNear(M.CHEELAI_D)~=nil
 if fa~=T.father or si~=T.sister or ch~=T.cheelai then T.father,T.sister,T.cheelai=fa,si,ch;C.markDirty()end
 if p4 and(now-(T.fbAt or -10)>=1 or now<(T.fbAt or 0))then T.fbAt=now;pcall(function()
  local buffs=p4.T.buffs
  for _,c in ipairs(C.companions())do if c.friend and not c.dead and C.valid(c.actor)then
   local want=(fa and(c.d or 1e9)<=M.FRIEND_D and famOf(c.form)=='Vegeta')and 1+M.FATHER_X or 1
   local ok,key=pcall(function()return c.actor:GetFullName()end)
   if want~=1 or(ok and buffs[key]and buffs[key].f.father)then p4.buff(C,c.actor,want,'father')end
  end end end)end
 -- Cheelai rage: a friend defeated
 local down=rawget(_G,'GokuFriendDownAt')
 if f=='Broly'and C.on('broly_cheelai')and finite(down)and down~=T.downSeen and now-down<=3 and now>=down and now>=T.rageCd then
  T.rageUntil=now+M.RAGE_T;T.rageCd=now+M.RAGE_CD;C.markDirty();C.toast('broly_cheelai','KONTROLSUZ OFKE! x2 hasar 20 sn','.4,1,.4',3,0);C.log('broly_cheelai','dost yenildi -> 20 sn ofke')end
 if finite(down)then T.downSeen=down end
 if T.rageUntil>0 and now>=T.rageUntil then T.rageUntil=0;C.markDirty()end
 -- Kale backstab
 local b=1
 if f=='Kale'and C.on('kale_backstab')and S.pawn then local t=C.lockOf(a,S.pawn)
  if t then pcall(function()local F=t:GetActorForwardVector();local q=t:K2_GetActorLocation();local P=S.pawn:K2_GetActorLocation();local dot=M.facing(F.X,F.Y,P.X-q.X,P.Y-q.Y)
   if dot>.5 then b=1-M.FRONT_X elseif dot<-.5 then b=1+M.BACK_X end end)end end
 if b~=T.back then T.back=b;C.markDirty()end
 -- Caulifla impatient
 if f=='Caulifla'and C.on('caulifla_impatient')and S.fight.on and T.lastHit then local idle=now-T.lastHit-M.IMP_T
  local p=idle>0 and math.min(M.IMP_CAP,math.floor(idle)*M.IMP_STEP)or 0;if p~=T.imp then T.imp=p;C.markDirty()end
 elseif T.imp>0 then T.imp=0;C.markDirty()end
 if T.natUntil>0 and now>=T.natUntil then T.natUntil=0;C.markDirty()end
 -- Kefla vain: a combo of 3+ ended
 if f=='Kefla'and C.on('kefla_vain')and T.combo>=3 and now-T.comboAt>M.VAIN_GAP then T.combo=0
  if T.vain<M.VAIN_CAP then T.vain=math.min(M.VAIN_CAP,T.vain+M.VAIN_STEP);C.markDirty();C.toast('kefla_vain',string.format('KENDINI BEGENMIS +%%%d',math.floor(T.vain*100+.5)),'1,.5,.8',1.5,0)end end
 -- Vegito permanent fusion
 _G.GokuVegitoPermanent=(f=='Vegito'and C.on('vegito_permanent'))or nil
 if f=='Vegito'and C.on('vegito_permanent')then
  if not T.argueAt then T.argueAt=now+M.ARGUE_EVERY elseif now>=T.argueAt then T.argueAt=now+M.ARGUE_EVERY;T.argueUntil=now+M.ARGUE_T;C.markDirty();C.toast('vegito_permanent','Goku ve Vegeta tartisiyor!','.5,.8,1',3,0)end
 else T.argueAt=nil end
 if T.argueUntil>0 and now>=T.argueUntil then T.argueUntil=0;C.markDirty()end
end
function M.damage(C)
 local d=1;local f=fam(C);local now=os.clock();local S=C.S
 if T.ex>0 and isGoku(S.form)and C.on('goku_excite')then d=d*(1+T.ex)end
 if T.arrogant and f=='Vegeta'and C.on('vegeta_arrogance')and S.fight.on and not C.stronger()then d=d*(1+M.ARR_X)end
 if now<T.famUntil and f=='Gohan'and C.on('gohan_family')then d=d*(1+M.FAM_X)end
 if T.father and f=='Trunks'then d=d*(1+M.FATHER_X)end
 if f=='Broly'then
  if T.cheelai then d=d*(1+M.CHEELAI_X)end
  if now<T.rageUntil and C.on('broly_cheelai')then d=d*2 end
  if C.on('broly_innocent')and S.fight.on then local p2=package.loaded['goku_hero_passives2'];local b=type(p2)=='table'and p2.T and tonumber(p2.T.broly)or 0;if b>0 and now<(p2.T.brolyUntil or 0)then d=d*(1+b)/1 end end
 end
 if T.sister and f=='Kale'then d=d*(1+M.SIS_X)end
 if T.back~=1 and f=='Kale'then d=d*T.back end
 if f=='Caulifla'then if T.natUntil>now and S.form==T.natForm and C.on('caulifla_natural')then d=d*(1+M.NAT_X)end;if T.imp>0 then d=d*(1-T.imp)end end
 if T.vain>0 and f=='Kefla'and C.on('kefla_vain')then d=d*(1+T.vain)end
 if f=='Vegito'and C.on('vegito_confident')and(S.ratioHp or 0)>M.CONF_HP then d=d*(1+M.CONF_X)end
 return d
end
function M.rate(C)
 local r=1
 if T.ex>0 and isGoku(C.S.form)and C.on('goku_excite')then r=r*(1+T.ex)end
 if T.argueUntil>os.clock()then r=r*.9 end
 return r
end
function M.bridge(C,t)
 local f=fam(C);local S=C.S
 if f=='Vegeta'and C.on('vegeta_arrogance')and S.fight.on and os.clock()-(T.fightAt or -1e9)<M.ARR_T then t.dodge_off='1'end
 if f=='Gogeta'and C.on('gogeta_cool')then t.no_react='1'end
 if f=='Vegito'and C.on('vegito_confident')and(S.ratioHp or 0)>M.CONF_HP then t.dodge_pen=tostring((tonumber(t.dodge_pen)or 0)+M.CONF_DODGE)end
 if f=='Broly'and os.clock()<T.rageUntil and C.on('broly_cheelai')then t.en_broly_splash='1'end
end
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then T.seen=nil end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
return M
