-- A charged beam detonates only on the human's release, at its current contact.
-- Never detonate on cancellation, travel, owner handoff or an empty-air shot.
local Progress=require('kamehameha_blast_progress')
local M={MIN_CHARGE=.75,FX_MAX_SECONDS=30}
-- Claude 2026-11-20 job 1810 FX_LATE (UE4SS.log 20.11 21:05:06 'KAME_DETONATION FX error ...:103: Native town atomic system unavailable' +
--  'KAME_SHOCK sphere assets missing'; the atomic system loaded 0.7 s later): the assets are pinned / loaded urgently by goku_skill_preload
--  now; should one still be missing at the release, the atomic cloud (+ colossal) and the shock sphere are no longer skipped: they are
--  spawned as soon as the asset is resident (checked every LATE_CHECK s, at most LATE_SECONDS after the release; the shock sphere then
--  starts its growth from the age it would have had). The timed shock sound is the fallback only when the sphere never comes.
M.LATE_SECONDS=2.5;M.LATE_CHECK=.1
local ATOMIC='/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Atomic_Explosion/NS_Atomic_Bomb_Emitter_System.NS_Atomic_Bomb_Emitter_System'
local function valid(o)return o and o:IsValid()end
local function finite(x)return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function same(a,b)return valid(a) and valid(b) and a:GetFullName()==b:GetFullName()end
local function point(p)
    local ok,v=pcall(function()if p and finite(p.X) and finite(p.Y) and finite(p.Z) then return {X=p.X,Y=p.Y,Z=p.Z}end end)
    if ok then return v end
end
function M.scale(ratio)return 1+63*(math.max(.75,math.min(1,ratio))-.75)/.25 end
-- Claude 2026-10-22 (user): explosion area 40% smaller again (x0.6); visual User.scale follows radius/3000.
M.AREA=.6
function M.radius(ratio)return 3000*M.scale(ratio)*M.AREA end -- same linear radius as visible blast
function M.track(t,start,direction,length,blocked,hit,targets)
    t.impactPoint=nil
    if not finite(t.charge) or t.charge<M.MIN_CHARGE then return end
    local s,d=point(start),point(direction)
    if not s or not d or not finite(length) or length<0 then return end
    local nearest=length
    if blocked then
        t.impactPoint=point(hit and hit.ImpactPoint) or {X=s.X+d.X*length,Y=s.Y+d.Y*length,Z=s.Z+d.Z*length}
    end
    for _,target in ipairs(targets or {})do
        if valid(target)then
            local ok,p=pcall(function()return target:K2_GetActorLocation()end);p=ok and point(p)
            if p then
                local along=(p.X-s.X)*d.X+(p.Y-s.Y)*d.Y+(p.Z-s.Z)*d.Z
                if finite(along) and along>=0 and along<=nearest then
                    nearest=along;t.impactPoint={X=s.X+d.X*along,Y=s.Y+d.Y*along,Z=s.Z+d.Z*along}
                end
            end
        end
    end
end
function M.new(mana,log,options)
    options=options or{}
    local api={};local effects={};local preparedWorld,system
    local late={} -- job 1810 FX_LATE: {kind='fx'|'shock', owner, world, age, ...}
    -- Claude 2026-10-23 (user 18:25): also the Colossal Blast explosion (ColossalBangProjectile CustomExplosion spawns
    -- NS_NuclearExplosion with Scale=ScaleProjectile/100; its damage radius is ScaleProjectile*45), sized to OUR blast radius.
    local COLOSSAL='/Game/NuclearExplosion/Effects/NS_NuclearExplosion.NS_NuclearExplosion';local colossal
    local feedback=require('kamehameha_blast_feedback').new(log)
    local terrain=require('kamehameha_terrain').new(log)
    -- Claude 2026-10-21: shock-wave sphere (sound-synchronised, pushes, no damage).
    local Shock=require('kamehameha_shock_sphere');local shock=Shock.new(log)
    local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
    local systemLibrary=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')
    local function retire(c)
        if valid(c)then pcall(function()c:Deactivate();c:DestroyComponent()end)end
    end
    local function retireAll(e)retire(e.comp);retire(e.extra)end
    function api.prepare(owner)
        local t0=os.clock() -- CLAUDE 1950 CHARGE_PERF: the three asset checks timed (kamehameha_engine logs them), nothing else changes
        feedback.prepare()
        local t1=os.clock()
        terrain.prepare(owner)
        local t2=os.clock()
        pcall(shock.prepare)
        M.perf={feedback=(t1-t0)*1000,terrain=(t2-t1)*1000,shock=(os.clock()-t2)*1000}
        if not owner or not valid(owner.actor)then return end
        local world=owner.actor:GetWorld();if same(world,preparedWorld) and valid(system)then return end
        preparedWorld=world;system=nil
        colossal=StaticFindObject(COLOSSAL)
        if not valid(colossal)then pcall(function()require('goku_kame_preload').want(COLOSSAL)end) end -- Claude 2026-11-14 job 1490 KAME_PRELOAD: no blocking load in the charge (loaded while idle, kept)
        log('KAME_DETONATION colossal explosion FX '..(valid(colossal)and'ready'or'unavailable'))
        for _,path in ipairs({'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Atomic_Explosion/NS_Atomic_Bomb_Emitter_System'})do
            local full=path..'.'..path:match('[^/]+$')
            system=StaticFindObject(full)
            if not valid(system)then pcall(function()require('goku_kame_preload').want(full)end) end -- job 1490 KAME_PRELOAD
            if valid(system)then log('KAME_DETONATION FX ready: native town atomic cloud');return end
        end
        log('KAME_DETONATION explosion FX unavailable')
    end
    -- Claude 2026-11-19 job 1578 BEAM_FX_TRAVEL (scan 19.11f): the explosion FX list (context actor, Niagara components) and the
    --  prepared world are dropped on a map change (Lua only; the old world removes its components). api.tick / api.prepare no longer call
    --  valid() on the old world's objects; the next blast prepares the new world as after a level boundary.
    do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and T.listen then T.listen(function()effects={};preparedWorld=nil;system=nil;late={} end)end end -- job 1810: late spawns too
    function api.tick(dt)
        feedback.tick(dt)
        terrain.tick(dt)
        local shocked,shockWhy=pcall(shock.tick,dt);if not shocked then log('KAME_SHOCK tick error '..tostring(shockWhy))end
        -- job 1810 FX_LATE: spawn what was missing at the release once it is resident (cheap look-ups, every LATE_CHECK s)
        for i=#late,1,-1 do
            local l=late[i];l.age=l.age+(finite(dt) and math.max(0,math.min(.5,dt)) or 0)
            local current=valid(l.owner.actor) and same(l.world,l.owner.actor:GetWorld())
            if not current then table.remove(late,i)
            elseif l.age>=l.next then
                l.next=l.age+M.LATE_CHECK
                local done=false
                if l.kind=='fx'then
                    if not valid(system)then system=StaticFindObject(ATOMIC)end
                    if not valid(colossal)then colossal=StaticFindObject(COLOSSAL)end
                    if valid(system)and valid(niagara)and(valid(colossal)or l.age>=1)then -- the colossal layer may follow the cloud by up to 1 s
                        done=true
                        local ok,why=pcall(api.spawnFx,l.owner,l.center,l.radius,l.effect)
                        log(ok and string.format('KAME_DETONATION FX late spawn after %.2fs (atomic cloud%s)',l.age,valid(colossal)and' + colossal'or'')or('KAME_DETONATION FX late spawn error '..tostring(why)))
                    end
                else
                    local ok,started=pcall(shock.start,l.owner,l.center,l.max,l.exclude,l.onArrive,l.gain,l.age)
                    if ok and started then done=true;log(string.format('KAME_SHOCK sphere late start after %.2fs',l.age))
                    elseif not ok then done=true;log('KAME_SHOCK late start error '..tostring(started));if l.record then feedback.queue(l.record)end end
                end
                if done then table.remove(late,i)
                elseif l.age>=M.LATE_SECONDS then
                    table.remove(late,i)
                    log(string.format('KAME_DETONATION %s still not resident after %.1fs: skipped this time',l.kind=='fx'and'atomic FX'or'shock sphere',l.age))
                    if l.kind=='shock'and l.record then l.record.delay=math.max(0,(l.record.delay or 0)-l.age);feedback.queue(l.record)end
                end
            end
        end
        for i=#effects,1,-1 do
            local e=effects[i];e.age=e.age+(finite(dt) and math.max(0,dt) or 0)
            local current=valid(e.context) and same(e.world,e.context:GetWorld())
            if not e.logical and not valid(e.comp) or not current or e.age>=M.FX_MAX_SECONDS then retireAll(e);table.remove(effects,i)
            else
                if e.sweep and e.age>=(e.sweepAt or 0)then e.sweepAt=e.age+.25;pcall(e.sweep)end
                pcall(function()
                    local dilation=gameplay:GetGlobalTimeDilation(e.context)
                    if finite(dilation) and dilation>0 then
                        local rate=1/dilation
                        if rate~=e.rate then e.comp:SetCustomTimeDilation(rate);if valid(e.extra)then e.extra:SetCustomTimeDilation(rate)end;e.rate=rate end
                    end
                end)
            end
        end
    end
    local function visual(owner,center,radius)
        -- Claude 2026-10-30 (user 19:47): CLEAN_BLAST test mode - no atomic cloud / Colossal explosion, only the chosen blast effect.
        if require('blast_fx_choice').clean()then local e={logical=true,context=owner.actor,world=owner.actor:GetWorld(),age=0};effects[#effects+1]=e;log('KAME_DETONATION clean test: atomic + colossal FX set aside');return e end
        api.prepare(owner) -- Recover a native asset retired by a level/GC boundary.
        assert(valid(niagara),'Niagara library unavailable')
        assert(valid(system),'Native town atomic system unavailable')
        return api.spawnFx(owner,center,radius)
    end
    -- job 1810: the native spawn part of visual(), also used for a late spawn (into = the logical effect made at the release)
    function api.spawnFx(owner,center,radius,into)
        -- Exactly CityDestruction's native atomic cloud and its authored unit scale.
        -- Auto-destroy owns normal completion; the longer lease is a safety cap.
        while #effects>=2 and effects[1]~=into do retireAll(effects[1]);table.remove(effects,1)end
        local scale=1
        local c=niagara:SpawnSystemAtLocation(owner.actor,system,center,{Pitch=0,Yaw=0,Roll=0},{X=scale,Y=scale,Z=scale},true,false,0,false)
        assert(valid(c),'Native atomic component spawn returned invalid')
        if valid(c)then
            -- The native exposed defaults for User.scale/User.variance are both
            -- zero. Supply them BEFORE first activation; actor scale is separate.
            c:SetVariableFloat(FName('User.scale'),radius/3000)
            c:SetVariableFloat(FName('User.variance'),1)
            c:SetForceSolo(true)
            local effect=into or{comp=c,context=owner.actor,world=owner.actor:GetWorld(),age=0}
            if into then into.comp=c end
            -- Colossal Blast explosion on top, same size: native Scale s covers a radius of about 4500*s.
            pcall(function()
                if not valid(colossal)then return end
                local x=niagara:SpawnSystemAtLocation(owner.actor,colossal,center,{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1},true,false,0,false)
                if not valid(x)then return end
                x:SetVariableFloat(FName('Scale'),radius/4500)
                x:SetForceSolo(true);x:Activate(true);effect.extra=x
                log(string.format('KAME_DETONATION colossal FX activated; Scale=%.2f',radius/4500))
            end)
            if not into then effects[#effects+1]=effect end
            if not into then api.tick(0)end
            c:Activate(true)
            log(string.format('KAME_DETONATION atomic FX activated at %.0f %.0f %.0f; User.scale=%.2f',center.X,center.Y,center.Z,radius/3000))
            return effect
        end
    end
    function api.release(owner,t,reason)
        if reason~='input-released' or t.detonated or not finite(t.charge) or t.charge<M.MIN_CHARGE then return false end
        local center=point(t.impactPoint)
        if not center or not owner or not valid(owner.actor)then return false end
        t.detonated=true -- Mark before death/FX callbacks; release is exactly once.
        local world=owner.actor:GetWorld();if not valid(world)then return false end
        local source=prop(owner.actor,'PlayerReference');local multiplier=options.scale and options.scale()or 1;local gain=options.sfxGain and options.sfxGain()or 1;local radius=M.radius(t.charge)*multiplier
        local statOwner=valid(source)and source or owner.actor
        local buffer=prop(statOwner,'SaveBuffer');local spirit=valid(buffer)and prop(buffer,'SpiritNumberStatF')or 0
        local blastDamage=finite(spirit)and math.max(0,spirit)*(50+4950*math.max(0,math.min(1,t.charge)))*require('goku_power_fraction').fraction()/100 or 0
        do local okS,S=pcall(require,'goku_skill_damage');if okS and type(S)=='table'and S.scale then local okX,x=pcall(S.scale,blastDamage);if okX and type(x)=='number'and x==x then blastDamage=x end end end -- CLAUDE 2420 SKILL_DMG x0.1
        local ok,effect=pcall(visual,owner,center,radius)
        if not ok then log('KAME_DETONATION FX error '..tostring(effect));effect={logical=true,context=owner.actor,world=world,age=0};effects[#effects+1]=effect
            -- job 1810 FX_LATE: the cloud comes as soon as the atomic system is resident (not skipped)
            if not valid(system)and not require('blast_fx_choice').clean()then
                pcall(function()require('goku_skill_preload').want(ATOMIC,'NiagaraSystem',true)end)
                late[#late+1]={kind='fx',owner=owner,world=world,center={X=center.X,Y=center.Y,Z=center.Z},radius=radius,effect=effect,age=0,next=0}
                log(string.format('KAME_DETONATION FX late: atomic system not resident yet, spawning it when it is (<= %.1fs)',M.LATE_SECONDS))
            end
        end
        local heard,why=pcall(feedback.explode,owner,center,M.scale(t.charge)*multiplier,t.charge,true,gain)
        local arrivalRecord=heard and why or nil
        if not heard then log('KAME_BLAST feedback error '..tostring(why))end
        local crater=require('kamehameha_terrain').digRadius(radius)
        Shock.lastBlast=radius -- Claude 2026-10-30: BLAST_RADIUS for effects sized to the blast (Galaxy04)
        local onArrive=arrivalRecord and function()feedback.arriveSilent(arrivalRecord)end
        local waved,waveWhy=pcall(shock.start,owner,center,crater*Shock.MAX_FACTOR,{owner.actor,source,t.actor},onArrive,gain)
        if not waved then log('KAME_SHOCK start error '..tostring(waveWhy))end
        if waved and waveWhy==false and Shock.assetsMissing then
            -- job 1810 FX_LATE: the shock sphere starts as soon as its mesh / material are resident; the timed sound only if it never does
            late[#late+1]={kind='shock',owner=owner,world=world,center={X=center.X,Y=center.Y,Z=center.Z},max=crater*Shock.MAX_FACTOR,exclude={owner.actor,source,t.actor},onArrive=onArrive,gain=gain,record=arrivalRecord,age=0,next=0}
            log(string.format('KAME_SHOCK sphere late: assets not resident yet, starting it when they are (<= %.1fs)',M.LATE_SECONDS))
        -- No sphere (assets missing/error): keep the old timed shock sound.
        elseif arrivalRecord and not(waved and waveWhy)then feedback.queue(arrivalRecord)end
        local dug,why=pcall(terrain.blast,owner,t,center,radius,effect)
        if not dug then log('KAME_TERRAIN blast error '..tostring(why))end
        local actors=FindAllOf('Actor') or {};local seen={};local damaged,failed=0,0
        -- A single scan on release also includes damageable props outside the
        -- beam's three character families. No per-frame global actor scans.
        local activeBounds
        local waveFraction=0
        local function intersects(p,extent)
            extent=extent or {X=0,Y=0,Z=0}
            -- Treat the target's complete body, not just its pivot, as a hit.
            local dx=math.max(0,math.abs(p.X-center.X)-extent.X)
            local dy=math.max(0,math.abs(p.Y-center.Y)-extent.Y)
            local dz=math.max(0,math.abs(p.Z-center.Z)-extent.Z)
            if waveFraction<=0 then return false end
            if dx*dx+dy*dy+dz*dz<=(radius*waveFraction)^2 then return true end
            local reach=radius
            if activeBounds then local b=activeBounds;local x=math.abs(b.center.X-center.X)+b.extent.X;local y=math.abs(b.center.Y-center.Y)+b.extent.Y;local z=math.abs(b.center.Z-center.Z)+b.extent.Z;reach=math.max(reach,math.sqrt(x*x+y*y+z*z))end
            if dx*dx+dy*dy+dz*dz>(reach*waveFraction)^2 then return false end
            return activeBounds and math.abs(p.X-activeBounds.center.X)<=activeBounds.extent.X+extent.X and math.abs(p.Y-activeBounds.center.Y)<=activeBounds.extent.Y+extent.Y and math.abs(p.Z-activeBounds.center.Z)<=activeBounds.extent.Z+extent.Z
        end
        local function damageActor(actor)
            local worked,applied=pcall(function()
                if not valid(actor) or same(actor,owner.actor) or same(actor,source) or same(actor,t.actor)then return false end
                if not same(world,actor:GetWorld()) or actor:IsActorBeingDestroyed()then return false end
                local key=actor:GetFullName();if seen[key]then return false end
                local kind=mana.kind(actor)
                if prop(actor,'Invincible')==true or not kind and prop(actor,'bCanBeDamaged')==false then return false end
                local p=point(actor:K2_GetActorLocation());if not p then return false end
                local extent
                if not intersects(p)then
                    pcall(function()
                        local origin,box={},{};local ro,rb=actor:GetActorBounds(false,origin,box,false)
                        local a,b=point(ro)or point(origin),point(rb)or point(box)
                        if a and b and b.X>=0 and b.Y>=0 and b.Z>=0 then p,extent=a,b end
                    end)
                    if not intersects(p,extent)then return false end
                end
                if kind then
                    local health=prop(actor,kind=='ALS' and 'HealthAI' or 'Health')
                    if finite(health) and health<=0 then return false end
                    local amount=blastDamage
                    local loss,route,before,after=mana.damage(owner,actor,amount,{explosion=true})
                    if(loss or 0)>0 then log('KAME_EXPLOSION native damage '..key..' route='..tostring(route)..' HP='..tostring(before)..'->'..tostring(after))end
                    return (loss or 0)>0
                end
                if prop(actor,'bCanBeDamaged')~=true then return false end
                -- Let AnyDamage/destructible handlers own generic actor death.
                -- Never DestroyActor map objects or bypass native death routes.
                return blastDamage>0 and gameplay:ApplyDamage(actor,math.min(blastDamage,3e38),owner.pc,valid(source) and source or owner.actor,nil)>0
            end)
            if worked and applied then damaged=damaged+1;seen[actor:GetFullName()]=true elseif not worked then failed=failed+1 end
        end
        -- No instant full-radius damage scan; the bounded wave sweeps own arrival.
        if effect then
            local cursor=1
            effect.sweep=function()
                waveFraction=Progress.fraction(effect.age)
                -- Reuse the release snapshot, never scan the global actor list per frame.
                -- Query actual world-space Niagara bounds (Bounds is not a reflected property).
                -- Include the rising mushroom cloud as well as its ground-level core.
                pcall(function()
                    if not valid(systemLibrary)then return end
                    local origin,extent={},{}
                    local ro,re=systemLibrary:GetComponentBounds(effect.comp,origin,extent,0)
                    origin,extent=point(ro)or point(origin),point(re)or point(extent)
                    if origin and extent and extent.X>=0 and extent.Y>=0 and extent.Z>=0 and math.max(extent.X,extent.Y,extent.Z)>0 then
                        -- The native shock ring can extend beyond20 core radii.
                        -- Accumulate its swept bounds so short-lived expansion
                        -- is not lost before every candidate has been visited.
                        if activeBounds then
                            local old=activeBounds;local lo,hi={},{}
                            for _,k in ipairs({'X','Y','Z'})do lo[k]=math.min(old.center[k]-old.extent[k],origin[k]-extent[k]);hi[k]=math.max(old.center[k]+old.extent[k],origin[k]+extent[k])end
                            for _,k in ipairs({'X','Y','Z'})do origin[k]=(lo[k]+hi[k])/2;extent[k]=(hi[k]-lo[k])/2 end
                        end
                        activeBounds={center=origin,extent=extent}
                    end
                end)
                -- Reuse the one release snapshot; no repeated large physics
                -- overlap queries. Restore the previous low-cost scan budget.
                for _=1,math.min(64,#actors)do
                    damageActor(actors[cursor]);cursor=cursor%#actors+1
                end
            end
        end
        log(string.format('KAME_DETONATION charge=%.0f%% radius=%.0fm damaged=%d errors=%d',t.charge*100,radius/100,damaged,failed))
        return true
    end
    return api
end
return M
-- Claude 2026-11-12 job 1443 POWER_RESCALE: ApplyDamage BaseDamage (float) clamped to 3e38 - never inf
