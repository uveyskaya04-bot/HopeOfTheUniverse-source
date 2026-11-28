-- Vegeta owns its models, wardrobe markers and source audio. No native assets overwritten.
local M=require('goku_vegeta_data')
-- Claude 2026-11-15 job 1514 ICON_WIRE (user-approved): cooked render crops (VegetaCos3 VCnn / HeroCos4 HCnn / Gogeta+Vegito AF2) wired
-- from goku_icons_1514.lua: costume_portraits fill EMPTY slots only; a form portrait is replaced only while it is the old generic one.
do local ok,W=pcall(require,'goku_icons_1514')
 if ok and type(W)=='table'and not M.__icons1514 then M.__icons1514=true
  M.costume_portraits=M.costume_portraits or{};M.portraits=M.portraits or{};local nc,np=0,0
  for form,t in pairs(W.costume_portraits or{})do if type(t)=='table'then local cp=M.costume_portraits[form]or{};M.costume_portraits[form]=cp
   for slot,p in pairs(t)do if cp[slot]==nil then cp[slot]=p;nc=nc+1 end end end end
  for form,r in pairs(W.portraits or{})do if type(r)=='table'and r.new and M.portraits[form]==r.old then M.portraits[form]=r.new;np=np+1 end end
  M.icons1514={costumes=nc,forms=np}
 end
end
-- Claude 2026-11-15 job 1518 XF_ICONS (user-approved): cross-form (XF) costume cards without a picture get the crop of the same outfit
-- (goku_icons_1518.lua); EMPTY slots only, a card that already has a picture is never changed.
do local ok,W=pcall(require,'goku_icons_1518')
 if ok and type(W)=='table'and not M.__icons1518 then M.__icons1518=true
  M.costume_portraits=M.costume_portraits or{};local nc,ns=0,0
  for form,t in pairs(W.costume_portraits or{})do if type(t)=='table'then local cp=M.costume_portraits[form]or{};M.costume_portraits[form]=cp
   for slot,p in pairs(t)do if cp[slot]==nil then cp[slot]=p;nc=nc+1 else ns=ns+1 end end end end
  M.icons1518={costumes=nc,skipped=ns}
 end
end
-- Claude 2026-11-05 job 773 (user 09:01 / 09:10 RECOLOR_COSTUMES): every hero of this data (Vegeta, Trunks, Gohan, Gogeta, Vegito) can
-- wear the outfits its other forms have: goku_vegeta_recolor_data (generated from the UE slot probe) lists, per form, a free costume
-- slot, its label / card, the donor profile (an outfit of another form of the same hero) and the material overrides that put this form's
-- own hair / brow / eye materials on it. Merged once into the shared data table; a missing or broken file changes nothing.
do local ok,R=pcall(require,'goku_vegeta_recolor_data')
 if ok and type(R)=='table'and not M.__recolorMerged then M.__recolorMerged=true;local n=0
  M.costume_labels=M.costume_labels or{};M.costume_portraits=M.costume_portraits or{}
  for _,e in ipairs(R)do pcall(function()
   local sp=M.source_profiles[e.form];local donor=M.profiles[e.donor]
   if not(sp and donor and donor.ALS and donor.Flight)or sp[e.slot]or M.profiles[e.id]then return end
   local row={}
   for _,rig in ipairs({'ALS','Flight'})do
    local d=donor[rig];local r={};for k,v in pairs(d)do r[k]=v end;local mats={};for i,p in ipairs(d.materials)do mats[i]=p end
    for i,p in pairs(e[rig]or{})do mats[i]=p end;r.materials=mats;row[rig]=r
   end
   M.profiles[e.id]=row;sp[e.slot]=e.id
   M.costume_labels[e.form]=M.costume_labels[e.form]or{};M.costume_labels[e.form][e.slot]=e.label
   if e.portrait then M.costume_portraits[e.form]=M.costume_portraits[e.form]or{};M.costume_portraits[e.form][e.slot]=e.portrait end
   n=n+1
  end)end
  M.recolorAdded=n
 end
end
local function valid(o)return o and o:IsValid()end
-- Claude 2026-11-06 job 1332: Kale / Caulifla / Kefla multipliers from the one editable table Mods/GokuMod/Scripts/goku_kkk_power.lua
do if not M.__kkkPower then M.__kkkPower=true
 local ok,P=pcall(dofile,'Mods/GokuMod/Scripts/goku_kkk_power.lua')
 if ok and type(P)=='table'and type(P.tiers)=='table'and type(P.forms)=='table'then
  local fus=type(P.fusion)=='table'and P.fusion or{}
  for _,r in ipairs(M.forms)do local t=P.forms[r.name];local v=t and tonumber(P.tiers[t]);if v and v>0 then local fam=r.name:match('^Vegeta(Kefla)')or r.name:match('^Vegeta(Kale)')or r.name:match('^Vegeta(Caulifla)');local k=fam and tonumber(fus[fam])or 1;r.multiplier=v*((k and k>0)and k or 1)end end
 end
end end
-- Claude 2026-11-18 job 1538 FUSION_BASE (user 21:24): a fusion's base depends on Goku's SSJ God unlock (the 02.11 rule, new numbers):
--  Vegito x400 / Gogeta x300 / Kefla x200 before SSG, x7.5e7 / x5e7 / x4e7 (goku_kkk_power fusion.Kefla) after; every other form of the
--  fusion keeps its ratio to the base. r.fusionPost = the data / kkk value (after SSG), r.fusionPre = r.fusionPost x pre / post; the
--  rows' multiplier is switched in place by M.fusionApply(god) (main.lua FUSION_BASE gate), so the player's power, companions, rival
--  matching, passive / regen ranks and the Shenron rival all read the same live value. r.tierMultiplier keeps the unlock tiers as they were.
M.FUSION_PRE={Vegito=400,Gogeta=300,Kefla=200};M.FUSION_POST={Vegito=7.5e7,Gogeta=5e7,Kefla=4e7};M.KEFLA_TIER_BASE=5e7
do if not M.__fusionBase then M.__fusionBase=true
 do local ok,P=pcall(dofile,'Mods/GokuMod/Scripts/goku_kkk_power.lua');local k=ok and type(P)=='table'and type(P.fusion)=='table'and tonumber(P.fusion.Kefla);if k and k>0 then M.FUSION_POST.Kefla=k end end
 for _,r in ipairs(M.forms)do local n=type(r.name)=='string'and r.name or''
  local fam=n:match('^Vegeta(Vegito)')or n:match('^Vegeta(Gogeta)')or n:match('^Vegeta(Kefla)');local v=tonumber(r.multiplier)
  if fam and v and v>0 then
   r.fusionFam=fam;r.fusionPost=v;r.fusionPre=math.max(1,v*M.FUSION_PRE[fam]/M.FUSION_POST[fam])
   if r.tierMultiplier==nil then r.tierMultiplier=(fam=='Kefla')and v*M.KEFLA_TIER_BASE/M.FUSION_POST.Kefla or v end -- unlock tiers unchanged (Kefla: the old 5e7 base)
  end
 end
 M.fusionGod=true -- the data values (after SSG) until main.lua evaluates the unlock
 function M.fusionApply(god)
  god=god==true;local lines={};if M.fusionGod==god then return lines end;M.fusionGod=god
  for _,r in ipairs(M.forms)do if r.fusionFam then r.multiplier=god and r.fusionPost or r.fusionPre end end
  for _,fam in ipairs({'Vegito','Gogeta','Kefla'})do lines[#lines+1]=string.format('FUSION_BASE %s god=%s base=%.4g',fam,tostring(god),god and M.FUSION_POST[fam]or M.FUSION_PRE[fam])end
  return lines
 end
end end
-- Claude 2026-11-07 job 1395 HERO_BASE_POWER (user 21:31 / 21:49): Vegeta and Gohan work like a fusion (Broly Ikari = base). Every
-- form row carries its own (Goku-equivalent) multiplier; effective multiplier = hero base x form multiplier. The base numbers live in the
-- one editable table Mods/GokuMod/Scripts/goku_hero_base_power.lua (base={Vegeta=1.5,Gohan=5000}); exempt rows keep their own value
-- (Omni God 1.92e32). r.formMultiplier = own value, r.heroBase = base, r.tierMultiplier = pre-1395 power (unlock tiers unchanged).
do if not M.__heroBase then M.__heroBase=true
 local B,X,T={Vegeta=1.5,Gohan=5000},{VegetaOmniGod=true},{VegetaUltraEgo2=2.5e11,VegetaMasteredUltraEgo=2e12,VegetaGohanUltimate=5e7}
 local ok,P=pcall(dofile,'Mods/GokuMod/Scripts/goku_hero_base_power.lua')
 if ok and type(P)=='table'then
  if type(P.base)=='table'then B=P.base end;if type(P.exempt)=='table'then X=P.exempt end;if type(P.tier)=='table'then T=P.tier end
 end
 local function heroOf(n)
  if type(n)~='string'or not n:find('^Vegeta')then return nil end
  if n:find('^VegetaGohan')then return'Gohan'end
  for _,fam in ipairs({'Trunks','Gogeta','Vegito','Kale','Caulifla','Kefla','Mini'})do if n:find('^Vegeta'..fam)then return nil end end
  return'Vegeta'
 end
 M.heroBaseOf=heroOf;M.heroBase=B
 for _,r in ipairs(M.forms)do
  local h=heroOf(r.name);local own=tonumber(r.multiplier)
  if h and own and own>0 then
   local b=tonumber(B[h]);if not(b and b>0 and b<math.huge)then b=1 end
   r.formMultiplier=own;r.tierMultiplier=tonumber(T[r.name])or own
   if X[r.name]then r.heroBase=1 else r.heroBase=b;r.multiplier=own*b end
  end
 end
end end
function M.is(name)return type(name)=='string'and name:find('^Vegeta')~=nil end
local markers,retained={},{}
local ready,baseLibrary,chosen=false,nil,nil
local root='/Game/GokuVegeta/Runtime/GokuVegetaLibrary'
local function load(path,asset)
 local o=StaticFindObject(path)
 if not valid(o)and asset then o=asset(path)end
 if not valid(o)then
  local package,name=path:match('^(.*)%.([^%.]+)$');local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  assert(valid(registry),'Vegeta asset registry unavailable')
  o=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(name),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(o),'Vegeta asset unavailable: '..path);return o
end
function M.preload(asset,tag)
 if ready and valid(baseLibrary)and valid(markers[1])then return true end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(cls))
 for index,path in ipairs({root..'.GokuVegetaLibrary','/Game/GokuVegetaMedia/Runtime/GokuVegetaMediaLibrary.GokuVegetaMediaLibrary',M.addon_library,M.revision_library,M.omni_library,M.tail_library,M.af_library,M.af2_library,M.gohan_af2_library,M.gogeta_af2_library,M.vegito_af2_library,M.gohan_afx_library})do -- VEGETA_LAZY_LIBS (was M.af_library,M.trunks_library,M.gohan_library})do) -- Claude 2026-10-29: + curved SSJ4 tail meshes -- Claude 2026-10-28: + new source forms/costumes
  if not valid(retained[path])then local source=load(path,asset);retained[path]=StaticConstructObject(cls,source:GetOuter(),FName('VegetaRetained'..tostring(tag or'Runtime')..index),0x80,0,false,false,source);assert(valid(retained[path]))end
 end
 local lib=load(root..'.GokuVegetaLibrary',asset);baseLibrary=lib
 for i,row in ipairs(M.costumes)do
  local path=root..'.VegetaCostume'..row.name;local marker=StaticFindObject(path)
  if not valid(marker)then marker=StaticConstructObject(cls,lib:GetOuter(),FName('VegetaCostume'..row.name),0x80,0,false,false,nil);assert(valid(marker));marker:SetPropertyValue('bIsFullyLoaded',i==1)end
  markers[i]=marker
 end
 ready=true
 return true
end
function M.selectedCostume()
 if chosen and valid(markers[chosen])and markers[chosen]:GetPropertyValue('bIsFullyLoaded')then return M.costumes[chosen].name end
 chosen=nil
 if valid(markers[1])and markers[1]:GetPropertyValue('bIsFullyLoaded')then chosen=1;return'Original'end
 for i=2,#M.costumes do if valid(markers[i])and markers[i]:GetPropertyValue('bIsFullyLoaded')then chosen=i;return M.costumes[i].name end end
 return'Original'
end
function M.effectiveCostume(form)
 local choice=M.selectedCostume();return M.source_profiles[form]and M.source_profiles[form][choice]and choice or'Original'
end
function M.selectCostume(index,form)
 assert(M.costumes[index],'Unknown Vegeta costume');M.preload(nil,'Power')
 if form and not M.source_profiles[form][M.costumes[index].name]then return nil end
 for i,o in ipairs(markers)do o:SetPropertyValue('bIsFullyLoaded',i==index)end;chosen=index
 return M.costumes[index].name
end
-- Claude 2026-11-01 (user 00:41): VEGETA_LAZY_LIBS Trunks / Gohan libraries retained on first use of their forms only.
local lazy={}
local function lazyLib(form,asset,tag)
 local path=type(form)=='string'and(form:find('^VegetaGohan')and M.gohan_library or form:find('^VegetaTrunks')and M.trunks_library or form:find('^VegetaGogeta')and M.gogeta_library or form:find('^VegetaVegito')and M.vegito_library or form:find('^VegetaKale')and M.kale_library or form:find('^VegetaCaulifla')and M.caulifla_library or form:find('^VegetaKefla')and M.kefla_library)or nil
 if not path or valid(lazy[path])then return end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary');local source=load(path,asset)
 lazy[path]=StaticConstructObject(cls,source:GetOuter(),FName('VegetaLazyRetained'..tostring(tag or'Runtime')..(form:find('^VegetaGohan')and'Gohan'or form:find('^VegetaGogeta')and'Gogeta'or form:find('^VegetaVegito')and'Vegito'or form:find('^VegetaKale')and'Kale'or form:find('^VegetaCaulifla')and'Caulifla'or form:find('^VegetaKefla')and'Kefla'or'Trunks')),0x80,0,false,false,source)
end
-- Claude 2026-11-06 job 1332 (user 11:47 'Caulifla vucut: Thick / Base'): Mods/GokuMod/caulifla_body.txt = base -> every Caulifla thick
-- (KKK_) model is replaced by its vanilla ADD_ twin (kkk_body_twins); default / missing file = thick. Pride Trooper is vanilla in both.
-- costumeKey adds '#base' so VisualPreview sees a change and re-applies the form right away (no restart).
local bodyAt,bodyBase=-10,false
function M.cauliflaBase()
 -- Claude 2026-11-22 job 2360 CAULIFLA_BASE_ONLY (user 18:22 'Caulifla thick secenegini ve modeli sil'): the THICK / BASE choice is gone;
 --  Caulifla always uses the BASE (vanilla ADD_) body in every form / costume / companion / photo. caulifla_body.txt is no longer read
 --  (a stored 'thick' is ignored). The KKK_ thick meshes share ZZ_GokuKKK_P with Kale / Kefla / Caulifla base, so they stay in the pak, unreferenced.
 return true
end
function M.bodyTwin(form,id)
 if type(form)=='string'and form:find('^VegetaCaulifla')and M.cauliflaBase()then local t=(M.kkk_body_twins or{})[id];if t and M.profiles[t]then return t end end
 return id
end
function M.costumeKey(form,choice)
 choice=choice or M.effectiveCostume(form)
 if type(form)=='string'and form:find('^VegetaCaulifla')and M.cauliflaBase()then return tostring(choice)..'#base'end
 return choice
end
function M.profile(form,kind,asset)
 assert(M.is(form),'Not Vegeta');M.preload(asset,'Visual');lazyLib(form,asset,'Visual');local choice=M.effectiveCostume(form)
 local id=M.bodyTwin(form,assert(M.source_profiles[form][choice]));return assert(M.profiles[id][kind]),choice
end
function M.offset(active,form)
 local row,choice=M.profile(form,active.flightSkeleton and'Flight'or'ALS')
 if not active.brolyBaseLocation then local p=active.component:GetPropertyValue('RelativeLocation');active.brolyBaseLocation={X=p.X,Y=p.Y,Z=p.Z}end
 local z=math.max(-80,math.min(160,row.reference_pelvis_z-100));local p=active.brolyBaseLocation
 active.component:K2_SetRelativeLocation({X=p.X,Y=p.Y,Z=p.Z+z},false,{},false);active.brolyOffset=z;active.brolyCostume=M.costumeKey(form,choice)
end
return M
-- Claude 2026-11-12 job 1416v VEGETA_AF2: preload list + M.af2_library (/Game/GokuVegetaAF2; nil-safe when the data has none)
-- Claude 2026-11-12 job 1418g GOHAN_AF2: preload list + M.gohan_af2_library
-- Claude 2026-11-12 job 1418j GOGETA_AF2: preload list + M.gogeta_af2_library
-- Claude 2026-11-12 job 1418k VEGITO_AF2: preload list + M.vegito_af2_library
-- Claude 2026-11-14 job 1495 GOHAN_AF_MATERIALS: preload list + M.gohan_afx_library
