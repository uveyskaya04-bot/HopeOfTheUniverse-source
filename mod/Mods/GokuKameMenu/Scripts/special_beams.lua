-- Shared source-authored beam clips, voice pools and exact mesh mouth anchors.
local D=require('special_beam_data');local T=require('beam_tuning');local M={data=D};local retained,selected,selectedMarker,nextScan=nil,nil,nil,0
local markerRows,markers={},{}
for _,r in ipairs(require('goku_broly_data').forms)do markerRows[#markerRows+1]=r.name end
for _,r in ipairs(require('goku_vegeta_data').forms)do markerRows[#markerRows+1]=r.name end
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);return ok and v or nil end
function M.invalidate()selected=nil;selectedMarker=nil;nextScan=0 end
function M.form()
 if valid(selectedMarker)and prop(selectedMarker,'bIsFullyLoaded')==true then return selected end
 if selected then nextScan=0 end
 if os.clock()<nextScan then return'Base'end
 nextScan=os.clock()+.1;selected=nil;selectedMarker=nil
 for i=1,#markerRows do local n=markerRows[i] -- CLAUDE 2553 FORM_SCAN: numeric loop (18:17 'bad argument #2 to for iterator' stopped a Kamehameha)
  local o=markers[n]
  if o==nil then o=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuPowerForm'..n);markers[n]=valid(o)and o or false end
  if valid(o)and prop(o,'bIsFullyLoaded')==true then selected=n;selectedMarker=o;return n end
 end
 return'Base'
end
function M.family(form)
 if form:find('^VegetaMini')then return'MiniVegeta'end
 -- Claude 2026-11-02: Gogeta / Vegito use the Goku beam set
 if form:find('^VegetaGogeta')or form:find('^VegetaVegito')then return'Goku'end
 if form:find('^VegetaGohan')then return'Goku'end -- Claude 2026-10-31: GOHAN_SKILLS adult Gohan uses the Goku beam set (Kamehameha)
 if form:find('^VegetaTrunks')then return'Vegeta'end -- Claude 2026-10-30: TRUNKS_SKILLS Trunks uses Final Flash + Galick Gun
 if form:find('^Vegeta')then return'Vegeta'end
 if form:find('^Broly')then return'Broly'end
 return'Goku'
end
-- Claude 2026-10-29 (user 10:09): with Broly the Kamehameha slot becomes GIGANTIC CANNON (DBSZ Broly SSJ 0554 actSPM1,
-- source clips A_0554_S_BST_a001_ry1_*, owned /Game/GokuSkills30); without that package Broly keeps the Kamehameha.
M.skills30=false
-- Claude 2026-11-03 (user 08:11): Vegito's Kamehameha slot is FINAL KAMEHAMEHA (DBSZ Vegito ult A_0100_0x_T_UDM_a001, Blue forms
-- use the 02 clips); Gogeta keeps a normal KAMEHAMEHA (DBSZ A_0110_S_BST_a001) and its second slot is BIG BANG KAMEHAMEHA
-- (DBSZ Gogeta ult A_0110_00_T_UDM_a001). Clips live in ZZ_GokuFusionSkills_P (/Game/GokuFusionSkills); without it nothing changes.
M.fusionSkills=false
local function fusionSlot(requested)
 if not M.fusionSkills then return end
 local form=M.form()
 if form:find('^VegetaVegito')then if requested==nil then return'FinalKamehameha'end;return end
 if form:find('^VegetaGogeta')then if requested==nil then return'GogetaKamehameha'end;if requested=='GalickGun'then return'BigBang'end end
end
M.fusionSlot=fusionSlot
-- Claude 2026-11-07 job 1401b SBC (user 22:47 'Gohan'a special beam cannon'): Gohan's SPECIAL BEAM CANNON (Makankosappo). The Gohan family
--  (VegetaGohan*) gets a second beam card like Vegeta's Galick Gun (Kamehameha stays). Pose: DBSZ Gohan 0032_31 SPM2 'Special Beam Cannon'
--  A_0032_31_S_BST_a002_ry2_* (our ALS / Flight retargets, ZZ_GokuEnergySupers_P /Game/GokuEnergySupers/Animations); hold = its charge loop
--  2CG1 (two fingers on the forehead); clips missing -> Galick Gun pose. Damage / Ki / explosion / range = Galick Gun (x1: 50..5000 x Spirit by
--  charge, >=75 % locked endless front); it ignores every damage reduction (kamehameha_mana pierce). Beam from the fingertips (finger bone ->
--  hand_r -> forehead point), native Laser Beam look (kamehameha_sbc_fx), width x1 at 0 % .. x2 at 100 %. Off: Mods/GokuKameMenu/sbc.txt = off.
M.SBC_FILE='Mods/GokuKameMenu/sbc.txt'
local sbcCache,sbcAt=nil,-1e9
function M.sbcOn()local now=os.clock();if sbcCache~=nil and now-sbcAt<1 and now>=sbcAt then return sbcCache end;sbcAt=now;local v;pcall(function()local fh=io.open(M.SBC_FILE,'r');if fh then v=fh:read('*l');fh:close()end end);sbcCache=not(type(v)=='string'and v:match('^%s*off')~=nil);return sbcCache end
function M.setSbc(on)sbcCache=on==true;sbcAt=os.clock();pcall(function()local fh=io.open(M.SBC_FILE,'w');if fh then fh:write(on and'on'or'off');fh:close()end end);return sbcCache end
function M.isGohan(form)form=form or M.form();return type(form)=='string'and form:find('^VegetaGohan')~=nil end
M.SBC_PREFIX='A_0032_31_S_BST_a002_ry2_';M.energySkills=false
local SBC_CLIP={intro='1IN1',charge='2CG1',hold='2CG1',fire='3HT1',fireLoop='4LP1',ending='6OT2'}
local SBC_LOOP={hold=true,fireLoop=true};local sbcRows={ALS={},Flight={}};local sbcFallbackLogged
local function sbcRow(rig,phase)
 local suffix=SBC_CLIP[phase];if not suffix or not sbcRows[rig]then return end
 local row=sbcRows[rig][phase];if row then return row end
 local name=M.SBC_PREFIX..suffix;local path='/Game/GokuEnergySupers/Animations/'..rig..'/'..name
 local a=StaticFindObject(path..'.'..name)
 if not valid(a)then -- closest existing one-beam pose: Galick Gun (not cached, the clip may still load)
  local g=D.animations.GalickGun and D.animations.GalickGun[rig]and D.animations.GalickGun[rig][phase]
  if g and not sbcFallbackLogged then sbcFallbackLogged=true;print('[GokuKameMenu] SBC clip '..name..' missing - Galick Gun pose\n')end
  return g
 end
 local ok,len=pcall(function()return a:GetPlayLength()end)
 row={path=path,seconds=(ok and type(len)=='number'and len>0)and len or 1,loop=SBC_LOOP[phase]==true};sbcRows[rig][phase]=row;return row
end
M.sbcRow=sbcRow
local esRetained
function M.preloadEnergy()
 -- the ten SBC clips (ALS + Flight) are loaded once at start and kept by an owned ObjectLibrary; missing pak -> Galick pose
 if valid(esRetained)then return M.energySkills end
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');local objects={}
 for _,rig in ipairs({'ALS','Flight'})do for _,sfx in ipairs({'1IN1','2CG1','3HT1','4LP1','6OT2'})do
  local n=M.SBC_PREFIX..sfx;local p='/Game/GokuEnergySupers/Animations/'..rig..'/'..n;local o=StaticFindObject(p..'.'..n)
  if not valid(o)and valid(registry)then pcall(function()o=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuEnergySupers/Animations/'..rig),AssetName=FName(n),AssetClass=FName('AnimSequence')})end)end
  if valid(o)then objects[#objects+1]=o end
 end end
 if #objects>0 then local cls=StaticFindObject('/Script/Engine.ObjectLibrary');esRetained=StaticConstructObject(cls,cls:GetOuter(),FName('GokuSbcClipsRetained'),0x80,0,false,false,nil);esRetained:SetPropertyValue('Objects',objects)end
 M.energySkills=#objects==10;print('[GokuKameMenu] SBC clips '..#objects..'/10'..(M.energySkills and''or' - Galick Gun pose for the missing ones')..'\n');return M.energySkills
end
-- fingertip origin: first finger bone of the rendered body, else hand_r, else a head-local point in front of the forehead
M.SBC_BONES={'index_03_r','middle_03_r','index_02_r','index_01_r','hand_r'};M.SBC_HEAD={12,16,0}
local sbcBones={}
function M.sbcSocket(mesh)
 local head={X=M.SBC_HEAD[1],Y=M.SBC_HEAD[2],Z=M.SBC_HEAD[3]}
 if not valid(mesh)then return'head',head end
 local key='?';pcall(function()key=mesh:GetPropertyValue('SkeletalMesh'):GetFullName()end)
 local b=sbcBones[key]
 if b==nil then b=false;for _,n in ipairs(M.SBC_BONES)do local ok,yes=pcall(function()return mesh:DoesSocketExist(FName(n))end);if ok and yes==true then b=n;break end end;sbcBones[key]=b end
 if b then return b,{X=0,Y=0,Z=0}end
 return'head',head
end
function M.sbcPoint(mesh)
 if not valid(mesh)then return end
 local s,off=M.sbcSocket(mesh)
 local ok,p=pcall(function()if s=='head'then return M.point(mesh:GetSocketTransform(FName('head'),0),{off.X,off.Y,off.Z})end;return mesh:GetSocketLocation(FName(s))end)
 if not ok or not p then return end
 local okx,v=pcall(function()return{X=p.X,Y=p.Y,Z=p.Z}end);if okx and type(v.X)=='number'and type(v.Y)=='number'and type(v.Z)=='number'then return v end
end
local ULT={intro='0DEM',charge='ChargeHold',hold='ChargeHold',fire='3HT1',fireLoop='4LP1',ending='6OT2'}
local BST={intro='1IN1',charge='2CG1',hold='ChargeHold',fire='3HT1',fireLoop='4LP1',ending='6OT2'}
local fsRows={}
local function fusionRow(slot,rig,phase)
 local prefix,map
 if slot=='FinalKamehameha'then local form=M.form();map=ULT;prefix=(form:find('Blue')or form:find('SSBE'))and'A_0100_02_T_UDM_a001_ry1_'or'A_0100_00_T_UDM_a001_ry1_'
 elseif slot=='BigBang'then map=ULT;prefix='A_0110_00_T_UDM_a001_ry1_'
 else map=BST;prefix='A_0110_S_BST_a001_ry1_'end
 local suffix=map[phase];if not suffix or(rig~='ALS'and rig~='Flight')then return end
 local key=prefix..suffix..rig..phase;local row=fsRows[key];if row then return row end
 local name=prefix..suffix;local path='/Game/GokuFusionSkills/Animations/'..rig..'/'..name
 local a=StaticFindObject(path..'.'..name);if not valid(a)then return end
 local ok,len=pcall(function()return a:GetPlayLength()end)
 row={path=path,seconds=(ok and type(len)=='number'and len>0)and len or 1,loop=(phase=='hold'or phase=='fireLoop')};fsRows[key]=row;return row
end
function M.kind(requested)
 if fusionSlot(requested)then return'Kamehameha'end
 local form=M.form();local family=M.family(form)
 if requested=='GalickGun'then return family=='Vegeta'and'GalickGun'or nil end
 if requested=='MouthBeam'then return family=='Broly'and'MouthBeam'or nil end
 if requested=='SpecialBeamCannon'then return M.isGohan(form)and M.sbcOn()and'SpecialBeamCannon'or nil end -- job 1401b SBC: Gohan family only
 if family=='Broly'and M.skills30 then return'GiganticCannon'end
 return family=='Vegeta'and'FinalFlash'or'Kamehameha'
end
function M.allowed(requested)return requested==nil or M.kind(requested)~=nil end
function M.title(requested)
 local fs=fusionSlot(requested);if fs then return({FinalKamehameha='FINAL KAMEHAMEHA',GogetaKamehameha='KAMEHAMEHA',BigBang='BIG BANG KAMEHAMEHA'})[fs]end
 return({FinalFlash='FINAL FLASH',GalickGun='GALICK GUN',MouthBeam='MOUTH BEAM',Kamehameha='KAMEHAMEHA',GiganticCannon='GIGANTIC CANNON',SpecialBeamCannon='SPECIAL BEAM CANNON'})[M.kind(requested)]or'' -- job 1401b
end
local GC={intro='1IN1',charge='2CG1',hold='ChargeHold',fire='3HT1',fireLoop='4LP1',ending='6OT2'}
local GC_LOOP={hold=true,fireLoop=true};local gcRows={ALS={},Flight={}}
local function giganticRow(rig,phase)
 local suffix=GC[phase];if not suffix or not gcRows[rig]then return end
 local row=gcRows[rig][phase];if row then return row end
 local name='A_0554_S_BST_a001_ry1_'..suffix;local path='/Game/GokuSkills30/Animations/'..rig..'/'..name
 local a=StaticFindObject(path..'.'..name);if not valid(a)then return end
 local ok,len=pcall(function()return a:GetPlayLength()end)
 row={path=path,seconds=(ok and type(len)=='number'and len>0)and len or 1,loop=GC_LOOP[phase]==true};gcRows[rig][phase]=row;return row
end
function M.animation(requested,rig,phase)
 local fs=fusionSlot(requested);if fs then return fusionRow(fs,rig,phase)end
 local kind=M.kind(requested);if not kind or kind=='Kamehameha'then return end
 if kind=='GiganticCannon'then return giganticRow(rig,phase)end
 if kind=='SpecialBeamCannon'then return sbcRow(rig,phase)end -- job 1401b
 local form=M.form();local set=kind=='FinalFlash'and((require('goku_vegeta_data').donors[form]=='SSB'or form=='VegetaBlue2'or form=='VegetaBlue3')and'FinalFlashBlue'or'FinalFlash')or kind
 local row=D.animations[set]and D.animations[set][rig]and D.animations[set][rig][phase]
 return row
end
-- Claude 2026-11-04 job 751 (user 23:05 MOUTH_AS_GALICK): Broly's Mouth Beam behaves exactly like Vegeta's Galick Gun (beam look,
-- colour, scale, Ki, explosion, SFX, charge sparks, early beam); only Broly's own pose (mouth clips) and shouts stay.
local function galickLike(kind)return kind=='GalickGun'or kind=='MouthBeam'end
M.galickLike=galickLike
local FS_SCALE={FinalKamehameha={visual=1.25,damage=3,ki=2,explosion=1.5},BigBang={visual=1.4,damage=4,ki=2.5,explosion=2}}
local function fsScale(requested,key)local fs=fusionSlot(requested);local row=fs and FS_SCALE[fs];return row and row[key]end
function M.visualScale(requested)local x=fsScale(requested,'visual');if x then return x end;return galickLike(M.kind(requested))and .5 or 1 end
-- Claude 2026-10-29 (user 10:09): Final Flash hits 5x a Kamehameha and drains 5x the Ki.
function M.damageScale(requested)local x=fsScale(requested,'damage');if x then return x end;return M.kind(requested)=='FinalFlash'and 5 or 1 end
function M.kiScale(requested)local x=fsScale(requested,'ki');if x then return x end;local kind=M.kind(requested);return kind=='FinalFlash'and 3.5 or galickLike(kind)and .5 or 1 end
function M.explosionScale(requested)local x=fsScale(requested,'explosion');if x then return x end;return galickLike(M.kind(requested))and .1 or 1 end
function M.sfxScale(requested)return M.kind(requested)~='Kamehameha'and 2 or 1 end
-- Claude 2026-10-29: Galick Gun draws the native Mana Wave (ProjectileBeamBlast NS_Ray_5) instead of Razul's beam.
function M.twoHands(requested)return M.kind(requested)=='GiganticCannon'end
function M.style(requested)return galickLike(M.kind(requested))and'manawave'or'razul'end
function M.color(requested)
 local kind=M.kind(requested)
 return({FinalFlash={R=1,G=.78,B=.025},GalickGun={R=.6,G=.025,B=1},MouthBeam={R=.22,G=1,B=.08},GiganticCannon={R=.22,G=1,B=.08}})[kind] -- Claude 2026-11-21 job 2137 MOUTH_GREEN (user: Broly's Mouth Beam green, the Gigantic Cannon green, every form): only the colour; the rest stays Galick-like (job 751). Every Mouth Beam colour (beam, charge orb / sparks, Mana Wave look + sphere, NS_Infinite_Impact_1, early beam) reads M.color; was {R=.6,G=.025,B=1}
end
local fixRetained
local function preloadFix()
 -- Claude 2026-10-29: owned static charge holds + user Galick SFX (ZZ_GokuBeamHoldFix_P).
 if valid(fixRetained)then return true end
 local p='/Game/GokuBeamHoldFix/Runtime/GokuBeamHoldFixLibrary';local n='GokuBeamHoldFixLibrary';local source=StaticFindObject(p..'.'..n)
 if not valid(source)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');assert(valid(registry),'Beam fix asset registry unavailable')
  source=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuBeamHoldFix/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(source),'Beam hold fix library unavailable');fixRetained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('BeamHoldFixRetained'),0x80,0,false,false,source);assert(valid(fixRetained));return true
end
local s30Retained
local function preload30()
 -- Claude 2026-10-29: owned Gigantic Cannon clips + hexagon skill cards (ZZ_GokuSkills30_P); optional.
 if valid(s30Retained)then M.skills30=true;return true end
 local p='/Game/GokuSkills30/Runtime/GokuSkills30Library';local n='GokuSkills30Library';local source=StaticFindObject(p..'.'..n)
 if not valid(source)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  if valid(registry)then pcall(function()source=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuSkills30/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})end)end
 end
 if not valid(source)then return false end
 s30Retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuSkills30Retained'),0x80,0,false,false,source)
 M.skills30=valid(s30Retained)and valid(StaticFindObject('/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_ChargeHold.A_0554_S_BST_a001_ry1_ChargeHold'));return M.skills30
end
M.preload30=preload30
local fsRetained
local function preloadFusion()
 -- Claude 2026-11-03: owned Vegito/Gogeta Kamehameha clips (ZZ_GokuFusionSkills_P); optional.
 if valid(fsRetained)then M.fusionSkills=true;return true end
 local p='/Game/GokuFusionSkills/Runtime/GokuFusionSkillsLibrary';local n='GokuFusionSkillsLibrary';local source=StaticFindObject(p..'.'..n)
 if not valid(source)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  if valid(registry)then pcall(function()source=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuFusionSkills/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})end)end
 end
 if not valid(source)then return false end
 fsRetained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuFusionSkillsRetained'),0x80,0,false,false,source)
 local h='A_0110_00_T_UDM_a001_ry1_ChargeHold'
 M.fusionSkills=valid(fsRetained)and valid(StaticFindObject('/Game/GokuFusionSkills/Animations/ALS/'..h..'.'..h));return M.fusionSkills
end
M.preloadFusion=preloadFusion
function M.texture(name)
 local path='/Game/GokuSkills30/UI/'..name..'.'..name;local t=StaticFindObject(path)
 return valid(t)and t or nil
end
function M.hex(requested)return({FinalFlash='T_Hex_FinalFlash',GalickGun='T_Hex_GalickGun',MouthBeam='T_Hex_MouthBeam',Kamehameha='T_Hex_Kamehameha',GiganticCannon='T_Hex_GiganticCannon'})[M.kind(requested)or'']end
function M.preload()
 T.preload()
 pcall(preload30)
 pcall(preloadFusion)
 pcall(M.preloadEnergy) -- job 1401b SBC clips
 pcall(function()require('kamehameha_sbc_fx').preload()end) -- job 1401b SBC laser look
 if valid(retained)then return preloadFix()end
 local p='/Game/GokuBeamSpecials/Runtime/GokuBeamSpecialsLibrary';local n='GokuBeamSpecialsLibrary';local source=StaticFindObject(p..'.'..n)
 if not valid(source)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');assert(valid(registry),'Beam asset registry unavailable')
  source=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuBeamSpecials/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(source),'Beam source library unavailable');retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('BeamSpecialsRetained'),0x80,0,false,false,source);assert(valid(retained));return preloadFix()
end
function M.isClip(id)return type(id)=='string'and (id:find('^BS_')~=nil or id:find('^BST_')~=nil) end
function M.path(id)return(id:find('^BST_')and'/Game/GokuBeamTuning/Voice/'or'/Game/GokuBeamSpecials/Voice/')..(id:match('^BST_(%u%u)_')or id:match('^BS_(%u%u)_')or'US')..'/'..id..'.'..id end
function M.battlePool(variant,cat,lang)
 if cat~='combatStart'and cat~='combatEnd'then return end
 if type(variant)~='string'or variant:find('^B')or variant:find('^R')then return end
 local bank=D.voices[lang or'US']or{};local row=bank[variant];local pool=row and row[cat]
 if pool and #pool>0 then return pool end
 if variant:find('^V008')or variant:find('^V0032')or variant:find('^V3000')or variant:find('^V0110')or variant:find('^V0100')or variant:find('^V09[012]')then return end -- Claude 2026-10-29: Trunks uses its own combat lines (voice_categories); job 1345: Kale / Caulifla / Kefla too
 local fallback=variant:find('^V')and'V002060'or'00';return bank[fallback]and bank[fallback][cat]
end
function M.voice(requested,lang,phase)
 if phase~='fire'and phase~='charge'then return end
 local kind=M.kind(requested);local v=require('goku_vegeta_data').voice_variants[M.form()];local cat
 if type(v)=='string'and(v:find('^V008')or v:find('^V0032')or v:find('^V3000')or v:find('^V0110')or v:find('^V0100')or v:find('^V09[012]'))then return end -- Claude 2026-10-30: TRUNKS_NO_VEGETA_SHOUT no Vegeta voice from Trunks; job 1345: nor from Kale / Caulifla / Kefla (kamehameha_audio plays their own)
 if kind=='FinalFlash'then cat='finalFlash';v=({V002061='V002032',V310003='V002032'})[v]or v
 elseif kind=='GalickGun'then cat='galickGun';if v~='V002061'and v~='V002063'then v='V002060'end
 elseif kind=='MouthBeam'then cat=phase=='charge'and'mouthCharge'or'mouthFire';v='R2'
 else return end
 if kind=='FinalFlash'or kind=='GalickGun'then local bank=T.voices[lang or'US'];local words=bank and bank[v]and bank[v][kind];if not words and bank then local fallback=kind=='FinalFlash'and'V002032'or'V002060';words=bank[fallback]and bank[fallback][kind]end;return words and words[phase]end
 if kind~='MouthBeam'and phase~='fire'then return end
 local row=(D.voices[lang or'US']or{})[v];local pool=row and row[cat]
 return pool and pool[1]
end
function M.point(transform,localPoint)
 local q,t=transform.Rotation,transform.Translation;local scale=transform.Scale3D or{X=1,Y=1,Z=1};local x,y,z=localPoint[1]*scale.X,localPoint[2]*scale.Y,localPoint[3]*scale.Z
 local ux,uy,uz=2*(q.Y*z-q.Z*y),2*(q.Z*x-q.X*z),2*(q.X*y-q.Y*x)
 return{X=t.X+x+q.W*ux+q.Y*uz-q.Z*uy,Y=t.Y+y+q.W*uy+q.Z*ux-q.X*uz,Z=t.Z+z+q.W*uz+q.X*uy-q.Y*ux}
end
-- Claude 2026-10-29 (user 10:09 'mouth beam secilemiyor'): the native menu shows the ORIGINAL body (appearance is
-- reverted while the menu is open) and costumes outside the 108 measured meshes have no row, so the strict lookup
-- refused selection. Measured point when known, else the median measured Broly head-local mouth point.
M.MOUTH_FALLBACK={-3.0579801989321664,11.14410549637703,0.010291164998031732}
function M.mouthPoint(mesh)
 if not valid(mesh)then return M.MOUTH_FALLBACK end
 local model=prop(mesh,'SkeletalMesh');local path=valid(model)and model:GetFullName():match('(/Game/[^%s]+)');return D.mouths[path or'']or M.MOUTH_FALLBACK
end
function M.mouth(mesh)
 if not valid(mesh)then return end
 return M.point(mesh:GetSocketTransform(FName('head'),0),M.mouthPoint(mesh))
end
function M.sfx(requested,name)local kind=M.kind(requested);if kind=='GiganticCannon'then kind='FinalFlash'end;if kind=='MouthBeam'then kind='GalickGun'end;return D.sfx[kind]and D.sfx[kind][name]end
-- job 1401b SBC: Galick Gun numbers (damage x1, Ki x.5, explosion x.1, SFX gain x2), small yellow charge orb (x.35), the generic SZ beam SFX
--  (Final Flash set), Final Flash hexagon, pierce flag for kamehameha_mana, early beam like the Galick Gun
do
 local vs0,ds0,ks0,es0,st0,co0,hx0,sf0=M.visualScale,M.damageScale,M.kiScale,M.explosionScale,M.style,M.color,M.hex,M.sfx
 local function sbc(r)return r=='SpecialBeamCannon'and M.kind(r)=='SpecialBeamCannon'end
 function M.visualScale(r)if sbc(r)then return .35 end;return vs0(r)end
 function M.damageScale(r)if sbc(r)then return 1 end;return ds0(r)end -- = Galick Gun (x1, the Kamehameha base)
 function M.kiScale(r)if sbc(r)then return .5 end;return ks0(r)end
 function M.explosionScale(r)if sbc(r)then return .1 end;return es0(r)end
 function M.style(r)if sbc(r)then return'sbc'end;return st0(r)end
 function M.color(r)if sbc(r)then return{R=1,G=.82,B=.15}end;return co0(r)end
 function M.hex(r)if sbc(r)then return'T_Hex_FinalFlash'end;return hx0(r)end
 function M.sfx(r,name)if sbc(r)then return D.sfx.FinalFlash and D.sfx.FinalFlash[name]end;return sf0(r,name)end
 function M.pierce(r)if sbc(r)then return{pierce=true}end end
 -- Claude 2026-11-08 job 1406b SBC_NO_BLAST (user 00:31 'special beam cannon patlamaya sebep olmayacak, o efektler veya krater olmasin'):
 --  a piercing beam - no release explosion (FX / shock sphere / crater / city destruction / area damage) and no terrain drilling
 function M.noBlast(r)return r=='SpecialBeamCannon'end
 function M.earlyKind(kind)return galickLike(kind)or kind=='SpecialBeamCannon'end
end
return M
