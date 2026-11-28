local Travel=require('goku_travel_guard')
local ExecuteInGameThread=Travel.queue
local LoopAsync=Travel.loop
local M={instances={}}
-- Claude 2026-11-12 job 1438b CHARGE_BREAK (user 14:52): GokuMod goku_companion_ai (another Lua state) writes
--  Mods/GokuKameMenu/beam_cancel.txt 'break <os.time> <os.clock> <who>' when the Numpad 3 rival's charge interrupt strike lands.
--  Every runtime (Kamehameha / Galick / Mouth beam / SBC) reads it (shared 50 ms cache), takes each request once and only <= 3 s old,
--  and only in state 'charging' cancels: controller:cancel -> orb FX / charge audio / montage stopped, player_beam.txt 'none', idle.
--  A beam that already fires is never touched. The charge itself spends no ki (ki only drains while firing): nothing to refund.
--  Fire key blocked until released; a new charge only after the charge key is released. Other hits keep the 18.10 rule.
M.BREAK_FILE='Mods/GokuKameMenu/beam_cancel.txt'
local breakAt,breakT,breakW,breakWho=-1e9,nil,nil,nil
function M.breakToken()
    local now=os.clock()
    if now-breakAt<.05 and now>=breakAt then return breakT,breakW,breakWho end
    breakAt=now;breakT,breakW,breakWho=nil,nil,nil
    local line;pcall(function()local f=io.open(M.BREAK_FILE,'r');if f then line=f:read('*l');f:close()end end)
    if type(line)=='string'then
        local w,c,who=line:match('^%s*break%s+(%d+)%s+([%d%.%-eE]+)%s*(.-)%s*$')
        if tonumber(w)and c then breakT,breakW,breakWho=w..' '..c,tonumber(w),who end
    end
    return breakT,breakW,breakWho
end
local function valid(o) return o and o:IsValid() end
function M.new(helpers,log,menuActive,probeEnabled,options)
    options=options or{};local skillID=options.id or'goku_kamehameha'
    local engine=require('kamehameha_engine').new(helpers,log,options)
    local function freshController()return require('kamehameha_controller').new(engine,{continuousFire=true,stableChargePose=true,instantFire=true,fullChargeSeconds=15,chargePoseDelay=.2})end
    local controller=freshController()
    local chargeHUD=require('kamehameha_charge_hud').new(log,options)
    local slotIcon=require('kamehameha_slot_icon').new(log,options.mode)
    local lastHUDerror
    local function hud(owner)
        slotIcon.update(owner,owner and engine.selected(owner,skillID) or false)
        local ok,why=pcall(chargeHUD.update,owner,owner and controller.life.state or 'idle',controller.life.ratio)
        if not ok and tostring(why)~=lastHUDerror then lastHUDerror=tostring(why);log('Charge HUD: '..lastHUDerror)end
    end
    local selection=require('kamehameha_selection')
    local lastOwner,lastTime,queued,lastError=nil,nil,false,nil
    local probe
    local idleHint=true -- Claude: throttle hint for the 16 ms loop
    local lastReason
    local transient
    local wasMenu=false
    local breakSeen=M.breakToken() -- job 1438b: baseline, a request older than this runtime is never applied
    local breakHold=false
    local function rivalBreak()
        local token,wall,who=M.breakToken()
        if not token or token==breakSeen then return false end
        breakSeen=token
        if controller.life.state~='charging'then return false end -- fired / idle / cooldown: nothing to break
        if math.abs(os.time()-wall)>3 then return false end
        controller:cancel('rival-interrupt');engine.resetInput();breakHold=true
        pcall(function()require('goku_toast').push('SARJ BOZULDU!',{R=1,G=.35,B=.2},2)end)
        log('CHARGE_BREAK '..tostring(options.mode or'Kamehameha')..' charge cancelled by the Numpad 3 rival interrupt ('..tostring(who)..'); no ki spent while charging, nothing refunded')
        return true
    end
    Travel.listen(function()controller=freshController();lastOwner=nil;lastTime=nil;queued=false;transient=nil;wasMenu=false;probe=nil end)
    local function restoreTransient()
        if not transient then return end
        local saved=transient;transient=nil -- clear before native setter re-enters its hook
        local owner=engine.owner()
        if owner and engine.nativeActor(owner):GetFullName()==saved.actor then
            local actor=engine.nativeActor(owner)
            if engine.readSlot(owner,saved.slot)==skillID then
                actor:SetPropertyValue('KiSelection_S'..saved.slot,saved.previous)
            end
            -- Native menu construction can copy slot IDs into the save buffer
            -- before this tick. Rewrite the verified native buffer index too.
            for _,menu in pairs(FindAllOf('UserWidget') or {}) do
                if valid(menu) and menu:GetFullName():match('^InGameMenuWidget_C ') and menu:IsInViewport() then
                    local button=menu:GetPropertyValue(saved.slot==1 and 'KiSelect' or 'KiSelect_'..saved.slot)
                    if valid(button) then
                        menu:SetSkillSelectedBuffer((saved.slot-1)*3+1,saved.previous,button,false,false,0)
                    end
                end
            end
        end
        transient=nil
    end
    -- Temporary opt-in engine probe; does not apply damage or change loadouts.
    if probeEnabled==true then
        log('ENGINE_PROBE enabled on F12; no damage')
        RegisterKeyBind(Key.F12,function() ExecuteInGameThread(function()
            local ok,why=pcall(function()
                local owner=engine.owner();assert(owner,'Player unavailable')
                log('ENGINE_PROBE owned FKey input='..tostring(engine.input(owner)))
                log('ENGINE_PROBE readiness')
                assert(engine.ready(owner),'Assets unavailable')
                log('ENGINE_PROBE availability')
                assert(engine.available(owner),'Player unavailable')
                log('ENGINE_PROBE spawn')
                if probe then probe.controller:cancel('probe-restart');probe=nil end
                controller:cancel('probe-start')
                local backend={};for name,fn in pairs(engine) do backend[name]=fn end
                backend.damage=function() end -- Real timing/FX, never damages targets.
                local now=engine.time(owner)
                probe={owner=owner,controller=require('kamehameha_controller').new(backend),
                    started=now,lastTime=now,untilWall=os.time()+30,phase='intro'}
                probe.controller:tick(0,owner,true,true)
                assert(probe.controller.life.state=='charging','Animation start failed')
                log('ENGINE_PROBE: real '..engine.rig(owner)..' sequence started; synthetic held input, no damage')
            end)
            if not ok then log('ENGINE_PROBE failed: '..tostring(why)) end
        end) end)
    end
    local pendingSelection
    -- Sticky slot (user request): opening a menu still restores the native ID
    -- (the custom ID must never reach the save buffer), but Kamehameha is put
    -- back into its slot as soon as the menu closes unless the player chose a
    -- different skill for that slot. Remembered across restarts.
    local stickyFile='Mods/GokuKameMenu/'..(options.file or'kame_slot.txt')
    local sticky
    do
        local ok,f=pcall(io.open,stickyFile,'r')
        if ok and f then
            local line=f:read('*l') or '';f:close()
            local slot,previous=line:match('^(%d)\t(.*)$')
            slot=tonumber(slot)
            if (slot==1 or slot==2 or slot==3) and previous and previous~='' then sticky={slot=slot,previous=previous} end
        end
    end
    local function saveSticky()
        pcall(function()
            local f=io.open(stickyFile,'w')
            if f then f:write(sticky and (sticky.slot..'\t'..sticky.previous) or '');f:close() end
        end)
    end
    local checkSticky=false
    local function applySticky(owner,afterMenu)
        if not sticky or transient or pendingSelection then return end
        -- Do not touch the native skill slots while the pawn is still spawning.
        local age=0;pcall(function()age=engine.nativeActor(owner):GetGameTimeSinceCreation()end)
        if age<6 then return end
        local current=engine.readSlot(owner,sticky.slot)
        if current==sticky.previous then
            local actor=engine.nativeActor(owner)
            actor:SetPropertyValue('KiSelection_S'..sticky.slot,skillID)
            transient={actor=actor:GetFullName(),slot=sticky.slot,previous=sticky.previous,id=skillID}
            log('Kamehameha kept in slot '..sticky.slot)
        elseif afterMenu and current and current~='' and current~='None' and current~=skillID then
            log('Kamehameha slot '..sticky.slot..' changed to '..tostring(current)..'; sticky cleared')
            sticky=nil;saveSticky()
        end
    end
    local gate=selection.new({
        current=menuActive,
        ready=function() return engine.ready(engine.owner()) end,
        slot=function(menu) return menu:GetPropertyValue('SlotNumber?') end,
        select=function(menu,id)
            local owner=engine.owner()
            assert(owner,'Player unavailable')
            for _,instance in ipairs(M.instances)do instance.restore()end
            local slot=menu:GetPropertyValue('SlotNumber?')
            for _,instance in ipairs(M.instances)do instance.forget(slot)end
            local previous=engine.readSlot(owner,slot)
            assert(previous~=id,'Transient custom skill cannot enter save buffer')
            -- Keep native KiType/save-buffer handling on a native identifier only.
            menu:KiType(previous)
            local actor=engine.nativeActor(owner)
            pendingSelection={actor=actor:GetFullName(),slot=slot,previous=previous,id=id}
            if owner then log('Selection readback: '..engine.nativeActor(owner):GetFullName()..'; S1='..engine.readSlot(owner,1)..'; S2='..engine.readSlot(owner,2)..'; S3='..engine.readSlot(owner,3)) end
        end,
        read=function(_,slot)
            if pendingSelection and pendingSelection.slot==slot then return pendingSelection.id end
            local owner=engine.owner();if not owner then return end
            return engine.readSlot(owner,slot)
        end,
    },{id=skillID})
    local function tick()
        if engine.owner() then Travel.arm() end
        idleHint=true
        if probe then
            hud(nil)
            local p=probe
            if os.time()>=p.untilWall or not engine.current(p.owner) or menuActive() then
                p.controller:cancel('probe-interrupted');probe=nil
                log('ENGINE_PROBE sequence interrupted');return
            end
            local now=engine.time(p.owner);local dt=math.max(0,now-p.lastTime);p.lastTime=now
            if dt>.25 then p.controller:cancel('probe-hitch');probe=nil;log('ENGINE_PROBE sequence hitch');return end
            p.controller:tick(dt,p.owner,now-p.started<4,true)
            local phase=p.controller.sequence.phase
            if phase~=p.phase then p.phase=phase;log('ENGINE_PROBE phase='..phase) end
            if p.controller.life.reason=='completed' then
                log('ENGINE_PROBE full animation/beam sequence completed; physical hold and damage untested');probe=nil
            elseif p.controller.life.state=='idle' then
                log('ENGINE_PROBE sequence failed: '..tostring(p.controller.life.reason));probe=nil
            end
            return
        end
        local owner=engine.owner()
        if not owner then hud(nil);engine.guardNative(nil,false);controller:cancel('no-player');lastOwner=nil;lastTime=nil;return end
        if not engine.profileAllowed(owner)then hud(nil);engine.guardNative(owner,false);controller:cancel('character-unsupported');restoreTransient();engine.resetInput();return end
        local now=engine.time(owner)
        local dt=lastOwner==owner and lastTime and math.max(0,now-lastTime) or 0
        lastOwner,lastTime=owner,now
        -- Menus/pawn changes/long hitches cancel instead of catching up a burst.
        if menuActive() then
            hud(nil)
            engine.guardNative(owner,false)
            controller:cancel('menu');engine.resetInput()
            if not wasMenu then restoreTransient() end
            wasMenu=true;checkSticky=true;return
        end
        wasMenu=false
        if pendingSelection then
            local request=pendingSelection;pendingSelection=nil
            local actor=engine.nativeActor(owner)
            if actor:GetFullName()==request.actor and engine.readSlot(owner,request.slot)==request.previous then
                actor:SetPropertyValue('KiSelection_S'..request.slot,request.id)
                transient=request
                sticky={slot=request.slot,previous=request.previous};saveSticky()
                log('Kamehameha activated after menu closed')
            end
        end
        if sticky and not transient and not pendingSelection then
            local afterMenu=checkSticky;checkSticky=false
            local ok,why=pcall(applySticky,owner,afterMenu)
            if not ok then log('Kamehameha sticky slot error: '..tostring(why)) end
        else checkSticky=false end
        if dt>.25 then hud(nil);controller:cancel('hitch');engine.resetInput();return end
        local selected=engine.selected(owner,skillID)
        engine.guardNative(owner,selected)
        -- Observe release even before aiming/selecting. Short-circuiting this
        -- call left the possession/menu release gate latched on first attack.
        local held=engine.input(owner)
        local charging=engine.chargeInput(owner)
        do local ok,broke=pcall(rivalBreak);if ok and broke then hud(owner);idleHint=false;return end end -- job 1438b CHARGE_BREAK
        if breakHold then if charging then charging=false else breakHold=false end end -- job 1438b: charge key released first
        controller:tick(dt,owner,selected and charging,selected,held)
        hud(owner)
        idleHint=not selected and not held and controller.life.state~='charging' and controller.life.state~='firing'
        if controller.life.reason~=lastReason then
            lastReason=controller.life.reason
            if lastReason then log('Attack state: '..tostring(lastReason)..'; rig='..engine.rig(owner)) end
        end
    end
    -- Claude 2026-10-18 (perf/stability): full 16 ms rate only while Kamehameha is selected, held or active;
    -- otherwise every 4th step (~64 ms). dt comes from game time, so timing stays correct.
    local idleSkip=0
    LoopAsync(16,function()
        if queued then return false end
        if idleHint and not probe then idleSkip=idleSkip+1;if idleSkip<4 then return false end end
        idleSkip=0;queued=true
        ExecuteInGameThread(function()
            local ok,why=xpcall(tick,function(err)return debug.traceback(tostring(err),2)end);queued=false
            if not ok then
                if probe then probe.controller:cancel('probe-error');probe=nil end
                controller:cancel('engine-error');hud(nil)
                if tostring(why)~=lastError then lastError=tostring(why);log('Attack stopped: '..lastError) end
            end
        end)
        return false
    end)
    local instance={choose=function(_,menu)return gate:choose(menu)end,restore=restoreTransient,forget=function(slot)if sticky and sticky.slot==slot then sticky=nil;saveSticky()end;if pendingSelection and pendingSelection.slot==slot then pendingSelection=nil end end};M.instances[#M.instances+1]=instance;return instance
end
return M
