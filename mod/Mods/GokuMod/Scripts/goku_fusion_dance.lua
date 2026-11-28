-- Claude 2026-11-04 job 745 (user 20:54 'gogetaya donusurken ki fuzyon danslari ne oldu?', 21:07 'gorevine devam'): FUSION_DANCE.
-- Choosing a Gogeta form from outside the Gogeta family plays the Sparking ZERO fusion dance first; a Vegito form plays the Potara
-- scene. Clips = the SZ A_0110 / A_0110_02 (SSJ4) / A_0100 TRANSFORM_UNION animations retargeted onto ALS + Flight
-- (/Game/GokuFusionDance, ZZ_GokuFusionDance_P), cameras = the SZ LSCAM paths (goku_fusion_dance_data.lua), sound = the SZ fusion SE
-- + Goku / Vegeta "Fu...sion! Ha!" lines. The partner is a render-only copy (SkeletalMeshActor, own photo catalog meshes); a Vegeta
-- companion near the player is hidden for the fusion and shown again when the player leaves the fusion family. If anything is
-- missing the dance is skipped and the fusion happens directly (old behaviour).
local M={}
local Travel=require('goku_travel_guard')
local CAMS=require('goku_fusion_dance_data')
local log=function()end
local function valid(o)if o==nil then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local ROOT='/Game/GokuFusionDance'
local retained,libTried
local function retain()
 if valid(retained)or libTried then return valid(retained)end
 libTried=true
 pcall(function()
  local p=ROOT..'/Runtime/GokuFusionDanceLibrary';local n='GokuFusionDanceLibrary';local src=StaticFindObject(p..'.'..n)
  if not valid(src)then
   local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   src=reg:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName(ROOT..'/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})
  end
  if valid(src)then retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuFusionDanceRetained'),0x80,0,false,false,src)end
 end)
 log('FUSION_DANCE library '..(valid(retained)and'ready'or'MISSING (dance skipped)'))
 return valid(retained)
end
local function anim(kind,name)
 local path=ROOT..'/Animations/'..kind..'/'..name;local o=StaticFindObject(path..'.'..name)
 if not valid(o)then pcall(function()o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName(ROOT..'/Animations/'..kind),AssetName=FName(name),AssetClass=FName('AnimSequence')})end)end
 return valid(o)and o or nil
end
local function sound(name)
 local path=ROOT..'/Sound/'..name;local o=StaticFindObject(path..'.'..name)
 if not valid(o)then pcall(function()o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName(ROOT..'/Sound'),AssetName=FName(name),AssetClass=FName('SoundWave')})end)end
 return valid(o)and o or nil
end
-- the three scenes (SZ montage / level-sequence timing)
local SETS={
 G={pre='A_0110_A_STD_g001_FMCex2_',cam='G',lead=.283,se='FD_SE_FSN1',seEnd='FD_SE_FSN2',
    voice={{0.1,'FD_V_Goku_HereGoes','goku'},{'B',.4,'FD_V_Goku_Fusion','goku'},{'B',.4,'FD_V_Vegeta_Fusion','vegeta'},{'B',2.45,'FD_V_Goku_Ha','goku'},{'B',2.45,'FD_V_Vegeta_Ha','vegeta'}},
    p1='Ah1P',p2='Ah2P',partner='OWN_VegetaBase',partnerGoku='OWN_Base'},
 G4={pre='A_0110_02_A_STD_g001_FMCex1_',cam='G4',lead=.283,se='FD_SE_FSN1',seEnd='FD_SE_FSN2',
    voice={{'B',.4,'FD_V_Goku4_Fusion','goku'},{'B',.4,'FD_V_Vegeta4_Fusion','vegeta'},{'B',2.45,'FD_V_Goku4_Ha','goku'},{'B',2.45,'FD_V_Vegeta4_Ha','vegeta'}},
    p1='Ah1P',p2='Ah2P',partner='OWN_VegetaSSJ4',partnerGoku='OWN_GokuSSJ4'},
 P={pre='A_0100_A_STD_g001_FMCex1_',cam='P',lead=0,se='FD_SE_PTR1',seEnd='FD_SE_PTR2',
    voice={{0.1,'FD_V_Goku_PotaraHelp','goku'},{'B',.3,'FD_V_Vegeta_PotaraHand','vegeta'}},
    p1='Ah1P',p2='Ah2P',partner='OWN_VegetaBase',partnerGoku='OWN_Base'},
}
local st=nil          -- running scene
local granted={}      -- form index allowed to pass apply once after its dance
local hiddenCompanions={}
function M.busy()return st~=nil and not st.fusing end
function M.grant(index)granted[index]=true end
function M.consume(index)if granted[index]then granted[index]=nil;return true end;return false end
local function gs()return StaticFindObject('/Script/Engine.Default__GameplayStatics')end
local function play2D(world,name,vol)
 local s=sound(name);if not s then return end
 pcall(function()local c=gs():CreateSound2D(world,s,vol or 1,1,0,nil,false,true);if valid(c)then c:Play(0)end end)
end
local function visibleMesh(pawn)
 local m=prop(pawn,'Mesh');if valid(m)then return m end
end
local function kindOf(mesh)
 local sk;pcall(function()sk=mesh:GetPropertyValue('SkeletalMesh'):GetPropertyValue('Skeleton'):GetFullName()end)
 if sk and(sk:find('UE4_Mannequin',1,true)or sk:find('SuperheroFlight',1,true))then return'Flight'end
 return'ALS'
end
-- v2 (video 22:09: the player stood still): ALS plays full-body clips on 'FullBody', the flight rig on 'Interaction'
-- (same slots as the Kamehameha / instinct clips); DefaultSlot is not blended in.
local function playOn(mesh,a,blend,kind)
 if not a or not valid(mesh)then return end
 local ok,e=pcall(function()local inst=mesh:GetAnimInstance();return inst:PlaySlotAnimationAsDynamicMontage(a,FName(kind=='Flight'and'Interaction'or'FullBody'),blend or .1,.15,1,1,-1,0)end)
 if not ok or not valid(e)then log('FUSION_DANCE clip not started '..tostring(a:GetFName():ToString())..' '..tostring(e))end
end
-- render-only partner copy from the own photo catalog (ALS meshes)
local function catalogRow(id)
 local ok,rows=pcall(require,'goku_photo_own_catalog');if not ok then return end
 for _,r in ipairs(rows)do if r.id==id then return r end end
end
local function loadAsset(path,class)
 local o=StaticFindObject(path)
 if not valid(o)then
  local p,n=path:match('^(.*)%.([^%.]+)$')
  pcall(function()o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})end)
 end
 return valid(o)and o or nil
end
local function spawnPartner(world,id,xf)
 local row=catalogRow(id);if not row then log('FUSION_DANCE partner row missing '..tostring(id));return end
 local actors={};local body
 for _,p in ipairs(row.parts or{})do
  local mesh=loadAsset(p.mesh,'SkeletalMesh')
  if mesh then
   local a=world:SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),xf.Translation,{Pitch=0,Yaw=0,Roll=0})
   if valid(a)then
    pcall(function()a:SetActorEnableCollision(false);a:SetPropertyValue('bCanBeDamaged',false);a:SetLifeSpan(30)end)
    local c=prop(a,'SkeletalMeshComponent')
    if valid(c)then
     pcall(function()c:SetCollisionEnabled(0);c:SetSkeletalMesh(mesh,true);c:SetTickableWhenPaused(false)end)
     for i,mp in pairs(p.materials or{})do local m=loadAsset(mp,'MaterialInterface');if m then pcall(function()c:SetMaterial(i-1,m)end)end end
     pcall(function()a:K2_SetActorTransform(xf,false,{},true)end)
     if body then pcall(function()c:SetMasterPoseComponent(body,true)end)else body=c end
     actors[#actors+1]=a
    end
   end
  end
 end
 if not body then return end
 pcall(function()body:SetAnimationMode(1)end) -- job 778: single-node mode so PlayAnimation drives the copy
 return {actors=actors,body=body}
end
local function destroyPartner(p)if p then for _,a in ipairs(p.actors)do pcall(function()a:K2_DestroyActor()end)end end end
-- a Vegeta companion standing near the player dances off-screen: it is hidden for the fusion
local function hideCompanion(pawn)
 local P;pcall(function()P=pawn:K2_GetActorLocation()end);if not P then return end
 for _,cls in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C'})do
  local ok,list=pcall(FindAllOf,cls)
  for _,a in ipairs(ok and list or{})do
   local tagged=false;pcall(function()tagged=a:ActorHasTag(FName('GokuCompanion'))end)
   if tagged and valid(a)then
    local mesh=prop(a,'Mesh');local path='';pcall(function()path=mesh:GetPropertyValue('SkeletalMesh'):GetFullName()end)
    local q=a:K2_GetActorLocation();local d=math.sqrt((q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2)
    if d<5000 and(path:find('GokuVegeta',1,true)or path:find('0020_',1,true))and not path:find('Gogeta',1,true)and not path:find('Vegito',1,true)then
     pcall(function()a:SetActorHiddenInGame(true);a:SetActorEnableCollision(false)end)
     hiddenCompanions[#hiddenCompanions+1]=a;log('FUSION_DANCE companion Vegeta hidden for the fusion');return
    end
   end
  end
 end
end
function M.restoreCompanions()
 if #hiddenCompanions==0 then return end
 for _,a in ipairs(hiddenCompanions)do if valid(a)then pcall(function()a:SetActorHiddenInGame(false);a:SetActorEnableCollision(true)end)end end
 hiddenCompanions={};log('FUSION_DANCE companion Vegeta back')
end
-- cut camera
local function quatPY(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
local function camSample(rows,t)
 if t<=rows[1][1]then return rows[1]end
 if t>=rows[#rows][1]then return rows[#rows]end
 local lo=1;for i=1,#rows-1 do if rows[i][1]<=t and t<=rows[i+1][1]then lo=i;break end end
 local a,b=rows[lo],rows[lo+1];local u=(t-a[1])/math.max(1e-6,b[1]-a[1]);local r={}
 for k=1,8 do r[k]=a[k]+(b[k]-a[k])*u end;return r
end
local function camera(s,pawn)
 if valid(s.cam)then return s.cam end
 local cls=StaticFindObject('/Script/Engine.CameraActor')
 local T={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
 local a;pcall(function()a=gs():BeginDeferredActorSpawnFromClass(pawn,cls,T,1,pawn);gs():FinishSpawningActor(a,T)end)
 if not valid(a)then return end
 pcall(function()local c=a:GetPropertyValue('CameraComponent');c:SetPropertyValue('bConstrainAspectRatio',false);c:SetPropertyValue('AspectRatio',16/9);c:SetPropertyValue('bOverrideAspectRatioAxisConstraint',true);c:SetPropertyValue('AspectRatioAxisConstraint',0);s.camComp=c end)
 s.cam=a;return a
end
local function camPlace(s,rows,t)
 if not rows or not valid(s.cam)then return end
 pcall(function()local vt=s.pc:GetViewTarget();if not valid(vt)or vt:GetFullName()~=s.cam:GetFullName()then s.pc:SetViewTargetWithBlend(s.cam,s.camStarted and 0 or .2,0,0,false)end end)
 s.camStarted=true
 local o=s.origin;local r=camSample(rows,t)
 local c,sn=math.cos(math.rad(o.yaw)),math.sin(math.rad(o.yaw))
 local w={X=o.X+r[2]*c-r[3]*sn,Y=o.Y+r[2]*sn+r[3]*c,Z=o.Z+r[4]}
 local l={X=o.X+r[5]*c-r[6]*sn,Y=o.Y+r[5]*sn+r[6]*c,Z=o.Z+r[7]}
 local dx,dy,dz=l.X-w.X,l.Y-w.Y,l.Z-w.Z;local hd=math.sqrt(dx*dx+dy*dy)
 local Y=hd>1 and math.deg(math.atan(dy,dx))or o.yaw;local P=math.deg(math.atan(dz,math.max(1,hd)))
 pcall(function()s.cam:K2_SetActorTransform({Translation=w,Rotation=quatPY(P,Y,0),Scale3D={X=1,Y=1,Z=1}},false,{},true)end)
 if valid(s.camComp)then pcall(function()s.camComp:SetFieldOfView(math.max(5,math.min(120,r[8])))end)end
end
local function lockPlayer(s,on)
 pcall(function()s.pc:SetIgnoreMoveInput(on);s.pc:SetIgnoreLookInput(on)end)
 for _,a in ipairs({s.pawn,prop(s.pawn,'PlayerReference')})do
  if valid(a)then
   if on then local v=prop(a,'bCanBeDamaged');s.damage=s.damage or{};s.damage[#s.damage+1]={a=a,v=v};pcall(function()a:SetPropertyValue('bCanBeDamaged',false)end)end
  end
 end
 if not on then for _,d in ipairs(s.damage or{})do if valid(d.a)then pcall(function()d.a:SetPropertyValue('bCanBeDamaged',d.v~=false)end)end end;s.damage=nil end
end
local function finish(s,why)
 if st~=s then return end
 st=nil
 destroyPartner(s.partner);s.partner=nil
 lockPlayer(s,false)
 pcall(function()if valid(s.cam)then s.pc:SetViewTargetWithBlend(s.pawn,.45,0,0,false)end end)
 if valid(s.cam)then local cam=s.cam;pcall(function()cam:SetLifeSpan(1.5)end)end
 log('FUSION_DANCE end ('..tostring(why)..')')
end
local function stillValid(s)
 return valid(s.pawn)and not s.pawn:IsActorBeingDestroyed()and valid(s.pc)and valid(s.mesh)
end
-- one scene step every 16 ms on the game thread
local function tick(s)
 if st~=s then return true end
 if not stillValid(s)then finish(s,'pawn gone');if not s.fused then s.fused=true;pcall(s.onDone)end;return true end
 local t=os.clock()-s.t0;local D=s.def;local C=CAMS[D.cam]
 pcall(function()local mv=prop(s.pawn,'CharacterMovement');if valid(mv)then mv:StopMovementImmediately()end end)
 -- voices / SE
 for i,v in ipairs(D.voice)do
  if not s.said[i]then
   local at=v[1]=='B'and(s.B and s.B+v[2])or(v[1]~='B'and v[1])
   if at and t>=at then s.said[i]=true;play2D(s.world,v[1]=='B'and v[3]or v[2],1.2)end
  end
 end
 if s.B and t>=s.B and not s.seDone then s.seDone=true;play2D(s.world,D.se,1)end
 -- phase A: 1IN -> 2LP -> Ah1PIN at the player's place
 if not s.B then
  local a1,a2,a3=s.len['1IN'],s.len['2LP'],s.len['Ah1PIN']
  if not s.stepA then s.stepA=1;playOn(s.mesh,s.clip['1IN'],.15,s.kind)end
  if s.stepA==1 and t>=a1 then s.stepA=2;playOn(s.mesh,s.clip['2LP'],.05,s.kind)end
  if s.stepA==2 and t>=a1+a2 then s.stepA=3;playOn(s.mesh,s.clip['Ah1PIN'],.05,s.kind)end
  if t<a1 then camPlace(s,C[1],t)elseif t<a1+a2 then camPlace(s,C[2],t-a1)else camPlace(s,C[2],C[2][#C[2]][1])end
  if t>=a1+a2+a3 then
   s.B=t;log('FUSION_DANCE partner joins')
   -- phase B: the partner joins at the player's place, both play their half of the dance
   local xf;pcall(function()xf=s.mesh:K2_GetComponentToWorld()end)
   if xf then s.partner=spawnPartner(s.world,s.vegetaRole and D.partnerGoku or D.partner,xf)end
   -- job 778 (user 10:01 'Vegeta normal duruyordu'): the copy stood in its rest pose until the dance phase. It now holds the first
   -- frame of its dance half from the moment it appears, and the log says whether the clip really runs on it.
   if s.partner then pcall(function()
    local clip=s.partnerClip[s.vegetaRole and D.p1 or D.p2];local b=s.partner.body
    b:PlayAnimation(clip,false);b:SetPlayRate(0)
    local sk1,sk2='?','?';pcall(function()sk1=b:GetPropertyValue('SkeletalMesh'):GetPropertyValue('Skeleton'):GetFName():ToString()end);pcall(function()sk2=clip:GetPropertyValue('Skeleton'):GetFName():ToString()end)
    log('FUSION_DANCE partner pose held mesh skeleton='..sk1..' clip skeleton='..sk2)
   end)end
   pcall(hideCompanion,s.pawn)
  end
  return
 end
 local tb=t-s.B
 if not s.danced and tb>=D.lead then
  s.danced=true
  playOn(s.mesh,s.clip[s.vegetaRole and D.p2 or D.p1],.1,s.kind);log('FUSION_DANCE dance phase')
  if s.partner then local ok,e=pcall(function()local b=s.partner.body;b:PlayAnimation(s.partnerClip[s.vegetaRole and D.p1 or D.p2],false);b:SetPosition(0,false);b:SetPlayRate(1);return b:IsPlaying()end);log('FUSION_DANCE partner clip playing='..tostring(ok and e or e))end
 end
 local danceEnd=D.lead+s.len[D.p1]
 if not s.fused then
  camPlace(s,C[3],tb)
  if tb>=danceEnd then
   s.fused=true;destroyPartner(s.partner);s.partner=nil
   play2D(s.world,D.seEnd,1)
   s.fusing=true;local ok,e=pcall(s.onDone);s.fusing=nil;if not ok then log('FUSION_DANCE fuse '..tostring(e))end
   if not s.arrival then finish(s,'fused');return true end
   s.C0=t
  end
  return
 end
 -- phase C (base forms only): the fusion's arrival pose with its own camera
 local tc=t-s.C0
 if not s.arrived then
  s.arrived=true
  pcall(function()s.mesh=visibleMesh(s.pawn)or s.mesh end)
  pcall(function()s.kind=kindOf(s.mesh)end);local a3=anim(s.kind,s.def.pre..'3OT')or s.clip['3OT'];playOn(s.mesh,a3,.05,s.kind);log('FUSION_DANCE arrival phase')
 end
 camPlace(s,C[4],tc)
 if tc>=math.max(s.len['3OT']or 1.4,C[4][#C[4]][1])then finish(s,'arrived');return true end
end
-- start: from = current form name (or nil), to = target fusion form name, onDone = the real form change
function M.start(pawn,from,to,onDone)
 if st then return false,'busy'end
 -- Claude 2026-11-05 job 778 (log 09:46 'start G nil -> VegetaGogetaBase'): restoring a saved fusion form at load is not a fusion
 if from==nil or from==''then return false,'no previous form (load restore)'end
 if not retain()then return false,'library missing'end
 local key=(to:find('^VegetaGogeta')and(to:find('SSJ4',1,true)and'G4'or'G'))or(to:find('^VegetaVegito')and'P')
 if not key then return false,'not a fusion'end
 local D=SETS[key]
 -- Claude 2026-11-05 job 771 (user 09:01 'fuzyonlar dansa girmiyor', log 'atlandi: no controller'): the actor handed over is the walking
 -- body (PlayerReference) while the flight pawn is the possessed one, so it has no controller. Use the player controller and dance on the
 -- pawn it actually controls (the visible body).
 local pc=pawn:GetController()
 if not valid(pc)then local okh,H=pcall(require,'UEHelpers');if okh and H then pc=H.GetPlayerController()end end
 if not valid(pc)then return false,'no controller'end
 do local okp,cp=pcall(function()return pc:K2_GetPawn()end);if okp and valid(cp)then pawn=cp end end
 local mesh=visibleMesh(pawn);if not mesh then return false,'no mesh'end
 local kind=kindOf(mesh)
 local s={kind=kind,def=D,key=key,pawn=pawn,pc=pc,mesh=mesh,world=pawn:GetWorld(),onDone=onDone,said={},clip={},len={},partnerClip={},t0=os.clock()}
 local names={'1IN','2LP','Ah1PIN',D.p1,D.p2,'3OT'}
 for _,n in ipairs(names)do
  local a=anim(kind,D.pre..n);if not a then return false,'clip missing '..kind..' '..D.pre..n end
  s.clip[n]=a;s.len[n]=prop(a,'SequenceLength')or 1
  s.partnerClip[n]=anim('ALS',D.pre..n)
 end
 local f=from or''
 s.vegetaRole=f:find('^Vegeta')~=nil and not(f:find('^VegetaTrunks')or f:find('^VegetaGohan')or f:find('^VegetaGogeta')or f:find('^VegetaVegito')or f:find('^VegetaMini'))
 s.arrival=(to=='VegetaGogetaBase'or to=='VegetaVegitoBase')
 local P=mesh:K2_GetComponentLocation();local yaw=0;pcall(function()yaw=pawn:K2_GetActorRotation().Yaw end)
 s.origin={X=P.X,Y=P.Y,Z=P.Z,yaw=yaw}
 if not camera(s,pawn)then return false,'camera spawn failed'end
 lockPlayer(s,true)
 st=s
 log(string.format('FUSION_DANCE start %s %s -> %s (%s clips, %s)',key,tostring(from),to,kind,s.vegetaRole and'player = Vegeta'or'player = Goku'))
 pcall(function()local Dlg=require('goku_char_dialog');Dlg.setLog(log);Dlg.fusion(mesh,s.vegetaRole,from)end) -- job 980 CHAR_DIALOG
 Travel.loop(16,function()local ok,e=pcall(tick,s);if not ok then log('FUSION_DANCE error '..tostring(e));finish(s,'error');if not s.fused then s.fused=true;pcall(s.onDone)end;return true end;return e==true end)
 return true
end
function M.init(logger)log=logger or log;Travel.listen(function()if st then local s=st;st=nil;destroyPartner(s.partner)end;hiddenCompanions={}end)end
return M
