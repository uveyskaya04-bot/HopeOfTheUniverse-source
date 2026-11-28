-- Native named player/owned-projectile timers retain real engine handles and
-- cancellation/pause state; only their callback clock is moved to player time.
local M={entries={},count=0,started=0,fired=0}
local Travel=require('goku_travel_guard')
local Owned=require('goku_owned_skill_time')
local function valid(o)return o and o:IsValid()end
local function get(p)local ok,v=pcall(function()return p:get()end);return ok and v or p end
local function addr(o)return valid(o) and o:GetAddress() or 0 end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function positive(v)return type(v)=='number' and v>0 and v<math.huge end
local function text(v)
    if type(v)=='string'then return v end
    local ok,s=pcall(function()return v:ToString()end)
    if ok and type(s)=='string'then return s end
end
function M.new(helpers,log)
    local system=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')
    local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local function actors()
        local pc=helpers.GetPlayerController();if not valid(pc)then return end
        local pawn=pc:K2_GetPawn()
        if not valid(pawn)then return pc,nil,nil end
        local ground=prop(pawn,'PlayerReference');if not valid(ground)then ground=pawn end
        return pc,pawn,ground
    end
    local function role(o,pawn,ground)
        local a=addr(o)
        if a==addr(ground)then return 'ground' end
        if a==addr(pawn)then return 'pawn' end
        if Owned.isOwned(o)then return 'projectile' end
        -- BeginPlay timers can be created just before controller possession.
        -- These are the game's player-only classes, not general ALS enemies.
        if valid(o)then
            local ok,cls=pcall(function()return o:GetClass():GetFName():ToString()end)
            if ok and (cls=='MannequinCharacter_C' or cls=='BP_Player_C')then return 'pending' end
        end
    end
    local function resolve(e,pawn,ground)
        if e.kind=='projectile'then return Owned.resolve(e.address)end
        if e.kind=='pending'then
            local o=e.object
            if valid(o) and not o:IsActorBeingDestroyed()then
                if addr(o)==addr(pawn) or addr(o)==addr(ground)then return o end
                local pc=helpers.GetPlayerController()
                if valid(pc) and gameplay:GetRealTimeSeconds(pc)-e.created<6 then return o end
            end
            return nil
        end
        local o=e.kind=='ground' and ground or pawn
        return addr(o)==e.address and o or nil
    end
    local function key(o,fn)return tostring(addr(o))..':'..fn end
    local function intercept(_,object,fnParam,timeParam,loopParam,delayParam,varianceParam)
        local pc,pawn,ground=actors();if not pc then return end
        local o=get(object);local kind=role(o,pawn,ground);if not kind then return end
        local fn=text(get(fnParam));local period=get(timeParam)
        if type(fn)~='string' or fn=='' or type(period)~='number' or period~=period then return end
        local k=key(o,fn)
        if period<=0 then if M.entries[k]then M.entries[k]=nil;M.count=M.count-1 end;return end
        if not positive(period) or (not M.entries[k] and M.count>=128)then return end
        local delay=delayParam and get(delayParam)or 0
        local variance=varianceParam and get(varianceParam)or 0
        local first=math.max(0,period+delay+(variance~=0 and (2*math.random()-1)*variance or 0))
        -- A long-lived native timer supplies a real cancellable handle. It
        -- cannot catch up thousands of tiny cycles when global time returns1.
        timeParam:set(1000000000)
        if delayParam then delayParam:set(0)end
        if varianceParam then varianceParam:set(0)end
        if not M.entries[k]then M.count=M.count+1 end
        M.entries[k]={kind=kind,address=addr(o),fn=fn,period=period,remaining=first,loop=get(loopParam)==true,last=gameplay:GetRealTimeSeconds(pc),object=kind=='pending' and o or nil,created=gameplay:GetRealTimeSeconds(pc)}
        M.started=M.started+1
    end
    local ok,why=pcall(RegisterHook,'/Script/Engine.KismetSystemLibrary:K2_SetTimer',function(...)
        if Travel.blocked()then return end
        local good,err=pcall(intercept,...)
        if not good and M.lastError~=tostring(err)then M.lastError=tostring(err);log('Player timer: '..tostring(err))end
    end)
    log('Player named timer hook ready='..tostring(ok));if not ok then log(tostring(why))end
    for _,q in ipairs({'K2_GetTimerRemainingTime','K2_GetTimerElapsedTime'})do
        local success,err=pcall(RegisterHook,'/Script/Engine.KismetSystemLibrary:'..q,function()end,function(_,result,o,fn)
            local object=get(o);local fnText=text(get(fn));if not valid(object)or not fnText then return end
            local e=M.entries[key(object,fnText)]
            if e then result:set(q=='K2_GetTimerRemainingTime' and e.remaining or math.max(0,e.period-e.remaining))end
        end)
        if not success then log('Player timer query hook '..q..' '..tostring(err))end
    end
    local t={}
    function t.tick()
        if M.count==0 then return end -- CLAUDE 1721 KAME_TICK: no timer to drive -> no engine call (the reads below changed nothing then)
        local pc,pawn,ground=actors();if not pc then M.entries={};M.count=0;return end
        local now=gameplay:GetRealTimeSeconds(pc);local paused=gameplay:IsGamePaused(pc)
        local due={}
        for k,e in pairs(M.entries)do
            local o=resolve(e,pawn,ground)
            if not valid(o) or not system:K2_TimerExists(o,e.fn)then M.entries[k]=nil;M.count=M.count-1
            else
                local dt=math.max(0,now-e.last);e.last=now
                if not paused and not system:K2_IsTimerPaused(o,e.fn)then
                    e.remaining=e.remaining-dt
                    if e.remaining<=0 then due[#due+1]={key=k,entry=e,object=o}end
                end
            end
        end
        for _,d in ipairs(due)do
            local e=d.entry
            if M.entries[d.key]==e then
                if e.loop then e.remaining=e.period
                else M.entries[d.key]=nil;M.count=M.count-1;system:K2_ClearTimer(d.object,e.fn)end
                local good,err=pcall(function()d.object[e.fn](d.object)end)
                if good then M.fired=M.fired+1 else log('Player timer callback '..e.fn..' '..tostring(err))end
            end
        end
    end
    Travel.listen(function()M.entries={};M.count=0 end)
    return t
end
return M
