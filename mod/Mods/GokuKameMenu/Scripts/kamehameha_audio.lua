-- Preloaded SoundWaves only: no synchronous asset loading during attacks.
local M={}
-- Claude 2026-10-18: DBSZ Goku voice on top of the Kamehameha SFX: "Kamehame..." when the charge starts,
-- "HAAAAA!" when the beam fires. Clips are preloaded by GokuVisualPreview's goku_voice (GokuVoiceLibrary).
M.voiceLang='US';M.voiceVolume=2.5 -- user: Kamehameha shout louder than the SFX
local LANG_FILE='Mods/GokuVisualPreview/voice_lang.txt'
local function lang()
    local ok,f=pcall(io.open,LANG_FILE,'r')
    if ok and f then local v=f:read('*l');f:close();if v=='JP' or v=='US' then return v end end
    return M.voiceLang
end
local FORM_VARIANT={Base='00',SSJ='21',SSJ2='22',SSJ3='23',SSJ4='33',SSJ5='33',SSJ6='33',SSJ6Primal='33',SSJ7Hell='33',
    SSG='41',SSB='43',SSB2='43',SSB3='43',SSB4='43',UI='50',MUI='51',MUI2='51',MUI3='51',UltraDivine='51',
    -- Claude 2026-10-18: Goku Black (B0) / Super Saiyan Rose (B1) voices
    BlackSSJ='B0',BlackSSJ2='B0',BlackSSJ3='B0',BlackSSJ4='B0',BlackSSJ4LB='B0',BlackSSJ5='B0',BlackGod='B0',
    BlackUI='B0',BlackMUI='B0',BlackMUI2='B0',BlackMUI3='B0',BlackRose='B1',BlackRose2='B1',BlackRose3='B1',BlackBase='B0'}
for name,variant in pairs(require('goku_broly_data').voice_variants)do FORM_VARIANT[name]=variant end
for _,r in ipairs(require('goku_broly_data').forms or{})do if r.name and not FORM_VARIANT[r.name]then FORM_VARIANT[r.name]='R2'end end -- job 1492: Broly forms without a set (UltraLegendary) = R2, never Goku's 00
local LINES={B0={charge='0683',fire='0684'},B1={charge='0621',fire='0622'}}
for _,v in ipairs({'R0','R1','R2'})do LINES[v]={charge='0621',fire='0680'}end -- job 1492: R0/R1/R2 have no 0622 (silent fire) -> Broly's own 0680
local markers={} -- Claude 2026-10-18: power-form markers looked up once, not ~35 lookups per shout
-- CLAUDE 2551 KAME_VOICE_CHECK (user 23.11 17:46 'formlara gore kamehameha replik farkliydi, dogru calisiyor mu'): same rule (a loaded
--  GokuPowerForm<name> marker picks the set), but every loaded marker is collected so the choice can be logged; with more than one
--  loaded the old code took a random one (pairs order) - now the first in a fixed, sorted order, and the log names all of them.
local VARIANT_NAMES={};for name in pairs(FORM_VARIANT)do if name~='Base'then VARIANT_NAMES[#VARIANT_NAMES+1]=name end end;table.sort(VARIANT_NAMES) -- CLAUDE 2551
M.lastLoaded={} -- CLAUDE 2551
local function variant()
    local hit,loaded=nil,{}
    for _,name in ipairs(VARIANT_NAMES) do
        local v=FORM_VARIANT[name]
            local ok,on=pcall(function() local m=markers[name];if not (m and m:IsValid()) then m=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuPowerForm'..name);markers[name]=m end; return m and m:IsValid() and m:GetPropertyValue('bIsFullyLoaded')==true end)
            if ok and on then loaded[#loaded+1]=name;if not hit then hit=v end end
    end
    M.lastLoaded=loaded
    return hit or '00'
end
local found={} -- Claude 2026-10-18: cache lookups (StaticFindObject is slow here)
local function find(L,v,id)
    local name=v=='00' and ('GV_'..L..'_'..id) or ('GV_'..L..'_'..v..'_'..id)
    local c=found[name];if c and c:IsValid() then return c end
    local path=(v:find('^R')and'/Game/GokuBroly/Voice/'or'/Game/GokuWardrobe/Voice/')..L..'/'..name
    local s=StaticFindObject(path..'.'..name)
    -- Claude 2026-10-18 crash fix: lookup only. Loading a clip here could run on an animation worker thread
    -- and crash; GokuVisualPreview loads all voice clips at startup.
    if s and s:IsValid() then found[name]=s;return s end
end
-- Claude 2026-11-04 job 748 (user 22:20 FUSION_SHOUTS): Gogeta / Vegito no longer shout with Goku's voice. Their own SZ lines
-- (ZZ_GokuFusionShouts_P, /Game/GokuFusionShouts/Voice/<lang>/FS_<lang>_<variant>_<id>, rooted by GokuVisualPreview goku_voice):
-- Gogeta KAMEHAMEHA / BIG BANG KAMEHAMEHA, Vegito FINAL KAMEHAMEHA. Pairs are {charge,fire}; 'bank' = SZ variant holding the clip.
local FUSION_SHOUTS={
 GogetaKamehameha={V011000={'0621','0622'},V011001={'0626','0628'},V011002={'0625','0627'},V011003={'0681','0682'}},
 BigBang={V011000={'0682','0685'},V011001={'0624','0627'},V011002={'0685','0688'},V011003={'0624','0627',bank='V011004'}},
 FinalKamehameha={V010000={'0683','0684'},V010001={'0682','0684'},V010002={'0686','0688'}}}
local function fusionShout(special,requested,L,id)
 local form=special.form()
 local gogeta=form:find('^VegetaGogeta')~=nil;local vegito=form:find('^VegetaVegito')~=nil
 if not gogeta and not vegito then return nil,false end
 local slot=vegito and'FinalKamehameha'or(requested=='GalickGun'and'BigBang'or'GogetaKamehameha')
 local v=require('goku_vegeta_data').voice_variants[form];local row=FUSION_SHOUTS[slot][v]
 if not row then return nil,true end
 local name='FS_'..L..'_'..(row.bank or v)..'_'..(id=='0621'and row[1]or row[2])
 local c=found[name];if c and c:IsValid()then return c,true end
 local s=StaticFindObject('/Game/GokuFusionShouts/Voice/'..L..'/'..name..'.'..name)
 if s and s:IsValid()then found[name]=s;return s,true end
 return nil,true
end
-- Claude 2026-11-06 job 1345 (user test 19:33): Kale / Caulifla / Kefla shout their OWN beam lines (beamCharge / beamFire of their SZ set,
-- GV_<lang>_<set>_<id> in /Game/GokuKale|GokuCaulifla|GokuKefla/Voice/<lang>/, rooted by their hero library). Lookup only; no own clip = silent.
local KKK_DIR={Kale='/Game/GokuKale/Voice/',Caulifla='/Game/GokuCaulifla/Voice/',Kefla='/Game/GokuKefla/Voice/'}
local function kkkShout(special,L,id)
 local form=special.form();local fam=type(form)=='string'and(form:match('^Vegeta(Kale)')or form:match('^Vegeta(Caulifla)')or form:match('^Vegeta(Kefla)'))
 if not fam then return nil,false end
 local D=require('goku_vegeta_data');local v=D.voice_variants and D.voice_variants[form];local c=v and D.voice_categories and D.voice_categories[v]
 local charge=(id=='0621'or id=='0683');local list=c and c[charge and'beamCharge'or'beamFire']
 -- job 1346 (user 19:4x): no own beamFire clip -> the hero's own 'heavy' attack shout from the same voice set
 if not charge and(type(list)~='table'or #list==0)then list=c and c.heavy end
 if type(list)~='table'or #list==0 then return nil,true end
 local start=math.random(#list)
 for k=0,#list-1 do local pick=list[(start+k-1)%#list+1]
  for _,lg in ipairs(L=='US'and{'US'}or{L,'US'})do
   local name='GV_'..lg..'_'..v..'_'..pick;local s=found[name]
   if not(s and s:IsValid())then s=StaticFindObject(KKK_DIR[fam]..lg..'/'..name..'.'..name)end
   if s and s:IsValid()then found[name]=s;return s,true end
  end
 end
 return nil,true
end
-- Claude 2026-11-14 job 1492 BEAM_SHOUTS (user: 'gohan kamehameha atacagi zaman gokunun sesi neden geliyor?'): every hero shouts its OWN
--  DBSZ beam lines. <voice set>={c=charge ids,f=fire ids,sbc={c,f}=Special Beam Cannon}; ids checked against the SZ subtitles and
--  the clips that exist in the hero library (GV_<lang>_<set>_<id>). No own line -> the hero's own heavy shout, never Goku's.
local BEAM_SHOUTS={
 V300000={c={'0680'},f={'0204'},sbc={f={'0209'}}}, -- Gohan base: 'Kamehame...' / 'Drrrrrraaah!' (SBC 'Hyaaah!')
 V300001={c={'0680'},f={'0204'},sbc={f={'0209'}}}, -- Gohan SSJ: 'Kamehame...' / 'Drrrrrraaah!'
 V300002={c={'0680'},f={'0692'},sbc={f={'0622'}}}, -- Gohan Ultimate: 'Kamehame...' / 'HAAAAH!' (SBC 'Deryaaah!')
 V300003={c={'0680'},f={'0209'},sbc={c={'0692'},f={'X0693','0622'}}}, -- Gohan Beast (+ AF SSJ5-10): 'Sorry for the wait.' / 'Shraaagh!' (SBC 'Special Beam...' / 'Cannon!' = X0693, job 1494 BEAM_SHOUTS2 pak clip; without it 'Take this!')
 V003200={c={'0680'},f={'0621'},sbc={f={'0209'}}}, -- 'This'll finish you off!' / 'Uryaooooh!'
 V003201={c={'0680'},f={'0204'},sbc={f={'0209'}}}, -- 'Take this!' / 'Drrrrrraaah!'
 V003202={c={'0621'},f={'0204'},sbc={f={'0209'}}}, -- Gohan SSJ2/3/4/AF: 'This will finish it!' / 'Drrrrrraaah!'
 V003210={c={'0680'},f={'0204'},sbc={f={'0209'}}}, -- 'And now, it's time to finish this!' / 'Drrrrrraaah!'
 V003220={c={'0680'},f={'0621'},sbc={f={'0209'}}}, -- Gohan God/Blue: 'I'll give you a fight!' / 'Kamehameha!'
 V003230={c={'0621'},f={'0204'},sbc={f={'0209'}}}, -- 'I'm ending this!' / 'Drrrrrraaah!'
 V003231={c={'0680'},f={'0621'},sbc={f={'0209'}}}, -- 'Try this!' / 'Daaaah!'
 V008000={c={'0680'},f={'0621'}}, -- Trunks base: 'I'll end this!' / 'Finish Buster!'
 V008001={c={'0621'},f={'0622'}}, -- 'It's over!' / 'Now!'
 V008010={c={'0680'},f={'0209'}}, -- Trunks SSJ: 'End of the line!' / 'Hyarahh!'
 V008011={c={'0680'},f={'0209'}}, -- 'Hraaaagh!' / 'Hyarahh!'
 V008030={c={'0680'},f={'0209'}}, -- 'Prepare yourself!' / 'Hyarahh!'
 V008031={c={'0680'},f={'0204'}}, -- Trunks SSJ2/God/Blue/Beast: 'Hraaagh!' / 'Darrrrrrraaah!'
 V008120={c={'0680'},f={'0204'}}, -- Trunks SSBE/LSS: 'Nnnngh...!' / 'Darrrrrrraaah!'
 V306000={c={'0680'},f={'0622'}}, -- Mini Vegeta: 'I'm getting bored of you!' / 'Take this!'
 V306001={c={'0680'},f={'0622'}}, -- 'Pathetic...' / 'TAKE THIS!'
 V306002={c={'0680'},f={'0621'}}, -- 'I have no limits!' / 'HAAAAAH!'
 V306003={c={'0621'},f={'0622'}}} -- 'Haaah!' / 'Taiyaaaaah!'
M.BEAM_SHOUTS=BEAM_SHOUTS
function M.beamIds(v,kind,phase) -- pure: the shout ids of a voice set for one beam phase ('charge' / 'fire'); nil = no row
 local row=BEAM_SHOUTS[v];if not row then return nil end
 if kind=='SpecialBeamCannon'and row.sbc then row=row.sbc end
 return row[phase=='charge'and'c'or'f']or{}
end
local function heroDir(v)return(v:find('^V0032')or v:find('^V3000'))and'/Game/GokuGohan/Voice/'or v:find('^V008')and'/Game/GokuTrunks/Voice/'or'/Game/GokuVegetaMedia/Voice/'end
M.heroDir=heroDir
M.BSH_DIR='/Game/GokuBeamShouts/Voice/' -- job 1494 BEAM_SHOUTS2: ZZ_GokuBeamShouts_P clips BSH_<lang>_<set>_<id> (id 'X<id>'), rooted by GokuVisualPreview goku_voice
-- job 1492: Gohan / Trunks / Mini Vegeta (and any Vegeta-data hero whose slot is a Kamehameha / SBC) shout their own lines. Lookup only.
--  Returns sound,handled; handled=false leaves the old paths (Vegeta's Final Flash / Galick Gun BST lines, Kale / Caulifla / Kefla).
local function heroShout(special,requested,L,id)
 local form=special.form();if type(form)~='string'or not form:find('^Vegeta')then return nil,false end
 if form:find('^VegetaGogeta')or form:find('^VegetaVegito')or form:find('^VegetaKale')or form:find('^VegetaCaulifla')or form:find('^VegetaKefla')then return nil,false end
 local D=require('goku_vegeta_data');local v=D.voice_variants and D.voice_variants[form];if type(v)~='string'then return nil,false end
 local kind=special.kind(requested)
 if not BEAM_SHOUTS[v]and kind~='Kamehameha'and kind~='SpecialBeamCannon'then return nil,false end
 local phase=(id=='0621'or id=='0683')and'charge'or'fire'
 local list=M.beamIds(v,kind,phase)
 if(type(list)~='table'or #list==0)and phase=='fire'then local c=D.voice_categories and D.voice_categories[v];list=c and c.heavy end -- no own line: own heavy shout
 if type(list)~='table'or #list==0 then return nil,true end
 local start=(type(list[1])=='string'and list[1]:sub(1,1)=='X')and 1 or math.random(#list) -- job 1494: a pak clip (X<id>) is tried first
 for k=0,#list-1 do local pick=list[(start+k-1)%#list+1]
  for _,lg in ipairs(L=='US'and{'US'}or{L,'US'})do
   local x=pick:sub(1,1)=='X';local name=x and('BSH_'..lg..'_'..v..'_'..pick:sub(2))or('GV_'..lg..'_'..v..'_'..pick);local s=found[name]
   if not(s and s:IsValid())then s=StaticFindObject((x and M.BSH_DIR or heroDir(v))..lg..'/'..name..'.'..name)end
   if s and s:IsValid()then found[name]=s;return s,true end
  end
 end
 return nil,true
end
local function voice(owner,id,requested)
    local ok,result=pcall(function()
        local L=lang();local special=require('special_beams')
        local fs,fused=fusionShout(special,requested,L,id) -- FUSION_SHOUTS: a fusion never falls back to Goku's lines
        if fused then local g=StaticFindObject('/Script/Engine.Default__GameplayStatics');if fs and g and g:IsValid()and owner and owner.mesh and owner.mesh:IsValid()then return g:SpawnSoundAttached(fs,owner.mesh,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.voiceVolume,1,0,nil,nil,true)end;return end
        local hs,hero=heroShout(special,requested,L,id) -- job 1492 BEAM_SHOUTS: Gohan / Trunks / Mini Vegeta never fall back to Goku's lines
        if hero then local g=StaticFindObject('/Script/Engine.Default__GameplayStatics');if hs and g and g:IsValid()and owner and owner.mesh and owner.mesh:IsValid()then return g:SpawnSoundAttached(hs,owner.mesh,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.voiceVolume,1,0,nil,nil,true)end;return end
        local ks,kkk=kkkShout(special,L,id) -- job 1345: Kale / Caulifla / Kefla never fall back to Vegeta / Goku lines
        if kkk then local g=StaticFindObject('/Script/Engine.Default__GameplayStatics');if ks and g and g:IsValid()and owner and owner.mesh and owner.mesh:IsValid()then return g:SpawnSoundAttached(ks,owner.mesh,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.voiceVolume,1,0,nil,nil,true)end;return end
        if special.kind(requested)~='Kamehameha'and special.kind(requested)~='GiganticCannon'then -- Claude 2026-10-29: Gigantic Cannon keeps Broly's own attack shouts
            local clip=special.voice(requested,L,id=='0621'and'charge'or'fire');local sound=clip and StaticFindObject(special.path(clip));local g=StaticFindObject('/Script/Engine.Default__GameplayStatics')
            if sound and sound:IsValid()and g and g:IsValid()and owner and owner.mesh and owner.mesh:IsValid()then return g:SpawnSoundAttached(sound,owner.mesh,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.voiceVolume,1,0,nil,nil,true)end
            return
        end
        local v=variant();local line=LINES[v]
        if line then id=(id=='0621') and line.charge or line.fire end
        local s=find(L,v,id)
        local fb=false;if not s and not v:find('^R')then s=find(L,'00',id=='0683'and'0621'or id=='0684'and'0622'or id);fb=s~=nil end
        pcall(function()print(string.format('[GokuKameMenu] KAME_VOICE %s lang=%s set=%s loaded=%s clip=%s%s\n',id,L,v,table.concat(M.lastLoaded,','),s and s:IsValid()and s:GetFName():ToString()or'NONE',fb and' (FALLBACK to Base 00)'or''))end) -- CLAUDE 2551 KAME_VOICE_CHECK
        local g=StaticFindObject('/Script/Engine.Default__GameplayStatics')
        if s and s:IsValid() and g and g:IsValid() and owner and owner.mesh and owner.mesh:IsValid() then
            return g:SpawnSoundAttached(s,owner.mesh,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.voiceVolume,1,0,nil,nil,true)
        end
    end)
    return ok and result or nil
end
-- CLAUDE 2701 KAME_MOUTH (user 24.11 11:33 'Kamehameha diyince agizlari animasyona girsin'): name + Duration of the shout just started (the
--  AudioComponent SpawnSoundAttached returned), appended to player_beam.txt by kamehameha_engine so GokuVisualPreview's face can flap the
--  lips for exactly that long. No clip (silent hero) = no lip flap, the face goes straight to the clench.
M.MOUTH_LOGS=0
function M.voiceInfo(comp,phase)
 if not comp then return nil end
 local name,dur
 pcall(function()local s=comp:GetPropertyValue('Sound');if s and s:IsValid()then name=s:GetFName():ToString();dur=tonumber(s:GetPropertyValue('Duration'))end end)
 if type(name)~='string'or name==''or name:find('%s')then return nil end
 if M.MOUTH_LOGS<40 then M.MOUTH_LOGS=M.MOUTH_LOGS+1;pcall(function()print(string.format('[GokuKameMenu] KAME_MOUTH %s clip=%s dur=%s\n',tostring(phase),name,dur and string.format('%.2f',dur)or'?'))end)end
 return{phase=phase,name=name,dur=dur}
end
function M.voiceTail(info,phase)
 if type(info)~='table'or info.phase~=phase or type(info.name)~='string'then return''end
 local d=tonumber(info.dur);return string.format(' voice=%s dur=%.2f',info.name,(d and d>0 and d<100)and d or -1)
end
function M.new(play,stop,options)
    options=options or{}
    local phase,age,token,owner,looped=nil,0,nil,nil,false
    local spoken
    local function clear() if token then stop(token);token=nil end end
    local function sound(name) clear();token=play(owner,'Kame_'..name,0.625) end
    local a={}
    function a:phase(o,nextPhase)
        if phase==nextPhase then return end
        owner=o;phase=nextPhase;age=0;looped=false
        sound(nextPhase=='charge' and 'ChargeIntro' or nextPhase=='fire' and 'FireIntro' or 'End')
        a.voiceInfo=nil -- CLAUDE 2701
        if nextPhase=='charge'or nextPhase=='fire'then
            local kind=require('special_beams').kind(options.mode);local split=kind=='FinalFlash'or kind=='GalickGun'
            if split and spoken then stop(spoken);spoken=nil end
            local nextVoice=voice(o,nextPhase=='charge'and'0621'or'0622',options.mode)
            a.voiceInfo=M.voiceInfo(nextVoice,nextPhase) -- CLAUDE 2701 KAME_MOUTH: clip + length for the face (player_beam.txt)
            if split then spoken=nextVoice end
        end
    end
    function a:tick(dt)
        age=age+dt
        local specific=require('special_beams');local charge=specific.sfx(options.mode,'Kame_ChargeIntro');local fire=specific.sfx(options.mode,'Kame_FireIntro')
        if not looped and phase=='charge'and age>=(charge and math.max(.05,charge.seconds-.03)or 8)then looped=true;sound('ChargeLoop') end
        if not looped and phase=='fire'and age>=(fire and math.max(.05,fire.seconds-.03)or 7.5)then looped=true;sound('FireLoop') end
    end
    function a:voiceTail(ph)return M.voiceTail(a.voiceInfo,ph)end -- CLAUDE 2701
    function a:reset()
        -- An end clip is a finite auto-destroy sound; let its last syllable finish.
        if phase~='end' then clear() end
        if phase=='charge'and spoken then stop(spoken)end;spoken=nil
        token=nil;phase=nil;owner=nil;age=0;a.voiceInfo=nil -- CLAUDE 2701
    end
    return a
end
return M

