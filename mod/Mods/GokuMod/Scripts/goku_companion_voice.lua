-- Claude 2026-11-01 (user 01:33): COMPANION_VOICE - our heroes spawned as companions speak with the same DBSZ voice sets and the same
-- triggers as the player voice (goku_voice.lua in GokuVisualPreview): attack / heavy / ki / dodge shouts from the montage they play,
-- hurt grunts from health loss, knock-down on death, a laugh when their target falls. Unlike the player, companions never talk at the
-- same time: one line at a time, at least 10 s of silence after a line ends, and the speaker rotates (who spoke longest ago goes first).
local M={GAP=10,FRESH=1.5,VOLUME=.85}
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
-- same per-form variants as goku_voice.lua
local GOKU={Base='00',SSJ='21',SSJ2='22',SSJ3='23',SSJ4='33',SSJ5='33',SSJ6='33',SSJ6Primal='33',SSJ7Hell='33',GokuAFSSJ8='33',GokuAFSSJ9='33',GokuAFSSJ12='33',GokuTBSSJ4='33',GokuAFSSJ10='33',
 SSG='41',SSB='43',SSB2='43',SSB3='43',SSB4='43',UI='50',MUI='51',MUI2='51',MUI3='51',UltraDivine='51',CCGoku='43'}
local CLIPS={
 attack={'0200','0201','0202','0246','0248','0256'},heavy={'0204','0205','0206','0208','0209','0255'},
 hurt={'0265','0266','0267','0268','0269','0270'},hurtHeavy={'0271','0272','0273','0274','0276','0287','0288'},
 dodge={'0216','0247','0314','0298'},ki={'0202','0246','0256','0343'},down={'0289','0752'},block={'0269'},laugh={'0257'},
 transform={'0405','0408','0004'}, -- COMPANION_TRANSFORM
 beamCharge={'0680','0621'},beamFire={'0622','0692'}, -- COMPANION_SKILLS
}
-- Claude 2026-11-15 job 1508 NO_NAMES (user: Goku said 'Vegeta' with the energy-bomb skill): Goku's random shout pools never use SZ lines
--  that call another character. <Goku voice set>={<clip id>=true}: 0000_43_0687 'Vegeta?!' (ki), 0000_21_0692 "Goten, don't be afraid!" (beamFire).
M.NAME_LINES={['43']={['0687']=true},['21']={['0692']=true}}
function M.noNames(v,list) -- pure: list without the name-calling lines of set v (a new table only when something is removed)
 local ban=M.NAME_LINES[v];if not ban or type(list)~='table'then return list end
 local hit=false;for _,id in ipairs(list)do if ban[id]then hit=true;break end end;if not hit then return list end
 local o={};for _,id in ipairs(list)do if not ban[id]then o[#o+1]=id end end;return o
end
local PRIORITY={beamFire=11,beamCharge=10,transform=10,down=9,hurtHeavy=8,hurt=7,laugh=6,heavy=5,ki=4,attack=3,dodge=2,block=1}
-- montage name -> category (goku_voice.lua patterns)
local patterns={
 {'dodge',{'dodge','roll','evade','teleport','dash','step'}},
 {'block',{'block','guard','parry','defen','shield'}},
 {'heavy',{'heavy','kick','smash','finish','charged','uppercut','slam','throw','grab','stomp','hammer'}},
 {'ki',{'kiblast','ki_','blast','shoot','projectile','cast','fire','energy','beam'}},
 {'attack',{'attack','punch','combo','melee','strike','jab','hook','atk','hit_','slash','swing','string'}},
}
local ignore={'transform','hitreact','hit_react','react','stun','knock','death','getup','get_up','powerup','power_up','charge'}
function M.classify(name)
 local n=tostring(name):lower();for _,w in ipairs(ignore)do if n:find(w,1,true)then return nil end end
 for _,p in ipairs(patterns)do for _,w in ipairs(p[2])do if n:find(w,1,true)then return p[1]end end end
end
local function lang()
 local ok,f=pcall(io.open,'Mods/GokuVisualPreview/voice_lang.txt','r')
 if ok and f then local v=f:read('*l');f:close();if v=='JP'then return'JP'end end
 return'US'
end
function M.variant(form)
 if GOKU[form]then return GOKU[form]end
 if form:find('^BlackRose')then return'B1'end;if form:find('^Black')then return'B0'end
 local okV,V=pcall(require,'goku_vegeta_assets');if okV and V.voice_variants and V.voice_variants[form]then return V.voice_variants[form]end
 local okB,B=pcall(require,'goku_broly_assets');if okB and B.voice_variants and B.voice_variants[form]then return B.voice_variants[form]end
 if type(form)=='string'and form:find('^Broly')then return'R2'end -- job 1492: a Broly form without a set (UltraLegendary) = R2, never Goku's 00
 return'00'
end
-- job 1434b BLACK_COMPANION (user 13:48): Goku Black (B0) / Rose (B1) companions use the player's Black clip ids (GokuVisualPreview
--  goku_voice.lua blackCommon / blackClips); transform = the Black power-up shouts; missing categories fall back to CLIPS (a missing
--  B0 / B1 clip simply stays silent).
local BLACK_COMMON={attack={'0200','0201','0202','0246','0248','0256','0261','0324','0325'},heavy={'0204','0205','0206','0208','0209','0210','0212','0218','0230','0231','0255','0326'},
 hurt={'0265','0266','0267','0268','0269','0270','0299'},hurtHeavy={'0271','0272','0273','0274','0276','0287','0288'},dodge={'0216','0247','0314','0298'},
 ki={'0202','0246','0256','0343'},block={'0269'},down={'0289','0752'},transform={'0340','0341','0342'}}
local BLACK={B0={beamCharge={'0683','0681'},beamFire={'0684','0682'}},B1={beamCharge={'0621','0688'},beamFire={'0622','0690'}}}
for _,s in pairs(BLACK)do for k,v in pairs(BLACK_COMMON)do s[k]=v end end
M.BLACK=BLACK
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
-- job 1492: the beam shout list of a companion (beamCharge / beamFire event; SBC from its current skill kind); nil = keep its categories
function M.beamList(v,cat,kind)if cat~='beamCharge'and cat~='beamFire'then return nil end;return M.beamIds(v,kind,cat=='beamCharge'and'charge'or'fire')end
local function categories(v)
 if BLACK[v]then return BLACK[v]end -- job 1434b BLACK_COMPANION
 local okV,V=pcall(require,'goku_vegeta_assets');if okV and V.voice_categories and V.voice_categories[v]then return V.voice_categories[v]end
 local okB,B=pcall(require,'goku_broly_assets');if okB and B.voice_categories and B.voice_categories[v]then return B.voice_categories[v]end
 return CLIPS
end
local function clipName(l,v,id)if type(id)=='string'and id:sub(1,1)=='X'then return'BSH_'..l..'_'..v..'_'..id:sub(2)end -- job 1494 BEAM_SHOUTS2 pak clip
 return v=='00'and('GV_'..l..'_'..id)or('GV_'..l..'_'..v..'_'..id)end
local function dirOf(name)
 if name:find('^BSH_')then return'/Game/GokuBeamShouts/Voice/'end -- job 1494 (ZZ_GokuBeamShouts_P)
 return name:find('_V0110%d+_')and'/Game/GokuGogeta/Voice/'or name:find('_V0100%d+_')and'/Game/GokuVegito/Voice/' -- job 1374 GOGETA (player goku_voice dirs)
  or name:find('_V091%d+_')and'/Game/GokuKale/Voice/'or name:find('_V090%d+_')and'/Game/GokuCaulifla/Voice/'or name:find('_V092%d+_')and'/Game/GokuKefla/Voice/' -- job 1345
  or(name:find('_V0032%d+_')or name:find('_V3000%d+_'))and'/Game/GokuGohan/Voice/'or name:find('_V008%d+_')and'/Game/GokuTrunks/Voice/'
  or name:find('_V%d+_')and'/Game/GokuVegetaMedia/Voice/'or name:find('_R%d_')and'/Game/GokuBroly/Voice/'or'/Game/GokuWardrobe/Voice/'
end
function M.new(log)
 local api={};local sounds={};local held={};local retention
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local nextAt=0;local speaking;local played=0
 local function keep(o)
  if not valid(retention)then local c=StaticFindObject('/Script/Engine.ObjectLibrary');retention=StaticConstructObject(c,c:GetOuter(),FName('GokuCompanionVoices'),0x80,0,false,false,nil)end
  held[#held+1]=o;if valid(retention)then retention:SetPropertyValue('Objects',held)end
 end
 -- Loads only at spawn time (game thread, from the spawner); during play sounds are looked up only.
 local function sound(name,l,load)
  local o=sounds[name];if valid(o)then return o end;if o==false and not load then return nil end
  local path=dirOf(name)..l..'/'..name;o=StaticFindObject(path..'.'..name)
  if not valid(o)and load and valid(registry)then
   pcall(function()o=registry:GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName(path:match('^(.*)/[^/]+$')),AssetName=FName(name),AssetClass=FName('SoundWave')})end)
  end
  if valid(o)then sounds[name]=o;keep(o);return o end;sounds[name]=false
 end
 function api.register(e,form)
  local v=M.variant(form);local l=lang();e.voice={variant=v,lang=l,cats=categories(v),lastPick={},spoke=-1e9}
  local n=0
  for cat in pairs(PRIORITY)do for _,id in ipairs(e.voice.cats[cat]or CLIPS[cat]or{})do
   if sound(clipName(l,v,id),l,true)then n=n+1 elseif v~='00'and not v:find('^[BRV]')and sound(clipName(l,'00',id),l,true)then n=n+1 end
  end end
  for _,k in ipairs({'Kamehameha','SpecialBeamCannon'})do for _,ph in ipairs({'charge','fire'})do for _,id in ipairs(M.beamIds(v,k,ph)or{})do
   if id:sub(1,1)=='X'and sound(clipName(l,v,id),l,true)then n=n+1 end end end end -- job 1494: the beam-shout pak clips of this set (loaded at spawn)
  log('COMPANION_VOICE '..form..' set '..v..' '..l..' clips='..n)
 end
 local events=0
 function api.event(e,cat,t)
  if cat and events<0 then events=events+1;log('COMPANION_VOICE event '..cat..(e.voice and''or' (no voice set)')..' t='..tostring(t)..' next='..tostring(nextAt))end -- diagnostics (user: no lines heard yet)
  if not e.voice or not cat then return end
  local p=e.voice.pending
  if p and t-p.t<M.FRESH and(PRIORITY[p.cat]or 0)>=(PRIORITY[cat]or 0)then return end
  e.voice.pending={cat=cat,t=t}
 end
 local function play(e,cat,t)
  local vo=e.voice;local list=M.beamList(vo.variant,cat,e.skills and e.skills.kind)or vo.cats[cat]or CLIPS[cat] -- job 1492 BEAM_SHOUTS
 list=M.noNames(vo.variant,list) -- job 1508 NO_NAMES: no 'Vegeta?!' / 'Goten...' from Goku's random pools
 if cat=='beamFire'and(not list or #list==0)then list=vo.cats.heavy or CLIPS.heavy end -- job 1492: no own fire line -> own heavy shout
 if not list or #list==0 then return false end
 if type(list[1])=='string'and list[1]:sub(1,1)=='X'then -- job 1494: the pak clip (Beast 'Cannon!') when present, else the other lines
  if sound(clipName(vo.lang,vo.variant,list[1]),vo.lang,false)then list={list[1]}else local r={};for i=2,#list do r[#r+1]=list[i]end;list=r end
  if #list==0 then return false end
 end
  local pick;for _=1,4 do pick=list[math.random(#list)];if pick~=vo.lastPick[cat]or #list==1 then break end end
  local s=sound(clipName(vo.lang,vo.variant,pick),vo.lang,false)
  if not s and vo.variant~='00'and not vo.variant:find('^[BRV]')then s=sound(clipName(vo.lang,'00',pick),vo.lang,false)end
  local parent=prop(e.actor,'Mesh');if not valid(s)or not valid(parent)then return false end
  local token=gs:SpawnSoundAttached(s,parent,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.VOLUME,1,0,nil,nil,true)
  local d=1;pcall(function()d=s:GetPropertyValue('Duration')end);d=math.max(.3,math.min(15,type(d)=='number'and d or 1))
  speaking={token=token,actor=e.actor};nextAt=t+d+M.GAP;vo.spoke=t;vo.lastPick[cat]=pick
  played=played+1;if played<=20 then log('COMPANION_VOICE '..cat..' '..pick..' ('..vo.variant..')')end
  return true
 end
 -- list: live companion entries (dead ones may still be in it for their last line)
 function api.tick(list,t)
  if t<nextAt then
   for _,e in ipairs(list)do if e.voice and e.voice.pending and t-e.voice.pending.t>=M.FRESH then e.voice.pending=nil end end
   return
  end
  local best
  for _,e in ipairs(list)do
   local p=e.voice and e.voice.pending
   if p then
    if t-p.t>=M.FRESH then e.voice.pending=nil
    elseif not best or e.voice.spoke<best.voice.spoke then best=e end
   end
  end
  if best then local p=best.voice.pending;best.voice.pending=nil;pcall(play,best,p.cat,t)end
 end
 function api.reset()nextAt=0;speaking=nil end
 return api
end
return M
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: GokuAFSSJ9 added like GokuAFSSJ8 (comment after the final statement)
-- Claude 2026-11-11 job 1413c GOKU_SSJ12: GokuAFSSJ12 added like GokuAFSSJ9 (comment after the final statement)
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
