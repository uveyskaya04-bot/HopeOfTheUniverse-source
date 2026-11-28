-- Camera feel while the Kamehameha/Razul beam fires:
--   * firing pulls the camera back by an amount proportional to the charge
--     taken (100% charge = ARM_MAX), then it returns smoothly afterwards;
--   * Mana Wave style shake: the native beam (ProjectileBeamBlast) calls
--     ALS_Base_Character.CameraShake(0.05) on the shooter while it hits; the
--     same call is repeated here while firing.
-- Spring arm (TargetArmLength) is used when the pawn has one; otherwise the
-- camera field of view is widened instead. All writes are restored.
local M={}
local function valid(o) return o and o:IsValid() end
local function property(o,key) local ok,v=pcall(function() return o:GetPropertyValue(key) end);if ok then return v end end
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end

M.ARM_SPEED=240      -- units per second pulled back while firing
M.ARM_MAX=975        -- maximum extra distance
M.FOV_SPEED=7.5        -- degrees per second (fallback when there is no spring arm)
M.FOV_MAX=33
M.RETURN_SPEED=4     -- return takes about 1/4 of the pull time
M.SHAKE_INTERVAL=.12
M.SHAKE_SCALE=.05    -- the Mana Wave value
M.SIDE_MAX=110       -- over-the-shoulder shift to the right while firing
M.SIDE_SPEED=300

function M.new(log)
    local c={}
    local state -- {actor,arm,camera,baseArm,baseFov,extra,firing}
    local springClass=StaticFindObject('/Script/Engine.SpringArmComponent')
    local shakeAge=0
    local reported={}
    local function once(key,msg) if not reported[key] then reported[key]=true;log(msg) end end
    local function findArm(actor)
        local arm
        for _,key in ipairs({'CameraBoom','SpringArm','Camera Boom'}) do
            local v=property(actor,key);if valid(v) then arm=v;break end
        end
        if not arm and valid(springClass) then pcall(function()arm=actor:GetComponentByClass(springClass)end) end
        return valid(arm) and arm or nil
    end
    local function apply()
        if not state then return end
        if valid(state.arm) and finite(state.baseArm) then
            state.arm:SetPropertyValue('TargetArmLength',state.baseArm+state.extra)
            if state.baseOffset then
                local b=state.baseOffset
                state.arm:SetPropertyValue('SocketOffset',{X=b.X,Y=b.Y+state.side,Z=b.Z})
            end
        elseif valid(state.camera) and finite(state.baseFov) then
            pcall(function()state.camera:SetFieldOfView(state.baseFov+state.extra)end)
        end
    end
    local function restoreNow()
        if not state then return end
        state.extra=0;state.side=0;pcall(apply);state=nil
    end
    function c.begin(o,ratio)
        local charge=math.max(0,math.min(1,tonumber(ratio) or 1))
        if state and state.actor and valid(state.actor) and state.actor:GetFullName()==o.actor:GetFullName() then
            state.firing=true;state.charge=charge;return
        end
        restoreNow()
        local arm=findArm(o.actor)
        local camera=property(o.actor,'FollowCamera')
        state={actor=o.actor,arm=arm,camera=valid(camera) and camera or nil,extra=0,side=0,firing=true,charge=charge}
        if arm then
            state.baseArm=property(arm,'TargetArmLength')
            local off=property(arm,'SocketOffset')
            if off and finite(off.X) and finite(off.Y) and finite(off.Z) then state.baseOffset={X=off.X,Y=off.Y,Z=off.Z} end
            once('arm','KAME_CAMERA spring arm '..tostring(state.baseArm))
        elseif state.camera then
            local ok,fov=pcall(function()return state.camera:GetPropertyValue('FieldOfView')end)
            state.baseFov=ok and fov or nil
            once('fov','KAME_CAMERA no spring arm; FOV '..tostring(state.baseFov))
        else
            once('none','KAME_CAMERA no spring arm or FollowCamera; zoom disabled')
        end
        shakeAge=M.SHAKE_INTERVAL
    end
    function c.finish() if state then state.firing=false end end
    function c.cancel() restoreNow() end
    -- Claude 2026-11-19 job 1578 BEAM_FX_TRAVEL (scan 19.11f): the zoom state (player actor, spring arm, camera) of a beam is
    --  dropped on a map change (Lua only; restoreNow would write to the old world's arm). c.tick no longer calls valid() on the old actor.
    do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and T.listen then T.listen(function()state=nil end)end end
    -- Called every engine tick (16 ms).
    function c.tick(dt,shaker)
        if not state then return end
        if not valid(state.actor) then state=nil;return end
        local useArm=valid(state.arm) and finite(state.baseArm)
        local speed=useArm and M.ARM_SPEED or M.FOV_SPEED
        local max=useArm and M.ARM_MAX or M.FOV_MAX
        if state.firing then
            local target=max*(state.charge or 1)
            if state.extra<target then state.extra=math.min(target,state.extra+speed*dt)
            else state.extra=math.max(target,state.extra-speed*M.RETURN_SPEED*dt) end
            state.side=math.min(M.SIDE_MAX,state.side+M.SIDE_SPEED*dt)
            shakeAge=shakeAge+dt
            if shaker and shakeAge>=M.SHAKE_INTERVAL then
                shakeAge=0
                local ok,why=pcall(function()shaker:CameraShake(M.SHAKE_SCALE)end)
                if not ok then once('shake','KAME_CAMERA shake unavailable: '..tostring(why)) end
            end
        else
            state.extra=math.max(0,state.extra-speed*M.RETURN_SPEED*dt)
            state.side=math.max(0,state.side-M.SIDE_SPEED*dt)
        end
        pcall(apply)
        if not state.firing and state.extra<=0 and state.side<=0 then state=nil end
    end
    return c
end
return M
