local Travel=require('goku_travel_guard')
local ExecuteInGameThread=Travel.queue
local LoopAsync=Travel.loop
-- Claude 2026-10-18: DBSZ (Sparking ZERO) Goku 0000_00 battle voice: attack shouts, hurt grunts, dodge,
-- ki blast, power-up, block, knock-down. Sounds are preloaded once from GokuVoiceLibrary (no loading in combat).
-- Player-only: only the player's own meshes and health are watched.
local M={}
local Broly=require('goku_broly_assets')
local Vegeta=require('goku_vegeta_assets')
local BrolyMedia=require('goku_broly_user_media')
local BattleLines=require('special_beams')
local okMore,More=pcall(require,'goku_voice_more') -- Claude 2026-11-05 job 980 EXTRA_LINES
if not okMore then More=nil end
M.lang='US'        -- 'US' (English dub, default) or 'JP'; menu choice is stored in LANG_FILE
M.volume=0.9
M.enabled=true

local DIR='/Game/GokuWardrobe/Voice/'
-- Claude 2026-10-18: each form uses its own DBSZ Goku voice set (0000_<variant>); missing clips fall back to Base (00).
M.FORM_VARIANT={Base='00',SSJ='21',SSJ2='22',SSJ3='23',SSJ4='33',SSJ5='33',SSJ6='33',SSJ6Primal='33',SSJ7Hell='33',GokuAFSSJ8='33',GokuAFSSJ9='33',GokuAFSSJ12='33',GokuTBSSJ4='33',GokuAFSSJ10='33',
    SSG='41',SSB='43',SSB2='43',SSB3='43',SSB4='43',UI='50',MUI='51',MUI2='51',MUI3='51',UltraDivine='51',CCGoku='43'}
for name,donor in pairs(require('goku_black_assets').donors) do M.FORM_VARIANT[name]=M.FORM_VARIANT[donor] end
-- Claude 2026-10-18: Goku Black forms speak with DBSZ Goku Black (0800_00 = B0), the Rose forms with
-- Super Saiyan Rose (0800_01 = B1). Same category ids as Goku where DBSZ shares them; B-sets below.
for name in pairs(require('goku_black_assets').donors) do M.FORM_VARIANT[name]=name:find('^BlackRose') and 'B1' or 'B0' end
for name,variant in pairs(Broly.voice_variants)do M.FORM_VARIANT[name]=variant end
for _,r in ipairs(Broly.forms or{})do if r.name and not M.FORM_VARIANT[r.name]then M.FORM_VARIANT[r.name]='R2'end end -- Claude 2026-11-14 job 1492 BEAM_SHOUTS: Broly forms without a voice set (UltraLegendary) speak Broly R2, not Goku's 00
for name,variant in pairs(Vegeta.voice_variants)do M.FORM_VARIANT[name]=variant end
local VARIANTS={'00','21','22','23','33','41','43','50','51','B0','B1'}
local function clipName(lang,variant,id) if More and More.isToken(id)then return More.clipName(lang,variant,id)end;if BattleLines.isClip(id)then return id end;if BrolyMedia.isExtra(id)then return id end;return variant=='00' and ('GV_'..lang..'_'..id) or ('GV_'..lang..'_'..variant..'_'..id) end
-- Shared with GokuKameMenu (separate Lua VM): one line, 'US' or 'JP'.
M.LANG_FILE='Mods/GokuVisualPreview/voice_lang.txt'
local langCheck=0
local function readLang()
    local ok,f=pcall(io.open,M.LANG_FILE,'r')
    if ok and f then local v=f:read('*l');f:close();if v=='JP' or v=='US' then return v end end
    return 'US'
end
function M.setLang(v)
    M.lang=(v=='JP') and 'JP' or 'US'
    pcall(function() local f=io.open(M.LANG_FILE,'w'); if f then f:write(M.lang);f:close() end end)
end
local clips={
    attack={'0200','0201','0202','0246','0248','0256','0261','0324','0325'},
    heavy={'0204','0205','0206','0208','0209','0210','0212','0218','0230','0231','0255','0326'},
    hurt={'0265','0266','0267','0268','0269','0270','0299'},
    hurtHeavy={'0271','0272','0273','0274','0276','0287','0288'},
    dodge={'0216','0247','0314','0298'},
    ki={'0202','0246','0256','0343','0687'},
    power={'0340','0341','0342','0513'},
    block={'0299'}, -- short impact grunt; no special-ability exertion clips
    down={'0289','0752'},
    low={'0348','1104','1108'},
    beamCharge={'0680','0621'},
    beamFire={'0622','0692'},
}
local blackCommon={
    attack={'0200','0201','0202','0246','0248','0256','0261','0324','0325'},
    heavy={'0204','0205','0206','0208','0209','0210','0212','0218','0230','0231','0255','0326'},
    hurt={'0265','0266','0267','0268','0269','0270','0299'},
    hurtHeavy={'0271','0272','0273','0274','0276','0287','0288'},
    dodge={'0216','0247','0314','0298'},
    ki={'0202','0246','0256','0343'},
    power={'0340','0341','0342'},
    block={'0269'}, -- Black 0299 is spoken Curses, not a guard grunt
    down={'0289','0752'},
    low={'0348','0349'},
}
local blackClips={B0=setmetatable({beamCharge={'0683','0681'},beamFire={'0684','0682'}},{__index=blackCommon}),
    B1=setmetatable({beamCharge={'0621','0688'},beamFire={'0622','0690'}},{__index=blackCommon})}
local function clipList(v,cat) local pool=BattleLines.battlePool(v,cat,M.lang);if pool then return pool end;if Vegeta.voice_categories[v]then return Vegeta.voice_categories[v][cat]end;if Broly.voice_categories[v]then return BrolyMedia.pool(v,cat,Broly.voice_categories[v][cat],M.lang)end;local b=blackClips[v]; if b then return b[cat] end; return clips[cat] end
-- Claude 2026-11-15 job 1508 NO_NAMES (user: Goku said 'Vegeta' with the energy-bomb skill): Goku's random shout pools never use SZ lines
--  that call another character. <Goku voice set>={<clip id>=true}: 0000_43_0687 'Vegeta?!' (ki), 0000_21_0692 "Goten, don't be afraid!" (beamFire).
M.NAME_LINES={['43']={['0687']=true},['21']={['0692']=true}}
function M.noNames(v,list) -- pure: list without the name-calling lines of set v (a new table only when something is removed)
 local ban=M.NAME_LINES[v];if not ban or type(list)~='table'then return list end
 local hit=false;for _,id in ipairs(list)do if ban[id]then hit=true;break end end;if not hit then return list end
 local o={};for _,id in ipairs(list)do if not ban[id]then o[#o+1]=id end end;return o
end
do local raw=clipList;clipList=function(v,cat)return M.noNames(v,raw(v,cat))end end -- job 1508 NO_NAMES
local gap={combatStart=15,combatEnd=15,grab=1.0,transform=.1,laugh=7,attack=.22,heavy=.45,hurt=.35,hurtHeavy=.7,dodge=.4,ki=.25,power=3,block=.5,down=4,low=25,beamCharge=2,beamFire=2,fusion=1,victory=15}
-- RegisterHook on Blueprint functions fails in this UE4SS build (GokuMod logs the same), so actions are
-- detected from the montage the player's anim instance is playing (new montage or new combo section).
local patterns={
    {'dodge',{'dodge','roll','evade','teleport','dash','step'}},
    {'block',{'block','guard','parry','defen','shield'}},
    {'heavy',{'heavy','kick','smash','finish','charged','uppercut','slam','throw','grab','stomp','hammer'}},
    {'ki',{'kiblast','ki_','blast','shoot','projectile','cast','kod','fire','energy'}},

    {'attack',{'attack','punch','combo','melee','strike','jab','hook','atk','hit_','slash','swing','string'}},
}
local ignore={'kame','goku_','transform','hitreact','hit_react','react','stun','knock','death','getup','get_up'}
local function classify(name,broly)
    local n=name:lower()
    if n:find('powerup',1,true) or n:find('power_up',1,true) or n:find('charge',1,true) then return nil end
    if broly and BrolyMedia.grabMontage(n)then return 'grab'end
    if n:find('^animmontage_') then return nil end -- dynamic slot montages (our transform/Kame clips)
    for _,w in ipairs(ignore) do if n:find(w,1,true) then return nil end end
    for _,p in ipairs(patterns) do for _,w in ipairs(p[2]) do if n:find(w,1,true) then return p[1] end end end
    return nil -- unknown menu/interaction montages are silent
end

local s={sounds={},last={},lastAny=0,libTry=0,lastPick={}}
local function valid(o) return o and o:IsValid() end
local function now()
    if valid(s.ownerObject) then local ok,t=pcall(function()return s.ownerObject:GetGameTimeSinceCreation()end);if ok and type(t)=='number' then return t end end
    return os.clock()
end
local log=function() end

-- PowerUpStart mixes energy SFX with these three native player voice waves.
local nativeCues={'Laugh_Muzaya','Player_Attack','Player_Hurt','PlayerDeath','Player_move','TRANSFORM_CUE','CHARGE_01','CHARGE_02','CHARGE_03'}
local function nativePath(name)
 if name=='Laugh_Muzaya'then return '/Game/HumanVocalizations/Muzaya/'..name end
 return '/Game/HumanVocalizations/HumanMaleD/Wavs/'..name
end
local nativeMuted={}
local function muteNative()
    for _,name in ipairs(nativeCues) do
        local old=nativeMuted[name]
        if not old or not valid(old.object) then
            local path=nativePath(name)
            -- lookup only: the cues are loaded at startup by M.preload (no loads in gameplay)
            local ok,o=pcall(function()return StaticFindObject(path..'.'..name)end)
            if ok and valid(o) then
                local field=name:find('^CHARGE_') and 'Volume' or 'VolumeMultiplier'
                local good,value=pcall(function()local v=o:GetPropertyValue(field);o:SetPropertyValue(field,0.0);return v end)
                if good then nativeMuted[name]={object=o,value=value,field=field};log('VOICE native player muted '..name) end
            end
        end
    end
end
local function restoreNative()
    for _,v in pairs(nativeMuted) do if valid(v.object) then pcall(function()v.object:SetPropertyValue(v.field,v.value)end) end end
    nativeMuted={}
end

-- Claude 2026-10-18 (user: the game freezes now and then): the ~1200 SoundWaves are no longer pulled in at
-- spawn (18 s freeze, log 17:39:25 -> 17:39:43).
-- Claude 2026-10-18 (crash fix, user: "error atti"): UE4SS 3.0.1 runs ExecuteInGameThread callbacks inside
-- ProcessEvent, and ProcessEvent also runs on animation worker threads. A clip load (AssetRegistry GetAsset)
-- that landed there crashed the game (EXCEPTION_ACCESS_VIOLATION writing 0x39; crash dump: thread
-- "Foreground Worker #1", AssetRegistryHelpers::GetAsset -> package load). Nothing is loaded during gameplay
-- any more: M.preload() loads and roots GokuVoiceLibrary once while the game boots (main.lua startup, before
-- any character animates); in-game lookups are StaticFindObject only.
local function loadLibrary()
    s.library=true
    return true
end
function M.preload(logger)
    log=logger or log
    if s.retained and valid(s.retained) then return true end
    local t0=os.clock()
    local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
    local path=DIR..'GokuVoiceLibrary'
    local source=StaticFindObject(path..'.GokuVoiceLibrary')
    if not valid(source) then
        assert(valid(registry),'voice registry unavailable')
        source=registry:GetAsset({ObjectPath=FName(path..'.GokuVoiceLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuWardrobe/Voice'),AssetName=FName('GokuVoiceLibrary'),AssetClass=FName('ObjectLibrary')})
    end
    assert(valid(source),'GokuVoiceLibrary missing')
    s.retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuVoiceRetained'),0x80,0,false,false,source)
    assert(valid(s.retained),'voice retention failed')
    for _,name in ipairs(nativeCues) do
        local p=nativePath(name)
        if name~='Laugh_Muzaya' and not valid(StaticFindObject(p..'.'..name)) and valid(registry) then
            pcall(function()registry:GetAsset({ObjectPath=FName(p..'.'..name),PackageName=FName(p),PackagePath=FName(p:match('^(.*)/[^/]+$')),AssetName=FName(name),AssetClass=FName(name:find('^CHARGE_') and 'SoundWave' or 'SoundCue')})end)
        end
    end
    -- Claude 2026-11-04 job 748 FUSION_SHOUTS: Gogeta / Vegito beam shouts (KameMenu kamehameha_audio looks them up only)
    pcall(function()
        local fp='/Game/GokuFusionShouts/Runtime/GokuFusionShoutsLibrary';local fsrc=StaticFindObject(fp..'.GokuFusionShoutsLibrary')
        if not valid(fsrc)and valid(registry)then fsrc=registry:GetAsset({ObjectPath=FName(fp..'.GokuFusionShoutsLibrary'),PackageName=FName(fp),PackagePath=FName('/Game/GokuFusionShouts/Runtime'),AssetName=FName('GokuFusionShoutsLibrary'),AssetClass=FName('ObjectLibrary')})end
        if valid(fsrc)then s.fusionShouts=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),fsrc:GetOuter(),FName('GokuFusionShoutsRetained'),0x80,0,false,false,fsrc);log('VOICE fusion shouts retained '..tostring(valid(s.fusionShouts)))
        else log('VOICE fusion shouts library missing')end
    end)
    -- Claude 2026-11-14 job 1494 BEAM_SHOUTS2: beam-shout pak clips (ZZ_GokuBeamShouts_P, BSH_<lang>_<set>_<id>; KameMenu kamehameha_audio /
    --  GokuMod companion voice look them up only): Gohan Beast 'Cannon!' (3000_03_0693)
    pcall(function()
        local bp='/Game/GokuBeamShouts/Runtime/GokuBeamShoutsLibrary';local bsrc=StaticFindObject(bp..'.GokuBeamShoutsLibrary')
        if not valid(bsrc)and valid(registry)then bsrc=registry:GetAsset({ObjectPath=FName(bp..'.GokuBeamShoutsLibrary'),PackageName=FName(bp),PackagePath=FName('/Game/GokuBeamShouts/Runtime'),AssetName=FName('GokuBeamShoutsLibrary'),AssetClass=FName('ObjectLibrary')})end
        if valid(bsrc)then s.beamShouts=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),bsrc:GetOuter(),FName('GokuBeamShoutsRetained'),0x80,0,false,false,bsrc);log('VOICE beam shouts retained '..tostring(valid(s.beamShouts)))
        else log('VOICE beam shouts library missing')end
    end)
    -- Claude 2026-11-05 job 761 TAUNTS: power-based battle taunts (ZZ_GokuTaunts_P, TN_<lang>_<variant>_<id>), lookup-only later
    pcall(function()
        local tp='/Game/GokuTaunts/Runtime/GokuTauntsLibrary';local tsrc=StaticFindObject(tp..'.GokuTauntsLibrary')
        if not valid(tsrc)and valid(registry)then tsrc=registry:GetAsset({ObjectPath=FName(tp..'.GokuTauntsLibrary'),PackageName=FName(tp),PackagePath=FName('/Game/GokuTaunts/Runtime'),AssetName=FName('GokuTauntsLibrary'),AssetClass=FName('ObjectLibrary')})end
        if valid(tsrc)then s.taunts=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),tsrc:GetOuter(),FName('GokuTauntsRetained'),0x80,0,false,false,tsrc);log('VOICE taunts retained '..tostring(valid(s.taunts)))
        else log('VOICE taunts library missing')end
    end)
    if More then pcall(More.preload,registry,log,valid)end -- job 980 EXTRA_LINES
    log(string.format('VOICE library preloaded at startup (%.2f s cpu)',os.clock()-t0))
    return true
end
local function getSound(name,lang)
    local o=s.sounds[name]
    if o and valid(o) then return o end
    if o==false then return nil end
    local dir=(More and More.isClip(name))and'/Game/GokuExtraLines/Voice/'or name:find('_V091%d+_')and'/Game/GokuKale/Voice/'or name:find('_V090%d+_')and'/Game/GokuCaulifla/Voice/'or name:find('_V092%d+_')and'/Game/GokuKefla/Voice/'or name:find('_V0110%d+_')and'/Game/GokuGogeta/Voice/'or name:find('_V0100%d+_')and'/Game/GokuVegito/Voice/'or(name:find('_V0032%d+_')or name:find('_V3000%d+_'))and'/Game/GokuGohan/Voice/'or name:find('_V008%d+_')and'/Game/GokuTrunks/Voice/'or name:find('_V%d+_')and'/Game/GokuVegetaMedia/Voice/'or name:find('_R%d_')and'/Game/GokuBroly/Voice/'or DIR
    o=StaticFindObject(BattleLines.isClip(name)and BattleLines.path(name)or BrolyMedia.isExtra(name)and BrolyMedia.path(name)or(dir..lang..'/'..name..'.'..name))
    if valid(o) then s.sounds[name]=o;return o end
    -- job 1345: Kale / Caulifla / Kefla clips live in their lazy hero library; a lookup before it finished loading is not 'missing for good'
    if not name:find('_V09[012]%d+_')then s.sounds[name]=false end
end
local function queuePrefetch()
    local v=M.FORM_VARIANT[s.form or 'Base'] or '00';local key=M.lang..'|'..v
    if s.prefetchKey==key then return end
    s.prefetchKey=key;s.prefetch={};local seen={}
    for cat in pairs(gap) do
        for _,id in ipairs(clipList(v,cat) or {}) do
            for _,vv in ipairs({v,'00'}) do
                local name=clipName(M.lang,vv,id)
                if not seen[name] and s.sounds[name]==nil then seen[name]=true;s.prefetch[#s.prefetch+1]=name end
            end
        end
    end
end
local function prefetchStep()
    local q=s.prefetch;if not q or #q==0 then return end
    local name=table.remove(q,1);getSound(name,M.lang)
    if #q==0 then local n=0 for _,o in pairs(s.sounds) do if o then n=n+1 end end;log('VOICE clips ready for '..tostring(s.prefetchKey)..': '..n) end
end

local function play(cat)
    if not M.enabled or not s.parent or not valid(s.parent) then return end
    if M.quietUntil and os.clock()<M.quietUntil then return end -- Claude 2026-10-23 v7: gokuss3 scene audio playing
    -- Native Tab/menu interactions must not become melee voice events.
    local pc=require('UEHelpers').GetPlayerController()
    if valid(pc)then
     local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
     if gs:IsGamePaused(pc)or pc:GetPropertyValue('bShowMouseCursor')==true or pc:IsInputKeyDown({KeyName=FName('Tab')})then return end
    end
    local t=now()
    s.variant=M.FORM_VARIANT[s.form or'Base'];BrolyMedia.activity(s,cat,t)
    if cat~='power' and t-(s.last[cat] or -99)<(gap[cat] or .3) then return end
    -- a hurt grunt or knock-down always wins; other shouts don't overlap each other
    local urgent=cat=='grab' or cat=='hurt' or cat=='hurtHeavy' or cat=='down' or cat=='block'
    if not urgent and cat~='power' and t-s.lastAny<.18 then return end
    local v=M.FORM_VARIANT[s.form or 'Base'] or '00'
    local transform={Base='0005',SSJ='0405',SSJ2='0408',SSJ3='0004',SSJ4='0005',GokuTBSSJ4='0005',SSG='0405',SSB='0613',SSB2='0613',SSB3='0613',SSB4='0613',UI='0004',MUI='0005',MUI2='0405',MUI3='0405',UltraDivine='0405',CCGoku='0613'}
    local list
    if cat=='laugh'then list={'0257'}
    elseif cat=='transform'then
        local id=transform[s.form]or(s.form:find('^BlackRose')and '0402')or(s.form:find('^Black')and '0408')or '0408'
        list={id}
    else list=clipList(v,cat)end
    if Broly.voice_categories[v]or Vegeta.voice_categories[v]then list=clipList(v,cat)end
    if cat=='transform'and(s.form=='BrolyFullPowerSSJ'or s.form=='BrolyFullPowerSSJ3')then list={'BSC_FullPowerScream'}end
    -- Claude 2026-11-04 job 644 (user 23:54 '7: yap'): fusion lines from the SZ subtitle data (Subtitles_0100/0110): the first
    -- transform into Gogeta / Vegito says the 'fusion complete' line (0515); victory lines (1251/1252) join the combat-end pool.
    if cat=='transform'then
        local fus=(s.form or''):find('^VegetaGogeta')or(s.form or''):find('^VegetaVegito')
        if fus and not s.fusionVoiced then local fl=clipList(v,'fusion');if fl and #fl>0 then list=fl end end
        s.fusionVoiced=fus and true or nil
    end
    if cat=='combatEnd'then local vl=clipList(v,'victory');if vl and #vl>0 and math.random(2)==1 then list=vl end end
    if More then local ok,l=pcall(More.merge,v,cat,list);if ok then list=l end end -- job 980 EXTRA_LINES
    if not list or #list==0 then return end
    if (cat=='attack'or cat=='heavy')and not BrolyMedia.isBroly(v)and not Vegeta.voice_categories[v]then
        local spoken=t-(s.lastSentence or -99)>=15 and math.random(1,12)==1
        if spoken then s.lastSentence=t
        elseif cat=='attack'then list={'0200','0201','0202','0246','0248','0256'}
        else list={'0204','0205','0206','0208','0209','0255'}end
    end
    if t<(s.voiceUntil or 0)and not urgent and cat~='power'and cat~='transform'then return end
    local pick
    for _=1,4 do pick=list[math.random(#list)]; if pick~=s.lastPick[cat] or #list==1 then break end end
    local sound
    if cat=='laugh'and not Vegeta.voice_categories[v]then sound=require('goku_final_skills').giggle(s.form,M.lang)
    else sound=getSound(clipName(M.lang,v,pick),M.lang)
     if not sound and not v:find('^B')and not v:find('^R')and not v:find('^V')then sound=getSound(clipName(M.lang,'00',pick),M.lang)end
    end
    if not valid(sound) then return end
    s.helper=valid(s.helper) and s.helper or StaticFindObject('/Script/Engine.Default__GameplayStatics')
    if not valid(s.helper) then return end
    if s.token and valid(s.token) then pcall(function()s.token:Stop()end)end
    local soft=cat=='laugh'
    s.token=s.helper:SpawnSoundAttached(sound,s.parent,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.volume*(soft and .55 or 1),soft and 1.08 or 1,0,nil,nil,true)
    local duration=1;pcall(function()duration=sound:GetPropertyValue('Duration')end)
    s.voiceUntil=t+math.max(.15,math.min(15,type(duration)=='number'and duration or 1))
    if cat=='power' then s.powerToken=s.token end
    s.last[cat]=t;s.lastAny=t;s.lastPick[cat]=pick
    pcall(function()require('goku_face').event(cat,math.min(15,type(duration)=='number'and duration or 1),pick)end) -- Claude 2026-10-22 DBSZ face; FACE_LINES passes the clip id
    s.played=(s.played or 0)+1
    if s.played<=25 then log('VOICE PLAY '..cat..' '..pick..' token='..tostring(valid(s.token))) end
    return true
end
M.play=play

local function unwrap(v)local ok,o=pcall(function()return v:get()end);return ok and o or v end
local contactHooksReady=false
local function installContactHooks()
 if contactHooksReady or type(RegisterHook)~='function'then return end
 contactHooksReady=true
 for _,name in ipairs({'PlaySoundAtLocation','SpawnSoundAtLocation','PlaySound2D'})do
  pcall(RegisterHook,'/Script/Engine.GameplayStatics:'..name,function(_,context,sound)
   if not s.playerName then return end
   local ok=pcall(function()
    local a,o=unwrap(context),unwrap(sound)
    if o and o:GetFullName():find('/HumanVocalizations/Muzaya/Laugh_Muzaya',1,true)and a and (a:GetFullName()==s.playerName or a:GetFullName()==s.flightName) then
     if not nativeMuted.Laugh_Muzaya then
      local value=o:GetPropertyValue('VolumeMultiplier');o:SetPropertyValue('VolumeMultiplier',0);nativeMuted.Laugh_Muzaya={object=o,value=value,field='VolumeMultiplier'}
     end
     s.harmlessHit=true
    end
   end)
  end)
 end
end

-- Finish only after the established aura/wardrobe library load has returned.
-- No new native SoundCue is force-loaded while the async package loader runs.
function M.finishPreload(logger)
 do local ok,e=pcall(function()require("goku_broly_stance").preload(logger or log)end);if not ok then (logger or log)("BROLY_STANCE preload "..tostring(e))end end
 BrolyMedia.preload()
 BattleLines.preload()
 require('goku_voice_extras').preload(logger or log)
 require('goku_final_skills').preload(logger or log)
 do local ok,why=pcall(function()require('goku_staff_weapon').preload(logger or log)end);if not ok then (logger or log)('STAFF preload: '..tostring(why))end end -- Claude 2026-10-22 Power Pole / Black scythe
 do local ok,why=pcall(function()require('goku_sword_weapon').preload(logger or log)end);if not ok then (logger or log)('SWORD preload: '..tostring(why))end end -- Claude 2026-10-24 Trunks sword
 do local ok,why=pcall(function()require('goku_board').preload(logger or log)end);if not ok then (logger or log)('BOARD preload: '..tostring(why))end end -- Claude 2026-10-24 Flying Nimbus + Goku rider on the hoverboard
 do local ok,why=pcall(function()require('goku_face').preload(logger or log)end);if not ok then (logger or log)('FACE teeth preload: '..tostring(why))end end -- Claude 2026-10-23 teeth
 do local ok,why=pcall(function()require('goku_music').preload(logger or log)end);if not ok then (logger or log)('MUSIC preload: '..tostring(why))end end -- Claude 2026-10-29 user battle/form/Superman music
 do local ok,why=pcall(function()require('goku_sfx').start(logger or log)end);if not ok then (logger or log)('SFX start: '..tostring(why))end end -- job 1474 SESLER (DBSZ Type B)
 installContactHooks()
end

local function montageOf(mesh)
    local ok,name,section=pcall(function()
        local ai=mesh:GetAnimInstance(); if not valid(ai) then return nil end
        local m=ai:GetCurrentActiveMontage(); if not valid(m) then return nil end
        local sec=''; pcall(function() sec=ai:Montage_GetCurrentSection(m):ToString() end)
        return m:GetFName():ToString(),sec
    end)
    if ok then return name,section end
end
local function pollMontages()
    for i,mesh in ipairs(s.meshes or {}) do
        if valid(mesh) then
            local name,section=montageOf(mesh)
            local key=name and (name..'|'..(section or '')) or nil
            if key~=s.montage[i] then
                s.montage[i]=key
                if name then
                    local cat=classify(name,BrolyMedia.isBroly(M.FORM_VARIANT[s.form or 'Base']))
                    if not s.seen[key] and s.seenCount<80 then s.seen[key]=true;s.seenCount=s.seenCount+1;log('VOICE MONTAGE '..name..' ['..(section or '')..'] -> '..tostring(cat)) end
                    if cat=='block' then
                        -- Both visual meshes can report the same guard montage/section.
                        -- Repetition is not evidence of contact. Only health loss in
                        -- pollVitals may trigger the short guarded-impact voice.
                        s.blockMontage=now()
                    elseif cat and not s.guarding then play(cat) end
                end
            end
        end
    end
end
s.montage={};s.seen={};s.seenCount=0
local function number(o,k) local ok,v=pcall(function() return o:GetPropertyValue(k) end); return ok and type(v)=='number' and v or nil end

local function pollVitals()
    local owner=s.ownerObject
    if not valid(owner) then return end
    s.variant=M.FORM_VARIANT[s.form or'Base']
    s.variant=M.FORM_VARIANT[s.form or'Base'];local event=BrolyMedia.combatEvent(s,now(),owner,s.flightObject)
    if event and play(event)then BrolyMedia.combatPlayed(s,event)end
    local grabbed=BrolyMedia.isBroly(M.FORM_VARIANT[s.form or 'Base'])and BrolyMedia.grabbed(owner,s.flightObject)
    if grabbed and not s.grabbed then play('grab')end
    s.grabbed=grabbed
    local hp,max=number(owner,'HealthPlayer'),number(owner,'HealthMaximumPlayer')
    local charging=false
    -- Guard state: native flag when present (name probed once), else a recent block montage.
    local guarding=false
    if s.guardProp==nil then
        s.guardProp=false
        for _,k in ipairs({'Blocking?','IsBlocking?','IsBlocking','Blocking','bIsBlocking','Block?','isBlocking'}) do
            local ok,v=pcall(function()return owner:GetPropertyValue(k)end)
            if ok and type(v)=='boolean' then s.guardProp=k;log('VOICE guard flag '..k);break end
        end
    end
    if s.guardProp then pcall(function()guarding=owner:GetPropertyValue(s.guardProp)==true end) end
    if not guarding and s.blockMontage and now()-s.blockMontage<1.0 then guarding=true end
    pcall(function()charging=owner:GetPropertyValue('PowerUp?')==true end)
    local same=s.vitalOwner==s.playerName and s.vitalForm==s.form
    if charging and not s.charging then play('power') end
    if not charging and s.charging and s.powerToken and valid(s.powerToken) then pcall(function()s.powerToken:Stop()end);s.powerToken=nil end
    s.charging=charging
    s.guarding=guarding
    if hp and max and max>0 then
        require('goku_impact_guard').tick(owner,hp,max,s.hp,s.meshes,now())
        if s.harmlessHit then s.harmlessHit=nil;if not s.hp or hp>=s.hp then require('goku_impact_guard').harmless(owner,now());play('laugh')end end
        if same and s.hp and s.max==max then
            local drop=s.hp-hp
            if hp<=0 and s.hp>0 then play('down')
            -- Claude 2026-11-02: no hurt grunt for a hit that UI/MUI dodged
            elseif drop>0.000001 then local ok,d=pcall(function()return require('goku_instinct').dodging()end);if not(ok and d)then play(guarding and 'block' or (drop/max>=.06 and 'hurtHeavy' or 'hurt'))end end
        end
        s.hp=hp;s.max=max;s.vitalOwner=s.playerName;s.vitalForm=s.form
    end
end


if type(LoopAsync)=='function' and type(ExecuteInGameThread)=='function' then
    local busy=false
    Travel.listen(function()busy=false;s.parent=nil;s.playerName=nil;s.meshes=nil;s.ownerObject=nil;s.flightObject=nil;s.combat=nil;s.grabbed=nil;s.token=nil;s.powerToken=nil;s.charging=nil;s.hp=nil;s.guarding=nil;s.blockMontage=nil end)
    LoopAsync(50,function()
        if busy or not M.enabled or not s.playerName or not s.meshes then return false end
        busy=true
        local queued=pcall(function() ExecuteInGameThread(function()
            local ok,why=pcall(function()pollVitals();pollMontages()end); busy=false
            if not ok then s.meshes=nil;log('VOICE montage poll: '..tostring(why)) end
        end) end)
        if not queued then busy=false end
        return false
    end)
end

-- Called from updateAura (every ~120 ms) with the visual state and the ALS owner.
-- Claude 2026-11-05 job 761 TAUNTS (user 23:53): KameMenu writes Mods/GokuVisualPreview/taunt_request.txt "<seq> <kind>" (weak = enemy
-- under 75 % of our power, strong = enemy stronger, victory = fight won). A new seq plays one line of the current form's voice set.
M.TAUNT_FILE='Mods/GokuVisualPreview/taunt_request.txt'
local TAUNT_IDS={weak={'1274','1275','1276'},strong={'1265','1267','1271'}}
local tauntSeq,tauntCheck,lastTaunt=nil,0,-99
local function tauntSound(v,id)
    local name='TN_'..M.lang..'_'..v..'_'..id;local o=s.sounds[name]
    if o and valid(o)then return o end
    o=StaticFindObject('/Game/GokuTaunts/Voice/'..M.lang..'/'..name..'.'..name)
    if valid(o)then s.sounds[name]=o;return o end
end
local function pollTaunt()
    local t=now();if t<tauntCheck then return end;tauntCheck=t+1
    local ok,f=pcall(io.open,M.TAUNT_FILE,'r');if not(ok and f)then return end
    local line=f:read('*l');f:close();local seq,kind=(line or''):match('^(%d+)%s+(%a+)')
    if not seq then return end
    if tauntSeq==nil then tauntSeq=seq;return end -- first read after boot: an old request never plays
    if seq==tauntSeq then return end;tauntSeq=seq
    if kind=='victory'then if t-lastTaunt>=12 and play('combatEnd')then lastTaunt=t end;return end
    local ids=TAUNT_IDS[kind];if not ids then return end
    if t-lastTaunt<12 or t<(s.voiceUntil or 0)then return end
    if not s.parent or not valid(s.parent)or not M.enabled then return end
    local v=M.FORM_VARIANT[s.form or'Base']or'00';local id=ids[math.random(#ids)];local sound=tauntSound(v,id)
    if not valid(sound)then for _,alt in ipairs(ids)do sound=tauntSound(v,alt);if valid(sound)then id=alt;break end end end
    if not valid(sound)then if not s.tauntMissing then s.tauntMissing=true;log('TAUNT no clip for set '..tostring(v))end;return end
    s.helper=valid(s.helper)and s.helper or StaticFindObject('/Script/Engine.Default__GameplayStatics');if not valid(s.helper)then return end
    if s.token and valid(s.token)then pcall(function()s.token:Stop()end)end
    s.token=s.helper:SpawnSoundAttached(sound,s.parent,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.volume,1,0,nil,nil,true)
    local duration=1;pcall(function()duration=sound:GetPropertyValue('Duration')end);duration=type(duration)=='number'and duration or 1
    s.voiceUntil=t+math.max(.15,math.min(15,duration));s.lastAny=t;lastTaunt=t
    pcall(function()require('goku_face').event('combatStart',math.min(15,duration),id)end)
    log('TAUNT '..kind..' '..v..'_'..id)
end
function M.sync(active,owner,logger)
    log=logger or log
    if not M.enabled then return end
    if not valid(owner) or not valid(active.component) then return end
    s.parent=active.component
    do local ok,m=pcall(require,"goku_broly_stance");if ok then pcall(m.sync,active,owner)end end
    require('goku_superman_eyes').sync(active,owner)
    do local ok,music=pcall(require,'goku_music');if ok then local s2,why=pcall(music.sync,active,owner,log);if not s2 then log('MUSIC sync: '..tostring(why))end end end -- Claude 2026-10-29
    do local ok,staff=pcall(require,'goku_staff_weapon');if ok then pcall(staff.sync,active,owner)end end
    do local ok,sword=pcall(require,'goku_sword_weapon');if ok then pcall(sword.sync,active,owner)end end -- Claude 2026-10-24 Trunks sword
    do local ok,face=pcall(require,'goku_face');if ok then pcall(face.start,log);pcall(face.sync,active,owner)end end -- Claude 2026-10-22 DBSZ face
    do local ok,cam=pcall(require,'goku_transform_cam');if ok then pcall(cam.setLogger,log);pcall(cam.sync,active)end end -- Claude 2026-10-23 DBSZ form-change camera
    s.ownerObject=owner
    s.flightObject=active.actor
    s.flightName=valid(active.actor)and active.actor:GetFullName()or nil
    local formChanged=s.form~=nil and s.form~=active.form
    if s.form~=active.form then
        if s.token and valid(s.token)then pcall(function()s.token:Stop()end)end
        s.voiceUntil=0
        s.form=active.form;log('VOICE form '..tostring(active.form)..' -> set '..tostring(M.FORM_VARIANT[active.form or 'Base'] or '00')) end
    if os.time()>=langCheck then langCheck=os.time()+2;local v=readLang();if v~=M.lang then M.lang=v;log('VOICE language '..v) end end
    local ownerName=owner:GetFullName()
    if s.playerName~=ownerName then
        if s.token and valid(s.token) then pcall(function()s.token:Stop()end) end
        s.voiceUntil=0;s.grabbed=nil;s.combat=nil;s.lastSentence=nil;s.last={};s.lastAny=-99;s.montage={};s.hp=nil;s.charging=nil;s.powerToken=nil;s.guardProp=nil;s.blockMontage=nil;s.guarding=nil
    end
    s.playerName=ownerName
    if not s.library then local ok,why=pcall(loadLibrary); if not ok then log('VOICE library: '..tostring(why));return end end
    queuePrefetch();prefetchStep()
    -- Claude 2026-10-28 22:49 (user "vegeta baseye donusurken tuhaf sesler"): returning to a Vegeta base form played a
    -- random power-up scream (source transform pool 0408/0405/0004/0003). Base forms change silently now.
    local calmBase={VegetaBase=true,VegetaZEnd=true,VegetaMini=true}
    if formChanged and not calmBase[active.form]then play('transform')end
    if not s.muteAt or now()>=s.muteAt then muteNative();s.muteAt=now()+5 end
    local meshes={}
    for _,o in ipairs({active.actor,owner}) do
        for _,k in ipairs({'Mesh','VisualMesh'}) do
            local ok,c=pcall(function() return o:GetPropertyValue(k) end)
            if ok and valid(c) then local dup=false for _,x in ipairs(meshes) do if x:GetFullName()==c:GetFullName() then dup=true end end if not dup then meshes[#meshes+1]=c end end
        end
    end
    if #meshes~=#(s.meshes or {}) then log('VOICE watching '..#meshes..' mesh(es)') end
    s.meshes=meshes
    pollVitals()
    pcall(pollTaunt)
    if More then local ok,e=pcall(More.tick,s,play,M,now());if not ok and not s.moreErr then s.moreErr=true;log('VOICE extra lines '..tostring(e))end end -- job 980
end
function M.stop()
 pcall(function()require('goku_final_skills').stop()end)
 -- job 742 (user 21:38 'TAB'a basinca muzik reset yiyor'): the in-game menu / cutscene quiet no longer stops our music; goku_music
 -- itself stops on map travel and fades when a fight ends.
 if s.token and valid(s.token) then pcall(function()s.token:Stop()end) end
 if s.powerToken and valid(s.powerToken) then pcall(function()s.powerToken:Stop()end) end
 restoreNative();s.voiceUntil=0;s.harmlessHit=nil;s.parent=nil;s.playerName=nil;s.ratio=nil;s.meshes=nil;s.ownerObject=nil;s.flightObject=nil;s.combat=nil;s.grabbed=nil;s.hp=nil;s.charging=nil;s.powerToken=nil;s.vitalOwner=nil;s.vitalForm=nil;s.muteAt=nil;s.last={};s.lastAny=-99;s.montage={};s.guardProp=nil;s.blockMontage=nil;s.guarding=nil
end
return M
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: GokuAFSSJ9 added like GokuAFSSJ8 (comment after the final statement)
-- Claude 2026-11-11 job 1413c GOKU_SSJ12: GokuAFSSJ12 added like GokuAFSSJ9 (comment after the final statement)
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
