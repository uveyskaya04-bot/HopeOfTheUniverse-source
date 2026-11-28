-- Player Blueprint Delay continuations follow real elapsed time, while the
-- world's latent manager remains slowed. Never intercept AI/widget delays.
local M={pending={},count=0,started=0,resumed=0}
local Travel=require('goku_travel_guard')
local Owned=require('goku_owned_skill_time')
local function valid(o)return o and o:IsValid()end
local function get(p)local ok,v=pcall(function()return p:get()end);return ok and v or p end
local function addr(o)return valid(o) and o:GetAddress() or 0 end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local allowed={ExecuteUbergraph_ALS_BaseCharacter=true,ExecuteUbergraph_BP_Player=true,ExecuteUbergraph_MannequinCharacter=true}
function M.new(helpers,log)
    local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local elapsed,lastClock=0,nil
    local clockPaused=false -- CLAUDE 1721 KAME_TICK: the pause answer of the last clock() call (t.tick asked IsGamePaused twice per tick)
    local function clock(pc)
        local now=gameplay:GetRealTimeSeconds(pc)
        clockPaused=gameplay:IsGamePaused(pc)==true
        if lastClock and not clockPaused then elapsed=elapsed+math.max(0,now-lastClock)end
        lastClock=now
        return elapsed
    end
    local function actors()
        local pc=helpers.GetPlayerController();if not valid(pc)then return end
        local pawn=pc:K2_GetPawn();if not valid(pawn)then return end
        local ground=prop(pawn,'PlayerReference');if not valid(ground)then ground=pawn end
        return pc,pawn,ground
    end
    local function intercept(retrigger,_,context,duration,latent)
        local pc,pawn,ground=actors();if not pc then return end
        local targetInfo=get(latent)
        local target=targetInfo.CallbackTarget
        local targetAddress=addr(target)
        local kind=targetAddress==addr(ground) and 'ground' or (targetAddress==addr(pawn) and 'pawn')
        if not kind and Owned.isOwned(target)then kind='projectile'end
        if not kind then return end
        local fn=targetInfo.ExecutionFunction:ToString()
        if not allowed[fn] and not (kind=='projectile' and fn:match('^ExecuteUbergraph_'))then return end
        local seconds=get(duration);local link=targetInfo.Linkage;local uuid=targetInfo.UUID
        if type(seconds)~='number' or seconds~=seconds or seconds==math.huge or type(link)~='number' or link<0 then return end
        local key=tostring(targetAddress)..':'..tostring(uuid)
        if M.pending[key]==nil and M.count>=256 then return end
        -- Let the native zero-duration action retire normally, with no resume
        -- link. INDEX_NONE is the engine's explicit 'no continuation' value.
        latent:set({Linkage=-1,UUID=uuid,ExecutionFunction=FName(fn),CallbackTarget=target})
        duration:set(0)
        if M.pending[key]==nil or retrigger then
            if not M.pending[key]then M.count=M.count+1 end
            M.pending[key]={kind=kind,address=targetAddress,fn=fn,link=link,deadline=clock(pc)+math.max(0,seconds)}
            M.started=M.started+1
        end
    end
    for _,which in ipairs({'Delay','RetriggerableDelay'})do
        local ok,why=pcall(RegisterHook,'/Script/Engine.KismetSystemLibrary:'..which,function(...)
            if Travel.blocked()then return end
            local good,err=pcall(intercept,which=='RetriggerableDelay',...)
            if not good and M.lastError~=tostring(err)then M.lastError=tostring(err);log('Player delay: '..tostring(err))end
        end)
        log('Player real-time '..which..' hook ready='..tostring(ok))
        if not ok then log(tostring(why))end
    end
    local t={}
    function t.tick()
        if M.count==0 then return end
        local pc,pawn,ground=actors();if not pc then M.pending={};M.count=0;return end
        local now=clock(pc)
        if clockPaused then return end -- CLAUDE 1721: was a second gameplay:IsGamePaused(pc) in the same tick
        local due={}
        local aPawn,aGround -- CLAUDE 1721: the pawn / ground address once per tick (was IsValid + GetAddress per pending entry)
        for key,e in pairs(M.pending)do
            local target,a
            if e.kind=='projectile' then target=Owned.resolve(e.address);a=addr(target)
            elseif e.kind=='pawn' then target=pawn;if aPawn==nil then aPawn=addr(pawn)end;a=aPawn
            else target=ground;if aGround==nil then aGround=addr(ground)end;a=aGround end
            if a~=e.address then M.pending[key]=nil;M.count=M.count-1
            elseif now>=e.deadline then
                -- Remove before invoking: the resumed graph can schedule the
                -- same UUID again. No catch-up loop or inline zero-delay spin.
                M.pending[key]=nil;M.count=M.count-1;due[#due+1]={target=target,entry=e}
            end
        end
        for _,d in ipairs(due)do
            local e=d.entry
            local ok,why=pcall(function()d.target[e.fn](d.target,e.link)end)
            if ok then M.resumed=M.resumed+1
            else log('Player continuation failed: '..e.fn..' '..tostring(why))end
        end
    end
    Travel.listen(function()M.pending={};M.count=0;lastClock=nil;elapsed=0 end)
    return t
end
return M
