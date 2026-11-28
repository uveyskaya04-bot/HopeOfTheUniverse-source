-- Vegeta owns its models, wardrobe markers and source audio. No native assets overwritten.
local M=require('goku_vegeta_data')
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
-- Claude 2026-11-22 job 2258 TRUNKS_NO_SHEATH (user 15:02 'trunksin cogu kostumunun sirtinda o kostume bagli kilifi daha once
-- cikarmistik, ondan kalan iz var'): every Trunks profile mesh that carries the built-in sword sheath gets its twin from ZZ_GokuTrunksNS2_P
-- (job 2257: sheath, strap blocks, buckles and their black outline shells deleted; goku_trunks_ns_data.lua). r.meshNative keeps the old
-- path. No data file or no pak -> nothing changes (the pak is checked on disk, a missing mesh would leave the hero without a body).
M.NS_PAK=M.NS_PAK or'../../Content/Paks/~mods/ZZ_GokuTrunksNS2_P.utoc'
do if not M.__trunksNS then M.__trunksNS=true
 local ok,N=pcall(require,'goku_trunks_ns_data');local n=0
 local f=ok and type(N)=='table'and type(N.map)=='table'and io.open(M.NS_PAK,'rb')
 if f then f:close()
  for _,p in pairs(M.profiles)do for _,k in ipairs({'ALS','Flight'})do local r=p[k];local x=r and r.mesh and N.map[r.mesh]
   if x then r.meshNative=r.mesh;r.mesh=x;n=n+1 end end end
  M.trunksNS=N
 end
 M.trunksNSCount=n
end end
-- Claude 2026-11-25 jobs 3020+ FACE_FIX: every profile mesh without DBSZ face morphs (Gogeta, Vegito, Kale, Caulifla, Kefla, XF, AF ...) takes
-- its twin WITH the morphs (goku_face_fix.lua, after the Trunks sheath twins). r.meshNoFace keeps the old path; no data / pak -> nothing changes.
do if not M.__faceFix then M.__faceFix=true
 local ok,F=pcall(require,'goku_face_fix')
 if ok and type(F)=='table'and F.n>0 then M.faceFix=F;M.faceFixCount=F.patchProfiles(M.profiles)end
end end
local function valid(o)return o and o:IsValid()end
-- Claude 2026-11-06 job 1332: Kale / Caulifla / Kefla multipliers from the one editable table Mods/GokuMod/Scripts/goku_kkk_power.lua
do if not M.__kkkPower then M.__kkkPower=true
 local ok,P=pcall(dofile,'Mods/GokuMod/Scripts/goku_kkk_power.lua')
 if ok and type(P)=='table'and type(P.tiers)=='table'and type(P.forms)=='table'then
  local fus=type(P.fusion)=='table'and P.fusion or{}
  for _,r in ipairs(M.forms)do local t=P.forms[r.name];local v=t and tonumber(P.tiers[t]);if v and v>0 then local fam=r.name:match('^Vegeta(Kefla)')or r.name:match('^Vegeta(Kale)')or r.name:match('^Vegeta(Caulifla)');local k=fam and tonumber(fus[fam])or 1;r.multiplier=v*((k and k>0)and k or 1)end end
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
 if M.faceFix then local cls=StaticFindObject('/Script/Engine.ObjectLibrary');for bi,lb in ipairs(M.faceFix.libs)do if M.faceFix.wants(lb,form)and not valid(lazy[lb.path])then pcall(function()local s=load(lb.path,asset);lazy[lb.path]=StaticConstructObject(cls,s:GetOuter(),FName('VegetaLazyRetainedFaceFix'..bi..tostring(tag or'Runtime')),0x80,0,false,false,s)end)end end end -- FACE_FIX twins rooted with their hero
 if not path or valid(lazy[path])then return end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary');local source=load(path,asset)
 lazy[path]=StaticConstructObject(cls,source:GetOuter(),FName('VegetaLazyRetained'..tostring(tag or'Runtime')..(form:find('^VegetaGohan')and'Gohan'or form:find('^VegetaGogeta')and'Gogeta'or form:find('^VegetaVegito')and'Vegito'or form:find('^VegetaKale')and'Kale'or form:find('^VegetaCaulifla')and'Caulifla'or form:find('^VegetaKefla')and'Kefla'or'Trunks')),0x80,0,false,false,source)
 if form:find('^VegetaTrunks')and M.trunksNS and M.trunksNS.LIB and not valid(lazy[M.trunksNS.LIB])then pcall(function()local s=load(M.trunksNS.LIB,asset);lazy[M.trunksNS.LIB]=StaticConstructObject(cls,s:GetOuter(),FName('VegetaLazyRetainedTrunksNS'..tostring(tag or'Runtime')),0x80,0,false,false,s)end)end -- job 2258: the sheath-free Trunks meshes rooted with the Trunks library
end
-- Claude 2026-11-04 job 749 (user 22:20 PRELOAD_ALL): every character (Vegeta, Gohan, Trunks, Gogeta, Vegito) is loaded and rooted
-- while the game boots, so the first switch to a character no longer freezes the game.
function M.preloadAll(asset,tag,logger)
 local t0=os.clock();M.preload(asset,tag)
 if logger then logger(string.format('PRELOAD_ALL Vegeta %.2f s',os.clock()-t0))end
 for _,form in ipairs({'VegetaGohanBase','VegetaTrunksBase','VegetaGogetaBase','VegetaVegitoBase','VegetaKaleBase','VegetaCauliflaBase','VegetaKeflaBase'})do
  local t1=os.clock();local ok,why=pcall(lazyLib,form,asset,tag)
  if logger then logger(string.format('PRELOAD_ALL %s %s %.2f s',form,ok and'ok'or('off: '..tostring(why)),os.clock()-t1))end
 end
 -- Claude 2026-11-04 job 755: the lined Vegeta materials (/Game/GokuVegetaLines, no library) were still loaded on the first switch.
 if asset then
  local t2=os.clock();local seen,n,bad={},0,0
  for _,p in pairs(M.profiles)do for _,k in ipairs({'ALS','Flight'})do local r=p[k]
   if r and r.materials then for _,m in ipairs(r.materials)do if not seen[m]and m:find('/GokuVegetaLines/',1,true)then seen[m]=true;if pcall(asset,m)then n=n+1 else bad=bad+1 end end end end
  end end
  if logger then logger(string.format('PRELOAD_ALL VegetaLines %d ok %d missing %.2f s',n,bad,os.clock()-t2))end
 end
end
-- Claude 2026-11-05 job 1040 FAST_START: only the last played hero of this data (Vegeta / Gohan / Trunks / Gogeta / Vegito) at startup;
-- any other one is loaded by M.profile the first time it is used (Goku / Broly / Black heroes need nothing from here).
function M.preloadFor(form,asset,tag,logger)
 if not M.is(form)then if logger then logger('PRELOAD_FAST '..tostring(form)..': no Vegeta-data hero to preload')end;return end
 local t0=os.clock();M.preload(asset,tag);local ok,why=pcall(lazyLib,form,asset,tag)
 if logger then logger(string.format('PRELOAD_FAST %s %s %.2f s',form,ok and'ok'or('off: '..tostring(why)),os.clock()-t0))end
 if asset then local seen,n=({}),0
  for _,p in pairs(M.profiles)do for _,k in ipairs({'ALS','Flight'})do local r=p[k]
   if r and r.materials then for _,m in ipairs(r.materials)do if not seen[m]and m:find('/GokuVegetaLines/',1,true)then seen[m]=true;if pcall(asset,m)then n=n+1 end end end end
  end end
 end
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
