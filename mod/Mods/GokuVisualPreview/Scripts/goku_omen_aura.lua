-- Claude 2026-10-22 (user 10:33): True Protector auras on the Goku forms.
-- Shelved: goku_annihilation_aura.lua (EVIL_AURA smoke was spawned and running but not visible on the Goku mesh)
-- and the older custom form auras (goku_dbsz_aura.lua full stack / adapted shell / idle sprites). Files kept.
-- New aura = the two auras of the game's own True Protector transformation, recoloured per form, + the form's
-- DBSZ aura material layer:
--   * Omen_Aura      : the flaming aura that appears the moment R + right click turns the player into Omen
--   * TrueOmenAura   : the rising aura when the player becomes True Protector (TrueOmenAuraMax while charging)
--   * DBSZ core layer: the form's own DBSZ aura particles in its colours (gold SSJ, blue SSB, red God ...)
-- The game drives these systems through the user parameters ColorAura / transformcolour / ScaleAura and the
-- 'Skeletal Mesh' user parameter (ALS_BaseCharacter: AuraBody/AuraLegs/AuraHead SetAsset + SetColorParameter);
-- here they are spawned once per form on the visible body mesh, kept alive (looping systems) and recoloured.
-- Shown: every transformed form (idle + charging), the base form only while charging. F10 = off.
-- v2 (user 17:44: only a little flame at the feet + a strip, colours wrong):
--   * the flame (Magic_Smoke) emitters are CPU sims and sample mesh triangles on the CPU; the Goku meshes have no CPU
--     access, so they spawned at the component origin (feet). The auras now sample an invisible proxy body that
--     follows Goku's pose: SK_AssassinMerged (the game's own full body, ALS skeleton, CPU access) as a master-pose
--     follower of the visible mesh. Flight pawn: no CPU-capable mesh on that skeleton -> visible mesh (glow only).
--   * ScaleAura was never set (default 0). Now like the game: 1.5 idle, +3/s while charging (max 15), 6 transforming.
--   * colour errors are logged once.
-- v3 (user 18:27): flame body 20% bigger than Goku (proxy scale 1.2); the proxy now also follows the flight pawn's
--   UE4-mannequin Goku mesh (same bone names), so the flame works in the air too.
-- v4 (user 19:31): the outline strip of TrueOmenAura (its GPU 'Particle' emitter) is disabled; flame + lightning stay.
-- v6 (user 20:33): the body-hugging flame back to Goku's size (proxy 1.0) and dimmer (brightness 1.2) so the face shows;
--   the DBSZ flame under the form is the one made 20% bigger (core layer scale 1.2).
-- v5 (user 19:32): End key toggles that outline on/off (default off, remembered in Mods/GokuVisualPreview/outline.txt).
local base=require('goku_dbsz_aura')
local data=require('goku_aura_profiles')
local M={forms=base.forms,systems=base.systems,ready=false,
 OMEN='/Game/DynamicAuraVFX2/Niagara/SkeletalMesh/Omen_Aura',
 TRUE='/Game/DynamicAuraVFX2/Niagara/SkeletalMesh/TrueOmenAura',
 TRUEMAX='/Game/DynamicAuraVFX2/Niagara/SkeletalMesh/TrueOmenAuraMax',
 BRIGHT=1.5,PROXY='/Game/EasternAssassin/Meshes/SK_AssassinMerged.SK_AssassinMerged',PROXY_SCALE=1.0,IDLE_SCALE=1.5,CHARGE_RATE=3,CHARGE_MAX=15,TRANSFORM_SCALE=6,CORE_RENEW=1.2,CORE_LIFE=2.6,CORE_MAX=4,CORE_SCALE=1.2}
-- form family -> aura colour (linear RGB, multiplied by BRIGHT like the game's EnergyColour*2)
-- v10 (user 14:26 video: gold forms still looked orange-red): golds pushed to yellow, the rest more saturated and brighter.
M.COLORS={Gold_A={1,.95,.32},Gold_B={1,.92,.28},Gold_C={1,.9,.25},Gold_D={1,.6,.12},White={.85,.9,1},
 White_B_Stencil_Purple={.75,.45,1},Tourmaline_B={.55,.1,1},Tourmaline={1,.18,.6},Crimson={1,.04,.02},Vermilion={1,.12,.05},
 Appetite={.02,.5,1},Opal={.72,.82,1},Opal_B={.88,.92,1},Onyx={.35,.05,.6},Pink={1,.3,.7}}
-- Broly uses the same accepted source-particle/native flame stack. No aura audio.
local brolyFamily={BrolyBase='White',BrolyIkari='BrolyGreen',BrolySSJ='BrolyGreen',BrolySSJ2='BrolyGreen',BrolySSJ3='BrolyGreen',BrolySSJ4='BrolyGreen',BrolySSJ5='White',BrolyFullPowerSSJ='BrolyGreen',BrolyFullPowerSSJ3='BrolyGreen',BrolyGod='Vermilion',BrolyBlue='Appetite',BrolyUI='Opal_B',BrolySSJ6='White',BrolySSJ7='Appetite',BrolySSJ8='Gold_D',BrolySSJ9='Appetite',BrolySSJ10='Opal_B'}
local function clone(t)if type(t)~='table'then return t end;local o={};for k,v in pairs(t)do o[k]=clone(v)end;return o end
data.profiles.BrolyGreen=clone(assert(data.profiles.Gold_A))
M.COLORS.BrolyGreen={.12,1,.025}
for key,value in pairs(data.profiles.BrolyGreen.colors or{})do
 if type(value)=='table'and value[1] then local intensity=math.max(value[1],value[2],value[3]);data.profiles.BrolyGreen.colors[key]={.12*intensity,intensity,.025*intensity}
 elseif type(value)=='table'and value.X then data.profiles.BrolyGreen.colors[key]={X=.12,Y=1,Z=.025}
 elseif type(value)=='table'and value.R then data.profiles.BrolyGreen.colors[key]={R=.12,G=1,B=.025,A=value.A or 1}end
end
for name,family in pairs(brolyFamily)do M.forms[name]=family end
for name,donor in pairs(require('goku_vegeta_assets').donors)do M.forms[name]=M.forms[donor]end
local gameplay,niagara,registry,loader
local function valid(o)return o and o:IsValid()end
local function kill(c)
 if not valid(c)then return end
 pcall(function()c:SetVisibility(false,true)end)
 pcall(function()c:Deactivate()end)
 pcall(function()c:K2_DestroyComponent(c:GetOwner())end)
end
local cache={}
local function system(path)
 local o=cache[path];if valid(o)then return o end
 local n=path:match('[^/]+$');local full=path..'.'..n
 o=StaticFindObject(full)
 if not valid(o)and loader then pcall(function()o=loader(full)end)end
 if not valid(o)and valid(registry)then
  pcall(function()o=registry:GetAsset({ObjectPath=FName(full),PackageName=FName(path),PackagePath=FName(path:match('^(.*)/[^/]+$')),AssetName=FName(n),AssetClass=FName('NiagaraSystem')})end)
 end
 if valid(o)then cache[path]=o;return o end
end
M.outline=false
M.RISE=false
local OUTLINE_FILE='Mods/GokuVisualPreview/outline.txt'
do local f=io.open(OUTLINE_FILE,'r');if f then M.outline=f:read('*l')=='1';f:close()end end
local outlineDirty=false
function M.preload(library,log,assetLoader)
 loader=assetLoader
 if M.RISE and not M.keyBound and type(RegisterKeyBind)=='function'then
  M.keyBound=true
  RegisterKeyBind(Key.END,function()require("goku_travel_guard").queue(function() -- Claude 2026-11-18 job 1534 KEY_THREAD: player controller / key reads on the game thread
   local pc=require('UEHelpers').GetPlayerController();if pc and pc:IsValid()and(pc:IsInputKeyDown({KeyName=FName('LeftControl')})or pc:IsInputKeyDown({KeyName=FName('RightControl')}))then return end
   if require("goku_travel_guard").cameraActive()then return end
   M.outline=not M.outline;outlineDirty=true
   local f=io.open(OUTLINE_FILE,'w');if f then f:write(M.outline and'1'or'0');f:close()end
   print('[GokuVisualPreview] OMEN_AURA outline '..(M.outline and'ON'or'OFF')..' (End)\n')
  end,'goku_omen_aura')end)
 end
 base.preload(library,log)
 gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
 registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 assert(valid(niagara),'Niagara library missing')
 local found={}
 for _,p in ipairs({M.OMEN,M.TRUE,M.TRUEMAX})do found[#found+1]=p:match('[^/]+$')..'='..tostring(system(p)~=nil)end
 M.ready=base.ready
 if log then log('OMEN_AURA ready='..tostring(M.ready)..' '..table.concat(found,' ')..' (annihilation + old form auras shelved)')end
end
local function dropProxy(d)
 local c=d and d.proxy;if d then d.proxy=nil end
 if valid(c)then pcall(function()c:SetVisibility(false,true)end);pcall(function()c:K2_DestroyComponent(c:GetOwner())end)end
end
function M.stop(active)
 local d=active.omenAura;active.omenAura=nil
 if d then for _,c in pairs(d.niagara)do kill(c)end;for _,e in ipairs(d.core)do kill(e.object)end;dropProxy(d)end
 pcall(base.stop,active,true)
end
local function charging(active)
 local owner=active.actor
 local ok,v=pcall(function()return owner:GetPropertyValue('PowerUp?')end)
 if ok and v==true then return true end
 local good,ref=pcall(function()return owner:GetPropertyValue('PlayerReference')end)
 if good and valid(ref)then local found,on=pcall(function()return ref:GetPropertyValue('PowerUp?')end);return found and on==true end
 return false
end
local colourErr
local function colour(c,rgb)
 local k=M.BRIGHT;local lc={R=rgb[1]*k,G=rgb[2]*k,B=rgb[3]*k,A=1}
 -- v9 (user 09:26: aura colour stays orange-ish in every form): the systems expose User.ColorAura / User.transformcolour;
 -- the colour is now written with the explicit User. namespace and through both Niagara setters (FName and string), so
 -- it no longer depends on the parameter-store redirection of the bare name.
 for _,name in ipairs({'ColorAura','transformcolour'})do
  local user='User.'..name
  local ok,why=pcall(function()c:SetVariableLinearColor(FName(user),lc)end)
  pcall(function()c:SetNiagaraVariableLinearColor(user,lc)end)
  pcall(function()c:SetVariableLinearColor(FName(name),lc)end)
  if not ok and not colourErr then colourErr=true;print('[GokuVisualPreview] OMEN_AURA colour '..name..': '..tostring(why)..'\n')end
  if not ok then pcall(function()c:SetColorParameter(FName(name),lc)end)end
 end
end
local function scaleAura(c,v)pcall(function()c:SetVariableFloat(FName('ScaleAura'),v)end)end
-- invisible full-body sampling proxy (CPU access) following the visible Goku mesh
local function proxyFor(active,d)
 if valid(d.proxy)then return d.proxy end
 if d.noProxy then return active.component end
 local comp=active.component
 local ok,why=pcall(function()
  local skel=comp:GetPropertyValue('SkeletalMesh');local sk=valid(skel)and skel:GetSkeleton()
  -- ALS (ground) and UE4 mannequin (flight) share the mannequin bone names, so the ALS proxy follows both
  local sn=valid(sk)and sk:GetFullName()or''
  assert(sn:find('ALS_Mannequin_Skeleton',1,true)or sn:find('UE4_Mannequin_Skeleton',1,true),'unknown skeleton '..sn)
  local mesh=StaticFindObject(M.PROXY);if not valid(mesh)and loader then mesh=loader(M.PROXY)end
  assert(valid(mesh),'proxy mesh missing')
  local owner=comp:GetOwner();local cls=StaticFindObject('/Script/Engine.SkeletalMeshComponent')
  local p=owner:AddComponentByClass(cls,true,{Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false)
  assert(valid(p),'proxy component')
  p:K2_AttachToComponent(comp,FName('None'),2,2,2,false)
  pcall(function()p:SetRelativeScale3D({X=M.PROXY_SCALE,Y=M.PROXY_SCALE,Z=M.PROXY_SCALE})end)
  p:SetSkeletalMesh(mesh,true)
  local set=pcall(function()p:SetMasterPoseComponent(comp,true)end) or pcall(function()p:SetLeaderPoseComponent(comp,true)end)
  assert(set,'master pose')
  pcall(function()p:SetCastShadow(false)end);pcall(function()p:SetRenderInMainPass(false)end);pcall(function()p:SetRenderInDepthPass(false)end)
  pcall(function()p:SetRenderCustomDepth(false)end)
  d.proxy=p
 end)
 if not ok then d.noProxy=true;if d.log then d.log('OMEN_AURA proxy off: '..tostring(why))end;return comp end
 if d.log then d.log('OMEN_AURA proxy body ready (CPU flame sampling)')end
 return d.proxy
end
local function spawnNiagara(active,d,key,path,rgb)
 local sys=system(path);if not sys or not valid(active.component)then return end
 local body=proxyFor(active,d)
 local c
 local ok,why=pcall(function()
  c=niagara:SpawnSystemAttached(sys,body,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,false,true,0,false)
 end)
 if not ok or not valid(c)then if d.log then d.log('OMEN_AURA spawn '..key..': '..tostring(why))end;return end
 -- the systems read the body through their 'Skeletal Mesh' user parameter (game: attach parent fallback)
 for _,name in ipairs({'Skeletal Mesh','User.Skeletal Mesh'})do
  pcall(function()niagara:OverrideSystemUserVariableSkeletalMeshComponent(c,name,body)end)
 end
 colour(c,rgb);scaleAura(c,d.scale or M.IDLE_SCALE)
 -- v4 (user 19:31): only the flame - the True Protector outline glow (GPU emitter 'Particle') is off; End toggles it
 if key=='rise'then pcall(function()c:SetEmitterEnable(FName('Particle'),M.outline)end)end
 pcall(function()c:Activate(true)end)
 d.niagara[key]=c
end
local function spawnCore(active,d,name,colors,scale,now)
 local template=M.systems[name];if not valid(template)or not valid(gameplay)then return end
 local center=90
 if type(active.form)=='string'and active.form:find('^Broly')then
  local ok,size=pcall(function()
   local sizes=require('goku_broly_body_sizes')
   local mesh=active.component:GetPropertyValue('SkeletalMesh')
   local path=mesh:GetFullName():match('(/Game/[^%s]+)')
   local row=sizes.meshes[path or''];if not row then return end
   return{height=math.max(.6,math.min(2.5,row.torso/sizes.nativeTorso)),width=math.max(.6,math.min(2.5,row.width/sizes.nativeWidth))}
  end)
  if ok and size then center=center*size.height;scale=scale*math.sqrt(size.height*size.width)end
 end
 local c=gameplay:SpawnEmitterAttached(template,active.component,FName('root'),{X=0,Y=0,Z=center},{Pitch=0,Yaw=0,Roll=0},{X=scale,Y=scale,Z=scale},0,true,0,true)
 if not valid(c)then return end
 for k,v in pairs(colors)do
  local boost=.1;local color={X=v[1]*boost,Y=v[2]*boost,Z=v[3]*boost}
  c:SetVectorParameter(FName(k),color)
  c:SetColorParameter(FName(k),{R=color.X,G=color.Y,B=color.Z,A=1})
 end
 d.core[#d.core+1]={object=c,expires=now+M.CORE_LIFE}
end
-- v11 (user 20:41 'yildirim vs ... en uygun seyleri ekle'): extra body-sampling systems for a scene (gokuss3: the game's
-- LightningAura on Goku's body 13-35 s); they live in d.niagara, so they follow the proxy body and die with the aura.
function M.extra(active,key,path)
 local d=active.omenAura;if not d then return false end;if valid(d.niagara[key])then return true end
 local family=M.forms[d.form]or M.forms[active.form];spawnNiagara(active,d,key,path,M.COLORS[family]or M.COLORS.White)
 return valid(d.niagara[key])
end
function M.dropExtra(active,key)
 local d=active.omenAura;if d and d.niagara[key]then kill(d.niagara[key]);d.niagara[key]=nil end
end
function M.sync(active,enabled,log)
 if not M.forms[active.form]then return false end
 if not enabled or not M.ready then M.stop(active);return true end
 local transition=active.transition;local form=transition and transition.form or active.form
 local family=M.forms[form]or M.forms[active.form];local cfg=data.profiles[family]
 local rgb=M.COLORS[family]or M.COLORS.White
 local phase=transition and'transform'or charging(active)and'charge'or'idle'
 if phase=='idle'and(form=='Base'or form=='BlackBase'or form=='BrolyBase'or require('goku_vegeta_assets').donors[form]=='Base')then M.stop(active);return true end
 local now=active.actor:GetGameTimeSinceCreation()
 local d=active.omenAura
 if d and(d.component~=active.component)then M.stop(active);d=nil end
 if not d then
  d={form=form,phase=phase,phaseAt=now,component=active.component,niagara={},core={},renewCore=0,log=log,samples=0,sampleAt=now+1.5}
  active.omenAura=d
  if log then log('OMEN_AURA '..form..' phase='..phase..' family='..tostring(family))end
 elseif d.form~=form or d.phase~=phase then
  for _,e in ipairs(d.core)do kill(e.object)end;d.core={};d.renewCore=0
  if d.form~=form then for _,c in pairs(d.niagara)do if valid(c)then colour(c,rgb)end end end
  -- charging uses the stronger True Protector aura; back to the normal one when it ends
  if(d.phase=='idle')~=(phase=='idle')then kill(d.niagara.rise);d.niagara.rise=nil end
  d.form,d.phase,d.phaseAt=form,phase,now
  if log then log('OMEN_AURA '..form..' phase='..phase..' family='..tostring(family))end
 end
 -- flame size like the game's AuraScaleFloat: idle 1.5, charging +3/s (max 15), transforming 6
 local sc=phase=='idle'and M.IDLE_SCALE or phase=='transform'and M.TRANSFORM_SCALE or math.min(M.CHARGE_MAX,M.IDLE_SCALE+M.CHARGE_RATE*(now-(d.phaseAt or now)))
 if math.abs((d.scale or -1)-sc)>.05 then d.scale=sc;for _,c in pairs(d.niagara)do if valid(c)then scaleAura(c,sc)end end end
 -- v7 (user 21:02: colour sometimes falls back to the base colour after a form switch): re-apply colour + size every second
 if now>=(d.recolorAt or 0)then d.recolorAt=now+.25
  for _,c in pairs(d.niagara)do if valid(c)then colour(c,rgb);scaleAura(c,d.scale or M.IDLE_SCALE)end end
  -- the game's own transformation aura components (same Omen/True Protector systems) get the form colour too, so a
  -- native aura switched on by a form change cannot show its default colour
  for _,actor in ipairs({active.actor,(function()local ok,r=pcall(function()return active.actor:GetPropertyValue('PlayerReference')end);return ok and r or nil end)()})do
   if valid(actor)then
    for _,k in ipairs({'AuraBody','AuraLegs','AuraHead','AuraBodyMain','AuraMain','Aura'})do
     local ok,c=pcall(function()return actor:GetPropertyValue(k)end)
     if ok and valid(c)then colour(c,rgb)end
    end
   end
  end
 end
 do local t=os.clock();if t-(M.outlineAt or -10)>=2 or t<(M.outlineAt or 0)then M.outlineAt=t -- job 1434b SETTINGS_AUDIT: re-read (MODU SIFIRLA / no file = off)
  local fo=io.open(OUTLINE_FILE,'r');local v=false;if fo then v=fo:read('*l')=='1';fo:close()end;if v~=M.outline then M.outline=v;outlineDirty=true end end end
 if outlineDirty then outlineDirty=false
  local c=d.niagara.rise;if valid(c)then pcall(function()c:SetEmitterEnable(FName('Particle'),M.outline)end)end
 end
 -- persistent looping layers: Omen flame + True Protector rising aura
 if not valid(d.niagara.flame)then spawnNiagara(active,d,'flame',M.OMEN,rgb)end
 -- v8 (user 21:13): only the flame aura - the True Protector layer (outline + its own flame) is gone, End key removed
 if M.RISE and not valid(d.niagara.rise)then spawnNiagara(active,d,'rise',phase=='idle'and M.TRUE or M.TRUEMAX,rgb)end
 if not M.RISE and valid(d.niagara.rise)then kill(d.niagara.rise);d.niagara.rise=nil end
 -- form material layer (DBSZ core particles in the form colours)
 for i=#d.core,1,-1 do
  local e=d.core[i]
  if now>=e.expires or not valid(e.object)then kill(e.object);table.remove(d.core,i)end
 end
 if cfg and now>=d.renewCore then
  d.renewCore=now+M.CORE_RENEW
  local name=(phase~='idle'and cfg.charge and cfg.charge['1'])or cfg.particles['1']
  local scale=M.CORE_SCALE*(phase=='idle'and 1.3 or 1.0)
  if family=='Appetite'then scale=scale*1.4 end
  if name then spawnCore(active,d,name,cfg.colors,scale,now)end
  while #d.core>M.CORE_MAX do kill(table.remove(d.core,1).object)end
 end
 if log and d.samples<4 and now>=d.sampleAt then
  d.samples=d.samples+1;d.sampleAt=now+2.5
  local parts={}
  for key,c in pairs(d.niagara)do
   local act,n=false,-1
   pcall(function()act=c:IsActive()end);pcall(function()n=c:GetNumActiveParticles()end)
   parts[#parts+1]=key..'='..(act and'on'or'off')..'/'..tostring(n)
  end
  local particles=0
  for _,e in ipairs(d.core)do if valid(e.object)then pcall(function()particles=particles+e.object:GetNumActiveParticles()end)end end
  table.sort(parts)
  log(string.format('OMEN_AURA_CHECK %s %s %s core=%d (%d particles)',form,phase,table.concat(parts,' '),#d.core,particles))
 end
 return true
end
return M
