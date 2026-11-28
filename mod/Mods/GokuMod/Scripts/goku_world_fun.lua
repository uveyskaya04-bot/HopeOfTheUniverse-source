-- Claude 2026-11-05 job 900 (user 14:11 'not ettigim butun fikirleri kur'): WORLD FUN for GokuMod, started by goku_fun.lua with its
-- helpers (ctx). Every feature is pcall-guarded and can be switched off with Mods/GokuMod/fun_<feature>.txt = off.
--  transmission  Ctrl+1  ANLIK ISINLANMA to the LOCKED-ON enemy (job 1268, user 18:37): 2.5 m behind it (else beside it), facing it, on
--                its ground (or in the air next to it when it flies); no lock = toast 'Kilitli hedef yok'. (Old dragon ball / senzu / costume /
--                friend target list removed.)
--                job 903 (user 16:16): the real SZ Instant Transmission (EXA1_TLP): pose IN -> HT (two fingers, held) with the SZ TLP sound,
--                vanish flash, teleport, appear flash + sound, OT. Clips /Game/GokuInstantTransmission/Animations/<ALS|Flight>/ (Goku 0000_40;
--                Broly uses his own 0555 clips), sound /Game/GokuInstantTransmission/SFX/IT_TLP (ZZ_GokuInstantTransmission_P). No pak = old jump.
--  nimbus        Ctrl+2  UCAN BULUT (Kinto'un): a yellow cloud under your feet, walk / fly speed x2.5 while riding; Ctrl+2 again = dismiss
--  capsule       Ctrl+3  CAPSULE CORP dinlenme alani 6 m ahead for 3 min: inside (5 m) health + Ki +2 %/s, repairs battle damage after 3 s.
--                        Like the senzu it never starts a Zenkai: an unconfirmed low-health candidate is dropped, a confirmed one counts.
--  treasure      a rare purple COSTUME PIECE on open-world land (one at a time, first ~2 min after the first planet load, then 45 min after
--                a pickup). A piece unlocks no costume (costumes are locked: goku_costume_lock, 500 Crystals / Shenron's wish); it gives a
--                permanent +3 % power (Mods/GokuMod/treasure.txt, cap x2). Job 1583: toast text fixed (was 'all costumes already unlocked').
--                The radar shows senzu (green) and costume pieces (purple) next to the dragon balls ('S'/'C' lines in dragonballs_live).
--  fanlines      famous lines as toasts: Goku first SSJ / first UI of the session, Vegeta below 25 % health in a fight, Broly Full Power
--                ('KAKAROT!'), Gohan Beast (KameMenu adds "IT'S OVER 9000!" for the scouter).
--  battledamage  a fight of 90 s+ marks the costume as torn: best effort dirt / damage material parameters on the player's meshes +
--                toast; a senzu or 3 s in a capsule repairs it.
local M={}
local CTRL_KEYS={transmission=0x31,nimbus=0x32,capsule=0x33}
-- Claude 2026-11-15 job 1506 (user: 'capsule corp ve flying nimbusu kaldir'): UCAN BULUT (Ctrl+2) and CAPSULE CORP (Ctrl+3) removed - their
--  keys are not bound any more (Ctrl+2 / Ctrl+3 free), the code below stays on disk; the ticks still clean up a leftover actor.
M.REMOVED={[0x32]='nimbus',[0x33]='capsule'}
local function clamp(x,a,b)if x<a then return a elseif x>b then return b end return x end

function M.start(ctx)
 local valid,prop,num,toast,log=ctx.valid,ctx.prop,ctx.num,ctx.toast,function(s)ctx.log('WORLD '..s)end
 local on,readLine,writeLine,dist2=ctx.on,ctx.readLine,ctx.writeLine,ctx.dist2
 local gs,mlib,niagara=ctx.gs,ctx.mlib,ctx.niagara
 local Travel=ctx.Travel
 local W={};_G.GokuWorldFun=W
 local function shiftDown(pc)local d=false;pcall(function()d=pc:IsInputKeyDown({KeyName=FName('LeftShift')})or pc:IsInputKeyDown({KeyName=FName('RightShift')})end);return d end -- Claude 2026-11-15 job 1520 (audit #2)
 local function ctrlDown(pc)local d=false;pcall(function()d=pc:IsInputKeyDown({KeyName=FName('LeftControl')})or pc:IsInputKeyDown({KeyName=FName('RightControl')})end);return d end
 local function bind(code,fn)
  if M.REMOVED[code]then return end -- job 1506
  local act=code==CTRL_KEYS.transmission and'warp'or nil -- CLAUDE 2650 KEYBINDS (no file = Ctrl+1)
  local ok=pcall(function()if act then require('goku_keybinds').reg(act,function()Travel.queue(fn)end)else RegisterKeyBind(code,{ModifierKey.CONTROL},function()Travel.queue(fn)end)end end)
  if not ok then -- older UE4SS: plain bind, only act while Ctrl is held
   pcall(RegisterKeyBind,code,function()Travel.queue(function()local pc=ctx.player();if pc and ctrlDown(pc)then fn()end end)end)
  end
 end
 local flashSys
 local function fx(pc,pos,scale)
  if not valid(flashSys)then flashSys=ctx.load(ctx.FLASH_FX,'NiagaraSystem')end
  if not(valid(flashSys)and valid(niagara))then return end
  pcall(function()local c=niagara:SpawnSystemAtLocation(pc,flashSys,pos,{Pitch=0,Yaw=0,Roll=0},{X=scale,Y=scale,Z=scale},true,true,0,false)
   if valid(c)then W.fxList=W.fxList or{};W.fxList[#W.fxList+1]={c=c,off=os.clock()+2.5}end end)
 end
 -- Claude 2026-11-19 job 1568 FX_TRAVEL (scan 19.11d): the flash components of the old world are dropped on a map change without being
 --  read (fxTick used to call valid() on them in the new world = stale-handle crash pattern). The engine destroys them with the world.
 Travel.listen(function()W.fxList={}end)
 local function fxTick(now)
  for i=#(W.fxList or{}),1,-1 do local f=W.fxList[i]
   if now>=f.off then if valid(f.c)then pcall(function()f.c:DeactivateImmediate()end);pcall(function()f.c:K2_DestroyComponent(f.c)end)end;table.remove(W.fxList,i)end
  end
 end
 local function shapeActor(pc,meshPath,pos,scale,rgb,lightRgb,lightRadius)
  local mesh=ctx.load(meshPath,'StaticMesh');local _,mat=ctx.shapes();if not(valid(mesh)and valid(mat))then return end
  local tr={Translation=pos,Rotation={X=0,Y=0,Z=0,W=1},Scale3D=scale}
  local a=gs:BeginDeferredActorSpawnFromClass(pc,StaticFindObject('/Script/Engine.StaticMeshActor'),tr,1,nil);if not valid(a)then return end
  gs:FinishSpawningActor(a,tr)
  local c=prop(a,'StaticMeshComponent')
  if valid(c)then
   pcall(function()c:SetMobility(2)end);pcall(function()c:SetStaticMesh(mesh)end);pcall(function()c:SetCollisionEnabled(0)end)
   pcall(function()local mid=mlib:CreateDynamicMaterialInstance(pc,mat,FName('None'),0);mid:SetVectorParameterValue(FName('Color'),{R=rgb[1],G=rgb[2],B=rgb[3],A=1});c:SetMaterial(0,mid)end)
  end
  pcall(function()a:K2_SetActorScale3D(scale)end)
  local light
  if lightRgb then pcall(function()
   light=a:AddComponentByClass(StaticFindObject('/Script/Engine.PointLightComponent'),false,{Translation={X=0,Y=0,Z=60},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false)
   if valid(light)then light:SetLightColor({R=lightRgb[1],G=lightRgb[2],B=lightRgb[3],A=1},true);light:SetAttenuationRadius(lightRadius or 500);light:SetIntensity(15000);light:SetVisibility(true,false)end
  end)end
  return a,light
 end
 local function kill(a)if valid(a)then pcall(function()a:K2_DestroyActor()end)end end

 -- TREASURE (costume pieces) ---------------------------------------------------------------------------------------------------
 local TREASURE_FILE,TREASURE_EVERY,TREASURE_CAP='Mods/GokuMod/treasure.txt',2700,2 -- Claude 2026-11-21 job 2183 RESPAWN_RESTORE (user: 'dragonball vs resetlenme surelerini olmasi gerektigi gibi yap'): job 1533 test value 5 s undone (45 min after a pickup)
 local function tRead()local f=io.open(TREASURE_FILE,'r');if not f then return 0,0 end;local n=tonumber(f:read('*l')or'')or 0;local at=tonumber(f:read('*l')or'')or 0;f:close();return n,at end
 local function tWrite(n,at)local f=io.open(TREASURE_FILE,'w');if f then f:write(tostring(n)..'\n'..tostring(at));f:close()end end
 local function tFactor(n)return math.min(TREASURE_CAP,1.03^n)end
 _G.GokuTreasurePower=on('treasure')and tFactor((tRead()))or 1
 local treasure={world=nil,piece=nil,tryAt=0}
 Travel.listen(function()treasure.piece=nil;treasure.world=nil end)
 local function treasureTick(pc,pawn,now)
  if not on('treasure')then _G.GokuTreasurePower=1;return end
  local n,nextAt=tRead();_G.GokuTreasurePower=tFactor(n) -- job 2183: the 1533 wait cut is gone
  local w=pc:GetWorld();local wn=valid(w)and w:GetFullName()or''
  if wn~=treasure.world then treasure.world=wn;treasure.piece=nil;treasure.tryAt=now+120 end -- job 2183: 1533 test value 5 undone
  if not wn:find('Planet',1,true)then return end
  if treasure.piece and not valid(treasure.piece.actor)then treasure.piece=nil end
  local P=pawn:K2_GetActorLocation()
  if not treasure.piece then
   if now<treasure.tryAt or os.time()<nextAt or not ctx.shapes()then return end
   treasure.tryAt=now+30;pcall(ctx.scanWater,pc)
   local placed=0
   for _=1,30 do -- job 904: more candidates, open sky + terrain only (shared ground test in goku_fun)
    local ang=math.random()*math.pi*2;local r=(60+math.random()*440)*100
    local x,y=P.X+math.cos(ang)*r,P.Y+math.sin(ang)*r;local z=ctx.ground(pc,pawn,x,y,P.Z)
    if z then
     local a,l=shapeActor(pc,'/Engine/BasicShapes/Cube.Cube',{X=x,Y=y,Z=z+30},{X=.3,Y=.3,Z=.3},{.65,.2,1},{.7,.25,1},600)
     if a then placed=1;treasure.checkAt=now+30;treasure.piece={actor=a,light=l,pos={X=x,Y=y,Z=z+30}};log(string.format('TREASURE spawned %.0f m',r/100));toast('Yakinlarda NADIR bir KOSTUM PARCASI var! (radarda mor)',.75,.4,1,5)end
     break
    end
   end
   if ctx.passDone then pcall(ctx.passDone,pc,'TREASURE',placed)end
   return
  end
  if ctx.skyClear and now>=(treasure.checkAt or 0)then treasure.checkAt=now+30 -- job 904: a piece under a roof is moved
   if not ctx.skyClear(pc,pawn,treasure.piece.pos.X,treasure.piece.pos.Y,treasure.piece.pos.Z-30)then kill(treasure.piece.actor);treasure.piece=nil;treasure.tryAt=now+1;log('TREASURE moved: was under a roof');return end
  end
  pcall(function()treasure.piece.actor:K2_SetActorRotation({Pitch=0,Yaw=(now*60)%360,Roll=0},false)end)
  if dist2(treasure.piece.pos,P)<400*400 then
   kill(treasure.piece.actor);treasure.piece=nil
   n=n+1;tWrite(n,os.time()+TREASURE_EVERY);_G.GokuTreasurePower=tFactor(n);pcall(ctx.playReward,pc)
   toast(string.format('NADIR KOSTUM PARCASI! Kilitli kostum acmaz (Kristal / Shenron ile acilir): kalici guc +%%3 (toplam x%.3g)',tFactor(n)),.75,.4,1,6)
   log('TREASURE picked '..n)
  end
 end
 function W.liveLines()
  local t={}
  local b=ctx.senzuBean();if b and b.pos and valid(b.actor)then t[#t+1]=string.format('S %.0f %.0f %.0f',b.pos.X,b.pos.Y,b.pos.Z)end
  local p=treasure.piece;if p and valid(p.actor)then t[#t+1]=string.format('C %.0f %.0f %.0f',p.pos.X,p.pos.Y,p.pos.Z)end
  return t
 end

 -- INSTANT TRANSMISSION -----------------------------------------------------------------------------------------------------------
 local it={cool=0}
 local IT_ROOT='/Game/GokuInstantTransmission'
 local itLib
 local function itAsset(path,class)
  if not valid(itLib)then itLib=ctx.load(IT_ROOT..'/Runtime/GokuInstantTransmissionLibrary.GokuInstantTransmissionLibrary','ObjectLibrary')end -- rooted by ctx.load
  return ctx.load(path,class)
 end
 local function meshKind(mesh)
  local sk;pcall(function()sk=mesh:GetPropertyValue('SkeletalMesh'):GetPropertyValue('Skeleton'):GetFullName()end)
  if sk and(sk:find('UE4_Mannequin',1,true)or sk:find('SuperheroFlight',1,true))then return'Flight'end
  return'ALS'
 end
 local function itClip(fam,kind,part)
  local n=(fam=='Broly'and'A_0555_K_SKL_a001_SKL1_'or'A_0000_40_K_SKL_a001_SKL1_')..part
  local a=itAsset(IT_ROOT..'/Animations/'..kind..'/'..n..'.'..n,'AnimSequence')
  if not a and fam=='Broly'then return itClip('Goku',kind,part)end
  return a
 end
 local function itPlay(seq,part,rate)
  local a=itClip(seq.fam,seq.kind,part);if not(a and valid(seq.mesh))then return false end
  return pcall(function()seq.mesh:GetAnimInstance():PlaySlotAnimationAsDynamicMontage(a,FName(seq.kind=='Flight'and'Interaction'or'FullBody'),.05,.12,rate,1,-1,0)end)
 end
 local function itSound(pawn)
  local s=itAsset(IT_ROOT..'/SFX/IT_TLP.IT_TLP','SoundWave');if not s then return false end
  pcall(function()gs:SpawnSoundAttached(s,prop(pawn,'RootComponent'),FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,1.6,1,0,nil,nil,true)end)
  return true
 end
 -- job 1268: the game's own lock-on target = LockONActor on the player character (PlayerReference, else the pawn), as goku_fun.lua /
 -- goku_u_replay.lua / goku_broly_opponent.lua read it; a dead target (Health / HealthAI <= 0) counts as no lock
 local function lockTarget(pawn,owner)
  local t=valid(owner)and prop(owner,'LockONActor')or nil;if not valid(t)then t=prop(pawn,'LockONActor')end
  if not valid(t)or t==pawn or t==owner then return end
  local h=num(prop(t,'Health'))or num(prop(t,'HealthAI'));if h and h<=0 then return end
  return t
 end
 -- spot 2.5 m behind the target (its back = against its facing), else left / right / in front; grounded targets: the trace ground at
 -- that spot must be within 2.5 m of the target's feet level (no cliff / roof / pit), the pawn is put 100 cm above it; flying targets: same height
 local function itSpot(pc,pawn,T,yaw)
  local r=math.rad(yaw);local fx_,fy_=math.cos(r),math.sin(r)
  local gT=ctx.ground(pc,pawn,T.X,T.Y,T.Z);local air=not gT or T.Z-gT>300
  for _,d in ipairs({{-fx_,-fy_},{-fy_,fx_},{fy_,-fx_},{fx_,fy_}})do
   local x,y=T.X+d[1]*250,T.Y+d[2]*250
   if air then return{X=x,Y=y,Z=T.Z}end
   local g=ctx.ground(pc,pawn,x,y,T.Z)
   if g and math.abs(g-gT)<250 then return{X=x,Y=y,Z=g+100}end
  end
  return{X=T.X-fx_*250,Y=T.Y-fy_*250,Z=T.Z+60} -- nothing valid around it: behind it at its height
 end
 bind(CTRL_KEYS.transmission,function()local ok,e=pcall(function()
  if not on('transmission')then return end
  local pc,pawn=ctx.player();if not pc then return end
  if shiftDown(pc)and not(package.loaded.goku_keybinds and(package.loaded.goku_keybinds.get('warp')or{}).shift)then return end -- CLAUDE 2650 KEYBINDS -- Claude 2026-11-15 job 1520 (audit #2): Ctrl+Shift+1 = Potara (GokuMod main.lua), UE4SS also fires the Ctrl+1 bind
  local now=os.clock();if now<it.cool then return end
  local owner=select(3,ctx.player())
  local tgt=lockTarget(pawn,owner);if not tgt then toast('Kilitli hedef yok',.8,.6,.4,2);return end
  it.cool=now+1.2*(tonumber(rawget(_G,'GokuHeroCooldownX'))or 1) -- job 1398 ZAMAN YOLCUSU
 
  local P=pawn:K2_GetActorLocation();local T=tgt:K2_GetActorLocation()
  local ty=0;pcall(function()ty=tgt:K2_GetActorRotation().Yaw end)
  local dest=itSpot(pc,pawn,T,ty);local dx,dy=T.X-dest.X,T.Y-dest.Y
  local t={label='Kilitli hedef',d=dist2(T,P)}
  local yawTo=math.deg(math.atan(dy,dx))
  local fam;pcall(function()fam=ctx.api.familyOf(ctx.api.currentForm())end)
  local mesh=prop(pawn,'Mesh');local seq={t0=now,pc=pc,pawn=pawn,mesh=mesh,kind=valid(mesh)and meshKind(mesh)or'ALS',fam=fam,dest=dest,yaw=yawTo,stage=0,label=t.label,d=t.d,tgt=tgt}
  if itPlay(seq,'IN',1)then
   it.seq=seq;it.cool=now+1.6;pcall(itSound,pawn) -- SZ: IN 0.17 s -> HT (two fingers) -> vanish; the loop below does the rest
  else -- no ZZ_GokuInstantTransmission_P: the old instant jump
   fx(pc,P,.12);pawn:K2_SetActorLocation(dest,false,{},true)
   pcall(function()pawn:K2_SetActorRotation({Pitch=0,Yaw=seq.yaw,Roll=0},true)end)
   fx(pc,dest,.12);pcall(ctx.playReward,pc)
  end
  toast(string.format('ANLIK ISINLANMA: kilitli hedef (%.0f m)',math.sqrt(t.d)/100),.5,.9,1,3)
  log('TRANSMISSION '..t.label)
 end);if not ok then log('TRANSMISSION '..tostring(e))end end)

 -- job 903: Instant Transmission timeline on its own 50 ms loop (idle = one table check)
 local IT_HT,IT_VANISH,IT_END=.17,.5,1.1
 Travel.listen(function()it.seq=nil end)
 Travel.loop(50,function()local seq=it.seq;if not seq then return end
  local ok,e=pcall(function()
   local now=os.clock();local t=now-seq.t0
   if not valid(seq.pawn)then it.seq=nil;return end
   if seq.stage==0 and t>=IT_HT then seq.stage=1;itPlay(seq,'HT',.5)end -- two fingers to the forehead, held twice as long
   if seq.stage==1 and t>=IT_VANISH then seq.stage=2
    local P=seq.pawn:K2_GetActorLocation();fx(seq.pc,P,.14)
    if seq.tgt and valid(seq.tgt)then pcall(function() -- job 1268: the target moved during the 0.5 s wind-up -> fresh spot behind it
     local T=seq.tgt:K2_GetActorLocation();local ty=0;pcall(function()ty=seq.tgt:K2_GetActorRotation().Yaw end)
     seq.dest=itSpot(seq.pc,seq.pawn,T,ty);seq.yaw=math.deg(math.atan(T.Y-seq.dest.Y,T.X-seq.dest.X))
    end)end
    seq.pawn:K2_SetActorLocation(seq.dest,false,{},true)
    pcall(function()seq.pawn:K2_SetActorRotation({Pitch=0,Yaw=seq.yaw,Roll=0},true)end)
    fx(seq.pc,seq.dest,.14);pcall(itSound,seq.pawn);itPlay(seq,'OT',2)
    log('TRANSMISSION '..seq.label..' ('..seq.kind..', '..tostring(seq.fam)..')')
   end
   if t>=IT_END then it.seq=nil end
  end)
  if not ok then it.seq=nil;log('TRANSMISSION seq '..tostring(e))end
 end)

 -- NIMBUS --------------------------------------------------------------------------------------------------------------------
 local nim={}
 local SPEED_KEYS={'MaxFlySpeed','MaxWalkSpeed'}
 local function nimbusOff(msg)
  if nim.cm and valid(nim.cm)then for _,k in ipairs(SPEED_KEYS)do local b=nim.base and nim.base[k];if b then pcall(function()nim.cm:SetPropertyValue(k,b)end)end end end
  kill(nim.actor);nim={}
  if msg then toast('UCAN BULUT gitti',1,.85,.3,2)end
 end
 Travel.listen(function()nim={}end)
 bind(CTRL_KEYS.nimbus,function()local ok,e=pcall(function()
  if not on('nimbus')then return end
  if nim.actor then nimbusOff(true);return end
  local pc,pawn=ctx.player();if not pc then return end
  local P=pawn:K2_GetActorLocation()
  local a=shapeActor(pc,'/Engine/BasicShapes/Sphere.Sphere',{X=P.X,Y=P.Y,Z=P.Z-105},{X=2.2,Y=1.6,Z=.45},{1,.85,.25},{1,.85,.3},700)
  if not a then toast('UCAN BULUT olusturulamadi',1,.4,.4,3);return end
  pcall(function()a:K2_AttachToActor(pawn,FName('None'),1,1,1,false)end)
  local cm=prop(pawn,'CharacterMovement');nim={actor=a,cm=valid(cm)and cm or nil,base={},applied={}}
  if nim.cm then for _,k in ipairs(SPEED_KEYS)do local v=num(prop(cm,k));if v then nim.base[k]=v;nim.applied[k]=v*2.5;pcall(function()cm:SetPropertyValue(k,v*2.5)end)end end end
  fx(pc,{X=P.X,Y=P.Y,Z=P.Z-100},.1)
  toast('KINTO\'UN! Ucan bulut geldi: hiz x2.5 (Ctrl+2: gonder)',1,.85,.3,4);log('NIMBUS on')
 end);if not ok then log('NIMBUS '..tostring(e))end end)
 local function nimbusTick()
  if not nim.actor then return end
  if not valid(nim.actor)or not on('nimbus')then nimbusOff(false);return end
  if nim.cm and valid(nim.cm)then for _,k in ipairs(SPEED_KEYS)do
   local cur=num(prop(nim.cm,k))
   if cur and nim.applied[k]and math.abs(cur-nim.applied[k])>1 then nim.base[k]=cur;nim.applied[k]=cur*2.5;pcall(function()nim.cm:SetPropertyValue(k,cur*2.5)end)end -- another system set a new base speed
  end end
 end

 -- BATTLE DAMAGE ---------------------------------------------------------------------------------------------------------------
 local DAMAGE_PARAMS={'Damage','DamageRate','DamageAmount','Dirt','DirtAmount','Dirty','Wet','Wetness','Scratch','Torn'}
 local bd={on=false,applyAt=0}
 local function meshes(pawn)
  local out={};local cls=StaticFindObject('/Script/Engine.SkeletalMeshComponent')
  pcall(function()local list=pawn:K2_GetComponentsByClass(cls) -- job 1023: ipairs over the TArray userdata never ends -> ForEach / bounded
   local function add(c)local ok,x=pcall(function()return c:get()end);if ok and x then c=x end;if valid(c)then out[#out+1]=c end end
   local fe;pcall(function()fe=list and list.ForEach end)
   if type(fe)=='function'then list:ForEach(function(_,c)add(c)end)elseif type(list)=='table'then for i=1,math.min(#list,64)do add(list[i])end end end)
  return out
 end
 local function paint(pawn,v)
  for _,c in ipairs(meshes(pawn))do
   for _,p in ipairs(DAMAGE_PARAMS)do pcall(function()c:SetScalarParameterValueOnMaterials(FName(p),v)end)end
   pcall(function()c:SetVectorParameterValueOnMaterials(FName('DirtColor'),{X=.22,Y=.17,Z=.12})end)
  end
 end
 function W.repair(why)
  if not bd.on then return end
  bd.on=false;local _,pawn=ctx.player();if pawn then pcall(paint,pawn,0)end
  toast('Kiyafetin onarildi ('..tostring(why)..')',.6,.9,1,3);log('BATTLE_DAMAGE repaired '..tostring(why))
 end
 -- job 1402b NO_BATTLE_DAMAGE (user 23:09 'VS boyunca kirlenen-yirtilan kiyafet mantigini cikar'): shelved, the costume always stays
 --  clean; a torn look from before is cleaned silently. Hidden switch: Mods/GokuMod/battle_damage_enable.txt = on (default off).
 local bdGate={at=-10,on=false}
 local function bdAllowed(now)
  if now-bdGate.at>=2 or now<bdGate.at then bdGate.at=now;bdGate.on=((readLine('Mods/GokuMod/battle_damage_enable.txt')or''):lower():match('^%s*on'))~=nil end
  return bdGate.on
 end
 W.battleDamageAllowed=function()return bdAllowed(os.clock())end
 local function damageTick(pawn,now)
  if not bdAllowed(now)then if bd.on then bd.on=false;pcall(paint,pawn,0);log('BATTLE_DAMAGE cleaned (job 1402b: shelved)')end;return end
  if not on('battledamage')then if bd.on then W.repair('kapali')end;return end
  local inFight,secs=ctx.fight()
  if inFight and secs>=90 and not bd.on then bd.on=true;bd.applyAt=0;toast('Uzun savas: kiyafetin yirtildi! (senzu onarir)',.9,.6,.4,4);log('BATTLE_DAMAGE on')end
  if bd.on and now>=bd.applyAt then bd.applyAt=now+2;pcall(paint,pawn,1)end -- re-applied: a form change rebuilds the meshes
 end

 -- CAPSULE ---------------------------------------------------------------------------------------------------------------------
 local cap={}
 local function capOff()kill(cap.plate);kill(cap.ball);cap={}end
 Travel.listen(function()cap={}end)
 bind(CTRL_KEYS.capsule,function()local ok,e=pcall(function()
  if not on('capsule')then return end
  local pc,pawn=ctx.player();if not pc then return end
  local now=os.clock();if cap.cool and now<cap.cool then return end
  capOff();cap.cool=now+5
  local P=pawn:K2_GetActorLocation();local yaw=0;pcall(function()yaw=pawn:K2_GetActorRotation().Yaw end)
  local x,y=P.X+math.cos(math.rad(yaw))*600,P.Y+math.sin(math.rad(yaw))*600
  local z=ctx.ground(pc,pawn,x,y,P.Z)or(P.Z-90)
  local plate=shapeActor(pc,'/Engine/BasicShapes/Cylinder.Cylinder',{X=x,Y=y,Z=z+3},{X=8,Y=8,Z=.06},{.92,.95,1},{1,.85,.6},900)
  if not plate then toast('KAPSUL acilamadi',1,.4,.4,3);return end
  local ball=shapeActor(pc,'/Engine/BasicShapes/Sphere.Sphere',{X=x,Y=y,Z=z+60},{X=.6,Y=.6,Z=.9},{.3,.55,1},nil)
  cap={plate=plate,ball=ball,pos={X=x,Y=y,Z=z},untilAt=now+180,cool=now+5,restFor=0}
  fx(pc,{X=x,Y=y,Z=z+80},.15)
  toast('CAPSULE CORP! Dinlenme alani 3 dk (icinde can + ki dolar)',.5,.8,1,4);log('CAPSULE open')
 end);if not ok then log('CAPSULE '..tostring(e))end end)
 local function capsuleTick(pawn,owner,now,dt)
  if not cap.plate then return end
  if not valid(cap.plate)or now>=cap.untilAt or not on('capsule')then capOff();toast('Kapsul kapandi',.6,.8,1,2);return end
  local P=pawn:K2_GetActorLocation();local dx,dy=P.X-cap.pos.X,P.Y-cap.pos.Y
  if dx*dx+dy*dy>500*500 or math.abs(P.Z-cap.pos.Z)>400 then cap.restFor=0;return end
  cap.restFor=cap.restFor+dt
  local zen=ctx.zen();if zen and zen.cand and not zen.low then zen.cand=nil end -- like the senzu: never confirms a Zenkai by itself
  local hp,max=ctx.health(owner)
  if hp and max and hp>0 and hp<max then pcall(function()owner:SetPropertyValue('HealthPlayer',math.min(max,hp+max*.02*dt))end)end
  local ki,km=num(prop(owner,'KiMeter')),num(prop(owner,'KiMeterMaximum'))
  if ki and km and ki<km then pcall(function()owner:SetPropertyValue('KiMeter',math.min(km,ki+km*.02*dt))end)end
  if cap.restFor>=3 then W.repair('kapsul')end
 end

 -- CLAUDE 2441 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): FAN LINES (shelved since job 1120, opt-in fun_fanlines.txt) removed - no file read per second.

 -- QUEST BOARD rewards (job 1150, user 22:13): GokuKameMenu goku_quest_board appends "<seq> <name>" to Mods/GokuMod/quest_reward.txt
 -- when a listed rival is beaten. Each new seq: a senzu if none is carried, otherwise +1 % permanent power (1.01^n, cap x1.5).
 -- Mods/GokuMod/quest_power.txt = "<rewards given as power>\n<last seq handled>". _G.GokuQuestPower is multiplied in by goku_fun.
 local QREW,QPOW,QCAP='Mods/GokuMod/quest_reward.txt','Mods/GokuMod/quest_power.txt',1.5
 local function qRead()local f=io.open(QPOW,'r');if not f then return 0,0 end;local n=tonumber(f:read('*l')or'')or 0;local q=tonumber(f:read('*l')or'')or 0;f:close();return n,q end
 local function qWrite(n,q)local f=io.open(QPOW,'w');if f then f:write(tostring(n)..'\n'..tostring(q));f:close()end end
 local function qFactor(n)return math.min(QCAP,1.01^n)end
 do local n=qRead();_G.GokuQuestPower=qFactor(n)end
 pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then local n=qRead();_G.GokuQuestPower=qFactor(n);_G.GokuTreasurePower=on('treasure')and tFactor((tRead()))or 1 end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
 local qAt=0
 local function questTick(pc,now)
  if now<qAt then return end;qAt=now+2
  local f=io.open(QREW,'r');if not f then return end
  local n,last=qRead();local maxSeq=last;local todo={}
  for l in f:lines()do local q,nm=l:match('^(%d+)%s*(.*)$');q=tonumber(q);if q and q>last then todo[#todo+1]={q=q,name=nm};if q>maxSeq then maxSeq=q end end end
  f:close()
  if #todo==0 then return end
  table.sort(todo,function(a,b)return a.q<b.q end)
  for _,t in ipairs(todo)do
   local held=0;local sf=io.open('Mods/GokuMod/senzu.txt','r');local nextAt='0'
   if sf then held=tonumber(sf:read('*l')or'')or 0;nextAt=sf:read('*l')or'0';sf:close()end
   if held<1 and on('senzu')then
    local wf=io.open('Mods/GokuMod/senzu.txt','w');if wf then wf:write('1\n'..tostring(nextAt));wf:close()end
    toast('GOREV ODULU: SENZU FASULYESI (H: ye)',.4,1,.3,5);log('QUEST reward senzu ('..tostring(t.name)..')')
   else
    n=n+1;_G.GokuQuestPower=qFactor(n)
    toast(string.format('GOREV ODULU: kalici +%%1 guc (toplam x%.2f)',qFactor(n)),1,.85,.25,5);log('QUEST reward power '..n..' ('..tostring(t.name)..')')
   end
   pcall(ctx.playReward,pc)
  end
  qWrite(n,maxSeq)
 end
 local last=os.clock()
 function W.tick(pc,pawn,owner,now)
  local dt=clamp(now-last,0,1);last=now
  local function g(name,fn,...)local ok,e=pcall(fn,...);if not ok and W['err'..name]~=tostring(e)then W['err'..name]=tostring(e);log(name..' '..tostring(e))end end
  g('FX',fxTick,now)
  g('TREASURE',treasureTick,pc,pawn,now)
  g('NIMBUS',nimbusTick)
  g('CAPSULE',capsuleTick,pawn,owner,now,dt)
  g('BATTLE_DAMAGE',damageTick,pawn,now)
  g('QUEST',questTick,pc,now)
 end
 log('ready (Ctrl+1 isinlanma; UCAN BULUT / KAPSUL removed, job 1506)')
 return W
end
return M
