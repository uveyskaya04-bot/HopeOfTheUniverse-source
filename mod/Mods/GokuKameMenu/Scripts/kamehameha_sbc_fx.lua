-- Claude 2026-11-07 job 1401b SBC (user 22:47 'animasyon olarak laser beam var bizim skiller arasinda, normalde kafasindan cikiyor;
-- boyutu %100 sarjda maks 2 kat artacak'): render-only look of Gohan's SPECIAL BEAM CANNON.
--   beam : the game's own Laser Beam skill visual (ProjectileLaser_Child -> Cascade PS_GPBAR_Laser, emitters 'Base Beam' / 'Wispy Beam'
--          at indices 0 / 1 with UserSet source / target) from the fingertips to the beam front; its colours are constant distributions
--          (no colour parameter), so the native laser colour stays; only 'Distortion Radial' is switched off.
--   core : a thin yellow Razul NS_Beam inside the laser (User.ColorEnergy), classic SBC yellow core; skipped when Razul is missing.
--   hit  : NS_Infinite_Impact_1 at the front, purple (spiral colour of the classic SBC).
--   width: x1 at 0 % charge .. x2 at 100 % charge (laser and core), fixed by the charge at release.
-- Claude 2026-11-08 job 1406b SBC_NO_BLAST (user 00:31 'patlamaya sebep olmayacak, o efektler veya krater olmasin'): the purple impact
--   NS_Infinite_Impact_1 (Galick Gun's 'patlama efekti') is not spawned any more (HIT_FX=false); the yellow core's (and the Razul
--   fallback's) impact is stopped and its NS_Beam 'Tip_Burst' emitter switched off (TIP_OFF). The beam has no explosion at all.
-- Same interface as kamehameha_razul / kamehameha_manawave (beam_visual_choice routes it); hit box, damage, Ki, timing stay in the engine.
-- Falls back to the plain Razul beam when PS_GPBAR_Laser is not resident.
local M={PATH='/Game/GoodParticleBeamAndRay/Particles/Beam/PS_GPBAR_Laser',HIT='/Game/Beam_VFX_Pack/VFX/Infinite_Beam_Group/Infinite_Beam_1/NS_Infinite_Impact_1',
 LASER_W=.55,CORE_W=.35,HIT_W=.6,BEAMS={0,1},OFF={'Distortion Radial'},CORE=true,
 YELLOW={R=1,G=.82,B=.15},PURPLE={R=.62,G=.12,B=1},HIT_HDR=4,
 HIT_FX=false,TIP_OFF={'Tip_Burst'}} -- job 1406b
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function vec(x,y,z)return{X=x,Y=y,Z=z}end
local function clamp(v)v=tonumber(v)or 0;if v~=v then return 0 end;return math.max(0,math.min(1,v))end
-- size factor: 1 at 0 % charge, 2 at 100 % charge
function M.size(ratio)return 1+clamp(ratio)end
-- job 1406b: a Razul beam fx table without its impact system and without the NS_Beam tip burst (once per component)
function M.quiet(fx,stopNow)
 if type(fx)~='table'or fx.IsValid then return end
 if fx.hit~=nil then if stopNow then pcall(stopNow,fx.hit)end;fx.hit=nil end
 if valid(fx.comp)and fx.tipOff~=fx.comp then fx.tipOff=fx.comp;for _,n in ipairs(M.TIP_OFF)do pcall(function()fx.comp:SetEmitterEnable(FName(n),false)end)end end
end
local template,hitSystem,retained
function M.template()if valid(template)then return template end;local o=StaticFindObject(M.PATH..'.PS_GPBAR_Laser');if valid(o)then template=o;return o end end
-- game thread, startup (special_beams.preload): load + retain the laser template and the impact system
function M.preload()
 if valid(retained)and valid(template)then return true end
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local objects={}
 for _,row in ipairs({{M.PATH,'ParticleSystem'},{M.HIT,'NiagaraSystem'}})do
  local p,cls=row[1],row[2];local n=p:match('[^/]+$');local o=StaticFindObject(p..'.'..n)
  if not valid(o)and valid(registry)then pcall(function()o=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName(cls)})end)end
  if valid(o)then objects[#objects+1]=o;if cls=='ParticleSystem'then template=o else hitSystem=o end end
 end
 if #objects>0 then pcall(function()local c=StaticFindObject('/Script/Engine.ObjectLibrary');retained=StaticConstructObject(c,c:GetOuter(),FName('GokuSbcFxRetained'),0x80,0,false,false,nil);retained:SetPropertyValue('Objects',objects)end)end
 print('[GokuKameMenu] SBC_FX preload laser='..tostring(valid(template))..' impact='..tostring(valid(hitSystem))..'\n')
 return valid(template)
end
function M.new(log,options)
 options=options or{}
 local razul=require('kamehameha_razul')
 local fallback=razul.new(log,options)
 -- thin yellow core: Razul beam with a visual factor that turns its own growth curve (.12 + .88 x charge) into x1 .. x2
 local cur=0
 local core=razul.new(log,{color=function()return M.YELLOW end,visualScale=function()return M.CORE_W*M.size(cur)/(razul.BEAM_FULL_SCALE*(razul.MIN_FRACTION+(1-razul.MIN_FRACTION)*clamp(cur)))end})
 local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
 local r={form=fallback.form,color=fallback.color,orbScale=fallback.orbScale,startCharge=fallback.startCharge,updateCharge=fallback.updateCharge,stopNow=fallback.stopNow}
 local reported
 local function own()
  local ok=valid(gameplay)and valid(M.template())
  if reported~=ok then reported=ok;log(ok and'SBC_FX ready (native Laser Beam PS_GPBAR_Laser + yellow core)'or'SBC_FX PS_GPBAR_Laser not resident; Razul fallback')end
  return ok
 end
 function r.available()return own()or fallback.available()end
 function r.beamScale(ratio)return M.LASER_W*M.size(ratio)end
 local function place(fx,start,direction,rotation,length,ratio)
  local front=vec(start.X+direction.X*length,start.Y+direction.Y*length,start.Z+direction.Z*length)
  local w=r.beamScale(ratio)
  pcall(function()fx.laser:K2_SetWorldLocationAndRotation(start,rotation,false,{},true)end)
  pcall(function()fx.laser:SetWorldScale3D(vec(1,w,w))end)
  for _,e in ipairs(M.BEAMS)do
   pcall(function()fx.laser:SetBeamSourcePoint(e,start,0)end)
   pcall(function()fx.laser:SetBeamTargetPoint(e,front,0)end)
   pcall(function()fx.laser:SetBeamEndPoint(e,front)end)
  end
  if valid(fx.hit)then local h=M.HIT_W*M.size(ratio)
   pcall(function()fx.hit:K2_SetWorldLocationAndRotation(front,rotation,false,{},true)end)
   pcall(function()fx.hit:SetWorldScale3D(vec(h,h,h))end)
   local c=M.PURPLE;for _,n in ipairs({'User.Color','Color'})do pcall(function()fx.hit:SetVariableLinearColor(FName(n),{R=c.R*M.HIT_HDR,G=c.G*M.HIT_HDR,B=c.B*M.HIT_HDR,A=1})end)end
  end
  return front,w
 end
 function r.startBeam(world,actor,start,direction,rotation,ratio)
  if not own()then local z=fallback.startBeam(world,actor,start,direction,rotation,ratio);pcall(M.quiet,z,fallback.stopNow);return{razul=z}end -- job 1406b
  local fx={ratio=clamp(ratio)}
  fx.laser=gameplay:SpawnEmitterAtLocation(world,M.template(),start,rotation,vec(1,1,1),false,0,false)
  assert(valid(fx.laser),'PS_GPBAR_Laser spawn failed')
  for _,n in ipairs(M.OFF)do pcall(function()fx.laser:SetEmitterEnable(FName(n),false)end)end
  pcall(function()fx.laser:SetPropertyValue('bAutoDestroy',false)end)
  if M.HIT_FX and valid(niagara)then -- job 1406b: no impact FX
   local hs=valid(hitSystem)and hitSystem or StaticFindObject(M.HIT..'.NS_Infinite_Impact_1')
   if valid(hs)then pcall(function()fx.hit=niagara:SpawnSystemAtLocation(world,hs,start,rotation,vec(1,1,1),false,false,0,true)end)end
  end
  local _,w=place(fx,start,direction,rotation,1,ratio)
  pcall(function()fx.laser:Activate(true)end)
  for _,n in ipairs(M.OFF)do pcall(function()fx.laser:SetEmitterEnable(FName(n),false)end)end
  if valid(fx.hit)then pcall(function()fx.hit:Activate(true)end)end
  if M.CORE then cur=fx.ratio;local ok,c=pcall(core.startBeam,world,actor,start,direction,rotation,fx.ratio);if ok and c then fx.core=c;pcall(M.quiet,c,fallback.stopNow)elseif not ok then log('SBC_FX core skipped: '..tostring(c))end end
  log(string.format('SBC_FX laser started charge=%.0f%% width x%.2f (x%.2f of the 0%% width)',fx.ratio*100,w,M.size(fx.ratio)))
  return fx
 end
 function r.updateBeam(fx,actor,start,direction,rotation,length,ratio)
  if type(fx)~='table'then return false end
  if fx.razul then local alive=fallback.updateBeam(fx.razul,actor,start,direction,rotation,length,ratio);pcall(M.quiet,fx.razul,fallback.stopNow);return alive end -- job 1406b
  if not valid(fx.laser)then return false end
  place(fx,start,direction,rotation,length,fx.ratio)
  if fx.core then cur=fx.ratio;local ok,alive=pcall(core.updateBeam,fx.core,actor,start,direction,rotation,length,fx.ratio);if not ok or alive==false then pcall(core.stop,fx.core);fx.core=nil else pcall(M.quiet,fx.core,fallback.stopNow)end end -- job 1406b
  return true
 end
 function r.stop(fx)
  if type(fx)~='table'or fx.IsValid then return fallback.stop(fx)end
  if fx.razul then return fallback.stop(fx.razul)end
  if fx.core then pcall(core.stop,fx.core);fx.core=nil end
  if valid(fx.laser)then pcall(function()fx.laser:DeactivateImmediate()end);pcall(function()fx.laser:K2_DestroyComponent(fx.laser:GetOwner())end)end
  if valid(fx.hit)then fallback.stopNow(fx.hit)end
  fx.laser=nil;fx.hit=nil
 end
 return r
end
return M
