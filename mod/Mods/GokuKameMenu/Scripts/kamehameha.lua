-- Engine-independent lifecycle. The adapter owns animation, FX, damage and UI.
-- No native skill index or game input is overwritten by this module.
local M = {}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
function M.new(adapter, config)
    config=config or {}
    local full=config.fullChargeSeconds or 4
    local minimum=config.minimumChargeSeconds or 0.15
    local cooldown=config.cooldownSeconds or 2
    assert(finite(full) and full>0 and finite(minimum) and minimum>=0 and minimum<=full)
    assert(finite(cooldown) and cooldown>=0)
    for _,name in ipairs({'canStart','startCharge','updateCharge','fire','cleanup'}) do
        assert(type(adapter[name])=='function', 'Missing Kamehameha adapter: '..name)
    end
    local s={state='idle',elapsed=0,ratio=0,owner=nil,remaining=0,reason=nil}
    local function clean(reason)
        local owner=s.owner
        s.owner=nil; s.reason=reason; s.elapsed=0; s.ratio=0
        if owner then pcall(adapter.cleanup,owner,reason) end
    end
    function s:cancel(reason)
        if self.state=='idle' then return false end
        clean(reason or 'cancelled');self.state='idle';self.remaining=0
        return true
    end
    function s:press(owner)
        if self.state~='idle' or owner==nil then return false,'busy' end
        local ok,allowed=pcall(adapter.canStart,owner)
        if not ok or not allowed then return false,'unavailable' end
        self.owner=owner;self.state='charging';self.elapsed=0;self.ratio=0
        local started,result=pcall(adapter.startCharge,owner)
        if not started or result==false then self:cancel('charge-failed');return false,'charge-failed' end
        return true
    end
    function s:release()
        if self.state~='charging' then return false end
        -- A release can arrive between ticks, after death or pawn handoff.
        local ok,allowed=pcall(adapter.canStart,self.owner)
        if not ok or not allowed then self:cancel('interrupted');return false end
        if self.elapsed<minimum then self:cancel('tap');return false end
        -- Mark firing BEFORE adapter callback: repeated releases cannot double-fire.
        self.state='firing'
        local fired,result=pcall(adapter.fire,self.owner,self.ratio)
        if not fired or result==false then self:cancel('fire-failed');return false end
        return true
    end
    function s:finished()
        if self.state~='firing' then return false end
        clean('completed');self.state='cooldown';self.remaining=cooldown
        return true
    end
    function s:tick(dt,owner,held)
        assert(finite(dt) and dt>=0,'Invalid elapsed time')
        if self.state=='cooldown' then
            self.remaining=math.max(0,self.remaining-dt)
            if self.remaining==0 then self.state='idle' end
            return
        end
        if self.owner and owner~=self.owner then self:cancel('owner-changed');return end
        if self.state~='charging' and self.state~='firing' then return end
        local ok,allowed=pcall(adapter.canStart,self.owner)
        if not ok or not allowed then self:cancel('interrupted');return end
        if self.state=='charging' then
            -- Claude 2026-10-23: charge speed multiplier from the ENERGY menu (goku_kame_speed, 1-2x)
            local speed=1;pcall(function()speed=require('goku_kame_speed').factor()end);if not finite(speed) or speed<1 then speed=1 elseif speed>2 then speed=2 end;do local hx=1;pcall(function()hx=_G.GokuHeroKameCharge and _G.GokuHeroKameCharge()or 1 end);if finite(hx)and hx>0 then speed=speed*hx end end -- job 1398 KAMEHAMEHA USTASI / BIG BANG
            self.elapsed=math.min(full,self.elapsed+dt*speed);self.ratio=self.elapsed/full
            _G.GokuKameRatio=self.ratio -- job 1398 hero passives: full charge
            local updated,result=pcall(adapter.updateCharge,self.owner,self.ratio)
            if not updated or result==false then self:cancel('update-failed');return end
            -- Full charge stays held; only releasing input fires the beam.
            if held==false then self:release() end
        end
    end
    return s
end
return M
