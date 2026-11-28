-- Claude 2026-11-08 job 1408b COMPANION_PASSIVES (user 00:34 'numpad 3'teki herolarin pasiflerini onlar kullanabiliyor mu? broly ikari
--  formundayken 10x guclendi ama gucu o an ondan guclu olmama ragmen katlanmadi. bunun gibi seyleri de duzelt'): the Numpad 3 companions
--  (friends AND enemies / the sparring partner) now use their OWN hero's passives. Driven from goku_companions (one call per companion
--  tick, right after the goku_companion_dr sample). The player's stats are never touched; everything goes through the companion pipelines:
--   * power  (health + damage): Broly IKARI_RAGE (Ikari x10 start, climbs to its opponent's power +25 %, cap x50,000,000, speed by its
--            health, never drops - goku_broly_growth, the same object the player uses) and the Broly SSJ growth (x1 -> x6 in 15 min).
--            THE FIX: before this job the companion only had the x10 form multiplier, the climb only existed for the player.
--   * damage (native 'Damage' = melee, h.stats.damage = beams / rush): the hero passive damage factors of jobs 1397-1400.
--   * beam   (h.stats.damage only while its beam runs): Goku Kamehameha +20 % / Genki x3, Kefla +25 % / Cilgin enerji 20 % +30 %.
--   * DR     (goku_companion_dr effective, through _G.GokuHeroDRHooks): Broly MASUM GUC, Kale BERSERK / UTANGAC GUC, Broly Cheelai share,
--            Gogeta Soul Punisher strip from a companion Gogeta beam.
--   * absorb (enemy / sparring partner only: a friend is refilled to full every tick anyway): Kefla CIFTE SAIYAN, Vegito KALKANI, Trunks
--            GELECEKTEN UYARI, Gogeta KUSURSUZ FUZYON (+ teleport behind its target = the counter).
--   * melee speed (CustomTimeDilation of the melee driver, x0.5 .. x2): Goku HEYECAN, Caulifla GANG.
--  'Opponent' = the companion's current target: enemy / sparring partner -> the player; friend -> its native target (SeenActorAI, else the
--  autotarget). Strength = sqrt(max health x best damage), the same rating as the player's fight ratio / Ikari (band 1.10).
--  Switches: the SAME Mods/GokuMod/hp_<key>.txt as the player (goku_hero_core.on: FORM PASIFLERI off and P / F1 vanilla turn all off);
--  Ikari / SSJ growth have no switch (like the player), vanilla only. Toasts: friends only, one short '@hero2@' line per trigger (PASIF
--  BILDIRIMLERI filter in goku_toast), throttled; enemies log only ('COMPANION_PASSIVE ...').
--  Every value a finite double, health / damage capped at 3e38. No scans (the companion list is passed in), no real async.
local M={VERSION=1408,CAP=3e38,BAND=1.10,FIGHT_D=8000,GRACE=12,H_GAP=1,LOG_GAP=5,LOG_MAX=400,TOAST_GAP=3,ALLY_D=4000,CHEELAI_D=3000,
 BACK=250,BURST_R=600,BURST_EVERY=5,BURST_X=2,MIN_RATE=.5,MAX_RATE=2}
local okG,Growth=pcall(require,'goku_broly_growth')
local okDR,DR=pcall(require,'goku_companion_dr')
local okFP,FP=pcall(require,'goku_form_passives') -- job 1486 form passives
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function clamp(v)if not finite(v)then return 1 end;return math.max(1e-30,math.min(M.CAP,v))end
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end;return nil end
local function set(o,k,v)pcall(function()o:SetPropertyValue(k,v)end)end
local function rel(a,b)if not finite(a)or not finite(b)then return math.huge end;local m=math.max(math.abs(a),math.abs(b));if m==0 then return 0 end;return math.abs(a-b)/m end
local function fname(o)local ok,n=pcall(function()return o:GetFullName()end);if ok then return n end;return nil end
M.finite,M.clamp=finite,clamp
-- ---------------------------------------------------------------------------------------------------------------- pure helpers (tested)
function M.family(n)
 n=type(n)=='string'and n or''
 if n:find('^VegetaMini')then return'Mini'end;if n:find('^VegetaTrunks')then return'Trunks'end;if n:find('^VegetaGohan')then return'Gohan'end
 if n:find('^VegetaGogeta')then return'Gogeta'end;if n:find('^VegetaVegito')then return'Vegito'end
 if n:find('^VegetaKale')then return'Kale'end;if n:find('^VegetaCaulifla')then return'Caulifla'end;if n:find('^VegetaKefla')then return'Kefla'end
 if n:find('^Vegeta')then return'Vegeta'end;if n:find('^Black')then return'Black'end;if n:find('^Broly')then return'Broly'end;return'Goku'
end
-- job 1434b BLACK_COMPANION (user 13:48): a Goku Black companion uses the Goku hero passives that fit Black (same hp_<key>.txt switches):
--  SINIRLARI ASMAK (Saiyan body), KAMEHAMEHA USTASI (Black Kamehameha), ISINLANMA REFLEKSI (instant transmission). Not for Black:
--  GENKI DAMA and GUCLU RAKIP HEYECANI (Goku only). SAIYAN IYILESMESI / IKINCI SANS are player-only anyway. Vegeta RAKIP still = Goku only.
M.BLACK_GOKU={goku_limit=true,goku_kame=true,goku_transmission=true}
function M.gokuLike(f,key)return f=='Goku'or(f=='Black'and M.BLACK_GOKU[key]==true)end
function M.rating(hp,dmg)if finite(hp)and finite(dmg)and hp>0 and dmg>0 then local r=math.sqrt(hp)*math.sqrt(dmg);if finite(r)then return r end end end
function M.innocentDR(r,inFight)if not inFight then return 0 end;return math.max(r,math.min(.80,2*r))end
function M.exciteEvery(r)if not finite(r)or r<=1 then return nil end;return 15/math.max(1,1+math.log(r,10))end
function M.facing(fx,fy,dx,dy)local l=math.sqrt(dx*dx+dy*dy);if l<1 then return 0 end;return(fx*dx+fy*dy)/l end
-- ---------------------------------------------------------------------------------------------------------------- switches / log / toast
local function HC()
 local m=package.loaded['goku_hero_core'];if type(m)=='table'then return m end
 local ok,c=pcall(require,'goku_hero_core');if ok and type(c)=='table'then return c end
end
M.HC=HC
local function vanilla()if rawget(_G,'GokuVanilla')then return true end;return(M.enabled~=nil and not M.enabled())or false end -- job 1486: + Numpad 3 RAKIP PASIFLERI off
local function on(key)if vanilla()then return false end;local C=HC();if not C or type(C.on)~='function'then return false end;local ok,v=pcall(C.on,key);return ok and v==true end
M.on=on
local function titleOf(key)local C=HC();local p=C and C.List and C.List.BY and C.List.BY[key];return p and p.title or key end
local logN=0
local function ttl(e)return tostring(e.hero and e.hero.skin and e.hero.skin.title or'?')end
local function clog(s,e,key,text,log)
 if not log or logN>=M.LOG_MAX then return end
 local now=os.clock();s.logAt=s.logAt or{};local at=s.logAt[key]
 if at and now-at<M.LOG_GAP and now>=at then return end;s.logAt[key]=now;logN=logN+1
 pcall(log,string.format('COMPANION_PASSIVE %s (%s) %s %s',ttl(e),e.friend and'dost'or(e.spar and'idman'or'dusman'),tostring(key),tostring(text)))
end
local toastAt=-10
local function ctoast(e,key,text)
 if not e.friend or e.spar then return end -- enemies: log only
 local now=os.clock();if now-toastAt<M.TOAST_GAP and now>=toastAt then return end;toastAt=now
 local line='@hero2@'..ttl(e)..': '..tostring(text or titleOf(key))
 pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(line..'|.55,.9,1|2\n');f:close()end end)
end
-- ---------------------------------------------------------------------------------------------------------------- ratings
local HP_KEYS={'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'}
local DMG_KEYS={'Damage','MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','ExtinctionDamage'}
local function best(o)local d=0;for _,k in ipairs(DMG_KEYS)do local v=tonumber(prop(o,k));if finite(v)and v>d then d=v end end;return d end
local function maxHp(o)for _,k in ipairs(HP_KEYS)do local v=tonumber(prop(o,k));if finite(v)and v>0 then return v end end end
local function playerRating(owner)
 if not valid(owner)then return nil end
 local hp=tonumber(prop(owner,'HealthMaximumPlayer'));local base=tonumber(prop(prop(owner,'SaveBuffer'),'HealthNumberStat'));local fac=tonumber(prop(owner,'TransformMultipler'))
 if finite(hp)and hp>=1900000000 and finite(base)and base>0 and finite(fac)and fac>0 then hp=math.max(hp,math.max(6,math.min(1900000000,base))*fac)end
 local fr=1;pcall(function()fr=require('goku_power_fraction').fraction()end);if not finite(fr)or fr<=0 then fr=1 end
 return M.rating(finite(hp)and hp*fr or nil,best(owner))
end
M.playerRating=playerRating
local function entryOf(list,t)
 local n=fname(t);if not n then return nil end
 for _,x in ipairs(list or{})do if x.actor and not x.removed then local m=fname(x.actor);if m==n then return x end end end
end
local function realHealth(e,v)if okDR and DR.real then local ok,r=pcall(DR.real,e,v);if ok and finite(r)then return r end end;return v end
-- the rating of what a companion fights: the player, another companion (its current stats) or a native NPC
local function oppRating(t,isPlayer,owner,list)
 if isPlayer then return playerRating(owner)end
 local x=entryOf(list,t);if x and x.hero and type(x.hero.stats)=='table'then return M.rating(tonumber(x.hero.stats.health)*(tonumber(x.hero.stats.vk)or 1),tonumber(x.hero.stats.damage)*(tonumber(x.hero.stats.vdk)or 1)),x end -- job 1491 VIRTUAL_STATS
 return M.rating(maxHp(t),best(t))
end
-- ---------------------------------------------------------------------------------------------------------------- state
local function state(e)
 local s=e.cp
 if not s then s={fight={on=false,id=0},seenForms={},hits=0,veg=0,caul=0,broly=0,brolyUntil=0,gokuUntil=0,gohanUntil=0,gohanCd=0,famUntil=0,
  transCd=0,shieldAt=-1e9,keflaUntil=0,natUntil=0,imp=0,vain=0,combo=0,comboAt=-10,knees=0,lostAcc=0,ex=0,rageUntil=0,rageCd=0,
  burstAt=0,soulCd=0,quietSince=os.clock(),vegitoAt=nil,ratio=1,opp=nil,oppAt=-10,auraAt=-10,aura=1,drAdd=0,back=1,hurtAt=-1e9};e.cp=s end
 return s
end
M.state=state
-- ---------------------------------------------------------------------------------------------------------------- DR hook (goku_companion_dr)
local function drHook(e,p,n,x)
 local s=type(e)=='table'and e.cp;if not s then return p,n end
 if s.stripUntil and os.clock()<s.stripUntil then return 0,0 end -- a companion Gogeta's SOUL PUNISHER
 local f=s.fam
 if f=='Broly'and on('broly_innocent')then p=M.innocentDR(p/100,s.fight.on)*100 end
 if f=='Kale'then
  if s.berserk and on('kale_berserk')then if p>=10 then p=p-10 else n=math.max(0,n-(10-p));p=0 end end
  if on('kale_shy')and(s.ratio or 0)>.70 then local t=math.min(p+n,x or 100);n=n+math.max(0,100-t)*.10 end
 end
 if finite(s.drAdd)and s.drAdd>0 then n=n+s.drAdd end -- an allied companion Broly's CHEELAININ DOSTLUGU
 return p,n
end
M.drHook=drHook
local function registerHook()
 if M.hooked then return end;M.hooked=true
 local hooks=rawget(_G,'GokuHeroDRHooks');if type(hooks)~='table'then hooks={};_G.GokuHeroDRHooks=hooks end
 hooks[#hooks+1]=drHook
 if type(rawget(_G,'GokuHeroDRHook'))~='function'then -- goku_hero_passives3 not loaded (yet): same runner (it replaces this one when it loads)
  _G.GokuHeroDRHook=function(e,p,n,x)local h=rawget(_G,'GokuHeroDRHooks');if type(h)=='table'then for _,fn in ipairs(h)do local ok,a,b=pcall(fn,e,p,n,x);if ok and finite(a)and finite(b)then p,n=a,b end end end;return p,n end
 end
end
M.registerHook=registerHook
-- ---------------------------------------------------------------------------------------------------------------- helpers on actors
local function punchFlight(a)local C=package.loaded['goku_companions'];if type(C)=='table'and type(C.punchFlight)=='function'then local ok,v=pcall(C.punchFlight,a);return ok and v==true end;return false end
local function behind(a,t)
 if punchFlight(a)then return false end
 return pcall(function()
  local q=t:K2_GetActorLocation();local F=t:GetActorForwardVector()
  a:K2_SetActorLocation({X=q.X-F.X*M.BACK,Y=q.Y-F.Y*M.BACK,Z=q.Z},false,{},true)
  local P=a:K2_GetActorLocation();pcall(function()a:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(q.Y-P.Y,q.X-P.X)),Roll=0},false)end)
 end)
end
local function dist(a,b)local ok,d=pcall(function()local p,q=a:K2_GetActorLocation(),b:K2_GetActorLocation();return math.sqrt((p.X-q.X)^2+(p.Y-q.Y)^2+(p.Z-q.Z)^2)end);if ok and finite(d)then return d end;return 1e12 end
local function alive(t)
 if not valid(t)then return false end;if prop(t,'dead?')==true then return false end
 local h=tonumber(prop(t,'Health'));return not(h and h<=0)
end
local function writeHealth(a,hp,mx)
 if finite(mx)then set(a,'HealthMax',mx)end;set(a,'Health',hp)
 if finite(mx)and mx<9e18 then set(a,'HealthMax64',math.floor(mx))end
 if hp<9e18 then set(a,'Health64',math.floor(math.max(0,hp)))end
 if hp>0 then pcall(function()a:HealthSet(false)end)end
end
-- h.stats -> a per-companion copy (health / damage = what the companion really has now); the shared form tables stay untouched
local function wrap(h)
 local st=h.stats;if type(st)~='table'then return nil end
 if rawget(st,'__cp')then return st,false end
 local c=setmetatable({__cp=true,__src=st,health=tonumber(st.health)or 1,damage=tonumber(st.damage)or 1},{__index=st})
 h.stats=c;return c,true
end
M.wrap=wrap
-- ---------------------------------------------------------------------------------------------------------------- events
local function fightStart(s,e,now)
 local F=s.fight;F.on=true;F.id=F.id+1;F.at=now
 s.veg=0;s.hits=0;s.caul=0;s.gokuUsed=false;s.seen={};if s.form then s.seen[s.form]=true end
 s.knees=0;s.lostAcc=0;s.ex=0;s.exAt=nil;s.firstHit=true;s.lastHit=now;s.imp=0;s.warned=false;s.gogetaUsed=false;s.clean=true
 s.master=s.masterNext==true and on('herkes_master');s.masterNext=false;s.senzu0=e.senzuUsed==true;s.quietSince=now;s.lockKey=nil
 s.arrogant=s.fam=='Vegeta'and on('vegeta_arrogance')and s.weaker==true
end
local function fightEnd(s,e,a,log)
 local F=s.fight;F.on=false
 if on('herkes_master')and s.clean then s.masterNext=true;clog(s,e,'herkes_master','dovus '..F.id..' hasarsiz bitti -> sonraki dovus +%10',log)end
 -- job 1543: the rival copy of SENZUSUZ removed with the player passive (its switch row is gone, it would stay on with no way to turn it off)
 s.veg=0;s.hits=0;s.caul=0;s.ex=0;s.imp=0;s.arrogant=false;s.firstHit=false;s.knees=0
end
local function formChanged(s,e,from,to,log)
 if type(to)~='string'then return end
 local now=os.clock();local f=M.family(to)
 if s.fight.on and M.gokuLike(f,'goku_limit')and on('goku_limit')and not s.gokuUsed and not(s.seen and s.seen[to])and(s.ratio or 1)<.20 then
  s.gokuUsed=true;s.gokuUntil=now+30;clog(s,e,'goku_limit',tostring(from)..' -> '..tostring(to)..' +%25 30 sn',log);ctoast(e,'goku_limit','SINIRLARI ASMAK! +%25')
 end
 if s.seen then s.seen[to]=true end
 if f=='Kefla'and on('kefla_double')then s.keflaUntil=now+3;clog(s,e,'kefla_double','donusum: 3 sn koruma',log)end
 if f=='Caulifla'and on('caulifla_natural')and not s.seenForms[to]then s.natForm=to;s.natUntil=now+120;clog(s,e,'caulifla_natural','yeni form '..tostring(to)..' +%20 2 dk',log)end
 s.seenForms[to]=true
end
-- ---------------------------------------------------------------------------------------------------------------- job 1486 form / dodge passives
-- Claude 2026-11-14 job 1486 COMPANION_FORM_PASSIVES (user, coordinator 14.11: 'numpad 3 yoldaslari / rakipleri kendi hero pasiflerini VE
--  icinde bulunduklari formun pasiflerini oyuncu gibi kullansin'). Same numbers as the player:
--   * UI / MUI dodge (GokuVisualPreview goku_instinct job 1453): r = attacker power / companion power (sqrt(health x Damage), the job 1444 /
--     1455 measure); r <= 10 -> 100 %, above it -12.5 (UI) / -5 (MUI) / -2.5 (MUI2) / -1.25 (MUI3) points per +5x; +2 points per missing 1 %
--     below 50 % health. Aliases (Black, Vegito Ultra, Gogeta UI / MUI, Broly UI, Kale / Caulifla / Kefla (M)UI) like the player.
--     Failure takes TAKE x the hit (UI .60 / MUI .40 / MUI2 .25 / MUI3 .10): applied BEFORE the hit through the goku_companion_dr pool
--     (e.cpKeep, multiplies the DR keep like the job 1455 balKeep), so it also holds for hits that would otherwise one-shot. Success: the
--     hit is given back (0 damage), the hit reaction / stun is cleared, a short side vanish (Teleport clip) plays, and for 0.8 s every
--     further drop is given back too (the player's after-window). Works for the player's hits, NPC hits and other companions' hits.
--     Hero modifiers like the player's bridge: Kale BERSERK -10, Vegito FAZLA EMIN -10, Caulifla KIBIRLI DAHI +10 vs stronger, Vegeta
--     PRENSIN KIBRI: no dodge in the first 5 s of a fight.
--   * Goku flat 20 % dodge (goku_form_passives job 1395) in every non-UI Goku form (Black excluded like the player); failure = full hit.
--   * Broly DURDURULAMAZ (health < 50 %) / Gogeta SOGUKKANLI: a hit's reaction montage + Stunned are cleared at once.
--   * Ultra Ego (+3 % damage per missing 1 %), Caulifla / Goku speed ladders (goku_form_passives) on the companion's damage / melee speed.
--   * Vegeta FINAL FLASH (ki >= 90: beam +30 %), Broly SONSUZ DAYANIKLILIK (rival AI ki never below 10).
--  Switches: the player's hp_<key>.txt / FORM PASIFLERI (fun_passives.txt) / vanilla as before + the Numpad 3 panel row RAKIP PASIFLERI
--  (Mods/GokuMod/companion_passives.txt = off -> every companion passive off, old and new; no file = ACIK; MODU SIFIRLA removes it).
--  REKABET (job 1455 rival mode, user: 'rivalry de kimse tek yemicek'): a rival never loses more than goku_companion_ai.REK_CAP (10 %) of
--  its real max health in one hit (the hits our Lua cannot cap before they land are cut here, after the hit, when it survived).
M.D_TAKE={UI=.60,MUI=.40,MUI2=.25,MUI3=.10};M.D_STEP={UI=.125,MUI=.05,MUI2=.025,MUI3=.0125};M.D_FREE=10;M.D_STEPX=5;M.D_LOWAT=.5;M.D_LOWPTS=2
M.D_ALIAS={VegetaVegitoUltra='UI',VegetaGogetaUI='UI',VegetaGogetaMUI='MUI',BrolyUI='MUI',VegetaKaleUI='UI',VegetaKaleMUI='MUI',VegetaKaleMUI2='MUI',VegetaKaleMUI3='MUI',VegetaCauliflaUI='UI',VegetaCauliflaMUI='MUI',VegetaCauliflaMUI2='MUI',VegetaCauliflaMUI3='MUI',VegetaKeflaMUI='MUI',VegetaKeflaMUI2='MUI',VegetaKeflaMUI3='MUI'}
M.D_FLAT=.20;M.D_AFTER=.8;M.D_RANGE=3500;M.D_PEN=.10;M.D_ARR_T=5;M.DLOG_MAX=300;M.DLOG_GAP=2;M.REACT_GAP=.1
M.SW_FILE='Mods/GokuMod/companion_passives.txt'
M.GOKU_FLAT_FORMS={Base=true,SSJ=true,SSJ2=true,SSJ3=true,SSJ4=true,SSJ5=true,SSJ6=true,SSJ6Primal=true,SSJ7Hell=true,SSG=true,SSB=true,SSB2=true,SSB3=true,SSB4=true,UltraDivine=true,CCGoku=true,GokuAFSSJ8=true,GokuAFSSJ9=true,GokuAFSSJ12=true,GokuTBSSJ4=true,GokuAFSSJ10=true}
-- pure: the dodge of a form -> 'ui', key | 'flat' | nil
function M.formDodge(form)
 if type(form)~='string'then return nil end
 local key=form:gsub('^Black','');key=M.D_ALIAS[key]or key
 if M.D_STEP[key]then return'ui',key end
 local flat=M.GOKU_FLAT_FORMS[form]==true
 if okFP and type(FP)=='table'and type(FP.gokuDodge)=='function'then local ok,v=pcall(FP.gokuDodge,form);if ok then flat=(tonumber(v)or 0)>0 end end
 if flat then return'flat'end
end
-- pure: job 1453 curve
function M.dCurve(ratio,step)
 step=tonumber(step)or 0
 if not(finite(ratio)and ratio>0)or ratio<=M.D_FREE then return 1 end
 return math.max(0,math.min(1,1-(ratio-M.D_FREE)/M.D_STEPX*step))
end
function M.dLowHp(hp,mx)hp,mx=tonumber(hp),tonumber(mx);if not(finite(hp)and finite(mx)and mx>0)then return 0 end;return math.max(0,(M.D_LOWAT-hp/mx)*100)*M.D_LOWPTS/100 end
-- pure: chance of one hit; kind / key from M.formDodge, pen = dodge_pen points (+ = lower), off = no dodge
function M.dodgeChance(kind,key,ratio,hp,mx,pen,off)
 if off or not kind then return 0 end
 if kind=='flat'then return M.D_FLAT end
 local step=M.D_STEP[key];if not step then return 0 end
 local c=M.dCurve(ratio,step)+M.dLowHp(hp,mx)
 pen=tonumber(pen)or 0;if c>0 and pen~=0 then c=c-pen end
 return math.max(0,math.min(1,c))
end
function M.dodgeTake(kind,key)if kind=='ui'then return M.D_TAKE[key]or 1 end;return 1 end
-- pure: attacker / defender power (sqrt(health ratio) x sqrt(damage ratio)), nil = unknown
function M.powerRatio(aHp,aDmg,dHp,dDmg)
 aHp,aDmg,dHp,dDmg=tonumber(aHp),tonumber(aDmg),tonumber(dHp),tonumber(dDmg)
 if not(finite(aHp)and finite(aDmg)and finite(dHp)and finite(dDmg))or aHp<=0 or aDmg<=0 or dHp<=0 or dDmg<=0 then return nil end
 local r=math.sqrt(aHp/dHp)*math.sqrt(aDmg/dDmg);if finite(r)then return r end
end
local swAt,swV=-10,true
function M.enabled()local now=os.clock();if now-swAt<1 and now>=swAt then return swV end;swAt=now
 local v;pcall(function()local f=io.open(M.SW_FILE,'r');if f then v=f:read('*l');f:close()end end)
 v=tostring(v or''):lower();swV=not(v:find('off',1,true)or v:find('kapali',1,true));return swV end
local fpAt,fpV=-10,true
local function formOn()local now=os.clock();if now-fpAt<1 and now>=fpAt then return fpV end;fpAt=now
 local function first(p)local h=io.open(p,'r');if not h then return''end;local s=h:read('*l')or'';h:close();return s end
 local okA,a=pcall(first,'Mods/GokuMod/fun_passives.txt');local okB,b=pcall(first,'Mods/GokuVisualPreview/vanilla.txt')
 fpV=not((okA and tostring(a):lower():find('off',1,true))or(okB and tostring(b):match('^%s*1')));return fpV end
M.formOn=formOn
local dlogN=0
local function dlog(s,e,key,text,log,force)
 if not log or dlogN>=M.DLOG_MAX then return end
 local now=os.clock();s.dlogAt=s.dlogAt or{};local at=s.dlogAt[key]
 if not force and at and now-at<M.DLOG_GAP and now>=at then return end;s.dlogAt[key]=now;dlogN=dlogN+1
 pcall(log,string.format('COMPANION_PASSIVE %s (%s) %s %s',ttl(e),e.friend and'dost'or(e.spar and'idman'or'dusman'),tostring(key),tostring(text)))
 if dlogN==M.DLOG_MAX then pcall(log,'COMPANION_PASSIVE job 1486: further form passive lines not logged this session')end
end
M.dlog=dlog
local function AIm()local m=package.loaded['goku_companion_ai'];if type(m)=='table'then return m end end
local function rekabet()local A=AIm();if A and type(A.balMode)=='function'then local ok,m=pcall(A.balMode);return ok and m=='rival'end;return false end
M.rekabet=rekabet
local PDMG={'MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','Damage'}
local function pos(o)local ok,p=pcall(function()return o:K2_GetActorLocation()end);if ok and p then return p end end
local function sideOf(x)return(x.friend and not x.spar)and'F'or'E'end
-- the attacker of a hit: the nearest hostile (the player for enemies / the sparring partner, companions of the other side, its native
-- target) within 35 m, else its current target / the player, else the last measured ratio
function M.attackerRatio(s,e,a,t,owner,pawn,list)
 local now=os.clock();local C=s.arC;if C and now-C.at<.25 and now>=C.at then return C.r,C.who,C.actor end
 local st=e.hero and e.hero.stats;local rh=tonumber(st and st.health);local rd=tonumber(prop(a,'Damage'))or tonumber(st and st.damage)
 if st then if rh then rh=rh*(tonumber(st.vk)or 1) end;if rd then rd=rd*(tonumber(st.vdk)or 1) end end -- job 1491 VIRTUAL_STATS
 local A=pos(a);local cands={}
 if(not e.friend or e.spar)and valid(pawn)then
  local ph=tonumber(prop(owner,'HealthMaximumPlayer'));local pd=0;for _,k in ipairs(PDMG)do local v=tonumber(prop(owner,k));if finite(v)and v>pd then pd=v end end
  local fr=1;pcall(function()fr=tonumber(require('goku_power_fraction').fraction())or 1 end);if fr==0 then fr=1e-12 end
  cands[#cands+1]={actor=pawn,hp=ph and ph*fr,dmg=pd,who='oyuncu',main=true}
 end
 for _,x in ipairs(list or{})do if x~=e and not x.removed and not x.deadAt and valid(x.actor)and sideOf(x)~=sideOf(e)and type(x.hero)=='table'and type(x.hero.stats)=='table'then
  cands[#cands+1]={actor=x.actor,hp=tonumber(x.hero.stats.health)*(tonumber(x.hero.stats.vk)or 1),dmg=(tonumber(prop(x.actor,'Damage'))or tonumber(x.hero.stats.damage))*(tonumber(x.hero.stats.vdk)or 1),who=ttl(x),main=t~=nil and fname(t)==fname(x.actor)}end end
 if t and valid(t)and not entryOf(list,t)and fname(t)~=fname(pawn)and fname(t)~=fname(owner)then cands[#cands+1]={actor=t,hp=maxHp(t),dmg=best(t),who=(fname(t)or'npc'):match('([^%.]+)$')or'npc',main=true}end
 local pick,bd=nil,M.D_RANGE*M.D_RANGE
 for _,c in ipairs(cands)do local P=pos(c.actor);if A and P then local d=(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2;if d<bd then pick,bd=c,d end end end
 if not pick then for _,c in ipairs(cands)do if c.main then pick=c;break end end end
 local r=pick and M.powerRatio(pick.hp,pick.dmg,rh,rd)or nil
 if r then s.dRatio=r else r=s.dRatio end
 s.arC={at=now,r=r,who=pick and pick.who or'?',actor=pick and pick.actor};return r,s.arC.who,s.arC.actor
end
local function clearReact(a)
 set(a,'Stunned',false);local stopped=false
 pcall(function()local inst=prop(a,'Mesh'):GetAnimInstance();local m=inst:GetCurrentActiveMontage();if not(m and m:IsValid())then return end
  local n=m:GetFullName():lower();if n:find('animmontage_',1,true)then return end;local sh=n:match('[%.:]([^%.:]+)$')or n
  for _,w in ipairs({'hitreact','hit_react','react','stun','flinch','stagger','knock','hurt','impact','getup','get_up','launch'})do if sh:find(w,1,true)then stopped=true;break end end
  if sh:find('^hit')or sh:find('_hit',1,true)then stopped=true end
  if stopped then inst:Montage_Stop(.05,m)end end)
 return stopped
end
M.clearReact=clearReact
-- per tick (end of M.tick): the dodge of the current form for the NEXT hit + the pre-hit TAKE share (goku_companion_dr e.cpKeep)
function M.dodgePrep(s,e,form,fam,now,log)
 if vanilla()then s.dg=nil;e.cpKeep=nil;return end
 local kind,key=M.formDodge(form)
 if kind=='flat'and not formOn()then kind=nil end
 local pen,off=0,false
 if fam=='Kale'and s.berserk then pen=pen+M.D_PEN end
 if fam=='Vegito'and on('vegito_confident')and(s.ratio or 0)>.75 then pen=pen+M.D_PEN end
 if fam=='Caulifla'and on('caulifla_genius')and s.stronger then pen=pen-M.D_PEN end
 if fam=='Vegeta'and on('vegeta_arrogance')and s.fight.on and now-(s.fight.at or -1e9)<M.D_ARR_T and now>=(s.fight.at or 0)then off=true end
 s.dg=kind and{kind=kind,key=key,pen=pen,off=off}or nil
 local take=kind and not off and M.dodgeTake(kind,key)or 1
 e.cpKeep=(take<1)and take or nil
 if kind~=s.dgKind then s.dgKind=kind;if kind then dlog(s,e,kind=='ui'and'UI_DODGE'or'GOKU_DODGE',string.format('form %s: %s',tostring(form),kind=='ui'and string.format('%s kacisi (oran <= x10 %%100, her +5x -%g puan; kacamazsa hasar x%.2f)',key,M.D_STEP[key]*100,take)or'%20 kacis'),log,true)end end
end
-- a measured hit (real health s.hp -> hp): dodge / after-window, REKABET cap, no-stagger passives; returns the new real health or nil
function M.onHit(s,e,a,t,owner,pawn,list,api,hp,mx,fam,log)
 if vanilla()then return nil end
 local now=os.clock();local taken=s.hp-hp;if not(taken>0 and finite(mx)and mx>0)then return nil end
 local sc=(okDR and DR.scaleOf)and DR.scaleOf(e)or 1;local nm=tonumber(prop(a,'HealthMax'))
 local function put(real)local nat=real*sc;if finite(nm)then nat=math.min(nm,nat)end;writeHealth(a,nat,nil);e.drHp=nat;e.lastHp=nat;return real end
 local new=nil;local D=s.dg
 if D and D.kind then
  if s.dWin and now<s.dWin and now>=s.dWin-M.D_AFTER-1 then new=put(s.hp)
  else
   local r,who,act=M.attackerRatio(s,e,a,t,owner,pawn,list)
   local ch=M.dodgeChance(D.kind,D.key,r,s.hp,mx,D.pen,D.off)
   local tag=D.kind=='ui'and'UI_DODGE'or'GOKU_DODGE'
   if math.random()<ch then
    s.dWin=now+M.D_AFTER;new=put(s.hp);s.dodges=(s.dodges or 0)+1;clearReact(a)
    local A=AIm();if A and type(A.dodgeFx)=='function'then pcall(A.dodgeFx,e,a,act,api,punchFlight(a))end
    dlog(s,e,tag,string.format('KACTI %s sans %%%.0f (saldiran %s guc x%s, can %%%.0f) -%.4g geri verildi [%d]',D.key or'flat',ch*100,tostring(who),r and string.format('%.3g',r)or'?',s.hp/mx*100,taken,s.dodges),log)
   else
    dlog(s,e,tag..'_FAIL',string.format('yedi sans %%%.0f (saldiran %s guc x%s) hasar %.4g%s',ch*100,tostring(who),r and string.format('%.3g',r)or'?',taken,D.kind=='ui'and string.format(' (TAKE x%.2f vurustan once uygulandi)',M.dodgeTake(D.kind,D.key))or''),log)
   end
  end
 end
 if new==nil and not e.friend and not e.shenron and rekabet()then -- job 1511: not the Shenron rival -- job 1493 REKABET_FLOOR: 10 % cap + the 30 % floor (a drop that still landed is put back)
  local A=AIm();local capK=(A and tonumber(A.REK_CAP))or .10;local flK=(A and tonumber(A.BAL_FLOOR))or .30;local cap,fl=capK*mx,flK*mx
  local want=hp;if taken>cap*1.0001 then want=s.hp-cap end
  if want<fl then want=(s.hp>fl)and fl or s.hp end
  if want>hp then new=put(want);dlog(s,e,'REKABET_CAP',string.format('vurus %.4g -> %.4g (sinir %%%g, taban %%%g) can %%%.0f',taken,s.hp-new,capK*100,flK*100,new/mx*100),log)end
 end
 if new==nil or new<s.hp then
  local nr=false
  if fam=='Gogeta'and on('gogeta_cool')then nr='gogeta_cool'elseif fam=='Broly'and on('broly_unstoppable')and(new or hp)<mx*.5 then nr='broly_unstoppable'end
  if nr and(not s.reactAt or now>=s.reactAt or now<s.reactAt-1)then s.reactAt=now+M.REACT_GAP;if clearReact(a)then dlog(s,e,nr,'darbe tepkisi / sersemleme kesildi',log)end end
 end
 return new
end
-- ---------------------------------------------------------------------------------------------------------------- one companion tick
-- e: goku_companions entry, a: its actor, api: goku_companions api (skills), list: all entries, vt: game seconds, pawn / owner: the player
function M.tick(e,a,api,list,vt,pawn,owner,log)
 registerHook()
 local h=e.hero;if type(h)~='table'or not valid(a)then return end
 local s=state(e);local now=os.clock();vt=tonumber(vt)or now
 local c,fresh=wrap(h);if not c then return end
 local src=c.__src
 local form=okDR and DR.formName(e)or nil;local fam=M.family(form);s.fam=fam
 if s.form==nil then s.form=form;s.seenForms[form or'?']=true
 elseif form~=s.form then local from=s.form;s.form=form;formChanged(s,e,from,form,log)end
 -- target / fight -------------------------------------------------------------------------------------------------------------------
 local isPlayer=(not e.friend)or e.spar~=nil
 local t
 if isPlayer then local php=tonumber(prop(owner,'HealthPlayer'));if valid(pawn)and not(php and php<=0)then t=pawn end
 else t=prop(a,'SeenActorAI');if not alive(t)then t=alive(e.target)and e.target or nil end end
 local busy=t~=nil and dist(a,t)<M.FIGHT_D
 if busy then s.lastBusy=now;if not s.fight.on then fightStart(s,e,now)end
 elseif s.fight.on and now-(s.lastBusy or now)>M.GRACE then fightEnd(s,e,a,log)end
 -- strength (1 s): me = current power (no passive damage), base = form stats (Ikari aim)
 local powF=s.powF or 1
 if busy and(now-s.oppAt>=1 or now<s.oppAt or s.tName~=fname(t))then s.oppAt=now;s.tName=fname(t)
  local r,x=oppRating(t,isPlayer,owner,list);s.opp=r;s.oppEntry=x
 elseif not busy then s.opp=nil;s.oppEntry=nil end
 local me0=M.rating(tonumber(src.health)*(tonumber(src.vk)or 1),tonumber(src.damage)*(tonumber(src.vdk)or 1));local me=me0 and me0*powF -- job 1491 VIRTUAL_STATS
 local ratio=(finite(s.opp)and finite(me)and me>0)and s.opp/me or nil
 s.stronger=s.fight.on and finite(ratio)and ratio>M.BAND or false
 s.weaker=s.fight.on and finite(ratio)and ratio>0 and ratio<1/M.BAND or false
 -- own health (real, DR pool removed) -----------------------------------------------------------------------------------------------
 local nh,nm=tonumber(prop(a,'Health')),tonumber(prop(a,'HealthMax'))
 local hp,mx=realHealth(e,nh),realHealth(e,nm)
 if finite(hp)and finite(mx)and mx>0 then s.ratio=math.max(0,math.min(1,hp/mx))end
 if finite(hp)and finite(mx)and mx>0 and finite(s.hp)and finite(s.mx)and rel(mx,s.mx)<1e-6 and hp<s.hp and hp>0 then
  local taken=s.hp-hp
  -- absorb (enemy / sparring partner): the whole hit is given back
  if not e.friend then
   local why
   if now<s.keflaUntil and fam=='Kefla'and on('kefla_double')then why='kefla_double'
   elseif fam=='Vegito'and on('vegito_shield')and now-s.shieldAt>=30 then why='vegito_shield';s.shieldAt=now
   elseif fam=='Trunks'and on('trunks_warning')and s.fight.on and not s.warned and now-(s.fight.at or now)<=10 and taken>=mx*.05 then why='trunks_warning';s.warned=true
   elseif fam=='Gogeta'and on('gogeta_perfect')and s.fight.on and not s.gogetaUsed then why='gogeta_perfect';s.gogetaUsed=true;if t then behind(a,t)end end
   if why then
    local sc=(okDR and DR.scaleOf)and DR.scaleOf(e)or 1;local back=math.min(nm or s.hp*sc,s.hp*sc)
    writeHealth(a,back,nil);e.drHp=back;e.lastHp=back;hp=s.hp;taken=0
    clog(s,e,why,string.format('darbe %.4g emildi',s.hp-realHealth(e,nh)),log)
   end
  end
  if taken>0 then local okH,r=pcall(M.onHit,s,e,a,t,owner,pawn,list,api,hp,mx,fam,log);if okH and finite(r)then hp=r;taken=math.max(0,s.hp-hp)elseif not okH and(M.hitErrN or 0)<5 then M.hitErrN=(M.hitErrN or 0)+1;dlog(s,e,'ERROR',tostring(r),log,true)end end -- job 1486 dodge / REKABET cap / no stagger
  if taken>0 then
   s.hurtAt=now;s.quietSince=now;if s.fight.on then s.clean=false end
   if fam=='Broly'and on('broly_rage')then s.broly=math.min(.50,(s.broly or 0)+taken/mx*.10);s.brolyUntil=now+10;clog(s,e,'broly_rage',string.format('-%%%.2f can -> +%%%.1f 10 sn',taken/mx*100,s.broly*100),log)end
   if fam=='Vegeta'and on('vegeta_knees')then s.lostAcc=s.lostAcc+taken/mx;while s.lostAcc>=.20 do s.lostAcc=s.lostAcc-.20;s.knees=math.min(5,s.knees+1)end end
   if s.vain>0 then s.vain=0 end;s.combo=0
  end
 end
 if finite(hp)and finite(mx)then s.hp=e.friend and mx or hp;s.mx=mx end -- a friend is refilled to full right after this call
 -- hits on its target ---------------------------------------------------------------------------------------------------------------
 if t then
  local th
  if isPlayer then th=tonumber(prop(owner,'HealthPlayer'))
  elseif s.oppEntry then th=realHealth(s.oppEntry,tonumber(prop(t,'Health')))
  else for _,k in ipairs({'Health','HealthAI','Health64'})do local v=tonumber(prop(t,k));if finite(v)then th=v;break end end end
  local key=fname(t)
  if finite(th)and s.tKey==key and finite(s.tH)and th<s.tH and s.fight.on then
   s.hits=s.hits+1;s.lastHit=now;s.imp=0
   if fam=='Vegeta'and on('vegeta_pride')and s.stronger and s.veg<.30 then s.veg=math.min(.30,s.veg+.02)end
   if fam=='Caulifla'and on('caulifla_learn')then local b=math.min(.30,math.floor(s.hits/10)*.03);if b>s.caul then s.caul=b;clog(s,e,'caulifla_learn',s.hits..' isabet -> +%'..math.floor(b*100+.5),log)end end
   if now-s.comboAt>1.5 then s.combo=0 end;s.combo=s.combo+1;s.comboAt=now
   s.firstHit=false;if s.knees>0 then s.knees=s.knees-1 end
  end
  s.tKey=key;s.tH=th
 else s.tKey=nil;s.tH=nil end
 -- timers ---------------------------------------------------------------------------------------------------------------------------
 -- allies: the other companions of the same side (the sparring partner has none); a friend also counts the player
 local side=e.spar and'S'or(e.friend and'F'or'E')
 local allyDown=false
 if side~='S'then
  for _,x in ipairs(list or{})do if x~=e and not x.spar and(x.friend and'F'or'E')==side and x.deadAt and vt-x.deadAt<=3 and vt>=x.deadAt and x.deadAt~=s.downSeen then allyDown=true;s.downSeen=x.deadAt end end
  if side=='F'then local d=rawget(_G,'GokuFriendDownAt');if finite(d)and d~=s.friendDownSeen and now-d<=3 and now>=d then allyDown=true;s.friendDownSeen=d end end
 end
 if fam=='Gohan'and on('gohan_hidden')and now>=s.gohanCd and(allyDown or(finite(hp)and hp>0 and s.ratio<=.10))then
  s.gohanUntil=now+20;s.gohanCd=now+60;clog(s,e,'gohan_hidden',allyDown and'muttefik dustu -> x2 20 sn'or'can %10 -> x2 20 sn',log);ctoast(e,'gohan_hidden','GIZLI POTANSIYEL! x2')
 end
 if fam=='Broly'and on('broly_cheelai')and allyDown and now>=s.rageCd then s.rageUntil=now+20;s.rageCd=now+60;clog(s,e,'broly_cheelai','muttefik yenildi -> 20 sn x2',log);ctoast(e,'broly_cheelai','KONTROLSUZ OFKE! x2')end
 -- Gohan scholar: the same target for 30 s
 if fam=='Gohan'and on('gohan_scholar')and s.fight.on and s.tKey then if s.lockKey~=s.tKey then s.lockKey=s.tKey;s.lockSince=now end;s.scholar=now-s.lockSince>=30 else s.scholar=false end
 -- Goku teleport reflex
 if M.gokuLike(fam,'goku_transmission')and on('goku_transmission')and s.fight.on and t and finite(hp)and hp>0 and s.ratio<.15 and now>=s.transCd then
  if behind(a,t)then s.transCd=now+60;clog(s,e,'goku_transmission',string.format('can %%%.0f -> hedefin arkasi',s.ratio*100),log);ctoast(e,'goku_transmission','ISINLANMA REFLEKSI!')end
 end
 -- Goku Genki Dama: 10 s in a fight without a hit taken -> the next beam x3
 if fam=='Goku'and on('goku_genki')and s.fight.on then if not s.genki and now-s.quietSince>=10 then s.genki=true;clog(s,e,'goku_genki','hazir: siradaki isin x3',log)end else s.genki=false end
 -- Goku excitement vs a stronger target
 if fam=='Goku'and on('goku_excite')and s.stronger then local ev=M.exciteEvery(ratio)
  if not s.exAt then s.exAt=now+ev elseif now>=s.exAt and s.ex<.50 then s.exAt=now+ev;s.ex=math.min(.50,s.ex+.05);clog(s,e,'goku_excite','+%'..math.floor(s.ex*100+.5),log)end
 else s.exAt=nil end
 -- Kale berserk / Caulifla impatient / Kefla vain / Kale backstab
 s.berserk=fam=='Kale'and on('kale_berserk')and finite(hp)and hp>0 and s.ratio<.30
 if fam=='Caulifla'and on('caulifla_impatient')and s.fight.on and s.lastHit then local idle=now-s.lastHit-10;s.imp=idle>0 and math.min(.30,math.floor(idle)*.02)or 0 else s.imp=0 end
 if fam=='Kefla'and on('kefla_vain')and s.combo>=3 and now-s.comboAt>1.5 then s.combo=0;if s.vain<.30 then s.vain=math.min(.30,s.vain+.05);clog(s,e,'kefla_vain','kombo -> +%'..math.floor(s.vain*100+.5),log)end end
 s.back=1
 if fam=='Kale'and on('kale_backstab')and t and s.fight.on then pcall(function()local F=t:GetActorForwardVector();local q=t:K2_GetActorLocation();local P=a:K2_GetActorLocation();local d=M.facing(F.X,F.Y,P.X-q.X,P.Y-q.Y)
  if d>.5 then s.back=.90 elseif d<-.5 then s.back=1.30 end end)end
 -- Vegeta rival: the target is a Goku (the player in a Goku form, or a Goku companion)
 s.rival=false
 if fam=='Vegeta'and on('vegeta_rival')and t then
  if isPlayer then local C=HC();s.rival=C and C.S and C.S.fam=='Goku'or false
  elseif s.oppEntry then s.rival=okDR and M.family(DR.formName(s.oppEntry))=='Goku'or false end
 end
 -- Kale KONTROL KAYBI: Berserk forms, every 5 s a small ki burst on its target within 6 m (bosses skipped)
 if fam=='Kale'and on('kale_lostcontrol')and tostring(form):find('^VegetaKaleBerserk')and s.fight.on and t and now>=s.burstAt and dist(a,t)<=M.BURST_R then
  s.burstAt=now+M.BURST_EVERY
  local boss=false;pcall(function()boss=(not isPlayer)and require('goku_npc_power').isBoss(t)==true end)
  if not boss and api and api.skills and api.skills.damage then local amt=clamp((tonumber(c.damage)or 1)*M.BURST_X*.1) --[[ job 1414b: ki blast x0.10 like the beams ]];pcall(api.skills.damage,t,amt,a,vt);clog(s,e,'kale_lostcontrol',string.format('ki patlamasi %.4g',amt),log)end
 end
 -- Vegito smirk: enemy above 50 % health heals 1 % of max every 10 s (a friend is always full)
 if not e.friend and fam=='Vegito'and on('vegito_smirk')and s.ratio>.50 then
  if not s.vegitoAt then s.vegitoAt=now+10 elseif now>=s.vegitoAt then s.vegitoAt=now+10
   local h0,m0=tonumber(prop(a,'Health')),tonumber(prop(a,'HealthMax'));if finite(h0)and finite(m0)and h0>0 and h0<m0 then local nv=math.min(m0,h0+m0*.01);writeHealth(a,nv,nil);e.drHp=nv;e.lastHp=nv;s.hp=realHealth(e,nv)end end
 else s.vegitoAt=nil end
 -- allies near (1 s): own buffs, buffs from allied companions, Broly Cheelai DR share
 if now-s.auraAt>=1 or now<s.auraAt then s.auraAt=now
  local aura=1;local gang,father,sister,cheelai=false,false,false,false;local share=0
  if side~='S'then
   for _,x in ipairs(list or{})do if x~=e and not x.removed and not x.spar and not x.deadAt and(x.friend and'F'or'E')==side and valid(x.actor)then
    local d=dist(a,x.actor);local xf=M.family(okDR and DR.formName(x)or nil)
    if d<=M.ALLY_D then
     if xf=='Gohan'and on('gohan_teacher')then aura=aura*1.15 end
     if xf=='Caulifla'and fam=='Kale'and on('caulifla_gang')then aura=aura*1.20 end
     if xf=='Trunks'and fam=='Vegeta'and on('trunks_father')then aura=aura*1.15 end
     if xf=='Kale'then gang=true end;if xf=='Vegeta'then father=true end;if xf=='Caulifla'then sister=true end
    end
    if d<=M.CHEELAI_D then cheelai=true
     if xf=='Broly'and on('broly_cheelai')and okDR then local ok,pct=pcall(DR.effective,x);if ok and finite(pct)then share=math.max(share,pct/2)end end
    end
   end end
   if side=='F'and valid(pawn)then local C=HC();local pf=C and C.S and C.S.fam;local d=dist(a,pawn) -- the player as an ally (its own buffs on friends stay in goku_hero_passives4/5)
    if d<=M.ALLY_D then if pf=='Kale'then gang=true end;if pf=='Vegeta'then father=true end;if pf=='Caulifla'then sister=true end end
    if d<=M.CHEELAI_D then cheelai=true end
   end
  end
  s.aura=aura;s.drAdd=share
  s.gang=fam=='Caulifla'and on('caulifla_gang')and gang;s.father=fam=='Trunks'and on('trunks_father')and father
  s.sister=fam=='Kale'and on('kale_sister')and sister;s.cheelai=fam=='Broly'and on('broly_cheelai')and cheelai
 end
 -- beam (one companion beam = idle -> charge / fire / end -> idle) ---------------------------------------------------------------
 local sk=e.skills;local st=type(sk)=='table'and sk.state or'idle'
 if st~='idle'and st~=nil then
  if not s.beam then local x=1;local kind=tostring(sk.kind or'?')
   if M.gokuLike(fam,'goku_kame')and on('goku_kame')then x=x*1.20 end
   local genki=fam=='Goku'and on('goku_genki')and s.genki==true;if genki then x=x*3;clog(s,e,'goku_genki','isin x3 ('..kind..')',log)end
   if fam=='Kefla'and on('kefla_potara')then x=x*1.25 end
   if fam=='Kefla'and on('kefla_crazy')and math.random()<.20 then x=x*1.30;clog(s,e,'kefla_crazy','isin +%30 ('..kind..')',log)end
   if fam=='Vegeta'and on('vegeta_finalflash')and type(e.ai)=='table'and(tonumber(e.ai.ki)or 0)>=90 then x=x*1.30;dlog(s,e,'vegeta_finalflash','ki >= 90 -> isin +%30 ('..kind..')',log)end -- job 1486
   if fam=='Gogeta'and on('gogeta_soul')and now>=s.soulCd and s.oppEntry and not isPlayer then s.soulCd=now+60;state(s.oppEntry).stripUntil=now+15;clog(s,e,'gogeta_soul','hedef '..ttl(s.oppEntry)..' guclenmeleri 15 sn silindi',log)end
   s.beam={x=x,genki=genki}
  end
 elseif s.beam then if s.beam.genki then s.genki=false;s.quietSince=now end;s.beam=nil end
 -- factors ----------------------------------------------------------------------------------------------------------------------
 local van=vanilla();local d,melee,rate=1,1,1;local fight=s.fight.on
 if not van then
  if s.gokuUntil>now and M.gokuLike(fam,'goku_limit')and on('goku_limit')then d=d*1.25 end
  if s.ex>0 and fam=='Goku'and on('goku_excite')then d=d*(1+s.ex);rate=rate*(1+s.ex)end
  if fam=='Vegeta'then
   if s.veg>0 and on('vegeta_pride')then d=d*(1+s.veg)end
   if s.rival then d=d*1.25 end
   if s.arrogant and fight and not s.stronger and on('vegeta_arrogance')then d=d*1.30 end
   if s.knees>0 and on('vegeta_knees')then d=d*2 end
  end
  if fam=='Gohan'then
   if s.gohanUntil>now and on('gohan_hidden')then d=d*2 end
   if s.scholar then d=d*1.15 end
   if s.firstHit and fight and on('gohan_peace')then d=d*.80 end
  end
  if fam=='Trunks'and s.father then d=d*1.15 end
  if fam=='Broly'then
   if s.broly>0 and s.brolyUntil>now and on('broly_rage')then d=d*(1+s.broly);if fight and on('broly_innocent')then d=d*(1+s.broly)end end
   if s.cheelai then d=d*1.15 end;if s.rageUntil>now and on('broly_cheelai')then d=d*2 end
  end
  if fam=='Kale'then
   if s.berserk then melee=melee*1.40 end
   if on('kale_shy')and s.ratio<=.70 then d=d*1.10 end
   if s.sister then d=d*1.25 end;if s.back~=1 then d=d*s.back end
  end
  if fam=='Caulifla'then
   if s.caul>0 and on('caulifla_learn')then d=d*(1+s.caul)end
   if s.weaker and on('caulifla_genius')then d=d*1.20 end
   if s.gang then d=d*1.20;rate=rate*1.20 end
   if s.natUntil>now and form==s.natForm and on('caulifla_natural')then d=d*1.20 end
   if s.imp>0 then d=d*(1-s.imp)end
  end
  if fam=='Kefla'and s.vain>0 and on('kefla_vain')then d=d*(1+s.vain)end
  if fam=='Vegito'and on('vegito_confident')and s.ratio>.75 then d=d*1.20 end
  if s.master and fight and on('herkes_master')then d=d*1.10 end
  if okFP and type(FP)=='table'and formOn()then -- job 1486 form passives (goku_form_passives, FORM PASIFLERI switch): Ultra Ego damage, Caulifla / Goku speed ladder
   local okU,ue=pcall(FP.ultraEgoFactor,form,hp,mx);if okU and finite(ue)and ue>1 then d=d*ue;if not s.ueLogAt or now>=s.ueLogAt or now<s.ueLogAt-10 then s.ueLogAt=now+5;dlog(s,e,'ULTRA_EGO',string.format('hasar x%.3g (can %%%.0f)',ue,(s.ratio or 1)*100),log)end end
   local okS,sb=pcall(FP.speedBonus,form);if okS and finite(sb)and sb>0 then rate=rate*(1+sb)end
  end
  d=d*(s.aura or 1)
 end
 if not finite(d)or d<=0 then d=1 end
 -- power: Broly Ikari climb / SSJ growth (same goku_broly_growth object as the player) -------------------------------------------
 local pf=1
 if not van and okG and fam=='Broly'then
  s.growth=s.growth or Growth.new();s.growth:select(form)
  local info=nil
  if form=='BrolyIkari'then info={ratio=(finite(s.opp)and finite(me0)and me0>0)and s.opp/me0 or nil,applied=10,hp=s.ratio or 1}end
  local ok,g=pcall(function()return s.growth:tick(now,true,info)end);if ok and finite(g)and g>0 then pf=g end
  if form=='BrolyIkari'and(s.growth.target or 0)>s.growth:value()and(not s.ikariLogAt or now>=s.ikariLogAt)then s.ikariLogAt=now+5
   clog(s,e,'IKARI_RAGE',string.format('x%.4g -> hedef x%.4g (rakip %s, can %%%.0f, kapanma %gs)',s.growth:value(),s.growth.target,isPlayer and'oyuncu'or tostring(s.tName or'?'):match('([^%.]+)$')or'?',(s.ratio or 1)*100,Growth.closeTime(s.ratio or 1)),log)end
 else s.growth=nil end
 pf=math.max(1e-6,math.min(5e7,pf))
 -- apply ------------------------------------------------------------------------------------------------------------------------
 local wantH=clamp((tonumber(src.health)or 1)*pf)
 if e.spar then wantH=c.health -- the sparring pool (x4) is not rescaled
 elseif fresh or(rel(c.health,wantH)>1e-3 and(now>=(s.hAt or 0)or now<(s.hAt or 0)-5))or(pf==1 and rel(c.health,wantH)>1e-9)then
  local oldH=tonumber(c.health)or wantH;c.health=wantH;s.hAt=now+M.H_GAP
  if rel(oldH,wantH)>1e-9 then
   local real=realHealth(e,tonumber(prop(a,'Health')));local r=(finite(real)and oldH>0)and math.max(.0001,math.min(1,real/oldH))or 1
   writeHealth(a,wantH*r,wantH);e.drS=nil;e.drLast=nil;e.lastHp=nil;e.drHp=nil
   if finite(s.hp)then s.hp=s.hp*wantH/oldH end;s.mx=wantH
   if not s.hLogged or rel(s.hLogged,pf)>.05 then s.hLogged=pf;clog(s,e,'POWER',string.format('guc x%.4g -> can %.6g',pf,wantH),log)end
  end
 end
 s.powF=wantH/math.max(1e-30,tonumber(src.health)or 1)
 if e.spar then s.powF=pf end
 local base=(tonumber(src.damage)or 1)*pf
 local beam=s.beam and s.beam.x or 1
 c.damage=clamp(base*d*beam)
 local nat=clamp(base*d*melee)
 if fresh or not s.wD or rel(s.wD,nat)>1e-6 then set(a,'Damage',nat);s.wD=nat end
 local rt=math.max(M.MIN_RATE,math.min(M.MAX_RATE,rate));if not finite(rt)then rt=1 end;e.cpRate=rt
 s.d,s.melee,s.pf=d,melee,pf
 do local okD,r=pcall(M.dodgePrep,s,e,form,fam,now,log);if not okD and(M.prepErrN or 0)<5 then M.prepErrN=(M.prepErrN or 0)+1;dlog(s,e,'ERROR',tostring(r),log,true)end end -- job 1486 next-hit dodge + TAKE pre-scale
 if not van and fam=='Broly'and on('broly_endless')and type(e.ai)=='table'and tonumber(e.ai.ki)and e.ai.ki<10 then e.ai.ki=10 end -- job 1486 SONSUZ DAYANIKLILIK (rival AI ki)
 return s
end
return M
