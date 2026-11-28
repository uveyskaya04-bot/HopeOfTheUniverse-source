-- Engine adapter for the owned test beam. Original DBSZ FX are still pending.
local M={}
local function valid(o) return o and o:IsValid() end
local function same(a,b) return valid(a) and valid(b) and a:GetFullName()==b:GetFullName() end
local function property(o,key) local ok,v=pcall(function() return o:GetPropertyValue(key) end);if ok then return v end end
local function each(items,fn)
    if type(items)=='table' and type(items.ForEach)~='function' then for _,v in pairs(items) do fn(v) end
    elseif items then items:ForEach(function(_,v) fn(v:get()) end) end
end
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
local visibleBody=require('goku_visible_body') -- CLAUDE 1281 SKILL_ORIGIN: hands of the rendered body, never the parked native mesh
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function resolvedObject(v)
    if not v then return end
    -- FWeakObjectPtr/UScriptStruct wrappers are not UObject pointers. Resolve
    -- weak handles before any UObject operation; never probe them with a name.
    -- Claude 2026-11-22 job 2282 AACTOR_TYPE (user 15:44 'duzelt'; found by job 2281): UE4SS 3.0.1 types actors 'AActor' (components 'UObject'),
    --  so the old kind=='UObject' test dropped every hit ACTOR: no obstacle / impact actor, 'Beam contact: none'. Any object type is accepted
    --  now (IsValid decides); TrivialObject / plain values never pass.
    local ok,kind=pcall(function()return v:type()end)
    if not ok or kind=='TrivialObject' then return end
    if kind~='FWeakObjectPtr' then local okV,yes=pcall(function()return v:IsValid()end);return okV and yes==true and v or nil end
    local got,o=pcall(function()return v:Get()end)
    if got and o then
        local typed,t=pcall(function()return o:type()end)
        if typed and t~='TrivialObject' then local okV,yes=pcall(function()return o:IsValid()end);if okV and yes==true then return o end end
    end
end

local function hitActor(hit)
    local ok,actor=pcall(function()return resolvedObject(hit.HitObjectHandle and hit.HitObjectHandle.Actor)end)
    if ok and actor then return actor end
    -- Weak UObject properties can already be resolved by the Lua bridge.
    local direct=resolvedObject(hit.Actor)
    if direct then return direct end
    local component=resolvedObject(hit.Component)
    if component then
        local got,owner=pcall(function()return component:GetOwner()end)
        if got then return resolvedObject(owner) end
    end
end
local function isProjectile(actor)
    return valid(actor) and actor:GetFullName():lower():find('projectile',1,true)~=nil
end
local function text(v)
    if type(v)=='string' then return v end
    if v then local ok,s=pcall(function() return v:ToString() end);if ok then return s end end
    return tostring(v)
end
function M.new(helpers,log,options)
    options=options or{};local specials=require("special_beams")
    local b={};local cached,blockedUntilRelease=nil,false
    local mana=require('kamehameha_mana').new(log)
    local detonation=require('kamehameha_detonation').new(mana,log,{scale=function()return specials.explosionScale(options.mode)end,sfxGain=function()return specials.sfxScale(options.mode)end})
    local terrain=require('kamehameha_terrain').new(log)
    -- Razul's native charged-beam FX replace the old mesh orb/beam visuals.
    -- Claude 2026-10-29 (user 10:09): Galick Gun uses the native Mana Wave visuals; mouth anchor falls back to the median measured point.
    -- Claude 2026-11-21 job 2170 BEAM_SIZE (user 21.11 'skilin hangi yuzdeler arasi boyutunu ayarlayabilecegimiz ayarda gelsin: ARASINDA / Sabit'):
    --  AYARLAR > ISIN VE PATLAMA > ISIN BOYUTU (ARASINDA / SABIT) + ISIN BOYUTU KATI (x0.25 - x5), kamehameha_beam_size.lua. fxOptions.beamSize
    --  rescales the renderers' charge -> size fraction (Razul / Mana Wave visible width, the muzzle / impact / sphere follow it).
    --  job 2171 BEAM_SIZE_VISUAL (user 21.11 14:2x 'bizim animasyon boyutuna gore toprak delme vs hitboxu degismesin, ben boyutu oyunda degistirsem bile bizim belirledigimiz ayarlarda kalsin'): VISUAL ONLY - the hit radius
    --  (350 x charge x 2 x HITBOX_MULTIPLIER) and the terrain pierce radius stay on the charge for every setting (as before 2170); only the old
    --  mesh beam (no Razul) draws meshRadius. Default ARASINDA x1 = the old code path, unchanged.
    --  Special Beam Cannon keeps its own size (its renderer has no beamSize; sizeOn() false for it).
    local okBS,beamSize=pcall(require,'kamehameha_beam_size');if not okBS or type(beamSize)~='table'then log('BEAM_SIZE module unavailable: '..tostring(beamSize));beamSize=nil end
    local function sizeOn()return beamSize~=nil and specials.kind(options.mode)~='SpecialBeamCannon'end
    local fxOptions={beamSize=function(ratio,fraction)if sizeOn()then return beamSize.fraction(ratio,fraction)end;return fraction(ratio)end,twoHands=function()return specials.twoHands(options.mode)end,visualScale=function()return specials.visualScale(options.mode)end,color=function()return specials.color(options.mode)end,chargeAnchor=function(mesh)if options.mode=='MouthBeam'then local p=specials.mouthPoint(mesh);return'head',vec(p[1],p[2],p[3])end;if options.mode=='SpecialBeamCannon'and specials.sbcSocket then return specials.sbcSocket(mesh)end end} -- job 1401b SBC: orb on the fingertips
    local razul=require('beam_visual_choice').new(log,options,fxOptions) -- Claude 2026-10-30: Galick also routed (ISIN choice MANA WAVE / RAZUL)
    local chargeFx=require('kamehameha_charge_fx').new(log)
    local cleanBeam=require('kamehameha_clean_beam').new(log)
    -- Visible length is 2x Mana Wave's (user request); hit box stays Mana Wave's.
    local HIT_RANGE,VISUAL_MIN,VISUAL_MAX=19500,10000,16000
    -- At >=75% charge the beam is locked to its firing direction and the
    -- shooter cannot move (camera stays free). Below that the beam follows aim.
    local LOCK_CHARGE=0.75
    local MANA_SHORT_X=2.5
    -- >=75% shots have no range cap (visual and hit): 10 km, front at 600 m/s.
    local LOCKED_RANGE,LOCKED_SPEED=1000000,60000
    -- Firing camera pull-back + Mana Wave style shake.
    local camera=require('kamehameha_camera').new(log)
    -- job 1770 KAME_BODY_UPRIGHT (user 20.11 19:13 video 'kamera karsiya bakmasina ragmen goku farkli bir yone dogrulup butun posturu bozuyor'):
    --  from the charge until the end / cancel the body faces the camera yaw and stays upright (no pitch / roll); flags restored at the end.
    local upright=require('kamehameha_body_upright');upright.setup(helpers,log)
    -- job 1860 KAME_AIM_NEUTRAL (user 20.11 22:21 'hala oluyor'; UE4SS.log 22:18-22:19 'abp IsAiming=true AimPitch=-39.7' during every charge):
    --  the Kamehameha is held on the right mouse button = the game's AIM input, and the flight ABP's aim offset bent the torso / head of our
    --  beam montage toward the camera (down / sideways). kamehameha_aim_neutral keeps that aim offset out from the charge to the end.
    --  KAME_AB: Mods/GokuKameMenu/kame_ab.txt switches each suspect alone (upright / aimfix here, sphere / relay in the MANA WAVE files).
    local okAN,aimNeutral=pcall(require,'kamehameha_aim_neutral');if not okAN or type(aimNeutral)~='table'then log('KAME_AIMFIX module unavailable: '..tostring(aimNeutral));aimNeutral={setup=function()end,begin=function()end,tick=function()end,finish=function()end}end;aimNeutral.setup(helpers,log)
    local okAB,AB=pcall(require,'kame_ab');if not okAB or type(AB)~='table'then AB={on=function()return true end,get=function()return nil end}end
    -- job 1933 KAME_POSTURE (the real cause, from the cooked ABP_Player / BP_Player): the flight ABP's LookAt_2 (spine_01, after OUR
    --  'Interaction' montage slot, no clamp) turned chest / arms / head toward the camera point whenever BodyLookAlpha > 0; BP_Player set it
    --  to 1 on every right mouse button because Current_Ki_Selection still said 'blackhole' (the native skill under the Kamehameha slot).
    --  guardNative below makes Current_Ki_Selection = the slot's custom id (as the game does on a slot key); kamehameha_posture holds
    --  BodyLookAlpha 0 while our charge / beam runs. kame_ab.txt posture=on|off. 1770/1790 upright and 1861 aimfix are off by default now.
    local okPS,posture=pcall(require,'kamehameha_posture');if not okPS or type(posture)~='table'then log('KAME_POSTURE module unavailable: '..tostring(posture));posture={setup=function()end,begin=function()end,tick=function()end,finish=function()end}end;posture.setup(helpers,log)
    local camShaker
    -- Owned FKey value, not a view into a temporary reflected OutMappings array.
    local attackKey={KeyName=FName('LeftMouseButton')}
    local aimKey={KeyName=FName('RightMouseButton')}
    local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local mathlib=StaticFindObject('/Script/Engine.Default__KismetMathLibrary')
    local system=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')
    local function asset(path) return StaticFindObject(path..'.'..path:match('[^/]+$')) end
    local audio=require('kamehameha_audio').new(function(o,name,volume)
        local specific=specials.sfx(options.mode,name);local sound=asset(specific and specific.path or('/Game/GokuSkills/UserAudio/'..name))
        if not valid(sound) or not o or not valid(o.mesh) then return end
        return gameplay:SpawnSoundAttached(sound,o.mesh,FName('None'),vec(0,0,0),{Pitch=0,Yaw=0,Roll=0},0,true,volume*specials.sfxScale(options.mode),1,0,nil,nil,true)
    end,function(t) if valid(t) then t:Stop() end end,options)
    -- CLAUDE 1950 CHARGE_PERF (user 21.11 'kamehameha sarj almak icin bastigimda hafif bir sey takiliyor'; UE4SS.log 00:27:50 'SLOW_LOOP
    --  kamehameha_runtime 234 ms', 00:28:00 '146 ms', FACE_GAP 182 / 250 ms at 'RAZUL_FX charge orb started'): the charge press (clip start +
    --  audioPhase) and the orb step (b.startCharge, 0.2 s later) are timed part by part; one CHARGE_PERF line per charge when the two
    --  together take >= CHARGE_PERF_MS (and the first 3 charges of the session), max 1 per 3 s, 60 per session. Timing only: nothing else changes.
    local pressPerf,lastPlayMs,chargePerfN,chargePerfAt=nil,nil,0,-1e9;local CHARGE_PERF_MS=20
    function b.audioPhase(o,phase) local cpT=os.clock();local cp=phase=='charge'and{}or nil -- CLAUDE 1950 CHARGE_PERF
        if phase=='charge' then if AB.on('upright') then pcall(upright.begin,b,o and o.rig) end;cp.upright=os.clock();pcall(aimNeutral.begin,b,AB.get('aimfix')or'off');pcall(aimNeutral.armBegin,b); -- CLAUDE 3044 AIM_ARM
        cp.aim=os.clock();if AB.on('posture') then pcall(posture.begin,b) end;cp.posture=os.clock() end;audio:phase(o,phase);if cp then cp.audio=os.clock()end;pcall(function()local s=require('goku_beam_state');s.phase=phase;s.owner=o;s.at=os.clock();s.mode=options.mode end);pcall(function()local f=io.open('Mods/GokuKameMenu/player_beam.txt','w');if f then f:write(string.format('%s %.3f %s',tostring(phase),os.clock(),tostring(options.mode or'-'))..(audio.voiceTail and audio:voiceTail(phase)or''));f:close()end end)
        if cp then local e=os.clock();pressPerf={at=e,anim=lastPlayMs or 0,upright=(cp.upright-cpT)*1000,aim=(cp.aim-cp.upright)*1000,posture=(cp.posture-cp.aim)*1000,audio=(cp.audio-cp.posture)*1000,file=(e-cp.audio)*1000};lastPlayMs=nil end -- CLAUDE 1950
    end -- job 760 BEAM_CLASH -- job 1414b player_beam.txt bridge (GokuMod rival AI)
    function b.audioTick(dt) audio:tick(dt);pcall(upright.tick,b,dt);pcall(aimNeutral.tick,b,dt);pcall(aimNeutral.armTick,b);pcall(posture.tick,b,dt);pcall(camera.tick,dt,camShaker);pcall(detonation.tick,dt);pcall(terrain.tick) end -- job 1770 upright tick
    function b.audioReset() pcall(upright.finish,b,'charge/beam ended');pcall(aimNeutral.finish,b,'charge/beam ended');pcall(aimNeutral.armFinish,b,'charge/beam ended');pcall(posture.finish,b,'charge/beam ended');audio:reset();pcall(function()require('goku_beam_state').phase=nil end);pcall(function()local f=io.open('Mods/GokuKameMenu/player_beam.txt','w');if f then f:write(string.format('none %.3f -',os.clock()));f:close()end end) end -- job 1414b
    function b.owner()
        local pc=helpers.GetPlayerController();if not valid(pc) then cached=nil;return end
        local actor=pc:K2_GetPawn();if not valid(actor) then cached=nil;return end
        if cached and same(cached.actor,actor) and same(cached.pc,pc) and valid(cached.mesh) and same(property(cached.mesh,'SkeletalMesh'),cached.model) then return cached end
        blockedUntilRelease=true
        specials.invalidate() -- a new pawn/model must not use the previous family cache
        -- BP_Player_C is an ACharacter using inherited Mesh. Only the Dajir
        -- wrapper uses VisualMesh; the animation skeleton determines the rig.
        local wrapper=actor:GetFullName():find('Dajir_Character_C',1,true)~=nil
        local mesh=property(actor,wrapper and 'VisualMesh' or 'Mesh')
        if not valid(mesh) then cached=nil;return end
        local model=property(mesh,'SkeletalMesh');if not valid(model) then cached=nil;return end
        local skeleton=model:GetSkeleton();if not valid(skeleton) then cached=nil;return end
        cached={pc=pc,actor=actor,mesh=mesh,model=model,rig=skeleton:GetFullName():find('/Game/SuperheroFlight/',1,true) and 'Flight' or 'ALS'}
        return cached
    end
    -- CLAUDE 1281: the hand_r-carrying visible body (falls back to the native mesh when it has no hand_r).
    function b.handMesh(o) local c,socket=visibleBody.handComponent(o.actor,o.mesh);if c and socket then return c end;return o.mesh end
    function b.current(o) return o and same(o.pc,helpers.GetPlayerController()) and same(o.actor,o.pc:K2_GetPawn()) and valid(o.mesh) end
    function b.rig(o)return o.rig end
    function b.profileAllowed(o)return specials.allowed(options.mode)end
    function b.earlyBeam(phase,elapsed)return(specials.earlyKind and specials.earlyKind(specials.kind(options.mode))or specials.galickLike(specials.kind(options.mode)))and phase=='fire'and elapsed>=.12 end -- job 1401b: SBC like Galick
    function b.resolveClip(o,rig,phase)return specials.animation(options.mode,rig,phase)end
    function b.ready(o)
        if not b.profileAllowed(o)then return false end
        if specials.kind(options.mode)~='Kamehameha'then
            for _,rig in ipairs({'ALS','Flight'})do for _,phase in ipairs({'hold','fire','fireLoop','ending'})do local clip=specials.animation(options.mode,rig,phase);if not clip or not valid(asset(clip.path))then return false end end end
            -- mouth point always resolves (measured or fallback); the menu shows the native body, never block on it
        end
        if not o or not b.current(o) or not valid(gameplay) or not valid(mathlib) or not valid(system) then return false end
        for _,rig in ipairs({'ALS','Flight'}) do
            for _,clip in ipairs({'1IN1','2CG1','3HT1','4LP1','6OT2'}) do
                if not valid(asset('/Game/GokuForms/Animations/Kamehameha/'..rig..'/A_0000_40_S_BST_a001_ry1_'..clip)) then return false end
            end
            if not valid(asset('/Game/GokuForms/Animations/Kamehameha/'..rig..'/Goku_Kame_ChargeHold')) then return false end
        end
        return valid(asset('/Game/GokuSkills/FX/SM_KameBeam')) and valid(asset('/Game/GokuSkills/FX/M_KameBeam'))
    end
    function b.available(o)
        if not b.current(o)or not b.profileAllowed(o)or not o.mesh:IsVisible()then return false end
        local model=property(o.mesh,'SkeletalMesh')
        return valid(model) and model:GetFullName():find('/Game/Goku',1,true)~=nil and valid(o.mesh:GetAnimInstance())
    end
    -- job 1790 KAME_FIRE_ALIVE: the last montage token this engine started (same object the timeline holds); cleared on stop / map change
    local lastPlay
    -- CLAUDE 2160 CLIP_END (user 21.11 13:13 video 'gogeta kamehameha atarken atista bir kere takiliyor'; UE4SS.log 21.11 13:12:18-13:14:18: every
    --  fire 'Animation start ..._3HT1' -> 0.27-0.54 s later 'Kamehameha: animation interrupted (stun/hit), resumed' -> 0.15-0.17 s later
    --  '..._4LP1'; the same line ~0.8-1.0 s after every '..._6OT2'; Gogeta 0110 / 0110_00, Vegeta 0020_31 / 0020_60 alike): the special /
    --  fusion clips run their timeline stage for the clip's full GetPlayLength, but the dynamic montage started its 0.18 s blend-out at
    --  length - 0.18 s (BlendOutTriggerTime -1), so Montage_IsPlaying went false before the stage ended, b.interrupted took that natural end
    --  for a stun and Montage_Play restarted the clip at 0 = the pose jumped back to the start of the fire clip for ~0.17 s (the hitch at the
    --  shot) and the ending clip replayed its start. Now: a one-shot clip blends out only at its end (BlendOutTriggerTime 0: full weight to
    --  the last frame, the next clip blends in from there), and a one-shot montage that stopped within CLIP_END_MARGIN s of its end is a
    --  natural end (no resume, one 'KAME_CLIP_END' line); a montage displaced earlier (stun / hit / knock-back) is resumed as before.
    --  Looping clips (hold / fire loop) unchanged.
    local CLIP_HOLD,CLIP_END_MARGIN,clipEndLogs=true,.28,0
    local function clipLen(a)local ok,v=pcall(function()return tonumber(a:GetPlayLength())end);if ok and finite(v)and v>0 then return v end;local p=tonumber(property(a,'SequenceLength'));if finite(p)and p>0 then return p end end
    function b.play(o,path,loop)
        local playT0=os.clock() -- CLAUDE 1950 CHARGE_PERF
        if not b.available(o) then return end
        local animation=asset(path);if not valid(animation) then return end
        local model=property(o.mesh,'SkeletalMesh')
        if not same(property(animation,'Skeleton'),model:GetSkeleton()) then return end
        local instance=o.mesh:GetAnimInstance()
        log('Animation start: '..path)
        local montage=instance:PlaySlotAnimationAsDynamicMontage(animation,FName(o.rig=='Flight' and 'Interaction' or 'FullBody'),.12,.18,1,loop and 999 or 1,(loop or not CLIP_HOLD) and -1 or 0,0) -- CLAUDE 2160: one-shot clips blend out at their end
        lastPlayMs=(os.clock()-playT0)*1000 -- CLAUDE 1950 CHARGE_PERF
        if valid(montage) then
            local movement=property(o.actor,'CharacterMovement')
            local tok={instance=instance,montage=montage,movement=movement,mode=valid(movement) and property(movement,'MovementMode') or nil,
                loop=loop==true,len=not loop and clipLen(animation) or nil,clip=path:match('[^/]+$')or path} -- CLAUDE 2160 CLIP_END
            lastPlay={clip=path:match('[^/]+$')or path,token=tok,loop=loop==true} -- job 1790
            return tok
        end
    end
    function b.stop(o,t)
        if lastPlay and lastPlay.token==t then lastPlay=nil end -- job 1790
        -- Retire ONLY our montage even if this pawn has just lost possession.
        if o and valid(o.mesh) and valid(t.instance) and valid(t.montage) and same(o.mesh:GetAnimInstance(),t.instance) then t.instance:Montage_Stop(.08,t.montage) end
    end
    function b.interrupted(o,t)
        if not b.current(o) or not same(o.mesh:GetAnimInstance(),t.instance) then return true end
        -- Claude 2026-10-18 (user): a stun / hit reaction / knock-back no longer cancels the Kamehameha.
        -- If our montage was displaced it is resumed (at most every 0.25 s) and charge/fire keep running;
        -- only a pawn/anim-instance change (death, possession, form mesh swap) still cancels.
        local playing=valid(t.montage) and t.instance:Montage_IsPlaying(t.montage)
        if playing and not t.loop and t.len then local ok,p=pcall(function()return tonumber(t.instance:Montage_GetPosition(t.montage))end);if ok and finite(p)then t.pos=p end end -- CLAUDE 2160
        if valid(t.montage) and not playing and not t.loop and t.len and(t.ended or(t.pos and t.pos>=t.len-math.min(CLIP_END_MARGIN,t.len*.5)))then
            -- CLAUDE 2160 CLIP_END: the one-shot clip reached its end - not a stun, never restarted
            if not t.ended then t.ended=true
                if clipEndLogs<20 then clipEndLogs=clipEndLogs+1;log(string.format('KAME_CLIP_END %s natural end at %.2f / %.2f s (not resumed, job 2160)',tostring(t.clip),t.pos or -1,t.len))end
            end
        elseif valid(t.montage) and not playing then
            local now=os.clock()
            if not t.resumeAt or now>=t.resumeAt then
                t.resumeAt=now+.25
                pcall(function()t.instance:Montage_Play(t.montage,1,0,0,false)end)
                if not t.resumeLogged then t.resumeLogged=true;log('Kamehameha: animation interrupted (stun/hit), resumed') end
            end
        end
        if valid(t.movement) then local m=property(t.movement,'MovementMode');if m then t.mode=m end end
        return false
    end
    local function trajectory(o)
        local left=visibleBody.hand(o.actor,o.mesh,'hand_l');local right=visibleBody.hand(o.actor,o.mesh,'hand_r') -- CLAUDE 1281
        local start=options.mode=='MouthBeam'and specials.mouth(visibleBody.mesh(o.actor,o.mesh)or o.mesh)or options.mode=='SpecialBeamCannon'and specials.sbcPoint and specials.sbcPoint(visibleBody.mesh(o.actor,o.mesh)or o.mesh)or vec( -- job 1401b SBC fingertips
            (left.X+right.X)/2,(left.Y+right.Y)/2,(left.Z+right.Z)/2)
        local camera=property(o.actor,'FollowCamera')
        local rotation=valid(camera) and camera:K2_GetComponentRotation() or o.pc:GetControlRotation()
        local direction=mathlib:GetForwardVector({Pitch=rotation.Pitch,Yaw=rotation.Yaw,Roll=rotation.Roll})
        -- Keep the beam's near cap ahead of the hands/body, including when
        -- the camera looks along its length. Full-charge radius is 50 cm.
        return vec(start.X+direction.X*10,start.Y+direction.Y*10,start.Z+direction.Z*10),vec(direction.X,direction.Y,direction.Z)
    end
    local function hands(o)
        local l=visibleBody.hand(o.actor,o.mesh,'hand_l') -- CLAUDE 1281
        local r=visibleBody.hand(o.actor,o.mesh,'hand_r')
        return vec((l.X+r.X)/2,(l.Y+r.Y)/2,(l.Z+r.Z)/2)
    end
    function b.updateCharge(o,t,ratio)
        if (specials.kind(options.mode)=='FinalFlash'or specials.galickLike(specials.kind(options.mode)))and b.current(o)then pcall(chargeFx.tick,o,ratio,specials.color(options.mode),specials.kind(options.mode)=='FinalFlash'and b.nativeActor(o)or nil)end
        if t.niagara then
            if not b.current(o) then return false end
            return razul.updateCharge(t.niagara,b.nativeActor(o),ratio)
        end
        if not b.current(o) or not valid(t.actor) then return false end
        t.actor:SetLifeSpan(2)
        -- Attached to the animated hand: Unreal updates position every frame.
        -- Only size is sampled by the mod; no 20 Hz world-position teleports.
        -- Same hand-sized maximum; runtime now fills charge over 15 seconds.
        local radius=6+12*math.max(0,math.min(1,ratio))
        local size=radius*specials.visualScale(options.mode)/50
        t.actor:SetActorScale3D(vec(size,size,size))
        return true
    end
    function b.stopCharge(_,t)
        pcall(chargeFx.reset)
        if t.niagara then razul.stop(t.niagara) end
        if valid(t.actor) then t.actor:K2_DestroyActor() end
    end
    -- CLAUDE 1950 CHARGE_PERF: one line for the press + orb step of this charge (see b.audioPhase)
    local function chargePerf(T0,P,G0)
        local now=os.clock();local orbMs=(now-T0)*1000
        local pr=pressPerf;if pr and not(now>=pr.at and now-pr.at<5)then pr=nil end;pressPerf=nil
        local pressMs=pr and(pr.anim+pr.upright+pr.aim+pr.posture+pr.audio+pr.file)or 0
        chargePerfN=chargePerfN+1
        if chargePerfN>60+3 then return end
        if not(chargePerfN<=3 or(orbMs+pressMs>=CHARGE_PERF_MS and(now<chargePerfAt or now-chargePerfAt>=3)))then return end
        chargePerfAt=now
        local D=P.det or{};local R=require('kamehameha_razul');local G1={0,0,0};pcall(function()local pf=require('goku_skill_preload').pf;G1={pf.getN or 0,pf.getMiss or 0,pf.getMs or 0}end)
        local prep=((P.prep or T0)-T0)*1000;local known=(D.feedback or 0)+(D.terrain or 0)+(D.shock or 0)
        log(string.format('CHARGE_PERF #%d orb step %.0f ms = prepare %.0f (sounds %.0f, planet %.0f, sphere %.0f, world %.0f) + clean %.0f + check %.0f + orb %.0f (spawn %.0f, first colour/size %.0f) | press %.0f ms (anim %.0f, upright %.0f, aimfix %.0f, posture %.0f, audio %.0f, file %.0f) | preload look-ups %d, missed %d, %.0f ms (job 1950)',
            chargePerfN,orbMs,prep,D.feedback or 0,D.terrain or 0,D.shock or 0,math.max(0,prep-known),((P.clean or T0)-(P.prep or T0))*1000,((P.check or T0)-(P.clean or T0))*1000,
            ((P.orb or now)-(P.check or now))*1000,R.perfSpawn or 0,R.perfFirst or 0,
            pressMs,pr and pr.anim or 0,pr and pr.upright or 0,pr and pr.aim or 0,pr and pr.posture or 0,pr and pr.audio or 0,pr and pr.file or 0,
            G1[1]-G0[1],G1[2]-G0[2],G1[3]-G0[3]))
    end
    function b.startCharge(o)
        local T0,P,G0=os.clock(),{},{0,0,0} -- CLAUDE 1950 CHARGE_PERF
        pcall(function()local pf=require('goku_skill_preload').pf;G0={pf.getN or 0,pf.getMiss or 0,pf.getMs or 0}end)
        pcall(function()require('kamehameha_detonation').perf=nil end)
        pcall(detonation.prepare,o)
        P.prep=os.clock();pcall(function()P.det=require('kamehameha_detonation').perf end)
        if require('kamehameha_razul').clearView then pcall(cleanBeam.prepare)end
        P.clean=os.clock()
        if not b.current(o) then return end
        if razul.available() then
            P.check=os.clock();pcall(function()local R=require('kamehameha_razul');R.perfSpawn=nil;R.perfFirst=nil end)
            local c=razul.startCharge(b.handMesh(o),b.nativeActor(o)) -- CLAUDE 1281
            P.orb=os.clock()
            log('RAZUL_FX charge orb started')
            pcall(chargePerf,T0,P,G0)
            return {niagara=c}
        end
        local mesh=asset('/Game/GokuSkills/FX/SM_KameCharge')
        local mat=asset('/Game/GokuSkills/FX/M_KameCharge')
        if not valid(mesh) or not valid(mat) then return end
        local actor=o.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),hands(o),{Pitch=0,Yaw=0,Roll=0})
        if not valid(actor) then return end
        actor:SetLifeSpan(2)
        local ok,why=pcall(function()
            local c=property(actor,'StaticMeshComponent');assert(valid(c))
            c:SetMobility(2);c:SetCollisionEnabled(0);c:SetStaticMesh(mesh)
            c:SetMaterial(0,mat);c:SetCastShadow(false)
            actor:K2_AttachToComponent(b.handMesh(o),FName('hand_r'),1,1,1,false) -- CLAUDE 1281
            b.updateCharge(o,{actor=actor},0)
        end)
        if not ok then actor:K2_DestroyActor();error(why) end
        return {actor=actor}
    end
    function b.startBeam(o,ratio)
        if not b.current(o) then return end
        local start,direction=trajectory(o)
        log('Beam trajectory ready')
        local rotation=mathlib:MakeRotFromZ(direction)
        log('Beam rotation ready')
        -- UE4SS's world helper owns the spawn transform internally.
        local world=o.actor:GetWorld();if not valid(world) then return end
        local actor=world:SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),start,
            {Pitch=rotation.Pitch,Yaw=rotation.Yaw,Roll=rotation.Roll})
        log('Beam world spawn returned')
        if not valid(actor) then return end
        actor:SetLifeSpan(2) -- Also retires safely when possession changes.
        -- The native root/tip emitters still rendered in the user's clean-view
        -- tests despite successful toggle calls. Do not spawn that system here.
        local cleanView=require('kamehameha_razul').clearView==true
        -- Claude 2026-10-29 v2 (user 15:46): TEMIZ keeps Razul's beam (only its swirl sphere is hidden in kamehameha_razul).
        local useRazul=razul.available()
        local beamFx
        local cleanMaterials
        local ok,why=pcall(function()
            local component=property(actor,'StaticMeshComponent');assert(valid(component),'Beam component missing')
            component:SetMobility(2);component:SetCollisionEnabled(0)
            if useRazul then
                -- Invisible anchor actor: keeps the verified hand attachment and
                -- trace origin; the visible beam is Razul's NS_Beam.
                component:SetCastShadow(false)
                actor:K2_AttachToComponent(b.handMesh(o),FName('hand_r'),1,1,1,false) -- CLAUDE 1281
                component:SetAbsolute(false,true,true)
                actor:SetActorScale3D(vec(1,1,1))
                local rx=mathlib:MakeRotFromX(direction)
                beamFx=razul.startBeam(o.actor,b.nativeActor(o),start,direction,{Pitch=rx.Pitch,Yaw=rx.Yaw,Roll=rx.Roll},ratio)
                return
            end
            component:SetStaticMesh(asset('/Game/GokuSkills/FX/SM_KameBeam'))
            local material=asset('/Game/GokuSkills/FX/M_KameBeam_DBSZ')
            if not valid(material) then material=asset('/Game/GokuSkills/FX/M_KameBeam') end
            -- Imported Core/Shell section mappings are verified in the asset.
            component:SetCastShadow(false)
            actor:K2_AttachToComponent(b.handMesh(o),FName('hand_r'),1,1,1,false) -- CLAUDE 1281
            component:SetAbsolute(false,true,true)
            actor:SetActorScale3D(vec(.001,.001,.001))
            if cleanView then cleanMaterials=cleanBeam.bind(component,razul.color(b.nativeActor(o)));log('CLEAN_BEAM body only; native NS_Beam root/tip system not spawned')end
        end)
        if not ok then if beamFx then razul.stop(beamFx) end;actor:K2_DestroyActor();error(why) end
        local ok,collision=pcall(mana.start,o,start)
        if not ok then if beamFx then razul.stop(beamFx) end;actor:K2_DestroyActor();error(collision)end
        log('Beam started; charge='..string.format('%.2f',ratio)..'; fx='..(beamFx and ('RAZUL scale='..string.format('%.2f',razul.beamScale(ratio))) or 'mesh')..'; native Mana Wave overlap box')
        pcall(function()if beamSize then log(string.format('BEAM_SIZE %s %s%s charge=%.0f%%%s',beamSize.modeName(),beamSize.label(),sizeOn()and''or' (not used by this beam)',ratio*100,beamFx and string.format(' visual scale=%.2f',razul.beamScale(ratio))or''))end end) -- job 2170 BEAM_SIZE
        camShaker=b.nativeActor(o);pcall(camera.begin,o,ratio)
        local locked=ratio>=LOCK_CHARGE
        -- MANAWAVE_LONG (user 01.11 15:59 'mana wave seceneginin %75 altindaki uzunlugunu 2.5 katina cikar'): with the MANA WAVE look a
        -- shot under 75% reaches 2.5x as far (visible length and hit range); Razul look and locked shots unchanged.
        local manaK=(not locked and razul.isMana and razul.isMana())and MANA_SHORT_X or 1
        local lockRot
        if locked then
            -- job 1770: the held lock rotation is upright (pitch / roll 0) and faces the beam's yaw; it used to copy the actor's pitch / roll
            --  (flight tilt at the moment of release) and held that crooked pose for the whole shot. Beam direction / lock rule unchanged.
            pcall(function()local r=o.actor:K2_GetActorRotation();local yaw=r.Yaw
                if direction.X*direction.X+direction.Y*direction.Y>1e-4 then yaw=math.deg(math.atan(direction.Y,direction.X))end
                lockRot={Pitch=0,Yaw=yaw,Roll=0}end)
            if lockRot then pcall(upright.lock,b,lockRot.Yaw)end
            pcall(function()o.pc:SetIgnoreMoveInput(true)end)
            pcall(function()local m=property(o.actor,'CharacterMovement');if valid(m) then m:StopMovementImmediately() end end)
            log('Beam locked (charge '..string.format('%.0f',ratio*100)..'%): direction fixed, movement disabled')
        end
        return {actor=actor,niagara=beamFx,cleanMaterials=cleanMaterials,manaCollision=collision,distance=1,charge=math.max(0,math.min(1,ratio)),
            direction=direction,visualRange=not locked and (VISUAL_MIN+math.random()*(VISUAL_MAX-VISUAL_MIN))*manaK or nil,manaK=manaK,locked=locked,lockPc=locked and o.pc or nil,lockRot=lockRot,firedAt=os.clock()} -- job 1790 firedAt
    end
    -- job 882 BEAM_STEER helpers
    local steerCheck,steerState=0,true
    local function steerOn()
        local now=os.clock();if now<steerCheck then return steerState end;steerCheck=now+2
        local f=io.open('Mods/GokuKameMenu/combat_steer.txt','r');local v=f and f:read('*l');if f then f:close()end
        steerState=(v and v:lower():match('^%s*on'))~=nil;return steerState -- job 1150 (user 22:13): beam steering shelved, opt-in
    end
    local function steerTo(cur,want,maxDeg)
        local d=cur.X*want.X+cur.Y*want.Y+cur.Z*want.Z;if d>1 then d=1 elseif d<-1 then d=-1 end
        local ang=math.deg(math.acos(d));if ang<=maxDeg or ang<1e-3 then return vec(want.X,want.Y,want.Z)end
        -- rotate cur toward want by maxDeg (great circle)
        local wx,wy,wz=want.X-cur.X*d,want.Y-cur.Y*d,want.Z-cur.Z*d;local wl=math.sqrt(wx*wx+wy*wy+wz*wz)
        if wl<1e-6 then wx,wy,wz=-cur.Y,cur.X,0;wl=math.sqrt(wx*wx+wy*wy);if wl<1e-6 then wx,wy,wz,wl=0,0,1,1 end end
        wx,wy,wz=wx/wl,wy/wl,wz/wl;local r=math.rad(maxDeg);local c,s=math.cos(r),math.sin(r)
        return vec(cur.X*c+wx*s,cur.Y*c+wy*s,cur.Z*c+wz*s)
    end
    -- job 1790 KAME_FIRE_ALIVE (user 20.11 'b animasyon %75-%100 arasinda atesledigi surece animasyon devam etmeliydi'): every 4 s while a
    --  locked (>=75 %) shot fires: fire time, the montage this engine started last (must be the fire loop 4LP1 / the skill's fireLoop clip)
    --  and whether it still plays, beam length and look. Read only; the 4 s step keeps it under the log throttle (8 lines per tag per 30 s).
    function b.fireAlive(o,t,length)
        local lp=lastPlay;local clip,playing,pos='-','?',-1
        if lp then clip=lp.clip;local k=lp.token
            if k and valid(k.instance) and valid(k.montage) then pcall(function()playing=tostring(k.instance:Montage_IsPlaying(k.montage)==true)end);pcall(function()pos=tonumber(k.instance:Montage_GetPosition(k.montage))or -1 end) end
        end
        local look=t.niagara and((razul.isMana and razul.isMana())and'MANA WAVE'or'RAZUL')or'mesh'
        log(string.format('KAME_FIRE_ALIVE %.1fs charge=%.0f%% anim=%s loop=%s playing=%s pos=%.2f len=%.0fm look=%s',os.clock()-(t.firedAt or os.clock()),(t.charge or 0)*100,clip,tostring(lp and lp.loop),playing,pos,(length or 0)/100,look))
    end
    function b.updateBeam(o,t,ratio,dt)
        if not b.current(o) or not valid(t.actor) then return false end
        t.actor:SetLifeSpan(2) -- Renew while held; retire if the updater stops.
        -- The front travels at 200 m/s while held, with no fixed range cap.
        -- Collision/damage traces stop at the front, never beyond it.
        dt=dt or 0
        if not finite(dt) or dt<0 then return false end
        -- Mana Wave range logic (ProjectileBeamBlast): its hit box reaches
        -- ~19.5k units (Box X 9765 +/- 32*303.6) while the visible ray is only
        -- 5k-8k units (RandomFloatInRange in IncreaseBeamLength).
        if t.locked then t.distance=math.min(LOCKED_RANGE,(t.distance or 1)+LOCKED_SPEED*dt)
        else t.distance=math.min(HIT_RANGE*(t.manaK or 1),(t.distance or 1)+20000*(t.manaK or 1)*dt) end
        if not finite(t.distance) then return false end
        -- Locked shot: hold the character in its firing pose/facing every tick
        -- (the native aim rotation would otherwise turn it with the camera).
        if t.locked and t.lockRot then pcall(function()o.actor:K2_SetActorRotation(t.lockRot,true)end) end
        -- job 882 BEAM_STEER (user 14:11 'Kamehameha yon kontrolu'): the mouse bends the beam with a turn limit
        -- (locked >=75% shot 35 deg/s, normal shot 240 deg/s). Off: Mods/GokuKameMenu/combat_steer.txt = off.
        local direction
        if steerOn() then
            local want=select(2,trajectory(o))
            local cur=t.steerDir or (t.locked and t.direction) or want
            direction=steerTo(cur,want,(t.locked and 35 or 240)*dt)
            t.steerDir=direction
            if t.locked then t.direction=direction end
        else direction=t.locked and t.direction or select(2,trajectory(o)) end
        local range=t.distance
        -- Trace from the actual attached beam origin, not a newly sampled hand
        -- midpoint that can differ from its latched attachment offset.
        local position=t.actor:K2_GetActorLocation()
        local start=vec(position.X,position.Y,position.Z)
        local visualRadius=350*(t.charge or math.max(0,math.min(1,ratio)))
        local meshRadius=visualRadius;if sizeOn()and not beamSize.isDefault()then meshRadius=350*beamSize.charge(t.charge or math.max(0,math.min(1,ratio)))*beamSize.mul()end -- job 2171 BEAM_SIZE_VISUAL: visual only (old mesh beam); hit radius / pierce keep visualRadius (charge)
        local endpoint=vec(start.X+direction.X*range,start.Y+direction.Y*range,start.Z+direction.Z*range)
        -- The requested2.5x factor widens the existing damage box independently
        -- of the visible beam; the drilling radius uses the same factor.
        local hit={};local color={R=0,G=0,B=0,A=0};local radius=math.max(.01,visualRadius*2*require('kamehameha_terrain').HITBOX_MULTIPLIER)
        local ignored={o.actor,t.actor}
        local original=property(o.actor,'PlayerReference')
        if valid(original) and not same(original,o.actor) then ignored[#ignored+1]=original end
        -- Walls limit the beam along its centre line. Sweeping the full radius
        -- against terrain would stop a thick ground shot at its own origin.
        local blocked=false
        for attempt=1,8 do
            hit={}
            blocked=system:LineTraceSingle(o.actor,start,endpoint,0,false,ignored,0,hit,true,color,color,0)
            if not blocked then break end
            local obstacle=hitActor(hit)
            if not isProjectile(obstacle) then break end
            ignored[#ignored+1]=obstacle;blocked=false
        end
        local length=range;t.target=nil
        if blocked then
            if finite(hit.Distance) then length=math.max(1,math.min(range,hit.Distance)) end
            t.target=hitActor(hit)
        end
        -- A native overlap bridge error must not cancel the held attack and
        -- restart charging. Keep visual/input lifecycle independent of contact.
        -- Contact query at 10 Hz (damage pulses are 0.5 s), not every 16 ms frame.
        local clock=os.clock()
        local due=not t.lastContact or clock-t.lastContact>=.1
        if due then t.lastContact=clock end
        local ok,targets=true,t.targets
        if due then ok,targets=pcall(function()
            t.contactStage='rotation'
            local rot=mathlib:MakeRotFromX(direction)
            local ownedRotation={Pitch=rot.Pitch,Yaw=rot.Yaw,Roll=rot.Roll}
            t.contactStage='overlap'
            return mana.update(o,t.manaCollision,start,direction,length,radius,ownedRotation)
        end) end
        t.targets=ok and targets or {}
        if not t.targets then t.targets={} end
        if not ok and not t.contactErrorReported then
            t.contactErrorReported=true
            log('Beam contact error ['..t.contactStage..'/'..tostring(t.manaCollision.stage)..']: '..tostring(targets))
        end
        if #t.targets>0 then t.target=t.targets[1] end
        local contactName=valid(t.target) and t.target:GetFullName() or 'none'
        if contactName~=t.contactName then
            t.contactName=contactName
            log('Beam contact: '..contactName..'; radius='..string.format('%.2f',radius))
        end
        t.impactActor=blocked and hitActor(hit)or nil
        t.impactNormal=nil;pcall(function()t.impactNormal={X=hit.ImpactNormal.X,Y=hit.ImpactNormal.Y,Z=hit.ImpactNormal.Z}end)
        local noBlast=specials.noBlast and specials.noBlast(options.mode) -- Claude 2026-11-08 job 1406b SBC_NO_BLAST: no holes / crater
        if blocked and not noBlast then pcall(terrain.drill,o,t,vec(start.X+direction.X*length,start.Y+direction.Y*length,start.Z+direction.Z*length),direction,length)end -- job 2150 BEAM_PIERCE_SYNC: + hit distance (tunnel front = visible beam front)
        require('kamehameha_detonation').track(t,start,direction,length,blocked,hit,t.targets)
        if t.locked and os.clock()>=(t.aliveAt or 0) then t.aliveAt=os.clock()+4;pcall(b.fireAlive,o,t,length) end -- job 1790 KAME_FIRE_ALIVE
        -- Front-pivot mesh grows away from the hand; attachment follows each render frame.
        t.actor:K2_SetActorRotation(mathlib:MakeRotFromZ(direction),true)
        if t.niagara then
            -- Razul beam: world-space start/end; size follows charge (15 s = 100%).
            local rx=mathlib:MakeRotFromX(direction)
            -- Claude 2026-11-21 job 2139 MANAWAVE_THROUGH (user: 'goku hala sonsuza kadar gitmiyor'): a locked (>=75 %) MANA WAVE beam stopped its
            --  visible length at the first centre-line contact (ground / building: MANAWAVE_LEN stuck at 43 m / 660 m while an open-sky shot grew to
            --  5 km). It now always shows the whole front (range, 600 m/s up to 10 km) and goes on through; the impact effect stays at the contact
            --  (hitLen). Damage, hit box, terrain drill, detonation and the RAZUL look / shots under 75 % unchanged.
            local shownLen,hitLen=math.min(length,t.visualRange or length),nil
            if t.locked and blocked and razul.isMana and razul.isMana()and range>shownLen then hitLen=shownLen;shownLen=range end
            return razul.updateBeam(t.niagara,b.nativeActor(o),start,direction,{Pitch=rx.Pitch,Yaw=rx.Yaw,Roll=rx.Roll},shownLen,t.charge or ratio,hitLen)
        end
        -- Preserve the accepted visual scale; the trace now matches it.
        if t.cleanMaterials then cleanBeam.update(t.cleanMaterials,razul.color(b.nativeActor(o)),gameplay:GetRealTimeSeconds(o.actor))end
        local shown=meshRadius*specials.visualScale(options.mode) -- visual only; hit radius above keeps visualRadius -- job 2171 BEAM_SIZE_VISUAL (was visualRadius)
        t.actor:SetActorScale3D(vec(shown/50,shown/50,math.min(length,t.visualRange or length)/100))
        return true
    end
    function b.stopBeam(o,t,reason)
        pcall(camera.finish)
        if t.firedAt then log(string.format('KAME_FIRE_END after %.1fs reason=%s locked=%s anim=%s',os.clock()-t.firedAt,tostring(reason or'cancel/hitch'),tostring(t.locked==true),lastPlay and lastPlay.clip or'-'))end -- job 1790
        if t.locked and valid(t.lockPc) then pcall(function()t.lockPc:SetIgnoreMoveInput(false)end);t.lockPc=nil end
        if t.niagara then razul.stop(t.niagara) end
        mana.stop(t.manaCollision)
        if valid(t.actor) then t.actor:K2_DestroyActor() end
        if reason=='input-released' and b.current(o)and specials.noBlast and specials.noBlast(options.mode)then
            log('SBC_NO_BLAST release: no explosion / shock sphere / crater (job 1406b)')
        elseif reason=='input-released' and b.current(o)and(function()local f=io.open('Mods/GokuKameMenu/kame_no_detonation.txt','r');local v=f and(f:read('*l')or'')or'';if f then f:close()end;return v:lower():match('^%s*on')~=nil end)()then
            log('KAME_NO_DETONATION release: ISIN PATLAMASI YOK -> no explosion / crater (job 3002)') -- CLAUDE 3002 NO_DETONATION
        elseif reason=='input-released' and b.current(o)then
            local ok,why=pcall(detonation.release,o,t,reason)
            if not ok then log('KAME_DETONATION release error '..tostring(why))end
        end
    end
    local kiLedger={owner=nil,debt=0}
    function b.spendKi(o,t,dt)
        if not b.current(o)or not finite(dt)or dt<0 then return false end
        local source=property(o.actor,'PlayerReference');if not valid(source)then source=o.actor end
        local ki=property(source,'KiMeter');if not finite(ki)or ki<=0 then return false end
        -- Carry fractions and any native float rounding forward, never reset per pulse.
        if not same(kiLedger.owner,source)then kiLedger={owner=source,debt=0}end
        kiLedger.debt=kiLedger.debt+20*specials.kiScale(options.mode)*dt;t.kiDebt=kiLedger.debt
        if kiLedger.debt<=0 then return true end
        if ki<=t.kiDebt then source:SetPropertyValue('KiMeter',0);kiLedger.debt=0;t.kiDebt=0;return false end
        local nextKi=ki-t.kiDebt
        if nextKi<ki then
            source:SetPropertyValue('KiMeter',nextKi)
            local after=property(source,'KiMeter')
            if finite(after)then kiLedger.debt=kiLedger.debt-math.max(0,ki-after);t.kiDebt=kiLedger.debt end
        end
        if not same(source,o.actor)then pcall(function()o.actor:SetPropertyValue('KiMeter',property(source,'KiMeter'))end)end
        return true
    end
    function b.damage(o,t,ratio,dt)
        if not b.current(o) then t.damageStates={};return end
        local source=property(o.actor,'PlayerReference');if not valid(source) then source=o.actor end
        -- Flight may have a separate pawn and a retained ground player actor.
        -- Both represent the shooter, so neither can be damaged by this beam.
        local buffer=property(source,'SaveBuffer')
        if not valid(buffer) then
            if not t.statReported then t.statReported=true;log('Beam damage blocked: SaveBuffer missing') end
            return
        end
        local stat=property(buffer,'SpiritNumberStatF')
        if not finite(stat) or stat<=0 or not finite(dt) or dt<=0 then
            if not t.statReported then t.statReported=true;log('Beam damage blocked: invalid Spirit='..tostring(stat)..' dt='..tostring(dt)) end
            return
        end
        -- Mana Wave tracks all characters inside its box, not just one ray hit.
        -- Each target gets an independent half-second contact accumulator.
        -- KAME_FORMDMG (user 01.11 14:02 'oyun basinda iyi ama oyun sonunda az vuruyor'): the native ki / beam / melee damage of the
        -- player is multiplied by the active form (TransformMultipler) but this beam only used the raw Spirit stat, so with strong
        -- forms against late-game enemies it hit for a tiny fraction of them. The beam now follows the same form multiplier.
        local formMult=tonumber(property(source,'TransformMultipler'))
        if not finite(formMult)or formMult<=0 then formMult=tonumber(property(o.actor,'TransformMultipler'))end
        if not finite(formMult)or formMult<1 then formMult=1 end
        if t.formMultLogged~=formMult then t.formMultLogged=formMult;log('KAME_FORMDMG form multiplier '..tostring(formMult)..' Spirit='..tostring(stat))end
        t.damageStates=t.damageStates or {};local seen={}
        for _,target in ipairs(t.targets or {}) do
            if valid(target) and not same(target,o.actor) and not same(target,source) then
                local key=target:GetFullName();seen[key]=true
                local state=t.damageStates[key] or {elapsed=0};t.damageStates[key]=state
                local elapsed=state.elapsed+dt;local pulses=math.floor((elapsed+1e-9)/.5)
                state.elapsed=math.max(0,elapsed-pulses*.5)
                -- Claude 2026-10-18 (user): per Spirit 50 on an instant release up to 5000 at 100% charge (linear), per pulse
                local perSpirit=(50+4950*math.max(0,math.min(1,t.charge or ratio or 0)))*specials.damageScale(options.mode) -- Claude 2026-10-29: Final Flash x5
                local damage=stat*formMult*perSpirit*pulses*require("goku_power_fraction").fraction()/100
                do local okS,S=pcall(require,'goku_skill_damage');if okS and type(S)=='table'and S.scale then local okX,x=pcall(S.scale,damage);if okX and type(x)=='number'and x==x then damage=x end end end -- CLAUDE 2420 SKILL_DMG x0.1
                if pulses>0 and finite(damage) and damage>0 then
                    -- Copy before health/death callbacks can retire the target.
                    local positioned,position=pcall(function()
                        local p=target:K2_GetActorLocation()
                        -- Lift the number out of the beam toward the shooter so the
                        -- (very bright) Razul beam does not cover it.
                        local origin=valid(t.actor) and t.actor:K2_GetActorLocation() or o.actor:K2_GetActorLocation()
                        local dx,dy,dz=origin.X-p.X,origin.Y-p.Y,origin.Z-p.Z
                        local len=math.sqrt(dx*dx+dy*dy+dz*dz)
                        local push=math.max(150,350*(t.charge or ratio or 0))*1.1+60
                        if len>1 then push=math.min(push,len*.5);dx,dy,dz=dx/len*push,dy/len*push,dz/len*push else dx,dy,dz=0,0,0 end
                        return vec(p.X+dx,p.Y+dy,p.Z+dz+math.max(150,350*(t.charge or ratio or 0))*.5)
                    end)
                    -- A target's native health handler must not cancel the
                    -- entire beam or send held input back into charging.
                    local ok,applied,route,before,after=pcall(mana.damage,o,target,damage,specials.pierce and specials.pierce(options.mode)or nil) -- job 1401b SBC pierce
                    -- Claude 2026-10-22 (user): the beam pushes back what it hits, harder with more charge.
                    pcall(function()
                        if not valid(target) or target:IsActorBeingDestroyed() then return end
                        local p=target:K2_GetActorLocation()
                        local origin=o.actor:K2_GetActorLocation()
                        local dx,dy,dz=p.X-origin.X,p.Y-origin.Y,p.Z-origin.Z
                        local len=math.sqrt(dx*dx+dy*dy+dz*dz);if len<1 then return end
                        local c=math.max(0,math.min(1,t.charge or ratio or 0))
                        -- KAME_HOLD (user 01.11 14:02 'bir kac kere vurup gerisini kesiyor'): the old push (up to 12000 with a lift) threw the
                        -- target out of the beam after the first pulse, so the damage stopped. A light push along the beam keeps it inside.
                        local s=math.min(1800,(400+1000*c)*pulses)
                        target:LaunchCharacter(vec(dx/len*s,dy/len*s,dz/len*s),true,true)
                    end)
                    if not ok and not state.errorReported then
                        state.errorReported=true
                        log('Beam damage error ['..tostring(mana.damageStage)..']: '..key..'; '..tostring(applied))
                    end
                    if ok and not state.reported then
                        state.reported=true
                        log('Beam native damage: '..key..'; Spirit='..tostring(stat)..' amount='..tostring(damage)..' applied='..tostring(applied)..' route='..tostring(route)..' health='..tostring(before)..' -> '..tostring(after))
                    end
                    if ok and finite(applied) and applied>0 and positioned then
                        local shown,why=pcall(mana.showDamage,o,damage,position) -- Claude 2026-10-22 (user): show the full hit, not the HP it removed
                        if shown then t.popups=(t.popups or 0)+1;if t.popups==1 then log('Beam damage popup shown: '..key) end end
                        if not shown and not state.popupErrorReported then
                            state.popupErrorReported=true
                            log('Beam damage popup error ['..tostring(mana.popupStage)..']: '..key..'; '..tostring(why))
                        end
                    end
                end
            end
        end
        for key in pairs(t.damageStates)do if not seen[key] then t.damageStates[key]=nil end end
    end
    local nativeGuard
    function b.guardNative(o,selected)
        if selected then
            if M.guardOwner and M.guardOwner~=b then M.guardOwner.releaseNativeGuard()end
            M.guardOwner=b
        elseif M.guardOwner~=b then return else M.guardOwner=nil end
        local actor=o and b.nativeActor(o)
        if nativeGuard and (not selected or not same(actor,nativeGuard.actor)) then
            if valid(nativeGuard.actor) and property(nativeGuard.actor,'CanKiBlast')==false then
                nativeGuard.actor:SetPropertyValue('CanKiBlast',nativeGuard.previous)
            end
            if valid(nativeGuard.actor) then
                for key,value in pairs(nativeGuard.flags or {}) do
                    local imposed=key=='NoneKi'
                    if property(nativeGuard.actor,key)==imposed then nativeGuard.actor:SetPropertyValue(key,value) end
                end
            end
            -- job 1933 KAME_POSTURE: the native dispatch string goes back to the native skill only if it still holds the id written below
            if nativeGuard.kiSel~=nil and valid(nativeGuard.actor) and text(property(nativeGuard.actor,'Current_Ki_Selection'))==nativeGuard.kiSelMine then
                if pcall(function()nativeGuard.actor:SetPropertyValue('Current_Ki_Selection',nativeGuard.kiSel)end) then log('KAME_POSTURE native Current_Ki_Selection back to '..tostring(nativeGuard.kiSel)) end
            end
            for _,item in ipairs(nativeGuard.hidden or {}) do
                pcall(function()
                    if not valid(item.component) then return end
                    if item.kind=='fx' then item.component:SetVisibility(true,false)
                    else item.component:SetVolumeMultiplier(1) end
                end)
            end
            nativeGuard=nil
        end
        if not selected or not valid(actor) then return end
        local age=0;pcall(function()age=actor:GetGameTimeSinceCreation()end)
        if age<6 then return end
        local prior=property(actor,'CanKiBlast')
        if not nativeGuard and type(prior)=='boolean' then nativeGuard={actor=actor,previous=prior,flags={}} end
        if nativeGuard then
            actor:SetPropertyValue('CanKiBlast',false)
            -- KiType kept native dispatch flags from the prior skill. Override
            -- only verified booleans while custom selection owns this slot.
            -- job 1933 KAME_POSTURE: BP_Player's right mouse button (SelectEnergyAttack / ReleaseEnergyAttack) switches on
            --  Current_Ki_Selection, which the game copies from KiSelection_S<n> only on a slot key. With our id written into the slot it
            --  still named the native skill under it (kame_slot.txt: blackhole) -> StartBlackHole + LookAimingAlpha(1.0) on every charge.
            --  Same value the game would copy on the slot key: the slot's custom id (native value kept for the release above).
            if AB.on('posture') and property(actor,'Current_Ki_Selection')~=nil then
                local slot=property(actor,'ActiveSlot')
                local mine=(slot==1 or slot==2 or slot==3) and b.readSlot(o,slot) or nil
                local cur=text(property(actor,'Current_Ki_Selection'))
                if type(mine)=='string' and mine~='' and mine~='None' and type(cur)=='string' and cur~=mine then
                    if nativeGuard.kiSel==nil then nativeGuard.kiSel=cur end
                    nativeGuard.kiSelMine=mine
                    if pcall(function()actor:SetPropertyValue('Current_Ki_Selection',mine)end) then log('KAME_POSTURE native Current_Ki_Selection '..cur..' -> '..mine..' (slot '..tostring(slot)..'; the native '..cur..' branch no longer runs on the right mouse button)') end
                end
            end
            for _,key in ipairs({'DefaultKi?','IceKi?','LaserKi?','MachineKi?','Beam_Ki','NoneKi'}) do
                local value=property(actor,key)
                if type(value)=='boolean' then
                    if nativeGuard.flags[key]==nil then nativeGuard.flags[key]=value end
                    actor:SetPropertyValue(key,key=='NoneKi')
                end
            end
        end
        -- These are the native hand charge emitters/audio, not form auras.
        -- Custom Kame charge uses separate owned actors and audio components.
        -- Crash fix (2026-10-17, repeated EXCEPTION write 0x88 inside nested
        -- Blueprint events): Deactivate()/Stop() broadcast OnSystemFinished /
        -- OnAudioFinished into the character Blueprint, which crashed when it
        -- ran during startup or a pawn change. Now the native emitters are only
        -- hidden and the native sounds muted (no delegate fires), and nothing is
        -- touched during the first seconds of a pawn's life.
        if not nativeGuard then return end
        nativeGuard.hidden=nativeGuard.hidden or {};nativeGuard.hiddenKeys=nativeGuard.hiddenKeys or {}
        for _,key in ipairs({'BeamCharge','Ki_Hands_R_NS','Ki_Hands_L_NS','Ki_Hands_l','Ki_Hands_R'}) do
            local fx=property(actor,key)
            if valid(fx) and fx:IsVisible() then
                fx:SetVisibility(false,false)
                if not nativeGuard.hiddenKeys[key] then nativeGuard.hiddenKeys[key]=true;nativeGuard.hidden[#nativeGuard.hidden+1]={component=fx,kind='fx'} end
            end
        end
        for _,key in ipairs({'BlastChargeAudio','KiChargeMain_Audio','KiCharge_Audio'}) do
            local sound=property(actor,key)
            if valid(sound) and (nativeGuard.mutedKeys==nil or not nativeGuard.mutedKeys[key]) then
                nativeGuard.mutedKeys=nativeGuard.mutedKeys or {}
                nativeGuard.mutedKeys[key]=true
                pcall(function()sound:SetVolumeMultiplier(0)end)
                nativeGuard.hidden[#nativeGuard.hidden+1]={component=sound,kind='audio'}
            end
        end
    end
    function b.releaseNativeGuard()b.guardNative(nil,false)end
    function b.nativeActor(o)
        local original=property(o.actor,'PlayerReference');return valid(original) and original or o.actor
    end
    function b.selected(o,id)
        local actor=b.nativeActor(o);local slot=property(actor,'ActiveSlot')
        return (slot==1 or slot==2 or slot==3) and b.readSlot(o,slot)==id
    end
    function b.readSlot(o,slot) return text(property(b.nativeActor(o),'KiSelection_S'..slot)) end
    function b.input(o)
        local down=o.pc:IsInputKeyDown(attackKey)==true
        if not down then blockedUntilRelease=false end
        return down and not blockedUntilRelease
    end
    function b.aiming(o)
        return o.pc:IsInputKeyDown(aimKey)==true or property(b.nativeActor(o),'ALS_Aiming')==true
    end
    function b.chargeInput(o)
        return o.pc:IsInputKeyDown(aimKey)==true
    end
    function b.resetInput() blockedUntilRelease=true end
    -- While the ZAMAN option slows the world, Kamehameha timing follows real
    -- time (the player keeps normal speed through CustomTimeDilation).
    local tempoOption=require('goku_tempo')
    -- Claude 2026-11-19 job 1577 ENGINE_TRAVEL (scan 19.11f): the cached owner {pc, pawn, mesh} (b.owner), the native-guard actor
    --  (guardNative, kept while the beam skill is selected), the camera-shake actor and the ki ledger owner belonged to the old world.
    --  kamehameha_runtime replaces its controller on a map change, but the first tick in the new world called same(cached.actor, ...)
    --  = valid() on the old pawn (stale-handle crash pattern; every Kamehameha / Galick / Mouth / SBC runtime, every map change).
    --  Lua only: the references are dropped (the old world takes its actors with it); the new pawn is found as on a pawn change.
    do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and T.listen then T.listen(function()
        cached=nil;nativeGuard=nil;camShaker=nil;kiLedger={owner=nil,debt=0};blockedUntilRelease=true;lastPlay=nil -- job 1790: lastPlay too
    end)end end
    function b.time(o)
        -- One continuous clock: switching game/real time when a target dies
        -- changed the origin mid-shot and could stall recovery or cancel it.
        return gameplay:GetRealTimeSeconds(o.actor)
    end
    return b
end
return M
