-- Claude 2026-11-07 job 1397 HERO_PASSIVES2 (user 22:29 'o saydigin pasifleri ekle'): ten new hero passives, one per hero, on top of
-- the older form passives (goku_form_passives / goku_power_extras / costume passives are unchanged). Driven by goku_hero_core.
--  Goku     SINIRLARI ASMAK   health < 20 % and the first change in this fight into a form not used in it yet -> +25 % power 30 s, once
--  Vegeta   SAIYAN GURURU     every hit on a STRONGER target (fight ratio > 1.10) -> +2 % damage, max +30 %, reset at fight end
--  Gohan    GIZLI POTANSIYEL  a friend companion within 40 m goes down, or health <= 10 % -> x2 damage 20 s, 60 s cooldown
--  Trunks   KILIC USTASI      a crit (goku_power_extras) ignores half of the target's DR: companion / enemy DR pool (job 1355/1358,
--                             incl. the Broly / Kale / Kefla ladders of a DB enemy); native armour: none known in 9 Days
--  Broly    EFSANEVI OFKE     health lost x 10 % (of max) -> damage bonus, 10 s window refreshed by every hit, max +50 %
--  Kale     BERSERK           health < 30 %: MeleeDamage +40 %, UI dodge chance -10 points (goku_instinct), damage reduction -10 points
--  Caulifla HIZLI OGRENEN     every 10 hits in a fight -> +3 % damage, max +30 %, reset at fight end
--  Kefla    POTARA GUCU       native ki gain while charging (PowerUp?) counted twice (health regen untouched); beams +25 % (KameMenu)
--  Gogeta   KUSURSUZ FUZYON   once per fight the first hit that lands is dodged + instant counter (VisualPreview instinct + KameMenu)
--  Vegito   ALAYCI GUC        health > 50 %: every 10 s +1 % max health and +5 % max ki
local M={VERSION=1397,
 GOKU_LOW=.20,GOKU_X=.25,GOKU_TIME=30,
 VEG_STEP=.02,VEG_CAP=.30,
 GOHAN_X=2,GOHAN_TIME=20,GOHAN_CD=60,GOHAN_LOW=.10,GOHAN_RECENT=3,
 BROLY_SHARE=.10,BROLY_TIME=10,BROLY_CAP=.50,
 KALE_LOW=.30,KALE_MELEE=.40,KALE_PEN=.10,
 CAUL_EVERY=10,CAUL_STEP=.03,CAUL_CAP=.30,
 KEFLA_KI=2,KEFLA_BEAM=.25,
 VEGITO_HP=.50,VEGITO_EVERY=10,VEGITO_HEAL=.01,VEGITO_KI=.05}
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function pct(v)return math.floor(v*100+.5)end
-- pure maths (unit tested)
function M.vegetaAdd(s)return math.min(M.VEG_CAP,(s or 0)+M.VEG_STEP)end
function M.cauliflaBonus(hits)return math.min(M.CAUL_CAP,math.floor((hits or 0)/M.CAUL_EVERY)*M.CAUL_STEP)end
function M.brolyAdd(b,taken,mx)if not finite(taken)or not finite(mx)or mx<=0 or taken<=0 then return b or 0 end;return math.min(M.BROLY_CAP,(b or 0)+taken/mx*M.BROLY_SHARE)end
-- native health to remove for a crit that ignores half the DR: the observed drop d is d / s real health (pool scaled by s = 1 / keep);
-- normal crit = d more native (x2). Real total wanted = 2 x raw x (1 - DR / 2), raw = d, DR = 1 - 1 / s -> extra native = d x s.
function M.critNative(d,s)if not finite(s)or s<=1 then return d end;return d*s end
function M.kalePenalty(r)return math.max(0,(r or 0)-M.KALE_PEN)end
local T={gokuUntil=0,gokuUsed=false,seen={},veg=0,gohanUntil=0,gohanCd=0,downSeen=nil,broly=0,brolyUntil=0,kale=false,hits=0,caul=0,
 kiLast=nil,vegitoAt=nil}
M.T=T
local function fam(C)return C.S.fam end
local function isGoku(n)local ok,FP=pcall(require,'goku_form_passives');return ok and type(FP)=='table'and FP.isGoku and FP.isGoku(n)end
function M.init(C)end
function M.fightStart(C,id)
 T.gokuUsed=false;T.seen={};if C.S.form then T.seen[C.S.form]=true end
 if T.veg>0 or T.caul>0 then C.markDirty()end;T.veg=0;T.hits=0;T.caul=0
end
function M.fightEnd(C,id)
 if T.veg>0 then C.log('vegeta_pride',string.format('dovus %d bitti, +%%%d sifirlandi',id,pct(T.veg)))end
 if T.caul>0 then C.log('caulifla_learn',string.format('dovus %d bitti, %d isabet, +%%%d sifirlandi',id,T.hits,pct(T.caul)))end
 if T.veg>0 or T.caul>0 then C.markDirty()end;T.veg=0;T.hits=0;T.caul=0;T.seen={}
end
function M.formChanged(C,from,to)
 local now=os.clock()
 if C.S.fight.on and isGoku(to)and C.on('goku_limit')and not T.gokuUsed and not T.seen[to]and(C.S.ratioHp or 1)<M.GOKU_LOW and from~=to then
  T.gokuUsed=true;T.gokuUntil=now+M.GOKU_TIME;C.markDirty()
  C.toast('goku_limit',string.format('SINIRLARI ASMAK! +%%%d guc %d sn',pct(M.GOKU_X),M.GOKU_TIME),'1,.75,.2',3,0)
  C.log('goku_limit',string.format('%s -> %s can %%%.0f, +%%%d %d sn (dovus %d)',tostring(from),tostring(to),(C.S.ratioHp or 0)*100,pct(M.GOKU_X),M.GOKU_TIME,C.S.fight.id))
 end
 if to then T.seen[to]=true end
 if T.kale then T.kale=false;C.markDirty()end
end
function M.onHit(C,t,loss)
 if not C.S.fight.on then return end
 local f=fam(C)
 if f=='Vegeta'and C.on('vegeta_pride')and C.stronger()and T.veg<M.VEG_CAP then
  T.veg=M.vegetaAdd(T.veg);C.markDirty()
  C.toast('vegeta_pride',string.format('SAIYAN GURURU +%%%d',pct(T.veg)),'.4,.6,1',1.5,.8)
  C.log('vegeta_pride',string.format('guclu rakip x%.3g -> +%%%d',C.S.fight.ratio or 0,pct(T.veg)))
 end
 if f=='Caulifla'and C.on('caulifla_learn')then
  T.hits=T.hits+1;local b=M.cauliflaBonus(T.hits)
  if b>T.caul then T.caul=b;C.markDirty();C.toast('caulifla_learn',string.format('HIZLI OGRENEN +%%%d',pct(b)),'1,.5,.8',1.5,0)
   C.log('caulifla_learn',string.format('%d isabet -> +%%%d',T.hits,pct(b)))end
 end
end
function M.onHurt(C,taken,hp,mx)
 if fam(C)=='Broly'and C.on('broly_rage')then
  local b=M.brolyAdd(T.broly,taken,mx);local now=os.clock()
  if b>T.broly+1e-9 or now>=T.brolyUntil then C.markDirty()end
  T.broly=b;T.brolyUntil=now+M.BROLY_TIME
  if b>=.01 then C.toast('broly_rage',string.format('EFSANEVI OFKE +%%%d',pct(b)),'.4,1,.4',1.5,1)end
  C.log('broly_rage',string.format('-%.4g can (%%%.2f) -> +%%%.1f 10 sn',taken,taken/mx*100,b*100))
 end
end
local function setKi(a,v)pcall(function()a:SetPropertyValue('KiMeter',v)end)end
function M.tick(C,now)
 local S=C.S;local f=fam(C);local a=S.actor;local hp,mx=S.hp,S.mx
 -- Goku timer
 if T.gokuUntil>0 and now>=T.gokuUntil then T.gokuUntil=0;C.markDirty();C.log('goku_limit','bitti')end
 -- Broly window
 if T.broly>0 and(now>=T.brolyUntil or f~='Broly'or not C.on('broly_rage'))then T.broly=0;C.markDirty()end
 -- Kale berserk
 local k=f=='Kale'and C.on('kale_berserk')and finite(hp)and hp>0 and(S.ratioHp or 1)<M.KALE_LOW
 if k~=T.kale then T.kale=k;C.markDirty()
  if k then C.toast('kale_berserk',string.format('BERSERK! yakin dovus +%%%d',pct(M.KALE_MELEE)),'.5,1,.3',2.5,0);C.log('kale_berserk',string.format('acik (can %%%.0f)',(S.ratioHp or 0)*100))
  else C.log('kale_berserk','kapali')end
 end
 -- Gohan
 if f=='Gohan'and C.on('gohan_hidden')then
  local down=rawget(_G,'GokuFriendDownAt');local fresh=finite(down)and down~=T.downSeen and now-down<=M.GOHAN_RECENT and now>=down
  local low=finite(hp)and hp>0 and(S.ratioHp or 1)<=M.GOHAN_LOW
  if finite(down)then T.downSeen=down end
  if now>=T.gohanCd and(fresh or low)then
   T.gohanUntil=now+M.GOHAN_TIME;T.gohanCd=now+M.GOHAN_CD;C.markDirty()
   C.toast('gohan_hidden',string.format('GIZLI POTANSIYEL! x%d hasar %d sn',M.GOHAN_X,M.GOHAN_TIME),'1,.85,.3',3,0)
   C.log('gohan_hidden',fresh and'dost yoldas dustu'or string.format('can %%%.0f',(S.ratioHp or 0)*100))
  end
 elseif finite(rawget(_G,'GokuFriendDownAt'))then T.downSeen=rawget(_G,'GokuFriendDownAt')end
 if T.gohanUntil>0 and now>=T.gohanUntil then T.gohanUntil=0;C.markDirty()end
 -- Kefla ki charge x2 (only the native rise since our last sample, our own write is the new baseline)
 if f=='Kefla'and C.on('kefla_potara')and C.valid(a)then
  local pawn=S.pawn;local ch=C.prop(pawn,'PowerUp?');if type(ch)~='boolean'then ch=C.prop(a,'PowerUp?')end
  local ki,km=tonumber(C.prop(a,'KiMeter')),tonumber(C.prop(a,'KiMeterMaximum'))
  if ch==true and finite(ki)and finite(km)and km>0 and finite(T.kiLast)and ki>T.kiLast and ki<km then
   local add=(ki-T.kiLast)*(M.KEFLA_KI-1);local nk=math.min(km,ki+add);setKi(a,nk);ki=nk
   T.kiN=(T.kiN or 0)+1;if T.kiN%25==1 then C.log('kefla_potara',string.format('ki sarji x%d: +%.4g',M.KEFLA_KI,add))end
  end
  T.kiLast=ki
 else T.kiLast=nil end
 -- Vegito regen
 if f=='Vegito'and C.on('vegito_smirk')and finite(hp)and finite(mx)and mx>0 and hp>0 and hp/mx>M.VEGITO_HP and C.valid(a)then
  if not T.vegitoAt then T.vegitoAt=now+M.VEGITO_EVERY
  elseif now>=T.vegitoAt then T.vegitoAt=now+M.VEGITO_EVERY
   local nh=math.min(mx,hp+mx*M.VEGITO_HEAL)
   if nh>hp then pcall(function()a:SetPropertyValue('HealthPlayer',nh);a:WidgetHealth()end)end
   local ki,km=tonumber(C.prop(a,'KiMeter')),tonumber(C.prop(a,'KiMeterMaximum'))
   if finite(ki)and finite(km)and km>0 and ki<km then setKi(a,math.min(km,ki+km*M.VEGITO_KI))end
   C.toast('vegito_smirk',string.format('ALAYCI GUC +%%%d can +%%%d ki',pct(M.VEGITO_HEAL),pct(M.VEGITO_KI)),'.5,.8,1',1.5,9)
   C.log('vegito_smirk',string.format('+%.4g can, +%%%d ki',nh-hp,pct(M.VEGITO_KI)))
  end
 else T.vegitoAt=nil end
end
function M.damage(C)
 local f=fam(C);local now=os.clock();local d=1
 if T.gokuUntil>now and isGoku(C.S.form)and C.on('goku_limit')then d=d*(1+M.GOKU_X)end
 if f=='Vegeta'and T.veg>0 and C.on('vegeta_pride')then d=d*(1+T.veg)end
 if f=='Gohan'and T.gohanUntil>now and C.on('gohan_hidden')then d=d*M.GOHAN_X end
 if f=='Broly'and T.broly>0 and T.brolyUntil>now and C.on('broly_rage')then d=d*(1+T.broly)end
 if f=='Caulifla'and T.caul>0 and C.on('caulifla_learn')then d=d*(1+T.caul)end
 return d
end
function M.stat(C,s)if T.kale and s=='MeleeDamage'and C.on('kale_berserk')then return 1+M.KALE_MELEE end;return 1 end
function M.liveDR(C,name,r)if T.kale and C.on('kale_berserk')then return M.kalePenalty(r)end;return r end
function M.critExtra(C,t,d,n)
 if fam(C)~='Trunks'or not C.on('trunks_sword')then return d end
 local row=C.drOf(t);if not row or not finite(row.s)or row.s<=1 then return d end
 local x=M.critNative(d,row.s)
 C.toast('trunks_sword','KILIC USTASI: DR yarim etkili','1,.85,.2',1.2,1)
 C.log('trunks_sword',string.format('kritik, hedef DR %%%s (x%.6g havuz): ek %.4g yerine %.4g',tostring(row.pct),row.s,d,x))
 return x
end
function M.bridge(C,t)
 local f=fam(C);local beam=1
 if f=='Kefla'and C.on('kefla_potara')then beam=beam*(1+M.KEFLA_BEAM)end
 t.beam_x=string.format('%.6g',beam*(tonumber(t.beam_x)or 1))
 t.dodge_pen=tostring((tonumber(t.dodge_pen)or 0)+((T.kale and C.on('kale_berserk'))and M.KALE_PEN or 0)) -- additive (later jobs add / subtract)
 t.gogeta=(f=='Gogeta'and C.on('gogeta_perfect')and C.S.fight.on)and tostring(C.S.fight.id)or'0'
end
return M
