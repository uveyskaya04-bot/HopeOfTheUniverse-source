-- Coordinates held input, verified clips, beam lifetime and damage timing.
-- Backend owns engine calls; never applies damage before the firing clip.
local lifecycle=require('kamehameha')
local timeline=require('kamehameha_timeline')
local M={}
function M.new(backend,config)
    config=config or {}
    for _,name in ipairs({'current','available','rig','play','stop','startBeam','updateBeam','stopBeam','damage'}) do
        assert(type(backend[name])=='function',name)
    end
    local beam,beamOwner,ratio,accumulator=nil,nil,0,0
    local orb,orbOwner
    local chargeAge,frameDelta=0,0
    local function clearOrb()
        local token,owner=orb,orbOwner;orb,orbOwner=nil,nil
        if token then pcall(backend.stopCharge,owner,token) end
    end
    local sequence=timeline.new({isCurrent=backend.current,play=backend.play,stop=backend.stop,resolveClip=backend.resolveClip},config)
    local function clearBeam(reason)
        local token,owner=beam,beamOwner;beam,beamOwner=nil,nil;accumulator=0
        -- The beam is our standalone actor, so retire it even after handoff.
        -- Montage cleanup still avoids touching an inactive pawn.
        if token then pcall(backend.stopBeam,owner,token,reason) end
    end
    local life=lifecycle.new({
        canStart=function(owner) return backend.current(owner) and backend.available(owner) end,
        startCharge=function(owner)
            chargeAge=0
            if sequence:start(owner,backend.rig(owner))==false then return false end
            if backend.startCharge and not config.chargePoseDelay then
                orb=backend.startCharge(owner);orbOwner=owner
                if not orb then return false end
            end
            if backend.audioPhase then backend.audioPhase(owner,'charge') end
            return true
        end,
        updateCharge=function(owner,value)
            ratio=value
            chargeAge=chargeAge+frameDelta
            if not orb and backend.startCharge and chargeAge>=(config.chargePoseDelay or 0) then
                orb=backend.startCharge(owner);orbOwner=owner
                if not orb then return false end
            end
            if orb then return backend.updateCharge(owner,orb,value) end
        end,
        fire=function(owner,value) clearOrb();ratio=value;local ok=sequence:release();if ok and backend.audioPhase then backend.audioPhase(owner,'fire') end;return ok end,
        cleanup=function() clearOrb();clearBeam();sequence:cancel();if backend.audioReset then backend.audioReset() end end,
    },config)
    local wasHeld=false
    local controller={life=life,sequence=sequence}
    function controller:tick(dt,owner,held,selected,fireHeld)
        frameDelta=dt
        if backend.audioTick then backend.audioTick(dt) end
        if sequence.token and backend.interrupted and backend.interrupted(sequence.owner,sequence.token) then
            life:cancel('animation-interrupted');wasHeld=held==true;return
        end
        if not selected or not owner then
            life:cancel('not-selected');wasHeld=held==true;return
        end
        if held and not wasHeld then life:press(owner) end
        wasHeld=held==true
        if config.continuousFire then
            if not held and life.state=='charging' then life:cancel('aim-released');return end
            life:tick(dt,owner,true)
            if life.state=='charging' and held and fireHeld then life:release() end
            if life.state=='firing' and (not held or not fireHeld) then
                if sequence:endFire() and backend.audioPhase then backend.audioPhase(owner,'end') end;clearBeam('input-released')
            end
        else
            life:tick(dt,owner,held)
        end
        if life.state~='charging' and life.state~='firing' then return end
        local completed=sequence:tick(dt,owner)
        if sequence.phase=='idle' and not completed then life:cancel('animation-failed');return end
        if completed then life:finished();return end
        local early=backend.earlyBeam and backend.earlyBeam(sequence.phase,sequence.elapsed)
        if sequence.phase=='fireLoop'or early then
            if not beam then
                beam=backend.startBeam(owner,ratio)
                if not beam then life:cancel('beam-failed');return end
                beamOwner=owner
            end
        end
        if beam then
            if backend.updateBeam(owner,beam,ratio,dt)==false then life:cancel('beam-update-failed');return end
            -- Integrate damage over game time, independent of frame frequency.
            -- Only the part of this frame spent in fireLoop counts.
            local fireTime=sequence.fireElapsed
            local amount=early and dt or math.max(0,fireTime-accumulator)
            accumulator=fireTime
            if amount>0 then
                if backend.spendKi and backend.spendKi(owner,beam,amount)==false then life:cancel('ki-depleted');return end
                backend.damage(owner,beam,ratio,amount)
            end
            if sequence.phase~='fireLoop'and not early then clearBeam() end
        end
    end
    function controller:cancel(reason) life:cancel(reason);wasHeld=false end
    return controller
end
return M
