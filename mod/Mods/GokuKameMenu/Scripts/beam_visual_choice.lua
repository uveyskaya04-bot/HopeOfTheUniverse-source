-- Render-only routing. Damage, range, Ki, charge lifecycle and source pose stay in the engine.
local M={FILE='Mods/GokuKameMenu/beam_visual_choice.txt'}
local choice={Kamehameha='razul',FinalFlash='razul',GiganticCannon='razul',MouthBeam='razul',GalickGun='mana'} -- Claude 2026-10-30: GALICK_CHOICE (mana = previous Galick look)
local DEFAULT={};for k,v in pairs(choice)do DEFAULT[k]=v end -- job 1434b SETTINGS_AUDIT: defaults for M.reload (MODU SIFIRLA)
function M.reload()for k,v in pairs(DEFAULT)do choice[k]=v end;local ok,f=pcall(io.open,M.FILE,'r');if ok and f then for line in f:lines()do local k,v=line:match('^(%w+)=(%w+)$');if choice[k]and(v=='mana'or v=='razul')then choice[k]=v end end;f:close()end end
M.reload()
-- Claude 2026-11-04 job 751 MOUTH_AS_GALICK: Mouth Beam follows the GALICK ISIN choice (default MANA WAVE, the Galick look).
local function key(kind)return kind=='MouthBeam'and'GalickGun'or kind end
function M.supported(kind)return choice[key(kind)]~=nil end
function M.get(kind)return choice[key(kind)]or'razul'end
function M.toggle(kind)
 if not M.supported(kind)then return end
 choice[kind]=choice[kind]=='mana'and'razul'or'mana'
 local ok,f=pcall(io.open,M.FILE,'w');if ok and f then for _,k in ipairs({'Kamehameha','FinalFlash','GiganticCannon','MouthBeam','GalickGun'})do f:write(k..'='..choice[k]..'\n')end;f:close()end
 return choice[kind]
end
local retained
local function valid(o)return o and o:IsValid()end
function M.preload()
 if valid(retained)then return end
 local objects={};local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 for _,p in ipairs({'/Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Energy_1','/Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Ray_5','/Game/Beam_VFX_Pack/VFX/Infinite_Beam_Group/Infinite_Beam_1/NS_Infinite_Impact_1'})do
  local n=p:match('[^/]+$');local o=StaticFindObject(p..'.'..n)
  if not valid(o)then o=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName('NiagaraSystem')})end
  assert(valid(o),'Beam visual unavailable: '..p);objects[#objects+1]=o
 end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary');retained=StaticConstructObject(cls,cls:GetOuter(),FName('BeamVisualChoiceRetained'),0x80,0,false,false,nil);retained:SetPropertyValue('Objects',objects)
end
-- job 1740 MANAWAVE_SPHERE: with the MANA WAVE look the charge also carries the mana renderer's white NS_Energy_1 sphere (size = beam
--  scale the charge would fire x SPHERE_K); the charge token becomes {visualChoiceCharge, orb, renderer, sphere}, stopped by r.stop.
--  RAZUL look and Special Beam Cannon unchanged (the plain native orb token).
function M.new(log,options,fxOptions)
 local special=require('special_beams');local native=require('kamehameha_razul').new(log,fxOptions)
 local opt={};for k,v in pairs(fxOptions)do opt[k]=v end;opt.matchRazulScale=true
 local mana=require('kamehameha_manawave').new(log,opt)
 -- Claude 2026-10-30: Galick keeps its own native-scale Mana Wave (no Razul scale match), exactly the previous Galick look.
 local galickMana=(options.mode=='GalickGun'or options.mode=='MouthBeam')and require('kamehameha_manawave').new(log,fxOptions)or mana
 local sbcFx=options.mode=='SpecialBeamCannon'and require('kamehameha_sbc_fx').new(log,fxOptions)or nil -- job 1401b SBC: native Laser Beam look
 local function selected()if sbcFx and special.kind(options.mode)=='SpecialBeamCannon'then return sbcFx end;if M.get(special.kind(options.mode))~='mana'then return native end;return((options.mode=='GalickGun'and special.kind(options.mode)=='GalickGun')or special.kind(options.mode)=='MouthBeam')and galickMana or mana end -- Claude 2026-11-03 (user 09:05): Gogeta BIG BANG in the Galick slot uses the Kamehameha beam, not the Galick look
 local r={form=native.form,color=native.color,orbScale=native.orbScale,startCharge=native.startCharge,updateCharge=native.updateCharge,stopNow=native.stopNow}
 function r.isMana()if special.kind(options.mode)=='SpecialBeamCannon'then return M.get('GalickGun')=='mana'end;return M.supported(special.kind(options.mode))and M.get(special.kind(options.mode))=='mana'end -- job 1401b: SBC range = Galick's (MANA WAVE look: x2.5 under 75 %)
 function r.available()return selected().available()end
 function r.beamScale(ratio)return selected().beamScale(ratio)end
 local okAB,AB=pcall(require,'kame_ab');if not okAB or type(AB)~='table'then AB={on=function()return true end,get=function()return nil end}end -- job 1860 KAME_AB
 function r.startCharge(mesh,actor) -- job 1740
  if not AB.on('sphere')then return native.startCharge(mesh,actor)end -- job 1860 KAME_AB sphere=off: exactly the pre-1740 charge call
  local orb=native.startCharge(mesh,actor)
  local renderer=selected()
  if renderer==native or renderer==sbcFx or type(renderer.startChargeSphere)~='function'then return orb end
  local ok,s=pcall(renderer.startChargeSphere,mesh,actor)
  if not ok or not s then return orb end
  return{visualChoiceCharge=true,orb=orb,renderer=renderer,sphere=s}
 end
 function r.updateCharge(c,actor,ratio) -- job 1740
  if type(c)=='table'and rawget(c,'visualChoiceCharge')then pcall(c.renderer.updateChargeSphere,c.sphere,actor,ratio);return native.updateCharge(c.orb,actor,ratio)end
  return native.updateCharge(c,actor,ratio)
 end
 function r.startBeam(...)
  local renderer=selected();local token=renderer.startBeam(...);return{visualChoice=true,renderer=renderer,token=token}
 end
 function r.updateBeam(t,...)if not t or not t.visualChoice then return false end;return t.renderer.updateBeam(t.token,...)end
 function r.stop(t)if type(t)=='table'and rawget(t,'visualChoiceCharge')then pcall(t.renderer.stopSphere,t.sphere);return native.stop(t.orb)end;if type(t)=='table'and t.visualChoice then return t.renderer.stop(t.token)end;return native.stop(t)end
 return r
end
return M
