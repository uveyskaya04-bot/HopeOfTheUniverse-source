-- Local listener audio and a travelling shock front; no global/world timers.
local M={}
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function same(a,b)return valid(a)and valid(b)and a:GetFullName()==b:GetFullName()end
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
function M.delay(metres)return metres<=50 and 0 or metres/343 end
function M.space(owner,map)
    for _,a in ipairs({owner.actor,prop(owner.actor,'PlayerReference')})do
        if valid(a)then local v=prop(a,'InSpace?');if type(v)=='boolean'then return v end end
    end
    local n=(map or ''):lower()
    for _,s in ipairs({'plane_of_existence','voidrealm','nullhorizon','multipleplanetsenemies','boss_body_find','tutorial_map'})do
        if n:find(s,1,true)then return true end
    end
    return false
end
function M.new(log)
    local f={};local sounds={};local pending={};local playing={}
    local g=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local shake,retained,variantRetained
    local variantNext=1
    local audioConfig=require('kamehameha_nuclear_audio')
    local DB;do local okD,D=pcall(require,'goku_db_sfx');if okD and type(D)=='table'then DB=D end end -- Claude 2026-11-21 job 2130 DB_SFX: SESLER DRAGON BALL = one ground + one explosion clip per blast (goku_db_sfx)
    local function load(path)
        do local okP,SP=pcall(require,'goku_skill_preload') -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: never a blocking load in the charge / blast (idle preload, kept)
            if okP and type(SP)=='table'then if path:find('Library',1,true)then return nil end -- job 1501: no whole-library load, the sounds come one by one
             return SP.get(path,path:find('Library',1,true)and'ObjectLibrary'or path:find('CameraShake',1,true)and'BlueprintGeneratedClass'or'SoundWave')end end
        local o=StaticFindObject(path)
        if not valid(o)and type(LoadAsset)=='function'then local ok,v=pcall(LoadAsset,path);if ok then o=v end end
        if not valid(o)then
            local helpers=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
            if valid(helpers)then
                local package,name=path:match('^(.*)%.([^%.]+)$')
                local class=path:find('Library',1,true) and 'ObjectLibrary' or path:find('CameraShake',1,true) and 'BlueprintGeneratedClass' or 'SoundWave'
                local ok,v=pcall(function()return helpers:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('^(.*)/[^/]+$')),AssetName=FName(name),AssetClass=FName(class)})end)
                if ok then o=v end
            end
        end
        return o
    end
    function f.prepare()
        if not valid(retained)then
            local source=load('/Game/GokuDetonationAudio/GokuDetonationAudioLibrary.GokuDetonationAudioLibrary')
            if valid(source)and type(StaticConstructObject)=='function'then
                retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuDetonationAudioRetained'),0x80,0,false,false,source)
            end
        end
        for _,name in ipairs({'Explosion_Space','Explosion_Planet','Explosion_Shockwave'})do
            if not valid(sounds[name])then sounds[name]=load('/Game/GokuDetonationAudio/'..name..'.'..name)end
        end
        if not valid(variantRetained)then
            local source=load('/Game/GokuNuclearVariants/GokuNuclearVariantsLibrary.GokuNuclearVariantsLibrary')
            if valid(source)and type(StaticConstructObject)=='function'then
                variantRetained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuNuclearVariantsRetained'),0x80,0,false,false,source)
            end
        end
        for _,row in ipairs(audioConfig.sounds)do
            if not valid(sounds[row.name])then sounds[row.name]=load('/Game/GokuNuclearVariants/'..row.name..'.'..row.name)end
        end
        if not valid(shake)then shake=load('/Game/AdvancedLocomotionV3/Blueprints/Misc/CameraShakeExplosion.CameraShakeExplosion_C')end
        if DB then pcall(DB.prepare)end -- job 2130: the next blast's two DB clips asked for (queued first when not resident)
    end
    local function play(owner,name,volume,obj,lim) -- job 2130: obj / lim = a goku_db_sfx clip and its length
        local s=obj or sounds[name];if not valid(s)then log('KAME_BLAST missing audio '..name);return end
        local c=g:SpawnSound2D(owner.actor,s,volume*1.25,1,0,nil,false,true)
        if not valid(c)then log('KAME_BLAST audio component unavailable '..name)end
        if valid(c)then
            -- Bound overlapping tails without truncating the long compilation clips.
            if #playing>=16 then local old=table.remove(playing,1);if valid(old.comp)then pcall(function()old.comp:Stop();old.comp:DestroyComponent()end)end end
            playing[#playing+1]={comp=c,world=owner.actor:GetWorld(),context=owner.actor,age=0,limit=(lim or audioConfig.durations[name]or 20)+2}
        end
    end
    local function arrival(e,silent)
        if not silent and not e.db then play(e.owner,'Explosion_Shockwave',e.volume)end -- job 2130: no Explosion_Shockwave in the DB modes
        local camera=prop(e.owner.pc,'PlayerCameraManager')
        local strength=math.min(1.5,1.25*math.sqrt(e.scale)/(1+(e.metres/(180*e.scale))^1.15))
        if valid(camera)and valid(shake)then
            camera:StartCameraShake(shake,strength,0,{Pitch=0,Yaw=0,Roll=0})
        else
            local native=prop(e.owner.actor,'PlayerReference');if not valid(native)then native=e.owner.actor end
            native:CameraShake(strength)
        end
        -- A two-second decaying shock, native shake lasts0.6s per pulse.
        if valid(camera)and valid(shake)then
            for _,pulse in ipairs({{.28,.72},{.62,.52},{.96,.37},{1.3,.23},{1.65,.1}})do
                pending[#pending+1]={owner=e.owner,world=e.world,delay=pulse[1],camera=camera,strength=strength*pulse[2]}
            end
        end
    end
    -- Claude 2026-10-22: defer=true returns the arrival record instead of a timed one; the shock-wave
    -- sphere calls f.arrive(e) when its front actually reaches the listener (user: sound tied to the ball).
    function f.arrive(e)local ok,why=pcall(arrival,e);if not ok then log('KAME_BLAST arrival error '..tostring(why))end end
    -- Claude 2026-10-22 (user 21:02): shock-wave hit without the old hit sound (the travelling shock wave now plays its own
    -- synchronised impact sounds); camera shake pulses stay.
    function f.arriveSilent(e)local ok,why=pcall(arrival,e,true);if not ok then log('KAME_BLAST arrival error '..tostring(why))end end
    function f.queue(e)if #pending>=24 then table.remove(pending,1)end;pending[#pending+1]=e end
    function f.explode(owner,center,scale,charge,defer,gain)
        f.prepare()
        local camera=prop(owner.pc,'PlayerCameraManager');local listener
        if valid(camera)then local ok,p=pcall(function()return camera:GetCameraLocation()end);if ok then listener=p end end
        listener=listener or owner.actor:K2_GetActorLocation()
        local dx,dy,dz=listener.X-center.X,listener.Y-center.Y,listener.Z-center.Z
        local metres=math.sqrt(dx*dx+dy*dy+dz*dz)/100
        if not finite(metres)then return end
        local map='';pcall(function()local v=g:GetCurrentLevelName(owner.actor,true);map=type(v)=='string'and v or v:ToString()end)
        -- GetCurrentLevelName can return a plain Lua string in current UE4SS.
        if map==''then pcall(function()map=tostring(g:GetCurrentLevelName(owner.actor,true))end)end
        local space=M.space(owner,map)
        local fullGain=(charge and charge>=1-1e-6 and 1.25 or 1)*(gain or 1)
        local volume=fullGain/(1+(metres/(800*scale))^1.2)
        local db=false -- job 2130 DB_SFX: SESLER DRAGON BALL -> exactly one A (ground) + one B (explosion) clip instead of the layers below
        if DB and(DB.explOn or DB.on)()then -- Claude 2026-11-21 job 2136 EXPL_SFX_ROW: PATLAMA SESI (explosion_sfx.txt), no longer SESLER
            local sA,idA,dA,sB,idB,dB=DB.pair()
            if sA then play(owner,idA,volume*DB.VOL_A,sA,dA)end
            if sB then play(owner,idB,volume*DB.VOL_B,sB,dB)end
            db=(sA or sB)and true or false
            if db then log(string.format('SFX play DB_Expl A=%s B=%s (vol %.2f, %s, %.0fm)',tostring(idA),tostring(idB),volume,space and'space'or'planet',metres))
            else log('KAME_BLAST DB clips not loaded yet - the old explosion layers this time')end
        end
        if not db then
        play(owner,space and 'Explosion_Space'or 'Explosion_Planet',volume)
        if not space then
            play(owner,'Explosion_NukeLayer',volume*.65)
            local variant=audioConfig.variants[variantNext]
            variantNext=variantNext%#audioConfig.variants+1
            play(owner,variant,volume*.65)
            log('KAME_BLAST planet variation '..variant)
        end
        end -- job 2130
        local delay=M.delay(metres)
        local e={owner=owner,world=owner.actor:GetWorld(),delay=delay,metres=metres,scale=scale,volume=fullGain*1.1/(1+(metres/(500*scale))^1.1),db=db} -- job 2130: db = DB clips played (no Explosion_Shockwave at the arrival)
        if not defer then f.queue(e)end
        log(string.format('KAME_BLAST space=%s distance=%.0fm shockDelay=%.2fs size=%.2fx deferred=%s',tostring(M.space(owner,map)),metres,delay,scale,tostring(defer==true)))
        f.tick(0)
        return e
    end
    function f.tick(dt)
        if not finite(dt)or dt<0 then return end
        -- Capture this tick's entries; newly scheduled tremors start next tick.
        local count=#pending
        for i=count,1,-1 do
            local e=pending[i]
            if not valid(e.owner.actor)or not same(e.world,e.owner.actor:GetWorld())then table.remove(pending,i)
            else
                e.delay=e.delay-dt
                if e.delay<=1e-6 then
                    table.remove(pending,i)
                    local ok,why=pcall(function()
                        if e.camera then if valid(e.camera)and valid(shake)then e.camera:StartCameraShake(shake,e.strength,0,{Pitch=0,Yaw=0,Roll=0})end
                        else arrival(e)end
                    end)
                    if not ok then log('KAME_BLAST arrival error '..tostring(why))end
                end
            end
        end
        for i=#playing,1,-1 do
            local e=playing[i];e.age=e.age+dt
            if not valid(e.comp)or not valid(e.context)or not same(e.world,e.context:GetWorld())or e.age>e.limit then
                if valid(e.comp)then pcall(function()e.comp:Stop();e.comp:DestroyComponent()end)end
                table.remove(playing,i)
            end
        end
    end
    return f
end
return M
