-- Verified clip sequencing; the engine adapter supplies owned montage playback.
-- Advance with game time, not wall time. Nothing is registered or installed here.
local M = {}
local prefix='A_0000_40_S_BST_a001_ry1_'
local stages={
    intro={clip=prefix..'1IN1',seconds=0.5,next='charge'},
    charge={clip=prefix..'2CG1',seconds=1,next='hold'},
    hold={clip='Goku_Kame_ChargeHold',seconds=1,loop=true},
    fire={clip=prefix..'3HT1',seconds=43/60,next='fireLoop'},
    fireLoop={clip=prefix..'4LP1',seconds=40/60,loop=true},
    ending={clip=prefix..'6OT2',seconds=3.5},
}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
function M.new(adapter,config)
    config=config or {}
    local beamSeconds=config.beamSeconds or 1.5
    assert(finite(beamSeconds) and beamSeconds>=0)
    for _,name in ipairs({'play','stop','isCurrent'}) do assert(type(adapter[name])=='function',name) end
    local s={phase='idle',elapsed=0,owner=nil,rig=nil,token=nil,fireElapsed=0}
    local function stopToken()
        local token=s.token;s.token=nil
        -- Stop the owned montage only while this pawn is still controlled.
        if token and s.owner then
            pcall(adapter.stop,s.owner,token)
        end
    end
    function s:cancel(reason)
        stopToken();self.owner=nil;self.rig=nil;self.phase='idle'
        self.elapsed=0;self.fireElapsed=0;self.reason=reason or 'cancelled'
    end
    local function enter(phase,elapsed)
        local valid,current=pcall(adapter.isCurrent,s.owner)
        if not valid or not current then s:cancel('owner-changed');return false end
        stopToken();s.phase=phase;s.elapsed=elapsed or 0
        local clip=stages[phase]
        if adapter.resolveClip then local override=adapter.resolveClip(s.owner,s.rig,phase);if override then local merged={};for k,v in pairs(clip)do merged[k]=v end;for k,v in pairs(override)do merged[k]=v end;clip=merged end end
        s.stage=clip
        local path=clip.path or('/Game/GokuForms/Animations/Kamehameha/'..s.rig..'/'..clip.clip)
        local ok,token=pcall(adapter.play,s.owner,path,clip.loop==true)
        if not ok or token==nil or token==false then s:cancel('play-failed');return false end
        s.token=token;return true
    end
    function s:start(owner,rig)
        if self.phase~='idle' or owner==nil or (rig~='ALS' and rig~='Flight') then return false end
        local ok,current=pcall(adapter.isCurrent,owner)
        if not ok or not current then return false end
        self.owner=owner;self.rig=rig;self.fireElapsed=0;self.reason=nil
        return enter(config.stableChargePose and 'hold' or 'intro')
    end
    function s:release()
        if self.phase~='intro' and self.phase~='charge' and self.phase~='hold' then return false end
        self.fireElapsed=0
        local original=not(adapter.resolveClip and adapter.resolveClip(self.owner,self.rig,'fire'))
        return enter(config.instantFire and original and 'fireLoop' or 'fire')
    end
    function s:endFire()
        if self.phase~='fire' and self.phase~='fireLoop' then return false end
        return enter('ending')
    end
    function s:tick(dt,owner)
        assert(finite(dt) and dt>=0,'Invalid game time delta')
        if self.phase=='idle' then return false end
        local ok,current=pcall(adapter.isCurrent,self.owner)
        if owner~=self.owner or not ok or not current then self:cancel('owner-changed');return false end
        -- Preserve boundaries on long frames; no sequence is driven by os.time().
        local remaining=dt
        while self.phase~='idle' do
            local phase=self.phase
            if phase=='hold' then self.elapsed=(self.elapsed+remaining)%(self.stage or stages.hold).seconds;return false end
            if phase=='fireLoop' then
                if config.continuousFire then
                    self.fireElapsed=self.fireElapsed+remaining
                    self.elapsed=self.elapsed+remaining
                    return false
                end
                local step=math.min(remaining,math.max(0,beamSeconds-self.fireElapsed))
                self.fireElapsed=self.fireElapsed+step;self.elapsed=self.elapsed+step;remaining=remaining-step
                if self.fireElapsed<beamSeconds then return false end
                if not enter('ending') then return false end
            else
                local clip=self.stage or stages[phase]
                local step=math.min(remaining,math.max(0,clip.seconds-self.elapsed))
                self.elapsed=self.elapsed+step;remaining=remaining-step
                if self.elapsed<clip.seconds then return false end
                if phase=='ending' then
                    self:cancel('completed');return true
                end
                if not enter(clip.next) then return false end
            end
            if remaining==0 then return false end
        end
        return false
    end
    return s
end
return M
