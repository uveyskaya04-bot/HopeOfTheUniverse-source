-- Claude 2026-11-07 job 1388 (user): +17 of our songs that were not listed yet (SSJ2 themes, Superman, Gogeta / Vegito fusion, form clips).
-- Claude 2026-11-06 job 1361 (user 21:26): +9 user songs (pool extra) at the end of the list.
-- Claude 2026-11-06 job 1360 (user 21:19): +7 user songs (pool extra) at the end of the list.
-- Claude 2026-11-04 job 742 (user 21:38): every battle theme the VS music list can tick (KameMenu goku_music_picker + settings panel).
-- ids = GokuVisualPreview goku_music_data track ids (pools combat + extra).
local M={}
M.TRACKS={{'random','RASTGELE'},{'M_DaysOfBattle','Days of Battle'},{'M_DreamTagMatch','Dream Tag Match'},{'M_FierceBattle','Fierce Battle'},
 {'M_GokuTestsJiren','Goku Tests Jiren'},{'M_HeroicBattle','Heroic Battle'},{'M_JirenPower','Jiren Power'},{'M_JudgementDay','Judgement Day'},
 {'M_PowerToResist','Power to Resist'},{'M_UnwinnableBattle','Unwinnable Battle'},{'M_VegitoVsZamasu','Vegito vs Zamasu'},
 {'M_SuperSaiyanBlue','Super Saiyan Blue'},{'M_SuperSaiyanRose','Super Saiyan Rose'},{'M_UIvsJiren','UI vs Jiren'},
 {'M_DBZFightingTheme','DBZ Fighting Theme'},{'M_DBBattleTheme2','DB Battle Theme 2'},{'M_SuperDecidingBattle','Super Deciding Battle'},
 {'M_FreezaSaga','Freeza Saga'},{'M_MajinVegetaTheme','Majin Vegeta Theme'},{'M_DBZFightMusic','DBZ Fight Music'},
 {'M_DBZSoundtracks2','DBZ Soundtracks 2'},{'M_SecretPlan','A Secret Plan'},
 -- job 740: the user's own songs (only when chosen here)
 {'X_YoungGirlA','Young Girl A'},{'X_YoungGirlASlowed','Young Girl A (Slowed)'},{'X_LyingFromYou','LP - Lying From You'},{'X_Faint','LP - Faint'},{'X_WhatIveDone','LP - What I\'ve Done'},{'X_OneStepCloser','LP - One Step Closer'},{'X_Crawling','LP - Crawling'},{'X_CastleOfGlass','LP - Castle of Glass'},{'X_HeavyIsTheCrown','LP - Heavy Is the Crown'},
 -- job 1360 (user 21:19): 7 more user songs
 {'X_OrstedVsRudeus','Orsted vs Rudeus (Mushoku Tensei)'},{'X_LordBorosDarkEnergy','Lord Boros - Dark Energy (One Punch Man)'},{'X_ZenitsuTheme','Zenitsu Theme (Demon Slayer)'},{'X_JosephJoestarTheme','Joseph Joestar Theme (JoJo)'},{'X_JotaroTheme','Jotaro Theme (JoJo)'},{'X_JonathanJoestarTheme','Jonathan Joestar Theme (JoJo)'},{'X_Misogi','Misogi (Noragami)'},
 -- job 1361 (user 21:26): 9 more user songs
 {'X_LegendOfMartialArtist','Legend of Martial Artist'},{'X_Mkaliez','Mkaliez'},{'X_LightningFlameDragonRoaring','Lightning Flame Dragon Roaring (Fairy Tail)'},{'X_FairyTailMainTheme','Fairy Tail Theme'},{'X_HaganeNoHakunetsusen','Hagane no Hakunetsusen'},{'X_ThisDayAndNeverAgain','This Day and Never Again'},{'X_TheBattleIsToTheStrong','The Battle is to the Strong'},{'X_EscanorTheme','Escanor Theme (Nanatsu no Taizai)'},{'X_MyBrotherBerserk','My Brother (Berserk)'},
 -- job 1388: our other songs (SSJ2, Superman, fusion, form clips)
 {'M_SSJ2Theme','SSJ2 Theme'},{'M_SSJ2Theme2','SSJ2 Theme 2'},{'M_SupermanMain','Superman Main Theme'},{'M_SupermanLastSon','Superman - Last Son'},{'FU_GogetaEpic','Gogeta Epic Theme'},{'FU_GogetaTheme','Gogeta Theme'},{'FU_NoMoreEpic','Vegito - No More (Epic)'},{'FU_VegitoBlue','Vegito Blue Theme'},{'FU_NoMoreKai','Vegito - No More (Kai)'},{'F_FirstSSJ2','First SSJ2 (donusum)'},{'F_SSJ','SSJ (donusum)'},{'F_SSJ3','SSJ3 (donusum)'},{'F_SSG','SSG (donusum)'},{'F_SSB','SSB (donusum)'},{'F_Rose','Rose (donusum)'},{'F_UI','Ultra Instinct (donusum)'},{'F_MUI','Mastered UI (donusum)'}}
table.remove(M.TRACKS,1) -- 'random' is not a track
M.FILE='Mods/GokuVisualPreview/combat_tracks.txt';M.MODE_FILE='Mods/GokuVisualPreview/combat_tracks_mode.txt'
local function read(path)local ok,f=pcall(io.open,path,'r');if not(ok and f)then return nil end;local t={};for l in f:lines()do local v=l:match('[%w_]+');if v then t[#t+1]=v end end;f:close();return t end
local on={}
local function load()
 on={};local t=read(M.FILE)
 if not t then local old=read('Mods/GokuVisualPreview/combat_track.txt');t=old and old[1]and old[1]~='random'and{old[1]}or{} end -- job 739 single choice
 for _,id in ipairs(t)do on[id]=true end
end
load()
local function save()local ok,f=pcall(io.open,M.FILE,'w');if ok and f then for _,r in ipairs(M.TRACKS)do if on[r[1]]then f:write(r[1]..'\n')end end;f:close()end end
function M.isOn(i)local r=M.TRACKS[i];return r and on[r[1]]==true end
function M.toggle(i)local r=M.TRACKS[i];if r then on[r[1]]=not on[r[1]]or nil;save()end end
function M.clear()on={};save()end
function M.count()local n=0;for _,r in ipairs(M.TRACKS)do if on[r[1]]then n=n+1 end end;return n end
function M.order()local t=read(M.MODE_FILE);return t and t[1]=='order'end
function M.orderToggle()local ok,f=pcall(io.open,M.MODE_FILE,'w');if ok and f then f:write(M.order()and'random'or'order');f:close()end end
function M.label()local n=M.count();return n==0 and'VS MUZIK LISTESI: RASTGELE (HEPSI)'or('VS MUZIK LISTESI: '..n..' SARKI'..(M.order()and' (SIRAYLA)'or''))end
return M
