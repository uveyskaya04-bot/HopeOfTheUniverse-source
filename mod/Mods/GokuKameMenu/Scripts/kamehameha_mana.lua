-- Source: ProjectileBeamBlast Box overlaps, ArrayCharacters/Dajir/Insect and
-- native HealthAIDecrease/HealthDecrease calls. Own collision actor only.
local M={}
local function valid(o)return o and o:IsValid()end
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function property(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function same(a,b)return valid(a) and valid(b) and a:GetFullName()==b:GetFullName()end
local function each(a,fn)
    if type(a)=='table' and type(a.ForEach)~='function' then for _,v in pairs(a)do fn(v)end
    elseif a then a:ForEach(function(_,v)fn(v:get())end)end
end
function M.new(log)
    local api={};local classes={};M.lastLog=log -- job 1358 COMPANION_DR hit log
    local candidates,scannedAt={},-math.huge
    local classNames={'ALS_BaseCharacter_C','Dajir_Character_C','Insect_Character_C'}
    local function refreshCandidates()
        local now=os.clock()
        -- FindAllOf walks the whole object array; doing it 4x/s caused the
        -- visible stutter while firing. Refresh every 1.5 s (first call immediate).
        if now-scannedAt<1.5 then return end
        candidates={};scannedAt=now
        for _,name in ipairs(classNames) do
            for _,actor in ipairs(FindAllOf(name) or {}) do candidates[#candidates+1]=actor end
        end
    end
    local paths={ALS='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C',
        Dajir='/Game/AdvancedLocomotionV3/Blueprints/Dajir_Character.Dajir_Character_C',
        Insect='/Game/AdvancedLocomotionV3/Blueprints/Insect_Character.Insect_Character_C'}
    function api.kind(actor)
        if not valid(actor) then return end
        for _,kind in ipairs({'Dajir','Insect','ALS'}) do
            if not valid(classes[kind]) then classes[kind]=StaticFindObject(paths[kind]) end
            if valid(classes[kind]) and actor:IsA(classes[kind]) then return kind end
        end
    end
    function api.start(owner,start)
        local cls=StaticFindObject('/Script/Engine.TriggerBox');assert(valid(cls),'Native TriggerBox class unavailable')
        local actor=owner.actor:GetWorld():SpawnActor(cls,start,{Pitch=0,Yaw=0,Roll=0})
        assert(valid(actor),'Mana collision actor spawn failed');actor:SetLifeSpan(2)
        local ok,box=pcall(function()
            local c=property(actor,'CollisionComponent');assert(valid(c),'Mana collision box missing')
            c:SetMobility(2);c:SetCollisionProfileName(FName('OverlapAllDynamic'),true)
            c:SetCollisionEnabled(1);c:SetGenerateOverlapEvents(true)
            actor:SetActorScale3D({X=1,Y=1,Z=1});actor:SetActorHiddenInGame(true)
            c:SetBoxExtent({X=.5,Y=.01,Z=.01},true)
            return c
        end)
        if not ok then actor:K2_DestroyActor();error(box)end
        return {actor=actor,box=box}
    end
    function api.update(owner,token,start,direction,length,radius,rotation)
        if not token or not valid(token.actor) or not valid(token.box) then return end
        token.stage='lease'
        token.actor:SetLifeSpan(2)
        local half=math.max(.5,length/2)
        local center={X=start.X+direction.X*half,Y=start.Y+direction.Y*half,Z=start.Z+direction.Z*half}
        token.stage='position'
        token.actor:K2_SetActorLocationAndRotation(center,rotation,false,{},true)
        token.stage='extent'
        -- Re-extending a ~20k-unit box forces a full overlap update; only do it
        -- when the size really changed.
        local r=math.max(.01,radius)
        if not token.half or math.abs(token.half-half)>math.max(50,token.half*.03) or token.radius~=r then
            token.box:SetBoxExtent({X=half,Y=r,Z=r},true);token.half=half;token.radius=r
        end
        token.stage='query'
        -- Installed UE4SS throws while marshalling GetOverlappingActors' out
        -- array. Use the same native overlap cache through its bool accessor.
        -- Candidate discovery is throttled and never changes enemy hitboxes.
        refreshCandidates()
        local actors=candidates
        token.stage='filter'
        local source=property(owner.actor,'PlayerReference');local targets={};local seen={}
        each(actors,function(actor)
            if valid(actor) and not same(actor,owner.actor) and not same(actor,source) and api.kind(actor)
                and token.box:IsOverlappingActor(actor) then
                local key=actor:GetFullName()
                if not seen[key] then seen[key]=true;targets[#targets+1]=actor end
            end
        end)
        token.stage='complete'
        return targets
    end
    function api.stop(token)
        if token and valid(token.actor) then token.actor:K2_DestroyActor()end
    end
    -- Number format of the native popup (DamagePopUpActor BeginPlay): up to two
    -- decimals plus the game's own suffix letters.
    local suffixes={{1e24,'SEPT'},{1e21,'SEXT'},{1e18,'QUINT'},{1e15,'QUAD'},{1e12,'T'},{1e9,'B'},{1e6,'M'},{1e3,'K'}}
    local function formatDamage(v)
        for _,row in ipairs(suffixes) do
            if v>=row[1] then return (string.format('%.2f',v/row[1]):gsub('%.?0+$',''))..row[2] end
        end
        return tostring(math.floor(v+.5))
    end
    function api.showDamage(owner,amount,position)
        if not finite(amount) or amount<=0 or not position then return end
        local cls=StaticFindObject('/Game/AdvancedLocomotionV3/UI/DamagePopUpActor.DamagePopUpActor_C')
        assert(valid(cls),'Native damage popup unavailable')
        -- BeginDeferredActorSpawnFromClass fails through this UE4SS build
        -- (2026-10-17 log: popup error [spawn]). Spawn normally (the world
        -- helper works for every other mod actor), then write the number into
        -- the popup's own widget with its SetTextUI, exactly as BeginPlay does.
        api.popupStage='spawn'
        local actor=owner.actor:GetWorld():SpawnActor(cls,{X=position.X,Y=position.Y,Z=position.Z+80},{Pitch=0,Yaw=0,Roll=0})
        assert(valid(actor),'Native damage popup spawn failed')
        local ok,why=pcall(function()
            api.popupStage='properties'
            actor:SetPropertyValue('DmgNumber',amount)
            actor:SetLifeSpan(2)
            api.popupStage='widget'
            local component=property(actor,'Widget');assert(valid(component),'Popup widget component missing')
            local widget=component:GetWidget();assert(valid(widget),'Popup widget missing')
            widget:SetTextUI(FText(formatDamage(amount)),false,false)
            api.popupStage='complete'
        end)
        if not ok then if valid(actor)then actor:K2_DestroyActor()end;error(why)end
    end
    function api.damage(owner,target,amount,options)
        api.damageStage='validate'
        if not valid(target) or not finite(amount) or amount<=0 then return 0,'invalid' end
        -- job 883 KI CHARGE BOOST: x2 for the next attack after a full native ki charge (goku_cs_kicharge)
        if type(_G.GokuNextAttackX)=='function' then local ok,x=pcall(_G.GokuNextAttackX);if ok and finite(x) and x>0 then amount=amount*x end end
        if type(_G.GokuHeroBeamX)=='function' then local ok,x=pcall(_G.GokuHeroBeamX,target);if ok and finite(x) and x>0 then amount=amount*x end end -- job 1397 HERO_PASSIVES2 beam factor (Kefla)
        api.damageStage='class'
        local kind=api.kind(target)
        do local g,v=M.mercyGate(target,amount,options,kind);if g=='spared'then return 0,'mercy',v,v end;if g=='cut'then amount=v end end -- Claude 2026-11-21 job 2213 MERHAMET: the player's hit stops at the 10 % floor
        if kind=='ALS' then
            local crush=property(target,'CannotCrush')==true
            if crush and not(options and(options.explosion or options.pierce))then return 0,'native-immunity' end -- job 1401b: SBC pierces CannotCrush armour
            local before=property(target,'HealthAI')
            if not finite(before) or before<=0 then return 0,'no-live-AI-health' end
            local after=math.max(0,before-amount)
            api.damageStage='HealthAI-write'
            target:SetPropertyValue('HealthAI',after)
            -- Zero invokes the same hit/UI/death route. Its CriticalStun(0)
            -- can subtract an extra point; restore the exact requested value
            -- synchronously without editing the player's critical stats.
            api.damageStage='HealthAIDecrease-notification'
            if crush then target:SetPropertyValue('CannotCrush',false)end
            local notified,why=pcall(function()target:HealthAIDecrease(0)end)
            if crush and valid(target)and not target:IsActorBeingDestroyed()then target:SetPropertyValue('CannotCrush',true)end
            if not notified and not owner.healthNotificationReported then
                owner.healthNotificationReported=true
                log('Beam health notification failed: '..target:GetFullName()..'; '..tostring(why))
            end
            api.damageStage='HealthAI-restore'
            if valid(target) and not target:IsActorBeingDestroyed() then target:SetPropertyValue('HealthAI',after)end
            local actual=valid(target) and property(target,'HealthAI') or after
            assert(finite(actual),'Native health readback unavailable')
            return math.max(0,before-actual),notified and 'ALS-HealthAI' or 'ALS-HealthAI-notification-failed',before,actual
        elseif kind=='Dajir' then
            -- The 14-argument HealthDecrease bridge fails live on Elephant.
            -- Dajir source writes Health (double); HealthSet refreshes its bar
            -- from Health/HealthMax. CheckDead is called only at zero health.
            if property(target,'Invincible')==true and not M.mercyHeld(target) then return 0,'native-immunity' end -- job 2213: MERHAMET's own hold is not an immunity for our hits
            local before=property(target,'Health')
            if not finite(before) or before<=0 then return 0,'no-live-Dajir-health' end
            local after=math.max(0,before-amount)
            api.damageStage='Dajir-Health-write'
            target:SetPropertyValue('Health',after)
            local actual=property(target,'Health')
            assert(finite(actual) and actual==after,'Dajir health write/readback mismatch')
            api.damageStage='Dajir-HealthSet'
            local notified,why=pcall(function()
                target:HealthSet(after<=0)
                if after<=0 and valid(target) then
                    api.damageStage='Dajir-CheckDead'
                    target:CheckDead()
                end
            end)
            if not notified and not owner.dajirNotificationReported then
                owner.dajirNotificationReported=true
                log('Beam Dajir health notification failed ['..api.damageStage..']: '..tostring(why))
            end
            actual=valid(target) and property(target,'Health') or after
            assert(finite(actual),'Dajir final health unavailable')
            return math.max(0,before-actual),notified and 'Dajir-Health' or 'Dajir-Health-notification-failed',before,actual
        elseif kind=='Insect' then
            -- Verified native ProjectileBeamBlast statement 1314: one input.
            api.damageStage='Insect-HealthDecrease'
            target:HealthDecrease(amount)
            return amount,'Insect-native'
        end
        return 0,'unsupported-native-target'
    end
    -- job 1358 COMPANION_DR hit log: damage itself unchanged (GokuMod keeps a companion's native pool at real / keep, so this full hit
    -- already lands reduced); a hit on a 'GokuCompanion' actor is logged with its source and the reduced amount from the live bridge.
    local rawDamage=api.damage
    function api.damage(owner,target,amount,options)
        if options and options.pierce then local ok,x=pcall(M.pierceAmount,target,amount);if ok and finite(x)then amount=x end end -- job 1401b SBC: true damage
        do local okV,V=pcall(require,'goku_companion_virtual');if okV and type(V)=='table'and M.companionTagged(target)then local ok,x=pcall(V.into,target,amount);if ok and finite(x)then amount=x end end end -- Claude 2026-11-14 job 1491 VIRTUAL_STATS: / the companion's k
        do local ok,x=pcall(M.rekCap,target,amount);if ok and finite(x)then amount=x end end -- job 1486 REKABET_CAP
        local r=table.pack(rawDamage(owner,target,amount,options))
        if M.companionTagged(target)then pcall(M.drHit,target,amount,r,M.drSource());pcall(M.vExpect,target,r[4])end -- job 1500: the health our scaled hit left
        do local Cm=package.loaded['goku_combo'];if Cm and Cm.onDamage and finite(r[1])and r[1]>0 and Cm.enabled()then pcall(Cm.onDamage,target,r[1],options,M.drSource())end end -- job 1437b COMBO_GUARD: combo counter
        return table.unpack(r,1,r.n)
    end
    return api
end
-- Claude 2026-11-21 job 2213 MERHAMET: goku_cs_mercy (same Lua state) cuts the player's hits to the 10 % floor (after the x2 ki / hero beam factors) or spares them
--  (hit notification only); KAPALI / missing module / companion punch context -> nil = the hit is unchanged.
local mercyMod
local function mercy()if mercyMod==nil then local ok,m=pcall(require,'goku_cs_mercy');mercyMod=ok and type(m)=='table'and m or false end;return mercyMod or nil end
function M.mercyGate(target,amount,options,kind)local m=mercy();if not m then return nil end;local ok,g,v=pcall(m.gate,target,amount,options,kind);if ok and(g=='cut'and finite(v)or g=='spared')then return g,v end end
function M.mercyHeld(target)local m=mercy();if not m then return false end;local ok,v=pcall(m.heldBy,target);return ok and v==true end
M.DR_FILE='Mods/GokuMod/companion_dr_live.txt'
-- Claude 2026-11-14 job 1500 VIRTUAL_POLL: the health each of our (already / k scaled) hits left on a companion, for GokuMod's native-hit poll
M.VEXP_FILE='Mods/GokuMod/companion_vexpect.txt';local vexp={}
function M.vExpect(target,after)
 if type(after)~='number'or after~=after then return end;local n=target:GetFullName();vexp[n]=after
 local f=io.open(M.VEXP_FILE,'w');if f then for k,v in pairs(vexp)do f:write(string.format('%s\t%.17g\n',k,v))end;f:close()end
end
local drLive,drReadAt,drLogs,drTag={},-1e9,0,nil
function M.companionTagged(a)
    if not valid(a)then return false end
    local ok,yes=pcall(function()drTag=drTag or FName('GokuCompanion');return a:ActorHasTag(drTag)end)
    return ok and yes==true
end
local function drRead()
    local now=os.clock();if now-drReadAt<.5 and now>=drReadAt then return drLive end;drReadAt=now
    local t={};local ok=pcall(function()
        local f=io.open(M.DR_FILE,'r');if not f then return end
        for line in f:lines()do local n,p,s,ti=line:match('^(.-)\t([^\t]+)\t([^\t]+)\t?(.*)$');if n then t[n]={pct=tonumber(p),s=tonumber(s),title=ti}end end
        f:close()
    end)
    if ok then drLive=t end;return drLive
end
local SRC={kamehameha_engine='beam',kamehameha_detonation='explosion',goku_rush='rush',goku_beam_clash='clash',dbsz_avatar='dbsz',goku_energy='energy',goku_colossal='colossal'}
function M.drSource()
    local ok,src=pcall(function()
        for lvl=3,12 do
            local i=debug.getinfo(lvl,'S');if not i then break end
            if i.what~='C'then local n=tostring(i.short_src or''):match('([^/\\]+)%.lua')
                if n and n~='kamehameha_mana'and n~='goku_cs_lib'then return SRC[n]or(n:match('^goku_cs_(.+)$')and('skill:'..n:match('^goku_cs_(.+)$')))or n end
            end
        end
    end)
    return ok and src or'?'
end
function M.drHit(target,amount,r,src)
    local row=drRead()[target:GetFullName()];if not row or not finite(row.s)or row.s<=0 then return end
    local loss,route,before,after=r[1],r[2],r[3],r[4]
    if route=='native-immunity'or route=='invalid'then return end
    if drLogs>=80 then return end;drLogs=drLogs+1
    local s=row.s;local hp=finite(after)and after/s or nil
    local line=string.format('COMPANION_DR hit %s %s -%s%%: %.6g -> %.6g hp %s route=%s',tostring(src),tostring(row.title),tostring(row.pct),amount,amount/s,hp and string.format('%.6g',hp)or'?',tostring(route))
    if finite(after)and after<=0 and finite(before)then line=line..string.format(' OLDU: azaltilmis vurus %.6g >= can %.6g',amount/s,before/s)end
    if drLogs==80 then line=line..' (son satir, sonraki vuruslar yazilmaz)'end
    if M.lastLog then pcall(M.lastLog,line)end
end
-- Claude 2026-11-07 job 1401b SBC PIERCE: GokuMod keeps a Numpad 3 companion's native pool at real health x s (s = 1 / keep; COMPANION_DR N %
--  plus its Broly / Kale / Kefla ladder, live in companion_dr_live.txt). A piercing hit is written x s, so it removes its whole amount of REAL
--  health: no damage reduction at all. Capped below the float limit. Other targets: unchanged amount.
-- Claude 2026-11-14 job 1486 REKABET_CAP (user: 'rivalry de kimse tek yemicek'): GokuMod goku_companion_ai writes, while GUC DENGESI is
--  REKABET, the native cap of one hit for every rival (10 % of its max health x its pool scale) to Mods/GokuMod/companion_rekcap.txt
--  ('stamp <os.time>' + '<full name>\t<cap>\t<floor>'); every hit of ours on such a rival (punch skills, beams, detonation, rush, clash,
--  SBC pierce) is cut to that cap here, so no power gap one-shots it. File older than 5 s / no row = no cap.
-- Claude 2026-11-14 job 1493 REKABET_FLOOR: + the rival's 30 % floor (native, same scale): a hit takes at most min(cap, Health - floor),
--  so the rival never goes under its floor (at the floor our hits do nothing; GokuMod starts its 15 s rest there).
M.REK_FILE='Mods/GokuMod/companion_rekcap.txt';M.REK_STALE=5
local rekRows,rekAt,rekLogs={},-1e9,0
local function rekRead()
 local now=os.clock();if now-rekAt<.1 and now>=rekAt then return rekRows end;rekAt=now
 local t={};local stamp
 pcall(function()local f=io.open(M.REK_FILE,'r');if not f then return end
  for line in f:lines()do local k,v,fl=line:match('^([^\t]+)\t([^\t]+)\t?([^\t]*)$');if k=='stamp'then stamp=tonumber(v)elseif k then t[k]={cap=tonumber(v),floor=tonumber(fl)}end end;f:close()end)
 if not(stamp and math.abs(os.time()-stamp)<=M.REK_STALE)then t={}end
 rekRows=t;return t
end
function M.rekCap(target,amount)
 if not finite(amount)or amount<=0 or not M.companionTagged(target)then return amount end
 local row=rekRead()[target:GetFullName()];if not row then return amount end
 local cap=row.cap;if not(finite(cap)and cap>0)then return amount end
 local room=cap
 if finite(row.floor)then local hp=tonumber(property(target,'Health'));if finite(hp)then room=math.max(0,math.min(cap,hp-row.floor))end end
 if amount<=room then return amount end
 if rekLogs<20 and M.lastLog then rekLogs=rekLogs+1;pcall(M.lastLog,string.format('REKABET_CAP hit on a rival %.6g -> %.6g (10 %% of its max health / its 30 %% floor, native)',amount,room))end
 return room
end
M.PIERCE_MAX=3.0e38;local pierceLogs=0
function M.pierceAmount(target,amount)
 if not finite(amount)or amount<=0 or not M.companionTagged(target)then return amount end
 local row=drRead()[target:GetFullName()];local s=row and row.s
 if not finite(s)or s<=1 then return amount end
 local x=math.min(M.PIERCE_MAX,amount*s)
 if pierceLogs<20 and M.lastLog then pierceLogs=pierceLogs+1;pcall(M.lastLog,string.format('SBC_PIERCE %s DR -%s%% ignored: %.6g -> native %.6g (x%.6g)',tostring(row.title),tostring(row.pct),amount,x,s))end
 return x
end
return M
