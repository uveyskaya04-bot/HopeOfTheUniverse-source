-- Claude 2026-11-07 job 1399 HERO_PASSIVES4 (user 22:35 'ucuncu listeyi de ekle'): 14 more hero passives (GokuMod part, goku_hero_core v2).
--  Goku     GENKI DAMA          ki full + 10 s without a hit taken -> bridge genki <id>: GokuKameMenu x3 on the next beam (used -> re-arm)
--  Goku     SAIYAN IYILESMESI   60 s after a senzu (goku_fun _G.GokuSenzuEatenAt) _G.GokuZenkaiLow = 0.35 (goku_fun Zenkai threshold)
--  Vegeta   BIG BANG HAMLESI    3 dodges in a fight (instinct_stats.txt successes) -> bridge bigbang <id>: the next Kamehameha-engine
--                               charge fills at once (GokuKameMenu charge hook), then 3 more dodges re-arm it
--  Vegeta   RAKIP TAKINTISI     lock-on target = a Numpad 3 GOKU companion (DR live title 'GOKU ...', not Black) -> +25 % damage
--  Gohan    OGRETMEN            friendly companions within 40 m: their native damage fields x1.15 (restored when it ends)
--  Trunks   GELECEKTEN UYARI    first 10 s of a fight: the first hit >= 5 % of max health is given back (beam stand-in), once per fight
--  Broly    SONSUZ DAYANIKLILIK ki never below 10 % (200 ms floor)
--  Broly    KONTROLSUZ GUC      every 3rd Broly transformation (not to Base) goes one form higher (goku_form_passives ladder order) through
--                               main.lua _G.GokuHeroSelectForm (queued); back to Base resets the count
--  Kale     UTANGAC GUC         health > 70 %: damage taken -10 % (BROLY refund path, liveDR); below: damage +10 %
--  Caulifla GANGLERIN LIDERI    a friendly Kale companion within 40 m -> +20 % damage + attack speed for us, its damage x1.2
--  Kefla    CILGIN ENERJI       GokuKameMenu (bridge en_kefla_crazy): every beam 20 % chance -> that beam +30 %
--  Vegito   VEGITO KALKANI      one hit every 30 s is absorbed completely
--  Herkes   DOVUS RUHU          every 10 % of max health lost in a fight -> native ki gain while charging +5 % (reset at fight end)
--  Herkes   USTA DOVUSCU        a fight without a hit taken -> +10 % damage for the whole next fight
local M={VERSION=1399,GENKI_QUIET=10,BB_DODGES=3,RIVAL_X=.25,TEACH_X=1.15,TEACH_D=4000,WARN_T=10,WARN_MIN=.05,KI_FLOOR=.10,SHY_HP=.70,
 SHY_DR=.10,SHY_X=.10,GANG_X=.20,SHIELD_CD=30,SPIRIT_STEP=.10,SPIRIT_X=.05,MASTER_X=.10,USED='Mods/GokuKameMenu/hero_used.txt',
 DODGE_FILE='Mods/GokuVisualPreview/instinct_stats.txt'}
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local T={hurtAt=-1e9,genki=0,genkiArmed=false,bb=0,bbArmed=false,dodge0=nil,usedAt=-10,used={},warned=false,fightAt=0,trans=0,shieldAt=-1e9,
 taken=0,kiLast=nil,cleanFight=true,master=false,masterNext=false,rival=false,gang=false,buffs={},buffAt=-10}
M.T=T
local function fam(C)return C.S.fam end
local function isGoku(n)local ok,FP=pcall(require,'goku_form_passives');return ok and type(FP)=='table'and FP.isGoku and FP.isGoku(n)end
local function famOf(n)local ok,PE=pcall(require,'goku_power_extras');if ok and type(PE)=='table'and PE.family then return PE.family(n)end end
M.famOf=famOf
local function readUsed(now)
 if now-T.usedAt<.5 and now>=T.usedAt then return T.used end;T.usedAt=now;local t={}
 pcall(function()local f=io.open(M.USED,'r');if f then for l in f:lines()do local k,v=l:match('^(%S+)%s+(%S+)');if k then t[k]=v end end;f:close()end end)
 T.used=t;return t
end
local function dodges()local s=io.open(M.DODGE_FILE,'r');if not s then return 0 end;local l=s:read('*l')or'';s:close();return tonumber(l:match('^(%d+)'))or 0 end
-- companion damage buff: native damage fields x f (a value someone else wrote becomes the new base, so nothing compounds)
local KEYS;local function keys()if KEYS then return KEYS end;local ok,N=pcall(require,'goku_npc_power');KEYS=(ok and type(N)=='table'and N.DAMAGE)or{'Damage','MeleeDamage','BigProjectileDamage','MultiProjectileDamage','BeamDamage'};return KEYS end
local function close(a,b)return finite(a)and finite(b)and math.abs(a-b)<=math.max(1e-9,math.abs(b)*1e-6)end
function M.buff(C,a,f,tag)
 local ok,key=pcall(function()return a:GetFullName()end);if not ok then return end
 local r=T.buffs[key]or{a=a,base={},w={},f={}};T.buffs[key]=r;r.a=a;r.f[tag]=f~=1 and f or nil
 local x=1;for _,v in pairs(r.f)do x=x*v end
 for _,k in ipairs(keys())do local cur=tonumber(C.prop(a,k))
  if finite(cur)then
   if not(r.w[k]and close(cur,r.w[k]))then r.base[k]=cur end
   local want=math.min(3e38,r.base[k]*x)
   if not close(cur,want)then pcall(function()a:SetPropertyValue(k,want)end)end;r.w[k]=want
  end
 end
 if x==1 then T.buffs[key]=nil end
end
local function buffFriends(C,tag,f,pred,maxD)
 local seen={}
 for _,c in ipairs(C.companions())do if c.friend and not c.dead and C.valid(c.actor)then
  local want=(f~=1 and(c.d or 1e9)<=maxD and(not pred or pred(c)))and f or 1
  local ok,key=pcall(function()return c.actor:GetFullName()end)
  if want~=1 or(ok and T.buffs[key]and T.buffs[key].f[tag])then M.buff(C,c.actor,want,tag)end
  if ok then seen[key]=true end
 end end
 for key,r in pairs(T.buffs)do if r.f[tag]and not seen[key]then r.f[tag]=nil end end
end
function M.fightStart(C,id)
 T.dodge0=dodges();T.bb=0;T.bbArmed=false;T.warned=false;T.fightAt=os.clock();T.taken=0;T.cleanFight=true
 T.master=T.masterNext and C.on('herkes_master');T.masterNext=false;if T.master then C.toast('herkes_master','USTA DOVUSCU: bu dovus +%10','1,.85,.3',2.5,0)end
 C.markDirty()
end
function M.fightEnd(C,id)
 if C.on('herkes_master')and T.cleanFight then T.masterNext=true;C.log('herkes_master','dovus '..id..' hasarsiz bitti -> sonraki dovus +%10')end
 T.master=false;T.taken=0;T.bbArmed=false;C.markDirty()
end
function M.formChanged(C,from,to)
 if fam(C)=='Broly'and C.on('broly_uncontrolled')and from~=to then
  if to=='BrolyBase'or to=='Base'then T.trans=0 else
   T.trans=T.trans+1
   if T.trans%3==0 then
    local ok,FP=pcall(require,'goku_form_passives');local nxt
    if ok and type(FP.order)=='table'then for i,e in ipairs(FP.order)do if e.name==to then nxt=FP.order[i+1]and FP.order[i+1].name end end end
    local sel=rawget(_G,'GokuHeroSelectForm')
    if nxt and type(sel)=='function'then
     local okT,Tr=pcall(require,'goku_travel_guard')
     local run=function()local ok2,e=pcall(sel,nxt);if not ok2 then C.log('broly_uncontrolled',tostring(e))end end
     if okT and Tr.queue then Tr.queue(run,'hero_broly_up')else run()end
     C.toast('broly_uncontrolled','KONTROLSUZ GUC! '..tostring(nxt):gsub('^Broly',''),'.4,1,.4',2.5,0);C.log('broly_uncontrolled',tostring(to)..' -> '..tostring(nxt))
    end
   end
  end
 end
end
function M.absorb(C,taken,hp,mx)
 local now=os.clock();local f=fam(C)
 if f=='Vegito'and C.on('vegito_shield')and now-T.shieldAt>=M.SHIELD_CD then T.shieldAt=now;C.toast('vegito_shield','VEGITO KALKANI: darbe emildi','.5,.8,1',1.5,0);C.log('vegito_shield',string.format('%.4g emildi',taken));return taken end
 if f=='Trunks'and C.on('trunks_warning')and C.S.fight.on and not T.warned and now-T.fightAt<=M.WARN_T and taken>=mx*M.WARN_MIN then
  T.warned=true;C.toast('trunks_warning','GELECEKTEN UYARI: kacildi','.6,.9,1',1.5,0);C.log('trunks_warning',string.format('ilk buyuk darbe %.4g kacinildi',taken));return taken end
 return 0
end
function M.onHurt(C,taken,hp,mx)
 T.hurtAt=os.clock();if C.S.fight.on then T.cleanFight=false;T.taken=T.taken+taken/mx end
end
function M.liveDR(C,name,r)
 if fam(C)=='Kale'and C.on('kale_shy')and(C.S.ratioHp or 0)>M.SHY_HP then return 1-(1-r)*(1-M.SHY_DR)end
 return r
end
function M.tick(C,now)
 local S=C.S;local f=fam(C);local a=S.actor
 local ki,km=tonumber(C.prop(a,'KiMeter')),tonumber(C.prop(a,'KiMeterMaximum'))
 local used=readUsed(now)
 -- Genki Dama
 if isGoku(S.form)and C.on('goku_genki')then
  if T.genkiArmed and used.genki==tostring(T.genki)then T.genkiArmed=false;T.hurtAt=now;C.log('goku_genki','kullanildi')end
  if not T.genkiArmed and finite(ki)and finite(km)and km>0 and ki>=km*.999 and now-T.hurtAt>=M.GENKI_QUIET then T.genki=T.genki+1;T.genkiArmed=true
   C.toast('goku_genki','GENKI DAMA HAZIR: siradaki isin x3','1,.95,.5',2.5,0);C.log('goku_genki','hazir #'..T.genki)end
 else T.genkiArmed=false end
 -- Saiyan recovery
 local eat=rawget(_G,'GokuSenzuEatenAt')
 _G.GokuZenkaiLow=(isGoku(S.form)and C.on('goku_heal')and finite(eat)and now-eat<=60 and now>=eat)and .35 or nil
 -- Big Bang
 if f=='Vegeta'and C.on('vegeta_bigbang')and S.fight.on and T.dodge0 then
  if T.bbArmed and used.bigbang==tostring(T.bb)then T.bbArmed=false;T.dodge0=dodges();C.log('vegeta_bigbang','kullanildi')end
  if not T.bbArmed and dodges()-T.dodge0>=M.BB_DODGES then T.bb=T.bb+1;T.bbArmed=true;C.toast('vegeta_bigbang','BIG BANG HAZIR: aninda tam sarj','.4,.6,1',2.5,0);C.log('vegeta_bigbang','3 kacis -> hazir')end
 elseif not S.fight.on then T.bbArmed=false end
 -- Rival obsession
 local rv=false
 if f=='Vegeta'and C.on('vegeta_rival')and S.pawn then local t=C.lockOf(a,S.pawn);local row=t and C.drOf(t)
  local ti=row and tostring(row.title or''):upper()or'';rv=ti:find('GOKU',1,true)~=nil and not ti:find('BLACK',1,true)end
 if rv~=T.rival then T.rival=rv;C.markDirty();if rv then C.toast('vegeta_rival','RAKIP TAKINTISI +%25','.4,.6,1',1.5,3)end end
 -- Broly ki floor
 if f=='Broly'and C.on('broly_endless')and finite(ki)and finite(km)and km>0 and ki<km*M.KI_FLOOR then pcall(function()a:SetPropertyValue('KiMeter',km*M.KI_FLOOR)end)ki=km*M.KI_FLOOR end
 -- Fighting spirit: native ki rise while charging x (1 + 5 % per 10 % taken)
 local sp=(C.on('herkes_spirit')and S.fight.on)and math.floor(T.taken/M.SPIRIT_STEP+1e-9)*M.SPIRIT_X or 0
 if sp>0 and finite(ki)and finite(km)then local ch=C.prop(S.pawn,'PowerUp?');if type(ch)~='boolean'then ch=C.prop(a,'PowerUp?')end
  if ch==true and finite(T.kiLast)and ki>T.kiLast and ki<km then local nk=math.min(km,ki+(ki-T.kiLast)*sp);pcall(function()a:SetPropertyValue('KiMeter',nk)end);ki=nk end
 end
 T.kiLast=ki
 -- Gang leader (friend Kale) / Teacher (all friends within 40 m), 1 s
 if now-T.buffAt>=1 or now<T.buffAt then T.buffAt=now
  local gang=f=='Caulifla'and C.on('caulifla_gang')and C.friendNear(M.TEACH_D,function(c)return famOf(c.form)=='Kale'end)~=nil
  if gang~=T.gang then T.gang=gang;C.markDirty();if gang then C.toast('caulifla_gang','GANGLERIN LIDERI +%20','1,.5,.8',2,0)end end
  buffFriends(C,'gang',gang and 1+M.GANG_X or 1,function(c)return famOf(c.form)=='Kale'end,M.TEACH_D)
  buffFriends(C,'teach',(f=='Gohan'and C.on('gohan_teacher'))and M.TEACH_X or 1,nil,M.TEACH_D)
 end
end
function M.damage(C)
 local d=1;local f=fam(C)
 if T.rival and f=='Vegeta'and C.on('vegeta_rival')then d=d*(1+M.RIVAL_X)end
 if f=='Kale'and C.on('kale_shy')and(C.S.ratioHp or 1)<=M.SHY_HP then d=d*(1+M.SHY_X)end
 if T.gang and f=='Caulifla'and C.on('caulifla_gang')then d=d*(1+M.GANG_X)end
 if T.master and C.S.fight.on and C.on('herkes_master')then d=d*(1+M.MASTER_X)end
 return d
end
function M.rate(C)if T.gang and fam(C)=='Caulifla'and C.on('caulifla_gang')then return 1+M.GANG_X end;return 1 end
function M.bridge(C,t)
 if T.genkiArmed then t.genki=tostring(T.genki)end
 if T.bbArmed then t.bigbang=tostring(T.bb)end
 if fam(C)=='Kefla'and C.on('kefla_crazy')then t.en_kefla_crazy='1'end
end
return M
