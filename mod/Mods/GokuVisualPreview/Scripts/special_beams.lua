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
 for _,n in ipairs(markerRows)do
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
function M.kind(requested)
 local form=M.form();local family=M.family(form)
 if requested=='GalickGun'then return family=='Vegeta'and'GalickGun'or nil end
 if requested=='MouthBeam'then return family=='Broly'and'MouthBeam'or nil end
 return family=='Vegeta'and'FinalFlash'or'Kamehameha'
end
function M.allowed(requested)return requested==nil or M.kind(requested)~=nil end
function M.title(requested)
 return({FinalFlash='FINAL FLASH',GalickGun='GALICK GUN',MouthBeam='MOUTH BEAM',Kamehameha='KAMEHAMEHA'})[M.kind(requested)]or''
end
function M.animation(requested,rig,phase)
 local kind=M.kind(requested);if not kind or kind=='Kamehameha'then return end
 local form=M.form();local set=kind=='FinalFlash'and((require('goku_vegeta_data').donors[form]=='SSB'or form=='VegetaBlue2'or form=='VegetaBlue3')and'FinalFlashBlue'or'FinalFlash')or kind
 local row=D.animations[set]and D.animations[set][rig]and D.animations[set][rig][phase]
 return row
end
function M.visualScale(requested)return M.kind(requested)=='GalickGun'and .5 or 1 end
function M.color(requested)
 local kind=M.kind(requested)
 return({FinalFlash={R=1,G=.78,B=.025},GalickGun={R=.6,G=.025,B=1},MouthBeam={R=.18,G=1,B=.025}})[kind]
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
function M.preload()
 T.preload()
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
function M.mouth(mesh)
 if not valid(mesh)then return end
 local model=prop(mesh,'SkeletalMesh');local path=valid(model)and model:GetFullName():match('(/Game/[^%s]+)');local point=D.mouths[path or'']
 if point then return M.point(mesh:GetSocketTransform(FName('head'),0),point)end
end
function M.sfx(requested,name)local kind=M.kind(requested);return D.sfx[kind]and D.sfx[kind][name]end
return M
