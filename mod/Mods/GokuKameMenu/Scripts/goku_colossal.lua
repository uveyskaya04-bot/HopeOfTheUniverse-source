-- Damage is captured from true form-scaled MultiProjectileDamage, independently of bounded visual growth.
-- Claude 2026-10-22 (user 10:25): Colossal Blast growth.
-- The native skill (ALS_BaseCharacter ColossalBangCharge) grows ScaleProjectile by MultiProjectileDamage/5 on every
-- charge-montage notify. Now: the ball starts as big as Goku's body and every second of charging it is 10% bigger
-- and 10% stronger (compound: BODY * 1.1^seconds). The projectile spawned on release reads ScaleProjectile, so its
-- size, collision (x10), damage radius (x45) follow the visual curve. Damage uses true form power independently.
-- Growth only while the charge montage plays; between charge end and the throw the value is held.
-- v2 (user 17:32, ball started huge): the controlled pawn is MannequinCharacter_C / BP_Player_C, the skill state lives on
-- its PlayerReference (ALS_BaseCharacter) - v1 read the pawn and never engaged. While charging, MultiProjectileDamage is
-- set to 0 so the native per-notify add (MPD/5, enormous with high stats) cannot inflate the ball between ticks; the
-- saved value is restored when the charge ends (only if nothing else changed it meanwhile).
local Travel=require('goku_travel_guard')
local M={BODY=9,RATE=1.10,MAX=1e7,LIFT=60,NOTIFY=.33,MONTAGE='/Game/AdvancedLocomotionV3/Characters/Mannequin/kiChargeOneHandTest_Montage.kiChargeOneHandTest_Montage'}
local function valid(o)if not o or type(o)~='userdata'and type(o)~='table'then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local helpers,log
-- CLAUDE 2410 SPIRIT_BOMB: Goku = SPIRIT BOMB look (goku_spirit_bomb; file missing -> stub, nothing changes)
local SBok,SB=pcall(require,'goku_spirit_bomb')
if not SBok or type(SB)~='table'then SB={active=function()return false end,tint=function()end,charge=function()end,release=function()end,haloSpawn=function()end,haloSet=function()end}end
-- Only the verified Planet Crusher charge/projectile SFX components; no voice assets.
local amplified={}
local tintedShots={}
local function refreshShots()
 local now=os.clock()
 for key,row in pairs(tintedShots)do
  local a=row.actor
  if not valid(a)or a:IsActorBeingDestroyed()or now>row.untilTime then tintedShots[key]=nil;if row.halo then pcall(SB.haloKill,row.halo)end -- CLAUDE 2413 SB_RELEASE
  elseif now>=row.nextAt and row.look=='Goku'then row.nextAt=now+.1;SB.tint(prop(a,'Niagara'),true,'Goku');SB.tint(prop(a,'Niagara2'),false,'Goku') -- CLAUDE 2410 SPIRIT_BOMB
   local okM,msg=pcall(SB.shotTick,row,a);if okM and msg then log('COLOSSAL Goku SPIRIT BOMB '..msg)end -- CLAUDE 2413 SB_RELEASE
  elseif now>=row.nextAt then row.nextAt=now+.1;M.tint(prop(a,'Niagara'),true);M.tint(prop(a,'Niagara2'),false)end
 end
end
function M.boostEffectAudio(c)
 if not valid(c)then return end
 for k,record in pairs(amplified)do if not valid(record.component)then amplified[k]=nil end end
 local key=c:GetFullName();local old=amplified[key]
 if old and valid(old.component)then return old end
 local v=prop(c,'VolumeMultiplier');if type(v)~='number'or v~=v or v<=0 then return end
 local record={component=c,key=key,original=v,gain=v*2};c:SetVolumeMultiplier(record.gain);amplified[key]=record;return record
end
local function restoreEffectAudio(record)
 if not record then return end;amplified[record.key]=nil
 if Travel.blocked()or not valid(record.component)then return end
 local c=record.component;local owner=c:GetOwner()
 if valid(owner)and not owner:IsActorBeingDestroyed()and prop(c,'VolumeMultiplier')==record.gain then c:SetVolumeMultiplier(record.original)end
end

-- Claude 2026-10-29 (user 10:09 'broly colossal blasti kullaninca skill hafif koyu yesil olucak'): Broly family only,
-- the charge ball (EnergyChargeColo / NS_Energy_Charge User.ColorEnergy, native blue (1,1,100)) and the thrown
-- projectile (Niagara: NS_Energy_Charge, Niagara2: NS_Fx_Explosion04 User.Color) turn a slightly dark green.
M.GREEN_ENERGY={R=.6,G=14,B=1.6,A=1};M.GREEN_BLAST={R=.03,G=.32,B=.06,A=1}
local function isBroly()local ok,v=pcall(function()local sp=require('special_beams');return sp.family(sp.form())=='Broly'end);return ok and v==true end
local function tint(c,energy)
 if not valid(c)then return end
 for _,n in ipairs(energy and{'User.ColorEnergy','user.ColorEnergy'}or{'User.Color','user.Color'})do pcall(function()c:SetVariableLinearColor(FName(n),energy and M.GREEN_ENERGY or M.GREEN_BLAST)end)end
end
M.tint=tint;M.isBroly=isBroly
local st,montage,released
local function finite(n)return type(n)=="number"and n==n and n<math.huge and n>-math.huge end
function M.damageAt(power,seconds)
 if not finite(power)or power<=0 then return 0 end
 local exponent=math.log(power)+math.max(0,seconds)*math.log(M.RATE)
 return math.exp(math.min(math.log(1e300),exponent))
end
local function chargeMontage()
 if valid(montage)then return montage end
 montage=StaticFindObject(M.MONTAGE);return valid(montage)and montage or nil
end
function M.scaleAt(t)return math.min(M.MAX,M.BODY*M.RATE^math.max(0,t))end
local function apply(pawn,colo,scale,lift)
 if st and st.broly then tint(colo,true)elseif st and st.look=='Goku'and not st.fired and os.clock()>=(st.tintAt or 0)then st.tintAt=os.clock()+.25;SB.tint(colo,true,'Goku')end -- CLAUDE 2410 SPIRIT_BOMB; 2411: re-tint every 0.25 s (a new ball is tinted at once by SB.charge)
 pcall(function()pawn:SetPropertyValue('ScaleProjectile',scale)end)
 pcall(function()colo:SetVariableFloat(FName('user.Scale'),scale)end)
 -- v5 (user 21:39): the ball rises while it grows, like the native skill (ColossalLocation.Z += Scale*1.5 per charge notify)
 local loc={X=0,Y=0,Z=lift or(M.LIFT+scale*10)}
 pcall(function()pawn:SetPropertyValue('ColossalLocation',loc)end)
 pcall(function()colo:K2_SetRelativeLocation(loc,false,{},false)end)
 if st and st.look=='Goku'then pcall(SB.charge,st,colo,scale)end -- CLAUDE 2410 SPIRIT_BOMB: cyan halo follows / grows (2413: SB.charge removes it once thrown / put away / held > 8 s)
end
local function finish()
 local s=st;st=nil;if not s then return end
 restoreEffectAudio(s.chargeAudio)
 pcall(SB.release,s) -- CLAUDE 2410 SPIRIT_BOMB
 released=s;released.untilTime=os.clock()+10
 if s.mpd and valid(s.als)then
  local cur=prop(s.als,'MultiProjectileDamage')
  if cur==0 then pcall(function()s.als:SetPropertyValue('MultiProjectileDamage',s.mpd)end)end
 end
 log(string.format('COLOSSAL end: %.1fs charged, scale %.1f',s.charge,s.scale))
end
local function tick()
 local pc=helpers.GetPlayerController();if not valid(pc)then finish();return end
 local p=pc:K2_GetPawn();if not valid(p)then finish();return end
 -- v4 (log 20:38): UE4SS returns a TrivialObject (not nil) for a property the class lacks, so v2/v3 picked the wrong
 -- actor. The flight pawn BP_Player has its own ScaleProjectile / EnergyChargeColo / ColossalLocation and reads
 -- MultiProjectileDamage + colossalattack? from its PlayerReference (ALS); on the ground the ALS character has all.
 local function num(o,k)local v=prop(o,k);return type(v)=='number'and v or nil end
 local function bool(o,k)local v=prop(o,k);if type(v)=='boolean'then return v end end
 local ref=prop(p,'PlayerReference')
 local als=(bool(p,'colossalattack?')~=nil)and p or(valid(ref)and bool(ref,'colossalattack?')~=nil and ref)or nil
 local pawn=num(p,'ScaleProjectile')and p or als
 if not valid(pawn)then finish();return end
 local m=chargeMontage()
 local flag=als and bool(als,'colossalattack?')
 local colo0=prop(pawn,'EnergyChargeColo')
 local playing=false
 local mesh0=prop(pawn,'Mesh')
 if valid(mesh0)and m then pcall(function()local ai=mesh0:GetAnimInstance();playing=valid(ai)and ai:Montage_IsPlaying(m)==true end)end
 if not(flag==true or valid(colo0)or playing)then if st then M.reported=false end;finish();return end
 if not st and not M.reported then M.reported=true;log(string.format('COLOSSAL on %s (state %s): flag=%s colo=%s montage=%s',pawn:GetFullName():match('[^.]+$')or'?',als and(als:GetFullName():match('[^.]+$')or'?')or'none',tostring(flag),tostring(valid(colo0)),tostring(playing)))end
 local now=os.clock()
 -- compare by name: UE4SS hands out a new Lua object for the same UObject on every read
 local key=pawn:GetFullName()
 if not st or st.key~=key then
  finish()
  st={pawn=pawn,key=key,charge=0,last=now,scale=M.BODY,logAt=now+1,broly=isBroly()}
  if st.broly then log('COLOSSAL Broly: dark green charge + projectile')end
  if not st.broly and SB.active()then st.look='Goku';log('COLOSSAL Goku: SPIRIT BOMB look (white core + cyan halo)')end -- CLAUDE 2410 SPIRIT_BOMB
  st.als=als
  local mpd=als and num(als,'MultiProjectileDamage')
  if mpd and mpd~=0 then st.mpd=mpd;pcall(function()als:SetPropertyValue('MultiProjectileDamage',0)end)end
  pcall(function()pawn:SetPropertyValue('ScaleProjectile',M.BODY)end)
  log('COLOSSAL charge start: body size '..M.BODY..' (native add paused, MPD '..tostring(mpd)..')')
 end
 local currentPower=als and num(als,'MultiProjectileDamage')
 if currentPower and currentPower>0 then st.mpd=currentPower end
 local audio=prop(pawn,'ColossalChargeSFX');if not valid(audio)then audio=prop(als,'ColossalChargeSFX')end
 local audioRecord=M.boostEffectAudio(audio);if audioRecord and audioRecord~=st.chargeAudio then restoreEffectAudio(st.chargeAudio);st.chargeAudio=audioRecord end
 local colo=prop(pawn,'EnergyChargeColo')
 if not valid(colo)then pcall(function()pawn:SetPropertyValue('ScaleProjectile',st.scale)end);st.last=now;return end
 local charging=true
 local mesh=prop(pawn,'Mesh');local m=chargeMontage()
 if valid(mesh)and m then
  local ok,ai=pcall(function()return mesh:GetAnimInstance()end)
  if ok and valid(ai)then local good,on=pcall(function()return ai:Montage_IsPlaying(m)end);if good then charging=on==true end end
 end
 if charging and valid(als)then pcall(function()als:SetPropertyValue('MultiProjectileDamage',0)end)
 elseif valid(als)and st.mpd and prop(als,'MultiProjectileDamage')==0 then pcall(function()als:SetPropertyValue('MultiProjectileDamage',st.mpd)end)end
 if charging and st.fired and now-(st.firedAt or 0)>1 then st.fired=nil;st.firedAt=nil;st.haloDone=nil end -- CLAUDE 2413 SB_RELEASE: a new charge after a throw
 if charging then local dt=now-st.last;st.charge=st.charge+dt;st.lift=(st.lift or 0)+st.scale*1.5*dt/M.NOTIFY end
 st.last=now
 st.scale=M.scaleAt(st.charge)
 apply(pawn,colo,st.scale,st.lift or 0)
 if now>=st.logAt then st.logAt=now+2;log(string.format('COLOSSAL %.1fs charged -> scale %.1f (x%.2f)%s',st.charge,st.scale,st.scale/M.BODY,charging and''or' held'))end
end
local function unwrap(value)local ok,o=pcall(function()return value:get()end);return ok and o or value end
local function same(a,b)return valid(a)and valid(b)and a:GetFullName()==b:GetFullName()end
function M.beforeSpawn(actor)
 if Travel.blocked()then return false end
 if not valid(actor)or not actor:GetFullName():find('ColossalBangProjectile',1,true)then return false end
 local shot=st or(released and os.clock()<=released.untilTime and released)
 if not shot then return false end
 local instigator=prop(actor,'Instigator')
 if not(same(instigator,shot.pawn)or same(instigator,shot.als))then return false end
 if shot.broly then
  tint(prop(actor,'Niagara'),true);tint(prop(actor,'Niagara2'),false)
  local n=0;for _ in pairs(tintedShots)do n=n+1 end
  if n<16 then tintedShots[actor:GetFullName()]={actor=actor,nextAt=0,untilTime=os.clock()+30}end
 elseif shot.look=='Goku'then -- CLAUDE 2410 SPIRIT_BOMB: the thrown ball keeps the white core + its own cyan halo; trail / blast cyan-white
  local nia=prop(actor,'Niagara');SB.tint(nia,true,'Goku');SB.tint(prop(actor,'Niagara2'),false,'Goku')
  shot.fired=true;shot.firedAt=os.clock();pcall(SB.release,shot) -- CLAUDE 2413 SB_RELEASE: the charge halo goes with the throw
  local n=0;for _ in pairs(tintedShots)do n=n+1 end
  if n<16 then tintedShots[actor:GetFullName()]={actor=actor,nextAt=0,untilTime=os.clock()+30,look='Goku',shotScale=shot.scale}end -- halo: SB.shotTick after the spawn
  log(string.format('COLOSSAL Goku SPIRIT BOMB shot: charge halo removed, projectile halo after the spawn (scale %.1f)',shot.scale))
 end
 M.boostEffectAudio(prop(actor,'Audio'))
 local damage=M.damageAt(shot.mpd or 0,shot.charge)
 do local okS,S=pcall(require,'goku_skill_damage');if okS and type(S)=='table'and S.scale then local okX,x=pcall(S.scale,damage);if okX and type(x)=='number'and x==x then damage=x end end end -- CLAUDE 2420 SKILL_DMG x0.1
 if damage<=0 then return false end
 actor:SetPropertyValue('Damage',damage)
 log(string.format('COLOSSAL damage power %.6g charge %.2fs -> %.6g; visual scale %.2f',shot.mpd,shot.charge,damage,shot.scale))
 return true
end
function M.start(h,logger)
 helpers=h;log=logger or function(s)print('[GokuColossal] '..s..'\n')end
 local hookOK,hookWhy=pcall(RegisterHook,'/Script/Engine.GameplayStatics:FinishSpawningActor',function(_,actor)
  local ok,why=pcall(M.beforeSpawn,unwrap(actor));if not ok then log('COLOSSAL damage hook: '..tostring(why))end
 end)
 log('COLOSSAL independent damage hook '..tostring(hookOK)..(hookOK and''or(' '..tostring(hookWhy))))
 -- CLAUDE 2433 COLOSSAL_IDLE (UE4SS.log 23.11 PERF 'goku_colossal 302-652 ms / 1629-1667 calls' per 60 s while nothing was charged): with no
 --  charge (st) and no tinted shot the engine check (pawn, flags, charge component, montage) runs every 3rd round = every 90 ms instead of
 --  30 ms; a charge start is still caught within 90 ms (the native growth notify comes every 0.33 s); charging / shots = every 30 ms as before.
 Travel.loop(30,function()if not st and next(tintedShots)==nil then M.idleN=(M.idleN or 0)+1;if M.idleN%3~=1 then return end else M.idleN=0 end -- CLAUDE 2433
  local ok,why=pcall(function()tick();refreshShots()end);if not ok then pcall(finish);st=nil;log('COLOSSAL: '..tostring(why))end end)
 Travel.listen(function()pcall(finish);st=nil;released=nil;amplified={};tintedShots={} end)
 log('COLOSSAL growth ready: body size, +10%/s while charging')
end
return M
