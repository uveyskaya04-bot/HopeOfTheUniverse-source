-- Power-relative time ("ZAMAN" option in the skill menu).
--   * Power rating (PR) = sqrt(max health * best damage stat), same damage fields for both sides.
--     Player form health is uncapped for rating only; actual game health is untouched.
--     For the player
--     (native ground actor: HealthMaximumPlayer + strongest damage stat, which
--     already include the form multipliers) and for every enemy (Dajir: HealthMax
--     + Damage, ALS NPCs: highest HealthAI seen + MeleeDamage).
--   * Reference enemy: KILIT = the locked-on target, EN GUCLU = strongest enemy
--     within RADIUS.
--   * Player stronger by r: the world (global time dilation) runs at 1/r and the
--     player gets CustomTimeDilation r, so only the player keeps normal speed.
--   * Enemy stronger by r: world stays normal, that enemy alone speeds up (max 10x).
--   * Enemies weaker than 10% of the player's PR cannot stun the player.
-- All writes are restored when the option is switched off.
local PowerFraction=require("goku_power_fraction")
local M={}
-- Claude 2026-11-18 job 1534 STALE_HANDLE: M.comparison (read by goku_fight / combo / target_hud / beam_clash / quest_board / cs_punch)
--  is only served while the tick that made it is fresh (0.6 s); after a pause the readers get nil instead of an old actor handle.
setmetatable(M,{__index=function(t,k)if k=='comparison'then local c=rawget(t,'_cmp');if c and os.clock()-(rawget(t,'_cmpAt')or-1e9)<=.6 then return c end end end})
local function valid(o) if not o then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end -- CLAUDE 2983 (21:05 'attempt to call a string value (method IsValid)'): stale handle = not valid
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function prop(o,k) local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end

M.MODES={'off','lock','strongest'}
M.LABEL={off='ZAMAN: KAPALI',lock='ZAMAN: KILIT HEDEF',strongest='ZAMAN: EN GUCLU'}
M.RADIUS=6000          -- 60 m
M.MIN_WORLD=0.000001       -- near freeze; never zero, so player compensation stays finite
M.MAX_ENEMY=10        -- user: stronger enemies at most 10x faster
M.STUN_IMMUNE=0.10     -- weaker than 10% of my PR -> cannot stun me
local file='Mods/GokuKameMenu/kame_tempo.txt'
M.mode='off'
do local ok,f=pcall(io.open,file,'r');if ok and f then local s=f:read('*l');f:close();if M.LABEL[s] then M.mode=s end end end
function M.cycle()
    local i=1;for k,v in ipairs(M.MODES) do if v==M.mode then i=k end end
    M.mode=M.MODES[i%#M.MODES+1]
    pcall(function()local f=io.open(file,'w');if f then f:write(M.mode);f:close() end end)
end
M.active=false -- read by the Kamehameha engine (real-time timing while the world is slowed)

-- Native Blueprint turn functions can snap to the target even with a tiny dt.
-- Guard only tracked, slowed enemies; no scans or asset loading in native hooks.
M.reactions={}
local rotationHooks=false
local function unwrap(v)
    local ok,o=pcall(function()return v:get()end);return ok and o or v
end
local function angle(v)return (v+180)%360-180 end
-- CLAUDE 2560 LOAD_LIGHT (user 23.11 17:25 'elinden geldigince yuku hafiflet'; UE4SS.log 17:13-17:15 PERF 'hook goku_tempo:K2_SetActorLocationAndRotation
--  5530-6557 ms / 5739-6611 calls' per 60 s = ~0.9 ms per call while ZAMAN slows an enemy): the hooks fire for EVERY actor move / turn of the
--  game, and each call scanned all its arguments (pcalls) and asked GetFullName before finding out the actor is not a slowed one. Now the
--  caller's address is checked first against M.reactAddr = the addresses of the actors / controllers that have a M.reactions entry
--  (rebuilt every tempo tick, a new entry is added at once). Not in the set -> return (the old code also did nothing for them); in the set,
--  no set yet (nil) or no address readable -> the unchanged old path. Same rotations, same counters, same logs.
local function ctxAddr(c)local o=unwrap(c);return o:GetAddress()end
local function rotationGuard(context,newRotation)
    if not next(M.reactions)then return end
    local a=unwrap(context);if not valid(a)then return end
    local entry=M.reactions[a:GetFullName()];if not entry then return end
    local rot=unwrap(newRotation)
    if not rot then return end
    for _,k in ipairs({'Pitch','Yaw','Roll'})do
        if not finite(rot[k]) or not finite(entry.rotation[k])then return end
    end
    local now=entry.clock()
    local elapsed=math.max(0,math.min(.1,now-entry.last));entry.last=now
    local limit=720*entry.speed*elapsed
    for _,k in ipairs({'Pitch','Yaw','Roll'})do
        local diff=angle(rot[k]-entry.rotation[k])
        local result=angle(entry.rotation[k]+math.max(-limit,math.min(limit,diff)))
        rot[k]=result;entry.rotation[k]=result
    end
    -- RemoteUnrealParam:get may expose a copied rotator; write it back.
    if newRotation.set then newRotation:set({Pitch=rot.Pitch,Yaw=rot.Yaw,Roll=rot.Roll})end
    M.rotationHits=(M.rotationHits or 0)+1
end
local function ensureRotationHooks(log)
    if rotationHooks then return end
    rotationHooks=true;M.rotationHookStatus={}
    for _,path in ipairs({'/Script/Engine.Actor:K2_SetActorRotation','/Script/Engine.Controller:SetControlRotation','/Script/Engine.Actor:K2_SetActorLocationAndRotation'})do
        local ok,a,b=pcall(RegisterHook,path,function(context,...)
            if not next(M.reactions)then return end -- job 1534 PERF: nothing slowed = no work (these fire for every actor turn in the game)
            do local RA=M.reactAddr;if RA then local okA,ad=pcall(ctxAddr,context);if okA and ad~=nil and not RA[ad]then return end end end -- CLAUDE 2560 LOAD_LIGHT: not a slowed actor -> nothing to guard
            -- Native hook versions may expose ReturnValue before arguments.
            -- Select the actual rotator by structure, never a boolean/FVector.
            local rotation
            for i=1,select('#',...)do
                local candidate=select(i,...)
                local ok,isRot=pcall(function()
                    local v=unwrap(candidate)
                    return v and finite(v.Pitch) and finite(v.Yaw) and finite(v.Roll)
                end)
                if ok and isRot then rotation=candidate;break end
            end
            if not rotation then return end
            local good,why=pcall(rotationGuard,context,rotation)
            if not good and M.lastRotationError~=tostring(why)then M.lastRotationError=tostring(why);log('TEMPO rotation guard '..tostring(why))end
        end)
        M.rotationHookStatus[path]=ok
        log('TEMPO rotation hook '..path..' ready='..tostring(ok))
    end
end
require('goku_travel_guard').listen(function()M.reactions={}end)

function M.new(helpers,log)
    local t={}
    ensureRotationHooks(log)
    local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local lookValues={}
    local facingValues={}
    local function facingWrite(a,k,value)
        if not valid(a)then return end
        local n=a:GetFullName();local e=facingValues[n]
        if not e then e={actor=a,values={}};facingValues[n]=e end
        if e.values[k]==nil then
            local old=prop(a,k)
            if old==nil then return end
            if k=='RotationRate'then old={Pitch=old.Pitch,Yaw=old.Yaw,Roll=old.Roll}end
            e.values[k]={original=old}
        end
        a:SetPropertyValue(k,value)
    end
    local function restoreFacing()
        for _,e in pairs(facingValues)do if valid(e.actor)then
            for k,v in pairs(e.values)do pcall(function()e.actor:SetPropertyValue(k,v.original)end)end
        end end
        facingValues={}
    end
    local settings,originalMinimum,settingsName
    local settingsClass=StaticFindObject('/Script/Engine.WorldSettings')
    local function restoreLook()
        for _,entry in pairs(lookValues)do
            if valid(entry.actor)then for k,v in pairs(entry.values)do
                pcall(function()
                    local cur=prop(entry.actor,k)
                    if finite(cur) and math.abs(cur-v.written)<=math.max(1,math.abs(v.written))*1e-6 then entry.actor:SetPropertyValue(k,v.base)end
                end)
            end end
        end
        lookValues={}
    end
    local function compensateLook(a,factor)
        if not valid(a)then return end
        local n=a:GetFullName();local entry=lookValues[n]
        if not entry then entry={actor=a,values={}};lookValues[n]=entry end
        for _,k in ipairs({'LookLeft/RightRate','LookUp/DownRate','BaseTurnRate','BaseLookUpRate'})do
            local cur=prop(a,k)
            if finite(cur)then
                local v=entry.values[k]
                if not v then v={base=cur,written=cur};entry.values[k]=v
                elseif math.abs(cur-v.written)>math.max(1,math.abs(v.written))*1e-6 then v.base=cur end
                v.written=v.base*factor;a:SetPropertyValue(k,v.written)
            end
        end
    end
    local function allowNearFreeze(pc)
        if not valid(settings) and valid(settingsClass)then
            local ok,o=pcall(function()return gameplay:GetActorOfClass(pc,settingsClass)end)
            if ok and valid(o)then settings=o;originalMinimum=prop(o,'MinGlobalTimeDilation');pcall(function()settingsName=o:GetFullName()end)end
        end
        if valid(settings) and finite(originalMinimum)then
            pcall(function()settings:SetPropertyValue('MinGlobalTimeDilation',math.min(originalMinimum,M.MIN_WORLD))end)
        end
    end
    local enemies,known,notified={},{},false
    local cachedNames={}
    local lastScan=-math.huge
    local pendingNew
    local touched={}       -- actor name -> actor whose CustomTimeDilation we changed
    local maxHealth={}     -- ALS NPC: highest HealthAI seen
    local worldSet=false
    local lastLog,lastRef,lastRatio=0,nil,nil
    local function name(o)
        -- IsValid=false objects must never reach GetFullName (native AV is not
        -- catchable with pcall). Retired discovery entries can stay in the cache.
        if not valid(o)then return '' end
        local ok,n=pcall(function()return o:GetFullName()end);return ok and n or ''
    end
    local function add(a)
        if not valid(a) then return end
        local n=name(a)
        if n:find('Default__',1,true) or known[n] then return end
        known[n]=true;cachedNames[a]=n;enemies[#enemies+1]=a
    end
    -- Enemy discovery: FindAllOf every 3 s, only while the option is on (UE4SS's
    -- NotifyOnNewObject only reports the exact class, so subclasses such as
    -- Senzusim_C were missed).
    local function ensureList()
        if os.time()-lastScan<10 then return end -- Claude 2026-10-18: FindAllOf x3 every 3 s caused periodic hitches
        lastScan=os.time()
        for _,cls in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'}) do
            for _,a in ipairs(FindAllOf(cls) or {}) do add(a) end
        end
        if not notified then notified=true;log('TEMPO enemy list ready: '..#enemies) end
    end
    -- Crash fix (2026-10-17 14:41/14:43, both ~20 s after start): the enemy
    -- list survived a map change and the 10 Hz tick touched actors of the
    -- world being torn down. Now: only run for a real gameplay pawn that has
    -- existed for a few seconds, and drop every cached handle on world change.
    local worldName
    local function playerActors()
        local pc=helpers.GetPlayerController();if not valid(pc) then return end
        local pawn=pc:K2_GetPawn();if not valid(pawn) then return end
        local pn=name(pawn)
        if not (pn:find('MannequinCharacter_C',1,true) or pn:find('BP_Player_C',1,true) or pn:find('Dajir_Character_C',1,true)) then return end
        local age=0;pcall(function()age=pawn:GetGameTimeSinceCreation()end)
        if age<6 then return end
        local w=name(pawn:GetWorld())
        if w~=worldName then
            worldName=w;enemies={};known={};touched={};maxHealth={};worldSet=false;M.active=false;lastScan=-math.huge
            lookValues={};settings=nil;originalMinimum=nil;M.reactions={}
        end
        local ground=prop(pawn,'PlayerReference')
        if not valid(ground) then ground=pawn end
        return pc,pawn,ground
    end
    local damageKeys={'Damage','MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','ExtinctionDamage'}
    local function positive(o,keys)
        for _,k in ipairs(keys)do local v=prop(o,k);if finite(v) and v>0 then return v,k end end
    end
    local function bestDamage(a)
        local best,key=0,nil
        for _,k in ipairs(damageKeys)do local v=prop(a,k);if finite(v) and v>best then best,key=v,k end end
        return best,key
    end
    local function rating(hp,dmg)
        -- Avoid overflowing the intermediate product for very high custom forms.
        local pr=math.sqrt(hp)*math.sqrt(dmg)
        if finite(pr) and pr>0 then return pr end
    end
    local function playerPR(ground)
        local hp=positive(ground,{'HealthMaximumPlayer'})
        local dmg,damageKey=bestDamage(ground)
        if not hp then return end
        if dmg<=0 and PowerFraction.fraction()~=0 then return end
        local healthSource='HealthMaximumPlayer'
        -- GokuMod caps engine health at 1.9B for int32 safety. Power comparison
        -- must retain virtual form-scaled health so a 50x form remains 50x PR.
        if hp>=1900000000 then
            local buffer=prop(ground,'SaveBuffer');local base=valid(buffer) and prop(buffer,'HealthNumberStat')
            local factor=prop(ground,'TransformMultipler')
            if finite(base) and base>0 and finite(factor) and factor>0 then
                local virtual=math.max(6,math.min(1900000000,base))*factor
                if finite(virtual) and virtual>hp then hp=virtual;healthSource='uncapped form health' end
            end
        end
        local fraction=PowerFraction.fraction()
        if fraction==0 then return 1e-150,{hp=hp,damage=dmg,powerFraction=0}end
        -- Damage already includes the chosen fraction. Apply it to virtual
        -- health only too, giving a linear PR reduction without changing HP.
        return rating(hp*fraction,dmg),{hp=hp,damage=dmg,damageKey=damageKey,healthSource=healthSource,powerFraction=fraction}
    end
    -- Claude 2026-11-22 job 2215 MERHAMET_GAIN: the player's power as the target card / GUC KARSILASTIRMA / scouter show it (sqrt(max health x best damage), uncapped
    --  form health, GUC %), callable any time (ZAMAN off too) for the MERHAMET bonus line of AYARLAR
    M.playerPR=function()local pc,pawn,ground=playerActors();if valid(ground)then local pr=playerPR(ground);return pr end end
    -- job 2187: ZORLUK total of an NPC from its goku_npc_power tag (1 = not scaled), cached per NPC name
    M.NODMG_BASE=1;M.TIER_CACHE=2;local tierCache={}
    function M.tierOf(a,n)
        local now=os.clock();local c=tierCache[n];if c and now-c.at<M.TIER_CACHE and now>=c.at then return c.v end
        local v=1;for e=12,1,-1 do local t=math.tointeger(10^e)or math.floor(10^e+.5);local ok,on=pcall(function()return a:ActorHasTag(FName('GokuNpcPowerTier_v2_'..tostring(t)))end);if ok and on==true then v=t;break end end
        tierCache[n]={v=v,at=now};return v
    end
    local function enemyPR(a)
        local n=name(a)
        -- ALS native bytecode reads Health (double), while declared legacy
        -- Health64 can remain zero. Never let that unused zero shadow live HP.
        if prop(a,'dead?')==true or prop(a,'IsDead')==true or prop(a,'IsDead?')==true or prop(a,'AIHealthEmpty')==true then return end
        local cur,channel
        for _,k in ipairs({'Health','HealthAI','Health64'})do
            local v=prop(a,k);if finite(v)then cur=v;channel=k;break end
        end
        if not cur or cur<=0 then return end
        local keys=channel=='Health64' and {'HealthMax64','HealthMax','HealthMaximum','MaxHealth','HealthMaximumAI'}
            or {'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'}
        local hp=positive(a,keys)
        if not hp then hp=math.max(maxHealth[n] or 0,cur) end
        maxHealth[n]=hp
        local dmg,damageKey=bestDamage(a)
        do local okV,V=pcall(require,'goku_companion_virtual');if okV and type(V)=='table'then local k,kd=V.of(a);hp=hp*k;dmg=dmg*kd end end -- Claude 2026-11-14 job 1491 VIRTUAL_STATS
        if dmg>0 then return rating(hp,dmg),{hp=hp,damage=dmg,damageKey=damageKey,healthChannel=channel} end
        -- Claude 2026-11-22 job 2187 TARGET_SUBLEVEL (user 22.11 'su an kilitli oldugum dusmanda neden guc gostergeleri vs gozukmuyor'; UE4SS.log 12:54:51 /
        --  12:56:51 'locked=true target=Insect_Character_Child_C ... AI_Castle_01 / Flying_Character_Child_C ... Dragon_Den  enemies=0 rejectStats=4 / 1'):
        --  the locked target was found (TEMPO has no world check) but REJECTED: these classes carry no positive damage property (Damage 0 /
        --  none - also MagicMage 'Damage=0.0', NPC_POWER 'damage fields Golem / Dragon: none found'), so no rating -> no comparison -> target card,
        --  GUC KARSILASTIRMA bar, fight summary, beam clash and the punch tiers had nothing. Now such an NPC is rated with a stand-in damage of
        --  NODMG_BASE x its ZORLUK total (GokuMod goku_npc_power actor tag GokuNpcPowerTier_v2_<total>, read at most every TIER_CACHE s per NPC),
        --  so its power still follows its scaled health and the difficulty. stats.damageKey = 'fallback'.
        local tot=M.tierOf(a,n);local fd=M.NODMG_BASE*tot
        if fd>0 then return rating(hp,fd),{hp=hp,damage=fd,damageKey='fallback',healthChannel=channel,tier=tot} end
    end
    local function setCustom(a,v)
        if not valid(a) then return end
        local n=name(a)
        local cur=prop(a,'CustomTimeDilation')
        if not finite(cur) or math.abs(cur-v)>1e-3 then pcall(function()a:SetPropertyValue('CustomTimeDilation',v)end) end
        if v==1 then touched[n]=nil else touched[n]=a;M.dirty=true end
    end
    local function setWorld(pc,v)
        if not valid(gameplay) then return end
        local cur;pcall(function()cur=gameplay:GetGlobalTimeDilation(pc)end)
        if not finite(cur) or math.abs(cur-v)>1e-3 then pcall(function()gameplay:SetGlobalTimeDilation(pc,v)end) end
        -- Read back the engine-applied value before compensating the player.
        local actual;pcall(function()actual=gameplay:GetGlobalTimeDilation(pc)end)
        if not finite(actual) or actual<=0 then actual=v end
        worldSet=actual~=1;if worldSet then M.dirty=true end
        return actual
    end
    -- job 1534 STALE_HANDLE: the tick did not run for > 1 s (option off, photo mode, map load, a long hitch): no old handle is read
    --  again; the actors we changed are looked up again by name, the enemy list comes from a fresh scan.
    local lastTickAt
    local function afterGap()
        enemies={};known={};cachedNames={};maxHealth={};lastScan=-math.huge;M.reactions={};M._cmp=nil;pendingNew=nil
        local T=require('goku_travel_guard')
        local nt={};for n in pairs(touched)do local o=T.refind(n);if o then nt[n]=o end end;touched=nt
        for n,e in pairs(facingValues)do e.actor=T.refind(n)end
        for n,e in pairs(lookValues)do e.actor=T.refind(n)end
        if settings~=nil then settings=settingsName and T.refind(settingsName)or nil end
    end
    function t.restore(pc)
        M.reactions={};restoreLook();restoreFacing()
        if valid(settings) and finite(originalMinimum)then pcall(function()settings:SetPropertyValue('MinGlobalTimeDilation',originalMinimum)end)end
        for _,a in pairs(touched) do pcall(function()if valid(a) then a:SetPropertyValue('CustomTimeDilation',1) end end) end
        touched={}
        if worldSet then pc=pc or helpers.GetPlayerController();if valid(pc) then setWorld(pc,1) end end
        worldSet=false;M.active=false;M.dirty=false;M._cmp=nil
    end
    function t.tick()
        do local nowc=os.clock();if lastTickAt and(nowc-lastTickAt>1 or nowc<lastTickAt)then afterGap()end;lastTickAt=nowc end -- job 1534
        if M.mode=='off' then if next(touched) or worldSet or next(lookValues) then t.restore();log('TEMPO off') end;return end
        local pc,pawn,ground=playerActors();if not pc then if M.dirty then t.restore() end;return end
        -- A locked target is authoritative even when subclass discovery misses it.
        local locked=prop(ground,'TargetLocked')==true or prop(pawn,'TargetLocked')==true
        local target=prop(ground,'LockONActor');if not valid(target) then target=prop(pawn,'LockONActor') end
        if locked and valid(target)then add(target)end
        ensureList()
        if pendingNew then for _,o in ipairs(pendingNew) do add(o) end;pendingNew=nil end
        local me,meStats=playerPR(ground);if not me then t.restore(pc);return end
        local origin=pawn:K2_GetActorLocation()
        local live,keep={},{}
        local rejected={range=0,stats=0};local candidateDetails={}
        local pawnName,groundName=name(pawn),name(ground)
        for _,a in ipairs(enemies) do
            if valid(a) then
                keep[#keep+1]=a
                local n=name(a)
                if n~=pawnName and n~=groundName and not n:find('MannequinCharacter_C',1,true) then
                    local p=a:K2_GetActorLocation()
                    local dx,dy,dz=p.X-origin.X,p.Y-origin.Y,p.Z-origin.Z
                    local d=math.sqrt(dx*dx+dy*dy+dz*dz)
                    local isLocked=locked and valid(target) and n==name(target)
                    if d<=M.RADIUS or (M.mode=='lock' and isLocked) then
                        local pr,stats=enemyPR(a)
                        if pr then live[#live+1]={actor=a,pr=pr,stats=stats,dist=d,name=n} else rejected.stats=rejected.stats+1 end
                    else rejected.range=rejected.range+1 end
                    if #candidateDetails<3 then candidateDetails[#candidateDetails+1]=string.format('%s d=%.0f HP=%s HP64=%s HPAI=%s Damage=%s',n,d,tostring(prop(a,'Health')),tostring(prop(a,'Health64')),tostring(prop(a,'HealthAI')),tostring(prop(a,'Damage'))) end
                end
            else -- Do not dereference retired cached enemies, even to read their name.
                local oldName=cachedNames[a]
                if oldName then known[oldName]=nil;cachedNames[a]=nil end
                M.retiredEnemies=(M.retiredEnemies or 0)+1
            end
        end
        enemies=keep
        -- reference enemy
        local ref
        if M.mode=='lock' then
            if locked and valid(target) then
                local tn=name(target)
                for _,e in ipairs(live) do if e.name==tn then ref=e end end
            end
        else
            for _,e in ipairs(live) do if not ref or e.pr>ref.pr then ref=e end end
        end
        local world=1
        if ref and me>ref.pr then world=math.max(M.MIN_WORLD,ref.pr/me) end
        -- Claude 2026-11-08 job 1404b TEMPO_WHEEL: mouse wheel user slowdown 0 .. P (never beyond the power slowdown), goku_tempo_wheel
        do local W=package.loaded['goku_tempo_wheel'];if W and W.apply then local okW,v=pcall(W.apply,world,ref and ref.name)
            if okW and finite(v) and v>=world and v<=1 then world=v end end end
        if world<1 then allowNearFreeze(pc)end
        world=setWorld(pc,world) or 1
        M.active=world<1
        -- player keeps normal speed
        local playerDil=1/world
        setCustom(pawn,playerDil);if ground~=pawn then setCustom(ground,playerDil) end
        setCustom(pc,playerDil)
        local camera=prop(pc,'PlayerCameraManager');if valid(camera)then setCustom(camera,playerDil)end
        if world<1 then compensateLook(ground,playerDil);if ground~=pawn then compensateLook(pawn,playerDil)end
        elseif next(lookValues)then restoreLook()end
        -- stronger enemies run faster (only those, relative to the player)
        restoreFacing() -- Restore any enemy that left the slowed set.
        local seen={};local watched={}
        local ra,raOK={},true -- CLAUDE 2560 LOAD_LIGHT: addresses of this tick's M.reactions actors (hook prefilter)
        local function watchRotation(a,speed,isController)
            if not valid(a)then return end
            local n=name(a);watched[n]=true
            if speed<1 and not isController then
                -- Native ACharacter::FaceRotation can bypass the K2 UFunction
                -- hook. Route its body turning through movement's dt instead.
                facingWrite(a,'bUseControllerRotationYaw',false)
                facingWrite(a,'bUseControllerRotationPitch',false)
                facingWrite(a,'bUseControllerRotationRoll',false)
                local movement=prop(a,'CharacterMovement')
                if valid(movement)then
                    facingWrite(movement,'bOrientRotationToMovement',false)
                    facingWrite(movement,'bUseControllerDesiredRotation',true)
                    facingWrite(movement,'RotationRate',{Pitch=720,Yaw=720,Roll=720})
                end
            end
            if speed>=1 then M.reactions[n]=nil;return end
            local entry=M.reactions[n]
            if not entry then
                local ok,rot=pcall(function()return isController and a:GetControlRotation() or a:K2_GetActorRotation()end)
                if not ok then return end
                entry={rotation={Pitch=rot.Pitch,Yaw=rot.Yaw,Roll=rot.Roll},last=gameplay:GetRealTimeSeconds(pc),clock=function()return gameplay:GetRealTimeSeconds(pc)end};M.reactions[n]=entry
            end
            entry.speed=speed
            do local okA,ad=pcall(function()return a:GetAddress()end) -- CLAUDE 2560 LOAD_LIGHT: this actor's hooks must reach the guard
                if okA and ad~=nil then ra[ad]=true;if M.reactAddr then M.reactAddr[ad]=true end else raOK=false;M.reactAddr=nil end end
        end
        for _,e in ipairs(live) do
            local v=1
            if e.pr>me and (M.mode=='strongest' or (ref and e.name==ref.name)) then
                v=math.min(M.MAX_ENEMY,e.pr/me)/world
            end
            seen[e.name]=true;setCustom(e.actor,v)
            watchRotation(e.actor,world*v,false)
            local ok,controller=pcall(function()return e.actor:GetController()end)
            if ok and valid(controller) and name(controller)~=name(pc)then
                seen[name(controller)]=true;setCustom(controller,v);watchRotation(controller,world*v,true)
            end
        end
        for n in pairs(M.reactions)do if not watched[n]then M.reactions[n]=nil end end
        M.reactAddr=raOK and ra or nil -- CLAUDE 2560 LOAD_LIGHT: exactly the actors left in M.reactions (nil = no prefilter, old path)
        local pcName=name(pc);local cameraName=valid(camera) and name(camera) or ''
        for n,a in pairs(touched) do
            if not seen[n] and n~=pawnName and n~=groundName and n~=pcName and n~=cameraName then pcall(function()if valid(a) then a:SetPropertyValue('CustomTimeDilation',1) end end);touched[n]=nil end
        end
        -- stun immunity: every enemy close enough to have hit me is below 10%
        if prop(ground,'Stunned')==true then
            local strongNear=false
            for _,e in ipairs(live) do if e.dist<2500 and e.pr>=me*M.STUN_IMMUNE then strongNear=true end end
            if not strongNear then
                pcall(function()ground:SetPropertyValue('Stunned',false)end)
                pcall(function()
                    local mesh=prop(ground,'Mesh');local inst=valid(mesh) and mesh:GetAnimInstance()
                    if valid(inst) then inst:Montage_Stop(0.1,nil) end
                end)
                log('TEMPO stun ignored (attacker weaker than 10%)')
            end
        end
        local ratio=ref and (me/ref.pr) or nil
        M._cmpAt=os.clock();M._cmp=ref and {player=me,enemy=ref.pr,ratio=ratio,world=world,
            enemySpeed=ref.pr>me and math.min(M.MAX_ENEMY,ref.pr/me) or world,actor=ref.actor, -- job 760: goku_fight / goku_beam_clash
           
            playerStats=meStats,enemyStats=ref.stats,target=ref.name} or nil
        if os.clock()-lastLog>60 then -- job 760 LOG_THROTTLE (was 5 s)
            lastLog=os.clock();lastRef=ref;lastRatio=ratio
            log(string.format('TEMPO mode=%s me=%.0f ref=%s refPR=%s world=%.6g enemies=%d ratio=%s enemyCap=10 locked=%s target=%s rejectRange=%d rejectStats=%d',M.mode,me,
                ref and ref.name:match('([^%.]+)$') or 'none',ref and string.format('%.0f',ref.pr) or '-',world,#live,ratio and string.format('%.4g',ratio) or '-',tostring(locked),valid(target) and name(target) or 'none',rejected.range,rejected.stats))
            log('TEMPO guarded rotation calls='..tostring(M.rotationHits or 0))
            if not ref and #candidateDetails>0 then log('TEMPO candidates '..table.concat(candidateDetails,' | ')) end
        end
    end
    return t
end
-- job 1404b TEMPO_WHEEL: wheel hooks + AYARLAR rows live in goku_tempo_wheel.lua (missing -> ZAMAN works as before)
do local ok,W=pcall(require,'goku_tempo_wheel');if ok and type(W)=='table'and W.start then pcall(W.start)else print('[GokuKameMenu] TEMPO_WHEEL unavailable: '..tostring(W)..'\n')end end
return M
