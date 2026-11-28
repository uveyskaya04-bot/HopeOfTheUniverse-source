-- Only player-created actors/effects inherit the player's real-time clock.
-- Native BP spawns often have Owner=None; WorldContextObject identifies them.
local M={actors={},effects={},hits={}}
local Travel=require('goku_travel_guard')
local function valid(o)return o and o:IsValid()end
local function get(v)local ok,r=pcall(function()return v:get()end);return ok and r or v end
local function prop(o,k)local ok,r=pcall(function()return o:GetPropertyValue(k)end);if ok then return r end end
local function name(o)return valid(o) and tostring(o:GetAddress()) or ''end
local function positive(n)return type(n)=='number' and n>0 and n<math.huge end
function M.resolve(address)
    local e=M.actors[tostring(address)]
    if e and valid(e.actor) and not e.actor:IsActorBeingDestroyed()then return e.actor end
end
function M.isOwned(o)return valid(o) and M.resolve(o:GetAddress())~=nil end
function M.new(helpers,log)
    local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local pc,pawn,ground
    local function player(a)
        if not valid(a)then return false end
        local n=name(a)
        return n==name(pc) or n==name(pawn) or n==name(ground) or M.actors[n]~=nil
    end
    local function ownedComponent(c)
        if not valid(c)then return false end
        local ok,o=pcall(function()return c:GetOwner()end)
        return ok and player(o)
    end
    local function world()
        if not valid(pc)then return 1 end
        local v=gameplay:GetGlobalTimeDilation(pc);return positive(v) and v or 1
    end
    local function clock()return valid(pc) and gameplay:GetRealTimeSeconds(pc) or 0 end
    local function actor(a,finished)
        if not valid(a)then return end
        local n=name(a);local e=M.actors[n]
        if not e then
            if M.actorCount and M.actorCount>=256 then return end
            e={actor=a,base=prop(a,'CustomTimeDilation') or 1};M.actors[n]=e
            M.actorCount=(M.actorCount or 0)+1
        end
        a:SetPropertyValue('CustomTimeDilation',e.base/world())
        -- Respect native expiry, expressed in real time for a player projectile.
        if finished and not e.finished then
            e.finished=true
            local life=a:GetLifeSpan()
            if positive(life)then e.deadline=clock()+life;a:SetLifeSpan(life*world())end
        end
    end
    -- CLAUDE 2561 LOAD_LIGHT (user 24.11 'yuku hafiflet'; UE4SS.log 12:42-13:06 PERF GokuKameMenu 'main 1600-1700 ms / ~7000' per 60 s, NATIVE_SKILL
    --  'tracked now: fx 92-98' = ~60 player effects spawned per second): the 10 Hz tick walks every tracked effect and called effect(), which asked
    --  IsValid again and looked the entry up by its address (IsValid + GetAddress) although the tick had just checked the component and holds
    --  that very entry (M.effects[address] of the same live component). The tick now passes it (known); the hooks call effect() as before.
    local function effect(c,niagara,w0,known) -- job 1490 PERF: the tick passes the world time once
        local e=known
        if not e then
        if not valid(c)then return end
        local n=name(c);e=M.effects[n]
        if not e then
            if M.effectCount and M.effectCount>=512 then return end
            e={comp=c,niagara=niagara,base=niagara and 1 or (prop(c,'CustomTimeDilation') or 1),originalSolo=prop(c,'bForceSolo')==true}
            M.effects[n]=e;M.effectCount=(M.effectCount or 0)+1
        end
        end
        local o=c:GetOwner();local custom=valid(o) and prop(o,'CustomTimeDilation') or 1
        if not positive(custom)then custom=1 end
        local w=w0 or world()
        local rate=e.base/(w*custom)
        if niagara and w==1 then
            -- Restore batching in ordinary play; solo is needed only during
            -- global slowdown (even an attached compensated owner is batched).
            if e.solo then c:SetCustomTimeDilation(e.base);c:SetForceSolo(e.originalSolo);e.solo=false end
            e.rate=e.base
            return
        end
        if e.rate~=rate or (niagara and not e.solo)then
            if niagara then
                if not e.solo then c:SetForceSolo(true);e.solo=true end
                c:SetCustomTimeDilation(rate)
            else c:SetPropertyValue('CustomTimeDilation',rate)end
            e.rate=rate
        end
    end
    local function releaseEffect(c)
        local n=name(c);local e=M.effects[n]
        if not e then return end
        if valid(c)then
            if e.niagara then c:SetCustomTimeDilation(e.base);if e.solo then c:SetForceSolo(e.originalSolo)end
            else c:SetPropertyValue('CustomTimeDilation',e.base)end
        end
        M.effects[n]=nil;M.effectCount=M.effectCount-1
    end
    local componentClasses={
        {class=StaticFindObject('/Script/Niagara.NiagaraComponent'),niagara=true},
        {class=StaticFindObject('/Script/Engine.ParticleSystemComponent'),niagara=false},
    }
    local function trackDefaultComponents(a)
        for _,kind in ipairs(componentClasses)do if valid(kind.class)then
            local items=a:K2_GetComponentsByClass(kind.class)
            local function add(c)
                c=get(c);if not valid(c)then return end
                effect(c,kind.niagara)
                local e=M.effects[name(c)]
                if e then e.defaultOwner=a:GetAddress()end
            end
            if type(items)=='table' and type(items.ForEach)~='function'then
                for _,c in pairs(items)do add(c)end
            elseif items then items:ForEach(function(_,c)add(c)end)end
        end end
    end
    local function hook(path,callback)
        local ok,why=pcall(RegisterHook,path,function()end,function(...)
            if Travel.blocked()then return end
            local good,err=pcall(callback,...)
            if not good and M.lastError~=tostring(err)then M.lastError=tostring(err);log('Owned skill clock: '..tostring(err))end
        end)
        log('Owned skill hook '..path..' ready='..tostring(ok))
        if not ok then log(tostring(why))end
    end
    -- UE4SS 1181 native post callbacks put ReturnValue SECOND, before arguments.
    hook('/Script/Engine.GameplayStatics:BeginDeferredActorSpawnFromClass',function(_,result,context,cls)
        local klass=get(cls)
        local className=valid(klass) and klass:GetFullName() or ''
        if player(get(context)) and className:find('/AdvancedLocomotionV3/Projectile/',1,true)then actor(get(result),false);M.hits.spawn=(M.hits.spawn or 0)+1 end
    end)
    hook('/Script/Engine.GameplayStatics:FinishSpawningActor',function(_,result,a)
        local spawned=get(result)
        if M.actors[name(get(a))]then actor(spawned,true);trackDefaultComponents(spawned)end
    end)
    for _,kind in ipairs({'Niagara','Cascade'})do
        local niagara=kind=='Niagara'
        local lib=niagara and '/Script/Niagara.NiagaraFunctionLibrary:' or '/Script/Engine.GameplayStatics:'
        hook(lib..(niagara and 'SpawnSystemAtLocation' or 'SpawnEmitterAtLocation'),function(_,result,context)
            local mine=player(get(context)) -- CLAUDE 2561: asked once (was twice per spawn; effect() never changes the answer)
            if mine then effect(get(result),niagara);M.hits.fx=(M.hits.fx or 0)+1 end
            if not mine then releaseEffect(get(result))end
        end)
        hook(lib..(niagara and 'SpawnSystemAttached' or 'SpawnEmitterAttached'),function(_,result,template,attach)
            local mine=ownedComponent(get(attach)) -- CLAUDE 2561: asked once (was twice per spawn: GetOwner + 4 addresses each)
            if mine then effect(get(result),niagara);M.hits.fx=(M.hits.fx or 0)+1 end
            if not mine then releaseEffect(get(result))end
        end)
    end
    local previousWorld=1
    local t={}
    function t.tick()
        pc=helpers.GetPlayerController()
        if not valid(pc)then return end
        pawn=pc:K2_GetPawn();ground=valid(pawn) and prop(pawn,'PlayerReference')
        if not valid(ground)then ground=pawn end
        local w=world();local now=clock()
        for n,e in pairs(M.actors)do
            if not valid(e.actor) or e.actor:IsActorBeingDestroyed()then M.actors[n]=nil;M.actorCount=M.actorCount-1
            else
                if prop(e.actor,'CustomTimeDilation')~=e.base/w then e.actor:SetPropertyValue('CustomTimeDilation',e.base/w)end
                if e.deadline and w~=previousWorld then e.actor:SetLifeSpan(math.max(.000001,e.deadline-now)*w)end
            end
        end
        for n,e in pairs(M.effects)do
            if not valid(e.comp)then M.effects[n]=nil;M.effectCount=M.effectCount-1
            elseif e.defaultOwner and not M.resolve(e.defaultOwner)then
                -- Owner teardown: discard; don't reinitialize a dying effect.
                M.effects[n]=nil;M.effectCount=M.effectCount-1
            elseif not e.comp:IsActive() and not e.defaultOwner then releaseEffect(e.comp)
            else effect(e.comp,e.niagara,w,e)end -- CLAUDE 2561: valid component, its own entry
        end
        previousWorld=w
    end
    Travel.listen(function()
        -- World teardown: discard references without touching destroyed UObjects.
        M.actors={};M.effects={};M.actorCount=0;M.effectCount=0;pc=nil;pawn=nil;ground=nil;previousWorld=1
    end)
    return t
end
return M
