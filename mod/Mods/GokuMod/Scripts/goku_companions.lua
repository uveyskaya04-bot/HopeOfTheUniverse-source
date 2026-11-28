-- Claude 2026-11-01 (user 00:55/00:57): COMPANIONS - our heroes (goku_photo_own_catalog OWN_<form> rows) in the NUMPAD 0 friend/enemy
-- spawner. A native fighter NPC whose skeleton matches ours is spawned as the body (its AI does the fighting); its look is replaced by
-- the chosen form + costume, its power is the player's base power x form multiplier x power %, it has no auras, and friends follow the
-- player at the chosen distance / height and attack what the player locks on. Skill set / flying style copy is not in this version.
-- COMPANIONS2 (user 01:23 video): hiding fixed (array items unwrapped, attached actors hidden, mesh re-applied), while a friend follows a
-- flying player its body copies the player's live flight pose (= the player's flying style), flight speed matched; NPC_POWER skips them.
local M={COMMAND='follow'} -- Claude 2026-11-05 job 763 COMPANION_COMMAND: follow | wait | attack | guard (goku_fun, Numpad 7)
-- Claude 2026-11-07 job 1377 PUNCH_TIERS: a body launched by a tier punch (GokuKameMenu goku_cs_punch writes Mods/GokuKameMenu/
--  punch_flight.txt '<full name>\t<os.time expiry>') is left alone by SKYGUARD / recall / dash until it lands or falls back.
do local at,set=-1,{}
 function M.punchFlight(a)
  local now=os.clock();if now-at>.25 or now<at then at=now;set={};local f=io.open('Mods/GokuKameMenu/punch_flight.txt','r')
   if f then for l in f:lines()do local n,t=l:match('^(.-)\t(%d+)%s*$');if n then set[n]=tonumber(t)end end;f:close()end end
  if not next(set)then return false end
  local ok,n=pcall(function()return a:GetFullName()end);local t=ok and set[n];return t~=nil and t~=false and os.time()<=t
 end
end
-- COMPANION_MELEE2X (user 01.11 11:35): melee speed of fighting friends
M.MELEE_RATE=2
-- COMPANION_LOD (user 01.11 11:40 'cok uzaklasirlarsa 10 fps yakinda 30 fps'): within NEAR the companion is driven 30x a second with full
-- native animation every frame; farther away 10x a second and the game's own distance animation throttling
M.NEAR=3000
M.SKILL_FLAGS={'BlastAttack','BeamFire','PowerUp?','Blocking?','MachineGunFire','Groundsmash','FireBow','KiFireL','KiFireR','ArrowFire','SprintEnergyBlast'}
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function set(o,k,v)pcall(function()o:SetPropertyValue(k,v)end)end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function each(arr,fn)
 if not arr then return end
 local function one(v)local ok,x=pcall(function()return v:get()end);if ok and x then fn(x)else fn(v)end end
 if type(arr)=='table'then for _,v in ipairs(arr)do one(v)end;return end
 pcall(function()arr:ForEach(function(_,v)local ok,x=pcall(function()return v:get()end);fn(ok and x or v)end)end)
end
-- Claude 2026-11-07 job 1393 COMPANION_POWER (user 20:47 'SSG Goku'da SSJ God Vegeta actim, ondan 192 kat gucluydum; Zenkai'li
--  tabani esas almiyor'): the base the companions get (main.lua hook, Zenkai-free raw base x equipment) is multiplied by the global
--  stack the player gets too: Zenkai (goku_fun, on/off) x treasure (_G.GokuTreasurePower) x quest (_G.GokuQuestPower) x extras
--  (_G.GokuExtraPower: loyalty, costume sets, weighted, time chamber). Not included: form / costume passives (Ultra Ego, Broly growth,
--  set passives of one form), timed rage / Shenron boosts. P vanilla (_G.GokuVanilla): x1 as before.
function M.globalPower()
 local function n(v)v=tonumber(v);if v and v==v and v>0 and math.abs(v)<math.huge then return v end;return 1 end
 local G={zenkai=1,treasure=1,quest=1,extra=1,factor=1,vanilla=rawget(_G,'GokuVanilla')and true or false}
 if G.vanilla then return G end
 local parts=rawget(_G,'GokuFunPowerParts')
 if type(parts)=='table'and parts.zenkai~=nil then G.zenkai=n(parts.zenkai)
 else -- goku_fun not running: Mods/GokuMod/zenkai.txt, off through fun_zenkai.txt = off (goku_fun rules)
  local function line(p)local ok,v=pcall(function()local fh=io.open(p,'r');if not fh then return nil end;local s=fh:read('*l');fh:close();return s end);if ok then return v end end
  local off=line('Mods/GokuMod/fun_zenkai.txt');if not(off and off:match('^%s*off'))then G.zenkai=math.min(1e12,math.max(1,n(line('Mods/GokuMod/zenkai.txt'))))end
 end
 G.treasure=n(rawget(_G,'GokuTreasurePower'));G.quest=n(rawget(_G,'GokuQuestPower'));G.extra=n(rawget(_G,'GokuExtraPower'))
 G.shenron=n(rawget(_G,'GokuShenronPower')) -- Claude 2026-11-15 job 1513: Shenron permanent power (the player has it too)
 G.factor=G.zenkai*G.treasure*G.quest*G.extra*G.shenron
 if not(G.factor==G.factor and G.factor>0 and G.factor<math.huge)then G.factor=1 end
 return G
end
function M.powerLine(s)
 local G=type(s.G)=='table'and s.G or{zenkai=1,treasure=1,quest=1,extra=1,factor=1};local raw=tonumber(s.raw)or 0
 return string.format('COMPANION_POWER base raw=%.6g zenkai=x%.6g treasure=x%.6g quest=x%.4g extra=x%.4g -> eff=%.6g form x%.4g pct=%g => hp=%.6g dmg=%.6g%s',
  raw,G.zenkai,G.treasure,G.quest,G.extra,raw*G.factor,tonumber(s.mult)or 1,tonumber(s.pct)or 100,tonumber(s.health)or 0,tonumber(s.damage)or 0,G.vanilla and' (vanilla: x1)'or'')..((tonumber(s.diff)or 1)~=1 and string.format(' | rakip zorluk %s x%g (can + hasar, job 1410b)',tostring(s.diffName),tonumber(s.diff))or'')
end
-- Humanoid fighters tried in order; the first whose body mesh uses our (player ALS) skeleton becomes the companion body.
M.TEMPLATES={'RazulRevenge_FullPower','Razul_Character100Percent','RazulRevenge_Character1','Razul_Character','RazulRevenge_FullPowerNull',
 'Razul_Null','Idris_Character100Percent','Amira_Character100Percent1','Haytham_Character','Laith_Character','Kod_Character5',
 'Afran_01_Character','Atom_Character','UniversalPrince','Senzusim','NobiWarriorOne','BountyHunter_01','Dajir_Character'}
local FLOAT_MAX=3.0e38
-- COMPANION_MELEEONLY (user 01.11 15:49 'benim yukledigim skill setler disinda saldirilar kullanip sadece menzilli saldirilar kullaniyorlar
-- ve yakin dovuse girmiyorlar'): the body template (RazulRevenge) fights with the Dajir attack set of its EnemyType ('revengerazul':
-- Razul beams, disks, ranged shots). Our companions are switched to the plain 'melee' fighter set with every ranged flag off, so the
-- native body only punches / kicks; beams come only from our own skill set (goku_companion_skills).
M.MELEE_TYPE='melee'
local function readStr(o,k)local ok,v=pcall(function()local x=o:GetPropertyValue(k);return type(x)=='string'and x or x:ToString()end);return ok and v or nil end
function M.meleeOnly(a)
 if readStr(a,'EnemyType?')~=M.MELEE_TYPE then
  local was=readStr(a,'EnemyType?')
  pcall(function()a:SetPropertyValue('EnemyType?',M.MELEE_TYPE)end)
  if not M.meleeLogged then M.meleeLogged=true;print('[GokuMod] COMPANION_MELEEONLY EnemyType '..tostring(was)..' -> '..tostring(readStr(a,'EnemyType?')))end
 end
 for _,k in ipairs({'Ranged?','MuzAttack?','InRangeAttack?','IgnoreRange','Still?','CanTeleport','Goblin?','Fodder?','DragonFly?'})do set(a,k,false)end
 local r=tonumber(prop(a,'AttackRange'));if r and r>400 then set(a,'AttackRange',250);set(a,'OriginalAttackRange',250)end
end
local Voice=require('goku_companion_voice') -- COMPANION_VOICE (user 01:33)
local Skills=require('goku_companion_skills') -- COMPANION_SKILLS / COMPANION_ALSANIM (user 03:08)
local okRush,RushMod=pcall(require,'goku_companion_rush') -- job 801 COMPANION_RUSH
local okDuo,DuoMod=pcall(require,'goku_companion_duo') -- job 801 COMPANION_DUO (J)
local okDiff,Diff=pcall(require,'goku_companion_difficulty') -- job 1350 COMPANION_DIFFICULTY
-- job 1410b ENEMY_DIFFICULTY_POWER: Numpad 3 ZORLUK power factor for enemies (health and damage alike), 1 when unavailable / invalid
local function enemyF()
 if not okDiff or type(Diff)~='table'or type(Diff.enemyPower)~='function'then return 1,nil end
 local ok,v,n=pcall(Diff.enemyPower);v=ok and tonumber(v)or 1
 if not(v==v and v>0 and v<math.huge)then v=1 end;return v,ok and n or nil
end
local okDR,DR=pcall(require,'goku_companion_dr') -- job 1355 COMPANION_DR (damage reduction N % + cap X %, passive + N)
local okCP,CP=pcall(require,'goku_companion_passives') -- job 1408b COMPANION_PASSIVES (own hero passives, Broly Ikari climb)
local okAI,AI=pcall(require,'goku_companion_ai') -- job 1414b COMPANION_AI (melee hit fix + parity, RAKIP AI: AKILLI)
local function lvl()if okDiff then local ok,L=pcall(Diff.get);if ok and type(L)=='table'then return L end end;return{melee=M.MELEE_RATE,dashD=1800,dashEvery=2.5}end
M.lvl=lvl
M.ENEMY_LEASH=8000 -- job 1350: an enemy fights the player within 80 m
M.SENZU_AT,M.SENZU_TO,M.FORM_AT=.25,1,.6 -- job 1351 (user 20:57): the enemy senzu heals to full health
M.FB_TRIES,M.FB_RETRY,M.FB_LOST=5,2,3 -- job 1357: flight body tries / seconds between tries / rebuilds after a lost component
-- Claude 2026-11-07 job 1364 SPAWN_HIDE_FORMS (user: 'numpad+3 menude vegetanin bizim kullanamadigimiz formlari var onlari kaldir'):
--  forms the player itself cannot use (main.lua vegetaRemoved) are left out of the hero list -> not in KAHRAMAN (FORM), FORM,
--  DOVUSTE DONUS, Numpad 4/5/6 next / base, loyalty or enemy AI forms. Rows stay known: an old spawn / travel friend that still
--  names one gets the family base form (api.resolve). Black / Mini Vegeta (shelved characters) untouched.
M.HIDDEN={GokuSSB4=true,VegetaSuper=true,VegetaMajin=true,VegetaScouter=true,VegetaZEnd=true,VegetaZEndSSJ=true,VegetaGT=true,VegetaGTSSJ=true}
function M.hidden(id)local n=type(id)=='string'and id:match('^OWN_(.+)$');if n and M.HIDDEN[n]==true then return true end
 local hf=n and rawget(_G,'GokuFormHidden');if hf then local ok,h=pcall(hf,n);if ok and h==true then return true end end -- Claude 2026-11-18 job 1539: NON CANON FORMS KAPALI (goku_form_mastery)
 return false end
function M.new(helpers,log,hooks)
 local api={};local Catalog;local byId={};local list={}
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local retention;local held={};local heldSet={};local template;local templateNote
 local voice=Voice.new(log);api.voice=voice;local gsv=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local listVer -- job 1539: the visible list is rebuilt when the NON CANON FORMS switch changes (_G.GokuFormHiddenVer)
 local function catalog()
  local ver=rawget(_G,'GokuFormHiddenVer')
  if Catalog and listVer==ver then return Catalog end
  if not Catalog then
   local ok,c=pcall(require,'goku_photo_own_catalog');Catalog=ok and(type(c)=='table'and type(c.companion)=='table'and c.companion or c)or{} -- job 1434b BLACK_COMPANION: Numpad 3 list incl. Goku Black
   for _,r in ipairs(Catalog)do if type(r.id)=='string'and r.parts and r.parts[1]then byId[r.id]=r end end
  end
  listVer=ver;local nl={}
  for _,r in ipairs(Catalog)do if type(r.id)=='string'and r.parts and r.parts[1]and not M.hidden(r.id)then nl[#nl+1]=r end end -- job 1364 SPAWN_HIDE_FORMS
  list=nl
  return Catalog
 end
 local function keep(o)
  if not valid(retention)then
   local class=StaticFindObject('/Script/Engine.ObjectLibrary');retention=StaticConstructObject(class,class:GetOuter(),FName('GokuCompanionAssets'),0x80,0,false,false,nil)
  end
  -- Claude 2026-11-04 job 757 (GC audit): no rolling 256 window any more - duplicates are skipped and nothing is ever dropped, so a
  -- companion's cached meshes / materials / clips stay rooted for the whole session (the window let them be garbage collected).
  if not valid(o)then return end;local ok,id=pcall(function()return o:GetAddress()end);if ok and id and heldSet[id]then return end
  if ok and id then heldSet[id]=true end;held[#held+1]=o;if valid(retention)then retention:SetPropertyValue('Objects',held)end
 end
 local function asset(path,class)
  local o=StaticFindObject(path)
  if not valid(o)and valid(registry)then
   local package,n=path:match('^(.*)%.([^%.]+)$')
   o=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})
  end
  assert(valid(o),'Kahraman varligi yuklenemedi: '..tostring(path));keep(o);return o
 end
 function api.heroes()catalog();return list end
 function api.known(id)catalog();return byId[id]~=nil end
 function api.costumes(id)local ok,C=pcall(require,'goku_photo_costumes');return ok and C.list(id)or{}end
 function api.remembered(id,costumes)
  local ok,C=pcall(require,'goku_photo_costumes');if not ok or type(C.remembered)~='function'then return nil end
  local good,k=pcall(C.remembered,id,costumes);return good and k or nil
 end
 local function look(b)
  local row=assert(byId[b.hero],'Kahraman yok');local costumes=api.costumes(b.hero);local e=costumes[b.costume or 1]
  local part=row.parts[1];local mesh=e and e.mesh or part.mesh;local mats=e and e.materials or part.materials
  local out={title=row.title..(e and(' / '..e.title)or''),mesh=asset(mesh,'SkeletalMesh'),materials={},pelvis=e and tonumber(e.pelvis)}
  for i,m in ipairs(mats or{})do local ok,o=pcall(asset,m,'MaterialInterface');if ok then out.materials[i]=o end end
  -- COMPANION_FLIGHTBODY: the hero's own Flight-skeleton body (profile Flight, or <name>_ALS -> <name>_Flight)
  pcall(function()
   local f=e and e.flight;local fm=f and f.mesh or(mesh:find('_ALS')and mesh:gsub('_ALS','_Flight'));if not fm then return end
   local fo=asset(fm,'SkeletalMesh');local fl={mesh=fo,materials={},pelvis=f and tonumber(f.reference_pelvis_z)}
   for i,m in ipairs((f and f.materials)or mats or{})do local ok,o=pcall(asset,m,'MaterialInterface');if ok then fl.materials[i]=o end end
   out.flight=fl
  end)
  return out
 end
 local function skeletonOf(mesh)local s=valid(mesh)and prop(mesh,'Skeleton');return valid(s)and s:GetFullName()or nil end
 local function cdoMesh(class)
  local cdo;pcall(function()cdo=class:GetCDO()end)
  if not valid(cdo)then local p=class:GetFullName():match('^%S+%s+(.+)$');if p then local pkg,n=p:match('^(.*)%.([^%.]+)$');if pkg then cdo=StaticFindObject(pkg..'.Default__'..n)end end end
  local m=valid(cdo)and prop(cdo,'Mesh');return valid(m)and prop(m,'SkeletalMesh')
 end
 -- loadRow(id) -> class,row from the native catalog (the spawner's own class loader).
 local function pickTemplate(loadRow,wanted)
  local key={};for s in pairs(wanted)do key[#key+1]=s end;table.sort(key);key=table.concat(key,'|')
  if template and template.skeleton==key then return template.row end
  local fallback
  for _,id in ipairs(M.TEMPLATES)do
   local ok,class,row=pcall(loadRow,id)
   if ok and valid(class)and row then
    fallback=fallback or row;local s=skeletonOf(cdoMesh(class))
    if s and wanted[s]then template={skeleton=key,row=row};templateNote=nil;log('COMPANION template '..id..' '..s);return row end
   end
  end
  assert(fallback,'Uygun govde NPC sinifi bulunamadi');templateNote='iskelet eslesmedi'
  log('COMPANION no template uses our skeleton; using '..fallback.id);template={skeleton=key,row=fallback};return fallback
 end
 local function power(b,enemy) -- job 1410b: enemy = Numpad 3 enemy spawn (difficulty power factor)
  local base=hooks.base and hooks.base();assert(base,'Oyuncu taban gucu okunamadi')
  local name=b.hero:match('^OWN_(.+)$');local mult=hooks.multiplier and hooks.multiplier(name)
  -- job 1358: Goku catalogue ids are OWN_Goku<form> but the Goku form table names are '<form>' (SSB, SSJ, UI ...) -> nil -> x1 (log
  -- 22:25 'GOKU - SSB hp=2e+12 x1' while VEGETA - BLUE came x5e+07); strip the prefix as a fallback, log a still missing one
  if not mult and hooks.multiplier and name and name:match('^Goku.')then mult=hooks.multiplier(name:sub(5))end
  if not mult then mult=1;if not M.multMissing then M.multMissing={}end;if name and not M.multMissing[name]then M.multMissing[name]=true;log('COMPANION power multiplier not found for '..tostring(name)..' -> x1')end end
  if tonumber(b.fixedMult)then mult=tonumber(b.fixedMult)end -- Claude 2026-11-15 job 1511 SHENRON_RIVAL: fixed power (10 x the player's strongest form)
  local scale=mult*((b.power or 100)/100)
  local G=M.globalPower() -- job 1393 COMPANION_POWER: raw base x Zenkai x treasure x quest x extras (vanilla x1)
  local dmg=0;for _,k in ipairs({'MeleeDamage','BigProjectileDamage','MultiProjectileDamage','BeamDamage'})do if finite(base[k])then dmg=math.max(dmg,base[k])end end
  local raw=base.HealthMaximumPlayer or 100
  local DF,DN=1,nil;if enemy and not tonumber(b.fixedMult)then DF,DN=enemyF()end -- job 1410b ENEMY_DIFFICULTY_POWER: same factor on health and damage
  local function cap(v)v=tonumber(v)or 1;if v~=v then v=1 end;return math.min(FLOAT_MAX,math.max(1,v))end -- job 1410b: no NaN / inf, <= 3e38
  local function V(v)if okDR and DR.virtual then return DR.virtual(v)end;local n=cap(v);return n,n,1 end -- Claude 2026-11-14 job 1491 VIRTUAL_STATS: game value (= the old cap) + virtual + k
  local nh,vh,vk=V(raw*G.factor*scale*DF);local nd,vd,vdk=V(dmg*G.factor*scale*DF)
  return {health=nh,damage=nd,vhealth=vh,vdamage=vd,vk=vk,vdk=vdk,mult=mult,pct=b.power or 100,raw=raw,rawDmg=dmg,G=G,diff=DF,diffName=DN}
 end
 function api.plan(b,loadRow)
  catalog()
  if M.hidden(b.hero)or M.hidden(b.trans)then -- job 1364: removed form (old menu choice / travel roster) -> family base
   local c={};for k,v in pairs(b)do c[k]=v end;c.hero=api.resolve(b.hero);c.trans=b.trans and api.resolve(b.trans)
   if c.trans==c.hero then c.trans=nil end
   if c.hero~=b.hero then local src=(api.costumes(b.hero)[b.costume or 1]or{}).source;c.costume=1
    if src then for i,x in ipairs(api.costumes(c.hero))do if x.source==src then c.costume=i;break end end end end
   log('COMPANION hidden form '..tostring(b.hero)..' / '..tostring(b.trans)..' -> '..tostring(c.hero)..' / '..tostring(c.trans)..' (job 1364)');b=c
  end
  local skin=look(b);local wanted={}
  local s=skeletonOf(skin.mesh);if s then wanted[s]=true end
  local ok,ps=pcall(function()return hooks.playerSkeleton and hooks.playerSkeleton()end);if ok and ps then wanted[ps]=true end
  local row=pickTemplate(loadRow,wanted)
  local enemy=b.team~='friend' -- job 1410b: same test as the spawner (goku_debug_spawn_native friend=b.team=='friend')
  local h={id=b.hero,skin=skin,stats=power(b,enemy),template=row,follow=(b.follow or 4)*100,height=(b.height or 0)*100,note=templateNote}
  h.spawn={follow=b.follow,height=b.height}
  h.fixedMult=tonumber(b.fixedMult);h.shenron=b.shenron==true -- job 1511 SHENRON_RIVAL
  h.enemy=enemy -- job 1410b: spawn side, later form / power rebuilds use it (spar keeps the friend values)
  if okDR then local dn,dx=DR.load();h.drCap=DR.clampX(b.cap)or dx;h.drN=DR.clampN(b.dr or dn,h.drCap)or 0 end -- job 1355: per spawned entry
  h.base={skin=h.skin,stats=h.stats};h.form='base';h.powerPct=b.power or 100;h.costumeSource=(api.costumes(b.hero)[b.costume or 1]or{}).source -- COMPANION_MANAGER
  -- COMPANION_TRANSFORM (user 00:55 'hangi formlara donusecekleri'): the chosen fight form, same costume when that form has it
  if b.trans and b.trans~=b.hero and byId[b.trans]then
   local ok,e=pcall(function()
    local src=(api.costumes(b.hero)[b.costume or 1]or{}).source;local k=1
    if src then for i,c in ipairs(api.costumes(b.trans))do if c.source==src then k=i;break end end end
    return{id=b.trans,skin=look({hero=b.trans,costume=k}),stats=power({hero=b.trans,power=b.power,fixedMult=b.fixedMult},enemy)}
   end)
   if ok then h.trans=e else log('COMPANION transform form unavailable: '..tostring(e))end
  end
  return h
 end
 -- same family list for the fight-form picker
 local function family(id)
  local f=(id or''):match('^OWN_(.+)$')or''
  if f:find('^VegetaMini')then return'Mini'end;if f:find('^VegetaTrunks')then return'Trunks'end;if f:find('^VegetaGohan')then return'Gohan'end
  if f:find('^VegetaGogeta')then return'Gogeta'end -- job 1374: own family (forms, Numpad 4/5/6, beams)
  if f:find('^VegetaVegito')then return'Vegito'end -- job 1394 COMPANION_VEGITO: own family (forms, Numpad 4/5/6, Final Kamehameha)
  if f:find('^VegetaKale')then return'Kale'end;if f:find('^VegetaCaulifla')then return'Caulifla'end;if f:find('^VegetaKefla')then return'Kefla'end -- job 1347: own families
  if f:find('^Vegeta')then return'Vegeta'end;if f:find('^Black')then return'Black'end;if f:find('^Broly')then return'Broly'end;return'Goku'
 end
 function api.resolve(id) -- job 1364: hidden form id -> first visible form of its family (the base), others unchanged
  catalog();if not M.hidden(id)then return id end;local fam=family(id)
  for _,r in ipairs(list)do if family(r.id)==fam then return r.id end end;return id
 end
 api.familyOf=function(id)return family(id)end -- job 1511
 function api.forms(id)catalog();local fam=family(id);local out={};for _,r in ipairs(list)do if r.id~=id and family(r.id)==fam then out[#out+1]=r end end;return out end
 local function stats(a,h)
  local hp,d=h.stats.health,h.stats.damage
  set(a,'UsingInt64?',false);set(a,'HealthMax',hp);set(a,'Health',hp);set(a,'Damage',d);set(a,'IgnoreNG+',true)
  if hp<9e18 then set(a,'HealthMax64',math.floor(hp));set(a,'Health64',math.floor(hp))end
 end
 function api.before(a,h,friend)
  stats(a,h)
  for _,k in ipairs({'Boss?','Subboss?','RaidBoss?','Tutorial?','HardDajir?'})do set(a,k,false)end
  set(a,'RealmCharacter',friend)
  M.meleeOnly(a)
 end
 local classes={}
 local function cls(path)if not valid(classes[path])then classes[path]=StaticFindObject(path)end;return classes[path]end
 -- No auras on companions (user 00:57): every particle / Niagara component on the body stays off.
 -- Claude 2026-11-20 job 1750 COMPANION_AURA: the Sparking Zero aura copies GokuVisualPreview attaches (Cascade PS_EF_*) are ours and stay on.
 local function ourAura(x)local ok,n=pcall(function()local t=x:GetPropertyValue('Template');return t and t:IsValid()and t:GetFName():ToString()end);return ok and type(n)=='string'and n:find('^PS_EF_')~=nil end
 local function noAuras(a)
  for _,path in ipairs({'/Script/Niagara.NiagaraComponent','/Script/Engine.ParticleSystemComponent'})do
   local ps=path:find('ParticleSystem',1,true)~=nil -- job 1750
   local c=cls(path);if valid(c)then each(a:K2_GetComponentsByClass(c),function(x)if valid(x)and not(ps and ourAura(x))then pcall(function()if x:IsActive()then x:Deactivate()end;x:SetVisibility(false,true)end)end end)end
  end
 end
 local function dress(a,h)
  local mesh=prop(a,'Mesh');assert(valid(mesh),'Govde mesh yok')
  local smc=cls('/Script/Engine.SkeletalMeshComponent');local stc=cls('/Script/Engine.StaticMeshComponent')
  if valid(smc)then each(a:K2_GetComponentsByClass(smc),function(c)if valid(c)and c:GetFullName()~=mesh:GetFullName()and c:GetFullName()~=h.fbName then pcall(function()c:SetVisibility(false,false);c:SetHiddenInGame(true,false)end)end end)end -- COMPANION_FLIGHTBODY2 keep our flight body
  if h.fbName then pcall(function()each(a:K2_GetComponentsByClass(smc),function(c)if valid(c)and c:GetFullName()==h.fbName then c:SetHiddenInGame(false,false);c:SetVisibility(h.flightActive==true,false)end end)end)end
  if valid(stc)then each(a:K2_GetComponentsByClass(stc),function(c)if valid(c)then pcall(function()c:SetVisibility(false,false);c:SetHiddenInGame(true,false)end)end end)end
  assert(valid(h.skin.mesh),'companion skin mesh freed');local cur=prop(mesh,'SkeletalMesh');if not(valid(cur)and cur:GetFullName()==h.skin.mesh:GetFullName())then mesh:SetSkeletalMesh(h.skin.mesh,false)end
  pcall(function()local out={};a:GetAttachedActors(out,true,true);each(out,function(x)if valid(x)and not(h.fbActorName and x:GetFullName()==h.fbActorName)then pcall(function()x:SetActorHiddenInGame(true)end)end end)end) -- job 1378 ERRFIX: own flight actor stays
  if not h.audited then h.audited=true;pcall(function()
   local rows={};each(a:K2_GetComponentsByClass(cls('/Script/Engine.PrimitiveComponent')),function(c)if valid(c)then
    local m=prop(c,'SkeletalMesh');rows[#rows+1]=c:GetFName():ToString()..'['..c:GetClass():GetFName():ToString()..(valid(m)and(':'..m:GetFName():ToString())or'')..(c:IsVisible()and''or' hidden')..']'end end)
   log('COMPANION parts '..table.concat(rows,' '))end)end
  for i,m in ipairs(h.skin.materials)do if valid(m)then mesh:SetMaterial(i-1,m)end end
  mesh:SetHiddenInGame(false,false);mesh:SetVisibility(not h.flightActive,false);noAuras(a)
  -- COMPANION_OFFSET (user 02:18 'Broly hala basik'): like the player body (goku_vegeta_assets M.offset) the animation keeps the
  -- pelvis at mannequin height, so the mesh is lifted by reference_pelvis_z-100 (Broly's legs were sunk into the ground); no scaling.
  if not h.baseLoc then local r=mesh:GetPropertyValue('RelativeLocation');h.baseLoc={X=r.X,Y=r.Y,Z=r.Z}end
  local p=h.skin.pelvis;local z=p and math.max(-80,math.min(160,p-100))or 0
  if h.offsetZ~=z then h.offsetZ=z;pcall(function()mesh:SetRelativeScale3D({X=1,Y=1,Z=1});mesh:K2_SetRelativeLocation({X=h.baseLoc.X,Y=h.baseLoc.Y,Z=h.baseLoc.Z+z},false,{},false)end)end
 end
 local companions={}
 function api.after(a,c,h,friend)
  stats(a,h);dress(a,h)
  local entry={actor=a,controller=c,hero=h,friend=friend,world=a:GetWorld():GetFullName(),slot=#companions+1,next=0}
  if friend then a:SetLifeSpan(0);if valid(c)then c:SetLifeSpan(0)end end
  if h.shenron then entry.shenron=true end -- job 1511 SHENRON_RIVAL (goku_shenron_rival finds it; AI: own guard, no rival follow)
  companions[#companions+1]=entry
  if M.respawnNext then entry.respawnN=M.respawnNext;M.respawnNext=nil end -- job 1441 safety respawn count
  if h.trans then pcall(voice.register,entry,h.trans.id:match('^OWN_(.+)$')or'Base');entry.voices={trans=entry.voice}end
  pcall(voice.register,entry,(h.id or''):match('^OWN_(.+)$')or'Base');if entry.voices then entry.voices.base=entry.voice end
  if not api.skills then api.skills=Skills.new(log,asset)end
  if not api.rush and okRush then local ok,r=pcall(RushMod.new,log);if ok then api.rush=r else log('COMPANION_RUSH init '..tostring(r))end end
  if not api.duo and okDuo then local ok,r=pcall(DuoMod.new,log);if ok then api.duo=r else log('COMPANION_DUO init '..tostring(r))end end
  -- COMPANION_SKILLSET2 (user 11:38): the beams follow the companion's OWN character (a Vegeta friend fires Final Flash / Galick Gun)
  api.skills.familyFn=nil
  local fam=family(h.id);pcall(api.skills.prepare,entry,(fam=='Kale'or fam=='Caulifla'or fam=='Kefla')and'Vegeta'or fam) -- job 1347: Kale / Caulifla / Kefla = Final Flash + Galick Gun (player: special_beams.family)
  log(string.format('COMPANION %s %s hp=%.3g dmg=%.3g x%.3g%s',friend and'friend'or'enemy',h.skin.title,h.stats.health,h.stats.damage,h.stats.mult,h.note and(' ('..h.note..')')or''))
  entry.vaddr=nil;pcall(function()entry.vaddr=a:GetAddress()end);pcall(api.vHook) -- Claude 2026-11-14 job 1491 VIRTUAL_STATS
  pcall(function()local AI=package.loaded['goku_companion_ai'];if AI and AI.muteNative then AI.muteNative(entry,a)end end) -- Claude 2026-11-14 job 1497 NATIVE_VOICE: the game's own voice cues off
  pcall(function()local st=h.stats;if st and((tonumber(st.vk)or 1)>1 or(tonumber(st.vdk)or 1)>1)then log(string.format('COMPANION_VIRTUAL %s: virtual hp %.4g / dmg %.4g, game values %.4g / %.4g (scale x%.4g / x%.4g)',tostring(h.skin.title),st.vhealth,st.vdamage,st.health,st.damage,st.vk,st.vdk))end end)
  pcall(function()log(M.powerLine(h.stats))end) -- job 1393 COMPANION_POWER
  pcall(api.tanimWarm,entry) -- Claude 2026-11-14 job 1498 RIVAL_TRANSFORM_ANIM: the family's transformation clips load while idle
  pcall(function()require('goku_skill_preload').start(nil,log,'GokuMod')end) -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: companion beam / rush assets load while idle
  -- job 1355 COMPANION_DR: our beams / rush / duo hits on a companion are reduced at the source; spawn toast with the effective value
  api.skills.drOf=api.drOf
  if okDR then pcall(function()local pct=DR.effective(entry);entry.drShown=true;entry.drShownPct=pct;local t=DR.describe(entry)
   DR.toast(tostring(h.skin.title)..(friend and' (DOST)'or' (DUSMAN)')..' - '..t);log('COMPANION_DR spawn '..tostring(h.skin.title)..' '..(friend and'friend 'or'enemy ')..t)end)end
 end
 -- Claude 2026-11-14 job 1491 VIRTUAL_STATS (user: 'CC Goku'yken Omni God Vegeta spawnladim, ondan milyonlarca kat gucluydum'): a capped
 --  companion's true power is virtual (goku_companion_dr virtual / vk). Native hits ON a companion (the player's own melee and skills of the
 --  game, NPCs, other companions) pass the Dajir_Character HealthDecrease pre-hook: Damage x inFactor (attacker k damage / target k
 --  health); our Lua hits divide through _G.GokuCompanionVirtualIn (goku_companion_skills) and GokuKameMenu goku_companion_virtual
 --  (bridge Mods/GokuMod/companion_virtual_live.txt, written here every second). First 12 scaled native hits are logged (COMPANION_VIRTUAL).
 M.V_HOOK='/Game/AdvancedLocomotionV3/Blueprints/Dajir_Character.Dajir_Character_C:HealthDecrease';M.VLIVE='Mods/GokuMod/companion_virtual_live.txt'
 local function addrOf(o)local ok,v=pcall(function()return o:GetAddress()end);if ok then return v end end
 -- Claude 2026-11-19 job 1548 COMPANION_PERF E: one entry's actor vs an object by address (GetFullName only when an address is missing)
 local function sameAs(e,t)local x=e.vaddr or addrOf(e.actor);local y=addrOf(t);if x and y then return x==y end;local ok,r=pcall(function()return e.actor:GetFullName()==t:GetFullName()end);return ok and r==true end
 local function byAddr(ad)if not ad then return nil end;for _,e in ipairs(companions)do if e.vaddr==ad and not e.removed then return e end end end
 api.vHits=0
 function api.vhit(self,damage,owner)
  if #companions==0 or not(okDR and DR.inFactor)then return end
  local te;pcall(function()te=byAddr(addrOf(self:get()))end)
  local oe;pcall(function()local o=owner:get();if o then oe=byAddr(addrOf(o))end end)
  if not te and not oe then return end
  local f=DR.inFactor(te,oe);if f==1 or not(f==f and f>0 and f<math.huge)then return end
  local d=tonumber(damage:get());if not(d and d==d and d>0)then return end
  damage:set(d*f)
  if api.vHits<12 then api.vHits=api.vHits+1;local rb;pcall(function()rb=tonumber(damage:get())end)
   log(string.format('COMPANION_VIRTUAL native hit%s%s: %.4g -> %.4g (x%.4g, readback %s)',te and(' on '..tostring(te.hero.skin.title))or'',oe and(' by '..tostring(oe.hero.skin.title))or'',d,d*f,f,rb and string.format('%.4g',rb)or'?'))end
 end
 -- Claude 2026-11-14 job 1493 REKABET_FLOOR: a native hit on a REKABET rival never takes more than min(10 %, health - 30 % floor) (after the
 --  virtual factor above; goku_companion_ai _G.GokuRekMaxIn)
 function api.rekIn(self,damage)
  local G=rawget(_G,'GokuRekMaxIn');if type(G)~='function'or #companions==0 then return end
  local te;pcall(function()te=byAddr(addrOf(self:get()))end);if not te then return end
  local ok,room=pcall(G,te);room=ok and tonumber(room);if not room then return end
  local d=tonumber(damage:get());if d and d>room then damage:set(room);if(api.rekInN or 0)<12 then api.rekInN=(api.rekInN or 0)+1;log(string.format('COMPANION_REKABET native hit on %s %.4g -> %.4g (cap / floor)',tostring(te.hero and te.hero.skin and te.hero.skin.title),d,room))end end
 end
 function api.vHook()
  if api.vHooked or M.vHookTried or type(RegisterHook)~='function'then return end
  M.vHookTried=true -- Claude 2026-11-18 job 1534: one attempt per session (Blueprint function: this UE4SS cannot hook it; every spawn retried with a traceback)
  local ok,err=pcall(RegisterHook,M.V_HOOK,function(self,damage,m,dl,sp,la,am,hs,me,hd,owner)pcall(api.vhit,self,damage,owner);pcall(api.rekIn,self,damage)end)
  api.vHooked=ok;log(ok and'COMPANION_VIRTUAL hit hook on (Dajir_Character HealthDecrease: native hits on / by capped companions use the virtual scale)'or('COMPANION_VIRTUAL hit hook unavailable (Blueprint HealthDecrease, not retried this session): '..(tostring(err):match('^[^\n]*')or'?')))
 end
 _G.GokuCompanionVExpect=function(t,after)if not(okDR and DR.vExpect)then return end;local e=byAddr(addrOf(t));if e then DR.vExpect(e,after)end end -- job 1500
 _G.GokuCompanionVirtualIn=function(t,amount)if not(okDR and DR.vk)then return amount end;local e=byAddr(addrOf(t));if not e then return amount end;local k=DR.vk(e);return amount/k end
 _G.GokuCompanionVK=function(t)if not(okDR and DR.vk)then return 1,1 end;local e=byAddr(addrOf(t));if not e then return 1,1 end;return DR.vk(e)end
 local vLiveAt,vLiveTxt=-1e9,nil
 function api.vLive()
  local now=os.clock();if now-vLiveAt<1 and now>=vLiveAt then return end;vLiveAt=now
  local rows={}
  if okDR and DR.vk then for _,e in ipairs(companions)do if not e.removed and valid(e.actor)then local k,kd=DR.vk(e)
   if k~=1 or kd~=1 then local ok,n=pcall(function()return e.actor:GetFullName()end);if ok and n then rows[#rows+1]=string.format('%s\t%.17g\t%.17g',n,k,kd)end end end end end
  local body=table.concat(rows,'\n');if body==''and vLiveTxt==''then return end;vLiveTxt=body
  pcall(function()local f=io.open(M.VLIVE,'w');if f then f:write('stamp\t'..os.time()..'\n'..body..(body~=''and'\n'or''));f:close()end end)
 end
 -- job 1355: DR factor for one of our companions (nil for any other actor)
 function api.drOf(t)
  if not okDR or not valid(t)then return nil end
  for _,e in ipairs(companions)do if not e.removed and valid(e.actor)and sameAs(e,t)then return DR.pre(e)end end -- job 1548 E
 end
 -- job 1359 (22:46:46 enemy vanished without a line): one 'COMPANION removed' line when an entry leaves the list. Lua values only (also
 -- runs inside the LoadMap reset, where no game call is allowed).
 local function gone(e,reason)
  if not e or e.goneLogged then return end;e.goneLogged=true
  if e.deadAt then reason='dead'elseif e.removed then reason='deleted (menu)'end
  local age=e.bornAt and(os.clock()-e.bornAt)or nil
  if reason=='destroyed'and age and age>=890 then reason='lifespan 900 s'end
  local hp='';if okDR and e.drHp then local ok,v=pcall(DR.real,e,e.drHp);if ok and type(v)=='number'then hp=string.format(', last hp %.6g',v)end end
  log(string.format('COMPANION removed %s reason=%s (%s%s%s)',tostring(e.hero and e.hero.skin and e.hero.skin.title or'?'),tostring(reason),
   e.spar and'spar'or e.friend and'friend'or'enemy',age and string.format(', %.0f s',age)or'',hp))
 end
 function api.reset()
  local died=api.playerDownAt and os.clock()-api.playerDownAt<60
  for _,e in ipairs(companions)do pcall(gone,e,died and'map-change (player died)'or'map-change / travel')end
  companions={};template=nil;voice.reset()
 end
 -- job 1358: the native health pool of a companion is scaled by its damage reduction (goku_companion_dr); ratios use the real health
 local function realHp(e)local hp=tonumber(prop(e.actor,'Health'));if okDR and hp then local ok,v=pcall(DR.real,e,hp);if ok and v then return v end end;return hp end
 api.realHp=realHp
 local function shift(e,on,vt,now) -- COMPANION_TRANSFORM (job 1498: now = the swap itself, at the end of the transformation clip)
  local h=e.hero;local key=on and'trans'or'base';if not h.trans or h.form==key then return end
  if not now and M.tanimOn()and not e.pendingForm and valid(e.actor)then e.pendingForm={shift=on,at=vt or 0,started=false};return end -- job 1498 RIVAL_TRANSFORM_ANIM
  local to=h[key];local hp=realHp(e);local ratio=1 -- job 1358 real health
  if hp and h.stats.health>0 then ratio=math.max(.05,math.min(1,hp/h.stats.health))end
  h.skin=to.skin;h.stats=to.stats;h.form=key;stats(e.actor,h);set(e.actor,'Health',h.stats.health*ratio);e.lastHp=nil;e.drLast=nil;e.drS=nil -- job 1355 / 1358 (real values written)
  pcall(dress,e.actor,h)
  if e.voices and e.voices[key]then local sp=e.voice and e.voice.spoke;e.voice=e.voices[key];if sp then e.voice.spoke=sp end end
  if on then voice.event(e,'transform',vt)end
  log('COMPANION transform '..(on and'-> 'or'<- ')..to.skin.title)
 end
 -- COMPANION_PUPPET (user 02:04 'skill animasyonunda beni taklit etmesin'): a hidden copy of the player's flight body with the
 -- player's flight anim class but no owner -> plays the plain hover; used instead of the player while the player plays a skill
 -- montage or while the companion just hovers, so companions never copy skills and each hovers on its own clock.
 local function puppet(e,src,pc)
  if valid(e.puppet)then return e.puppetComp end
  if e.puppetFailed then return nil end
  local ok,err=pcall(function()
   local inst=src:GetAnimInstance();local acls=valid(inst)and inst:GetClass();local mesh=prop(src,'SkeletalMesh')
   assert(valid(acls)and valid(mesh),'no flight anim')
   local p=e.actor:K2_GetActorLocation()
   local tr={Translation={X=p.X,Y=p.Y,Z=p.Z-3000},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
   local act=gsv:BeginDeferredActorSpawnFromClass(pc,StaticFindObject('/Script/Engine.SkeletalMeshActor'),tr,1,nil);assert(valid(act),'spawn')
   gsv:FinishSpawningActor(act,tr)
   local c=prop(act,'SkeletalMeshComponent');assert(valid(c),'component')
   pcall(function()act:SetActorEnableCollision(false)end)
   c:SetSkeletalMesh(mesh,true);set(c,'VisibilityBasedAnimTickOption',0);pcall(function()c:SetAnimationMode(1)end);c:SetAnimClass(acls) -- UE5: SetAnimClass (SetAnimInstanceClass is not exposed)
   pcall(function()act:SetActorHiddenInGame(true)end)
   pcall(function()act:K2_AttachToActor(e.actor,FName('None'),1,1,1,false)end)
   e.puppet=act;e.puppetComp=c;log('COMPANION idle flight puppet '..acls:GetFName():ToString())
  end)
  if not ok then e.puppetFailed=true;log('COMPANION idle flight puppet failed '..tostring(err))end
  return e.puppetComp
 end
 -- COMPANION_FLIGHTBODY (user 02:34 'sectigim ucus turunu secmiyor'): in the air the companion shows its own Flight-skeleton body
 -- driven by the player's flight anim blueprint (ABP_Player) on the companion itself: own size, own speed / hover / lean, and the
 -- flight style (FlightType) of the player's flight component. Ground / fights keep the ALS body.
 local flightAnim
 local function flightAnimClass()
  if valid(flightAnim)then return flightAnim end
  local cdo=StaticFindObject('/Game/SuperheroFlight/Blueprints/Characters/BP_Player.Default__BP_Player_C')
  local m=valid(cdo)and prop(cdo,'Mesh');local c=valid(m)and prop(m,'AnimClass');if valid(c)then flightAnim=c end;return flightAnim
 end
 -- Claude 2026-11-07 job 1378 ERRFIX (log 'COMPANION flight body failed after 5 tries ...: component', 06.11 22:04 / 22:25 / 22:55 /
 --  23:54): AActor::AddComponentByClass returns no valid component for some companion actors (same native template class for every
 --  hero, SkeletalMeshComponent is an engine class that is always loaded, so it is the actor state at that moment, not the hero mesh;
 --  retrying the same call 5x failed the same way). Fallback: the flight body is the SkeletalMeshComponent of a separately spawned
 --  SkeletalMeshActor (the spawn path the idle flight puppet uses) attached to the companion root; it gets the same relative
 --  transform, mesh, materials and anim class below. dress() leaves that actor visible; reset / lost / remove destroy it.
 local function fbActor(e,a,why)
  if valid(e.fbActor)then pcall(function()e.fbActor:K2_DestroyActor()end)end;e.fbActor=nil;e.hero.fbActorName=nil
  local okS,act=pcall(function()
   local p=a:K2_GetActorLocation();local tr={Translation={X=p.X,Y=p.Y,Z=p.Z},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
   local x=gsv:BeginDeferredActorSpawnFromClass(a,StaticFindObject('/Script/Engine.SkeletalMeshActor'),tr,1,nil);assert(valid(x),'spawn')
   gsv:FinishSpawningActor(x,tr);return x
  end)
  if not okS or not valid(act)then return nil end
  local c=prop(act,'SkeletalMeshComponent');if not valid(c)then pcall(function()act:K2_DestroyActor()end);return nil end
  pcall(function()act:SetActorEnableCollision(false)end);pcall(function()act:SetActorHiddenInGame(false)end)
  local root=prop(a,'RootComponent');if not valid(root)then pcall(function()root=a:K2_GetRootComponent()end)end
  local okA=valid(root)and pcall(function()c:K2_AttachToComponent(root,FName('None'),2,2,2,false)end)
  if not okA then okA=pcall(function()act:K2_AttachToActor(a,FName('None'),2,2,2,false)end)end
  if not okA then pcall(function()act:K2_DestroyActor()end);return nil end
  e.fbActor=act;e.hero.fbActorName=act:GetFullName()
  if not e.fbActorNoted then e.fbActorNoted=true;local begun;pcall(function()begun=a:HasActorBegunPlay()end)
   log('COMPANION flight body: AddComponentByClass gave no component ('..tostring(why):gsub('^.-%.lua:%d+:%s*','')..', begunPlay='..tostring(begun)..') -> separate flight actor attached: '..tostring(e.hero.skin and e.hero.skin.title))end
  return c
 end
 local function flightBody(e)
  if e.fbFailed then return nil end;if valid(e.fb)then return e.fb end
  -- job 1357 (log 22:04:42 'flight body failed ...:274: component' twice, on screen): the component of both friends went away and
  -- AddComponentByClass returned nothing -> fbFailed for good. Now: a lost component shows the walking body again and is rebuilt (max
  -- M.FB_LOST times); an actor that is busy / being destroyed is tried again later; a failed add is retried M.FB_TRIES times
  -- M.FB_RETRY s apart with ONE short log line (no Lua position -> the error watch does not pop); the full error only on the give-up.
  if e.fb~=nil then
   e.fb=nil;e.hero.fbName=nil;e.fbLost=(e.fbLost or 0)+1;if valid(e.fbActor)then pcall(function()e.fbActor:K2_DestroyActor()end)end;e.fbActor=nil;e.hero.fbActorName=nil -- job 1378 ERRFIX
   if e.fbOn then e.fbOn=false;e.hero.flightActive=false;pcall(function()local body=prop(e.actor,'Mesh');if valid(body)then body:SetVisibility(true,false)end end)end
   if e.fbLost>M.FB_LOST then e.fbFailed=true;log('COMPANION flight body lost '..e.fbLost..'x, walking body only: '..tostring(e.hero.skin and e.hero.skin.title));return nil end
   log('COMPANION flight body lost ('..e.fbLost..'/'..M.FB_LOST..'), rebuilding: '..tostring(e.hero.skin and e.hero.skin.title))
  end
  local fl=e.hero.skin.flight;if not fl then e.fbFailed=true;return nil end
  local now=os.clock()
  if e.fbRetryAt and now<e.fbRetryAt and now>=e.fbRetryAt-M.FB_RETRY*2 then return nil end
  do local okD,dying=pcall(function()return e.actor:IsActorBeingDestroyed()end);if not valid(e.actor)or not okD or dying==true then e.fbRetryAt=now+M.FB_RETRY;return nil end end
  local ok,err=pcall(function()
   local a=e.actor;local mesh=prop(a,'Mesh');local cls=StaticFindObject('/Script/Engine.SkeletalMeshComponent')
   assert(valid(mesh)and valid(cls),'body not ready')
   local acls=assert(flightAnimClass(),'no flight anim class')
   local okC,c=pcall(function()return a:AddComponentByClass(cls,false,{Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false)end)
   if not(okC and valid(c))then c=fbActor(e,a,okC and('returned '..type(c))or tostring(c))end;assert(valid(c),'component') -- job 1378 ERRFIX: separate actor fallback
   local rl=mesh:GetPropertyValue('RelativeLocation');local rr=mesh:GetPropertyValue('RelativeRotation')
   local base=e.hero.baseLoc or{X=rl.X,Y=rl.Y,Z=rl.Z};local z=fl.pelvis and math.max(-80,math.min(160,fl.pelvis-100))or 0
   c:K2_SetRelativeLocationAndRotation({X=base.X,Y=base.Y,Z=base.Z+z},{Pitch=rr.Pitch,Yaw=rr.Yaw,Roll=rr.Roll},false,{},false)
   assert(valid(fl.mesh),'flight mesh freed');c:SetSkeletalMesh(fl.mesh,true);for i,m in ipairs(fl.materials)do if valid(m)then c:SetMaterial(i-1,m)end end
   pcall(function()c:SetCollisionEnabled(0)end);pcall(function()c:SetAnimationMode(1)end);c:SetAnimClass(acls)
   c:SetVisibility(false,false);e.fb=c;e.hero.fbName=c:GetFullName();log('COMPANION flight body '..fl.mesh:GetFName():ToString())
  end)
  if not ok then
   e.fbTries=(e.fbTries or 0)+1
   if e.fbTries>=M.FB_TRIES then e.fbFailed=true;log('COMPANION flight body failed after '..e.fbTries..' tries '..tostring(err));e.fbOn=false;e.hero.flightActive=false;pcall(function()local body=prop(e.actor,'Mesh');if valid(body)then body:SetVisibility(true,false);body:SetHiddenInGame(false,false)end end) -- job 1361 walking body stays visible
   else e.fbRetryAt=now+M.FB_RETRY
    if e.fbTries==1 then local why=tostring(err):gsub('^.-%.lua:%d+:%s*',''):gsub('attempt to ','attempt: ');log('COMPANION flight body not ready ('..why..'), retry every '..M.FB_RETRY..' s up to '..M.FB_TRIES..'x: '..tostring(e.hero.skin and e.hero.skin.title))end
   end
  else e.fbTries=nil;e.fbRetryAt=nil end
  return e.fb
 end
 -- COMPANION_OWNFLIGHT (user 01.11 13:39 video 'beni hic taklit etmesin elinden geldigince sadece statlari alsin ve flight stylesi de
 -- menuden yoneteyim artik o da bana bagli olmasin'): the flight body no longer reads the PLAYER's flight component (that is where the
 -- ki blast / beam / power up / dodge poses came from). Each companion gets a private, never-ticking copy of the component: movement
 -- values are copied once when it is made, every combat flag is held off, and the flight style is the companion's own (NUMPAD 3 menu,
 -- remembered per character also through fast travel). Speed / lean come from the companion's own movement.
 M.FLIGHT_STYLES={'STIL A','STIL B','STIL C','STIL D','STIL E'}
 api.flightStyles=api.flightStyles or{}
 api.flightStyleNames=M.FLIGHT_STYLES
 local COMBAT={'beam','ki','blast','fire','power','charge','aim','melee','strike','dodge','arrow','attack','block','guard','punch','kick',
  'skill','combo','montage','shoot','machine','smash','bow','grab','throw','hit','stun','emote','taunt','cast','special','ultimate','spirit'}
 local function combatName(n)n=n:lower();for _,w in ipairs(COMBAT)do if n:find(w,1,true)then return true end end;return false end
 local SCALAR={BoolProperty=true,FloatProperty=true,DoubleProperty=true,IntProperty=true,ByteProperty=true,EnumProperty=true}
 local sfcN=0
 local function ownSfc(e,pawn)
  if valid(e.ownSfc)then return e.ownSfc end
  if e.ownSfcFailed then return nil end
  local ok,err=pcall(function()
   local src=prop(pawn,'SuperheroFlightComponent');assert(valid(src),'player has no flight component')
   local cls=src:GetClass();sfcN=sfcN+1
   local c=StaticConstructObject(cls,e.actor,FName('GokuCompanionFlight'..sfcN),0,0,false,false,nil);assert(valid(c),'construct')
   local flags,copied,dump={},0,{}
   local st=cls
   while valid(st)do
    local nm=st:GetFName():ToString();if nm=='ActorComponent'or nm=='Object'then break end
    pcall(function()st:ForEachProperty(function(fp)
     local n=fp:GetFName():ToString();local k=fp:GetClass():GetFName():ToString()
     if SCALAR[k]then
      local v=prop(src,n);if #dump<60 then dump[#dump+1]=n..'='..tostring(v)end
      if k=='BoolProperty'and combatName(n)then flags[#flags+1]=n;set(c,n,false)
      elseif v~=nil and not combatName(n)then set(c,n,v);copied=copied+1 end
     end
    end)end)
    local ok2,sup=pcall(function()return st:GetSuperStruct()end);st=ok2 and sup or nil
   end
   e.sfcFlags=flags;e.ownSfc=c
   if not api.sfcDumped then api.sfcDumped=true;log('COMPANION_OWNFLIGHT player flight component: '..table.concat(dump,' '))end
   log('COMPANION_OWNFLIGHT own flight component ('..copied..' values copied, '..#flags..' combat flags held off: '..table.concat(flags,',')..')')
  end)
  if not ok then e.ownSfcFailed=true;log('COMPANION_OWNFLIGHT failed, flight body keeps no flight component: '..tostring(err))end
  return e.ownSfc
 end
 local INST_FLAGS={'KiFireL','KiFireR','PowerUp?','MachineBlast?','Arrow?','ArrowFire','BeamFire','Beam?','1HBeam?','Melee Strikes?',
  'PowerUpFinish','Dodge','SprintEnergyBlast','IsAiming','SprintHover?'}
 local function styleOf(e,pawn)
  if e.flightType~=nil then return e.flightType end
  local key=e.hero.skin and e.hero.skin.title or e.hero.id
  local v=api.flightStyles[key]
  if v==nil then -- first flight: start from the player's current style once, the menu changes it afterwards
   local pm=prop(pawn,'Mesh');local pi=valid(pm)and pm:GetAnimInstance();local ft=valid(pi)and tonumber(prop(pi,'FlightType'))
   v=math.max(0,math.min(#M.FLIGHT_STYLES-1,ft or 0))
  end
  e.flightType=v;api.flightStyles[key]=v;return v
 end
 function api.flightStyleOf(e)return styleOf(e,nil)end
 function api.setFlightStyle(e,i)
  if not e then return false end;i=math.max(0,math.min(#M.FLIGHT_STYLES-1,tonumber(i)or 0))
  e.flightType=i;api.flightStyles[e.hero.skin and e.hero.skin.title or e.hero.id]=i
  if valid(e.ownSfc)then set(e.ownSfc,'FlightType',i)end
  log('COMPANION_OWNFLIGHT style '..tostring(e.hero.skin and e.hero.skin.title)..' -> '..M.FLIGHT_STYLES[i+1]);return true
 end
 local function flightDrive(e,pawn,on)
  local fb=flightBody(e)
  if not fb then -- job 1361: no flight body (failed / lost) -> the walking body is never left hidden
   if e.fbOn then e.fbOn=false;e.hero.flightActive=false end
   if not e.bodyShown then e.bodyShown=true;pcall(function()local body=prop(e.actor,'Mesh');if valid(body)then body:SetVisibility(true,false);body:SetHiddenInGame(false,false)end end)end
   return false
  end
  e.bodyShown=nil
  local body=prop(e.actor,'Mesh')
  if on then
   local inst=fb:GetAnimInstance()
   if valid(inst)then
    local ft=styleOf(e,pawn);local sfc=ownSfc(e,pawn)
    -- Claude 2026-11-19 job 1548 COMPANION_PERF C: the flight flags are written when the anim instance / own flight component / style
    --  change, plus a 0.5 s refresh (was ~25 property writes on every 33 ms tick)
    local ia,sa,now=addrOf(inst),valid(sfc)and addrOf(sfc)or false,os.clock()
    if e.fwInst~=ia or e.fwSfc~=sa or e.fwFt~=ft or not e.fwAt or now>=e.fwAt or now<e.fwAt-5 then e.fwInst,e.fwSfc,e.fwFt,e.fwAt=ia,sa,ft,now+.5
    if valid(sfc)then
     set(inst,'SuperheroFlightComponent',sfc)
     set(sfc,'FlightType',ft);for _,k in ipairs(e.sfcFlags or{})do set(sfc,k,false)end
    else set(inst,'SuperheroFlightComponent',nil)end
    set(inst,'FlightType',ft);for _,k in ipairs(INST_FLAGS)do set(inst,k,false)end
    end
   end
   if not e.fbOn then e.fbOn=true;e.hero.flightActive=true;fb:SetHiddenInGame(false,false);fb:SetVisibility(true,false);if valid(body)then body:SetVisibility(false,false)end end
  elseif e.fbOn then
   e.fbOn=false;e.hero.flightActive=false;fb:SetVisibility(false,false);if valid(body)then body:SetVisibility(true,false)end
  end
  return true
 end
 -- job 1350: IsActorBeingDestroyed in pcall (log 20:22:46: a stale entry threw 'UFunction expected 0 parameters' and stopped the tick)
 local function destroying(a)local ok,v=pcall(function()return a:IsActorBeingDestroyed()end);return not ok or v==true end
 local function alive(e)
  local a=e.actor;if not valid(a)or destroying(a)then return false end
  local h=tonumber(prop(a,'Health'));return not(h and h<=0)and prop(a,'dead?')~=true
 end
 local function targetAlive(t)
  if not valid(t)or destroying(t)then return false end
  if prop(t,'dead?')==true then return false end
  local h=tonumber(prop(t,'Health'));return not(h and h<=0)
 end
 local ai=StaticFindObject('/Script/AIModule.Default__AIBlueprintHelperLibrary')
 local function assist(e,target)
  local a,c=e.actor,e.controller
  do local x=addrOf(target);if x and e.target and valid(e.target)and addrOf(e.target)==x then return end end -- job 1548 E: by address
  e.target=target;set(a,'SeenActorAI',target)
  if valid(c)then
   if not valid(ai)then ai=StaticFindObject('/Script/AIModule.Default__AIBlueprintHelperLibrary')end
   local bb=valid(ai)and ai:GetBlackboard(c)
   if valid(bb)then pcall(function()bb:SetValueAsObject(FName('AIReference'),target);bb:SetValueAsBool(FName('CanSeeAI'),true);bb:SetValueAsBool(FName('Agro'),true)end)end
  end
 end
 local function fighting(e,origin,leash)
  local t=prop(e.actor,'SeenActorAI');if not targetAlive(t)then return false end
  local p=t:K2_GetActorLocation();return(p.X-origin.X)^2+(p.Y-origin.Y)^2+(p.Z-origin.Z)^2<leash*leash
 end
 local tickN=0
 -- COMPANION_MANAGER (user 01.11 09:54, Numpad 3 menu): list, per-companion form / power, transform all / next / base with the
 -- DBSZ transformation clips + transform line, sparring (1v1 vs the player; ends when its real health is gone, never dies), and the
 -- friendly-fire switch (player can / cannot lock on and hurt friends).
 api.friendlyFire=false
 function api.list() -- Claude 2026-11-19 job 1548 COMPANION_PERF B: inside one tick the list is built once and shared (the AI asked 4-6x per rival)
  if api.inTick and api.listN==tickN and api.listC then return api.listC end
  local out={};for _,e in ipairs(companions)do if alive(e)then out[#out+1]=e end end
  if api.inTick then api.listN=tickN;api.listC=out end;return out end
 function api.familyForms(e)catalog();local fam=family(e.hero.id);local out={};for _,r in ipairs(list)do if family(r.id)==fam then out[#out+1]=r end end;return out end
 -- job 1359 (user 22:49 'spawn menude ki seviyeye gore form kilidini kaldir'): no player-level lock for DB characters any more - every
 -- form is selectable / usable (menu, Numpad 4/5/6, enemy auto form, fight form, loyalty); the player's own form locks are untouched
 function api.unlocked()return true end
 local TCLIP='/Game/GokuForms/Animations/ALS/'
 local function releaseClip(name)
  name=name or''
  if name:find('UI$')and not name:find('MUI')then return'A_0000_50_A_STD_g001_FMC1_LPOT'end
  if name:find('MUI')or name:find('Ego')or name:find('Beast')or name:find('UltraDivine')then return'A_0000_51_A_STD_g001_FMC1_3OT'end
  if name:find('Blue')or name:find('SSB')or name:find('CCGoku')then return'A_0000_43_A_STD_g001_FMC1_3OT'end
  if name:find('God')or name:find('SSG')or name:find('Rose')then return'A_0001_42_A_STD_g001_FMC1_3OT'end
  if name:find('SSJ[4-9]')or name:find('SSJ10')or name:find('AF')or name:find('LSS')or name:find('FullPower')then return'A_0000_33_A_STD_g001_FMC1_3OT'end
  if name:find('SSJ3')then return'A_0000_23_A_STD_g001_FMC1_3OT'end
  if name:find('SSJ2')then return'A_0000_22_A_STD_g001_FMC1_3OT'end
  return'A_0000_41_A_STD_g001_FMC1_LPOT'
 end
 local function playClip(e,name)
  local p=TCLIP..name;local ok,a=pcall(asset,p..'.'..name,'AnimSequence');if not ok or not valid(a)then return end
  local body=prop(e.actor,'Mesh')
  pcall(function()body:GetAnimInstance():PlaySlotAnimationAsDynamicMontage(a,FName('DefaultSlot'),.15,.2,1,1,-1,0)end)
  pcall(function()Skills.groundAnim(e,false,log)end)
 end
 local formCache={}
 local function formData(e,id)
  local key=id..'|'..tostring(e.hero.costumeSource)..'|'..tostring(e.hero.powerPct)..'|'..string.format('%.6g',M.globalPower().factor)..'|'..(e.hero.enemy and string.format('E%.6g',(enemyF()))or'F')..'|X'..tostring(e.hero.fixedMult)..'|M'..string.format('%.6g',tonumber(api.formMult(id))or -1) -- job 1548 #9: the form multiplier (mastery level / Gohan base) is part of the key -- job 1393 -- job 1410b enemy difficulty -- job 1511
  local hit=formCache[key];if hit and hit.skin and valid(hit.skin.mesh)then return hit end;formCache[key]=nil -- job 757: never reuse a freed skin
  local k=1;if e.hero.costumeSource then for i,c in ipairs(api.costumes(id))do if c.source==e.hero.costumeSource then k=i;break end end end
  local d={id=id,skin=look({hero=id,costume=k}),stats=power({hero=id,power=e.hero.powerPct or 100,fixedMult=e.hero.fixedMult},e.hero.enemy==true)};api.fcN=(api.fcN or 0)+1;if api.fcN>64 then formCache={};api.fcN=1 end;formCache[key]=d;return d -- job 1548 E: at most 64 entries -- job 1410b -- job 1511
 end
 local function resetFlightBody(e)
  if valid(e.fbActor)then pcall(function()e.fbActor:K2_DestroyActor()end)elseif valid(e.fb)then pcall(function()e.fb:SetVisibility(false,false);e.fb:K2_DestroyComponent(e.actor)end)end
  e.fbActor=nil;e.hero.fbActorName=nil -- job 1378 ERRFIX
  e.fb=nil;e.fbFailed=nil;e.fbOn=false;e.hero.flightActive=false;e.hero.fbName=nil;e.fbTries=nil;e.fbRetryAt=nil;e.fbLost=nil -- job 1357
 end
 local function applyForm(e,d,full) -- job 1422b: full = rival transform ladder (full health in the new form); api.voice above = rival AI lines
  local h=e.hero;local hp=realHp(e);local ratio=1 -- job 1358 real health
  if hp and h.stats.health>0 and not full then ratio=math.max(.05,math.min(1,hp/h.stats.health))end
  h.id=d.id;h.skin=d.skin;h.stats=d.stats;h.base={skin=d.skin,stats=d.stats};h.form='base';h.trans=nil
  stats(e.actor,h);set(e.actor,'Health',h.stats.health*ratio);e.lastHp=nil;e.drLast=nil;e.drS=nil -- job 1355 / 1358
  resetFlightBody(e);pcall(dress,e.actor,h)
  pcall(voice.register,e,d.id:match('^OWN_(.+)$')or'Base')
 end
 -- queue a transformation: intro clip + line now, the new body at the end of the intro, then the release clip
 function api.transform(e,id,vt,full) -- job 1422b full health option
  if M.hidden(id)then id=api.resolve(id)end -- job 1364
  if not e or not alive(e)or not id or id==e.hero.id then return false,'ayni form'end
  if not api.unlocked(id)then return false,'kilitli'end
  local ok,d=pcall(formData,e,id);if not ok then log('COMPANION_MANAGER form '..tostring(d));return false,'yuklenemedi'end
  e.pendingForm={data=d,at=(vt or 0)+1.8,started=false,full=full==true}
  return true
 end
 function api.nextForm(e)
  local forms=api.familyForms(e);local at
  for i,r in ipairs(forms)do if r.id==e.hero.id then at=i;break end end
  for i=(at or 0)+1,#forms do if api.unlocked(forms[i].id)then return forms[i].id end end
 end
 function api.baseForm(e)local forms=api.familyForms(e);return forms[1]and forms[1].id end
 -- job 1422b RIVAL_TRANSFORM: form power (the hooks multiplier power() uses) and the player's strongest unlocked form (5 s cache)
 function api.formMult(id)local n=type(id)=='string'and id:match('^OWN_(.+)$');if not n or not hooks.multiplier then return nil end
  local now=os.clock();local C=api.fmC;if not C or now-C.at>=1 or now<C.at then C={at=now,v={}};api.fmC=C end -- Claude 2026-11-19 job 1548 COMPANION_PERF A: 1 s result cache
  local hit=C.v[n];if hit~=nil then return hit or nil end
  local ok,m=pcall(hooks.multiplier,n);m=ok and tonumber(m)or nil
  if not m and n:match('^Goku.')then ok,m=pcall(hooks.multiplier,n:sub(5));m=ok and tonumber(m)or nil end;C.v[n]=m or false;return m end
 -- Claude 2026-11-22 job 2184 RIVAL_POWER (user: 'o guclu rakip olmasi gerektiginden cok daha guclu cikti'; log 12:01:15 GameSave5 Base + SSJ
 --  L3 x70 -> 'strongest form x2.8e+04'): the fusion families (Gogeta / Vegito / Kefla) follow Goku's / Caulifla's unlocks, so Vegito SSJ
 --  (fusion base x400 x SSJ x70 = x2.8e4) counted as the player's strongest form. Fusions are temporary (time limit + cooldown): they are
 --  left out; the player's CURRENT form still counts (a fused player keeps a fair rival). Shenron rival / tournament / dragon / RIVAL_TRANSFORM.
 api.FUSION_FAM={Gogeta=true,Vegito=true,Kefla=true}
 function api.playerMaxMult()
  local now=os.clock();if api.pmmAt and now-api.pmmAt<5 and now>=api.pmmAt then return api.pmm,api.pmmName end;api.pmmAt=now
  catalog();local best,bn=1,'Base'
  catalog();for _,r in ipairs(list)do local n=r.id:match('^OWN_(.+)$');local m=api.formMult(r.id)
   if n and m and m>best and not api.FUSION_FAM[family(r.id)]then local okA,al=false,false -- job 2184: fusions left out
    if hooks.allowed then okA,al=pcall(hooks.allowed,n);if not(okA and al==true)and n:match('^Goku.')then okA,al=pcall(hooks.allowed,n:sub(5))end end
    if okA and al==true then best,bn=m,n end end end
  do local okC,cm,cn=pcall(function()return api.playerCurMult()end);cm=okC and tonumber(cm)or nil;if cm and cm>best then best,bn=cm,cn end end -- job 2184: the current form
  api.pmm,api.pmmName=best,bn;return best,bn end
 -- job 1425b RIVAL_FOLLOW: the player's CURRENT form (main.lua hooks.currentForm) and its multiplier (the Forms table power() uses)
 function api.playerCurMult()
  if not(hooks.currentForm and hooks.multiplier)then return nil end
  local ok,n=pcall(hooks.currentForm);if not ok or type(n)~='string'then return nil end
  local ok2,m=pcall(hooks.multiplier,n);m=ok2 and tonumber(m)or nil;return m,n end
 function api.setPower(e,pct)
  pct=tonumber(pct);assert(pct and pct>0 and pct<=100,'Guc % 1-100 olmali')
  e.hero.powerPct=pct;local d=formData(e,e.hero.id);local h=e.hero
  local hp=realHp(e);local ratio=(hp and h.stats.health>0)and math.max(.05,math.min(1,hp/h.stats.health))or 1 -- job 1358 real health
  h.stats=d.stats;h.base={skin=h.skin,stats=d.stats};stats(e.actor,h);set(e.actor,'Health',h.stats.health*ratio);e.drLast=nil;e.drS=nil -- job 1355 / 1358
  log(string.format('COMPANION_MANAGER power %s %d%% hp=%.3g dmg=%.3g',h.skin.title,pct,h.stats.health,h.stats.damage))
 end
 -- COMPANION_COSTUME (user 01.11 10:51): change the costume of an already spawned character from the Numpad 3 menu; the costume of the
 -- form it shows now changes at once, its other form (fight form / later transformations) follows with the same costume source.
 function api.costumeOf(e)
  local h=e.hero;local id=(h.form=='trans'and h.trans and h.trans.id)or h.id;local list=api.costumes(id);local k=1
  if h.costumeSource then for i,c in ipairs(list)do if c.source==h.costumeSource then k=i;break end end end
  return id,list,k
 end
 function api.setCostume(e,k)
  if not e or not alive(e)then return false,'karakter yok'end
  local h=e.hero;local id,list=api.costumeOf(e);local c=list[k];if not c then return false,'bu formun kostumu yok'end
  local function match(fid)local n=1;for i,x in ipairs(api.costumes(fid))do if x.source==c.source then n=i;break end end;return n end
  local ok,skin=pcall(look,{hero=id,costume=k});if not ok then log('COMPANION_COSTUME '..tostring(skin));return false,'yuklenemedi'end
  h.costumeSource=c.source;h.skin=skin
  if h.form=='trans'and h.trans then h.trans.skin=skin;if h.base then pcall(function()h.base.skin=look({hero=h.id,costume=match(h.id)})end)end
  else if h.base then h.base.skin=skin end;if h.trans then pcall(function()h.trans.skin=look({hero=h.trans.id,costume=match(h.trans.id)})end)end end
  resetFlightBody(e);local good,why=pcall(dress,e.actor,h);if not good then log('COMPANION_COSTUME dress '..tostring(why))end
  log('COMPANION_COSTUME '..skin.title);return true
 end
 local ai2=StaticFindObject('/Script/AIModule.Default__AIBlueprintHelperLibrary')
 local function sides(e,friend)
  local a,c=e.actor,e.controller
  set(a,'RealmAlly',friend);set(a,'RealmCharacter',friend)
  if valid(c)then set(c,'realm?',friend);set(c,'gaurd',friend);pcall(function()c:SetPropertyValue('SeenActor',nil)end)
   if not valid(ai2)then ai2=StaticFindObject('/Script/AIModule.Default__AIBlueprintHelperLibrary')end
   local bb=valid(ai2)and ai2:GetBlackboard(c)
   if valid(bb)then pcall(function()bb:SetValueAsBool(FName('CanSeePlayer'),not friend);bb:SetValueAsBool(FName('CanSeeAI'),false);bb:ClearValue(FName('AIReference'))end)end
  end
  set(a,'SeenActorAI',nil);e.target=nil
 end
 function api.spar(e,on)
  if on then
   for _,o in ipairs(companions)do if o.spar and o~=e then api.spar(o,false)end end
   if not e.friend then return false,'sadece dost karakterle idman'end
   local n=e.hero.stats.health;e.spar={normal=n,pool=math.min(FLOAT_MAX,n*4)};e.friend=false -- job 1441: sparring pool <= 3e38 (n x4 overflowed the float)
   set(e.actor,'Invincible',false);set(e.actor,'DisableLockOn?',false);set(e.actor,'HealthMax',e.spar.pool);set(e.actor,'Health',e.spar.pool);e.drS=nil -- job 1358
   sides(e,false);log('COMPANION_MANAGER spar start '..e.hero.skin.title);return true
  elseif e.spar then
   local n=e.spar.normal;e.spar=nil;e.friend=true
   set(e.actor,'HealthMax',n);set(e.actor,'Health',n);set(e.actor,'dead?',false);e.drS=nil;sides(e,true) -- job 1358
   pcall(function()local acm=prop(e.actor,'CharacterMovement');acm:StopMovementImmediately()end)
   log('COMPANION_MANAGER spar end '..e.hero.skin.title);return true
  end
 end
 function api.sparState(e)if not e or not e.spar then return nil end;local hp=realHp(e)or 0;return math.max(0,math.min(100,math.floor((hp-(e.spar.pool or e.spar.normal*4)*.75)/((e.spar.pool or e.spar.normal*4)*.25)*100+.5)))end
 function api.friendlyApply(a)for _,e in ipairs(companions)do if e.spar and valid(e.actor)and sameAs(e,a)then return end end;set(a,'DisableLockOn?',not api.friendlyFire);set(a,'Invincible',not api.friendlyFire)end
 function api.remove(e)e.removed=true;local r,t,one={},(e.hero.skin and e.hero.skin.title),false;for _,x in ipairs(api.roster)do if not one and x.title==t then one=true else r[#r+1]=x end end;api.roster=r; -- job 1548 #11: only this entry (two friends with the same title)
 pcall(function()resetFlightBody(e)end);pcall(function()e.actor:K2_DestroyActor()end);pcall(function()if valid(e.controller)then e.controller:K2_DestroyActor()end end)end
 -- Claude 2026-11-14 job 1498 RIVAL_TRANSFORM_ANIM (user: 'n+3 rakipler donusunce donusum animasyonlarina girsinler'): RAKIP DONUSUM ANIMASYONU
 --  (Mods/GokuMod/companion_transform_anim.txt, no file = ACIK). A transformation plays the PLAYER's clips of the new form on the body that
 --  is shown (ALS mesh / flight body: Flight variant, else hover in place): intro -> swap at its end (<= TANIM_MAX s, Invincible, AI paused,
 --  beams / rush cancelled) -> release clip; shockwave burst at the start and the swap, the hero's transform line. Not resident (skill
 --  preload) -> instant swap + burst, the clips are queued. KAPALI = the old generic clip (job 1422b).
 M.TANIM_FILE='Mods/GokuMod/companion_transform_anim.txt';M.TANIM_MAX=3;M.TANIM_REL=1.5
 M.TANIM_FX='/Game/Shockwaves/FX/NS_ShockWave_01.NS_ShockWave_01'
 local tanimAt,tanimV=-10,true
 function M.tanimOn()local now=os.clock();if now-tanimAt<1 and now>=tanimAt then return tanimV end;tanimAt=now
  local v;pcall(function()local f=io.open(M.TANIM_FILE,'r');if f then v=f:read('*l');f:close()end end);v=tostring(v or''):lower()
  tanimV=not(v:find('off',1,true)or v:find('kapali',1,true));return tanimV end
 local cine={}
 local function cineMod(k,file)if cine[k]==nil then local ok,m=pcall(dofile,file);cine[k]=(ok and type(m)=='table')and m or false
  if not cine[k]then log('TRANSFORM_ANIM '..k..' clips unavailable: '..tostring(m))end end;return cine[k]or nil end
 function M.gokuKey(n)local s=tostring(n or''):gsub('^Goku',''):gsub('^Black',''):gsub('^Vegeta','')
  if s:find('MUI')then return'MUI'end;if s:find('UI')or s:find('Ultra')or s:find('Instinct')then return'UI'end
  if s:find('SSB')or s:find('Blue')or s:find('CC')or s:find('Rose')then return'SSB'end;if s:find('SSG')or s:find('God')then return'SSG'end
  if s:find('SSJ[4-9]')or s:find('SSJ1%d')or s:find('AF')or s:find('TB')or s:find('Berserk')or s:find('LSS')then return'SSJ4'end
  if s:find('SSJ3')then return'SSJ3'end;if s:find('SSJ2')then return'SSJ2'end;if s:find('SSJ')or s:find('Super')then return'SSJ'end;return nil end
 -- the player's clips of form id on rig kind ('ALS' | 'Flight'): {intro, introSeconds, release, releaseSeconds} or nil
 function api.tclips(id,kind)
  local n=tostring(id or''):match('^OWN_(.+)$')or tostring(id or'');local c
  if n:find('^Vegeta')then local V=cineMod('vegeta','Mods/GokuVisualPreview/Scripts/goku_vegeta_cinematics.lua');if V then local ok,r=pcall(V.forForm,n,kind);if ok then c=r end end
  elseif n:find('^Broly')then local B=cineMod('broly','Mods/GokuVisualPreview/Scripts/goku_broly_cinematics.lua');if B then local ok,r=pcall(B.forForm,n,kind,nil,nil);if ok then c=r end end end
  if not(c and c.intro)then local okT,T=pcall(require,'goku_companion_tclips');local k=M.gokuKey(n);c=okT and type(T)=='table'and k and T[k]and T[k][kind]or nil end
  return(c and c.intro)and c or nil
 end
 local function spPre()local ok,SP=pcall(require,'goku_skill_preload');return ok and type(SP)=='table'and SP or nil end
 function api.tanimWarm(e)local SP=spPre();if not SP then return end
  for _,r in ipairs(api.familyForms(e)or{})do for _,k in ipairs({'ALS','Flight'})do local c=api.tclips(r.id,k);if c then SP.want(c.intro,'AnimSequence');if c.release then SP.want(c.release,'AnimSequence')end end end end
  SP.want(M.TANIM_FX,'NiagaraSystem')end
 -- Claude 2026-11-19 job 1548 E: the planned rival follow form's body meshes go to the idle preload queue (goku_skill_preload: game thread,
 --  only while the player is idle, kept alive), so the later transformation finds them resident; not loaded yet -> the old load path
 function api.prewarmForm(e,id)
  local SP=spPre();if not SP or not(e and e.hero)then return end;catalog();local row=byId[id];if not row then return end
  local k=1;if e.hero.costumeSource then for i,c in ipairs(api.costumes(id))do if c.source==e.hero.costumeSource then k=i;break end end end
  local c=api.costumes(id)[k];local mesh=c and c.mesh or(row.parts[1]and row.parts[1].mesh)
  if type(mesh)=='string'then SP.want(mesh,'SkeletalMesh')
   local f=c and c.flight;local fm=f and f.mesh or(mesh:find('_ALS')and(mesh:gsub('_ALS','_Flight')));if type(fm)=='string'then SP.want(fm,'SkeletalMesh')end end
 end
 local function tburst(e)local SP=spPre();local sys=SP and SP.get(M.TANIM_FX,'NiagaraSystem');if not sys then return end
  pcall(function()local nf=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary');local p=e.actor:K2_GetActorLocation()
   nf:SpawnSystemAtLocation(e.actor,sys,{X=p.X,Y=p.Y,Z=p.Z-80},{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1},true,true,0,true)end)end
 local function tplay(e,path,fly)local SP=spPre();local a=path and(SP and SP.get(path,'AnimSequence')or StaticFindObject(path));if not valid(a)then return false end
  local comp=fly and valid(e.fb)and e.fb or prop(e.actor,'Mesh');if not valid(comp)then return false end
  return pcall(function()comp:GetAnimInstance():PlaySlotAnimationAsDynamicMontage(a,FName(fly and'Interaction'or'DefaultSlot'),.15,.2,1,1,-1,0)end)end
 local function tstill(e,fly)pcall(function()local acm=prop(e.actor,'CharacterMovement');acm:StopMovementImmediately();if fly then acm:SetMovementMode(5,0)end end)end
 function api.tanimStart(e,p,vt)
  local h=e.hero;local id=p.data and p.data.id or(p.shift and h.trans and h.trans.id)or(h.base and h.id)
  local fly=h.flightActive==true and valid(e.fb);local kind=fly and'Flight'or'ALS';local c=api.tclips(id,kind)
  if e.rushS and api.rush and api.rush.cancel then pcall(api.rush.cancel,e)end
  if e.skills and e.skills.state and e.skills.state~='idle'and api.skills and api.skills.cancel then pcall(api.skills.cancel,e)end
  tstill(e,fly);p.inv0=prop(e.actor,'Invincible');set(e.actor,'Invincible',true);p.fly=fly;tburst(e);voice.event(e,'transform',vt)
  local played=c and tplay(e,c.intro,fly)
  if played then p.at=vt+math.max(.6,math.min(M.TANIM_MAX,tonumber(c.introSeconds)or 1.8));p.rel=c.release;p.relS=c.releaseSeconds
  else p.at=vt;local SP=spPre();if SP and c then SP.want(c.intro,'AnimSequence',true);if c.release then SP.want(c.release,'AnimSequence',true)end end end
  if(M.tanimLogs or 0)<30 then M.tanimLogs=(M.tanimLogs or 0)+1;log(string.format('TRANSFORM_ANIM %s -> %s (%s): %s',tostring(h.skin and h.skin.title),tostring(id),kind,
   played and string.format('intro %s, swap in %.2f s',tostring(c.intro):match('([^/.]+)%.[^/]*$')or'?',p.at-vt)or(c and'clips not ready yet - instant swap (queued for next time)'or'no clip for this form - instant swap')))end
 end
 function api.tanimEnd(e,p,vt)
  if valid(e.actor)then set(e.actor,'Invincible',p.inv0==true)end;tburst(e)
  if p.rel and not p.fly and tplay(e,p.rel,false)then e.busyUntil=vt+math.min(M.TANIM_REL,tonumber(p.relS)or 1)else e.busyUntil=vt+.3 end
 end
 local function managerTick(e,vt)
  local p=e.pendingForm
  if p and(p.anim or(p.anim==nil and(p.shift~=nil or M.tanimOn())))then p.anim=true -- job 1498 RIVAL_TRANSFORM_ANIM
   if not p.started then p.started=true;local ok,err=pcall(api.tanimStart,e,p,vt);if not ok then p.at=vt;log('TRANSFORM_ANIM start '..tostring(err))end
   elseif vt>=p.at then e.pendingForm=nil
    if p.shift~=nil then shift(e,p.shift,vt,true)else applyForm(e,p.data,p.full);log('COMPANION_MANAGER transform -> '..p.data.skin.title)end
    pcall(api.tanimEnd,e,p,vt)end
   return true
  end
  if p then
   if not p.started then p.started=true;p.at=vt+1.8;playClip(e,'A_0000_41_A_STD_g001_FMC1_1IN');voice.event(e,'transform',vt)
    pcall(function()local acm=prop(e.actor,'CharacterMovement');acm:StopMovementImmediately()end)
   elseif vt>=p.at then e.pendingForm=nil;applyForm(e,p.data,p.full);playClip(e,releaseClip(p.data.id:match('^OWN_(.+)$')));e.busyUntil=vt+1.2
    log('COMPANION_MANAGER transform -> '..p.data.skin.title)end
   return true
  end
  if e.spar then
   local hp=realHp(e) -- job 1358 real health
   if hp and hp<=(e.spar.pool or e.spar.normal*4)*.75 then voice.event(e,'down',vt);api.spar(e,false)end
  end
  return(e.busyUntil or 0)>vt
 end
 -- COMPANION_TRAVEL (user 01.11 11:14 'fast travel yapinca yoldaslar gidiyor'): the living friends are remembered every second (form,
 -- costume, power, follow / height, fight form) so the spawner can bring them back next to the player in the new world.
 api.roster={}
 local function rosterOf(e)
  local h=e.hero;local b=h.spawn or{};local id=h.id;local k=1
  if h.costumeSource then for i,c in ipairs(api.costumes(id))do if c.source==h.costumeSource then k=i;break end end end
  return{id=id,hero=id,costume=k,trans=h.trans and h.trans.id or nil,follow=tostring(b.follow or 4),height=tostring(b.height or 0),power=tostring(h.powerPct or 100),
   count='1',interval='5',distance='5',limit='200',title=h.skin and h.skin.title,dr=h.drN,cap=h.drCap} -- job 1355: DR through travel
 end
 -- job 1350 COMPANION_DASH (shared): DB style instant move next to the target when it is farther than the difficulty distance
 -- job 1352 (user 21:03 'uzaktan bos yumruk atiyor'): melee only within M.MELEE_REACH between capsule edges (scale-aware)
 M.MELEE_REACH=300
 local function radius(x)local r=40;pcall(function()local c=prop(x,'CapsuleComponent');local v=c:GetScaledCapsuleRadius();if finite(v)and v>0 then r=v end end);return r end
 function api.edgeGap(e,t)
  local A=e.actor:K2_GetActorLocation();local q=t:K2_GetActorLocation();local dx,dy,dz=q.X-A.X,q.Y-A.Y,q.Z-A.Z
  return math.sqrt(dx*dx+dy*dy+dz*dz)-radius(e.actor)-radius(t),dx,dy,dz
 end
 -- true = in reach (fast melee allowed); far = a native attack montage is stopped (it would swing at the air) and the body chases
 function api.meleeGate(e,t,vt)
  if not valid(t)then return false end
  local g,dx,dy,dz=api.edgeGap(e,t);if g<=M.MELEE_REACH then return true end
  local a=e.actor
  pcall(function()local inst=prop(a,'Mesh'):GetAnimInstance();local m=inst:GetCurrentActiveMontage()
   if valid(m)then local n=m:GetFName():ToString();local c=(not n:find('^AnimMontage'))and Voice.classify(n)
    if c=='attack'or c=='heavy'then inst:Montage_Stop(.1,m);api.farSkips=(api.farSkips or 0)+1
     if api.farSkips<=20 or api.farSkips%50==0 then log(string.format('COMPANION_MELEE skip far=%.1f m %s (%s, %d)',g/100,n,tostring(e.hero.skin and e.hero.skin.title),api.farSkips))end
    end
   end
  end)
  local l=math.sqrt(dx*dx+dy*dy+dz*dz)
  if l>1 then pcall(function()a:AddMovementInput({X=dx/l,Y=dy/l,Z=dz/l},1,false)end);pcall(function()a:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},false)end)end
  return false
 end
 -- job 1361 COMPANION_SKYGUARD (user 23:05 'goku gokyuzune falan gitmeye baslamisti'; log 22:55:06-22:55:19: 'COMPANION_DASH VEGETA -
 -- BLUE 5921 m -> next to RazulRevenge_FullPower_C' seven times in 13 s, the distance never changed): the dash measured the companion
 -- ~5.9 km from a target that was next to the player, teleported it, and 2.5 s later it was ~5.9 km away again - the teleport had no
 -- lasting effect and nothing ever pulled the body back (a fighting friend skips the follow teleport, an enemy past 80 m just idles).
 -- Now: dash targets are read from a sane body location (capsule / actor / mesh, the first one within DASH_MAX of the player and
 -- DASH_DZ of its height), a destination farther than 300 m from the player or more than 150 m above / below it is rejected (log once per
 -- 5 s), the destination height is clamped to the player's band, a dash that left the companion > 200 m from the same target pauses
 -- that target for 10 s and calls it back next to the player, and every tick a companion more than 150 m above the player (or 300 m
 -- away for a friend that is not told to wait / 1 km below) is brought back to the player's height (SKYGUARD log with what moved it).
 M.DASH_MAX,M.DASH_DZ,M.DASH_NOEFFECT,M.DASH_BLOCK,M.REJECT_GAP=30000,15000,20000,10,5
 M.SKY_DZ,M.SKY_FAR,M.SKY_DEEP,M.SKY_GAP,M.SKY_STUCK=15000,30000,100000,1,3
M.SKY_GROUND=1500 -- job 1374: player on the ground, companion falling (not flying): at most 15 m above the player
M.SKY_DEEP2=30000 -- job 1441: 300 m below the player = lost (1 km only for a friend told to wait)
 local function v3(o)if not o then return nil end;local ok,x,y,z=pcall(function()return tonumber(o.X),tonumber(o.Y),tonumber(o.Z)end)
  if ok and finite(x)and finite(y)and finite(z)then return{X=x,Y=y,Z=z}end end
 local function ttl(e)return tostring(e.hero and e.hero.skin and e.hero.skin.title or e.hero and e.hero.id or'?')end
 local rejectAt={}
 local function reject(why,e,extra)
  local now=os.clock();local k=why..'|'..ttl(e);local at=rejectAt[k]
  if at and now-at<M.REJECT_GAP and now>=at then return end;rejectAt[k]=now
  log('COMPANION_DASH reject '..why..' '..ttl(e)..(extra and(' '..extra)or''))
 end
 api.dashReject=reject
 -- p within DASH_MAX (3D) of the player P and within DASH_DZ of its height
 function api.saneSpot(p,P)
  if not p then return false end;if not P then return true end
  local dx,dy,dz=p.X-P.X,p.Y-P.Y,p.Z-P.Z
  return math.abs(dz)<=M.DASH_DZ and dx*dx+dy*dy+dz*dz<=M.DASH_MAX*M.DASH_MAX
 end
 -- world location of a pawn's body: capsule, actor root, mesh - the first sane one; nil + the actor location when none is
 function api.bodyLoc(x,P)
  local cands={}
  pcall(function()local c=prop(x,'CapsuleComponent');if valid(c)then cands[#cands+1]={v3(c:K2_GetComponentLocation()),'capsule'}end end)
  pcall(function()cands[#cands+1]={v3(x:K2_GetActorLocation()),'actor'}end)
  pcall(function()local m=prop(x,'Mesh');if valid(m)then cands[#cands+1]={v3(m:K2_GetComponentLocation()),'mesh'}end end)
  local raw
  for _,c in ipairs(cands)do if c[1]then raw=raw or c[1];if api.saneSpot(c[1],P)then return c[1],c[2]end end end
  return nil,raw
 end
 local function fmtLoc(p,P)if not p then return'?'end;if not P then return string.format('(%.0f,%.0f,%.0f)',p.X,p.Y,p.Z)end
  local dx,dy,dz=p.X-P.X,p.Y-P.Y,p.Z-P.Z;return string.format('%.0f m (dz %.0f m)',math.sqrt(dx*dx+dy*dy+dz*dz)/100,dz/100)end
 api.fmtLoc=fmtLoc
 local function stopBody(a)
  pcall(function()local cm=prop(a,'CharacterMovement');if valid(cm)then pcall(function()cm:StopMovementImmediately()end);cm:SetPropertyValue('Velocity',{X=0,Y=0,Z=0})end end)
 end
 -- what may be moving the body (for the SKYGUARD log)
 local function why(e)
  local a=e.actor;local t={}
  pcall(function()local cm=prop(a,'CharacterMovement');if valid(cm)then t[#t+1]='mode='..tostring(prop(cm,'MovementMode'))end end)
  pcall(function()local v=a:GetVelocity();t[#t+1]=string.format('v=%.0f,%.0f,%.0f',v.X,v.Y,v.Z)end)
  pcall(function()local p=a:GetAttachParentActor();if valid(p)then t[#t+1]='attached='..p:GetFName():ToString()end end)
  pcall(function()local m=prop(a,'Mesh');local A=v3(a:K2_GetActorLocation());local B=valid(m)and v3(m:K2_GetComponentLocation())
   if A and B then t[#t+1]=string.format('mesh-off=%.0f m',math.sqrt((A.X-B.X)^2+(A.Y-B.Y)^2+(A.Z-B.Z)^2)/100)end end)
  t[#t+1]='flight='..tostring(e.fbOn==true)..(e.ownSfc and'/ownSfc'or'');t[#t+1]='rush='..tostring(e.rushS and e.rushS.id or false)
  t[#t+1]='skill='..tostring(e.skills and e.skills.state or'idle');t[#t+1]=e.friend and'friend'or'enemy'
  return table.concat(t,' ')
 end
 -- back next to the player at a sane height (friends: own bearing / follow distance / height setting; enemies: 15 m in front)
 function api.recall(e,vt,reason,force) -- job 1441: force = under the world / bad location (also during a punch flight)
  if not force and M.punchFlight(e.actor)then return false end -- job 1377 PUNCH_TIERS
  local a=e.actor;local P=api.lastP;if not P or not valid(a)then return false end
  local f=math.max(300,math.min(3000,tonumber(e.hero and e.hero.follow)or 400));local b=(api.lastYaw or 0)+((e.slot or 0)%2==0 and 2.4 or-2.4)
  if not e.friend then f=1500;b=api.lastYaw or 0 end
  local up=e.friend and math.max(-M.DASH_DZ,math.min(M.DASH_DZ,tonumber(e.hero and e.hero.height)or 0))or 0
  local to={X=P.X+math.cos(b)*f,Y=P.Y+math.sin(b)*f,Z=P.Z+up+100}
  local A=v3(a:K2_GetActorLocation())
  stopBody(a);pcall(function()a:K2_SetActorLocation(to,false,{},true)end);stopBody(a)
  local B=v3(a:K2_GetActorLocation());local ok=B and(B.X-to.X)^2+(B.Y-to.Y)^2+(B.Z-to.Z)^2<500*500
  e.skyN=(e.skyN or 0)+1;if not e.skyN0 or vt-e.skyN0>10 or vt<e.skyN0 then e.skyN0=vt;e.skyN=1 end
  local now=os.clock()
  if not e.skyLogAt or now-e.skyLogAt>=M.REJECT_GAP or now<e.skyLogAt then e.skyLogAt=now
   log(string.format('COMPANION_SKYGUARD %s %s: was %s -> next to the player%s [%s]',ttl(e),tostring(reason),fmtLoc(A,P),ok and''or(' NOT MOVED (now '..fmtLoc(B,P)..')'),why(e)))
  end
  if e.skyN>=M.SKY_STUCK and not e.skyStuckLogged then e.skyStuckLogged=true
   log('COMPANION_SKYGUARD '..ttl(e)..' pulled back '..e.skyN..'x in 10 s - something keeps moving it away ['..why(e)..']')end
  return ok
 end
 -- every tick: never far above the player (enemy chase in the air included), never lost far below, a friend never 300 m away
 function api.skyGuard(e,vt,P,hold)
  do local okU,u=pcall(api.underWorld,e,vt,P);if okU and u then return true end end -- job 1441 under the world, also during a punch flight
  if M.punchFlight(e.actor)then return false end -- job 1377 PUNCH_TIERS
  local a=e.actor;if not P or not valid(a)then return false end
  if e.skyAt and vt<e.skyAt and vt>=e.skyAt-M.SKY_GAP-1 then return false end
  local A=v3(a:K2_GetActorLocation());if not A then return false end
  local dx,dy,dz=A.X-P.X,A.Y-P.Y,A.Z-P.Z;local d2=dx*dx+dy*dy+dz*dz
  local up=M.SKY_DZ;if e.friend then up=math.max(up,(tonumber(e.hero and e.hero.height)or 0)+5000)end
  -- job 1374 SKYGUARD grounded: player on the ground and the companion falling (mode 3, no flight body) -> at most 15 m above the player
  local grounded=false
  if api.lastPFly==false and not e.fbOn then local mode;pcall(function()mode=prop(prop(a,'CharacterMovement'),'MovementMode')end);grounded=mode==3 end
  if grounded then local h=e.friend and math.max(0,tonumber(e.hero and e.hero.height)or 0)or 0;up=math.min(up,M.SKY_GROUND+h)end
  local reason
  if dz>up then reason=string.format('%.0f m above the player',dz/100)
  elseif dz<-(hold and M.SKY_DEEP or M.SKY_DEEP2)then reason=string.format('%.0f m below the player',-dz/100)
  elseif e.friend and not hold and d2>M.SKY_FAR*M.SKY_FAR then reason=string.format('%.0f m from the player',math.sqrt(d2)/100)end
  if not reason then return false end
  e.skyAt=vt+M.SKY_GAP
  if math.sqrt(dx*dx+dy*dy)<=M.DASH_MAX and dz>up then -- close enough sideways: just down to the allowed height, keep the fight spot
   local to={X=A.X,Y=A.Y,Z=P.Z+(e.friend and math.max(-M.DASH_DZ,math.min(M.DASH_DZ,tonumber(e.hero.height)or 0))or 300)}
   if grounded and dz<=M.SKY_DZ then to.Z=P.Z+100 end -- job 1374: swept down onto the ground (never into a hill)
   stopBody(a);pcall(function()a:K2_SetActorLocation(to,grounded and dz<=M.SKY_DZ,{},true)end);stopBody(a)
   local B=v3(a:K2_GetActorLocation());local ok=B and(math.abs(B.Z-to.Z)<500 or(grounded and B.Z<A.Z-500))
   local now=os.clock()
   if not e.skyLogAt or now-e.skyLogAt>=M.REJECT_GAP or now<e.skyLogAt then e.skyLogAt=now
    log(string.format('COMPANION_SKYGUARD %s %s -> down to the player height%s [%s]',ttl(e),reason,ok and''or(' NOT MOVED (now '..fmtLoc(B,P)..')'),why(e)))end
   return true
  end
  return api.recall(e,vt,reason)
 end
 -- Claude 2026-11-12 job 1441 COMPANION_SAFETY (user test 12.11 'sonra bi anda bazen yok olabiliyor'). Causes found in UE4SS.log /
 --  code: (1) log 17:30:52-17:31:05: a x10 tier-punch knock-back threw the rival through the voxel ground; SKYGUARD is off during a punch
 --  flight and only acted 1 km below the player, so it was gone for 12 s ('1007 m below the player ... mode=3 v=0,0,0'); (2) the spawn
 --  list (goku_debug_spawn_native ops.alive, 1 s prune) gives any companion whose Health reads <= 0 a 12 s lifespan, but a rival is
 --  routinely brought back from 0 in the same moment (DR refund, Goku IKINCI SANS 10 %, senzu, the transform refill) -> the engine
 --  destroyed a living rival 12 s later; enemies also had a hard 900 s lifespan (a long fight ended with the rival gone); (3) a stale
 --  deadAt from such a 0-health moment made the next lethal check skip the 2 s 'down' grace. Safety net, every 0.5 s per living
 --  companion: hidden actor / no visible body (walking body or flight body) for 1 s -> shown again (a flight body that is not visible
 --  is dropped for the walking body), missing body mesh -> dressed again, NaN / inf health -> its form health (<= 3e38), lifespan
 --  re-armed while it lives (friends 0 = forever, enemies near the player 900 s), and an actor destroyed while it was alive and near the
 --  player in a fight is spawned again next to the player (max 2x per companion, 3 per minute, never while auto spawn runs). Log:
 --  COMPANION_SAFETY lines.
 M.SKY_UNDER,M.SKY_UNDER_T=6000,1.0 -- falling more than 60 m below the last ground spot for 1 s = under the world
 M.SAFE_GAP,M.SAFE_INVIS,M.SAFE_NEAR=.5,1.0,16000
 local sN=0;local function slog(s)if sN<200 then sN=sN+1;log(s)end end
 api.slog=slog
 function api.managedAlive(a) -- spawn list prune: a companion this module still runs is alive whatever its health reads right now
  if not valid(a)then return false end
  for _,e in ipairs(companions)do if not e.removed and not e.deadAt and valid(e.actor)and sameAs(e,a)then return true end end -- job 1548 E
  return false
 end
 function api.forget(a) -- a list delete (goku_debug_spawn_native ops.remove) = removed, never spawned again by the safety net
  if not valid(a)then return end
  for _,e in ipairs(companions)do if valid(e.actor)and sameAs(e,a)then e.removed=true end end -- job 1548 E
 end
 -- the under-the-world rule works during a punch flight too (it is what threw it there)
 function api.underWorld(e,vt,P)
  local a=e.actor;local A=v3(a:K2_GetActorLocation());if not A then return false end
  local mode;pcall(function()mode=prop(prop(a,'CharacterMovement'),'MovementMode')end)
  if mode==1 or mode==2 then e.groundZ=A.Z;e.fallAt=nil;return false end
  if mode~=3 or e.fbOn then e.fallAt=nil;return false end
  e.fallAt=e.fallAt or vt;if vt<e.fallAt then e.fallAt=vt end
  local ref=e.groundZ;if P and(not ref or P.Z<ref)and api.lastPFly==false then ref=P.Z end
  if ref and A.Z<ref-M.SKY_UNDER and vt-e.fallAt>=M.SKY_UNDER_T then
   e.fallAt=nil;local ok=api.recall(e,vt,string.format('under the world (%.0f m below its last ground spot, falling %.1f s)',(ref-A.Z)/100,M.SKY_UNDER_T),true)
   if ok then e.groundZ=nil;M.underN=(M.underN or 0)+1 end;return ok
  end
  return false
 end
 local function finiteN(v)return type(v)=='number'and v==v and v>-math.huge and v<math.huge end
 function api.safety(e,a,vt,P)
  if e.safeAt and vt<e.safeAt and vt>=e.safeAt-M.SAFE_GAP-1 then return end;e.safeAt=vt+M.SAFE_GAP
  local t=ttl(e);e.aliveAt=vt
  local A=v3(a:K2_GetActorLocation())
  if A and P then e.lastD=math.sqrt((A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2)end
  if not A and P then slog('COMPANION_SAFETY '..t..' location NaN / unreadable -> next to the player');pcall(api.recall,e,vt,'bad location',true)end
  -- health: NaN / inf (float overflow) -> the form health, never above 3e38
  do local h,mx=tonumber(prop(a,'Health')),tonumber(prop(a,'HealthMax'))
   local want=math.min(FLOAT_MAX,math.max(1,tonumber(e.hero and e.hero.stats and e.hero.stats.health)or 1))
   if(mx and not finiteN(mx))then set(a,'HealthMax',want);slog('COMPANION_SAFETY '..t..' HealthMax '..tostring(mx)..' -> '..string.format('%.4g',want))end
   if(h and not finiteN(h))then set(a,'Health',want);e.lastHp=nil;e.drLast=nil;e.drS=nil;slog('COMPANION_SAFETY '..t..' Health '..tostring(h)..' -> '..string.format('%.4g',want))
   elseif h and h>0 then e.lastHpFrac=(mx and mx>0)and h/mx or 1 end
  end
  -- hidden actor
  if prop(a,'bHidden')==true then pcall(function()a:SetActorHiddenInGame(false)end);slog('COMPANION_SAFETY '..t..' actor was hidden in game -> shown')end
  -- a visible body: the walking mesh or the flight body
  local body=prop(a,'Mesh')
  if valid(body)and not valid(prop(body,'SkeletalMesh'))then local ok,why=pcall(dress,a,e.hero);slog('COMPANION_SAFETY '..t..' body mesh missing -> dressed again'..(ok and''or(' failed: '..tostring(why))))end
  local function shown(c)if not valid(c)then return false end;local ok,v=pcall(function()return c:IsVisible()end);return ok and v==true and prop(c,'bHiddenInGame')~=true end
  local vis=shown(body)or(e.fbOn and shown(e.fb))
  if vis or e.pendingForm then e.invisAt=nil
  else e.invisAt=e.invisAt or vt
   if vt-e.invisAt>=M.SAFE_INVIS then e.invisAt=nil
    local wasFb=e.fbOn==true
    if wasFb then e.fbOn=false;e.hero.flightActive=false;e.fbFailed=true;pcall(function()if valid(e.fb)then e.fb:SetVisibility(false,false)end end)end
    pcall(function()body:SetHiddenInGame(false,false);body:SetVisibility(true,false)end)
    slog('COMPANION_SAFETY '..t..' no visible body for '..M.SAFE_INVIS..' s -> walking body shown'..(wasFb and' (flight body dropped: walking body only)'or''))
   end
  end
  -- lifespan: the spawner's 12 s death lifespan / 900 s enemy limit never removes a living companion near the player
  do local ok,ls=pcall(function()return a:GetLifeSpan()end);ls=ok and tonumber(ls)or nil
   if ls and ls>0 then
    local near=e.lastD and e.lastD<M.SAFE_NEAR
    if e.friend then pcall(function()a:SetLifeSpan(0)end);pcall(function()if valid(e.controller)then e.controller:SetLifeSpan(0)end end);slog(string.format('COMPANION_SAFETY %s friend lifespan %.1f s -> none',t,ls))
    elseif ls<15 or(near and ls<120)then pcall(function()a:SetLifeSpan(900)end);pcall(function()if valid(e.controller)then e.controller:SetLifeSpan(900)end end)
     if ls<15 or not e.lsLogged then e.lsLogged=true;slog(string.format('COMPANION_SAFETY %s lifespan %.1f s left while alive -> 900 s',t,ls))end
    end
   end
  end
 end
 -- an actor destroyed while it was alive and near the player: spawned again next to the player (same hero / form / costume / power)
 function api.respawnLost(e,vt)
  local core=rawget(_G,'GokuDebugCore');if type(core)~='table'or type(core.configure)~='function'then return end
  if not(e.aliveAt and e.lastD and e.lastD<M.SAFE_NEAR)then return end
  if(e.lastHpFrac or 1)<.05 then slog('COMPANION_SAFETY '..ttl(e)..' destroyed at low health - not spawned again');return end
  local n=(e.respawnN or 0)+1;if n>2 then slog('COMPANION_SAFETY '..ttl(e)..' destroyed again - no more respawns');return end
  local now=os.clock();M.respawnLog=M.respawnLog or{};local r={};for _,x in ipairs(M.respawnLog)do if now-x<60 and now>=x then r[#r+1]=x end end;M.respawnLog=r
  if #r>=3 then slog('COMPANION_SAFETY respawn limit (3 / min) reached');return end
  local st=core.state and core.state()or{};if st.automatic then slog('COMPANION_SAFETY '..ttl(e)..' destroyed while auto spawn runs - not spawned again');return end
  local ok,row=pcall(rosterOf,e);if not ok then slog('COMPANION_SAFETY respawn row '..tostring(row));return end
  local team=st.team or'enemy'
  local good,why=pcall(function()core.configure(row);core.setTeam(e.friend and'friend'or'enemy');core.once()end)
  pcall(function()core.setTeam(team)end)
  if good then M.respawnLog[#M.respawnLog+1]=now;M.respawnNext=n;slog(string.format('COMPANION_SAFETY %s was destroyed while alive (%.0f m from the player) -> spawned again next to the player (%d/2)',ttl(e),(e.lastD or 0)/100,n))
  else slog('COMPANION_SAFETY respawn failed '..tostring(why))end
 end
 function api.dashTo(e,t,vt,L)
  if M.punchFlight(e.actor)then return false end -- job 1377 PUNCH_TIERS
  local a=e.actor;if e.dashAt and vt<e.dashAt and vt>=e.dashAt-10 then return false end
  local P=api.lastP;local tn=t:GetFName():ToString()
  local bl=e.dashBlock and e.dashBlock[tn];if bl and vt<bl and vt>=bl-M.DASH_BLOCK-1 then return false end
  local q,src=api.bodyLoc(t,P)
  if not q then e.dashAt=vt+(L.dashEvery or 2.5);reject('target-far',e,tn..' at '..fmtLoc(src,P)..' (no sane capsule / actor / mesh location)');return false end
  local A0=v3(a:K2_GetActorLocation());if not A0 then return false end
  local dx,dy,dz=A0.X-q.X,A0.Y-q.Y,A0.Z-q.Z;local d=math.sqrt(dx*dx+dy*dy+dz*dz)
  local last=e.dashLast;e.dashLast=nil
  if last and last.t==tn and vt>=last.vt and vt-last.vt<=(L.dashEvery or 2.5)*2+1 and d>M.DASH_NOEFFECT then -- the last dash did not stick
   e.dashBlock=e.dashBlock or{};e.dashBlock[tn]=vt+M.DASH_BLOCK
   reject('no-effect',e,string.format('%s still %.0f m away after the dash (companion %s), target paused %d s',tn,d/100,fmtLoc(A0,P),M.DASH_BLOCK))
   if P and not api.saneSpot(A0,P)then api.recall(e,vt,'dash had no effect')end
   return false
  end
  if d<=(L.dashD or 1800)then return false end
  e.dashAt=vt+(L.dashEvery or 2.5)
  local k=(radius(a)+radius(t)+150)/math.max(1,d);local np={X=q.X+dx*k,Y=q.Y+dy*k,Z=q.Z+math.max(0,dz*k)+40} -- job 1352: lands in melee reach
  if P then np.Z=math.max(P.Z-M.DASH_DZ,math.min(P.Z+M.DASH_DZ,np.Z))
   if not api.saneSpot(np,P)then reject('dest-far',e,'-> '..fmtLoc(np,P)..' next to '..tn);return false end
  end
  pcall(function()a:K2_SetActorLocation(np,false,{},true)end)
  pcall(function()a:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(-dy,-dx)),Roll=0},true)end)
  local B=v3(a:K2_GetActorLocation());local stuck=not B or(B.X-np.X)^2+(B.Y-np.Y)^2+(B.Z-np.Z)^2>1000*1000
  e.dashLast={t=tn,vt=vt}
  if(api.dashLogs or 0)<10 or stuck then api.dashLogs=(api.dashLogs or 0)+1;log(string.format('COMPANION_DASH %s %.0f m -> next to %s (%s, player %s)%s',ttl(e),d/100,tn,tostring(src),fmtLoc(np,P),stuck and(' TELEPORT IGNORED, now '..fmtLoc(B,P))or''))end
  return true
 end
 -- job 1350 COMPANION_ENEMYAI (user: 'yapay zekalari savasta cok zayif'): an enemy DB character (also the sparring partner) fights
 -- with the friend brain against the player: native AI kept on the player, dash-in, our beams + rush, fast melee; below 60 % health
 -- (no fight form chosen) its next unlocked family form once; one senzu at 25 % (back to 60 %). Returns true while a skill runs.
 local senzuSound
 local function senzuFx(e,vt)
  pcall(function()
   if not valid(senzuSound)then local okR,R=pcall(require,'goku_fun_reward')
    for _,p in ipairs(okR and type(R)=='table'and R or{})do local ok,s=pcall(asset,p,'SoundWave');if ok and valid(s)then senzuSound=s;break end end end
   if valid(senzuSound)then gsv:SpawnSoundAttached(senzuSound,prop(e.actor,'RootComponent'),FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,1.4,1,0,nil,nil,true)end
  end)
  pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(tostring(e.hero.skin and e.hero.skin.title or'Dusman')..' SENZU YEDI!|0.40,1.00,0.30|3\n');f:close()end end)
  voice.event(e,'transform',vt)
 end
 -- job 1365 ENEMY_AGGRO: melee driver for enemies / the sparring partner - within the 3 m reach (job 1352 gate) and with no montage
 --  on the body (attack, hit reaction, dodge, transform), the native melee picker (Dajir MeleeCharacter -> Attack montage, native
 --  damage and native block handling) starts after L.meleeGap idle; 'COMPANION_AGGRO' every 30 s counts forced / native combos.
 function api.meleeDrive(e,vt,near,L)
  local d=e.drive;if not d then d={n=0,nat=0,at=vt};e.drive=d end
  if vt-d.at>=30 or vt<d.at then
   if d.n+d.nat>0 then log(string.format('COMPANION_AGGRO %s: %d forced + %d native combos in %.0f s (gap %.2f s, dash from %.1f m every %.2f s, x%s)',ttl(e),d.n,d.nat,vt-d.at,tonumber(L.meleeGap)or -1,(tonumber(L.dashD)or 0)/100,tonumber(L.dashEvery)or 0,tostring(L.aggro)))end
   d.n,d.nat,d.at=0,0,vt
  end
  if not near or not tonumber(L.meleeGap)then d.idle=nil;d.busy=false;return end
  local a=e.actor;local inst;pcall(function()inst=prop(a,'Mesh'):GetAnimInstance()end);if not valid(inst)then return end
  local playing=false;pcall(function()playing=inst:IsAnyMontagePlaying()==true end)
  if playing then if not d.busy then d.busy=true;if not(d.forcedAt and vt-d.forcedAt<.5 and vt>=d.forcedAt)then d.nat=d.nat+1 end end;d.idle=nil;return end
  d.busy=false;d.idle=d.idle or vt
  if vt-d.idle<L.meleeGap and vt>=d.idle then return end
  if prop(a,'dead?')==true then return end
  set(a,'Cooldown?',false);d.idle=nil;d.forcedAt=vt
  local ok,why=pcall(function()a:MeleeCharacter()end)
  if ok then d.n=d.n+1 elseif not d.err then d.err=true;log('COMPANION_AGGRO MeleeCharacter failed '..tostring(why))end
 end
 function api.enemyTick(e,vt,pawn,owner,managing)
  local a=e.actor;local L=lvl()
  if okDiff and Diff.enemy then local ok,X=pcall(Diff.enemy,L);if ok and type(X)=='table'then L=X end end -- job 1365 ENEMY_AGGRO x5
  -- job 1414b COMPANION_AI: melee hit fix + parity samples (both AI modes); with RAKIP AI: AKILLI the plan of this tick (guard / vanish /
  --  ki charge hold, dash / rush / beam / melee gates, melee speed, string pacing, L override); nil = the AI before job 1414b
  local AIp=nil;local t0a=os.clock();if okAI and type(AI)=='table'then local ok,r=pcall(AI.enemyTick,e,vt,pawn,owner,managing,api,M,L,log);api.pt('  of which the AI',t0a);if ok then AIp=r elseif tostring(r)~=api.aiErr then api.aiErr=tostring(r);log('COMPANION_AI '..api.aiErr)end end
  if AIp and type(AIp.L)=='table'then L=AIp.L end
  local php=tonumber(prop(owner,'HealthPlayer'));local P=pawn:K2_GetActorLocation();local A=a:K2_GetActorLocation()
  local dx,dy,dz=P.X-A.X,P.Y-A.Y,P.Z-A.Z
  local busy=not(php and php<=0)and dx*dx+dy*dy+dz*dz<M.ENEMY_LEASH*M.ENEMY_LEASH
  if not e.aiLogged then e.aiLogged=true;log(string.format('COMPANION_ENEMYAI start %s dist=%.0f m busy=%s',tostring(e.hero.skin and e.hero.skin.title),math.sqrt(dx*dx+dy*dy+dz*dz)/100,tostring(busy)))end -- job 1357
  if busy and not e.aggroLogged then e.aggroLogged=true;log('COMPANION_ENEMYAI aggro '..tostring(e.hero.skin and e.hero.skin.title)..' -> player')end
  if busy and(not e.aggroAt or vt>=e.aggroAt or vt<e.aggroAt-10)then e.aggroAt=vt+2
   if not valid(ai)then ai=StaticFindObject('/Script/AIModule.Default__AIBlueprintHelperLibrary')end
   local bb=valid(e.controller)and valid(ai)and ai:GetBlackboard(e.controller)
   if valid(bb)then pcall(function()bb:SetValueAsBool(FName('CanSeePlayer'),true);bb:SetValueAsBool(FName('Agro'),true);bb:SetValueAsObject(FName('AIReference'),pawn)end)end
  end
  local skilling=false
  if busy and not managing and not e.rushS and not(e.skills and e.skills.state and e.skills.state~='idle')and not(AIp and AIp.noDash)then api.dashTo(e,pawn,vt,L)end -- job 1414b AI gate
  if not managing then
   -- job 1374 ENEMY_RUSH: 'RAKIP RUSH: KAPALI' -> no enemy / sparring rush (a running one ends now, movement restored), melee fills the time
   local rushOff=false;if okDiff and Diff.enemyRush then local ok,on=pcall(Diff.enemyRush);rushOff=ok and on==false end
   if rushOff and api.rush and e.rushS then pcall(api.rush.cancel,e);log('COMPANION_ENEMYAI rush off - '..ttl(e)..' rush cancelled')end
   if api.rush and not rushOff and not(AIp and AIp.noRush and not e.rushS)then local ok,r=pcall(api.rush.tick,e,vt,pawn,busy,api.skills);skilling=ok and r==true;if not ok and tostring(r)~=api.rushErr then api.rushErr=tostring(r);log('COMPANION_RUSH '..api.rushErr)end end
   -- job 1365 ENEMY_BEAM: 'RAKIP ISIN: KAPALI' -> no enemy beam (a running one stops now), melee fills the time
   local beamOff=false;if okDiff and Diff.enemyBeam then local ok,on=pcall(Diff.enemyBeam);beamOff=ok and on==false end
   if beamOff and api.skills and e.skills and e.skills.state and e.skills.state~='idle'then
    pcall(api.skills.cancel,e);pcall(function()prop(a,'Mesh'):GetAnimInstance():Montage_Stop(.15,nil)end);log('COMPANION_ENEMYAI beam off - '..ttl(e)..' beam cancelled')
   end
   if not skilling and api.skills and not beamOff and not(AIp and AIp.noBeam and not(e.skills and e.skills.state and e.skills.state~='idle'))then local ok,r=pcall(api.skills.tick,e,vt,pawn,busy,voice);skilling=ok and r==true end -- job 1414b AI gate
  end
  local near=busy and not skilling and not managing and not e.rushS and not(AIp and AIp.noMelee)and api.meleeGate(e,pawn,vt) -- job 1352: fast melee only in reach
  if not e.firstAttack and busy and(skilling or near)then e.firstAttack=true -- job 1357
   log('COMPANION_ENEMYAI first attack '..tostring(e.hero.skin and e.hero.skin.title)..': '..(e.rushS and'rush'or skilling and('beam '..tostring(e.skills and e.skills.kind))or'melee (in reach)'))end
  local want=near and((AIp and AIp.dil)or L.melee or M.MELEE_RATE)*(tonumber(e.cpRate)or 1)or 1 -- job 1408b hero passive melee speed (job 1414b: AKILLI melee speed)
  if e.dilation~=want then e.dilation=want;pcall(function()a:SetPropertyValue('CustomTimeDilation',want)end)end
  if want>1 and prop(a,'Cooldown?')==true then set(a,'Cooldown?',false)end
  do local ok,r=pcall(api.meleeDrive,e,vt,near,L);if not ok and tostring(r)~=api.driveErr then api.driveErr=tostring(r);log('COMPANION_AGGRO '..api.driveErr)end end -- job 1365
  if e.spar then return skilling end
  local hp=tonumber(prop(a,'Health'));local max=tonumber(prop(a,'HealthMax'))or(e.hero.stats and e.hero.stats.health)
  if not hp or not max or max<=0 or hp<=0 then return skilling end
  if not e.hero.trans and not e.autoFormDone and not e.pendingForm and hp<max*M.FORM_AT then
   e.autoFormDone=true;local id=api.nextForm(e)
   if id then local ok,why=api.transform(e,id,vt);log('COMPANION_ENEMYAI form '..tostring(e.hero.skin and e.hero.skin.title)..' -> '..tostring(id)..(ok and''or(' failed '..tostring(why))))end
  end
  if not e.senzuUsed and hp<max*M.SENZU_AT and prop(a,'dead?')~=true then -- job 1441: no senzu on a dead body
   e.senzuUsed=true;local to=max*M.SENZU_TO;set(a,'Health',to);if max<9e18 then set(a,'Health64',math.floor(to))end;e.lastHp=to;e.drLast=nil -- job 1355
   senzuFx(e,vt);log(string.format('COMPANION_ENEMYAI senzu %s %.3g -> %.3g',tostring(e.hero.skin and e.hero.skin.title),hp,to))
  end
  return skilling
 end
 -- Claude 2026-11-14 job 1490 COMPANION_PERF: section timers, one line per 60 s (PERF shows goku_debug_spawn_native = this tick)
 api.prof={};function api.pt(k,t0)api.prof[k]=(api.prof[k]or 0)+(os.clock()-t0)end
 -- Claude 2026-11-20 job 1750 COMPANION_AURA (user 20.11 'numpad 3 teki herolarinda auralari olucak ...'): GokuVisualPreview draws the player's
 --  Sparking Zero aura (goku_dbsz_aura: same AURA tab settings, follows F4) on every Numpad 3 hero; this side only publishes who / where, at
 --  most every 0.1 s and only on a change (2 s heartbeat): Mods/GokuMod/companion_aura_live.txt, one line per living companion of this world:
 --  actor \t visible body (flight body while flying) \t form \t c = ki charge (AI state, no engine read) \t transform target \t pelvis offset \t
 --  distance to the player (cm) \t friend | enemy | spar. Names are read once per companion; one location read per companion per write.
 M.AURA_LIVE='Mods/GokuMod/companion_aura_live.txt'
 local auraAt,auraTxt,auraBeat=-1e9,nil,-1e9
 local function auraForm(id)return type(id)=='string'and(id:match('^OWN_(.+)$')or id)or'-'end
 function api.auraLive(w)
  local now=os.clock();if now-auraAt<.1 and now>=auraAt then return end;auraAt=now -- 10 Hz check, a write only on a change (distance in 10 m steps) or the 2 s heartbeat
  local rows={}
  if w then for _,e in ipairs(companions)do
   if not e.removed and not e.deadAt and e.world==w and alive(e)then pcall(function()
    local a,h=e.actor,e.hero
    if not e.auraName then e.auraName=a:GetFullName()end
    if not e.auraMesh then local m=prop(a,'Mesh');if valid(m)then e.auraMesh=m:GetFullName()end end
    local body=(h.flightActive==true and h.fbName and valid(e.fb))and h.fbName or e.auraMesh;if not body then return end
    local cur=(h.form=='trans'and h.trans and h.trans.id)or h.id
    local p=e.pendingForm;local to='-'
    if p and p.started then to=auraForm((p.data and p.data.id)or(p.shift==true and h.trans and h.trans.id)or(p.shift==false and h.id)or nil)end
    local s=e.ai;local ch=(s and(s.charging or(s.alt and s.alt.power)))and'c'or'-'
    local d=-1;local P=api.lastP;if P then local A=a:K2_GetActorLocation();d=math.sqrt((A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2)end
    rows[#rows+1]=string.format('%s\t%s\t%s\t%s\t%s\t%d\t%d\t%s',e.auraName,body,auraForm(cur),ch,to,math.floor(tonumber(h.offsetZ)or 0),(d<0 and -1 or math.floor(d/1000)*1000),e.spar and'spar'or e.friend and'friend'or'enemy')
   end)end end
  end
  local body=table.concat(rows,'\n')
  if body==auraTxt and(body==''or(now-auraBeat<2 and now>=auraBeat))then return end
  auraTxt=body;auraBeat=now
  pcall(function()local f=io.open(M.AURA_LIVE,'w');if f then f:write('stamp\t'..os.time()..'\n'..body..(body~=''and'\n'or''));f:close()end end)
 end
 -- Claude 2026-11-21 job 2110 COMPANION_WOUNDS (user 21.11 'Ayni vucut yaralari ayarlari N+3'tekilerde de bulunacak'): GokuVisualPreview
 --  goku_companion_wounds puts the YARALAR body wounds (same setting; SAVASCI by each hero's OWN HP) on every Numpad 3 hero; this side only
 --  publishes who / which bodies / how hurt, at most every 0.1 s and only on a change (HP in 1 % steps, distance in 10 m steps; 2 s heartbeat):
 --  Mods/GokuMod/companion_wounds_live.txt, one line per living companion of this world: actor \t ground body \t flight body|- \t HP ratio
 --  0.00-1.00 (-1 unknown) \t distance to the player (cm) \t form. HP = native Health / HealthMax (DR / virtual stats scale both alike, so the
 --  ratio is the real one). Dead / removed heroes leave the list (their wounds are taken off). Names are read once per companion.
 M.WOUND_LIVE='Mods/GokuMod/companion_wounds_live.txt'
 do local woundAt,woundTxt,woundBeat=-1e9,nil,-1e9 -- (own block: no new local in the enclosing function)
 function api.woundLive(w)
  local now=os.clock();if now-woundAt<.1 and now>=woundAt then return end;woundAt=now
  local rows={}
  if w then for _,e in ipairs(companions)do
   if not e.removed and not e.deadAt and e.world==w and alive(e)then pcall(function()
    local a,h=e.actor,e.hero
    if not e.auraName then e.auraName=a:GetFullName()end
    if not e.auraMesh then local m=prop(a,'Mesh');if valid(m)then e.auraMesh=m:GetFullName()end end
    if not e.auraMesh then return end
    local hp=tonumber(prop(a,'Health'));local mx=tonumber(prop(a,'HealthMax'));local r=-1
    if finite(hp)and finite(mx)and mx>0 then r=math.floor(math.max(0,math.min(1,hp/mx))*100+.5)/100 end
    local fb=(h.fbName and valid(e.fb))and h.fbName or'-'
    local d=-1;local P=api.lastP;if P then local A=a:K2_GetActorLocation();d=math.sqrt((A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2)end
    local cur=(h.form=='trans'and h.trans and h.trans.id)or h.id
    rows[#rows+1]=string.format('%s\t%s\t%s\t%.2f\t%d\t%s',e.auraName,e.auraMesh,fb,r,(d<0 and -1 or math.floor(d/1000)*1000),tostring(cur or'-'))
   end)end end
  end
  local body=table.concat(rows,'\n')
  if body==woundTxt and(body==''or(now-woundBeat<2 and now>=woundBeat))then return end
  woundTxt=body;woundBeat=now
  pcall(function()local f=io.open(M.WOUND_LIVE,'w');if f then f:write('stamp\t'..os.time()..'\n'..body..(body~=''and'\n'or''));f:close()end end)
 end
 end
 function api.tick()
  pcall(api.vLive) -- job 1491 VIRTUAL_STATS bridge
  if #companions==0 then api.roster={};pcall(api.auraLive,nil);pcall(api.woundLive,nil);return end -- job 1750: an empty roster once (job 2110: wounds roster too)
  do local now=os.clock();if not api.profAt then api.profAt=now end
   if now-api.profAt>=60 or now<api.profAt then api.profAt=now;local r={};for k,v in pairs(api.prof)do r[#r+1]={k,v}end;table.sort(r,function(a,b)return a[2]>b[2]end)
    local s={};for _,x in ipairs(r)do s[#s+1]=string.format('%s %.0f ms',x[1],x[2]*1000)end;if #s>0 and(api.profN or 0)<60 then api.profN=(api.profN or 0)+1;log('COMPANION_PERF 60 s ('..#companions..' companions): '..table.concat(s,', '))end;api.prof={} end end
  local pc=helpers.GetPlayerController();if not valid(pc)then return end
  local pawn=pc:K2_GetPawn();if not valid(pawn)then return end
  local w=pc:GetWorld():GetFullName();tickN=tickN+1;api.inTick=true -- job 1548 B
  pcall(api.auraLive,w) -- job 1750 COMPANION_AURA roster for GokuVisualPreview
  pcall(api.woundLive,w) -- job 2110 COMPANION_WOUNDS roster for GokuVisualPreview
  local t0h=os.clock() -- job 1548 COMPANION_PERF: sections that were not timed
  if tickN%10==1 then local r={};for _,e in ipairs(companions)do if(e.friend or e.spar)and not e.removed and e.world==w and alive(e)then local ok,x=pcall(rosterOf,e);if ok then r[#r+1]=x end end end;api.roster=r end
  api.lastPawn=pawn;local P=pawn:K2_GetActorLocation();local yaw=math.rad(tonumber(pawn:K2_GetActorRotation().Yaw)or 0)
  api.lastP={X=P.X,Y=P.Y,Z=P.Z};api.lastYaw=yaw -- job 1361 COMPANION_SKYGUARD reference (the player)
  if os.clock()>=(api.heroViewAt or 0)or os.clock()<(api.heroViewAt or 0)-1 then api.heroViewAt=os.clock()+.5;local V={} -- job 1398 hero passives: companions around the player
   for _,e in ipairs(companions)do if not e.removed and valid(e.actor)then pcall(function()local A=e.actor:K2_GetActorLocation();local h=tonumber(prop(e.actor,'Health'));if okDR and h then h=DR.real(e,h)end
    V[#V+1]={friend=(e.friend and not e.spar)and true or false,title=tostring(e.hero and e.hero.skin and e.hero.skin.title or''),form=okDR and DR.formName(e)or nil,d=math.sqrt((A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2),hp=h,dead=e.deadAt~=nil,actor=e.actor}end)end end
   _G.GokuCompanionView=V end
  api.pt('roster / hero view',t0h)
  local cm=prop(pawn,'CharacterMovement');local playerFlying=(valid(cm)and prop(cm,'MovementMode')==5)or pawn:GetClass():GetFName():ToString()=='BP_Player_C'
  api.lastPFly=playerFlying -- job 1374 SKYGUARD grounded rule
  local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end;api.lastOwner=owner -- job 1548 E (virtual poll estimate)
  local locked=prop(owner,'LockONActor');if not valid(locked)then locked=prop(pawn,'LockONActor')end
  do local php=tonumber(prop(owner,'HealthPlayer'));if php and php<=0 then api.playerDownAt=os.clock()end end -- job 1359 removal reason
  local keep={};local friends=0;local takenD={}
  local okT,vt=pcall(function()return gsv:GetTimeSeconds(pc)end);vt=okT and tonumber(vt)or nil -- job 1548 #10: no os.time() fallback (another time base)
  if not vt then vt=api.lastVt;if not vt then api.inTick=false;return end end;api.lastVt=vt
  if api.duo and api.duoWorld~=w then api.duoWorld=w;pcall(api.duo.reset)end
  local t0x=os.clock()
  if api.duo then local ok,err=pcall(api.duo.tick,companions,pc,pawn,locked,vt,w,api.skills,api.rush);if not ok and tostring(err)~=api.duoErr then api.duoErr=tostring(err);log('COMPANION_DUO '..api.duoErr)end end -- job 801
  -- COMPANION_AUTOTARGET (user 01.11 14:12): friends no longer wait for the player's lock-on. Every 3 s (only while friends exist) the
  -- native fighters around are scanned; one that is after the player or a friend (its SeenActorAI / AttackerReferenceAI) or one of our
  -- own enemy companions counts as a threat. Without a lock-on each friend takes the threat nearest to the player (keeps its current
  -- one while it lives and stays in range). The locked target still wins.
  -- COMPANION_AUTOTARGET2 (crash 01.11 14:22:31, 4 s after a map change): the threat list kept actors of the old world and the first
  -- friend tick in the new world touched them. The list now belongs to one world (dropped at once on a change), is only filled 8 s
  -- after the world appeared, and only keeps actors of the current world.
  api.pt('duo',t0x);t0x=os.clock()
  if api.threatWorld~=w then api.threatWorld=w;api.threats={};api.threatAt=vt+8
   for _,e in ipairs(companions)do if e.world~=w then e.target=nil end end
  end
  do
   local anyFriend=false;for _,e in ipairs(companions)do if e.friend and not e.removed and e.world==w then anyFriend=true;break end end
   if anyFriend and(not api.threatAt or vt>=api.threatAt or vt<api.threatAt-20)then
    api.threatAt=vt+3
    local ours,mine={},{};ours[pawn:GetFullName()]=true;if valid(owner)then ours[owner:GetFullName()]=true end
    for _,e in ipairs(companions)do if valid(e.actor)then local n=e.actor:GetFullName();if e.friend then ours[n]=true end;mine[n]=e end end
    local list={}
    local ok,err=pcall(function()
     for _,t in ipairs(FindAllOf('Dajir_Character_C')or{})do
      if valid(t)then local n=t:GetFullName();local own=mine[n]
       local okW,tw=pcall(function()return t:GetWorld():GetFullName()end);if not okW or tw~=w then own=false end
       if own==false then
       elseif own then if not own.friend and not own.spar and not own.removed and alive(own)then list[#list+1]=t end
       elseif not ours[n]and prop(t,'RealmAlly')~=true and targetAlive(t)then
        local s1=prop(t,'SeenActorAI');local s2=prop(t,'AttackerReferenceAI')
        if(valid(s1)and ours[s1:GetFullName()])or(valid(s2)and ours[s2:GetFullName()])then list[#list+1]=t end
       end
      end
     end
    end)
    if not ok then log('COMPANION_AUTOTARGET scan '..tostring(err))end
    if(#list>0)~=((api.threats and #api.threats or 0)>0)then log('COMPANION_AUTOTARGET threats '..#list)end
    api.threats=list
   elseif api.threats and #api.threats>0 then local k={};for _,t in ipairs(api.threats)do if valid(t)and not destroying(t)then k[#k+1]=t end end;api.threats=k -- job 1548 #5: a destroyed threat leaves at once
   end
  end
  api.pt('threat scan',t0x);t0x=os.clock()
  -- COMPANION_NOMIMIC (user 01.11 12:14 'hala ben skill animasyonuna girdigimde beni taklit ediyor'): the player's own anim blueprints
  -- (ALS ground / ABP_Player flight) that the companions borrow read the PLAYER's skill flags, so they copied ki blasts, beams, power
  -- up and guard. While any of those flags is on for the player (and 0.6 s after), the ground body runs its own native animation and
  -- the flight body holds its pose instead.
  if vt>=(api.mimicScanAt or 0)or vt<(api.mimicScanAt or 0)-5 then api.mimicScanAt=vt+.1 -- job 1490 PERF: the player's skill-flag scan at 10 Hz (was every 33 ms)
   local on=false
   for _,who in ipairs({pawn,owner})do
    local m=valid(who)and prop(who,'Mesh');local inst=valid(m)and m:GetAnimInstance()
    if valid(inst)then for _,k in ipairs(M.SKILL_FLAGS)do if prop(inst,k)==true then on=k;break end end end
    -- COMPANION_NOMIMIC2: any montage on the player (skills, charge, emotes) also holds the borrowed flight pose
    if not on and valid(inst)then pcall(function()local mm=inst:GetCurrentActiveMontage();if mm and mm:IsValid()then on='montage '..mm:GetFName():ToString()end end)end
    if on then break end
   end
   if on then api.mimicUntil=vt+.6 end
   local was=api.playerSkilling;api.playerSkilling=(api.mimicUntil or 0)>vt
   if was~=api.playerSkilling and(api.mimicLogs or 0)<20 then api.mimicLogs=(api.mimicLogs or 0)+1;log('COMPANION_NOMIMIC '..(api.playerSkilling and('on '..tostring(on))or'off'))end
  end
  api.pt('mimic scan',t0x)
  for _,e in ipairs(companions)do
   e.bornAt=e.bornAt or os.clock() -- job 1359 age for the removal line
   if okDR and DR.vPoll and e.world==w and not e.removed and valid(e.actor)then -- Claude 2026-11-14 job 1500 VIRTUAL_POLL: native hits / k (before the death check)
    local t0v=os.clock()
    if not e.vEst then e.vEst=function()local AI=package.loaded['goku_companion_ai'];local st=e.hero and e.hero.stats or{};local G=type(st.G)=='table'and tonumber(st.G.factor)or 1 -- job 1548 E: one function per companion (was a new closure every tick)
     local fp=tonumber(prop(api.lastOwner,'TransformMultipler'))or 1;return((AI and AI.calK and AI.calK())or 1)*math.max(1,fp)*(tonumber(st.rawDmg)or 0)*G end end
    pcall(DR.vPoll,e,e.actor,log,e.vEst);api.pt('virtual poll',t0v)end
   if e.world==w and not alive(e)and valid(e.actor)then -- COMPANION_VOICE last line on death
    if not e.deadAt then e.deadAt=vt;voice.event(e,'down',vt);if e.friend and not e.spar then pcall(function()local P0=api.lastP;local A0=e.actor:K2_GetActorLocation();if not P0 or(A0.X-P0.X)^2+(A0.Y-P0.Y)^2+(A0.Z-P0.Z)^2<=4000*4000 then _G.GokuFriendDownAt=os.clock()end end)end -- job 1397 Gohan GIZLI POTANSIYEL: a friend within 40 m went down
     -- job 1359: the tick samples living companions only, a one-shot never reached DR.tick -> log the lethal hit here
     if okDR and not e.removed then local ok,r=pcall(DR.final,e,e.actor,log);if not ok then log('COMPANION_DR final '..tostring(r))end end
    end
    if vt-e.deadAt<2 then keep[#keep+1]=e else gone(e,'dead')end
   elseif e.world==w and alive(e)then
    keep[#keep+1]=e;local a=e.actor
    if e.deadAt then e.deadAt=nil;api.slog('COMPANION_SAFETY '..ttl(e)..' alive again after a 0-health moment (down state cleared)')end -- job 1441
    -- COMPANION_LOD: near = every 33 ms tick, far = every 3rd tick (100 ms); near bodies also skip the native animation throttling
    local near=true;pcall(function()local A0=a:K2_GetActorLocation();near=(A0.X-P.X)^2+(A0.Y-P.Y)^2+(A0.Z-P.Z)^2<M.NEAR*M.NEAR end)
    if e.lodNear~=near then e.lodNear=near
     pcall(function()local body=prop(a,'Mesh');if not valid(body)then return end
      if e.vbto0==nil then e.vbto0=prop(body,'VisibilityBasedAnimTickOption')or 1;e.uro0=prop(body,'bEnableUpdateRateOptimizations')end
      set(body,'VisibilityBasedAnimTickOption',near and 0 or e.vbto0);if e.uro0~=nil then set(body,'bEnableUpdateRateOptimizations',(not near)and e.uro0)end
     end)
    end
    if not near and(tickN+(e.slot or 0))%3~=0 then goto lodskip end
    local t0p=os.clock() -- job 1490 COMPANION_PERF
    if okDR then local ok,r=pcall(DR.tick,e,a,log);if not ok and tostring(r)~=api.drErr then api.drErr=tostring(r);log('COMPANION_DR '..api.drErr)end end -- job 1355: refund before anything reads the health
    api.pt('damage reduction',t0p);t0p=os.clock()
    if okCP then local ok,r=pcall(CP.tick,e,a,api,companions,vt,pawn,owner,log);if not ok and tostring(r)~=api.cpErr then api.cpErr=tostring(r);log('COMPANION_PASSIVE '..api.cpErr)end end -- job 1408b own hero passives (after the DR sample)
    local managing=false;do local ok,r=pcall(managerTick,e,vt);managing=ok and r==true end -- COMPANION_MANAGER
    -- COMPANION_VOICE triggers like the player voice: montage shouts, health loss grunts, a laugh when the target falls
    do
     local body=prop(a,'Mesh');local key,name
     if valid(body)and not e.mirror then pcall(function()local inst=body:GetAnimInstance();local m=inst and inst:GetCurrentActiveMontage()
      if valid(m)then name=m:GetFName():ToString();if api.skills and not name:find('^AnimMontage')then api.skills.learnSlot(m)end;local sec='';pcall(function()sec=inst:Montage_GetCurrentSection(m):ToString()end);key=name..'|'..sec end end)end
     if key~=e.montageKey then e.montageKey=key;if name then voice.event(e,Voice.classify(name),vt)end end
     local hp=tonumber(prop(a,'Health'));local max=tonumber(prop(a,'HealthMax'))or e.hero.stats.health
     if hp and e.lastHp and hp<e.lastHp-math.max(1,max*.005)then voice.event(e,(e.lastHp-hp)>max*.15 and'hurtHeavy'or'hurt',vt)end
     -- COMPANION_IMMORTAL (user 01:35 'olumsuz olsunlar'): friends never die (native Invincible + health refill after the grunt check)
     if e.friend then set(a,'Invincible',not api.friendlyFire);set(a,'DisableLockOn?',not api.friendlyFire);set(a,'dead?',false);if hp and hp<max then set(a,'Health',max);if max<9e18 then set(a,'Health64',math.floor(max))end;hp=max end end
     if not e.friend and e.hero.trans and hp and hp<max*.7 then shift(e,true,vt)end
     e.lastHp=hp
     local tg=prop(a,'SeenActorAI')
     if e.voiceTarget and not targetAlive(e.voiceTarget)then voice.event(e,'laugh',vt);e.voiceTarget=nil end
     if targetAlive(tg)then e.voiceTarget=tg end
    end
    if not e.dressAt then e.dressAt=vt+3 elseif vt>=e.dressAt or vt<e.dressAt-10 then e.dressAt=vt+3;pcall(dress,a,e.hero);pcall(M.meleeOnly,a)end -- natives re-show weapons / auras on phase changes (job 1548 D: every 3 s, was every 30 ticks)
    do local ok,r=pcall(api.skyGuard,e,vt,api.lastP,M.COMMAND=='wait');if not ok and tostring(r)~=api.skyErr then api.skyErr=tostring(r);log('COMPANION_SKYGUARD '..api.skyErr)end end -- job 1361
    do local ok,r=pcall(api.safety,e,a,vt,api.lastP);if not ok and tostring(r)~=api.safeErr then api.safeErr=tostring(r);log('COMPANION_SAFETY '..api.safeErr)end end -- job 1441
    api.pt('passives / manager / voice / safety',t0p);t0p=os.clock()
    if not e.friend then local ok,r=pcall(api.enemyTick,e,vt,pawn,owner,managing);api.pt('enemy tick (incl. AI)',t0p);t0p=os.clock();if not ok and tostring(r)~=api.enemyErr then api.enemyErr=tostring(r);log('COMPANION_ENEMYAI '..api.enemyErr)end end -- job 1350
    if e.friend then local t0f=os.clock() -- job 1548 COMPANION_PERF
     friends=friends+1
     local cmd=M.COMMAND;local hold=cmd=='wait' -- job 763
     local lockedEnemy=targetAlive(locked)and not(prop(locked,'RealmAlly')==true)and not sameAs(e,locked) -- job 1548 E: by address
     local aiFocus=nil -- job 1422b: RAKIP AI AKILLI - friends focus the player's current target (the rival it hits / the threat in front)
     if not lockedEnemy and okAI and type(AI)=='table'and AI.allyFocus then local ok,r=pcall(AI.allyFocus,e,vt,pawn,owner,api);if ok and targetAlive(r)and not sameAs(e,r)and prop(r,'RealmAlly')~=true then aiFocus=r end end
     if lockedEnemy then assist(e,locked)
     elseif aiFocus then assist(e,aiFocus)
     else
      local cur=e.target;local keepCur=false
      if targetAlive(cur)then local q=cur:K2_GetActorLocation();keepCur=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2<(cmd=='guard'and 1500 or 6000)^2 elseif cur~=nil then e.target=nil end -- job 1548 #5: a dead target is dropped
      if not keepCur then
       local best,bd=nil,(cmd=='attack'and 20000 or cmd=='guard'and 1500 or 5000)^2
       for _,t in ipairs(api.threats or{})do if targetAlive(t)then local q=t:K2_GetActorLocation();local d=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2;if d<bd then best,bd=t,d end end end
       if best then e.target=nil;assist(e,best)end
      end
     end
     local A=a:K2_GetActorLocation();local follow=e.hero.follow;local leash=math.max(6000,follow*3)
     local busy=fighting(e,P,leash)
     if busy and okAI and type(AI)=='table'and AI.allyChain then local ok,r=pcall(AI.allyChain,e,vt,pawn,owner,api,prop(a,'SeenActorAI'),M);if not ok and tostring(r)~=api.chainErr then api.chainErr=tostring(r);log('COMPANION_AI chain '..api.chainErr)end end -- job 1422b chain combos
     -- COMPANION_DASH (user 01.11 14:12): a friend that has its target but is more than 18 m from it appears next to it (DB style
     -- instant move, at most every 2.5 s) instead of walking / flying there with the native AI.
     if busy and not e.rushS and not(e.skills and e.skills.state and e.skills.state~='idle')then -- job 801: no dash during a rush
      local t=prop(a,'SeenActorAI')
      if targetAlive(t)then api.dashTo(e,t,vt,lvl())end -- job 1350: shared with enemies, distance / interval from the difficulty
     end
     local pv=pawn:GetVelocity();local pspeed=math.sqrt(pv.X*pv.X+pv.Y*pv.Y+pv.Z*pv.Z)
     if e.hero.trans then -- fight 2 s -> fight form; 15 s calm -> back
      if busy then e.calmSince=nil;e.fightSince=e.fightSince or vt;if vt-e.fightSince>=2 then shift(e,true,vt)end
      else e.fightSince=nil;e.calmSince=e.calmSince or vt;if vt-e.calmSince>=15 then shift(e,false,vt)end end
     end
     -- COMPANION_SKYRIM (user 02:46 'skyrim mantigiyla'): no fixed slot - each keeps its own bearing around the player and only moves
     -- when it leaves the comfort ring (TAKIP x0.6 .. x1.5); 1-3 s reaction; walk / run / sprint by how far behind (sprint matches the
     -- player); steps aside when the player walks into it or when it stands between the camera and the player; teleports only from
     -- off-screen (or when hopelessly far), to a spot behind the camera; never drifts when it has arrived.
     -- job 801: a duo keeps the companion in its beam; a companion rush owns the body before any beam
     if e.duoUntil and vt<e.duoUntil then busy=true end
     local skilling=false
     if api.rush then local ok,r=pcall(api.rush.tick,e,vt,prop(a,'SeenActorAI'),busy,api.skills);skilling=ok and r==true;if not ok and tostring(r)~=api.rushErr then api.rushErr=tostring(r);log('COMPANION_RUSH '..api.rushErr)end end
     if not skilling and api.skills then local ok,r=pcall(api.skills.tick,e,vt,prop(a,'SeenActorAI'),busy,voice);skilling=ok and r==true end
     if skilling or managing then busy=true end -- a beam owns the body: no follow / facing this tick
     -- COMPANION_MELEE2X (user 11:35 'yakin dovus agresifligini 2 kat artir'): while a friend fights in melee (not in a beam or a
     -- transformation) its native fighter body runs at double time - attack animations and its attack loop twice as fast - and the
     -- native attack cooldown flag is cleared; back to normal time as soon as the fight / skill ends.
     do
      local near=busy and not skilling and not managing and not e.rushS and api.meleeGate(e,prop(a,'SeenActorAI'),vt) -- job 1352: fast melee only in reach
      local want=near and(lvl().melee or M.MELEE_RATE)*(tonumber(e.cpRate)or 1)or 1 -- job 1350 difficulty -- job 1408b hero passive melee speed
      if e.dilation~=want then e.dilation=want;pcall(function()a:SetPropertyValue('CustomTimeDilation',want)end)end
      if want>1 and prop(a,'Cooldown?')==true then set(a,'Cooldown?',false)end
     end
     local acm=prop(a,'CharacterMovement')
     if valid(acm)and not e.gait0 then e.gait0={walk=prop(acm,'MaxWalkSpeed'),fly=prop(acm,'MaxFlySpeed'),acc=prop(acm,'MaxAcceleration')}end
     local air=playerFlying or math.abs(e.hero.height)>100
     local tz=P.Z+e.hero.height
     local hx,hy=A.X-P.X,A.Y-P.Y;local hd=math.sqrt(hx*hx+hy*hy)
     local bearing=hd>1 and math.atan(hy,hx)or(yaw+math.pi*.75)
     local cam,cr;pcall(function()local m=pc.PlayerCameraManager;cam=m:GetCameraLocation();cr=m:GetCameraRotation()end)
     local blocking=false
     if cam then
      local cx,cy=P.X-cam.X,P.Y-cam.Y;local cl=math.sqrt(cx*cx+cy*cy)
      if cl>1 then cx,cy=cx/cl,cy/cl;local ax,ay=A.X-cam.X,A.Y-cam.Y;local along=ax*cx+ay*cy;local side=math.abs(ax*cy-ay*cx)
       blocking=along>-50 and along<cl+80 and side<140 end
     end
     if blocking then bearing=bearing+((friends%2==1)and 1 or-1)*math.rad(75)end
     local function spot(b)return{X=P.X+math.cos(b)*follow,Y=P.Y+math.sin(b)*follow,Z=air and tz or A.Z}end
     local D=spot(bearing)
     for _=1,6 do local clash=false;for _,o in ipairs(takenD)do if(o.X-D.X)^2+(o.Y-D.Y)^2<250*250 then clash=true;break end end
      if not clash then break end;bearing=bearing+math.rad(35);D=spot(bearing)end
     takenD[#takenD+1]=D
     local minR,maxR=math.max(150,follow*.6),follow*1.5+100
     local outOfRing=hd>maxR or hd<minR or blocking or(air and math.abs(tz-A.Z)>300)
     if not outOfRing then e.startAt=nil
     elseif not e.moving then e.startAt=e.startAt or vt+1+math.random()*2;if vt>=e.startAt or hd>maxR*3 or blocking then e.moving=true;e.startAt=nil end end
     local dx,dy,dz=D.X-A.X,D.Y-A.Y,air and(D.Z-A.Z)or 0;local d=math.sqrt(dx*dx+dy*dy+dz*dz)
     if e.moving and d<90 then e.moving=false end
     local seen=true;pcall(function()seen=a:WasRecentlyRendered(.3)end)
     local far=math.max(4000,leash)
     if not busy and not hold and((hd>far and not seen)or hd>far*2.5)then
      local tx,ty=P.X+math.cos(bearing)*follow,P.Y+math.sin(bearing)*follow
      if cr then local cy=math.rad(cr.Yaw);tx=P.X-math.cos(cy)*(follow+900)+math.cos(bearing)*120;ty=P.Y-math.sin(cy)*(follow+900)+math.sin(bearing)*120 end
      a:K2_SetActorLocation({X=tx,Y=ty,Z=air and tz or P.Z+100},false,{},true);e.target=nil;set(a,'SeenActorAI',nil);e.moving=true
     elseif not busy and not hold and e.moving and d>=90 and valid(acm)then
      local mode=prop(acm,'MovementMode')
      if air and mode~=5 then pcall(function()acm:SetMovementMode(5,0)end);set(a,'Flying?',true)
      elseif not air and mode==5 then pcall(function()acm:SetMovementMode(3,0)end);set(a,'Flying?',false)end
      local excess=hd-follow;local gait=excess>1500 and'sprint'or excess>400 and'run'or'walk'
      local top=air and({walk=700,run=1800,sprint=math.max(3200,pspeed*1.25)})[gait]or({walk=260,run=600,sprint=math.max(950,pspeed*1.2)})[gait]
      local sp=math.min(top,math.max(160,d*2.5))
      set(acm,'MaxAcceleration',air and 12000 or 4000)
      if air then
       set(acm,'MaxFlySpeed',top);set(acm,'BrakingDecelerationFlying',800)
       pcall(function()acm:SetPropertyValue('Velocity',{X=dx/d*sp,Y=dy/d*sp,Z=dz/d*sp})end)
      else
       set(acm,'MaxWalkSpeed',sp)
      end
      a:AddMovementInput({X=dx/d,Y=dy/d,Z=air and dz/d or 0},1,true)
     elseif not busy and valid(acm)then
      set(acm,'BrakingDecelerationFlying',6000);set(acm,'BrakingDecelerationWalking',4000)
      local v=a:GetVelocity();if v.X*v.X+v.Y*v.Y+v.Z*v.Z>2500 then pcall(function()acm:StopMovementImmediately()end)end
      if not air and prop(acm,'MovementMode')==5 then pcall(function()acm:SetMovementMode(3,0)end);set(a,'Flying?',false)end
     elseif busy and valid(acm)and e.gait0 then
      set(acm,'MaxWalkSpeed',e.gait0.walk);set(acm,'MaxFlySpeed',e.gait0.fly);set(acm,'MaxAcceleration',e.gait0.acc)
     end
     local inAir=valid(acm)and prop(acm,'MovementMode')==5
     pcall(flightDrive,e,pawn,inAir and not busy)
     -- COMPANION_NOMIMIC2 (user 01.11 13:05 video: Vegeta still copied the arms-up charge and the crossed-arms stance): the player's ALS ground
     -- anim blueprint reads the PLAYER's state, so companions no longer borrow it on the ground - they keep their own native body animation.
     pcall(Skills.groundAnim,e,false,log)
     if valid(e.fb)then local hold=e.ownSfcFailed==true and api.playerSkilling==true;if e.fbHold~=hold then e.fbHold=hold;set(e.fb,'bPauseAnims',hold)end end
     if not busy then -- own facing: where it goes while moving; idle glances around (sometimes at the player)
      local cur=tonumber(a:K2_GetActorRotation().Yaw)or 0;local want
      if e.moving and d>200 then want=math.deg(math.atan(dy,dx))
      else
       if not e.glanceAt or vt>=e.glanceAt then e.glanceAt=vt+3+math.random()*4
        local toP=math.deg(math.atan(P.Y-A.Y,P.X-A.X));e.glance=(math.random()<.35)and toP or(math.deg(yaw)+(math.random()*2-1)*70)end
       want=e.glance
      end
      local diff=((want-cur+540)%360)-180
      -- COMPANION_LOD: the turn rate is per second, the same at 30 or 10 updates a second
      local f=(e.moving and d>200)and .25 or .08;local step=math.max(.01,math.min(.3,vt-(e.rotT or(vt-.1))));e.rotT=vt
      f=1-(1-f)^(step/.1)
      if math.abs(diff)>1 then pcall(function()a:K2_SetActorRotation({Pitch=0,Yaw=cur+diff*f,Roll=0},false)end)end
     end
     api.pt('friend follow / combat',t0f)
    end
   else gone(e,(e.world~=w)and'world-change'or'destroyed') -- job 1359
    if e.world==w and not e.removed and not e.deadAt then pcall(api.respawnLost,e,vt)end -- job 1441 destroyed while alive -> back next to the player
   end
   ::lodskip::
  end
  do local kept={};for _,e in ipairs(keep)do kept[e]=true end
   for _,e in ipairs(companions)do if not kept[e]and valid(e.puppet)then pcall(function()e.puppet:K2_DestroyActor()end)end;if not kept[e]and valid(e.fbActor)then pcall(function()e.fbActor:K2_DestroyActor()end);e.fbActor=nil end end end -- job 1378 ERRFIX -- flight body is a component of the companion
  companions=keep
  local t0d=os.clock();pcall(voice.tick,keep,vt)
  do local okd,Dlg=pcall(require,'goku_char_dialog');if okd then pcall(Dlg.setLog,log);local ok,e=pcall(Dlg.tick,keep,vt,pawn);if not ok and tostring(e)~=api.dlgErr then api.dlgErr=tostring(e);log('CHAR_DIALOG '..api.dlgErr)end end end -- job 980 CHAR_DIALOG
  api.pt('voice / dialog',t0d);api.inTick=false -- job 1548
 end
 return api
end
return M
