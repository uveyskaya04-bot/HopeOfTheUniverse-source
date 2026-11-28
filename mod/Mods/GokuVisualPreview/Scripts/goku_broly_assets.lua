-- Broly (Super) appearance and independent costume markers, shared across Lua VMs.
local M=require('goku_broly_data')
local Vegeta=require('goku_vegeta_assets')
local function valid(o)return o and o:IsValid()end
function M.is(name)return type(name)=='string'and name:find('^Broly')~=nil end
function M.custom(name)return M.is(name)or Vegeta.is(name)end
function M.family(name)return Vegeta.is(name)and'Vegeta'or M.is(name)and'Broly'or(type(name)=='string'and name:find('^Black')and'Black'or'Goku')end
local library,retained,markers
local root='/Game/GokuBroly/Runtime/GokuBrolyLibrary'
local pref='Mods/GokuMod/broly_costume.txt'

local extraRetained,refinementRetained,patchRetained,shirtRetained
local function loadLibrary(path,asset)
 local source=StaticFindObject(path)
 if not valid(source)and asset then source=asset(path)end
 if not valid(source)then
  local package,name=path:match('^(.*)%.([^%.]+)$')
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');assert(valid(registry),'Broly asset registry unavailable')
  source=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(name),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(source),'Broly library unavailable: '..path)
 return source
end
local function retain(source,name)
 local class=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(class))
 local result=StaticConstructObject(class,source:GetOuter(),FName(name),0x80,0,false,false,source)
 assert(valid(result),'Broly library retention failed: '..name);return result
end
local function preloadCostumes(asset,tag)
 if valid(extraRetained)then return end
 extraRetained=retain(loadLibrary('/Game/GokuBrolySourceCostumes/Runtime/GokuBrolySourceCostumesLibrary.GokuBrolySourceCostumesLibrary',asset),'BrolySourceCostumesRetained'..(tag or'Runtime'))
 M.addonRetained=retain(loadLibrary('/Game/GokuBrolyAddon/Runtime/GokuBrolyAddonLibrary.GokuBrolyAddonLibrary',asset),'BrolyAddonRetained'..(tag or'Runtime')) -- Claude 2026-10-28: Thragg / Viltrumite
end
local function preloadRefinements(asset,tag)
 if valid(refinementRetained)then return end
 refinementRetained=retain(loadLibrary('/Game/GokuBrolyRefinements/Runtime/GokuBrolyRefinementsLibrary.GokuBrolyRefinementsLibrary',asset),'BrolyRefinementsRetained'..(tag or'Runtime'))
end

function M.preload(asset,tag)
 if not valid(patchRetained)then patchRetained=retain(loadLibrary('/Game/GokuBrolyHandVoiceFix/Runtime/BrolyHandVoiceLibrary.BrolyHandVoiceLibrary',asset),'BrolyHandVoiceRetained'..(tag or'Runtime'))end
 if not valid(shirtRetained)then shirtRetained=retain(loadLibrary('/Game/GokuBrolyShirtStates/Runtime/BrolyShirtLibrary.BrolyShirtLibrary',asset),'BrolyShirtRetained'..(tag or'Runtime'))end
 -- Claude 2026-11-01: Broly SSJ6-SSJ10 meshes (ZZ_GokuBrolyAF_P); a missing pak only skips them
 if not valid(M.afRetained)then local ok,lib=pcall(loadLibrary,'/Game/GokuBrolyAF/Runtime/BrolyAFLibrary.BrolyAFLibrary',asset);if ok and valid(lib)then M.afRetained=retain(lib,'BrolyAFRetained'..(tag or'Runtime'))end end
 -- Claude 2026-11-06 job 1251: form-head costume meshes (ZZ_GokuBrolyHeads_P); a missing pak keeps the old costume rules
 if not valid(M.headsRetained)then local ok,lib=pcall(loadLibrary,'/Game/GokuBrolyHeads/Runtime/BrolyHeadsLibrary.BrolyHeadsLibrary',asset);if ok and valid(lib)then M.headsRetained=retain(lib,'BrolyHeadsRetained'..(tag or'Runtime'))end end
 M.headsReady=valid(M.headsRetained)
 preloadRefinements(asset,tag)
 preloadCostumes(asset,tag)
 if markers and valid(retained)then return true end
 library=loadLibrary(root..'.GokuBrolyLibrary',asset)
 assert(valid(library),'Broly library not loaded')
 local class=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(class))
 retained=StaticConstructObject(class,library:GetOuter(),FName('BrolyRetained'..(tag or'Runtime')),0x80,0,false,false,library);assert(valid(retained));markers={};local created=false
 for i,row in ipairs(M.costumes)do
  local name='BrolyCostume'..row.name;local marker=StaticFindObject(root..'.'..name)
  if not valid(marker)then marker=StaticConstructObject(class,library:GetOuter(),FName(name),0x80,0,false,false,nil);assert(valid(marker));marker:SetPropertyValue('bIsFullyLoaded',false);created=true end
  markers[i]=marker
 end
 if created then
  local selected='Original';local file=io.open(pref,'r');if file then selected=file:read('*l');file:close()end
  for i,row in ipairs(M.costumes)do if row.name==selected then markers[i]:SetPropertyValue('bIsFullyLoaded',true)end end
 end
 return true
end
function M.selectedCostume()
 if not markers then return'Original'end
 for i=2,#markers do if valid(markers[i])and markers[i]:GetPropertyValue('bIsFullyLoaded')then return M.costumes[i].name end end
 return'Original'
end
function M.selectCostume(index)
 M.preload(nil,'Power');assert(M.costumes[index],'Unknown Broly costume')
 for i,marker in ipairs(markers)do marker:SetPropertyValue('bIsFullyLoaded',i==index)end
 local file=io.open(pref,'w');if file then file:write(M.costumes[index].name);file:close()end
 return M.costumes[index].name
end
-- Claude 2026-11-04 job 750 (user 22:44 BROLY_UI_COSTUMES): Broly UI is the Ikari body with UI hair + eye materials (SourceUIStyle).
-- A costume worn on Ikari that carries Ikari's own hair / eye materials is shown on UI with those 3 materials swapped for the UI ones.
-- Costumes with their own hair / eyes (Super, Slim source bodies, Thragg) stay Original on UI.
-- Claude 2026-11-04 job 752 (user 23:08): Broly GOD and BLUE are the same Ikari body with their own hair / eye materials too, so they
-- get the same costume rule (their native Pride pelt / no pelt meshes stay as before).
local G='/Game/GokuBroly/Materials/';local R='/Game/GokuBrolyRefinements/Materials/'
local function m(dir,k)return dir..k..'.'..k end
local SWAPS={
 BrolyUI={M_a07d9708ca69a03f22169952=m(R,'M_740987127e295706d3c8c717'),M_34f3aa8a5fa1f23d1a342434=m(R,'M_86b3623e0c00307ab943d758'),M_2dca307a392038a266a85956=m(R,'M_3ea20755d8d4a070170cefd2')},
 BrolyGod={M_a07d9708ca69a03f22169952=m(G,'M_1d1722e54cfb796135bcf49d'),M_34f3aa8a5fa1f23d1a342434=m(G,'M_793d091034eb1b74460ed713'),M_2dca307a392038a266a85956=m(G,'M_008b7b9d0b36f5c109a4bce2')},
 BrolyBlue={M_a07d9708ca69a03f22169952=m(G,'M_747ac692de1b993cfee96fe0'),M_34f3aa8a5fa1f23d1a342434=m(G,'M_396f6b8962de9d841d051e5e'),M_2dca307a392038a266a85956=m(G,'M_f52e259e9452fe50642904c3')}}
M.RECOLOR_FORMS=setmetatable({},{__index=function(_,k)return type(k)=='string'and k:find('^Broly')~=nil end})
-- Claude 2026-11-05 job 772 (user 09:01 'mui deki kostum mantigini butun formlarina uygula'): every Broly form wears every costume.
-- A costume the form has natively (source_profiles[costume][form] or profiles[form_costume]) is unchanged. Otherwise:
--  * UI / God / Blue + an Ikari-hair costume: the 3-material swap of jobs 750/752 (same Ikari geometry);
--  * else the costume's mesh whose hair shape fits the form (FullPower forms: FullPower > SSJ; SSJ-type: SSJ > FullPower;
--    God / Blue / UI: SSJ > Ikari; Base / Ikari: Base / Ikari) with its hair (HIR), brow (EYB) and eye slots set to the form's own
--    materials, read from the form's native profile through the UE slot probe (goku_broly_recolor_data).
-- A form whose native mesh has no HIR slot stays Original-only.
local okSlots,SLOTS=pcall(require,'goku_broly_recolor_data');if not okSlots then SLOTS={}end
-- Claude 2026-11-06 job 1251 (user 09:01 'thragg kostumunde donusunce kafa ve sac z broly gibi oluyor ... govdeyi ellemeden kafalari
-- duzelt' + 'ssj10 broly de istedigimiz kostumu kullanamiyorduk'): job-1250 meshes = the FORM's own head (face, eyes, brows, mouth,
-- hair, face morphs) on the COSTUME's body. HEADS[costume][form]={ALS=row,Flight=row}: Thragg / ThraggCape on Base..SSJ10 (God / Blue / UI
-- use the Ikari one with their 3-material swap), every costume on SSJ10. They win over the old source rows and the recolour.
local okHeads,HEADS=pcall(require,'goku_broly_heads_data');if not okHeads or type(HEADS)~='table'then HEADS={}end
M.heads=HEADS
-- Claude 2026-11-25 jobs 3020+ FACE_FIX: Broly meshes without DBSZ face morphs (Heads2 SSJ6/8/10, SSJ4 Ozaru head, Thragg / Viltrumite) take
-- their twin WITH the morphs (goku_face_fix.lua); row.meshNoFace keeps the old path (recolour slot data below is read by it).
do local okF,F=pcall(require,'goku_face_fix')
 if okF and type(F)=='table'and F.n>0 then M.faceFix=F;F.patchProfiles(M.profiles);F.patchProfiles(M.source_meshes)
  for _,t in pairs(HEADS)do if type(t)=='table'then F.patchProfiles(t);for _,h in pairs(t)do if type(h)=='table'and type(h.plain)=='table'then F.patchProfiles({h.plain})end end end end
 end
end
-- Claude 2026-11-06 job 1259: Mods/GokuMod/broly_skin_tint.txt = off -> the untinted head skin materials (rows' .plain), default on
local tintOn,tintAt=true,-10
function M.skinTint()
 local t=os.time()
 if t-tintAt>=2 then tintAt=t;local f=io.open('Mods/GokuMod/broly_skin_tint.txt','r');local v=f and(f:read('*l')or'')or'';if f then f:close()end;tintOn=not v:lower():match('^%s*off')end
 return tintOn
end
local function headRow(form,choice)
 if not M.headsReady then return end
 local t=HEADS[choice];local h=t and t[form]
 if h and h.plain and not M.skinTint()then return h.plain end
 return h
end
M.headRow=headRow
local FP={BrolyFullPowerSSJ=true,BrolyFullPowerSSJ3=true,BrolySSJ7=true,BrolySSJ8=true,BrolySSJ9=true,BrolySSJ10=true,BrolyUltraLegendary=true}
local IKARI_LOOK={BrolyGod=true,BrolyBlue=true,BrolyUI=true}
local function baseOrder(form)
 if FP[form]then return{'BrolyFullPowerSSJ','BrolySSJ','BrolyIkari','BrolyBase'}end
 if form=='BrolyBase'then return{'BrolyBase','BrolyIkari','BrolySSJ'}end
 if form=='BrolyIkari'then return{'BrolyIkari','BrolyBase','BrolySSJ'}end
 if IKARI_LOOK[form]then return{'BrolySSJ','BrolyIkari','BrolyFullPowerSSJ','BrolyBase'}end
 return{'BrolySSJ','BrolyFullPowerSSJ','BrolyIkari','BrolyBase'}
end
local fmCache={}
local function formMats(form)
 local c=fmCache[form];if c~=nil then return c or nil end
 local p=M.profiles[form];local row=p and p.ALS;local sl=row and SLOTS[row.meshNoFace or row.mesh];c=false
 if sl and #sl.hair>0 then
  local mt=row.materials;local hair=mt[sl.hair[#sl.hair]];local e0=sl.eye0[1]and mt[sl.eye0[1]];local e1=sl.eye1[1]and mt[sl.eye1[1]]
  c={hair=hair,brow=(sl.brow[1]and mt[sl.brow[1]])or hair,eye0=e0 or e1,eye1=e1 or e0}
 end
 fmCache[form]=c;return c or nil
end
local function slotRow(row,fm)
 if type(row)~='table'or type(row.materials)~='table'then return end
 local sl=SLOTS[row.meshNoFace or row.mesh];if not sl or #sl.hair==0 then return end
 local out={};for k,v in pairs(row)do out[k]=v end;local mats={};for i,p in ipairs(row.materials)do mats[i]=p end
 for _,i in ipairs(sl.hair)do mats[i]=fm.hair end;for _,i in ipairs(sl.brow or{})do mats[i]=fm.brow end
 if fm.eye0 then for _,i in ipairs(sl.eye0)do mats[i]=fm.eye0 end end;if fm.eye1 then for _,i in ipairs(sl.eye1)do mats[i]=fm.eye1 end end
 out.materials=mats;return out
end
local uiCache={}
local function ikariProfile(choice)
 local h=headRow('BrolyIkari',choice);if h then return h end
 local s=M.source_profiles and M.source_profiles[choice]
 if s then return s.BrolyIkari and M.source_meshes[s.BrolyIkari]end
 return M.profiles[choice=='Original'and'BrolyIkari'or('BrolyIkari_'..choice)]
end
local function costumeRow(base,choice)
 local h=headRow(base,choice);if h then return h end
 local s=M.source_profiles and M.source_profiles[choice]
 if s then return s[base]and M.source_meshes[s[base]]end
 if choice=='Original'then return end
 return M.profiles[base..'_'..choice]
end
local function swapRow(row,swap)
 if type(row)~='table'or type(row.materials)~='table'then return end
 local out={};for k,v in pairs(row)do out[k]=v end;local mats={};local n=0
 for i,path in ipairs(row.materials)do local key=path:match('/(M_%x+)%.');local ui=key and swap[key];if ui then n=n+1 end;mats[i]=ui or path end
 if n<3 then return end;out.materials=mats;return out
end
function M.nativeCostume(form,choice)
 if choice==nil or choice=='Original'then return true end
 if headRow(form,choice)then return true end
 local s=M.source_profiles and M.source_profiles[choice]
 if s then return s[form]~=nil end
 return M.profiles[form..'_'..choice]~=nil
end
-- recolorProfile(form,costume): {ALS,Flight} rows for a costume the form does not have natively, or nil.
function M.recolorProfile(form,choice)
 if not M.is(form)or M.nativeCostume(form,choice)then return end
 local ck=form..'|'..choice..(M.headsReady and'|h'or'')..(M.skinTint()and''or'|p');local c=uiCache[ck];if c~=nil then return c or nil end
 local als,fl
 local swap=SWAPS[form];if swap then local p=ikariProfile(choice);als=p and swapRow(p.ALS,swap);fl=p and swapRow(p.Flight,swap)end
 if not(als and fl)then
  local fm=formMats(form);als,fl=nil,nil
  if fm then for _,base in ipairs(baseOrder(form))do
   local q=costumeRow(base,choice);local a=q and slotRow(q.ALS,fm);local f=q and slotRow(q.Flight,fm)
   if a and f then als,fl=a,f;break end
  end end
 end
 c=(als and fl)and{ALS=als,Flight=fl}or false;uiCache[ck]=c;return c or nil
end
function M.uiProfile(choice)return M.recolorProfile('BrolyUI',choice)end
function M.effectiveCostume(form)
 if Vegeta.is(form)then return Vegeta.effectiveCostume(form)end
 local c=M.selectedCostume()
 if M.nativeCostume(form,c)then
  if c~='Original'and M.afForms and M.afForms[form]and not headRow(form,c)and not M.profiles[form..'_'..c]and not(M.source_profiles[c]and M.source_profiles[c][form])then return'Original'end
  return c
 end
 if M.recolorProfile(form,c)then return c end
 return'Original'
end
function M.profile(form,kind,asset)
 if Vegeta.is(form)then return Vegeta.profile(form,kind,asset)end
 assert(M.is(form),'Not a Broly form');M.preload(asset,'Visual')
 local choice=M.effectiveCostume(form);local supported=M.source_profiles and M.source_profiles[choice]
 local profile
 local recolor=M.recolorProfile(form,choice);local head=headRow(form,choice)
 if head then profile=head
 elseif recolor then profile=recolor
 elseif supported then profile=assert(M.source_meshes[supported[form]],'Source costume state missing')
 elseif form=='BrolyBase'and choice=='Original'then profile=assert(M.source_meshes[M.source_profiles.SuperOutfit.BrolyBase],'Correct source Base missing')
 else local name=form..(choice~='Original'and'_'..choice or'');profile=assert(M.profiles[name],'Broly profile missing')end
 return assert(profile[kind],'Broly skeleton profile missing'),choice
end
function M.restoreOffset(active)
 if not active or not active.brolyBaseLocation or not valid(active.component)then return end
 local p=active.brolyBaseLocation;active.component:K2_SetRelativeLocation({X=p.X,Y=p.Y,Z=p.Z},false,{},false);active.brolyBaseLocation=nil;active.brolyOffset=nil
end
function M.offset(active,form)
 if Vegeta.is(form)then return Vegeta.offset(active,form)end
 if not M.is(form)then M.restoreOffset(active);active.brolyCostume=nil;return end
 local row,choice=M.profile(form,active.flightSkeleton and'Flight'or'ALS')
 if not active.brolyBaseLocation then local p=active.component:GetPropertyValue('RelativeLocation');active.brolyBaseLocation={X=p.X,Y=p.Y,Z=p.Z}end
 local z=math.max(0,math.min(160,row.reference_pelvis_z-100));local p=active.brolyBaseLocation
 active.component:K2_SetRelativeLocation({X=p.X,Y=p.Y,Z=p.Z+z},false,{},false);active.brolyOffset=z;active.brolyCostume=choice
end
return M
-- Claude 2026-11-12 job 1418b BROLY_UL: BrolyUltraLegendary uses the full-power base order
