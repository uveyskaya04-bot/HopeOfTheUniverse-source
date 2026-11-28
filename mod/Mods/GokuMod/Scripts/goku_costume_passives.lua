-- Claude 2026-11-05 job 1190/1192 COSTUME_PASSIVES (user 22:24 + 22:41/22:43, project doc claude/20261105-goku-costume-passives.md).
-- GokuMod, player only. Data driven: M.PASSIVES maps a Goku / Black wardrobe costume id (wardrobe.lua rows) to its passive; a costume
-- that is not in the table has NO passive. A passive is active only while the player wears that costume in a Goku or Black form;
-- `forms` limits it further (form names without the Black prefix: Base, SSJ2, SSJ3, SSJ4, SSB..SSB4).
-- The worn costume is read from the shared wardrobe markers (/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.GokuCostume<name>,
-- bIsFullyLoaded = selected), the same objects every Lua state sees.
-- main.lua uses:  M.stat(statName)  -> factor for one damage stat (general damage x per-stat: Suit beam, scythe sword, EOZ melee)
--                 M.playRate()      -> attack speed (JJK)
--                 M.combine(r)      -> damage-taken reduction combined with the Broly share: 1-(1-r)(1-c)
--                 M.tick(...)       -> 200 ms; returns true when factors changed (form re-apply). Also runs: Viltrumite, OmniMan takedown,
--                                      XP hook, Akatsuki attacker count, FnF Vegeta check, Yardrat Ki refund, YardratGlasses beam cut,
--                                      Superman heal x2, WorldCup move speed. DripGoku no-stun runs on its own 50 ms loop.
-- GrandPriest (25 % UI dodge in non-UI forms) lives in GokuVisualPreview goku_instinct.lua and reads the same marker.
-- Off: Mods/GokuMod/fun_costumepassives.txt = off.
local M={}
local SCY={text='Tirpanli enerji kilicina +%50 hasar',scythe=1.5}
local XP={text='+%50 XP',xp=1.5}
local VIL={text='Cani %50 altindaki rakiplere +%20 hasar',lowBonus=.20}
local KI={text='Ki kullanimi -%50',kiSave=.5}
local function SUP(when)return{text=(when=='day'and'Gunduz'or'Gece')..': tum hasar statlari x5, iyilesme x2',sun=when,all=5,heal=2}end
local GT={text='SSJ4: +%25 hasar, alinan hasar -%25',forms={SSJ4=true},dmg=1.25,reduction=.25}
M.PASSIVES={
 -- batch 1 (22:24)
 OmniMan={text='F (takedown) saldirisi 2 kat vurur',takedown=2},
 Suit={text='Beam hasari +%5',stat={BeamDamage=1.05}},
 Viltrumite=VIL,ViltrumiteUI=VIL,ViltrumiteUISign=VIL, -- 22:45: the UI variants get the same passive
 GrandPriest={text='%25 ihtimalle UI kacisi (UI formlari haric)',uiDodge=.25},
 JJK={text='Normal saldirilar %10 daha hizli',rate=1.10},
 GPOutfit=XP,GalacticPatrol=XP,GPOutfitDamaged=XP,GPOutfitDamaged2=XP,
 GokuBlackGi=SCY,
 BattleArmor={text='Alinan hasar -%25',reduction=.25},
 -- batch 2 (22:41)
 Akatsuki={text='Sana saldiran her rakip icin +%2 hasar (max +%10)',attackers=.02,attackersMax=.10},
 BlackSuit=SCY,BlackSuitDamaged=SCY,BlackOutfit=SCY,BlackRippedGi=SCY,BlackGiGV=SCY,BlackGiRingless=SCY,BlackGiRing=SCY,
 CrimsonMasked=SCY,CrimsonFullPower=SCY,CrimsonFullPowerAlt=SCY,CrimsonLegendary=SCY,CrimsonMasked2=SCY,CrimsonMaskedRose=SCY,
 PM={text='Alinan hasar -%10',reduction=.10},
 BardockArmor={text='Base formda +%25 hasar',forms={Base=true},dmg=1.25},
 FnF={text='Vegeta yanindayken +%25 hasar',vegetaNear=1.25},
 Whis={text='SSJ Blue formlarinda +%25 hasar',forms={SSB=true,SSB2=true,SSB3=true,SSB4=true},dmg=1.25},
 WrathDragon={text='SSJ3: +%25 hasar',forms={SSJ3=true},dmg=1.25},
 Yardrat=KI,
 YardratGlasses={text='Ki kullanimi -%50, beam hasari -%25',kiSave=.5,beamCut=.25},
 EOZ={text='Base formda: alinan hasar -%50, vurus yetenekleri +%50',forms={Base=true},reduction=.50,melee=1.5},
 GT=GT,GTNew=GT,
 Mid={text='SSJ2: +%25 hasar',forms={SSJ2=true},dmg=1.25},
 SupermanBlue=SUP('day'),SupermanBlueNoCape=SUP('day'),SupermanBlack=SUP('night'),SupermanBlackNoCape=SUP('night'),
 DripGoku={text='Sersemletilemez',noStun=true},
 WorldCupGoku={text='Hareket hizi +%25',speed=1.25},
 -- no passive: Original, Casual, Daima (NA), RaditzGi, RippedShirt, STPGoku, Early*, NeoEarly*, End, End1, Jog (unknown), the rest
}
M.SCYTHES={BlackScythe=true,Reaper=true}
local function valid(o)if type(o)~='userdata'and type(o)~='table'then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function name(o)return valid(o)and o:GetFullName()or''end
local function line(path)local f=io.open(path,'r');if not f then return nil end;local v=f:read('*l');f:close();return v end
local function dist2(a,b)return(a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2 end
local log=function(s)print('[GokuMod] '..s..'\n')end
local function toast(text,rgb,sec)pcall(function()local t=io.open('Mods/GokuKameMenu/toast.txt','a');if t then t:write(text..'|'..(rgb or'1,1,1')..'|'..tostring(sec or 3)..'\n');t:close()end end)end

local S={cur=nil,curAt=-10,on=true,onAt=-10,family=nil,form=nil,factorKey=nil,scytheAt=-10,scythe=false,vil=nil,td={},hooks={},hookAt=0,
 xpLogs=0,tdLogs=0,shown=nil,atk=0,atkAt=-10,veg=false,vegAt=-10,ki=nil,hp=nil,proj={},projOn=false,projNear=false,speedRecs={},stunLogs=0}
M.state=S
local rows
local function wardrobeRows()if not rows then local ok,w=pcall(require,'wardrobe');rows=ok and w.rows or{}end;return rows end
local markers={}
local function marker(n)
 local m=markers[n]
 if not valid(m)then m=StaticFindObject('/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.GokuCostume'..n);markers[n]=valid(m)and m or nil end
 return markers[n]
end
function M.worn(now)
 now=now or os.clock()
 if now-S.curAt<.5 and S.curRaw then return S.curRaw end
 S.curAt=now;local found='Original'
 for i,r in ipairs(wardrobeRows())do if i>1 then local m=marker(r.name);if m and prop(m,'bIsFullyLoaded')==true then found=r.name;break end end end
 S.curRaw=found;return found
end
function M.enabled()
 local now=os.clock();if now-S.onAt>=2 then S.onAt=now;S.on=not((line('Mods/GokuMod/fun_costumepassives.txt')or''):lower():match('^%s*off'))end
 return S.on
end
local function gokuFamily(f)return f=='Goku'or f=='Black'end
-- Claude 2026-11-22 job 2290 COSTUME_IDENTITY (user 15:40: 'Goku'da da Vegeta'da da Yardrat kostumu var veya her heroda Viltrumite -
--  ayni kostumler ayni pasifi vs kullansin'): a costume of ANOTHER hero that is the same outfit as a Goku passive costume (same name on
--  its card, matched by hand, exact names only) uses that Goku costume's passive, its hover text and its price (goku_costume_lock.price).
--  Unlocks stay per hero costume id (buying Yardrat on Goku does not open it on Vegeta). Matching key: the card label (Vegeta-data heroes:
--  per-form slot label incl. XF cards; DBSZ outfit catalogue: outfit label) upper-cased, Turkish letters folded, trailing '(FORM)' groups
--  dropped, spaces collapsed -> M.SHARED_LABELS; Broly by costume name -> M.SHARED_BROLY. Player hero only (Numpad 3 companions have no
--  costume passives, as before). Goku / Black: unchanged (wardrobe marker). Form-limited passives (forms=): job 2291 M.heroFormKey maps
--  the other hero's form to the Goku form key (Vegeta SSJ4 = SSJ4, Vegeta Blue = SSB, Base / Scouter / Z End / GT base = Base ...).
M.SHARED_LABELS={
 ['VILTRUMITE']='Viltrumite',['VILTRUMITE SH']='Viltrumite', -- Vegeta, Gohan (SH = Super Hero cut), Broly below
 ['GALACTIC PATROL']='GalacticPatrol',['G. PATROL HASAR']='GPOutfitDamaged',['G. PATROL HASAR 2']='GPOutfitDamaged2', -- Vegeta
 ['TAKIM ELBISE']='Suit', -- Vegeta
 ['YARDRAT']='Yardrat', -- Vegeta
 ['CRIMSON MASKED']='CrimsonMasked',['CRIMSON MASKED FP']='CrimsonFullPower',['CRIMSON MASKED FP 2']='CrimsonFullPowerAlt', -- Vegeta, Trunks, Kefla
 -- Claude 2026-11-22 job 2291 (user 18:16 'evet elinden geldigince eslestir'): the questions of job 2290 + damaged / jacketless variants
 ['TAKIM HASARLI']='Suit', -- Vegeta damaged suit
 ['YARDRAT 2']='Yardrat', -- Vegeta Blue 2nd Yardrat (same material set, no glasses part)
 ['INVINCIBLE OMNI']='OmniMan',['INVINCIBLE OMNI MASKESIZ']='OmniMan', -- Gohan Omni-Man suit (OMNI GOD = a Vegeta form outfit, separate)
 ['SAIYAN ZIRHI']='BattleArmor',['BLUE ARMOR']='BattleArmor',['BLUE ARMOR HASAR']='BattleArmor',['BLUE ARMOR (BOT) HASAR']='BattleArmor',['BUU ZIRH']='BattleArmor', -- Saiyan battle armour (Vegito, Vegeta)
 ['WHIS']='Whis',['WHIS BATTLE SUIT']='Whis', -- Vegeta
 ['GT OUTFIT']='GT',['GT OUTFIT WITHOUT JACKET']='GT',['GT']='GT',['GT 2']='GT', -- Vegeta, Gohan, Gogeta
 ['END']='EOZ',['END HASAR']='EOZ', -- Vegeta end of Z
}
M.SHARED_BROLY={Viltrumite='Viltrumite',CrimsonBroly='CrimsonMasked'}
local FOLD={{'\196\177','I'},{'\196\176','I'},{'\197\159','S'},{'\197\158','S'},{'\196\159','G'},{'\196\158','G'},{'\195\188','U'},{'\195\156','U'},{'\195\182','O'},{'\195\150','O'},{'\195\167','C'},{'\195\135','C'}}
function M.normLabel(s)
 s=tostring(s or'');for _,p in ipairs(FOLD)do s=s:gsub(p[1],p[2])end
 s=s:upper():gsub('%s+',' '):gsub('^ ',''):gsub(' $','')
 local b;repeat b=s;s=s:gsub('%s*%b()$','')until s==b
 return s
end
function M.sharedKey(label)if label==nil then return nil end;local k=M.SHARED_LABELS[M.normLabel(label)];if k and M.PASSIVES[k]then return k end end
local function loadedOr(n)local m=package.loaded[n];if type(m)~='table'then local ok,r=pcall(require,n);m=ok and type(r)=='table'and r or nil end;return m end
local function vegData()return loadedOr('goku_vegeta_assets')end
local function dbszFam(fam)local D=loadedOr('dbsz_parts');return D and type(D.families)=='table'and D.families[fam]or nil end
function M.vegLabel(form,slot)
 local V=vegData();if not(V and form and slot)then return nil end
 local l=((V.costume_labels or{})[form]or{})[slot];if l then return l end
 for _,r in ipairs(V.costumes or{})do if r.name==slot then return r.title or r.name end end
end
function M.outfitLabel(fam,oid)local P=dbszFam(fam);for _,o in ipairs(P and P.outfits or{})do if o.id==oid then return o.label or o.id end end end
local keyCache={}
-- costume id (goku_costume_lock ids: Goku:<n> / Broly:<n> / <Fam>:<form>:<slot> / <Fam>:outfit:<id>) -> the Goku wardrobe name whose
-- passive / price it shares, or nil. A Goku id returns its own name.
function M.keyOf(id)
 id=tostring(id or'')
 local g=id:match('^Goku:(.+)$');if g then return g end
 local c=keyCache[id];if c~=nil then return c or nil end
 local k,known
 local b=id:match('^Broly:(.+)$')
 if b then k=M.SHARED_BROLY[b];known=true
 else local fam,oid=id:match('^([^:]+):outfit:(.+)$')
  if fam then k=M.sharedKey(M.outfitLabel(fam,oid));known=dbszFam(fam)~=nil
  else local _,form,slot=id:match('^([^:]+):([^:]+):(.+)$');if form then k=M.sharedKey(M.vegLabel(form,slot));known=vegData()~=nil else known=true end end
 end
 if k and not M.PASSIVES[k]then k=nil end
 if k or known then keyCache[id]=k or false end -- not cached while the hero data is not loaded yet
 return k
end
local function dbszOn()local v=line('Mods/GokuKameMenu/dbsz_skeleton.txt');if v==nil then return true end;return(v:gsub('%s+$',''))=='on'end -- = main.lua dbszOn
-- the worn costume as a PASSIVES key: Goku / Black = M.worn (unchanged); Broly = selected Broly costume; Vegeta-data heroes = the DBSZ
-- outfit (catalogue on) or the form's slot. S.shared = true when a non-Goku costume maps to a Goku passive.
S.wkAt=-10
function M.wornKey(family,form,now)
 now=now or os.clock();S.shared=false
 if gokuFamily(family)then return M.worn(now)end
 if now-S.wkAt<.5 and now>=S.wkAt and S.wkFam==family and S.wkForm==form then S.shared=S.wkKey~=nil;return S.wkKey end
 S.wkAt,S.wkFam,S.wkForm=now,family,form
 local k
 pcall(function()
  if family=='Broly'then local B=package.loaded['goku_broly_assets'];if type(B)=='table'and B.selectedCostume then k=M.keyOf('Broly:'..tostring(B.selectedCostume()))end;return end
  if type(form)~='string'or not form:find('^Vegeta')then return end
  local P=family~='MiniVegeta'and dbszFam(family)
  if P and P.outfits and #P.outfits>0 and dbszOn()then
   local f=io.open('Mods/GokuKameMenu/dbsz_outfit.txt','r');local oid
   if f then for ln in f:lines()do local a,o=ln:match('^(%w+)=(%S+)');if a==family then oid=o end end;f:close()end
   if oid then k=M.keyOf(family..':outfit:'..oid);return end
  end
  local V=vegData();if V and V.effectiveCostume then k=M.keyOf(tostring(family)..':'..form..':'..tostring(V.effectiveCostume(form)))end
 end)
 S.wkKey=k;S.shared=k~=nil;return k
end
function M.formKey(form)return(tostring(form or''):gsub('^Black',''))end
-- Claude 2026-11-22 job 2291 FORM_EQUIV: another hero's form -> the Goku form key the costume passives' forms= use (Base, SSJ, SSJ2, SSJ3,
--  SSJ4, SSB, SSB2, SSB3). Hero prefix (Vegeta / Trunks / Gohan / Gogeta / Vegito / Kale / Caulifla / Kefla / Mini / Broly) dropped, then
--  M.FORM_EQUIV; a form without an equivalent (God, UI, Beast, AF, Ultra Ego ...) keeps its own name = no form-limited passive there.
M.FORM_EQUIV={Scouter='Base',ZEnd='Base',GT='Base',Super='SSJ',ZEndSSJ='SSJ',GTSSJ='SSJ',FullPowerSSJ='SSJ',Majin='SSJ2',AFSSJ3='SSJ3',BerserkSSJ3='SSJ3',
 LSSJ3='SSJ3',FullPowerSSJ3='SSJ3',SSJ4B='SSJ4',AFSSJ4='SSJ4',Blue='SSB',Blue2='SSB2',Blue3='SSB3',SSBE='SSB',SSJBlue2='SSB2',SSJBlue3='SSB3'}
local HERO_PREFIX={'Trunks','Gohan','Gogeta','Vegito','Kale','Caulifla','Kefla','Mini'}
function M.heroFormKey(family,form)
 if family=='Goku'or family=='Black'then return M.formKey(form)end
 local s=tostring(form or'');local b=s:match('^Vegeta(.*)$')or s:match('^Broly(.*)$')
 if not b then return M.formKey(form)end;s=b
 for _,h in ipairs(HERO_PREFIX)do if s:sub(1,#h)==h then s=s:sub(#h+1);break end end
 if s==''then s='Base'end
 return M.FORM_EQUIV[s]or s
end
-- the worn costume's passive (for the toast / stats text), nil when none / not a Goku-Black form / off
function M.worn_passive()
 if not M.enabled()or not(gokuFamily(S.family)or(S.shared and S.cur~=nil))then return nil end -- job 2290: + another hero's shared costume
 return S.cur and M.PASSIVES[S.cur]or nil
end
-- the passive whose effects apply right now (form limits included)
function M.active()
 local p=M.worn_passive();if not p then return nil end
 if p.forms and not p.forms[M.heroFormKey(S.family,S.form)]then return nil end -- job 2291: Goku / Black = M.formKey as before
 return p
end
function M.text()local p=M.worn_passive();return p and p.text or nil end
local function night()local ok,px=pcall(require,'goku_power_extras');return ok and px and px.state and px.state.night==true end
M.night=night
local function scytheSword(actor)
 local now=os.clock()
 if now-S.scytheAt>=1 then S.scytheAt=now;S.scythe=false
  local f=io.open('Mods/GokuVisualPreview/melee_choices.txt','r');local s=f and f:read('*a')or'';if f then f:close()end
  local id=s:match('sword=([%w_]+)');S.scythe=M.SCYTHES[id or'']==true
 end
 if not S.scythe then return false end
 local mt=valid(actor)and prop(actor,'meleetype?')or nil
 if type(mt)~='string'then pcall(function()mt=mt:ToString()end)end
 return type(mt)=='string'and mt:lower():find('sword',1,true)~=nil
end
M.scytheSword=scytheSword
S.actor=nil
-- general damage factor (all five damage stats)
function M.damage()
 local p=M.active();if not p then return 1 end
 local f=p.dmg or 1
 if p.attackers then f=f*(1+math.min(p.attackersMax or 1,p.attackers*(S.atk or 0)))end
 if p.vegetaNear and S.veg then f=f*p.vegetaNear end
 if p.sun and p.all then local n=night();if(p.sun=='night')==n then f=f*p.all end end
 return f
end
function M.stat(stat)
 local p=M.active();if not p then return 1 end
 local f=M.damage()
 if p.stat and p.stat[stat]then f=f*p.stat[stat]end
 if p.melee and stat=='MeleeDamage'then f=f*p.melee end
 if p.scythe and stat=='MeleeDamage'and scytheSword(S.actor)then f=f*p.scythe end
 return f
end
do local stat0=M.stat -- Claude 2026-11-07 job 1397 HERO_PASSIVES2: x the per-stat hero passive factor (Kale BERSERK MeleeDamage), vanilla x1
 function M.stat(stat)local fs=stat0(stat);local HC=package.loaded['goku_hero_core'];if type(HC)=='table'and HC.stat and not rawget(_G,'GokuVanilla')then local ok,x=pcall(HC.stat,stat);if ok and type(x)=='number'and x==x and x>0 and x<math.huge then fs=fs*x end end;return fs end
end
function M.playRate()local p=M.active();local r=p and p.rate or 1;local k=M.familySpeed(S.family,S.form);if k then r=math.min(M.SPEED_CAP,r*k)end;return r end -- job 1332: + Caulifla ladder (cap x1.35)
function M.reduction()local p=M.active();return p and p.reduction or 0 end
function M.combine(r)local c=M.reduction();r=tonumber(r)or 0;return 1-(1-math.max(0,math.min(.99,r)))*(1-math.max(0,math.min(.99,c)))end
function M.xpFactor()local p=M.active();return p and p.xp or 1 end
function M.uiDodge()local p=M.active();return p and p.uiDodge or 0 end

local function health(a)for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then return v,k end end end
local function maxHealth(a)for _,k in ipairs({'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})do local v=prop(a,k);if finite(v)and v>0 then return v end end end
local function setHealth(a,k,v)if k=='Health64'and math.type then v=math.floor(v)end;pcall(function()a:SetPropertyValue(k,v)end)end
local function tagged(a,t)local ok,v=pcall(function()return a:ActorHasTag(FName(t))end);return ok and v==true end
M.health=health;M.maxHealth=maxHealth

-- hooks (registered once; the callbacks check the worn costume themselves)
local function addr(o)local ok,v=pcall(function()return o:GetAddress()end);if ok then return v end;return name(o)end
local xpKeys={} -- (kept: the travel reset below still clears it)
-- Claude 2026-11-19 job 1559 COSTUME_PASSIVES_POLL (user: 'kostum pasiflerini bir sekilde calistir'): this UE4SS cannot hook Blueprint
--  functions (Dajir AddExperience / ALS TakeDown, tried since job 1190 and never bound), so both passives now run without a Blueprint hook:
--  XP (GP / Galactic Patrol, +50 %): while the costume is worn, every 1 s the living enemy NPCs (Dajir_Character_C, no companions) within
--   150 m get their ExperiencePoints (the field the old hook scaled) x1.5 once; a ledger remembers original / written value, a value the
--   game rewrites is scaled again, and when the passive goes off (costume / form / switch) every value still ours is put back.
--  TakeDown (OmniMan, x2): the F key (takedown key; the callback only stamps a time, the game thread does the rest) arms a 1.5 s window
--   on the lock-on target and the NPCs within 4.5 m; the first of them that loses health in that window becomes the takedown victim and
--   every drop it takes for 6 s is doubled (the same S.td doubling the hook fed).
M.XP_RANGE,M.XP_EVERY,M.XP_MAX=15000,1,64;M.TD_KEY=0x46;M.TD_WINDOW,M.TD_RANGE=1.5,450
S.xpScaled={};S.xpAt=-10;S.xpNoField=0
local function registerHooks(pc)
 if S.hookTried then return end;S.hookTried=true
 if type(RegisterKeyBind)=='function'then S.tdBound=pcall(function()RegisterKeyBind(M.TD_KEY,function()S.tdReq=os.clock()end)end)end
 log('COSTUME_PASSIVES XP: polled ExperiencePoints x'..tostring(1.5)..' on nearby NPCs; takedown: F key window'..(S.tdBound and''or' (F key bind unavailable)')..' (no Blueprint hooks, job 1559)')
end
local function xpRevert()
 for k,r in pairs(S.xpScaled)do
  if valid(r.a)then local v=prop(r.a,'ExperiencePoints');if v==r.new then pcall(function()r.a:SetPropertyValue('ExperiencePoints',r.orig)end)end end
  S.xpScaled[k]=nil
 end
end
M.xpRevert=xpRevert
function M.xpPoll(pawn,actor,now,f)
 if now-S.xpAt<M.XP_EVERY and now>=S.xpAt then return end;S.xpAt=now
 for k,r in pairs(S.xpScaled)do if not valid(r.a)then S.xpScaled[k]=nil end end -- a dead / removed NPC leaves the ledger at once
 if not(f and f>1)or not valid(pawn)then return end
 local o=pawn:K2_GetActorLocation();local me,me2=name(pawn),name(actor);local n=0
 for _,a in ipairs(FindAllOf('Dajir_Character_C')or{})do
  if n>=M.XP_MAX then break end
  if valid(a)and not tagged(a,'GokuCompanion')and not tagged(a,'GokuDummy')and prop(a,'dead?')~=true then
   local an=name(a)
   if an~=me and an~=me2 and not an:find('Default__',1,true)then
    local okl,p=pcall(function()return a:K2_GetActorLocation()end)
    if okl and p and dist2(p,o)<=M.XP_RANGE*M.XP_RANGE then n=n+1
     local v=prop(a,'ExperiencePoints')
     if not finite(v)then S.xpNoField=S.xpNoField+1;if S.xpNoField==20 then log('COSTUME_XP: no ExperiencePoints field on 20 NPCs - the XP passive cannot work on this game version')end
     elseif v>0 then local k=addr(a);local r=S.xpScaled[k]
      if not(r and v==r.new)then
       local nv=math.floor(v*f+.5);if math.type and math.type(v)=='integer'then nv=math.tointeger(nv)or nv end
       if nv>v and pcall(function()a:SetPropertyValue('ExperiencePoints',nv)end)then S.xpScaled[k]={a=a,orig=v,new=nv}
        if S.xpLogs<8 then S.xpLogs=S.xpLogs+1;log(string.format('COSTUME_XP %s xp %s -> %s',an:match('([^%.:]+)$')or'?',tostring(v),tostring(nv)))end end
      end
     end
    end
   end
  end
 end
end
function M.takedownPoll(actor,pawn,now,p)
 local req=S.tdReq
 if req and(now-req<.5 and now>=req-.1)and not S.tdUsed[req]then S.tdUsed={[req]=true};S.tdCand={untilAt=now+M.TD_WINDOW,list={}}
  local o=valid(pawn)and pawn:K2_GetActorLocation()or nil;local me,me2=name(pawn),name(actor);local seen={}
  local function add(a)local an=valid(a)and name(a);if not an or seen[an]or an==me or an==me2 or prop(a,'RealmAlly')==true then return end;local h=health(a);if h and h>0 then seen[an]=true;S.tdCand.list[#S.tdCand.list+1]={a=a,h=h,key=an}end end
  local lock=prop(actor,'LockONActor');if not valid(lock)then lock=prop(pawn,'LockONActor')end;if valid(lock)then add(lock)end
  if o then for _,cls in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C'})do for _,a in ipairs(FindAllOf(cls)or{})do
   if #S.tdCand.list>=8 then break end
   if valid(a)then local okl,q=pcall(function()return a:K2_GetActorLocation()end);if okl and q and dist2(q,o)<=M.TD_RANGE*M.TD_RANGE then add(a)end end end end end
 end
 local c=S.tdCand;if not c then return end
 if now>c.untilAt or now<c.untilAt-M.TD_WINDOW-1 then S.tdCand=nil;return end
 for _,r in ipairs(c.list)do
  if valid(r.a)then local h=health(r.a)
   if h and r.h and h<r.h then S.tdCand=nil
    S.td[r.key]={a=r.a,h=r.h,untilAt=now+6,factor=p.takedown} -- the S.td loop below doubles this first drop too (h = before)
    if S.tdLogs<8 then S.tdLogs=S.tdLogs+1;log('COSTUME_TAKEDOWN x'..p.takedown..' '..(r.key:match('([^%.:]+)$')or'?')..' (F window)')end
    return
   end
  end
 end
end
S.tdUsed={}
M.registerHooks=registerHooks
-- YardratGlasses: enemy projectiles are collected once at creation (NotifyOnNewObject), not by a per-tick FindAllOf
local function projWatch()
 -- Claude 2026-11-18 job 1534 NOTIFY_THREAD: no NotifyOnNewObject (it also fires on the async loading thread for Blueprint
 --  component templates = Lua off the game thread); M.enemyProjectileNear polls the projectiles itself (every 0.5 s, only while worn)
 if S.projOn then return end;S.projOn=true;log('COSTUME_PASSIVES beam watcher ready (polled)')
end
M.projWatch=projWatch
-- true when an enemy projectile (not ours, not a companion's) is within 8 m of the player
function M.enemyProjectileNear(pawn)
 if not valid(pawn)then return false end
 do local now=os.clock();if now>=(S.projScanAt or 0)or now<(S.projScanAt or 0)-5 then S.projScanAt=now+.5 -- job 1534: polled list (was NotifyOnNewObject)
  local ok,l=pcall(FindAllOf,'ProjectileMovementComponent');S.proj={};if ok and type(l)=='table'then for i,c in ipairs(l)do if i>300 then break end;S.proj[#S.proj+1]=c end end end end
 local o=pawn:K2_GetActorLocation();local keep={};local near=false;local me=name(pawn)
 for _,c in ipairs(S.proj)do
  if valid(c)then
   local ok,ow=pcall(function()return c:GetOwner()end)
   if ok and valid(ow)then
    keep[#keep+1]=c
    if not near then
     local inst=prop(ow,'Instigator');local own=name(ow)
     local ours=own==me or(valid(inst)and name(inst)==me)or tagged(ow,'GokuCompanion')or(valid(inst)and tagged(inst,'GokuCompanion'))
     if not ours then local okp,p=pcall(function()return ow:K2_GetActorLocation()end);if okp and p and dist2(p,o)<=800*800 then near=true end end
    end
   end
  end
 end
 S.proj=keep;return near
end
-- Akatsuki: enemies within 25 m that target the player (or have no readable target property)
local TARGET_KEYS={'SeenActorAI','TargetActor','Target','CurrentTarget'}
function M.attackers(pawn,actor)
 local n=0;if not valid(pawn)then return 0 end
 local o=pawn:K2_GetActorLocation();local me,me2=name(pawn),name(actor)
 for _,class in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'})do
  for _,a in ipairs(FindAllOf(class)or{})do
   if n>=8 then return n end
   local an=name(a)
   if valid(a)and an~=me and an~=me2 and not tagged(a,'GokuCompanion')and not tagged(a,'GokuDummy')then
    local okp,pc=pcall(function()return a:IsPlayerControlled()end)
    local h=health(a)
    if not(okp and pc)and h and h>0 then
     local okl,p=pcall(function()return a:K2_GetActorLocation()end)
     if okl and p and dist2(p,o)<=2500*2500 then
      local seen,known=false,false
      for _,k in ipairs(TARGET_KEYS)do local t=prop(a,k);if t~=nil then known=true;if valid(t)and(name(t)==me or name(t)==me2)then seen=true end end end
      if seen or not known then n=n+1 end
     end
    end
   end
  end
 end
 return n
end
-- FnF: a friendly Vegeta companion (Vegeta family proper) alive within 30 m
function M.vegetaNear(pawn)
 local core=_G.GokuDebugCore;local comp=core and core.companions;if not(comp and comp.list and valid(pawn))then return false end
 local o=pawn:K2_GetActorLocation()
 for _,e in ipairs(comp.list())do
  local id=e.hero and e.hero.id or''
  local f=id:match('^OWN_(.+)$')or''
  local veg=f:find('^Vegeta')and not(f:find('^VegetaMini')or f:find('^VegetaTrunks')or f:find('^VegetaGohan')or f:find('^VegetaGogeta')or f:find('^VegetaVegito')or f:find('^VegetaKale')or f:find('^VegetaCaulifla')or f:find('^VegetaKefla'))
  if e.friend and veg and valid(e.actor)then local ok,p=pcall(function()return e.actor:K2_GetActorLocation()end);if ok and p and dist2(p,o)<=3000*3000 then return true end end
 end
 return false
end
-- WorldCupGoku: walk / fly speed x1.25 (re-applied when the game changes it; restored when the costume comes off)
local SPEED_FIELDS={'MaxWalkSpeed','MaxFlySpeed'}
-- job 1332 (user 17:55): Caulifla speed ladder (goku_form_passives M.speed: Base 0, +5 % per form) on walk / run / fly speed (this
-- WorldCupGoku mechanism) and on the attack / animation PlayRate (M.playRate, capped at x1.35). Off in 9 Days vanilla mode and with FORM PASIFLERI off.
M.SPEED_CAP=1.35
function M.familySpeed(family,form)
 if(family~='Caulifla'and family~='Goku')or _G.GokuVanilla then return nil end -- job 1395: + the Goku ladder (+3 % per form)
 if(line('Mods/GokuMod/fun_passives.txt')or''):lower():match('off')then return nil end
 local ok,FP=pcall(require,'goku_form_passives');local b=ok and FP.speedBonus and FP.speedBonus(form)or 0
 if not(b>0)then return nil end;return 1+b
end
local function closeTo(a,b)return a and b and math.abs(a-b)<=math.max(1e-3,math.abs(b)*1e-4)end
function M.applySpeed(bodies,k)
 local live={}
 for _,b in ipairs(bodies)do
  local cm=prop(b,'CharacterMovement')
  if valid(cm)then local key=name(cm);live[key]=true
   local r=S.speedRecs[key]or{orig={},applied={}};S.speedRecs[key]=r
   for _,f in ipairs(SPEED_FIELDS)do local cur=prop(cm,f)
    if finite(cur)then
     if not closeTo(cur,r.applied[f])then r.orig[f]=cur end
     if k==1 then if r.applied[f]and closeTo(cur,r.applied[f])then pcall(function()cm:SetPropertyValue(f,r.orig[f])end)end;r.applied[f]=nil
     else local want=r.orig[f]*k;if not closeTo(cur,want)then pcall(function()cm:SetPropertyValue(f,want)end);r.applied[f]=want end end
    end
   end
  end
 end
 if k==1 then for key in pairs(S.speedRecs)do if not live[key]then S.speedRecs[key]=nil end end end
end
-- DripGoku: no stun / hit reaction on the player (50 ms loop)
local REACT={'hitreact','hit_react','react','stun','flinch','stagger','knock','hurt','getup','get_up'}
local function isReact(n)local short=n:match('[%.:]([^%.:]+)$')or n;if short:find('^hit')or short:find('_hit',1,true)then return true end;for _,w in ipairs(REACT)do if short:find(w,1,true)then return true end end end
M.isReact=isReact
function M.noStun(bodies)
 local n=0
 for _,b in ipairs(bodies)do
  if prop(b,'Stunned')==true then pcall(function()b:SetPropertyValue('Stunned',false)end);n=n+1 end
  pcall(function()
   local m=prop(b,'Mesh');if not valid(m)then return end
   local ai=m:GetAnimInstance();if not valid(ai)then return end
   local cur=ai:GetCurrentActiveMontage();if not valid(cur)then return end
   local mn=cur:GetFullName():lower();if mn:find('animmontage_',1,true)then return end
   if isReact(mn)then ai:Montage_Stop(.05,cur);n=n+1 end
  end)
 end
 if n>0 and S.stunLogs<6 then S.stunLogs=S.stunLogs+1;log('COSTUME_NOSTUN cleared '..n)end
 return n
end
local function playerBodies(pc,actor)
 local out,seen={},{}
 local p=prop(pc,'AcknowledgedPawn');if not valid(p)then pcall(function()p=pc:K2_GetPawn()end)end
 for _,b in ipairs({p,actor})do if valid(b)and not seen[name(b)]then seen[name(b)]=true;out[#out+1]=b end end
 return out,p
end
M.playerBodies=playerBodies
-- job 1332: called by main.lua while 9 Days vanilla mode is on (tick is not), so no hero speed lingers there
function M.resetSpeed(actor,pc)if next(S.speedRecs)then local bodies=playerBodies(pc,actor);pcall(M.applySpeed,bodies,1)end end 

-- Claude 2026-11-22 job 2400 KI_SAVE_REGEN: pure Ki refund step (tested hermetically). st = S (st.ki = last sample {ki,km,at,ch},
--  st.kiRegen = recent clean regen samples {r = fraction of max per second, at}); save = kiSave (0..1) or nil; returns the Ki to keep
--  (>= ki, <= km). Only DROPS are refunded; a rise is regen / charge and stays exactly as the game (or another passive) made it.
M.KI_REGEN_N,M.KI_REGEN_TTL,M.KI_DT_MAX=5,20,1
function M.kiRegenRate(st,now)
 local L=st.kiRegen;if not L or #L==0 then return nil end
 if not(now>=L[#L].at and now-L[#L].at<=M.KI_REGEN_TTL)then return nil end
 local v={};for i=1,#L do v[i]=L[i].r end;table.sort(v)
 local n=#v;if n%2==1 then return v[(n+1)//2]end;return(v[n//2]+v[n//2+1])/2
end
function M.kiStep(st,save,ki,km,now,charging)
 local last=st.ki;local out=ki
 local same=last~=nil and closeTo(last.km,km)
 if not same then st.kiRegen=nil end
 local dt=same and(now-last.at)or 0
 if same and ki<last.ki then
  if type(save)=='number'and save>0 then save=math.min(save,1)
   local drop=last.ki-ki;local comp=0
   if not charging and not last.ch and dt>0 then local r=M.kiRegenRate(st,now);if r then comp=math.min(drop,r*km*math.min(dt,M.KI_DT_MAX))end end
   out=math.min(km,ki+(drop+comp)*save);if out<ki then out=ki end
  end
 elseif same and ki>last.ki and not charging and not last.ch and last.ki<km and ki<km and dt>0 and dt<=M.KI_DT_MAX then
  local L=st.kiRegen or{};st.kiRegen=L;L[#L+1]={r=(ki-last.ki)/km/dt,at=now};while #L>M.KI_REGEN_N do table.remove(L,1)end
 end
 st.ki={ki=out,km=km,at=now,ch=charging==true}
 return out
end
-- main.lua form-mastery drain: x this factor at its source (1 = no Ki saving passive now), then M.noteKiSpent(amount actually removed)
function M.kiCostFactor()local p=M.active();if p and type(p.kiSave)=='number'and p.kiSave>0 then return math.max(0,1-math.min(1,p.kiSave))end;return 1 end
function M.noteKiSpent(amount)if S.ki and type(amount)=='number'and amount>0 and amount==amount then S.ki.ki=S.ki.ki-amount end end
-- 200 ms from main.lua. family = Goku / Black / ...; form = current form name. Returns true when the stat / rate / reduction factors changed
function M.tick(actor,pc,family,now,form)
 now=now or os.clock();S.actor=actor;S.family=family;S.form=form
 local bodies,pawn=playerBodies(pc,actor);S.pawnName=name(pawn)
 S.cur=M.wornKey(family,form,now) -- job 2290 COSTUME_IDENTITY (Goku / Black: M.worn as before; other heroes: shared costume key or nil)
 local wp=M.worn_passive();local p=M.active()
 -- toast on costume change (single passive slot)
 local key=tostring(S.cur)..'|'..tostring(wp and wp.text)
 if key~=S.shown then
  if S.shown~=nil and(gokuFamily(family)or wp or(S.shownP and S.shownFam==family))then toast('@passive@Kostum pasifi: '..(wp and wp.text or'yok'),'.9,.8,1',3)end -- job 2290: + other heroes
  S.shown=key;S.shownP=wp~=nil;S.shownFam=family;_G.GokuCostumePassiveText=wp and wp.text or nil
 end
 if p and(p.xp or p.takedown)then pcall(registerHooks,pc)end
 if p and p.xp then pcall(M.xpPoll,pawn,actor,now,p.xp)elseif next(S.xpScaled)then pcall(xpRevert)end -- job 1559
 if p and p.takedown then pcall(M.takedownPoll,actor,pawn,now,p)else S.tdCand=nil end -- job 1559
 if p and p.beamCut then pcall(projWatch)end
 -- Akatsuki attackers (1 s) / FnF Vegeta (1 s)
 if p and p.attackers then if now-S.atkAt>=1 then S.atkAt=now;local ok,n=pcall(M.attackers,pawn,actor);S.atk=ok and n or 0 end else S.atk=0 end
 if p and p.vegetaNear then if now-S.vegAt>=1 then S.vegAt=now;local ok,v=pcall(M.vegetaNear,pawn);S.veg=ok and v==true end else S.veg=false end
 -- Viltrumite: lock-on target below 50 % takes +20 % of every drop
 if p and p.lowBonus then pcall(function()
  local t=prop(actor,'LockONActor');if not valid(t)then S.vil=nil;return end
  local h,k=health(t);local mx=maxHealth(t);if not h or not mx then S.vil=nil;return end
  local key2=name(t)
  if S.vil and S.vil.key==key2 and h<S.vil.h and h>0 and h<mx*.5 then local d=S.vil.h-h;local nh=math.max(1,h-d*p.lowBonus);setHealth(t,k,nh);h=nh end
  S.vil={key=key2,h=h}
 end)else S.vil=nil end
 -- OmniMan takedown: every drop of the victim within 6 s is doubled
 for kk,v in pairs(S.td)do
  if now>v.untilAt or not valid(v.a)then S.td[kk]=nil else
   local h,k=health(v.a)
   if h and v.h and h<v.h and h>0 then local d=v.h-h;local nh=math.max(0,h-d*(v.factor-1));setHealth(v.a,k,nh);h=nh end
   v.h=h
  end
 end
 -- player health: YardratGlasses beam cut (refund 25 % of a drop while an enemy projectile is near) and Superman heal x2
 pcall(function()
  local hp,mx=prop(actor,'HealthPlayer'),prop(actor,'HealthMaximumPlayer')
  if not finite(hp)or not finite(mx)or mx<=0 then S.hp=nil;return end
  local near=false;if p and p.beamCut then near=M.enemyProjectileNear(pawn)end
  local last=S.hp
  if last and closeTo(last.mx,mx)and hp>0 then
   if hp<last.hp and p and p.beamCut and(near or S.projNear)then local d=last.hp-hp;local nh=math.min(mx,hp+d*p.beamCut);actor:SetPropertyValue('HealthPlayer',nh);hp=nh;pcall(function()actor:WidgetHealth()end)
   elseif hp>last.hp and p and p.heal and p.heal>1 then local d=hp-last.hp;local nh=math.min(mx,hp+d*(p.heal-1));if nh>hp then actor:SetPropertyValue('HealthPlayer',nh);hp=nh;pcall(function()actor:WidgetHealth()end)end end
  end
  S.projNear=near;S.hp={hp=hp,mx=mx}
 end)
 -- Claude 2026-11-22 job 2400 KI_SAVE_REGEN (user 21:15 'sanirim ki tuketimini azaltan pasifler (orn: Yardrat kostumu) ayni zamanda ki
 --  yenilenme hizini da azaltiyor'): was 'half of every NET Ki drop between two 200 ms samples comes back'. A sample interval with a
 --  spend AND native regen (beam channel, flight, form drain) only shows spend - regen, so half of that interval's regen was taken away
 --  too (regen while spending x0.5). Now M.kiStep: refund = kiSave x (drop + the regen of that interval), the regen being the median of
 --  the recent clean regen samples (rise, not charging, below max); the regen part is never more than the drop itself and only used
 --  while the estimate is fresh. Rises (regen / charge / other passives) are never touched; never above KiMeterMaximum, never lower.
 --  main.lua's own form-mastery ki drain is reduced at its source (M.kiCostFactor) and reported (M.noteKiSpent), so it is not counted
 --  here a second time.
 pcall(function()
  local ki,km=prop(actor,'KiMeter'),prop(actor,'KiMeterMaximum')
  if not finite(ki)or not finite(km)or km<=0 then S.ki=nil;S.kiRegen=nil;return end
  local ch=prop(pawn,'PowerUp?');if type(ch)~='boolean'then ch=prop(actor,'PowerUp?')end
  local nk=M.kiStep(S,p and p.kiSave,ki,km,now,ch==true)
  if nk>ki then actor:SetPropertyValue('KiMeter',nk)end
 end)
 -- WorldCup speed
 do local k1,k2=p and p.speed,M.familySpeed(family,form);local k=(k1 or k2)and(k1 or 1)*(k2 or 1)or nil -- job 1332 / 1395: costume speed x hero speed ladder
 if k or next(S.speedRecs) then pcall(M.applySpeed,bodies,k or 1)end end
 local fk=string.format('%.4f|%.4f|%.4f|%.4f|%.4f',M.stat('BeamDamage'),M.stat('MeleeDamage'),M.playRate(),M.reduction(),M.xpFactor())
 local changed=fk~=S.factorKey;S.factorKey=fk
 return changed
end
-- DripGoku no-stun loop (cheap when the costume is not worn)
pcall(function()
 local Travel=require('goku_travel_guard')
 local UEH=require('UEHelpers')
 Travel.loop(50,function()
  local p=M.active();if not(p and p.noStun)then return end
  local pc=UEH.GetPlayerController();if not valid(pc)then return end
  M.noStun((playerBodies(pc,S.actor)))
 end,'goku_costume_nostun')
end)
local ok,Travel=pcall(require,'goku_travel_guard')
-- Claude 2026-11-19 job 1569 ACTOR_TRAVEL (scan 19.11d): S.actor (the old world's player character) is dropped on a map change too; the
--  50 ms DripGoku loop and M.stat (scythe check) read it before main.lua's next 200 ms tick sets the new one (stale-handle crash pattern).
if ok and Travel.listen then Travel.listen(function()S.actor=nil;markers={};S.vil=nil;S.td={};xpKeys={};S.xpScaled={};S.tdCand=nil;S.xpAt=-10;S.curAt=-10;S.hp=nil;S.ki=nil;S.proj={};S.speedRecs={}end)end
return M
