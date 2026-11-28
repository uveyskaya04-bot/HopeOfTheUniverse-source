-- Claude 2026-11-05 job 801 (user 11:39 '6 haric hepsini yap', item 2): COMPANION_DUO - J with a locked-on enemy while a friendly
-- companion stands within 15 m: a joint super. Sparking Zero has no usable duo / dual supers for our heroes (job 800 scan), so it is built
-- from our own pieces: the player fires a Kamehameha (our DBSZ Kamehameha clips on the walking body, Razul's NS_Energy orb + NS_Beam,
-- like the player's Razul-style beam) and the nearest companion fires its own beam (goku_companion_skills, forced at once) at the same
-- target; toast 'CIFT SALDIRI!', both beams deal x2 damage. Player damage: spirit stat x form multiplier x power fraction (same base as
-- the player's beams / rush) through the companion beams' native damage route. Cooldown 20 s.
local M={KEY='J',NEAR=1500,COOLDOWN=20,CHARGE=1.3,FIRE=3.2,PULSE=.25,PULSE_X=.3,TOAST='Mods/GokuKameMenu/toast.txt'}
local KAME='/Game/GokuForms/Animations/Kamehameha/ALS/'
M.CLIPS={charge=KAME..'A_0000_40_S_BST_a001_ry1_2CG1',hold=KAME..'Goku_Kame_ChargeHold',fire=KAME..'A_0000_40_S_BST_a001_ry1_3HT1',loop=KAME..'A_0000_40_S_BST_a001_ry1_4LP1',ending=KAME..'A_0000_40_S_BST_a001_ry1_6OT2'}
local COLOR={R=.05,G=.35,B=1}
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function vec(x,y,z)return{X=x,Y=y,Z=z}end
local function toast(t,c,s)local f=io.open(M.TOAST,'a');if f then f:write(t..'|'..(c or'1,.8,.2')..'|'..(s or 2.5)..'\n');f:close()end end
function M.new(log)
 local api={};local key,was;local st;local niagara
 local function sys(p)local o=StaticFindObject(p..'.'..p:match('[^/]+$'));return valid(o)and o or nil end
 local function anim(p)local o=StaticFindObject(p..'.'..p:match('[^/]+$'));return valid(o)and o or nil end
 local function alsBody(pawn)
  local m=prop(pawn,'Mesh');if not valid(m)then return nil end
  local sk;pcall(function()sk=m:GetPropertyValue('SkeletalMesh'):GetPropertyValue('Skeleton'):GetFullName()end)
  if sk and(sk:find('UE4_Mannequin',1,true)or sk:find('SuperheroFlight',1,true))then return nil end -- flight body: beam without clip
  return m
 end
 local function play(s,ph,loop)
  if not valid(s.mesh)then return end;local a=anim(M.CLIPS[ph]);if not a then return end
  pcall(function()s.mesh:GetAnimInstance():PlaySlotAnimationAsDynamicMontage(a,FName('FullBody'),.12,.15,1,loop and 999 or 1,-1,0)end)
 end
 local function hand(s)
  local p;local m=prop(s.pawn,'Mesh');pcall(function()p=m:GetSocketLocation(FName('hand_r'))end)
  if not p then local a=s.pawn:K2_GetActorLocation();local F=s.pawn:GetActorForwardVector();p=vec(a.X+F.X*60,a.Y+F.Y*60,a.Z+40)end;return p
 end
 local function stopFx(s)for _,k in ipairs({'orb','beam'})do local c=s[k];if valid(c)then pcall(function()c:DeactivateImmediate()end);pcall(function()c:K2_DestroyComponent(c:GetOwner())end)end;s[k]=nil end end
 local function beam(s,stop)
  local c=s.beam;if not valid(c)then return end;local start=hand(s)
  local dx,dy,dz=stop.X-start.X,stop.Y-start.Y,stop.Z-start.Z;local l=math.max(1,math.sqrt(dx*dx+dy*dy+dz*dz));local k=6
  pcall(function()
   c:K2_SetWorldLocation(stop,false,{},true)
   c:SetVariableVec3(FName('User.Beam Start'),start);c:SetVariableVec3(FName('User.Beam End'),stop);c:SetVariableVec3(FName('User.Axis'),vec(dx/l,dy/l,dz/l))
   c:SetVariableLinearColor(FName('User.ColorEnergy'),{R=COLOR.R*7,G=COLOR.G*7,B=COLOR.B*7,A=1});c:SetVariableFloat(FName('User.Scale_E'),k);c:SetVariableVec3(FName('User.Scale_E_Mesh'),vec(k,k,k))
  end)
 end
 local function spawnBeam(s,stop)
  pcall(function()s.beam=niagara:SpawnSystemAtLocation(s.pawn,sys('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Beam'),stop,{Pitch=0,Yaw=0,Roll=0},vec(1,1,1),true,false,0,true);beam(s,stop);s.beam:Activate(true)end)
 end
 local function playerDamage(s)
  local src=prop(s.pawn,'PlayerReference');if not valid(src)then src=s.pawn end
  local buf=prop(src,'SaveBuffer');local stat=valid(buf)and tonumber(prop(buf,'SpiritNumberStatF'))or 0
  local fm=tonumber(prop(src,'TransformMultipler'))or tonumber(prop(s.pawn,'TransformMultipler'))or 1;if fm<1 then fm=1 end
  local frac=1;pcall(function()frac=require('goku_power_fraction').fraction()end)
  local d=stat*fm*1500*frac/100*M.PULSE_X*2 -- x2: duo
  do local okS,S=pcall(require,'goku_skill_damage');if okS and type(S)=='table'and S.scale then local okX,x=pcall(S.scale,d);if okX and type(x)=='number'and x==x then d=x end end end -- CLAUDE 2420 SKILL_DMG x0.1
  return d
 end
 local function finish(s,why)
  if st~=s then return end;st=nil;stopFx(s)
  if valid(s.pc)then pcall(function()s.pc:SetIgnoreMoveInput(false)end)end
  if why=='done'then play(s,'ending',false)else pcall(function()s.mesh:GetAnimInstance():Montage_Stop(.15,nil)end)end
  log('COMPANION_DUO end '..tostring(why))
 end
 local function step(s,vt)
  if not valid(s.pawn)then finish(s,'pawn');return end
  local t=s.target;if not valid(t)or prop(t,'dead?')==true then finish(s,'target');return end
  local P=s.pawn:K2_GetActorLocation();local q=t:K2_GetActorLocation()
  pcall(function()s.pawn:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(q.Y-P.Y,q.X-P.X)),Roll=0},false)end)
  local dt=vt-s.t
  if s.phase=='charge'then
   if not s.held and dt>.9 then s.held=true;play(s,'hold',true)end
   if dt>=M.CHARGE then s.phase='fire';s.t=vt;s.last=vt;play(s,'fire',false)
    if valid(s.orb)then pcall(function()s.orb:DeactivateImmediate()end)end;spawnBeam(s,q)end
   return
  end
  if not s.looped and dt>.4 then s.looped=true;play(s,'loop',true)end
  if not s.check or vt>=s.check then s.check=vt+.25
   local alive=valid(s.beam);if alive then local ok,on=pcall(function()return s.beam:IsActive()end);alive=not ok or on~=false end
   if not alive then spawnBeam(s,q)end
  end
  beam(s,q)
  while vt-s.last>=M.PULSE do s.last=s.last+M.PULSE;if s.skills and s.skills.damage then pcall(s.skills.damage,t,playerDamage(s))end end
  if dt>=M.FIRE then finish(s,'done')end
 end
 local function friendNear(list,pawn,w)
  local P=pawn:K2_GetActorLocation();local best,bd=nil,M.NEAR^2
  for _,e in ipairs(list or{})do
   if e.friend and not e.removed and e.world==w and valid(e.actor)and prop(e.actor,'dead?')~=true then
    local ok,A=pcall(function()return e.actor:K2_GetActorLocation()end)
    if ok then local d=(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2;if d<bd then best,bd=e,d end end
   end
  end
  return best
 end
 -- called by goku_companions every tick (game thread)
 function api.tick(list,pc,pawn,locked,vt,w,skills,rush)
  if st then local ok,err=pcall(step,st,vt);if not ok then log('COMPANION_DUO error '..tostring(err));finish(st,'error')end end
  do local kn=M.KEY;pcall(function()kn=require('goku_keybinds').ue('duo',M.KEY)end);if kn~=api.kbName or not key then api.kbName=kn;key={KeyName=FName(kn)}end end -- CLAUDE 2650 KEYBINDS: J or keybinds.txt duo (live)
  local down=false;pcall(function()down=pc:IsInputKeyDown(key)==true end)
  local edge=down and not was;was=down
  if edge then local kbBad=false;pcall(function()local KB=require('goku_keybinds');kbBad=KB.hasMods('duo')and not KB.modsHeld(pc,'duo')end);if kbBad then return end end -- CLAUDE 2650 KEYBINDS
  if not edge or prop(pc,'bShowMouseCursor')==true then return end
  if st then return end
  if vt-(api.lastAt or -99)<M.COOLDOWN then toast(string.format('CIFT SALDIRI: %.0f sn bekle',M.COOLDOWN-(vt-api.lastAt)),'1,.6,.2',1.5);return end
  if not valid(locked)or prop(locked,'dead?')==true or prop(locked,'RealmAlly')==true then toast('CIFT SALDIRI: once hedefe kilitlen','1,.6,.2',1.8);return end
  local e=friendNear(list,pawn,w);if not e then toast('CIFT SALDIRI: yakinda (15 m) yoldas yok','1,.6,.2',1.8);return end
  niagara=niagara or StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
  api.lastAt=vt
  -- companion: rush off, its own beam at once at the locked target, x2 while the duo lasts (the held beam runs 5-10 s)
  if rush then pcall(rush.cancel,e)end
  e.duoUntil=vt+M.CHARGE+12
  pcall(function()e.actor:SetPropertyValue('SeenActorAI',locked)end);e.target=locked
  if skills and skills.force then pcall(skills.force,e,vt)end
  -- player
  local s={pc=pc,pawn=pawn,mesh=alsBody(pawn),target=locked,phase='charge',t=vt,skills=skills}
  pcall(function()pc:SetIgnoreMoveInput(true)end)
  play(s,'charge',false)
  pcall(function()local o=sys('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Energy');local m=prop(pawn,'Mesh')
   s.orb=niagara:SpawnSystemAttached(o,m,FName('hand_r'),vec(0,10,0),{Pitch=0,Yaw=0,Roll=0},0,true,true,0,true)
   s.orb:SetVariableFloat(FName('User.LifeTimeEnergy'),30);s.orb:SetVariableLinearColor(FName('User.ColorEnergy'),{R=COLOR.R*100,G=COLOR.G*100,B=COLOR.B*100,A=1});s.orb:SetVariableFloat(FName('User.Scale'),.6)end)
  st=s
  toast('CIFT SALDIRI!','1,.85,.2',3)
  log('COMPANION_DUO start with '..tostring(e.hero and e.hero.skin and e.hero.skin.title)..' at '..locked:GetFName():ToString())
 end
 function api.reset()if st then finish(st,'travel')end;st=nil end
 return api
end
return M
