-- Claude 2026-11-02 (user 20:41/20:44 'ayar ekranini yap, test edelim'): SETTINGS_PANEL v1.
-- Ki menu AYARLAR opens one dark panel over the skill hexagons with tabs. Every existing Ki-menu option (the same toggle rows of
-- main.lua: text / on / flip) plus new ones that had no menu before: Galick impact on the Razul beam, UI/MUI auto dodge on/off and
-- its strength. Owned UMG widgets only, text through FText, clicks by IsPressed polling (no keybinds, no GetText) - the same
-- pattern as blast_fx_picker.lua. Settings are written to the files the features already read.
local M={}
local function valid(o)return o and o:IsValid()end
local panel={shown=false,tab=1,sub=1,tabs={},subs={},rows={},extra={},lang=false} -- job 1366 lang
local X0,Y0,W=-830,-300,1240
local rd=function(path)local f=io.open(path,'r');if not f then return nil end;local a=f:read('*l');local b=f:read('*l');f:close();return a,b end
local wr=function(path,...)local f=io.open(path,'w');if not f then return end;f:write(table.concat({...},'\n'));f:close()end

-- Galick impact on the RAZUL beam (kamehameha_razul.GALICK_HIT, same Lua state)
local GALICK_FILE='Mods/GokuKameMenu/galick_hit.txt'
local function galickOn()local v=rd(GALICK_FILE);return v~='off'end
local function applyGalick()pcall(function()require('kamehameha_razul').GALICK_HIT=galickOn()end)end
applyGalick()

-- UI/MUI auto dodge (GokuVisualPreview goku_instinct reads this file every 2 s)
local DODGE_FILE='Mods/GokuVisualPreview/instinct_settings.txt'
local POWERS={50,75,100,125,150}
local function dodge()local a,b=rd(DODGE_FILE);return a~='off',tonumber(b)or 100 end
local function setDodge(on,p)wr(DODGE_FILE,on and'on'or'off',tostring(p))end

-- Claude 2026-11-03 (user 17:50): MUSIC_MIX + MUSIC_GAIN (GokuVisualPreview goku_music reads both files every 1-2 s)
local MIX_FILE='Mods/GokuVisualPreview/music_mix.txt'
local MIXES={'vanilla','db','list','mixed','cont'} -- job 1388: + list = SADECE LISTE; job 1470 MUSIC_MODE: VANILLA / DRAGON BALL / LISTE / VANILLA + DRAGON BALL (old 'game' = vanilla)
-- job 1487: MIXES + cont = MUZIK: SUREKLI (the VS list all the time)
local MIX_TEXT={vanilla='MUZIK: VANILLA',db='MUZIK: DRAGON BALL',list='MUZIK: LISTE',mixed='MUZIK: VANILLA + DRAGON BALL',cont='MUZIK: SUREKLI'} -- job 1487
-- job 1388 SARKI TEKRARI (GokuVisualPreview goku_music reads it every 1 s): repeat | continue (default / no file = continue)
local REPEAT_FILE='Mods/GokuVisualPreview/music_repeat.txt'
local function musicRepeat()local v=rd(REPEAT_FILE);v=v and v:match('%a+');return v=='repeat'and'repeat'or'continue'end
local function mixMode()local v=rd(MIX_FILE);v=v and v:match('%a+');if v=='game'then v='vanilla'end;return MIX_TEXT[v or'']and v or'mixed'end -- job 1470
local GAIN_FILE='Mods/GokuVisualPreview/music_gain.txt'
local GAINS={0,25,50,75,100,150,200,300,400,500,600,800,1000} -- CLAUDE 2520 MUSIC_GAIN_LOW (user 23.11 15:32 'muzik sesi 1 in altina dusmuyor'): x0 - x10
local function musicGain()local v=tonumber(((rd(GAIN_FILE))or''):match('%d+')or'');return math.max(0,math.min(1000,v or 100))end -- CLAUDE 2520 MUSIC_GAIN_LOW
local function dbsz()local ok,m=pcall(require,'dbsz_avatar');return ok and m or nil end
-- Claude 2026-11-04 job 737 (user 21:00/21:02): DIFFICULTY - everyone except us (player + companions) gets stronger; GokuMod
-- goku_npc_power reads Mods/GokuMod/difficulty.txt every 1.5 s and rescales the live NPCs. No file = MID (the old fixed x100).
local DIFF_FILE='Mods/GokuMod/difficulty.txt'
local DIFFS={'weakling','low','mid','elite','royal','divine','godly','destruction','angel','priest','zeno','toriyama'} -- job 2175 ZORLUK_12: WEAKLING first, 12 levels (cycle wraps after TORIYAMA)
local DIFF_TEXT={weakling='WEAKLING',low='LOW-CLASS WARRIORS',mid='MID-CLASS WARRIORS',elite='ELITE-CLASS WARRIORS',royal='ROYAL BLOODLINE',divine='DIVINE',godly='GODLY',destruction='GOD OF DESTRUCTION',angel='ANGEL',priest='GRAND PRIEST',zeno='ZENO THE OMNI-KING',toriyama='TORIYAMA THE CREATOR'} -- job 2175 ZORLUK_12 (user spelling; DIVINE / GODLY without WARRIORS)
local DIFF_ALIAS={god='destruction',grand='priest',creator='toriyama'} -- job 2174 ZORLUK_11: display-name first words (as goku_npc_power M.ALIAS)
-- Claude 2026-11-23 job 2480 BOSS_X10 (user 12:52 'bosslar 10x kurali opsiyonel olsun'): BOSSLAR x10: ACIK / KAPALI right under ZORLUK
--  (GokuMod goku_npc_power reads Mods/GokuMod/boss_x10.txt with the level, every 0.5 s, and rescales the live bosses both ways). on | off,
--  no file = ACIK (the old rule). Own row, not a SWITCHES entry (presets / TAM keep their meaning); MODU SIFIRLA removes the file.
local BOSS_FILE='Mods/GokuMod/boss_x10.txt' -- CLAUDE 2480 BOSS_X10
local function bossX10()local v=rd(BOSS_FILE);return not((v or''):lower():find('off',1,true))end -- CLAUDE 2480 BOSS_X10
M.bossX10=bossX10 -- CLAUDE 2480 BOSS_X10
local function difficulty()local v=rd(DIFF_FILE);v=v and v:match('%a+');v=v and v:lower();v=v and DIFF_ALIAS[v]or v;return DIFF_TEXT[v or'']and v or'mid'end
-- Claude 2026-11-04 job 739 (user 21:12): VS_TRACK - pick one battle theme that plays in every fight (GokuVisualPreview goku_music reads
-- Mods/GokuVisualPreview/combat_track.txt every 1 s). RASTGELE = the old random pick.
local MusicList=require('goku_music_list') -- job 742: VS music list (tick grid goku_music_picker)
local NEW={
 vsTrack={key='vsTrack',text=function()return MusicList.label()end,on=function()return MusicList.count()>0 end,
  flip=function()require('goku_music_picker').toggle()end},
 musicRepeat={key='musicRepeat',text=function()return musicRepeat()=='repeat'and'SARKI TEKRARI: TEKRARLA'or'SARKI TEKRARI: DEVAM ET'end,on=function()return musicRepeat()=='repeat'end,
  flip=function()wr(REPEAT_FILE,musicRepeat()=='repeat'and'continue'or'repeat')end}, -- job 1388
 difficulty={key='difficulty',text=function()return'ZORLUK: '..DIFF_TEXT[difficulty()]end,on=function()return difficulty()~='weakling'end,
  colors={{R=.85,G=.15,B=.15,A=.95}},
  flip=function()local d=difficulty();local n=DIFFS[1];for i,v in ipairs(DIFFS)do if v==d then n=DIFFS[i%#DIFFS+1]end end;wr(DIFF_FILE,n)end,
  step=function(k)local d=difficulty();local i0=1;for i,v in ipairs(DIFFS)do if v==d then i0=i end end;local j=math.max(1,math.min(#DIFFS,i0+k));if j==i0 then return false end;wr(DIFF_FILE,DIFFS[j]);return true end}, -- CLAUDE 2901 ZORLUK_ARROWS: < / > one level down / up, no wrap
 bossX10={key='bossX10',text=function()return bossX10()and'BOSSLAR x2.5: ACIK'or'BOSSLAR x2.5: KAPALI'end,on=bossX10,file=BOSS_FILE,
  flip=function()wr(BOSS_FILE,bossX10()and'off'or'on')end}, -- CLAUDE 2480 BOSS_X10
 dbsz={key='dbsz',text=function()local m=dbsz();return(m and m.enabled())and'DBSZ ISKELET: ACIK'or'DBSZ ISKELET: KAPALI'end,on=function()local m=dbsz();return m and m.enabled()or false end,
  flip=function()local m=dbsz();if m then m.set(not m.enabled())end end},
 galickHit={key='galickHit',text=function()return galickOn()and'GALICK CARPMA: ACIK'or'GALICK CARPMA: KAPALI'end,on=galickOn,
  flip=function()wr(GALICK_FILE,galickOn()and'off'or'on');applyGalick()end},
 dodge={key='dodge',text=function()return dodge()and'UI/MUI KACINMA: ACIK'or'UI/MUI KACINMA: KAPALI'end,on=function()return(dodge())end,
  flip=function()local on,p=dodge();setDodge(not on,p)end},
 musicMix={key='musicMix',text=function()return MIX_TEXT[mixMode()]end,on=function()return mixMode()~='vanilla'end,
  flip=function()local m=mixMode();local n=MIXES[1];for i,v in ipairs(MIXES)do if v==m then n=MIXES[i%#MIXES+1]end end;wr(MIX_FILE,n)end},
 musicGain={key='musicGain',text=function()return'MUZIK SESI: x'..string.format('%g',musicGain()/100)end,on=function()return musicGain()>0 end, -- CLAUDE 2520
  flip=function()local g=musicGain();local n=GAINS[1];for _,v in ipairs(GAINS)do if v>g then n=v;break end end;wr(GAIN_FILE,tostring(n))end},
 -- Claude 2026-11-05 job 760 PROFILES (user 23:53 '8 yap'): one click sets several options; applied by M.applyProfile below.
 profile={key='profile',text=function()return'PROFIL: '..M.profileName()end,on=function()return true end,colors={{R=.25,G=.7,B=.35,A=.95}},
  flip=function()M.nextProfile()end},
 dodgePower={key='dodgePower',text=function()local _,p=dodge();return'KACINMA GUCU: %'..p end,on=function()return true end,
  flip=function()local on,p=dodge();local n=POWERS[1];for i,v in ipairs(POWERS)do if v==p then n=POWERS[i%#POWERS+1]end end;setDodge(on,n)end},
}
-- Claude 2026-11-05 job 810 STATS (ISTATISTIK tab): read-only rows, re-read from the files every time the panel refreshes.
local function lines(path)local t={};local f=io.open(path,'r');if f then for l in f:lines()do if l:match('%S')then t[#t+1]=l end end;f:close()end;return t end
local function big(n)n=tonumber(n)or 0
 if n>=1e12 then return string.format('%.2e',n)elseif n>=1e9 then return string.format('%.1fB',n/1e9)elseif n>=1e6 then return string.format('%.1fM',n/1e6)elseif n>=1e3 then return string.format('%.1fK',n/1e3)end
 return string.format('%.3g',n)end
local function clockS(t)t=math.floor((tonumber(t)or 0)+.5);return string.format('%d:%02d',math.floor(t/60),t%60)end
local function fstats()local ok,F=pcall(require,'goku_fight');if ok and F.readStats then local ok2,t=pcall(F.readStats);if ok2 then return t end end;return{fights=0,longest=0,damage=0,kills=0}end
local function stat(key,fn)NEW[key]={key=key,readonly=true,text=function()local ok,v=pcall(fn);return ok and v or'-'end,on=function()return true end,colors={{R=.22,G=.3,B=.45,A=.95}},flip=function()end}end
stat('stZenkai',function()local z=tonumber((lines('Mods/GokuMod/zenkai.txt')[1]))or 1;return'ZENKAI: '..#lines('Mods/GokuMod/zenkai_log.txt')..' kez  (x'..big(z)..')'end)
stat('stAch',function()local t=lines('Mods/GokuKameMenu/achievements.txt');local last=t[#t]and t[#t]:match('^(%S+)');return'BASARIM: '..#t..(last and('  (son: '..last..')')or'')end)
stat('stFights',function()local t=fstats();return'DOVUS: '..big(t.fights)..'  /  EN UZUN: '..clockS(t.longest)end)
stat('stDamage',function()return'TOPLAM HASAR: '..big(fstats().damage)end)
-- Claude 2026-11-22 job 2215 MERHAMET_GAIN (user: 'kac guc kazandigimi gostersin' + 'mevcut gucun ne kadari merhametten geliyor'): n spared, +n % (additive
--  x(1 + 0.01 n), float guard 1e12 = goku_mercy_spare), the power that bonus adds now G = P x (f - 1) / f and the share of the current
--  power G / P = 0.01 n / (1 + 0.01 n) (independent of P), P = goku_tempo playerPR (the player's GUC of the target card / power bar /
--  scouter: sqrt(max health x best damage); the bonus multiplies health and damage, so P carries it once). Unknown P -> '?'. Numbers
--  like ISTATISTIK (big); share 1 decimal. Lines are built in the shown language (TR / EN), so goku_lang needs no pattern for them.
function M.mercyGain()
 local n=tonumber(((lines('Mods/GokuMod/mercy_power.txt')[1])or''):match('%d+'))or 0;local f=math.min(1e12,1+.01*n);local share=(f-1)/f*100
 if n<=0 then return n,0,nil,0 end
 local pr;pcall(function()local Tm=package.loaded['goku_tempo'];if Tm and type(Tm.playerPR)=='function'then pr=Tm.playerPR()end end)
 pr=tonumber(pr);if not(pr and pr==pr and pr>0 and pr<math.huge)then return n,nil,nil,share end
 local g=pr*((f-1)/f);if not(g==g and g<math.huge)then return n,nil,pr,share end;return n,g,pr,share
end
function M.mercyNum(g)if g==nil then return'?'end;return big(g)end
local function mcEN()local lg=rawget(_G,'GokuLang');local ok,v=pcall(function()return lg~=nil and lg.enabled()end);return ok and v==true end
-- 3 short lines for the info box (en = English)
function M.mercyLines(en)
 local n,g,pr,share=M.mercyGain();local sh=string.format('%.1f',share or 0)
 if en then return{string.format('   Spared:          %d (+%d %%)',n,n),'   Power gained:    +'..M.mercyNum(g)..'   |   Current power: '..M.mercyNum(pr),'   '..sh..'% of your power comes from mercy'}end
 return{string.format('   Affedilen:       %d kisi (+%%%d)',n,n),'   Kazanilan guc:   +'..M.mercyNum(g)..'   |   Mevcut guc: '..M.mercyNum(pr),'   Gucunun %'..sh.."'si merhametten geliyor"}
end
stat('stMercy',function()local n,g,pr,share=M.mercyGain();local sh=string.format('%.1f',share or 0)
 if mcEN()then return string.format('MERCY: %d spared (+%d %%) = +',n,n)..M.mercyNum(g)..' power, '..sh..'% of your power'end
 return'MERHAMET: '..n..' kisi (+%'..n..') = +'..M.mercyNum(g)..' guc, gucunun %'..sh.."'si"end) -- job 2213 (per save) / 2215 gain
stat('stKills',function()return'YENILEN DUSMAN: '..big(fstats().kills)end)
stat('stBalls',function()local held=tonumber((lines('Mods/GokuMod/dragonballs.txt')[1]))or 0;return'EJDER TOPU: '..held..'/7  /  DILEK: '..#lines('Mods/GokuMod/wish_log.txt')end)
stat('stArmor',function()local t={};for _,l in ipairs(lines('Mods/GokuMod/armor_boost.txt'))do local slot,f=l:match('^(%a+)%s+%S+%s+([%d%.eE%+%-]+)');if slot and tonumber(f)and tonumber(f)~=1 then t[#t+1]=slot:sub(1,1)..' x'..big(tonumber(f))end end
 return'ZIRH GUCU: '..(#t>0 and table.concat(t,' ',1,math.min(#t,4))or'-')end)
-- radar toggle (GokuKameMenu goku_radar reads Mods/GokuKameMenu/radar.txt every 2 s)
local RADAR_FILE='Mods/GokuKameMenu/radar.txt'
local function radarOn()local v=rd(RADAR_FILE);return not((v or''):lower():match('off'))end
-- CLAUDE 2440 SHELF_CLEAN (user 23.11 02:09): RAKIP KACMA row removed (goku_world_kame moved out; the row was not on any tab)
NEW.radar={key='radar',text=function()return radarOn()and'EJDER RADARI: ACIK'or'EJDER RADARI: KAPALI'end,on=radarOn,flip=function()wr(RADAR_FILE,radarOn()and'off'or'on')end}
-- job 860 POWER_EXTRAS: one stats row from GokuMod (Mods/GokuMod/passive_live.txt) and one OYNANIS switch for all power systems
stat('stPassive',function()local t=lines('Mods/GokuMod/passive_live.txt');if #t==0 then return'PASIF: -'end;local ex=(t[3]or''):gsub('^EK GUC: ','');return(t[1]or'PASIF: -')..'  |  '..ex end)
local PX_KEYS={'passives','daynight'} -- job 1210: kaioken shelved (opt-in), never written by this row; -- job 1120: shockwave shelved (opt-in), never written by this row; -- job 861: Majin removed, enemyform shelved (opt-in file only)
local function pxOn()local v=rd('Mods/GokuMod/fun_passives.txt');return not((v or''):lower():match('off'))end
NEW.pxAll={key='pxAll',text=function()return pxOn()and'GUC SISTEMLERI: ACIK'or'GUC SISTEMLERI: KAPALI'end,on=pxOn,flip=function()local v=pxOn()and'off'or'on';for _,k in ipairs(PX_KEYS)do wr('Mods/GokuMod/fun_'..k..'.txt',v)end end}
-- job 870 TARGET_HUD (user 16:38): lock-on card and power comparison bar switches (goku_target_hud reads them every 2 s)
local CARD_FILE,BAR_FILE='Mods/GokuKameMenu/target_card.txt','Mods/GokuKameMenu/power_bar.txt'
local function cardOn()local v=rd(CARD_FILE);return((v or''):lower():match('^%s*on'))~=nil end -- job 1120: shelved, opt-in
local function barOn()local v=rd(BAR_FILE);return not((v or''):lower():match('off'))end
NEW.targetCard={key='targetCard',text=function()return cardOn()and'KILIT KARTI: ACIK'or'KILIT KARTI: KAPALI'end,on=cardOn,flip=function()wr(CARD_FILE,cardOn()and'off'or'on')end}
NEW.powerBar={key='powerBar',text=function()return barOn()and'GUC KARSILASTIRMA: ACIK'or'GUC KARSILASTIRMA: KAPALI'end,on=barOn,flip=function()wr(BAR_FILE,barOn()and'off'or'on')end}
-- job 980 (fork W, user 16:28): EK REPLIKLER (more SZ battle lines, VisualPreview goku_voice_more) and KARAKTER DIYALOGLARI (GokuMod goku_char_dialog)
local XL_FILE,DLG_FILE='Mods/GokuVisualPreview/extra_lines.txt','Mods/GokuVisualPreview/char_dialog.txt'
local function xlOn()local v=rd(XL_FILE);return not((v or''):lower():match('off'))end
local function dlgOn()local v=rd(DLG_FILE);return not((v or''):lower():match('off'))end
NEW.xlines={key='xlines',text=function()return xlOn()and'EK REPLIKLER: ACIK'or'EK REPLIKLER: KAPALI'end,on=xlOn,flip=function()wr(XL_FILE,xlOn()and'off'or'on')end}
NEW.cdialog={key='cdialog',text=function()return dlgOn()and'KARAKTER DIYALOGLARI: ACIK'or'KARAKTER DIYALOGLARI: KAPALI'end,on=dlgOn,flip=function()wr(DLG_FILE,dlgOn()and'off'or'on')end}
-- Claude 2026-11-05 job 1003 SETTINGS_GROUPS (user 16:50 '4 yap'): every feature switch file of today's packs gets a row, and OYNANIS
-- is split into sub-tabs HAZIR / DOVUS / YETENEK / DUNYA / GORSEL / SES / YOLDAS. Every older row and its file stay as they were.
-- HAZIR AYAR: HAFIF switches the heavy extras off (replay recording, battle damage, afterimage copies, extra voices, character dialogue,
-- power bar, day/night, environment destruction); TAM switches every row of these sub-tabs on. Shelved opt-in features (hidden forms,
-- enemy transformation, scouter) are never touched. job 1120 (user 21:53): also shelved and never touched by presets: ki shockwave,
-- rival flee/taunt reactions + power taunts (taunts.txt), fan line texts, lock-on card, rush attacks (rush.txt), Saiyan pride (fun_pride.txt). job 1150 (user 22:13): also shelved, never touched by presets / reset: Genkidama,
-- Solar Flare, finisher, counter (combat_*.txt opt-in), beam steering (combat_steer.txt), fight replay (u_replay.txt).
local SWINFO={}
local SWITCHES={}
local function sw(key,label,file,info)
 local function isOn()local v=rd(file);return not((v or''):lower():match('off'))end
 NEW[key]={key=key,text=function()return label..': '..(isOn()and'ACIK'or'KAPALI')end,on=isOn,flip=function()wr(file,isOn()and'off'or'on')end,file=file}
 SWINFO[key]=info;SWITCHES[#SWITCHES+1]=key
end
local GM,GK='Mods/GokuMod/','Mods/GokuKameMenu/'
-- CLAUDE 2440 SHELF_CLEAN (user 23.11 02:09): RUSH KAMERASI row removed (rush attacks shelved, goku_rush_cam moved out)
-- job 1332 (user 11:47): CAULIFLA VUCUT Thick / Base (Mods/GokuMod/caulifla_body.txt, default thick); applies live, Pride Trooper always vanilla
-- Claude 2026-11-07 job 1366 MOD_ENGLISH (user: 'Ayarlardan TR/EN secimi'): DIL: TURKCE / ENGLISH - mod UI texts in Turkish
-- or English (Mods/GokuMod/language.txt = tr | en, goku_lang in all three Lua states). Default TURKCE (no file).
local function langMod()local ok,m=pcall(require,'goku_lang');return ok and type(m)=='table'and m or nil end
NEW.language={key='language',text=function()local m=langMod();return(m and m.enabled())and'DIL: ENGLISH'or'DIL: TURKCE'end,
 on=function()local m=langMod();return m~=nil and m.enabled()end,colors={{R=.25,G=.55,B=.9,A=.95}},
 flip=function()local m=langMod();if m then m.set(not m.enabled())end end,file='Mods/GokuMod/language.txt'}
SWINFO.language='Mod yazilari: Turkce ya da Ingilizce. Menuler bir sonraki acilista, yeni yazilar hemen degisir.'
-- Claude 2026-11-22 job 2360 CAULIFLA_BASE_ONLY (user 18:22): the CAULIFLA VUCUT: THICK / BASE row is removed; Caulifla always uses the BASE body.
-- Claude 2026-11-20 job 1822 GOKU_ALTBODY (user 20.11 'bunu da cauiflla gibi yapicagiz (2 vucut secenegi)', 'toriyama revamp yazmasin, alternatif yazsa yeter'):
--  GOKU VUCUT NORMAL / ALTERNATIF (Mods/GokuMod/goku_body.txt = alt | normal, default NORMAL); applies live (GokuVisualPreview goku_altbody.lua).
--  Test build: only the SSJ form with the Original costume uses the alternative body; every other form keeps the normal body.
local GB_FILE=GM..'goku_body.txt'
-- Claude 2026-11-20 job 1831 GOKU_ALTBODY2: the row cycles NORMAL > ALTERNATIF - ORIJINAL GI > YARISI YIRTIK > TAMAMEN YIRTIK (goku_body.txt = normal | alt_gi | alt | alt_ciplak)
-- Claude 2026-11-20 job 1899 GOKU_ALTBODY_F2 (user: '... F2'deki kostum menusunde ... o 3 kostumu secelim demek istemistim, ayarlar menusunden degil'):
--  the row is only NORMAL / ALTERNATIF again; the 3 costumes are picked in the F2 costume menu (GokuMod goku_altbody_menu.lua). ALTERNATIF writes the
--  last alt costume (Mods/GokuMod/goku_altbody_costume.txt, written by F2; default alt_gi), NORMAL writes normal (the memory file is kept).
local GB_ALT={alt_gi=true,alt=true,alt_yarim=true,alt_ciplak=true}
local GB_MEM=GM..'goku_altbody_costume.txt'
local function gbWord(p)return((rd(p)or''):lower():match('^%s*([%w_]+)'))end
local function gbAlt()return GB_ALT[gbWord(GB_FILE)or'normal']==true end
NEW.gokuBody={key='gokuBody',text=function()return gbAlt()and'GOKU VUCUT: ALTERNATIF'or'GOKU VUCUT: NORMAL'end,on=gbAlt,flip=function()if gbAlt()then wr(GB_FILE,'normal')else local m=gbWord(GB_MEM);wr(GB_FILE,GB_ALT[m or'']and m or'alt_gi')end end,file=GB_FILE}
-- DOVUS
sw('swPassives','FORM PASIFLERI',GM..'fun_passives.txt','Her formun kendi pasifi (Goku UI kacis hasari, Gohan Beast saldiri hizi, Trunks kritik, Gogeta/Vegito fuzyon gucu).')
-- Claude 2026-11-18 job 1539 FORM_MASTERY (test phase): GokuMod goku_form_mastery reads Mods/GokuMod/form_mastery_mode.txt every 2 s
--sw('swFormMastery','FORM USTALIGI',GM..'form_mastery_mode.txt',...) -- job 1650: no longer a switch (see below)
-- Claude 2026-11-19 job 1650 MASTERY_ALWAYS_ON (user 19.11: 'form ustaligini acip kapatmaya gerek yok'): FORM USTALIGI is an info-only row
--  (no ACIK / KAPALI, a click does nothing, not in SWITCHES / presets / MODU SIFIRLA); GokuMod goku_form_mastery no longer reads
--  form_mastery_mode.txt. The description: always on, 5 / 10 min levels, mastered + 5 min, lock-on x1.25; the per-hero list is added at
--  runtime (M.INFO_EXTRA) for the hero you play only, so the box never overflows.
NEW.swFormMastery={key='swFormMastery',readonly=true,text=function()return'FORM USTALIGI'end,on=function()return true end}
SWINFO.swFormMastery="Canon formlar kristal / orb seviyesiyle degil USTALIKLA acilir (her zaman acik).\nHer kahramanin kendi ustaligi var. Base bastan acik; Goku, Vegeta ve Gohan'da SSJ, Base formunda 20 dk gecirince acilir (diger kahramanlarda SSJ bastan acik).\nAsama sureleri (A1>A2 / A2>A3 / A3>A4): GOD dahil (SSJ, SSJ2, SSJ3, SSJ4, GOD, Gohan ULTIMATE) 10 / 15 / 20 dk; GOD sonrasi (BLUE, ROSE, SSB EVOLVED, UI, MUI, ULTRA EGO, BEAST) 12.5 / 18.75 / 25 dk.\n3 asamali formlar (ULTRA EGO) ilk iki adimi kullanir.\nSon asama = USTA; siradaki form, usta formda 20 dk daha gecirince acilir.\nKilitli hedef varken (lock-on) ustalik suresi x1.15 hizli sayilir.\nHer asamanin kendi carpani ve ki tuketimi var (yarisina indirildi, sarj ederken yok).\nKi biterse Base'e donersin; ki %25 olunca tekrar donusebilirsin.\nShenron 1. dilek: bu formun ustaligi +1 asama (usta formda 20 dk bekleme biter).\nMUI A4 odulu: tum formlarda %75 UI kacinma.\nVegeta: BASE'den SSJ4'e kadar butun ustalik sureleri yarim.\nGoku Black canon formlari: BASE, SSJ, ROSE (SSJ2 / SSJ3 non canon).Gogeta / Vegito: Goku'nun ustaligi. Kefla: Caulifla'nin ustaligi.\nBroly: IKARI (500) ve SSJ (1257) kristalle acilir; SSJ ustaligi Goku gibi (x Ikari tavani x50 milyon); FULL POWER SSJ, SSJ ustaligi bitince acilir."
-- job 1539 NON_CANON (user 21:59): default KAPALI = no file; 'on' = ACIK (GokuMod goku_form_mastery reads it every 2 s; canon lists in goku_canon_forms.lua)
do local NCF=GM..'noncanon_forms.txt';local NC_WARN='Formlar oyunun rekabetini bozacak kadar gucludur, oyunu bitirdikten sonra acmaniz siddetle onerilir!!!' -- job 1539b (user 22:15; mod texts are ASCII, the font has no Turkish letters)
local function ncOn()return((rd(NCF)or''):lower():match('^%s*on'))~=nil end
 -- Claude 2026-11-19 job 1657 NC_GATE (user-approved): locked until GOKU's MUI is mastered (GokuMod goku_form_mastery writes
 --  Mods/GokuMod/noncanon_unlocked.txt = 1 / 0; no file = locked); while locked the row shows KILITLI and a click only shows a toast
 local NCU=GM..'noncanon_unlocked.txt'
 local function ncUnlocked()return((rd(NCU)or''):match('^%s*1'))~=nil end
 M.ncUnlocked=ncUnlocked
 NEW.nonCanon={key='nonCanon',text=function()if not ncUnlocked()then return'NON CANON FORMS: KILITLI (MUI ustaligi gerekli)'end;return'NON CANON FORMS: '..(ncOn()and'ACIK'or'KAPALI')end,on=function()return ncUnlocked()and ncOn()end,
  inactive=function()if not ncUnlocked()then return'Goku MUI ustaligi (A4/4) gerekli'end end,
  flip=function()if not ncUnlocked()then pcall(function()local t=io.open(GK..'toast.txt','a');if t then t:write('NON CANON FORMS KILITLI: once Goku MUI ustaligini tamamla (A4/4)|1,.45,.3|4\n');t:close()end end);return end
  local was=ncOn();wr(NCF,was and'off'or'on')
  if not was then pcall(function()local t=io.open(GK..'toast.txt','a');if t then t:write(NC_WARN..'|1,.35,.25|8\n');t:close()end end)end end,file=NCF} -- job 1539b: warning toast when switched ON
 SWINFO.nonCanon="Formlar oyunun rekabetini bozacak kadar gucludur, oyunu bitirdikten sonra acmaniz siddetle onerilir!!!\n\nKAPALI (varsayilan): canon olmayan formlar gizlenir ve kullanilamaz.\nACIK: hepsi gorunur ve hemen acik (ustalik / orb gerekmez).\nDegisiklik form tekerleginin bir sonraki acilisinda gecerli olur.\nKILITLI: Goku MUI ustaligi tamamlanana (A4/4) kadar acilamaz." -- job 1592; job 1657 NC_GATE line: warning + OFF / ON lines; the non-canon form list is added at runtime (M.INFO_EXTRA)
end
-- job 1210 (user 22:46): KAIOKEN shelved (opt-in Mods/GokuMod/fun_kaioken.txt = on, key from kaioken_key.txt); row removed. T = form menu.
-- job 1120 (user 21:53): KI SOK DALGASI shelved (fun_shockwave.txt = on to use it); row removed
--sw('swShockwave','KI SOK DALGASI',GM..'fun_shockwave.txt','Formdan cikinca ya da Zenkai alinca 20 m icindeki rakipler savrulur.')
sw('swDaynight','GECE / DOLUNAY',GM..'fun_daynight.txt','Gece +%10 hasar; her 3. gece dolunay.') -- job 1481: Oozaru off
sw('swZenkai','ZENKAI',GM..'fun_zenkai.txt','Cani %20 altina dusup tamamen iyilesince kalici +%25 guc.')
-- Claude 2026-11-19 job 1656 FORM_TIMER (user: 'ustalik sayaclarini dinamik hale getir'): GokuMod goku_form_mastery reads Mods/GokuMod/form_timer.txt (2 s)
--[[job 1659 HUD_OFF: FORM SAYACI row removed (user: the countdown belongs only in the T wheel hover / card notes)]] --sw('swFormTimer','FORM SAYACI',GM..'form_timer.txt','ACIK (varsayilan): donusmusken ekranin sol ortasinda o formun ustalik geri sayimi (SSJ2 A2/4 03:47; usta formda USTA - SSJ3: 04:12), saniyede bir guncellenir. Kilitli hedefte x1.15 hizli sayar, oyun duraklayinca durur.')
sw('swQuickform','HIZLI FORM GECISI (Z)',GM..'fun_quickform.txt','Z: ayni karakterde son iki form arasinda gecis (F1 menusuyle ayni kurallar). Tus: Mods/GokuMod/quick_form_key.txt.') -- job 1135
sw('swCombo','KOMBO SAYACI',GK..'combo_counter.txt','DBSZ tarzi kombo sayaci: ekranin sag ortasinda vurus sayisi (12 VURUS) ve zincirin toplam hasari.\n\nSon vurustan 1.75 sn sonra zincir biter, sayac solar.\nSayilanlar: yakin dovus, yumruk firlatma, rush, ki blast ve isin; isin hedef basina 0.25 sn\'de bir vurus sayilir.\nSadece gosterir, hasari degistirmez.') -- job 1437b COMBO_GUARD (OYNANIS > DOVUS)
-- Claude 2026-11-13 job 1444 STUN_GUARD / NPC_PUNCH (GokuKameMenu goku_cs_punch incoming hits, 1 s file cache, default ACIK)
sw('stunImmune','ZAYIF RAKIP SERSEMLETEMEZ',GK..'stun_immune.txt',"Zayif rakiplerin seni sersemletmesini engeller.\n\n   ACIK: gucu seninkinin %10'u ya da altindaki rakipler hasar verir ama seni sersemletemez (varsayilan)\n   KAPALI: eski davranis\n\nSersemletme yok: vurus tepkisi, sendeleme, yere dusurme, firlatma ve gard kirma olmaz.\nDogal NPC'ler ve Numpad 3 rakipleri icin gecerli. Guc = can x hasar, YUMRUK GUCU satirlarindaki gibi.")
sw('flightGuard','UCUSTA VURULUNCA DUSMEME',GK..'flight_hit_guard.txt',"Ucarken senden zayif bir rakip vurunca ucusun kesilmez.\n\n   ACIK: vurus tepkisinden hemen sonra ucmaya devam edersin (varsayilan)\n   KAPALI: oyunun kendi davranisi\n\nDogal NPC'ler ve Numpad 3 rakipleri icin gecerli; senden guclu rakiplerde oyunun kendi tepkisi kalir.\nNumpad 3 rakiplerinin firlatma / yere cakma hamleleri ucarken seni hic ucustan dusurmez.") -- job 1484 FLIGHT_GUARD
--[[job 1710: replaced below]] --sw('npcPunch','NPC YUMRUK GUCU',GK..'npc_punch_power.txt',"ACIK (varsayilan): seni vuran her NPC (dogal NPC'ler ve Numpad 3 rakipleri) seni gucune gore iter, YUMRUK GUCU gibi: esit guc ~3 m, cok daha guclu rakip seni havaya firlatir (en fazla 60 m, buyuk firlatmada indigin yerde krater), zayif rakip zar zor iter, gucunun %10'u ya da altindaki hic itmez. Agir vurus daha uzak, ki / isin ve bloklu vurus daha kisa. Haritanin altina dusersen firlatildigin yere geri konursun. KAPALI: sadece oyunun kendi itisi.")
sw('npcPunch','NPC YUMRUK GUCU',GK..'npc_punch_power.txt',"Seni vuran NPC'nin yumrugu senin yumrugunla ayni kurallari kullanir.\n\n   ACIK: YUMRUK GUCU sekmesindeki tum ayarlar ona da gecerli (varsayilan)\n   KAPALI: sadece oyunun kendi itisi\n\nDogal NPC'ler ve Numpad 3 rakipleri icin gecerli.\nKademe, NPC'nin gucunun senin gucune oranindan gelir: esit guc = senin kademen, elle secilen kademe tavandir.\nKrater, vurus ve carpma efektleri, vurus duraklamasi, yavas cekim / zaman durmasi ve inis sesi ayni.\nYon: nisangah yerine kameranin baktigi yonun tam tersine firlarsin; yerdeyken yere dogru degil.\nSilinmez, yorungeye atilmazsin, uzaga firlarsin; alan hasari yok, hasar oyunun ve ZORLUK ayarinin.\nKi ve isin vuruslari yumruk sayilmaz. Gucunun %10'u ya da altindaki rakipleri ZAYIF RAKIP SERSEMLETEMEZ durdurur.") -- job 1710 NPC_SAME_PUNCH (was job 1444: own power-ratio push)
sw('swGameGuard','OYUN GUNCELLEME KONTROLU',GK..'game_guard.txt','Oyun guncellemelerine karsi koruma.\n\nOyun acilinca modun kullandigi oyun parcalarini ve oyunun surumunu kontrol eder.\nKontrol edilenler: oyuncu sinifi, can / ki / hasar degerleri, HUD, menu, mod paketleri.\nBir parca bulunamazsa ekranda uyari cikar ve sadece etkilenen ozellik kapanir: form degisimi, can bari esitleme ya da HUD ekleri.\nSilinen bir kahraman paketi sadece loga yazilir.\nDegisiklik bir sonraki oyun acilisinda gecerli.') -- job 1437b COMBO_GUARD (OYNANIS > HAZIR)
-- YETENEK (GokuKameMenu combat skills)
-- job 1150 (user 22:13): shelved (combat/u file = on to use it); row removed
--sw('swGenkidama','GENKIDAMA (Alt+1)',GK..'combat_genkidama.txt','Basili tut: kure buyur, birak: kilitli rakibe atar.')
-- job 1150 (user 22:13): shelved (combat/u file = on to use it); row removed
--sw('swSolarflare','SOLAR FLARE (Alt+2)',GK..'combat_solarflare.txt','Yakindaki rakipleri 4 s kor eder ve yavaslatir.')
-- job 1150 (user 22:13): shelved (combat/u file = on to use it); row removed
--sw('swFinisher','BITIRICI (Alt+3)',GK..'combat_finisher.txt','Rakibin cani %10 altinda: forma ozel bitirici hareket.')
-- job 1150 (user 22:13): shelved (combat/u file = on to use it); row removed
--sw('swCounter','KARSI SALDIRI (Alt+4)',GK..'combat_counter.txt','Kacistan sonra 1.2 s icinde rakibin arkasina gecip vurur.')
sw('swAfterimage','AFTERIMAGE',GK..'combat_afterimage.txt','Kacinca geride 2 s kalan kopya; rakipler ona saldirir.')
sw('swKicharge','KI SARJ BONUSU',GK..'combat_kicharge.txt','Ki barini tam doldurunca sonraki saldiri x2.')
-- job 1150 (user 22:13): shelved (combat/u file = on to use it); row removed
--sw('swSteer','ISIN YONLENDIRME',GK..'combat_steer.txt','Isin atarken fareyle yon verilir.')
-- DUNYA
sw('swTransmission','ANLIK ISINLANMA (Ctrl+1)',GM..'fun_transmission.txt','Kilitli dusmanin arkasina / yanina isinlanir (kilit yoksa: Kilitli hedef yok).')
-- job 1506: removed (user) -- sw('swNimbus','UCAN BULUT (Ctrl+2)',GM..'fun_nimbus.txt','Ayaginin altinda bulut, 2.5x hiz.')
-- job 1506: removed (user) -- sw('swCapsule','KAPSUL (Ctrl+3)',GM..'fun_capsule.txt','3 dakikalik dinlenme alani: can ve ki yavasca dolar.')
sw('swTreasure','RADARDA HAZINE',GM..'fun_treasure.txt','Nadir kostum parcasi (kalici +%3 guc) ve senzu radarda.')
-- CLAUDE 2553 RADAR_NOTICES (user 23.11 18:47 'radar bildirimlerini kapatma secenegi gelsin'): OYNANIS > DUNYA, under EJDER RADARI.
--  Mods/GokuKameMenu/radar_notices.txt (on | off, no file = on), read by goku_toast (M.radarNotices) for the radar object notices.
sw('radarNotices','RADAR BILDIRIMLERI',GK..'radar_notices.txt','Ejder radarindaki nesneler icin cikan bildirimler: ejder toplari, senzu, kostum parcasi, ejderha ve Shenron odulu mesafesi.\n\n   ACIK: bildirim cikar (varsayilan)\n   KAPALI: bildirim yok; radar ve nesneler yine calisir') -- CLAUDE 2553
sw('swSenzu','SENZU FASULYESI',GM..'fun_senzu.txt','Haritada 30 dk\'da bir senzu; H ile ye.')
sw('swQuestboard','RAKIP PANOSU (N)',GK..'quest_board.txt','N: haritadaki en guclu 5 rakip (guc, mesafe). Listedeki birini yen = odul: senzu ya da kalici +%1 guc.') -- job 1150
sw('swDragonballs','EJDER TOPLARI',GM..'fun_dragonballs.txt','7 ejder topu ve Shenron dilekleri.')
-- CLAUDE 2440 SHELF_CLEAN (user 23.11 02:09): ACILISTA KAHRAMAN SECIMI switch removed (GokuMod hero select code removed in job 2441)
-- GORSEL
sw('swPaint','KOSTUM BOYAMA (Ctrl+F2)',GM..'u_paint.txt','Kostum boyama; KAPALI iken tum boyalar orijinale doner.')
-- CLAUDE 2997 COSTUME_TEST_OFF (user 26.11 21:33 'test icin butun kostumler acik vardi kapat onu'): KOSTUM KILIDI row (KAPALI = all costumes open, test) removed; the lock is always on (goku_costume_lock)
-- job 1402b (user 23:09): battle damage removed (hidden switch Mods/GokuMod/battle_damage_enable.txt = on); row removed
--sw('swBattledamage','DOVUS YARALARI',GM..'fun_battledamage.txt','Uzun dovuslerden sonra kostumde iz; senzu / kapsul duzeltir.')
-- job 1120: UNLU REPLIK YAZILARI shelved (fun_fanlines.txt = on); row removed
--sw('swFanlines','UNLU REPLIK YAZILARI',GM..'fun_fanlines.txt','Belli anlarda ekranda unlu replikler (ilk SSJ, KAKAROT!!! ...).')
sw('swFaststart','HIZLI ACILIS','Mods/GokuVisualPreview/fast_start.txt','Oyunun acilis suresi.\n\n   ACIK: acilista sadece son oynadigin kahraman yuklenir, digerleri ilk seciste; oyun daha hizli acilir (varsayilan)\n   KAPALI: tum karakterler acilista yuklenir') -- job 1040
sw('swKeyguide','TUS REHBERI (Ctrl+F1)',GK..'key_guide.txt','Ctrl+F1: tum mod tuslarini gosteren rehber.')
-- YOLDAS
sw('swLoyalty','YOLDAS SADAKATI',GM..'u_loyalty.txt','Birlikte dovustukce yoldas seviye atlar; Alt+Numpad1/2 komutlari.')
sw('swCommands','YOLDAS KOMUTLARI (Numpad 7)',GM..'fun_commands.txt','Bekle / saldir / beni koru komutlari.')
sw('swRage','YOLDAS OFKESI',GM..'fun_rage.txt','Yoldas agir yara alinca ofkelenip guclenir.')
sw('swCover','YOLDAS KORUMA',GM..'fun_cover.txt','Canin azalinca yoldas onune gecer.')
sw('swSets','KOSTUM SETLERI',GM..'u_sets.txt','Ayni serinin 2 parcasi +%5, 3 parcasi +%12 guc.')
sw('swWeighted','AGIRLIKLI KIYAFET (Shift+F10)',GM..'u_weighted.txt','Giyerken yavas, cikarinca kisa hiz + guc bonusu.')
sw('swChamber','ZAMAN ODASI (Shift+F11)',GM..'u_chamber.txt','Dovus disi: dunya yavaslar, mankene vurdukca kalici guc.')
-- job 1150 (user 22:13): shelved (combat/u file = on to use it); row removed
--sw('swReplay','DOVUS TEKRARI (Shift+F12)',GM..'u_replay.txt','Son buyuk dovusun en iyi 10 s\'si kaydedilir (fotograf modunda izlenir).')
sw('swDummy','ANTRENMAN MANKENI (Numpad 8)',GM..'fun_dummy.txt','Numpad 8 ile 8 m onune manken.')
-- Claude 2026-11-11 job 1414b COMPANION_AI: RAKIP AI: AKILLI / ESKI (GokuMod goku_companion_ai reads Mods/GokuMod/companion_ai.txt =
--  smart | classic every 1 s; no file = AKILLI)
local AI_FILE=GM..'companion_ai.txt'
local function aiSmart()return not(((rd(AI_FILE))or''):lower():match('classic'))end
NEW.rivalAI={key='rivalAI',text=function()return aiSmart()and'RAKIP AI: AKILLI'or'RAKIP AI: ESKI'end,on=aiSmart,flip=function()wr(AI_FILE,aiSmart()and'classic'or'smart')end,file=AI_FILE}
SWINFO.rivalAI="Numpad 3 rakiplerinin (ve idman partnerinin) yapay zekasi.\n\n   AKILLI: canli bir VS gibi dovusur\n   ESKI: bu guncellemeden onceki yapay zeka, saldirganlik x5\n\nAKILLI savunma: isinina blok yapar ya da arkana isinlanip karsi saldiri yapar; kombolarini bloklar, 4 vurus ust uste yerse arkana gecer.\nAKILLI saldiri: yakinda 2-6 vuruslu seriler ve kisa molalar; en az 6 m uzaktan isin, arada kendi dostu varsa atmaz; yakinken sarjini bozmaya gelir.\nKi biterse geri cekilip ki doldurur; canin %25'in altindayken bitirici dener.\nSen ucarken o da ucar, yerdeyken yere iner; yerdeki rakibe ust uste vurmaz.\nTepki suresi ve sanslar Numpad 3 ZORLUK ile artar: KOLAY yavas ve hatali, EFSANE cok iyi.\nIki modda da duz vuruslar tam hasar, isinlar %90 daha az hasar verir."
-- Claude 2026-11-12 job 1422b COMPANION_AI2: RAKIP DONUSUMU (Mods/GokuMod/companion_rivalform.txt) and G ISINLANMA (Mods/GokuMod/
--  companion_gteleport.txt), on | off, no file = ACIK; GokuMod goku_companion_ai reads them every 1 s
local RF_FILE,GT_FILE=GM..'companion_rivalform.txt',GM..'companion_gteleport.txt'
local function rfOn()return not(((rd(RF_FILE))or''):lower():match('off'))end
local function gtOn()return not(((rd(GT_FILE))or''):lower():match('off'))end
NEW.rivalForm={key='rivalForm',text=function()return rfOn()and'RAKIP DONUSUMU: ACIK'or'RAKIP DONUSUMU: KAPALI'end,on=rfOn,flip=function()wr(RF_FILE,rfOn()and'off'or'on')end,file=RF_FILE}
NEW.gTeleport={key='gTeleport',text=function()return gtOn()and'G ISINLANMA: ACIK'or'G ISINLANMA: KAPALI'end,on=gtOn,flip=function()wr(GT_FILE,gtOn()and'off'or'on')end,file=GT_FILE}
do -- Claude 2026-11-13 job 1455 GUC DENGESI (job 1456: row no longer listed, Numpad 3 panel has it; MODU SIFIRLA below still resets the file) (Mods/GokuMod/companion_balance.txt: brutal | long | long2 | rival, no file = ACIMASIZ; goku_companion_ai, 1 s)
 local BF=GM..'companion_balance.txt';local MODES={'brutal','long','long2','rival'}
 local TXT={brutal='GUC DENGESI: ACIMASIZ',long='GUC DENGESI: UZUN DOVUS (RAKIP)',long2='GUC DENGESI: UZUN DOVUS (IKI TARAF)',rival='GUC DENGESI: REKABET'}
 local function cur()local v=((rd(BF))or''):lower():match('^%s*(%S*)')or'';return TXT[v]and v or'brutal'end
 NEW.rivalBalance={key='rivalBalance',text=function()return TXT[cur()]end,on=function()return cur()~='brutal'end,flip=function()local c=cur();local n=MODES[1];for i,m in ipairs(MODES)do if m==c then n=MODES[i%#MODES+1]end end;wr(BF,n)end,file=BF}
 SWINFO.rivalBalance="Numpad 3 rakibiyle dovusun dengesi. ACIMASIZ (varsayilan): normal hasar. UZUN DOVUS (RAKIP): senden guclu rakip seni tek vurusta bitiremez, her vurusu esit guclu bir rakibin vurusunun en fazla 2 kati (100000 kat ve daha guclu rakip: normal hasar). UZUN DOVUS (IKI TARAF): ayni kural senin vuruslarina da (sen ondan gucluysen). REKABET: iki tarafin cani da %30 altina inmez; %30'a dusen taraf 15 s mola verir (hasar almaz, cani yavasca %100'e dolar, rakip saldirmaz), sonra dovus surer. Rakip her modda senin gucunu takip edip donusur."
end
do -- Claude 2026-11-12 job 1441 RAKIP DONUSUM CANI (Mods/GokuMod/companion_rivalrefill.txt, on | off, no file = TAM; goku_companion_ai, 1 s)
 local RR_FILE=GM..'companion_rivalrefill.txt'
 local function rrOn()return not(((rd(RR_FILE))or''):lower():match('off'))end
 NEW.rivalRefill={key='rivalRefill',text=function()return rrOn()and'RAKIP DONUSUM CANI: TAM'or'RAKIP DONUSUM CANI: KORUNUR'end,on=rrOn,flip=function()wr(RR_FILE,rrOn()and'off'or'on')end,file=RR_FILE}
 SWINFO.rivalRefill="TAM (varsayilan): Numpad 3 rakibi senin formunu takip edip her donustugunde cani tamamen dolar. KORUNUR: donusunce can yuzdesi ayni kalir (ornek %40 canla donusen rakip yeni formda da %40 canla devam eder). Sadece RAKIP AI: AKILLI ve RAKIP DONUSUMU: ACIK iken."
end
do -- Claude 2026-11-12 job 1436b RAKIP YERE CAKMA (Mods/GokuMod/companion_rivalslam.txt, on | off, no file = ACIK; goku_companion_ai, 1 s)
 local RS_FILE=GM..'companion_rivalslam.txt'
 local function rsOn()return not(((rd(RS_FILE))or''):lower():match('off'))end
 NEW.rivalSlam={key='rivalSlam',text=function()return rsOn()and'RAKIP YERE CAKMA: ACIK'or'RAKIP YERE CAKMA: KAPALI'end,on=rsOn,flip=function()wr(RS_FILE,rsOn()and'off'or'on')end,file=RS_FILE}
 SWINFO.rivalSlam="Numpad 3 rakibinin seni yere ya da duvara carpmasi, sadece RAKIP AI: AKILLI iken.\n\n   ACIK: havada kovalama kombosunun son vurusunda ve gardini kirinca seni yere ya da yakindaki duvara firlatir (varsayilan)\n   KAPALI: eski uzaga firlatma\n\nCarptigin yerde krater ve carpma efekti olur, YUMRUK GUCU carpmasi gibi.\nEk hasar yok; kovalama hasar siniri gecerli."
end
SWINFO.rivalForm="ACIK (varsayilan): Numpad 3 rakibi senin SU ANKI formunu takip eder: her form degistirdiginde (yukari ya da asagi) kendi ailesinde sana en yakin seviyedeki forma gecer (formun gucu / ailesinin taban formu; ornek: sen SSJ2 isen Vegeta SSJ2, sen SSJ isen Vegeta SSJ). 1-2 s sonra donusur (once kendi saldirisini bitirir), iki donusum arasi en az 5 s. Cani %25'e dusunce hedef form varsa hemen donusur. Donusunce canin dolup dolmayacagi: RAKIP DONUSUM CANI satiri. Donusen rakip senzu yemez. Sadece RAKIP AI: AKILLI iken." -- job 1425b RIVAL_FOLLOW -- job 1441 RIVAL_FOLLOW2 (up and down, by tier, refill row)
SWINFO.gTeleport="G = kombodan kacis, sadece RAKIP AI: AKILLI iken.\n\n   ACIK: Numpad 3 rakibi seni kombolarken ya da isin atarken G'ye bas, saldiranin arkasina isinlanirsin (varsayilan)\n   KAPALI: G ile kacis yok\n\nKombo sayilir: rakip son 1.2 sn icinde vurduysa ya da havada kovaliyorsa.\nKUSURSUZ: rakip vurusa baslarken tam zamaninda basarsan rakip 1 sn sersemler.\nBedeli sadece 5 sn bekleme, ki harcamaz."
-- Claude 2026-11-12 job 1440b TAIL_PHYS: KUYRUK: KAPALI / SERBEST / DALGA / CANLI (Mods/GokuVisualPreview/tail_physics.txt = off | free | wave | alive, no file = CANLI; GokuVisualPreview goku_tail_phys, 1 s)
do local TP_FILE='Mods/GokuVisualPreview/tail_physics.txt'
 local TP_MODES={'off','free','wave','alive'};local TP_TEXT={off='KUYRUK: KAPALI',free='KUYRUK: SERBEST',wave='KUYRUK: DALGA',alive='KUYRUK: CANLI'}
 local function tpMode()local v=((rd(TP_FILE))or''):lower();return v:match('off')and'off'or v:match('free')and'free'or v:match('wave')and'wave'or'alive'end
 NEW.tailPhys={key='tailPhys',text=function()return TP_TEXT[tpMode()]end,on=function()return tpMode()~='off'end,file=TP_FILE,
  flip=function()local m=tpMode();local n=TP_MODES[1];for i,v in ipairs(TP_MODES)do if v==m then n=TP_MODES[i%#TP_MODES+1]end end;wr(TP_FILE,n)end}
 SWINFO.tailPhys="Kuyruklu formlarda kuyrugun hareketi.\n\n   CANLI: belirgin S seklinde durur, yumusak dalgalanir, ucu kivrilir (varsayilan)\n   DALGA: hafif yukari kivrik; arada bir kokten uca buyuk S dalgasi gecer, ucu ara sira kivrilir\n   SERBEST: sadece fizik: hareket ederken geride kalir, durunca savrulur, beklerken hafif sallanir\n   KAPALI: eski sabit kuyruk\n\nCANLI ve DALGA'da da kosarken ve ucarken kuyruk geride kalir.\nKuyruklu formlar: Goku SSJ4 ve SSJ4 kafali kostumler, SSB4, SSJ5-SSJ12, Primal, Xeno / Black / Kefla SSJ4, Vegeta, Gohan, Gogeta, Vegito ve Trunks kuyruklu formlari.\nKuyrugu olmayan formlar degismez." -- job 1450 TAIL_ROLLOUT: all tailed forms
end
-- Claude 2026-11-15 job 1502 TAIL_COLOR: KUYRUK RENGI: NORMAL / FORMA GORE (Mods/GokuVisualPreview/tail_color.txt = normal | form, no file = NORMAL; GokuVisualPreview goku_tail_color, 1 s)
do local TC_FILE='Mods/GokuVisualPreview/tail_color.txt'
 local function tcForm()return(((rd(TC_FILE))or''):lower():match('form'))~=nil end
 NEW.tailColor={key='tailColor',text=function()return tcForm()and'KUYRUK RENGI: FORMA GORE'or'KUYRUK RENGI: NORMAL'end,on=tcForm,flip=function()wr(TC_FILE,tcForm()and'normal'or'form')end,file=TC_FILE}
 SWINFO.tailColor="Kuyrugun rengi.\n\n   NORMAL: her kuyruk kendi renginde; Ctrl+Shift+2 kuyrugu dogal kahverengi (varsayilan)\n   FORMA GORE: kuyruk formun sac rengini alir: SSJ altin, God kirmizi, Blue mavi, UI gumus, Rose pembe ve digerleri\n\nTuy dokusunun golgeleri korunur; sac rengi siyah olan formlarda (Base, SSJ4 ...) kuyruk kendi renginde kalir.\nForm ya da kostum degisince ya da kuyruk takilinca renk hemen guncellenir.\nCtrl+Shift+2 kuyrugu sadece kendi kuyrugu olmayan formlarda gorunur ve KUYRUK satirindaki hareketi kullanir."
end
-- HAZIR AYAR (presets)
local PRESET_FILE=GK..'preset.txt'
local HAFIF_OFF={'swAfterimage','swDaynight','powerBar'} -- job 1230: extra lines / dialogue always on, no rows
-- job 1434b SETTINGS_AUDIT: TAM never turns KOSTUM KILIDI on (it locks every costume); the preset name shows OZEL once a row no longer matches it
M.TAM_SKIP={swCostumeLock=true}
local function setRow(key,on)local d=NEW[key];if d and d.on and d.on()~=on then pcall(d.flip)end end
function M.presetMatches(name)
 local function on(k)local d=NEW[k];if d and d.on then local ok,v=pcall(d.on);if ok then return v==true end end;return nil end
 local d=M._toggles and M._toggles.destruction;local dOn;if d and d.on then local ok,v=pcall(d.on);if ok then dOn=v==true end end
 if name=='HAFIF'then for _,k in ipairs(HAFIF_OFF)do if on(k)==true then return false end end;return dOn~=true end
 if name=='TAM'then for _,k in ipairs(SWITCHES)do if not M.TAM_SKIP[k]and on(k)==false then return false end end
  for _,k in ipairs({'powerBar','radar'})do if on(k)==false then return false end end;return dOn~=false end
 return false
end
local presetC={at=-10}
function M.presetName()local now=os.clock();if presetC.v and now-presetC.at<.5 and now>=presetC.at then return presetC.v end;presetC.at=now
 local v=rd(PRESET_FILE);v=v and v:match('%u+');if not(v=='HAFIF'or v=='TAM')then v='OZEL'else local ok,same=pcall(M.presetMatches,v);if ok and same==false then v='OZEL'end end
 presetC.v=v;return v end
function M.applyPreset(name)
 if name=='HAFIF'then
  for _,k in ipairs(HAFIF_OFF)do setRow(k,false)end
  local d=M._toggles and M._toggles.destruction;if d and d.on and d.on()then pcall(d.flip)end
 elseif name=='TAM'then
  for _,k in ipairs(SWITCHES)do if not M.TAM_SKIP[k]then setRow(k,true)end end -- job 1434b SETTINGS_AUDIT
  for _,k in ipairs({'powerBar','radar'})do setRow(k,true)end -- job 1120: shelved rows (targetCard, flee) never re-enabled
  local d=M._toggles and M._toggles.destruction;if d and d.on and not d.on()then pcall(d.flip)end
 else return end
 wr(PRESET_FILE,name);presetC.v=nil
end
NEW.preset={key='preset',text=function()return'HAZIR AYAR: '..M.presetName()end,on=function()return true end,colors={{R=.25,G=.7,B=.35,A=.95}},
 flip=function()M.applyPreset(M.presetName()=='HAFIF'and'TAM'or'HAFIF')end}
SWINFO.preset='Tek tikla bircok anahtari birden ayarlar.\n\n   HAFIF: afterimage, gece / dolunay, guc karsilastirma cubugu ve cevre yikimi kapali\n   TAM: bu sekmelerdeki her anahtar acik (KOSTUM KILIDI ve rafa kaldirilan ozellikler haric)\n\nSonra her satiri tek tek degistirebilirsin; elle degisince HAZIR AYAR / PROFIL: OZEL yazar.' -- job 1434b SETTINGS_AUDIT: text = what HAFIF / TAM really do
-- Claude 2026-11-05 job 1004 MOD_RESET (user 16:50 '5 yap'): HAZIR sub-tab rows MODU SIFIRLA and ILERLEMEYI DE SIFIRLA. Each needs two
-- presses within 3 s. MODU SIFIRLA moves every mod SETTING file (feature switches, menu choices, music / camera / beam options) out of
-- the way so every feature is back on its default; ILERLEMEYI DE SIFIRLA does the same for progress (Zenkai, treasure, loyalty, time
-- chamber, senzu, dragon balls, wishes, armour boost, achievements, fight stats, tail / potara). Nothing is deleted: files are MOVED to
-- Mods/GokuMod/reset-backup/<stamp>__<file> (folder made by the install job; if a move there fails the file is renamed in place to
-- <file>.reset-<stamp>.bak). Never touches .sav files, costume / paint / playlist choices or the live bridge files.
do -- Claude 2026-11-14 job 1474 SESLER (GokuVisualPreview goku_sfx reads Mods/GokuVisualPreview/sfx_mode.txt every 1 s: vanilla | me | all, no file = VANILLA)
 local SF='Mods/GokuVisualPreview/sfx_mode.txt';local MODES={'vanilla','me','all'}
 local TXT={vanilla='SESLER: VANILLA',me='SESLER: DRAGON BALL (SADECE BEN)',all='SESLER: DRAGON BALL (HERKES)'}
 local function cur()local v=((rd(SF))or''):lower():match('^%s*(%S*)')or'';return TXT[v]and v or'vanilla'end
 NEW.sfxMode={key='sfxMode',text=function()return TXT[cur()]end,on=function()return cur()~='vanilla'end,flip=function()local c=cur();local n=MODES[1];for i,m in ipairs(MODES)do if m==c then n=MODES[i%#MODES+1]end end;wr(SF,n)end,file=SF}
 SWINFO.sfxMode="Yakin dovus ve carpma sesleri.\n\n   VANILLA: oyunun kendi sesleri (varsayilan)\n   DRAGON BALL (SADECE BEN): senin vuruslarin, carpmalarin ve firlattiklarinin carpmalari\n   DRAGON BALL (HERKES): NPC'lerin ve Numpad 3 rakiplerinin vuruslari ve carpmalari da\n\nVuruslar: hafif / orta / agir yumruk ve tekme; her agirlikta 2 ses, ayni ses ust uste gelmez.\nCarpmalar: yere cakilan ya da carpan karakter; buyuk carpmada daha guclu ses.\nZiplama: senin her ziplamanda bir Dragon Ball ziplama sesi; NPC ziplamalari degismez.\nKostum: F2 kostum degisimi, F7 yirtik kostum ve B vucut degisiminde kiyafet sesi; cana gore otomatik degisimde yok.\nAdim, inis, savurma, gard, parry, atilma, isinlanma, isin ve aura sesleri oyunun kendi seslerinde kalir.\nKamehameha patlama sesi ayri satirda: PATLAMA SESI." -- job 1488 LAND_SFX
end
do -- Claude 2026-11-21 job 2136 EXPL_SFX_ROW (user: the explosion sound in its own row under SESLER): Mods/GokuKameMenu/explosion_sfx.txt vanilla | db, read by GokuKameMenu
 -- goku_db_sfx every 1 s; no file = DB while SESLER is DRAGON BALL, else VANILLA (the row shows that default; nothing is written until it is clicked)
 local EF,SF='Mods/GokuKameMenu/explosion_sfx.txt','Mods/GokuVisualPreview/sfx_mode.txt'
 local function cur()local v=((rd(EF))or''):lower():match('^%s*(%S*)')or'';if v=='db'or v=='vanilla'then return v end
  local s=((rd(SF))or''):lower():match('^%s*(%S*)')or'';return(s=='me'or s=='all')and'db'or'vanilla'end
 NEW.explSfx={key='explSfx',text=function()return cur()=='db'and'PATLAMA SESI: DB'or'PATLAMA SESI: VANILLA'end,on=function()return cur()=='db'end,flip=function()wr(EF,cur()=='db'and'vanilla'or'db')end,file=EF}
 SWINFO.explSfx="Kamehameha patlamasinin sesi, SESLER ayarindan bagimsiz.\n\n   VANILLA: eski patlama sesleri: gezegen, uzay ve nukleer katmanlar, sok dalgasi ve sok kuresi\n   DB: her patlamada bir yer sarsintisi ve bir Dragon Ball patlama sesi; sok kuresinin kendi sesleri susar\n\nDB sesleri sirayla degisir, ayni ses ust uste gelmez; uzaklik etkisi ayni.\nHic secilmediyse: SESLER DRAGON BALL iken DB, degilse VANILLA."
end
sw('fusionMusic','FUZYON MUZIGI','Mods/GokuVisualPreview/fusion_music.txt',"Gogeta / Vegito fuzyon formlarinin kendi calma listesi. KAPALI: fuzyonda bu sarkilar calmaz. FORM SESI KAPALI iken de calmaz.") -- job 1470: the fusion playlist has its own switch
local GV='Mods/GokuVisualPreview/'
local RESET_SETTINGS={}
-- CLAUDE 2440 SHELF_CLEAN (user 23.11 02:09): MODU SIFIRLA no longer lists the switch files of the removed features (fun_fanlines / kaioken / flee / heroselect / hidden, u_replay,
--  combat_genkidama / solarflare / finisher, scouter.txt)
for _,n in ipairs({'battledamage','capsule','commands','cover','daynight','dragonballs','dummy','nimbus','passives','rage','senzu',
 'shockwave','transmission','treasure','zenkai','enemyform','oozaru','potara'})do RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'fun_'..n..'.txt'end
for _,n in ipairs({'chamber','loyalty','paint','weighted','sets'})do RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'u_'..n..'.txt'end
for _,n in ipairs({'counter','afterimage','kicharge','steer'})do RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'combat_'..n..'.txt'end
for _,f in ipairs({GM..'difficulty.txt',GK..'radar.txt',GK..'target_card.txt',GK..'power_bar.txt',GK..'profile.txt',GK..'preset.txt',GK..'key_guide.txt',
 GK..'galick_hit.txt',GK..'kame_color.txt',GK..'kame_view.txt',GK..'kame_tempo.txt',GK..'kame_destruction.txt',GK..'kame_charge_speed.txt',
 GK..'lock_camera.txt',GK..'camera_percent.txt',GK..'beam_clash.txt',GK..'rival_label.txt',GK..'blast_fx_mode.txt',GK..'beam_visual_choice.txt',
 GV..'extra_lines.txt',GV..'char_dialog.txt',GV..'fast_start.txt',GV..'music_mix.txt',GV..'music_gain.txt',GV..'music_repeat.txt',GV..'combat_music.txt',GV..'form_music.txt',GV..'superman_music.txt',
 GV..'superman_volume.txt',GV..'instinct_settings.txt',GV..'outline.txt',GV..'quick_transform.txt',GV..'voice_lang.txt'})do RESET_SETTINGS[#RESET_SETTINGS+1]=f end
local RESET_PROGRESS={GM..'costume_unlocks.txt',GM..'zenkai.txt',GM..'zenkai_log.txt',GM..'treasure.txt',GM..'companion_loyalty.txt',GM..'time_chamber.txt',GM..'senzu.txt',
 GM..'dragonballs.txt',GM..'wish_log.txt',GM..'armor_boost.txt',GM..'shenron_unlock.txt',GM..'tail.txt',GM..'potara.txt',GM..'fusion_cooldown.txt',
 GK..'achievements.txt',GK..'fight_stats.txt',GV..'form_music_seen.txt'}
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'costume_lock.txt' -- job 1170
RESET_SETTINGS[#RESET_SETTINGS+1]=BOSS_FILE -- CLAUDE 2480 BOSS_X10
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'shenron_forms.txt' -- job 1507 Shenron form wishes
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'form_mastery.txt' -- job 1539 FORM_MASTERY progress
--RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'form_mastery_mode.txt' -- job 1539 FORM USTALIGI switch (job 1650: no switch any more)
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'noncanon_forms.txt' -- job 1539 NON CANON FORMS switch
--RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'form_timer.txt' -- job 1656 FORM SAYACI switch (job 1659 HUD_OFF: row removed)
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'shenron_power_bonus.txt' -- job 1513 Shenron permanent power
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'crystal_rain.txt' -- job 1515 KRISTAL YAGMURU
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'quest_power.txt' -- Claude 2026-11-15 job 1520 (audit #5): GOREV ODULU permanent power (x1.01 per reward, cap x1.5)
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'noncanon_unlocked.txt' -- Claude 2026-11-21 job 2181 SAVE_SLOT: per-save progress, the paths are mapped to
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'zenkai_stats.txt' -- job 2181  Mods/GokuMod/saves/<current slot>/ by goku_save_slot (ILERLEMEYI DE SIFIRLA = this save only)
RESET_PROGRESS[#RESET_PROGRESS+1]=GV..'mastery_dodge.txt' -- job 2181
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'hp_caulifla_seen.txt' -- job 2181
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'mercy_power.txt' -- job 2213 MERHAMET sparing bonus (per save)
RESET_PROGRESS[#RESET_PROGRESS+1]=GM..'quest_reward.txt' -- Claude 2026-11-15 job 1520 (audit #5): moved WITH quest_power.txt (alone, old rewards would be paid again)
RESET_SETTINGS[#RESET_SETTINGS+1]=GV..'fusion_music.txt' -- job 1470 FUZYON MUZIGI
RESET_SETTINGS[#RESET_SETTINGS+1]=GV..'sfx_mode.txt' -- job 1474 SESLER
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'explosion_sfx.txt' -- Claude 2026-11-21 job 2136 EXPL_SFX_ROW PATLAMA SESI
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_ai.txt' -- job 1414b RAKIP AI
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_rivalrefill.txt' -- job 1441 RAKIP DONUSUM CANI
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_balance.txt' -- job 1455 GUC DENGESI
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_passives.txt' -- job 1486 RAKIP PASIFLERI
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_rivalfollow.txt' -- job 1456c RAKIP TAKIBI (Numpad 3 panel)
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_altai.txt' -- job 1480 YAPAY ZEKA (Numpad 3 panel)
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_transform_anim.txt' -- job 1498 RAKIP DONUSUM ANIMASYONU (Numpad 3 panel)
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_rivalform.txt' -- job 1422b RAKIP DONUSUMU
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_rivalslam.txt' -- job 1436b RAKIP YERE CAKMA
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'companion_gteleport.txt' -- job 1422b G ISINLANMA
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'goku_body.txt' -- job 1822 GOKU VUCUT
RESET_SETTINGS[#RESET_SETTINGS+1]=GM..'goku_altbody_costume.txt' -- job 1899 GOKU_ALTBODY_F2: last F2 alt costume
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'sbc.txt' -- job 1401b SBC
RESET_SETTINGS[#RESET_SETTINGS+1]='Mods/GokuVisualPreview/tail_physics.txt' -- job 1440b KUYRUK
RESET_SETTINGS[#RESET_SETTINGS+1]='Mods/GokuVisualPreview/tail_color.txt' -- job 1502 KUYRUK RENGI
-- Claude 2026-11-21 job 2003 GOKU_WOUNDS: YARALAR: KAPALI / HER ZAMAN ACIK / SAVASCI (Mods/GokuVisualPreview/wounds.txt = off | on | fighter,
--  no file = KAPALI; GokuVisualPreview goku_wounds, 1 s). Only the wound overlay: the costume is never changed (F7 torn costume stays its own key).
do local WD_FILE='Mods/GokuVisualPreview/wounds.txt'
 local WD_MODES={'off','on','fighter'};local WD_TEXT={off='YARALAR: KAPALI',on='YARALAR: HER ZAMAN ACIK',fighter='YARALAR: SAVASCI'}
 local function wdMode()local v=((rd(WD_FILE))or''):lower();return v:match('^%s*fight')and'fighter'or v:match('^%s*on')and'on'or'off'end
 NEW.wounds={key='wounds',text=function()return WD_TEXT[wdMode()]end,on=function()return wdMode()~='off'end,file=WD_FILE,
  flip=function()local m=wdMode();local n=WD_MODES[1];for i,v in ipairs(WD_MODES)do if v==m then n=WD_MODES[i%#WD_MODES+1]end end;wr(WD_FILE,n)end}
 SWINFO.wounds="Kahramaninin tenine, yuzune, ellerine ve kiyafetine DBSZ tarzi yara, cizik ve kan lekesi ekler." -- job 2177 YARALAR_INFO (user 21.11: same facts, one item per line): intro only, the rest = M.INFO_EXTRA.wounds
 M.woundsMode=wdMode -- job 2177 YARALAR_INFO: for M.INFO_EXTRA.wounds (current option marked)
 RESET_SETTINGS[#RESET_SETTINGS+1]=WD_FILE
end
-- Claude 2026-11-21 job 2213 MERHAMET (user: 'Merhamet (bundan daha iyisin <3): Goku kimseyi canini %10 altina dusurmez / sadece bosslarda gecersiz / kapali'):
--  MERHAMET: KAPALI / ACIK / BOSSLAR HARIC (Mods/GokuMod/mercy.txt = off | on | noboss, no file = KAPALI; a GLOBAL setting, not per save;
--  GokuKameMenu goku_cs_mercy + kamehameha_mana, GokuMod goku_mercy_spare). Row in OYNANIS > DOVUS, MODU SIFIRLA entry.
do local MC_FILE='Mods/GokuMod/mercy.txt';local MC_MODES={'off','on','noboss'}
 local MC_TEXT={off='MERHAMET: KAPALI',on='MERHAMET: ACIK',noboss='MERHAMET: BOSSLAR HARIC'}
 local function mcMode()local v=((rd(MC_FILE))or''):lower();return(v:match('^%s*noboss')or v:match('^%s*boss'))and'noboss'or v:match('^%s*on')and'on'or'off'end
 NEW.mercy={key='mercy',text=function()return MC_TEXT[mcMode()]end,on=function()return mcMode()~='off'end,file=MC_FILE,
  flip=function()local m=mcMode();local n=MC_MODES[1];for i,v in ipairs(MC_MODES)do if v==m then n=MC_MODES[i%#MC_MODES+1]end end;wr(MC_FILE,n)
   local Mc=package.loaded['goku_cs_mercy'];if Mc and Mc.invalidate then pcall(Mc.invalidate)end end}
 SWINFO.mercy="Goku kimseyi canini %10'un altina dusurmez." -- job 2213: intro only, the rest = M.INFO_EXTRA.mercy
 M.mercyMode=mcMode
 RESET_SETTINGS[#RESET_SETTINGS+1]=MC_FILE
end
-- Claude 2026-11-21 job 2120 ALTBODY_HP: ALTERNATIF KOSTUM CANA GORE: ACIK / KAPALI (Mods/GokuVisualPreview/altbody_hp.txt = off -> KAPALI,
--  no file = ACIK; GokuVisualPreview goku_altbody, 2 s). ACIK: the ALTERNATIF costume tears with Goku's HP (never less torn than the F2 choice).
do local AH_FILE='Mods/GokuVisualPreview/altbody_hp.txt'
 local function ahOn()return not(((rd(AH_FILE))or''):lower():match('^%s*off'))end
 NEW.altbodyHp={key='altbodyHp',text=function()return ahOn()and'KOSTUM CANA GORE: ACIK'or'KOSTUM CANA GORE: KAPALI'end,on=ahOn,file=AH_FILE,
  flip=function()wr(AH_FILE,ahOn()and'off'or'on')end}
 SWINFO.altbodyHp="Kostum kahramaninin canina gore yirtilir.\n\n   ACIK: can %75 ve altinda yirtilir (varsayilan)\n   KAPALI: hep F2'de sectigin kostum\n\nOrijinal kostum: can %75 ve altinda F7 yirtik kostumu gelir.\nALTERNATIF vucut: %75'in altinda YARISI YIRTIK, %50 ve altinda TAMAMEN YIRTIK.\nYirtik kalir: can geri dolsa da (senzu, yenilenme, olum) kostum duzelmez.\nSadece F2'de bir kostum secince yenilenir (ayni kostumu yeniden secmek de olur).\nForm degisince de yirtik kalir; durum kayit basina saklanir.\nF7 yirtigi elle kapatir; can yeniden %75 ya da %50'nin altina inince geri gelir.\nYirtik model: Goku BASE, SSJ, SSJ2, SSJ3, SSG, SSB, UI, MUI; Black GOD, UI, MUI.\nYARALAR ayarindan bagimsizdir." -- job 2472 ORIGINAL_TEAR (row renamed KOSTUM CANA GORE: ALTERNATIF body + original costume)
 RESET_SETTINGS[#RESET_SETTINGS+1]=AH_FILE
end
-- Claude 2026-11-21 job 2192 CUTSCENE_HIDE: ARA SAHNE: OYUN KARAKTERINI GIZLE: ACIK / KAPALI (Mods/GokuVisualPreview/cutscene_hide.txt = off ->
--  KAPALI, no file = ACIK; GokuVisualPreview goku_cutscene_hide, 2 s). ACIK: the game's CutscenePlayer copy is hidden near our visible hero in cutscenes.
do local CH_FILE='Mods/GokuVisualPreview/cutscene_hide.txt'
 local function chOn()return not(((rd(CH_FILE))or''):lower():match('^%s*off'))end
 NEW.cutsceneHide={key='cutsceneHide',text=function()return chOn()and'ARA SAHNE GIZLEME: ACIK'or'ARA SAHNE GIZLEME: KAPALI'end,on=chOn,file=CH_FILE,
  flip=function()wr(CH_FILE,chOn()and'off'or'on')end}
 SWINFO.cutsceneHide="Ara sahnelerde oyunun kendi kahraman kopyasini gizler; iki karakter ic ice gorunmez.\n\n   ACIK: bizim kahramanimiz seciliyken kopya gizlenir, sahnede sadece bizim kahramanimiz kalir (varsayilan)\n   KAPALI: oyunun karakteri ara sahnelerde hep gorunur, eski davranis\n\nSadece kahramanimiz gorunurken ve kopyaya 12 m yakinken gizler; yoksa sahne bos kalmasin diye oyunun karakteri kalir.\nAra sahne bitince kopya eski haline doner.\nBilinen sahneler: AYAZUM sahneleri (Oracle gezegeni), Kralice antrenmani, Quest 3 dojo, son boss bitis sahneleri."
 RESET_SETTINGS[#RESET_SETTINGS+1]=CH_FILE
end
-- job 1434b SETTINGS_AUDIT (2026-11-07 audit B2): setting files that were missing from MODU SIFIRLA (progress / save-like files stay out)
for _,x in ipairs({GM..'fun_quickform.txt',GK..'quest_board.txt',GK..'rush_cam.txt',GM..'language.txt',GK..'power_percent.txt',GM..'companion_difficulty.txt',
 GM..'fun_costumepassives.txt',GM..'fun_pride.txt',GK..'taunts.txt',GK..'rush.txt',GM..'companion_dr.txt',GM..'companion_enemy_beam.txt',
 GM..'companion_enemy_rush.txt',GM..'companion_rush.txt',GM..'broly_skin_tint.txt'})do RESET_SETTINGS[#RESET_SETTINGS+1]=x end
-- Claude 2026-11-07 job 1397 HERO_PASSIVES2 (user 22:29 / 22:35): OYNANIS > PASIFLER. First row KAHRAMAN: <hero> turns the page (GOKU ..
--  VEGITO, HERKES); the rows below are that hero's new passives under their own titles (Mods/GokuMod/hp_<key>.txt, default on; FORM
--  PASIFLERI off / P vanilla turn them all off). Their files join MODU SIFIRLA. List: GokuMod goku_hero_passives_list.lua (dofile).
-- job 1402b PASSIVE_ALERTS (user 23:09): first PASIFLER row PASIF BILDIRIMLERI (Mods/GokuKameMenu/passive_alerts.txt, default on);
--  KAPALI = goku_toast drops the passive lines (hero passives, 'Pasif: ...', Ultra Ego), the passives keep working and logging.
sw('hpAlerts','PASIF BILDIRIMLERI',GK..'passive_alerts.txt','Pasif devreye girince ekranda cikan bildirimler: kahraman pasifleri, form ve kostum pasifleri, Ultra Ego.\n\n   ACIK: bildirim cikar\n   KAPALI: bildirim yok; pasifler yine calisir ve loga yazilir')
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'passive_alerts.txt'
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'combo_counter.txt' -- job 1437b COMBO_GUARD
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'stun_immune.txt' -- job 1444
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'npc_punch_power.txt' -- job 1444
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'flight_hit_guard.txt' -- job 1484 FLIGHT_GUARD
RESET_SETTINGS[#RESET_SETTINGS+1]=GK..'game_guard.txt' -- job 1437b COMBO_GUARD
M.HP_KEYS={'hpAlerts','hpHero'};M.HP_HEROES={};M.HP_PAGE=1 -- job 1402b: row 1 PASIF BILDIRIMLERI, row 2 KAHRAMAN
do local okHL,HL=pcall(dofile,'Mods/GokuMod/Scripts/goku_hero_passives_list.lua')
 if okHL and type(HL)=='table'and type(HL.LIST)=='table'then
  M.HP_LIST=HL
  for _,h in ipairs(HL.HEROES or{})do if #HL.ofHero(h)>0 then M.HP_HEROES[#M.HP_HEROES+1]=h end end
  for _,p in ipairs(HL.LIST)do sw('hp_'..p.key,p.title,HL.file(p.key),p.info);RESET_SETTINGS[#RESET_SETTINGS+1]=HL.file(p.key)end
  function M.hpFill()for i=#M.HP_KEYS,3,-1 do M.HP_KEYS[i]=nil end;for _,p in ipairs(HL.ofHero(M.HP_HEROES[M.HP_PAGE]or''))do M.HP_KEYS[#M.HP_KEYS+1]='hp_'..p.key end end
  M.hpFill()
  NEW.hpHero={key='hpHero',text=function()return'KAHRAMAN: '..string.upper(M.HP_HEROES[M.HP_PAGE]or'-')..'  ('..M.HP_PAGE..'/'..#M.HP_HEROES..')'end,on=function()return true end,
   colors={{R=.35,G=.42,B=.7,A=.95}},flip=function()M.HP_PAGE=M.HP_PAGE%math.max(1,#M.HP_HEROES)+1;M.hpFill()end}
  SWINFO.hpHero='Tikla: siradaki kahramanin pasifleri. Her pasif ayri acilir / kapanir; FORM PASIFLERI kapali ya da P (9 Days) modunda hepsi kapali.'
 else print('[GokuKameMenu] SETTINGS hero passives list: '..tostring(HL)..'\n')end
end
M.RESET_SETTINGS,M.RESET_PROGRESS=RESET_SETTINGS,RESET_PROGRESS
M.BACKUP_DIR=GM..'reset-backup'
function M.resetFiles(list,tag)
 local stamp=os.date('%Y%m%d-%H%M%S')..'-'..tag
 local moved,failed=0,0
 for _,path in ipairs(list)do
  if path:lower():match('%.sav$')==nil then
   local f=io.open(path,'r')
   if f then f:close()
    local flat=path:gsub('^Mods/',''):gsub('[/\\]','_')
    local ok=os.rename(path,M.BACKUP_DIR..'/'..stamp..'__'..flat)
    if not ok then ok=os.rename(path,path..'.reset-'..stamp..'.bak')end
    if ok then moved=moved+1 else failed=failed+1 end
   end
  end
 end
 return moved,failed,stamp
end
-- job 1434b SETTINGS_AUDIT (2026-11-07 audit B2): after MODU SIFIRLA the modules of this Lua state that read their file only once get their
--  defaults back at once (camera distance, Kamehameha charge speed, destruction, ZAMAN, beam colour / clear view, lock camera, beam look,
--  blast mode, punch / tempo wheel caches); the other states re-read their files (a missing file = default, see the readers).
function M.resetMemory()
 local L=package.loaded;local n=0
 local function put(mod,k,v)local m=L[mod];if type(m)=='table'then m[k]=v;n=n+1 end end
 local function call(mod,fn)local m=L[mod];if type(m)=='table'and type(m[fn])=='function'then if pcall(m[fn])then n=n+1 end end end
 put('goku_camera_distance','percent',100);put('goku_kame_speed','speed',1);put('kamehameha_terrain','enabled',true);put('goku_tempo','mode','off')
 put('kamehameha_razul','formColor',false);put('kamehameha_razul','clearView',false);put('goku_lock_camera','free',false)
 call('beam_visual_choice','reload');call('blast_fx_choice','reloadMode');call('goku_cs_punch','invalidate');call('goku_tempo_wheel','invalidate')
 call('goku_power_fraction','refreshNow');pcall(applyGalick)
 call('kamehameha_beam_size','reload') -- job 2170 BEAM_SIZE
 call('manawave_sphere_size','reload') -- Claude 2026-11-21 job 2138 MANA_SPHERE_SIZE
 return n
end
local armed={}
local function confirmRow(key,label,list,tag,done)
 NEW[key]={key=key,colors={{R=.75,G=.2,B=.2,A=.95}},on=function()return armed[key]~=nil and os.clock()-armed[key]<3 end,
  text=function()if armed[key]and os.clock()-armed[key]<3 then return'EMIN MISIN? 3 s ICINDE TEKRAR BAS'end;return label end,
  flip=function()
   local now=os.clock()
   if not(armed[key]and now-armed[key]<3)then armed[key]=now;return end
   armed[key]=nil
   local moved,failed=M.resetFiles(list,tag)
   if key=='resetMod'then local ok,n=pcall(M.resetMemory);if not ok then print('[GokuKameMenu] SETTINGS resetMemory '..tostring(n)..'\n')end end -- job 1434b SETTINGS_AUDIT
   pcall(function()require('goku_toast').push(done..': '..moved..' dosya yedege tasindi'..(failed>0 and(', '..failed..' tasinamadi')or'')..' (Mods/GokuMod/reset-backup)',{R=1,G=.75,B=.3},8)end)
  end}
end
confirmRow('resetMod','MODU SIFIRLA',RESET_SETTINGS,'ayar','MOD AYARLARI SIFIRLANDI')
confirmRow('resetProgress','ILERLEMEYI DE SIFIRLA',RESET_PROGRESS,'ilerleme','ILERLEME SIFIRLANDI (oyunu yeniden baslat)')
SWINFO.resetMod='Tum mod ayarlarini varsayilana dondurur: ozellik anahtarlari, menu secimleri, muzik, kamera ve isin ayarlari.\n\n3 sn icinde iki kez bas.\nDosyalar silinmez, Mods/GokuMod/reset-backup klasorune tasinir.\nSave dosyalarina dokunmaz.'
SWINFO.resetProgress='Ilerlemeyi sifirlar: Zenkai, hazine, yoldas sadakati, zaman odasi, senzu, ejder toplari, dilekler, zirh gucu, basarimlar, dovus istatistikleri.\n\n3 sn icinde iki kez bas, sonra oyunu yeniden baslat.\nDosyalar silinmez, yedege tasinir. Save dosyalarina dokunmaz.'
M.SWITCHES=SWITCHES
M.NEW=NEW -- job 810 (tests)
-- Claude 2026-11-07 job 1383 PUNCH_FIX (user 15:12 'hafif tier mantigi opsiyonel olsun'): + row HAFIF VURUS (punchLight, %30 ITIS / TAM KADEME);
--  its file punch_light.txt joins MODU SIFIRLA through P.FILES.
-- Claude 2026-11-07 job 1377 PUNCH_TIERS: OYNANIS > YUMRUK GUCU rows (EFEKT / YUMRUK KADEMESI / SILME / GUNCEL KADEME) and their info texts
--  come from goku_cs_punch (same Lua state); its three setting files join MODU SIFIRLA. Module missing -> the rows are simply not shown.
do local ok,P=pcall(require,'goku_cs_punch')
 if ok and type(P)=='table'and P.rows then for k,d in pairs(P.rows())do NEW[k]=d end;for k,v in pairs(P.INFO or{})do SWINFO[k]=v end
  for _,x in ipairs(P.FILES or{})do RESET_SETTINGS[#RESET_SETTINGS+1]=x end
 else print('[GokuKameMenu] SETTINGS punch rows unavailable: '..tostring(P)..'\n')end
end
-- Claude 2026-11-08 job 1404b TEMPO_WHEEL: OYNANIS > DOVUS rows under ZAMAN from goku_tempo_wheel (same Lua state); its files join
--  MODU SIFIRLA. Module missing -> the rows are simply not shown.
do local ok,W=pcall(require,'goku_tempo_wheel')
 if ok and type(W)=='table'and W.rows then for k,d in pairs(W.rows())do NEW[k]=d end;for k,v in pairs(W.INFO or{})do SWINFO[k]=v end
  for _,x in ipairs(W.FILES or{})do RESET_SETTINGS[#RESET_SETTINGS+1]=x end
 else print('[GokuKameMenu] SETTINGS tempo wheel rows unavailable: '..tostring(W)..'\n')end
end
-- Claude 2026-11-19 job 1588 TYPED_VALUES (user 19.11: 'ayarlara aura sesi secenegi ekle en fazla 10 kat olsun ve oranini yazabilelim; bu
--  seceneklerdeki artirma mantigi ayarlardaki butun oranlarda olsun, hepsini belirledigimiz sinirlar icinde ben yazabileyim'): one reusable
--  numeric row, M.numeric(row, spec). A click opens the selection list of job 1384 (the old cycle values are the presets) with the typed
--  box + UYGULA of job 1403b; a typed value ('2.5', 'x2,5', '%150', '150%') is clamped to the row's own min / max (out of range -> the
--  nearest limit + a SINIR toast). The Ki menu buttons keep cycling (they call flip). Rows that already had their own list + box
--  (FIRLATMA MESAFESI 1-5000 m, FIRLATMA HIZI x1-x100, TEKERLEK ADIMI %0.0001-%50) are unchanged.
--  New row AURA SESI (MUZIK VE SES): x0 - x10 (default x1), file Mods/GokuVisualPreview/aura_volume.txt (percent 0-1000) read by
--  GokuVisualPreview goku_aura_volume (form aura loop / burst + charge aura sounds); joins MODU SIFIRLA.
local function numFmt(v)v=tonumber(v)or 0;local s=string.format('%.2f',v):gsub('0+$',''):gsub('%.$','');return s end
M.numFmt=numFmt
function M.parseNumber(s)
 if type(s)~='string'then return nil end
 local t=s:lower():gsub('%s+','')
 t=t:gsub('^[x%%]+',''):gsub('[x%%]+$','')
 if not t:match('^%d*[%.,]?%d+$')then return nil end
 local v=tonumber((t:gsub(',','.')));if not v or v~=v or math.abs(v)==math.huge then return nil end
 return v
end
-- spec: title, min, max, presets (display units), get() -> display value, set(display value), pre / post = unit text around the number
function M.numeric(d,spec)
 local function lab(v)return(spec.pre or'')..numFmt(v)..(spec.post or'')end
 local function clamp(v)return math.max(spec.min,math.min(spec.max,v))end
 d.menu=true;d.numeric=spec
 d.menuTitle=function()return spec.title..'  |  SIMDI: '..lab(spec.get())..'  |  YAZ:'end
 -- Claude 2026-11-19 job 1645 NUMBER_ONLY (user: 'oran girebileyim oyle x3 falana gerek yok'): the row opens ONLY the typed box + UYGULA
 --  (Enter applies too): no preset list any more (d.options = empty list, so the popup shows just the box); spec.presets / the
 --  1588 list code are kept below for reference only. The box gets the keyboard focus with the current value in it.
 d.numberOnly=true
 d.options=function()return{}end
 local function presetList_1588()
  local cur=spec.get();local out={};local known=false
  for _,v in ipairs(spec.presets)do local sel=math.abs(v-cur)<1e-6;if sel then known=true end
   out[#out+1]={value=v,label=(sel and'> 'or'')..lab(v),selected=sel,current=false,locked=false}end
  if not known then out[#out+1]={value=cur,label='> '..lab(cur),selected=true,current=false,locked=false}end
  return out
 end
 d.presetList_1588=presetList_1588
 d.choose=function(v)spec.set(clamp(tonumber(v)or spec.get()));return true end
 local function range()return spec.range or(lab(spec.min)..' - '..lab(spec.max))end -- job 1590: open-ended rows (AURA BOYUTU) name their own range
 d.input={hint=function()return range()end,value=function()return numFmt(spec.get())end,
  apply=function(s)
   local v=M.parseNumber(s);if not v then return false,'SAYI YAZ: '..range()end
   local c=clamp(v);spec.set(c)
   if c~=v then pcall(function()require('goku_toast').push('SINIR: '..lab(c)..'  ('..range()..')',{R=1,G=.8,B=.3},3)end)end
   return true
  end}
 return d
end
local AURA_VOL_FILE=GV..'aura_volume.txt'
local AURA_VOLS={0,.25,.5,.75,1,1.5,2,3,4,5,6,8,10}
local function auraVol()local v=tonumber((((rd(AURA_VOL_FILE))or''):match('[%d%.]+'))or'');return math.max(0,math.min(10,(v or 100)/100))end
local function setAuraVol(x)wr(AURA_VOL_FILE,tostring(math.floor(math.max(0,math.min(10,x))*100+.5)))end
NEW.auraVolume={key='auraVolume',text=function()return'AURA SESI: x'..numFmt(auraVol())end,on=function()return auraVol()>0 end,file=AURA_VOL_FILE,
 flip=function()local g=auraVol();local n=AURA_VOLS[1];for _,v in ipairs(AURA_VOLS)do if v>g+1e-6 then n=v;break end end;setAuraVol(n)end}
SWINFO.auraVolume='Aura seslerinin seviyesi: form aurasi (dongu ve baslangic patlamasi) ve ki sarj aurasi.\n\nAralik: x0 - x10. Varsayilan: x1. x0 = sessiz.\nTikla, deger yaz, UYGULA ya da Enter.\nCok yuksek degerlerde motor sesi sinirlayabilir.'
RESET_SETTINGS[#RESET_SETTINGS+1]=AURA_VOL_FILE
M.numeric(NEW.auraVolume,{title='AURA SESI',min=0,max=10,pre='x',presets=AURA_VOLS,get=auraVol,set=setAuraVol})
M.numeric(NEW.musicGain,{title='MUZIK SESI',min=0,max=10,pre='x',presets={0,.25,.5,.75,1,1.5,2,3,5,10},get=function()return musicGain()/100 end, -- CLAUDE 2520 MUSIC_GAIN_LOW
 set=function(x)wr(GAIN_FILE,tostring(math.floor(math.max(0,math.min(10,x))*100+.5)))end})
M.numeric(NEW.dodgePower,{title='KACINMA GUCU',min=50,max=150,pre='%',presets=POWERS,get=function()local _,p=dodge();return p end,
 set=function(x)local on=dodge();setDodge(on,math.floor(math.max(50,math.min(150,x))+.5))end})
-- Claude 2026-11-19 job 1590 AURA_SIZE (user 19.11 'ayni sekilde aura boyutlari da buyuyebilirsin, sinir yok'): AYARLAR > OYNANIS > GORSEL >
--  AURA BOYUTU, x0.1 and up with NO upper limit (only non-numbers / nan / inf are refused), default x1. File
--  Mods/GokuVisualPreview/aura_scale.txt (a plain multiplier; aura_size.txt is already the per-family fit file of goku_aura_size),
--  read by GokuVisualPreview goku_dbsz_aura for every aura layer it spawns; joins MODU SIFIRLA.
local AURA_SCALE_FILE=GV..'aura_scale.txt'
local AURA_SCALES={.5,.75,1,1.25,1.5,2,3,5,10}
local function auraScale()local v=tonumber((((rd(AURA_SCALE_FILE))or''):match('^%s*(%S+)'))or'');if not v or v~=v or v==math.huge or v<=0 then return 1 end;return math.max(.1,v)end
local function setAuraScale(x)x=tonumber(x);if not x or x~=x or x==math.huge then return end;wr(AURA_SCALE_FILE,numFmt(math.max(.1,x)))end
NEW.auraSize={key='auraSize',text=function()return'AURA BOYUTU: x'..numFmt(auraScale())end,on=function()return math.abs(auraScale()-1)>1e-6 end,file=AURA_SCALE_FILE,
 flip=function()local g=auraScale();local n=AURA_SCALES[1];for _,v in ipairs(AURA_SCALES)do if v>g+1e-6 then n=v;break end end;setAuraScale(n)end}
SWINFO.auraSize='Form aurasinin boyutu: tum katmanlar, ayaktan buyur.\n\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1.\nTikla, deger yaz, UYGULA ya da Enter. Yeni boyut 1-3 sn icinde gelir.\nCok buyuk degerler (x20 ve ustu) ekrani aurayla doldurup FPS dusurebilir.'
RESET_SETTINGS[#RESET_SETTINGS+1]=AURA_SCALE_FILE
M.numeric(NEW.auraSize,{title='AURA BOYUTU',min=.1,max=math.huge,range='x0.1 ve ustu (sinir yok)',pre='x',presets=AURA_SCALES,get=auraScale,set=setAuraScale})
-- Claude 2026-11-19 job 1644 AURA_BRIGHT (user 19.11 SSB screenshot: 'aura kabugu cok saydam / soluk', a setting for it): AYARLAR > OYNANIS >
--  GORSEL > AURA PARLAKLIGI, x0 - x10, default x1 (= the current look). File Mods/GokuVisualPreview/aura_bright.txt (a plain multiplier; no
--  other file of that name), read every 1 s by GokuVisualPreview goku_dbsz_aura for the 1530 shell material of every new aura copy
--  (Intensity x k, Fill / AlphaFloor up to 1 by x2, ErodeFade down); joins MODU SIFIRLA. One row: the shell is ADDITIVE, so opacity and
--  brightness are the same light - a separate opacity row would only be a capped copy of this one.
local AURA_BRIGHT_FILE=GV..'aura_bright.txt'
local AURA_BRIGHTS={0,.5,.75,1,1.25,1.5,2,3,5,10}
local function auraBright()local v=tonumber((((rd(AURA_BRIGHT_FILE))or''):match('^%s*(%S+)'))or'');if not v or v~=v or v<0 then return 1 end;return math.min(100,v)end -- job 1679 MAX 100 (1648: uncapped)
local function setAuraBright(x)x=tonumber(x);if not x or x~=x or x==math.huge then return end;wr(AURA_BRIGHT_FILE,numFmt(math.max(0,math.min(100,x))))end
NEW.auraBright={key='auraBright',text=function()return'AURA PARLAKLIGI: '..numFmt(auraBright())..'x'end,on=function()return math.abs(auraBright()-1)>1e-6 end,file=AURA_BRIGHT_FILE,
 flip=function()local g=auraBright();local n=AURA_BRIGHTS[1];for _,v in ipairs(AURA_BRIGHTS)do if v>g+1e-6 then n=v;break end end;setAuraBright(n)end}
SWINFO.auraBright='Aura kabugunun parlakligi ve dolulugu (yumurta + dalga): x1 = varsayilan gorunum, x0 = kabuk gorunmez. x1 ustunde once dolgu ve opaklik artar (x2 ile tam, en fazla 1), parlaklik sinirsiz artar. En fazla 100 (ustu yazilirsa 100 olur); cok yuksek degerlerde ekran parlamasi (bloom) cok guclenir ve FPS biraz dusebilir. Tikla, sayi yaz (or. 2.5), UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'
RESET_SETTINGS[#RESET_SETTINGS+1]=AURA_BRIGHT_FILE
M.numeric(NEW.auraBright,{title='AURA PARLAKLIGI',min=0,max=100,post='x',presets=AURA_BRIGHTS,get=auraBright,set=setAuraBright})
-- Claude 2026-11-19 job 1646 AURA_PARTS (user: 'her aura icin ayri parlaklik ayari olsun, 0'a cekilebilsin (0'da gorunmez)'): the single
--  AURA PARLAKLIGI row (kept above, no longer listed) becomes one row per aura element, x0 - x10, typed box only (job 1645), all in
--  Mods/GokuVisualPreview/aura_bright_parts.txt (lines part=value). No file yet: the four shell parts start from the old aura_bright.txt
--  value (migration), the others at x1; the first change writes the full file. Read live by GokuVisualPreview goku_dbsz_aura (M.parts).
--  Both files join MODU SIFIRLA.
local AURA_PARTS_FILE=GV..'aura_bright_parts.txt'
local AURA_PARTS={{'ana','ANA AURA','Ana aura kabugunun (yumurta) parlakligi ve dolulugu.\n\nAralik: x0 - x100. Varsayilan: x1. x0 = gorunmez.\nx2\'de dolgu tam olur, ustunde sadece parlaklik artar.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'kucuk','KUCUK AURA','Kucuk auranin (dalga yumurtasi) parlakligi ve dolulugu.\n\nAralik: x0 - x100. Varsayilan: x1. x0 = gorunmez.\nx2\'de dolgu tam olur, ustunde sadece parlaklik artar.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'ikinci','IKINCI KABUK','Ikinci kabugun (uzun sarjda ve donusumde acilan yumurta) parlakligi ve dolulugu.\n\nAralik: x0 - x100. Varsayilan: x1. x0 = gorunmez.\nx2\'de dolgu tam olur, ustunde sadece parlaklik artar.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'sarj','SARJ AURASI','Ki sarj aurasinin (sarj kabugu) parlakligi.\n\nAralik: x0 - x100. Varsayilan: x1. x0 = sarj aurasi hic cikmaz.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'alev','ALEV VE AKIS','Alevler ve akis: yukselen kureler, halka, catlak darbeleri, kol / bacak parlamasi.\n\nAralik: x0 - x100. Varsayilan: x1. x0 = kapali, x1 = dogal gorunum.\nx1 altinda daha seyrek / soluk, ustunde daha parlak ve dolu alev, orn. 3 ya da 10.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'kivilcim','KIVILCIM','Kivilcimlar: govde ve aura kivilcimlari.\n\nAralik: x0 - x100. Varsayilan: x1. x0 = kapali, x1 = dogal gorunum.\nx1 altinda daha seyrek, ustunde daha parlak kivilcim, orn. 3 ya da 10.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'patlama','PATLAMA','Aura baslangic ve bitis patlamasi.\n\nSadece acilip kapanir: x0 = kapali, x0 ustu = acik, dogal gorunum.\nTikla, 0 ya da 1 yaz, UYGULA ya da Enter.'},{'ucus','UCUS AURASI','Oyunun kendi ucus aurasi: ucarken hizlaninca (boost) govdede acilir.\n\nBizim auramiz acikken hep gizlenir, ikinci kucuk aura olmasin diye.\nBizim aura kapaliyken, orn. Base formda, formun aura rengini alir; deger = parlaklik.\nAralik: x0 - x100. Varsayilan: x1. x0 = hep gizli.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'vucut','VUCUT ALEVI','Vucut alevi: sarj baslarken ayaklardan yukselen alevler ve oyunun govde atesi.\n\nAralik: x0 - x100. Varsayilan: x1. x0 = kapali, x1 altinda daha seyrek.\nx1 ustunde govde atesi, VUCUT ALEVI RENGI: FORM iken daha parlak.\nCok yuksek degerlerde ekran parlamasi (bloom) cok guclenir, FPS biraz dusebilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'}} -- ucus: job 1649; vucut: job 1681
local AURA_SHELL_PARTS={ana=true,kucuk=true,ikinci=true,sarj=true}
local function auraParts()
 local t={};for _,p in ipairs(AURA_PARTS)do t[p[1]]=1 end
 local txt;do local h=io.open(AURA_PARTS_FILE,'r');if h then txt=h:read('a');h:close()end end -- whole file (rd reads 2 lines)
 if txt==nil then local lg=auraBright();for k in pairs(AURA_SHELL_PARTS)do t[k]=lg end;return t end
 for k,v in tostring(txt):gmatch('([%a_]+)%s*=%s*([^\r\n]+)')do local n=tonumber((v:gsub('^%s+',''):match('^[x%%]*([%d%.]+)')))if t[k]~=nil and n and n==n and n<math.huge then t[k]=math.max(0,math.min(100,n))end end -- job 1679 MAX 100
 return t
end
local function setAuraPart(key,x)x=tonumber(x);if not x or x~=x or x==math.huge then return end
 local t=auraParts();t[key]=math.max(0,math.min(100,x)) -- job 1679 MAX 100 (1648: uncapped)
 local out={};for _,p in ipairs(AURA_PARTS)do out[#out+1]=p[1]..'='..numFmt(t[p[1]])end;wr(AURA_PARTS_FILE,table.concat(out,'\n'))end
for _,p in ipairs(AURA_PARTS)do local key,label='auraPart_'..p[1],p[2]
 NEW[key]={key=key,text=function()return'AURA PARLAKLIGI '..label..': x'..numFmt(auraParts()[p[1]])end,on=function()return auraParts()[p[1]]>0 end,file=AURA_PARTS_FILE,
  flip=function()setAuraPart(p[1],auraParts()[p[1]]>0 and 0 or 1)end}
 SWINFO[key]=p[3]
 M.numeric(NEW[key],{title='AURA PARLAKLIGI '..label,min=0,max=100,pre='x',presets={},get=function()return auraParts()[p[1]]end,set=function(x)setAuraPart(p[1],x)end})
end
RESET_SETTINGS[#RESET_SETTINGS+1]=AURA_PARTS_FILE
M.AURA_PARTS_FILE=AURA_PARTS_FILE
-- Claude 2026-11-19 job 1673 AURA_SIZE_PARTS (user: 'her parlaklik satirinin yaninda o parcanin BOYUT satiri olsun, ust sinir yok'): one size row
--  per aura element next to its brightness row, typed box only, default x1, at least x0.1, no maximum; Mods/GokuVisualPreview/aura_size_parts.txt
--  (lines part=value; no other file of that name), read live by goku_dbsz_aura (M.sizeParts); final scale = AURA BOYUTU x part x fits; joins
--  MODU SIFIRLA. No UCUS row: its element is not identified yet (job 1672 probe).
local AURA_SIZE_PARTS_FILE=GV..'aura_size_parts.txt'
local AURA_SIZE_PARTS={{'ana','ANA AURA','Ana aura kabugunun (yumurta) boyutu.\n\nAna kabugun basladigi yerden yukari ve yana buyur.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'kucuk','KUCUK AURA','Kucuk auranin (dalga yumurtasi) boyutu.\n\nAna kabugun alt noktasindan buyur.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'ikinci','IKINCI KABUK','Ikinci kabugun (uzun sarjda ve donusumde acilan yumurta) boyutu.\n\nAna kabugun alt noktasindan buyur.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'sarj','SARJ AURASI','Ki sarj aurasinin boyutu.\n\nAna kabugun alt noktasindan buyur.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'alev','ALEV VE AKIS','Alevlerin ve akisin boyutu: kureler, halka, catlak darbeleri, kol / bacak parlamasi.\n\nAna kabugun alt noktasindan buyur; x1 disinda ayri bir kopyayla cizilir, biraz daha FPS harcar.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'kivilcim','KIVILCIM','Kivilcimlarin boyutu (alani).\n\nAna kabugun alt noktasindan buyur; x1 disinda ayri bir kopyayla cizilir, biraz daha FPS harcar.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'patlama','PATLAMA','Aura baslangic ve bitis patlamasinin boyutu.\n\nPatlama alttan degil, kendi merkezinden buyur.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'vucut','VUCUT ALEVI','Vucut alevinin boyutu.\n\nAyak alevleri ana kabugun alt noktasindan buyur; x1 disinda ayri kopyayla cizilir, biraz daha FPS harcar.\nGovde atesi kendi olcegiyle buyur.\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1. AURA BOYUTU ile carpilir.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'}}
local function auraSizeParts()
 local t={};for _,p in ipairs(AURA_SIZE_PARTS)do t[p[1]]=1 end
 local txt;do local h=io.open(AURA_SIZE_PARTS_FILE,'r');if h then txt=h:read('a');h:close()end end
 for k,v in tostring(txt or''):gmatch('([%a_]+)%s*=%s*([^\r\n]+)')do local n=tonumber((v:gsub('^%s+',''):match('^[x%%]*([%d%.]+)')))if t[k]~=nil and n and n==n and n<math.huge then t[k]=math.max(.1,n)end end
 return t
end
local function setAuraSizePart(key,x)x=tonumber(x);if not x or x~=x or x==math.huge then return end
 local t=auraSizeParts();t[key]=math.max(.1,x)
 local out={};for _,p in ipairs(AURA_SIZE_PARTS)do out[#out+1]=p[1]..'='..numFmt(t[p[1]])end;wr(AURA_SIZE_PARTS_FILE,table.concat(out,'\n'))end
for _,p in ipairs(AURA_SIZE_PARTS)do local key,label='auraSizePart_'..p[1],p[2]
 NEW[key]={key=key,text=function()return'AURA BOYUTU '..label..': x'..numFmt(auraSizeParts()[p[1]])end,on=function()return math.abs(auraSizeParts()[p[1]]-1)>1e-6 end,file=AURA_SIZE_PARTS_FILE,
  flip=function()setAuraSizePart(p[1],1)end}
 SWINFO[key]=p[3]
 M.numeric(NEW[key],{title='AURA BOYUTU '..label,min=.1,max=math.huge,range='x0.1 ve ustu (sinir yok)',pre='x',presets={},get=function()return auraSizeParts()[p[1]]end,set=function(x)setAuraSizePart(p[1],x)end})
end
RESET_SETTINGS[#RESET_SETTINGS+1]=AURA_SIZE_PARTS_FILE
-- Claude 2026-11-20 job 1686 AURA_DENSITY (user approved 'density instead of light'): AURA YOGUNLUGU ALEV VE AKIS / KIVILCIM, 0 - 10, default 0,
--  typed box only, Mods/GokuVisualPreview/aura_density_parts.txt (lines part=value; no other file of that name), read live by goku_dbsz_aura
--  (M.densityParts, GokuDensity of the job-1685 materials); joins MODU SIFIRLA.
local AURA_DENSITY_FILE=GV..'aura_density_parts.txt'
local AURA_DENSITY={{'alev','ALEV VE AKIS','Alevlerin ve akisin yogunlugu: alev isik eklemek yerine kendi rengini arka planin ustune boyar; acik renkli zeminde de dolu gorunur.\n\nAralik: 0 - 10. Varsayilan: 0 = kapali, bugunku gorunum.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'},{'kivilcim','KIVILCIM','Kivilcimlarin yogunlugu: kivilcim kendi rengini arka planin ustune boyar; acik renkli zeminde de gorunur.\n\nAralik: 0 - 10. Varsayilan: 0 = kapali, bugunku gorunum.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1-3 sn icinde gelir.'}}
local function auraDensity()
 local t={};for _,p in ipairs(AURA_DENSITY)do t[p[1]]=0 end
 local txt;do local h=io.open(AURA_DENSITY_FILE,'r');if h then txt=h:read('a');h:close()end end
 for k,v in tostring(txt or''):gmatch('([%a_]+)%s*=%s*([^\r\n]+)')do local n=tonumber((v:gsub('^%s+',''):match('^[x%%]*([%d%.]+)')))if t[k]~=nil and n and n==n and n<math.huge then t[k]=math.max(0,math.min(10,n))end end
 return t
end
local function setAuraDensity(key,x)x=tonumber(x);if not x or x~=x or x==math.huge then return end
 local t=auraDensity();t[key]=math.max(0,math.min(10,x))
 local out={};for _,p in ipairs(AURA_DENSITY)do out[#out+1]=p[1]..'='..numFmt(t[p[1]])end;wr(AURA_DENSITY_FILE,table.concat(out,'\n'))end
for _,p in ipairs(AURA_DENSITY)do local key,label='auraDensity_'..p[1],p[2]
 NEW[key]={key=key,text=function()return'AURA YOGUNLUGU '..label..': '..numFmt(auraDensity()[p[1]])end,on=function()return auraDensity()[p[1]]>0 end,file=AURA_DENSITY_FILE,
  flip=function()setAuraDensity(p[1],auraDensity()[p[1]]>0 and 0 or 3)end}
 SWINFO[key]=p[3]
 M.numeric(NEW[key],{title='AURA YOGUNLUGU '..label,min=0,max=10,presets={},get=function()return auraDensity()[p[1]]end,set=function(x)setAuraDensity(p[1],x)end})
end
RESET_SETTINGS[#RESET_SETTINGS+1]=AURA_DENSITY_FILE
-- Claude 2026-11-19 job 1681 BODY_FIRE_COLOUR: VUCUT ALEVI RENGI FORM / ORIJINAL (default ORIJINAL), Mods/GokuVisualPreview/aura_bodyfire_color.txt
local BODYFIRE_COLOR_FILE=GV..'aura_bodyfire_color.txt'
local function bodyFireForm()return((rd(BODYFIRE_COLOR_FILE)or''):lower():match('^%s*form'))~=nil end
NEW.auraBodyFireColor={key='auraBodyFireColor',text=function()return bodyFireForm()and'VUCUT ALEVI RENGI: FORM'or'VUCUT ALEVI RENGI: ORIJINAL'end,on=bodyFireForm,file=BODYFIRE_COLOR_FILE,
 flip=function()wr(BODYFIRE_COLOR_FILE,bodyFireForm()and'orig'or'form')end}
SWINFO.auraBodyFireColor='Oyunun govde atesinin rengi.\n\n   ORIJINAL: oyunun kendi rengi (varsayilan)\n   FORM: formun aura rengi x VUCUT ALEVI parlakligi\n\nAtesin renk parametresi yoksa renk degismez.'
RESET_SETTINGS[#RESET_SETTINGS+1]=BODYFIRE_COLOR_FILE
-- Claude 2026-11-22 job 2230 AURA_LIGHT (user-approved 22.11, diagrams aura_isik_mesafe.png / aura_isik_akici.png): AYARLAR > OYNANIS > AURA >
--  AURA ISIGI: ACIK / KAPALI (default ACIK) + AURA ISIGI PARLAKLIK x0.25 - x3 (0.25 steps, default x1). Files Mods/GokuVisualPreview/
--  aura_light.txt (off = KAPALI) and aura_light_bright.txt (the factor), read live (1 s) by GokuVisualPreview goku_aura_light; both join
--  MODU SIFIRLA. No new top-level local (do block).
do local LF,BF=GV..'aura_light.txt',GV..'aura_light_bright.txt'
 local function lightOn()return not((rd(LF)or''):lower():match('^%s*off'))end
 local function snap(x)return math.max(.25,math.min(3,math.floor(x/.25+.5)*.25))end
 local function lightMul()local v=tonumber((((rd(BF))or''):match('[%d%.]+'))or'');if not v or v~=v or math.abs(v)==math.huge then return 1 end;return snap(v)end
 local function setLightMul(x)x=tonumber(x);if not x or x~=x or math.abs(x)==math.huge then return end;wr(BF,numFmt(snap(x)))end
 NEW.auraLight={key='auraLight',text=function()return lightOn()and'AURA ISIGI: ACIK'or'AURA ISIGI: KAPALI'end,on=lightOn,file=LF,
  flip=function()wr(LF,lightOn()and'off'or'on')end}
 SWINFO.auraLight="Aura gorunurken formun aura renginde, alev gibi titreyen ve nefes alan bir isik zemini, duvarlari ve yakindaki karakterleri aydinlatir.\n\n   ACIK: isik yanar (varsayilan)\n   KAPALI: isik yok\n\nMesafe: normal aura 8 m, ki sarji 15 m, donusum aninda 25 m parlama.\nGolgesiz tek isik. F4 kapaliyken, aurasiz Base formda, oyun menusunde ve ara sahnelerde yanmaz."
 NEW.auraLightBright={key='auraLightBright',text=function()return'AURA ISIGI PARLAKLIK: x'..numFmt(lightMul())end,on=function()return math.abs(lightMul()-1)>1e-6 end,file=BF,
  flip=function()local g=lightMul();setLightMul(g<3-1e-6 and g+.25 or .25)end}
 SWINFO.auraLightBright="Aura isiginin parlaklik kati; sadece isigin gucu degisir, aura, renk ve mesafe ayni kalir.\n\nAralik: x0.25 - x3, 0.25'lik adimlar (en yakin adima yuvarlanir). Varsayilan: x1.\nTikla, deger yaz, UYGULA ya da Enter. Yeni deger 1 sn icinde gelir."
 M.numeric(NEW.auraLightBright,{title='AURA ISIGI PARLAKLIK',min=.25,max=3,pre='x',presets={},get=lightMul,set=setLightMul})
 RESET_SETTINGS[#RESET_SETTINGS+1]=LF;RESET_SETTINGS[#RESET_SETTINGS+1]=BF
end
-- Claude 2026-11-22 job 2260 CHARGE_TINT (user 22.11 14:28 'sarj alirken f4 kapali olunca oyunun kendi aurasi cikiyor ... acik ve forma gore (renk)'): AYARLAR >
--  OYNANIS > AURA > OYUN SARJ AURASI: ACIK (default, the game's own colour) / FORMA GORE (the form's aura colour). File
--  Mods/GokuVisualPreview/charge_aura_color.txt ('form' = FORMA GORE), read live (1 s) by GokuVisualPreview goku_charge_tint; joins MODU
--  SIFIRLA. No new top-level local (do block).
do local CF=GV..'charge_aura_color.txt'
 local function byForm()return((rd(CF)or''):lower():match('^%s*form'))~=nil end
 NEW.chargeAuraColor={key='chargeAuraColor',text=function()return byForm()and'OYUN SARJ AURASI: FORMA GORE'or'OYUN SARJ AURASI: ACIK'end,on=byForm,file=CF,
  flip=function()wr(CF,byForm()and'on'or'form')end}
 SWINFO.chargeAuraColor="Oyunun kendi ki sarj aurasi: F4 kapaliyken sarj alirken cikan mavi aura.\n\n   ACIK: oyunun kendi rengi (varsayilan)\n   FORMA GORE: formun aura rengine boyanir: SSJ altin, Blue mavi, Rose pembe, God kirmizi, UI gumus, Broly yesil ve digerleri\n\n1 sn icinde gecerli olur."
 RESET_SETTINGS[#RESET_SETTINGS+1]=CF
end
-- Claude 2026-11-23 job 2420 SKILL_DMG (user 00:12 'hepsini 10 kat zayiflat'): AYARLAR > OYNANIS > DOVUS > MOD SKILL HASARI, x0.01 - x10, default
--  x0.1: the damage of every player skill the mod adds (goku_skill_damage.lua, same Lua state; GokuMod CIFT SALDIRI reads the same file).
--  File Mods/GokuKameMenu/skill_damage.txt (plain factor, none = x0.1), read every 1 s; joins MODU SIFIRLA. Module missing -> no row. do block.
do local okSD,SD=pcall(require,'goku_skill_damage')
 if okSD and type(SD)=='table'and SD.factor and SD.set then
  local function sdGet()local ok,x=pcall(SD.factor);if ok and type(x)=='number'and x==x then return x end;return SD.DEFAULT end
  local function sdSet(x)pcall(SD.set,x)end
  local SDS={.05,.1,.25,.5,1,2}
  NEW.skillDmg={key='skillDmg',text=function()return'MOD SKILL HASARI: x'..numFmt(sdGet())end,on=function()return math.abs(sdGet()-SD.DEFAULT)>1e-6 end,file=SD.FILE,
   flip=function()local g=sdGet();local n=SDS[1];for _,v in ipairs(SDS)do if v>g+1e-6 then n=v;break end end;sdSet(n)end}
  SWINFO.skillDmg="Modun ekledigi skillerin hasar carpani.\n\n   Kamehameha ve ozel isinlar, isin patlamasi, RUSH, GENKIDAMA, KARSI SALDIRI, DBSZ vuruslari, CIFT SALDIRI, Colossal Blast\n   Oyunun kendi saldirilari, yoldaslar, rakipler ve canin yuzdesi kadar vuran hasarlar degismez\n\nAralik: x0.01 - x10. Varsayilan: x0.1 (10 kat zayif). x1 = eski hasar.\nTikla, deger yaz, UYGULA ya da Enter. 1 sn icinde gecerli olur."
  M.numeric(NEW.skillDmg,{title='MOD SKILL HASARI',min=SD.MIN,max=SD.MAX,pre='x',presets=SDS,get=sdGet,set=sdSet})
  RESET_SETTINGS[#RESET_SETTINGS+1]=SD.FILE
 end
end
-- Claude 2026-11-22 job 2390 WING_SIZE (user 21:10 'ayarlarimiza da kanadin boyutunu degistirebilecegimiz ayar ekle'): AYARLAR > OYNANIS > GORSEL >
--  KANAT BOYUTU, x0.1 and up (no upper limit), default x1, typed box (job 1645). File Mods/GokuVisualPreview/wing_size.txt (plain factor), read
--  every 1 s by GokuVisualPreview goku_wings (BEYAZ KANAT + FORMA GORE wings of the costume / stash menu); joins MODU SIFIRLA. do block.
do local WF=GV..'wing_size.txt'
 local function wingSize()local v=tonumber((((rd(WF))or''):match('^%s*[xX]?%s*([%d%.]+)'))or'');if not v or v~=v or v==math.huge or v<=0 then return 1 end;return math.max(.1,v)end
 local function setWingSize(x)x=tonumber(x);if not x or x~=x or x==math.huge then return end;wr(WF,numFmt(math.max(.1,x)))end
 local SIZES={.5,.75,1,1.25,1.5,2,3}
 NEW.wingSize={key='wingSize',text=function()return'KANAT BOYUTU: x'..numFmt(wingSize())end,on=function()return math.abs(wingSize()-1)>1e-6 end,file=WF,
  flip=function()local g=wingSize();local n=SIZES[1];for _,v in ipairs(SIZES)do if v>g+1e-6 then n=v;break end end;setWingSize(n)end}
 SWINFO.wingSize="Kanadin boyutu.\n\n   BEYAZ KANAT ve FORMA GORE kanat (kostum menusundeki kanat secimi)\n   Oyunun kendi kanatlari (siyah, altin, kahverengi, mor) degismez\n\nAralik: x0.1 ve ustu, sinir yok. Varsayilan: x1.\nTikla, deger yaz, UYGULA ya da Enter. Yeni boyut 1 sn icinde gelir.\nKanat sirttaki baglanti noktasindan buyur."
 M.numeric(NEW.wingSize,{title='KANAT BOYUTU',min=.1,max=math.huge,range='x0.1 ve ustu (sinir yok)',pre='x',presets=SIZES,get=wingSize,set=setWingSize})
 RESET_SETTINGS[#RESET_SETTINGS+1]=WF
end
-- Claude 2026-11-23 job 2394 WING_OFFSET (user 00:17: 'sabit geri itme yerine kanadi one / arkaya alabilecegimiz bir ayar, varsayilan 0') +
--  job 2396 WING_HEIGHT (user 01:47: KANAT KONUMU limit x10 -> -500 .. 1000 cm; new row KANAT YUKSEKLIGI right under it, same range / rules):
--  AYARLAR > OYNANIS > GORSEL > KANAT KONUMU (minus = forward into the back, plus = backward away from it) and KANAT YUKSEKLIGI (plus = up,
--  minus = down), cm, -500 .. 1000 (minus allowed), default 0 = the anchored wing root on the back with no extra offset; x KANAT BOYUTU (x1 =
--  real cm). Files Mods/GokuVisualPreview/wing_offset.txt / wing_height.txt (plain numbers), read every 1 s by GokuVisualPreview goku_wings;
--  both join MODU SIFIRLA. do block.
do local LO,HI=-500,1000
 local function parseSigned(s)
  if type(s)~='string'then return nil end
  local t=s:lower():gsub('%s+',''):gsub('cm$','')
  local neg=t:sub(1,1)=='-';if neg or t:sub(1,1)=='+'then t=t:sub(2)end
  local v=M.parseNumber(t);if v==nil then return nil end;return neg and-v or v
 end
 local function cmRow(key,file,title,info)
  local function get()local v=tonumber(((((rd(file))or''):match('^%s*([%+%-]?[%d%.]+)'))or''));if not v or v~=v or math.abs(v)==math.huge then return 0 end;return math.max(LO,math.min(HI,v))end
  local function set(x)x=tonumber(x);if not x or x~=x or math.abs(x)==math.huge then return end;wr(file,numFmt(math.max(LO,math.min(HI,x))))end
  NEW[key]={key=key,text=function()return title..': '..numFmt(get())..' cm'end,on=function()return math.abs(get())>1e-6 end,file=file,
   flip=function()local g=get();set(g>=HI-1e-6 and LO or g+5)end}
  SWINFO[key]=info
  M.numeric(NEW[key],{title=title,min=LO,max=HI,range='-500 ile 1000 cm',post=' cm',presets={},get=get,set=set})
  local inp=NEW[key].input;local apply0=inp.apply -- minus values: the shared parseNumber only reads unsigned numbers
  inp.apply=function(s)local v=parseSigned(s);if v==nil then return apply0(s)end
   local c=math.max(LO,math.min(HI,v));set(c)
   if c~=v then pcall(function()require('goku_toast').push('SINIR: '..numFmt(c)..' cm  (-500 ile 1000 cm)',{R=1,G=.8,B=.3},3)end)end
   return true end
  RESET_SETTINGS[#RESET_SETTINGS+1]=file
 end
 cmRow('wingOffset',GV..'wing_offset.txt','KANAT KONUMU',"Kanadin sirta gore konumu, cm.\n\n   0: kanat koku sirtta (varsayilan)\n   Eksi: kanat one, govdeye dogru gelir\n   Arti: kanat geriye, sirttan uzaklasir\n\nAralik: -500 ile 1000 cm. Varsayilan: 0.\nTikla, deger yaz, UYGULA ya da Enter. Yeni konum 1 sn icinde gelir.\nBEYAZ KANAT ve FORMA GORE kanat; KANAT BOYUTU ile birlikte olceklenir (x1'de gercek cm).")
 cmRow('wingHeight',GV..'wing_height.txt','KANAT YUKSEKLIGI',"Kanadin yuksekligi, cm.\n\n   0: kanat koku sirtta (varsayilan)\n   Arti: kanat yukari cikar\n   Eksi: kanat asagi iner\n\nAralik: -500 ile 1000 cm. Varsayilan: 0.\nTikla, deger yaz, UYGULA ya da Enter. Yeni yukseklik 1 sn icinde gelir.\nBEYAZ KANAT ve FORMA GORE kanat; KANAT BOYUTU ile birlikte olceklenir (x1'de gercek cm).")
end
-- Claude 2026-11-21 job 2170 BEAM_SIZE (user 21.11 'skilin hangi yuzdeler arasi boyutunu ayarlayabilecegimiz ayarda gelsin secenekler: ARASINDA: %100
--  oranindaki boyut maks boyut secilir ve ona gore altindaki %'likler olceklendirilir / Sabit: bir kat belirlenir ve isin %'desi ne olursa olsun o
--  boyutta cikar'): AYARLAR > ISIN VE PATLAMA > ISIN BOYUTU: ARASINDA / SABIT (click flips) + ISIN BOYUTU KATI x0.25 - x5 (typed box, rounded to
--  0.25 steps), default ARASINDA x1 = the old sizes. File Mods/GokuKameMenu/beam_size.txt (kamehameha_beam_size.lua, same Lua state as the
--  beam engine: M.set updates it at once); joins MODU SIFIRLA (+ resetMemory reload). Module missing -> the rows are simply not shown.
-- CLAUDE 3002 NO_DETONATION (user 27.11 01:56 'Patlama yok: %75-%100 arasinda patlama olmayacak, isin topragi delmeye devam edecek'):
--  ISIN PATLAMASI: VAR / YOK (Mods/GokuKameMenu/kame_no_detonation.txt = on -> no release explosion / crater; the drill while firing stays).
do local F=GK..'kame_no_detonation.txt';local function off()local v=rd(F);return(v or''):lower():match('^%s*on')~=nil end
 NEW.noDetonation={key='noDetonation',text=function()return off()and'ISIN PATLAMASI: YOK'or'ISIN PATLAMASI: VAR'end,on=function()return not off()end,file=F,flip=function()wr(F,off()and'off'or'on')end}
 SWINFO.noDetonation="Sarjli isin (%75 - %100) birakilinca patlasin mi.\n\n   VAR: birakinca temas noktasinda buyuk patlama + krater (eski davranis)\n   YOK: patlama ve krater olmaz; isin atilirken topragi delmeye devam eder, birakinca sadece biter\n\nKamehameha ailesi, Final Flash, Galick Gun ve diger sarjli isinlar."
 RESET_SETTINGS[#RESET_SETTINGS+1]=F
end
do local okBS,BS=pcall(require,'kamehameha_beam_size')
 if okBS and type(BS)=='table'then
  NEW.beamSizeMode={key='beamSizeMode',text=function()return BS.mode()=='fixed'and'ISIN BOYUTU: SABIT'or'ISIN BOYUTU: ARASINDA'end,on=function()return BS.mode()=='fixed'end,file=BS.FILE,
   flip=function()BS.set(BS.mode()=='fixed'and'range'or'fixed',BS.mul())end}
  NEW.beamSizeMul={key='beamSizeMul',text=function()return'ISIN BOYUTU KATI: '..BS.label()end,on=function()return BS.mul()~=1 end,file=BS.FILE,
   flip=function()local g=BS.mul();if BS.nextStep then BS.set(BS.mode(),BS.nextStep(g))else BS.set(BS.mode(),g<BS.MAX-1e-6 and g+BS.STEP or BS.MIN)end end} -- job 2172 BEAM_SIZE_MIN: +0.05 below x1, +0.25 from x1
  SWINFO.beamSizeMode="Isinlarin ekranda gorunen kalinligi (sadece gorunus).\nKamehameha ailesi (Gogeta ve Vegito dahil), Final Flash, Galick Gun, Gigantic Cannon ve agiz isini; MANA WAVE ve RAZUL gorunusunde.\n\n   ARASINDA: %100 sarjdaki boyut = ISIN BOYUTU KATI, dusuk sarjlar ayni oranla kuculur (varsayilan)\n   SABIT: her sarjda %100 boyutu x ISIN BOYUTU KATI\n\nHitbox, toprak delme genisligi, uzunluk, hasar, ki, patlama ve krater degismez.\nSpecial Beam Cannon etkilenmez. Sonraki atista gecerli." -- job 2171 BEAM_SIZE_VISUAL: visual only
  SWINFO.beamSizeMul="ISIN BOYUTU carpani (sadece gorunus).\n\nAralik: x0.05 - x5, 0.05'lik adimlar (en yakin adima yuvarlanir). Varsayilan: x1 = eski boyutlar.\n   ARASINDA: %100 sarjdaki boyut bu kat, dusuk sarjlar ona gore kuculur\n   SABIT: her sarjda bu kat\n\nHitbox ve toprak delme degismez.\nTikla, deger yaz, UYGULA ya da Enter.\nKi menusunden basinca: x1 altinda +0.05, x1 ve ustunde +0.25, x5'ten sonra x0.05." -- job 2172 BEAM_SIZE_MIN: x0.05 - x5
  M.numeric(NEW.beamSizeMul,{title='ISIN BOYUTU KATI',min=BS.MIN,max=BS.MAX,pre='x',presets={},get=BS.mul,set=function(x)BS.set(BS.mode(),x)end})
  RESET_SETTINGS[#RESET_SETTINGS+1]=BS.FILE
  do local okSS,SS=pcall(require,'manawave_sphere_size') -- Claude 2026-11-21 job 2138 MANA_SPHERE_SIZE (user: 'o top icin ayri bir boyut degistirme secenegi gelsin'): the MANA WAVE sphere's own size
   if okSS and type(SS)=='table'then
    NEW.manaSphere={key='manaSphere',text=function()return'MANA WAVE KURESI: '..SS.label()end,on=function()return SS.mul()~=1 end,file=SS.FILE,
     flip=function()local g=SS.mul();SS.set(g<SS.MAX-1e-6 and g+SS.STEP or SS.MIN)end}
    SWINFO.manaSphere="MANA WAVE gorunumunde isinin elindeki beyaz parlak kurenin boyutu.\n\nAralik: x0 - x5, 0.25'lik adimlar (en yakin adima yuvarlanir). Varsayilan: x1 = simdiki boyut.\nx0 = KAPALI: kure hic cikmaz.\nSadece kure degisir; isin, el topu ve carpma efekti ayni kalir.\nTikla, deger yaz, UYGULA ya da Enter."
    M.numeric(NEW.manaSphere,{title='MANA WAVE KURESI',min=SS.MIN,max=SS.MAX,pre='x',presets={},get=SS.mul,set=function(x)SS.set(x)end})
    RESET_SETTINGS[#RESET_SETTINGS+1]=SS.FILE
   end
  end
 else print('[GokuKameMenu] SETTINGS beam size rows unavailable: '..tostring(BS)..'\n')end
end
-- CLAUDE 2680 ECO_MOVE (user 23.11 23:36 screenshot of the ECO MENU: 'KAMERA UZAKLIGI'ni AYARLAR > KAMERA'ya, 'KAME SARJ HIZI'ni ISINLAR'a tasi,
--  ECO'dan kaldir'): AYARLAR > KAMERA > KAMERA UZAKLIGI (%10 - %1000, default %100) and AYARLAR > ISIN VE PATLAMA > KAME SARJ HIZI (x1 - x2,
--  default x1; 100 - 200 typed = percent, as in the ECO box). Same modules, files and parsing as the old ECO rows: goku_camera_distance.set
--  (camera_percent.txt, applied by its 50 ms loop) and goku_kame_speed.set (kame_charge_speed.txt, read by kamehameha.lua through factor());
--  same Lua state, so a new value works at once and the values already saved keep working. The panel had no camera-distance row before
--  (only MODU SIFIRLA / resetMemory knew the file), so nothing is doubled; both files are already in RESET_SETTINGS. Module missing -> no row.
do local okCD,CD=pcall(require,'goku_camera_distance')
 if okCD and type(CD)=='table'and CD.set then
  local LO,HI=tonumber(CD.MIN)or 10,tonumber(CD.MAX)or 1000
  local function get()local v=tonumber(CD.percent);if not v or v~=v then return 100 end;return v end
  local function set(x)x=tonumber(x);if not x or x~=x or math.abs(x)==math.huge then return end;pcall(CD.set,numFmt(math.max(LO,math.min(HI,x))))end
  local CDS={50,75,100,125,150,200,300,500,1000}
  NEW.cameraDist={key='cameraDist',text=function()return'KAMERA UZAKLIGI: %'..numFmt(get())end,on=function()return math.abs(get()-100)>1e-6 end,file=GK..'camera_percent.txt',
   flip=function()local g=get();local n=CDS[1];for _,v in ipairs(CDS)do if v>g+1e-6 then n=v;break end end;set(n)end}
  SWINFO.cameraDist="Kameranin karaktere uzakligi, yuzde olarak.\n\n   %100: oyunun normal uzakligi (varsayilan)\n   %100 ustu: kamera geri gider (%200 = iki kat uzak)\n   %100 alti: kamera yaklasir\n\nAralik: %10 - %1000. Varsayilan: %100.\nTikla, deger yaz, UYGULA ya da Enter. Hemen gecerli olur.\nEskiden ECO MENU'deydi; kayitli degerin aynen gecerli."
  M.numeric(NEW.cameraDist,{title='KAMERA UZAKLIGI',min=LO,max=HI,pre='%',presets=CDS,get=get,set=set})
 else print('[GokuKameMenu] SETTINGS camera distance row unavailable: '..tostring(CD)..'\n')end
end
do local okKS,KS=pcall(require,'goku_kame_speed')
 if okKS and type(KS)=='table'and KS.set then
  local LO,HI=tonumber(KS.MIN)or 1,tonumber(KS.MAX)or 2
  local function get()local v=tonumber(KS.speed);if not v or v~=v then return 1 end;return v end
  local function set(x)x=tonumber(x);if not x or x~=x or math.abs(x)==math.huge then return end;pcall(KS.set,numFmt(math.max(LO,math.min(HI,x))))end
  local KSS={1,1.25,1.5,1.75,2}
  NEW.kameSpeed={key='kameSpeed',text=function()return'KAME SARJ HIZI: x'..numFmt(get())end,on=function()return math.abs(get()-1)>1e-6 end,file=GK..'kame_charge_speed.txt',
   flip=function()local g=get();local n=KSS[1];for _,v in ipairs(KSS)do if v>g+1e-6 then n=v;break end end;set(n)end}
  SWINFO.kameSpeed="Kamehameha'nin sarj olma hizi.\n\n   x1: normal hiz (varsayilan)\n   x2: iki kat hizli, tam sarj yarim surede\n\nAralik: x1 - x2. Varsayilan: x1.\n100 - 200 yazarsan yuzde sayilir (150 = x1.5).\nTikla, deger yaz, UYGULA ya da Enter. Hemen gecerli olur.\nEskiden ECO MENU'deydi; kayitli degerin aynen gecerli."
  M.numeric(NEW.kameSpeed,{title='KAME SARJ HIZI',min=LO,max=HI,pre='x',presets=KSS,get=get,set=set})
  local inp=NEW.kameSpeed.input;local apply0=inp.apply
  inp.apply=function(s)local v=M.parseNumber(s);if v and v>=100 and v<=200 then return apply0(numFmt(v/100))end;return apply0(s)end -- ECO rule: 100 - 200 = percent (150 = x1.5)
 else print('[GokuKameMenu] SETTINGS kame speed row unavailable: '..tostring(KS)..'\n')end
end
-- Claude 2026-11-25 job 2980 FLASH_TUNE (user: 'bizim ayarlara birkac secenek getir, bu ayarlar o flash acikken gecerli olacak'): AYARLAR >
--  OYNANIS > FLASH: SINIRSIZ IVME / SINIRSIZ ORAN (on|off) and SINIR ORANI (typed number, 0 = the game's value) for the native LIGHTNING
--  skill (Flash Mode). Files Mods/GokuMod/flash_turn|flash_rate|flash_cap.txt (default: no file = off / game value), applied by
--  goku_flash_tune (same Lua state, 75 ms loop + a post-hook on ALS CustomAcceleration) only while FlashMode is on. Module missing -> no rows.
do local okFT,FT=pcall(require,'goku_flash_tune')
 if okFT and type(FT)=='table'and FT.setCap then
  NEW.flashTurn={key='flashTurn',text=function()FT.read();return'SINIRSIZ IVME: '..(FT.S.turn and'ACIK'or'KAPALI')end,on=function()FT.read();return FT.S.turn end,file=FT.FILES.turn,
   flip=function()FT.read(true);FT.setTurn(not FT.S.turn)end}
  SWINFO.flashTurn="Sadece LIGHTNING (Flash) acikken gecerli.\n\n   ACIK: donerken hiz kaybi yok; oyun yon degistirirken ivmeyi x0.2'ye, surtunmeyi x0.4'e dusurur, bu kalkar. Her yonde tam ivme.\n   KAPALI: oyunun kendi davranisi (varsayilan)\n\nYerde gecerli. Ucarken bu ayar yok (ucusta donus cezasi yok)."
  NEW.flashRate={key='flashRate',text=function()FT.read();return'SINIRSIZ ORAN: '..(FT.S.rate and'ACIK'or'KAPALI')end,on=function()FT.read();return FT.S.rate end,file=FT.FILES.rate,
   flip=function()FT.read(true);FT.setRate(not FT.S.rate)end}
  SWINFO.flashRate="Sadece LIGHTNING (Flash) acikken gecerli.\n\n   ACIK: hiz siniri kalkar. Hizlanma oyunun kendi oraninda surer, hiz siniri kalkar; kostukca hizlanmaya devam edersin.\n   KAPALI: oyunun hiz siniri (varsayilan)\n\nACIKKEN SINIR ORANI pasif olur (bu ayar onu ezer).\nYerde ve ucarken gecerli (ucusta hizli ucus hizi sinirsiz, ucus ivmesi oyunun)." -- CLAUDE 2982
  -- CLAUDE 2981 (user: 'sinir orani acik/kapali secenegi olsun'): SINIR ORANI: ACIK / KAPALI (flash_cap_on.txt, default KAPALI); the number row
  --  keeps its value and shows (PASIF) while it is off
  NEW.flashCapOn={key='flashCapOn',text=function()FT.read();return'SINIR ORANI: '..(FT.S.capOn and'ACIK'or'KAPALI')..(FT.S.rate and' (PASIF)'or'')end,on=function()FT.read();return FT.S.capOn and not FT.S.rate end,file=FT.FILES.capOn, -- CLAUDE 2982: SINIRSIZ ORAN wins; CLAUDE 2983: 'on' was swallowed by that comment (F1 attach error)
   flip=function()FT.read(true);FT.setCapOn(not FT.S.capOn)end}
  SWINFO.flashCapOn="Sadece LIGHTNING (Flash) acikken gecerli.\n\n   ACIK: asagidaki SINIR DEGERI kullanilir.\n   KAPALI: oyunun degeri (varsayilan); yazdigin sayi saklanir.\n\nYerde kosu hizi, ucarken hizli ucus hizi."
  local function get()FT.read();return FT.S.capVal or 0 end
  NEW.flashCap={key='flashCap',text=function()local v=get();local t=v>0 and('SINIR DEGERI: '..numFmt(v))or'SINIR DEGERI: OYUNUN DEGERI';if not FT.S.capOn or FT.S.rate then t=t..' (PASIF)'end;return t end,on=function()return FT.S.capOn and not FT.S.rate and get()>0 end,file=FT.FILES.cap,
   flip=function()FT.setCap(0)end}
  SWINFO.flashCap="Sadece LIGHTNING (Flash) acikken gecerli: kosu (sprint) hiz siniri.\n\n   0 ya da bos: oyunun degeri (Flash seviyesine gore 4000 - 10000, varsayilan)\n   Sayi: Flash acikken kosu hizi tam bu olur; kostum / Nimbus carpanlari ustune eklenmez.\n\nAralik: 100 - 1 000 000 (disindaki sayilar sinira cekilir).\nUcarken: hizli ucus hizi (SprintFlySpeed) bu olur; oyunun Flash degeri 120 000.\nTikla, deger yaz, UYGULA ya da Enter. 0 yazinca oyunun degerine doner.\nSadece SINIR ORANI: ACIK iken kullanilir; SINIRSIZ ORAN ACIKSA pasif.\nHizlanma oyunun kendi oraninda devam eder; sinir yukseldikce ona ulasma suresi ayni oranda uzar (sure = sinir / oyunun ivmesi)."
  M.numeric(NEW.flashCap,{title='SINIR DEGERI',min=0,max=FT.MAX,range='0 (oyunun degeri) / 100 - 1000000',pre='',presets={0,5000,10000,50000,100000},get=get,set=function(x)FT.setCap(x)end})
  for _,f in ipairs({FT.FILES.turn,FT.FILES.rate,FT.FILES.cap,FT.FILES.capOn})do RESET_SETTINGS[#RESET_SETTINGS+1]=f end
  M.FLASH_KEYS={'flashTurn','flashRate','flashCapOn','flashCap'}
 else print('[GokuKameMenu] SETTINGS flash rows unavailable: '..tostring(FT)..'\n')end
end
M.AURA_SIZE_PARTS_FILE=AURA_SIZE_PARTS_FILE
-- rows of the Ki menu list (main.lua toggles): wrapped in attach (the Ki menu buttons themselves keep their flip)
local SUPER_VOL_FILE=GV..'superman_volume.txt'
local function superVol()local v=tonumber((((rd(SUPER_VOL_FILE))or''):match('[%d%.]+'))or'');return math.floor(math.max(100,math.min(500,v or 100)))end
local SV={};for v=100,500,25 do SV[#SV+1]=v end
M.NUMERIC_TOGGLES={superVolume={title='SUPERMAN SES',min=100,max=500,pre='%',presets=SV,get=superVol,set=function(x)wr(SUPER_VOL_FILE,tostring(math.floor(math.max(100,math.min(500,x))+.5)))end}}
-- CLAUDE 2650 KEYBINDS (user 23.11 21:34 'ayarlara kisa yol menusu de ekle, F1 (ayarlar menusu) haric butun kisa yollari
--  degistirebilecegimiz menu olsun'): tab KISAYOLLAR (last tab), one sub-tab per goku_keybinds.GROUPS entry, one row 'AKSIYON: TUS' per
--  action. Click = 'BIR TUSA BAS...': the next key (with Ctrl / Shift / Alt held) is saved to Mods/GokuMod/keybinds.txt; Esc = cancel, a
--  click on the same row while it waits = back to the default key, F1 is refused. Orange = changed, red = CAKISMA (two actions on one key:
--  the changed key waits, the default works), ' *' = takes effect after a game restart (RegisterKeyBind keys). TUM KISAYOLLARI SIFIRLA
--  moves keybinds.txt to reset-backup (3 s double press, like MODU SIFIRLA, which now includes the file). Keys are polled only while a row
--  waits for a key (M.kbTick). Module missing -> no tab rows, everything else unchanged.
M.KB_GROUPS={};M.KB_EXTRA={}
M.KB_HELP='Tikla, sonra yeni tusa bas; Ctrl / Shift / Alt ile birlikte olabilir.\nEsc: iptal. Beklerken ayni satira tekrar tikla: varsayilan tus.\nF1 (AYARLAR) atanamaz.'
function M.tabFit(tb,s) -- CLAUDE 2650: tab label font that fits the (narrower) tab button
 if not(tb and tb.tw)then return end
 local Lf=rawget(_G,'GokuL');local shown=s;if type(Lf)=='function'then local ok,v=pcall(Lf,s);if ok and type(v)=='string'then shown=v end end
 local size=math.max(9,math.min(14,math.floor((tb.tw-12)/((M.CHAR_K or .82)*math.max(1,#tostring(shown or''))))))
 if tb.fs~=size then tb.fs=size;pcall(function()local f=tb.text:GetPropertyValue('Font');f.Size=size;tb.text:SetFont(f)end)end
end
do local okKB,KB=pcall(require,'goku_keybinds')
 if okKB and type(KB)=='table'and KB.ACTIONS then
  M.KB=KB
  for gi,gname in ipairs(KB.GROUPS)do M.KB_GROUPS[gi]={gname,{}}end
  local RED={R=.8,G=.18,B=.18,A=.95}
  local function labels(ids)local t={};for _,o in ipairs(ids or{})do t[#t+1]=KB.BY_ID[o].label end;return table.concat(t,', ')end
  for _,a in ipairs(KB.ACTIONS)do
   local key='kb_'..a.id
   NEW[key]={key=key,kb=a.id,
    text=function()
     if M.kbCap and M.kbCap.id==a.id then return a.label..': BIR TUSA BAS... (Esc: iptal)'end
     local s=KB.state();local t=a.label..': '..KB.show(s.stored[a.id])
     if s.clash[a.id]then t=t..'  (CAKISMA)'elseif KB.pending(a.id)then t=t..' *'end
     return t
    end,
    on=function()local s=KB.state();return s.over[a.id]~=nil or s.clash[a.id]~=nil or(M.kbCap~=nil and M.kbCap.id==a.id)end,
    colors=setmetatable({},{__index=function(_,i)if i==1 and KB.state().clash[a.id]then return RED end end}),
    note=function()
     local s=KB.state()
     if s.clash[a.id]then return'CAKISMA: '..labels(s.clash[a.id])end
     if KB.pending(a.id)then return'YENIDEN BASLATINCA GECERLI'end
    end,
    flip=function()M.kbClick(a.id)end}
   SWINFO[key]=a.info..'\n\n'..M.KB_HELP
   M.KB_EXTRA[key]=function()
    local s=KB.state();local out={'Varsayilan tus: '..KB.show(a.defB),'Kayitli tus: '..KB.show(s.stored[a.id])}
    if not KB.same(s.eff[a.id],s.stored[a.id])then out[#out+1]='Calisan tus: '..KB.show(s.eff[a.id])end
    if s.clash[a.id]then out[#out+1]='Ayni tustaki: '..labels(s.clash[a.id]);out[#out+1]='Cakisma bitene kadar degisen tus calismaz, varsayilan tus calisir.'end
    out[#out+1]=a.live and'Aninda gecerli olur.'or'Oyunu yeniden baslatinca gecerli olur.'
    return table.concat(out,'\n')
   end
   table.insert(M.KB_GROUPS[a.g][2],key)
  end
  confirmRow('kbResetAll','TUM KISAYOLLARI SIFIRLA',{KB.FILE},'kisayol','KISAYOLLAR SIFIRLANDI')
  do local f0=NEW.kbResetAll.flip;NEW.kbResetAll.flip=function()M.kbCap=nil;f0();KB.cacheAt=nil end end
  SWINFO.kbResetAll='Butun kisayollari varsayilan tuslara dondurur.\n\n3 sn icinde iki kez bas.\nDosya silinmez, Mods/GokuMod/reset-backup klasorune tasinir.\nTuslar aninda varsayilana doner.' -- CLAUDE 2652 KEYBINDS_LIVE
  for _,g in ipairs(M.KB_GROUPS)do table.insert(g[2],'kbResetAll')end
  RESET_SETTINGS[#RESET_SETTINGS+1]=KB.FILE
 else print('[GokuKameMenu] SETTINGS keybinds unavailable: '..tostring(KB)..'\n')end
end
local TABS={
 {'ISIN VE PATLAMA',{'beamVisual','galickVisual','beamSizeMode','beamSizeMul','manaSphere','kameSpeed','sbcOn','galickHit','color','view','blastFx','destruction','noDetonation'}}, -- job 1401b: + sbcOn (Gohan)
 {'MUZIK VE SES',{'musicMix','vsTrack','musicRepeat','musicGain','combatMusic','superMusic','superVolume','sfxMode','explSfx'}}, -- job 1591: FORM SESI + FUZYON MUZIGI -> OYNANIS > FORMLAR
 -- -- job 1474: + SESLER -- job 1470: + FUZYON MUZIGI
 {'KAMERA',{'lockCamera','cameraDist'}}, -- CLAUDE 2680: + KAMERA UZAKLIGI (was in the ECO menu)
 -- 'dbsz' row removed: the DBSZ layer is shelved (job 735). job 1003: OYNANIS rows are grouped in sub-tabs (all earlier rows kept)
 {'OYNANIS',{},sub={
  {'HAZIR',{'language','preset','profile','swFaststart','swGameGuard','resetMod','resetProgress'}}, -- job 1004 reset rows -- job 1437b COMBO_GUARD: + OYUN GUNCELLEME KONTROLU
  {'DOVUS',{'difficulty','bossX10','mercy','skillDmg','tempo','tempoWheel','tempoInvert','tempoStep','tempoKeep','pxAll','swZenkai','swCombo','stunImmune','npcPunch','flightGuard'}}, -- job 1591: UI/MUI KACINMA + KACINMA GUCU + FORM PASIFLERI + HIZLI FORM GECISI -> FORMLAR
  -- -- job 1437b COMBO_GUARD: + KOMBO SAYACI -- job 1404b: + TEKERLEK ILE ZAMAN / TEKERLEK ADIMI / YAVASLAMAYI KORU (job 1406b: + TEKERLEK YONU)
  -- Claude 2026-11-19 job 1591 FORM_TAB (user 19.11 screenshot: two GAMEPLAY tabs; 'asagidakini form yap ve formlarla ilgili ayarlari da oraya
  --  tasi'): the sub-tab is FORMLAR (EN FORMS, goku_lang) and holds every form row: FORM USTALIGI + NON CANON FORMS first, then FORM PASIFLERI,
  --  HIZLI FORM GECISI (Z), UI/MUI KACINMA, KACINMA GUCU, FORM SESI, FUZYON MUZIGI. Only moved: same rows, files, defaults, reset entries.
  {'FORMLAR',{'swFormMastery','nonCanon','swPassives','swQuickform','dodge','dodgePower','formMusic','fusionMusic'}}, -- job 1588 (user-approved 19.11): FORM USTALIGI + NON CANON FORMS moved out of DOVUS (OYNANIS has sub-tabs only, its own list is never shown)
  {'YETENEK',{'swAfterimage','swKicharge'}}, -- CLAUDE 2440: RUSH KAMERASI removed -- job 1150: Alt+1-4 skills and beam steering shelved
  {'FLASH',M.FLASH_KEYS or{}}, -- CLAUDE 2980 FLASH_TUNE: LIGHTNING (Flash Mode) rows
  {'DUNYA',{'radar','radarNotices','swQuestboard','swTransmission','swTreasure','swSenzu','swDragonballs'}}, -- job 1240: hero select shelved (row removed)
  {'GORSEL',{'powerBar','swPaint','swDaynight','swKeyguide','gokuBody','altbodyHp','tailPhys','tailColor','wingSize','wingOffset','wingHeight','wounds','cutsceneHide'}}, -- job 2390: + KANAT BOYUTU -- job 2192: + ARA SAHNE: OYUN KARAKTERINI GIZLE -- job 1440b: + KUYRUK (KAPALI / SERBEST / DALGA / CANLI) -- job 1646: aura rows -> AURA
  -- Claude 2026-11-19 job 1646 AURA_TAB (user: 'aura icin ayarlarda visual kisminda ozel bir yer acmak, butun aura ayarlarini buraya topla'):
  --  own sub-tab next to GORSEL: AURA BOYUTU (from GORSEL), the per-element AURA PARLAKLIGI rows (replace the single 1644 row), AURA SESI
  --  (from MUZIK VE SES). Only moved: same rows, files, defaults, reset entries. (No other aura row exists in the panel: Kaioken is shelved,
  --  the native / form aura switches are keys (F4) or aura_flow.txt, not rows.)
  {'AURA',{'auraSize','auraLight','auraLightBright','chargeAuraColor','auraPart_ana','auraSizePart_ana','auraPart_kucuk','auraSizePart_kucuk','auraPart_ikinci','auraSizePart_ikinci','auraPart_sarj','auraSizePart_sarj','auraPart_alev','auraSizePart_alev','auraDensity_alev','auraPart_kivilcim','auraSizePart_kivilcim','auraDensity_kivilcim','auraPart_patlama','auraSizePart_patlama','auraPart_vucut','auraSizePart_vucut','auraBodyFireColor','auraPart_ucus','auraVolume'}},
  {'YOLDAS',{'rivalAI','gTeleport','rivalSlam', -- job 1456: rivalRefill / rivalBalance moved to the Numpad 3 panel -- job 1456b: rivalForm too
   'swLoyalty','swCommands','swRage','swCover','swSets','swWeighted','swChamber','swDummy'}},
  {'YUMRUK GUCU',{'punchEffect','punchHitFx','punchGroundFx','punchLight','punchTier','punchDist','punchDistRule','punchSpeed','punchErase','punchStrong','punchEqual','punchWeak','stPunch'}}, -- job 1403b: + FIRLATMA MESAFESI / MESAFE SINIRI -- job 1411b: + FIRLATMA HIZI -- job 1377 PUNCH_TIERS, job 1383 PUNCH_FIX: + HAFIF VURUS, job 1386 PUNCH_AIM_IMPACT: + GUCLU / ESIT / ZAYIF RAKIBI IT
  {'PASIFLER',M.HP_KEYS}, -- job 1397 HERO_PASSIVES2: hero pages (row 1 = KAHRAMAN), the list changes in place
 }},
 {'ISTATISTIK',{'stZenkai','stAch','stFights','stDamage','stKills','stBalls','stArmor','stPassive','stMercy'}}, -- job 810
}
if M.KB then TABS[#TABS+1]={'KISAYOLLAR',{},sub=M.KB_GROUPS}end -- CLAUDE 2650 KEYBINDS: last tab (the tab indices before it are unchanged)
local INFO={
 xlines='Sparking ZERO\'dan ek savas replikleri: dovus baslangici, zafer, dusuk can, donusum, agir darbe sonrasi ve uzun dovuslerde.',
 cdialog='Yoldasla dovuse girince, yoldas rush / cift saldiri yapinca ve fuzyon dansinda karakterler birbirine SZ replikleriyle seslenir.',
 targetCard='Kilitlendigin rakibin ustunde kucuk kart: adi, can cubugu (%) ve gucu. Sadece gosterir, dengeyi degistirmez.',
 powerBar='Ekranin sag kenarinda guc karsilastirma cubugu (log olcek): yesil = sen ustunsun, kirmizi = rakip, sari = esit.',
 pxAll='Form pasiflerini ve gece / dolunay gucunu birlikte acar / kapatir.',
 gokuBody='Goku modeli. B tusu da NORMAL / ALTERNATIF arasinda gecer.\n\n   NORMAL: bizim Goku vucudu (varsayilan)\n   ALTERNATIF: daha kasli vucut\n\nALTERNATIF\'te BASE, SSJ, SSJ2, SSJ3, SSB ve MUI formlarinda F2 kostum menusunde 3 kostum cikar: ORIJINAL GI, YARISI YIRTIK, TAMAMEN YIRTIK.\nSSG, UI ve SSJ4 normal vucut ve normal kostumlerle kalir.', -- job 1822 / 1831 / 1899 / 1962 (canon forms)
 stPassive='O anki formun pasifi, Ultra Ego disindaki ek guc carpani (gece).',
 beamVisual='Kamehameha ve ayni motoru kullanan isinlarin gorunusu: MANA WAVE ya da eski RAZUL isini.',
 galickVisual='Galick Gun icin ayri isin gorunusu (Vegeta / Trunks ailesi).',
 sbcOn='Gohan: SPECIAL BEAM CANNON karti, Galick Gun\'in yerindeki ikinci isin.\n\nDelici isin: patlama, krater, yikim ve alan hasari yok.\nSadece isinin degdigi hedefler Galick Gun hasari alir; tum hasar azaltmalarini ve blogu deler.\nMenzil Galick Gun gibi; isin parmak ucundan cikar, boyutu sarjla x1 - x2.\nKAPALI: kart yok, yoldas Gohan da kullanmaz.', -- job 1401b (job 1406b: no explosion / crater)
 galickHit='RAZUL isini carptigi yerde Galick Gun\'in carpma efektini gosterir.',
 color='Isin rengi: forma gore ya da hep mavi.',
 view='TEMIZ: isinin elindeki buyuk koku gizler, ekran temiz kalir.',
 blastFx='Patlama modu (ESKI / TEMIZ) ve ek patlama efektleri listesini acar.',
 destruction='Isin sarjina gore cevre yikimi.\n\n   %75 - %99: yerleske yikimi\n   %100: gezegen yikim animasyonu',
 combatMusic='Dovus muzigini neyin baslatacagini secer.\n\n   OYUN GIBI: oyunun kendi savas isareti\n   OYUN + DOVUS: gercek dovuslerde de: hasar alinca / verince ya da bir dusman sana saldirinca\n   KILITLI HEDEF: sadece bir hedefe kilitlenince\n\nOYUN + DOVUS: kilit degisse ya da kalksa da muzik surer; son dovus isaretinden 10 sn sonra kisilarak biter.\nKILITLI HEDEF: kilit baska hedefe gecse de ayni sarki surer; kilit kalkinca 10 sn sonra kisilarak biter.\nBu 10 sn icinde yeni dovus ya da kilit gelirse ayni sarki kaldigi yerden devam eder.\nMUZIK ayari gecerlidir.',
 formMusic='Donusum muzigi.\n\n   ILK SEFER: sadece ilk donusumde (varsayilan)\n   HER SEFER: her donusumde\n   KAPALI: calmaz; Gogeta / Vegito calma listesi de calmaz',
 musicMix="Hangi muzigin calacagini secer.\n\n   VANILLA: dovuslerde oyunun kendi muzigi, bizim muziklerimiz calmaz\n   DRAGON BALL: oyunun muzigi hic calmaz; dovuslerde bizim Dragon Ball muziklerimiz (rastgele)\n   LISTE: oyunun muzigi hic calmaz; dovuslerde sadece VS MUZIK LISTESI'nde isaretli sarkilar\n   VANILLA + DRAGON BALL: dovuslerde bizim muziklerimiz, dovus disinda oyunun muzigi (varsayilan)\n   SUREKLI: VS MUZIK LISTESI her zaman calar, dovuste de disinda da; oyunun muzigi hic calmaz\n\nSUREKLI: dovus basi / sonu, kilit, VS MUZIK ayari, menu ve harita degisimi sarkiyi kesmez.\nSUREKLI'de SIRA, SARKI TEKRARI ve MUZIK SESI gecerli.\nListe bossa LISTE ve SUREKLI, Dragon Ball muziklerimizden rastgele calar.\nForm, fuzyon ve Superman muzikleri kendi satirlarina gore calar; SUREKLI'de liste sarkisi o sirada duraklar, sonra devam eder.", -- job 1470, job 1487 SUREKLI
 vsTrack="Tikla: sarki listesi acilir, calmasini istediklerine tik at.\n\nIsaretli sarkilar MUZIK: LISTE modunda dovuslerde, MUZIK: SUREKLI modunda her zaman calar.\nSarki bitince SARKI TEKRARI ayarina gore devam eder.\nListe bossa bu modlar Dragon Ball muziklerimizden rastgele calar.", -- job 1470, job 1487
 musicRepeat='Sarki bitince ne olacagini secer.\n\n   TEKRARLA: dovusun ilk sarkisi dovus boyunca calar, bitince bastan baslar\n   DEVAM ET: listeden siradaki sarki gelir, SIRA ayarina gore (varsayilan)\n\nDonusum, fuzyon ya da Superman muzigi araya girerse sarki durur, sonra kaldigi yerden devam eder.',
 musicGain='Bizim ekledigimiz tum muziklerin sesi.\n\nAralik: x0 - x10. Varsayilan: x1. x0 = sessiz.\nTikla, deger yaz, UYGULA ya da Enter.\nCok yuksek degerlerde motor sesi sinirlayabilir.',
 superMusic='Superman kostumunde ucarken muzik.',
 superVolume='Superman muziginin ses seviyesi (%100-%500).',
 lockCamera='Kilitlenince kameranin davranisi.\n\n   HEDEFE: kamera rakibe doner\n   SERBEST: kilit kalir, kamera sende',
 tempo='Guce gore zaman: rakipten gucluysen dunya yavaslar, sen normal hizda kalirsin (yavas cekim).\n\n   KAPALI: zaman normal (varsayilan)\n   KILIT HEDEF: kilitli hedefe gore\n   EN GUCLU: 60 m icindeki en guclu dusmana gore\n\nRakip senden gucluyse dunya normal kalir, o rakip hizlanir; en fazla 10 kat.',
 difficulty="Sen ve yoldaslarin haric herkesin CANI ve HASARI secilen carpanla artar; yakin dovus, mermi ve isin hasari dahil:", -- job 2173 ZORLUK_INFO (user 21.11 'zorluk aciklamasi cok daginik'): intro only; the level list (current one marked) + boss /
 --  live / Numpad 3 lines come from M.INFO_EXTRA.difficulty. Was one paragraph (job 1410b); its Numpad 3 'KOLAY x0.5 .. EFSANE x4' is gone since job 1471
 --  (goku_companion_difficulty POWER = 1 for every level: that ZORLUK only changes the AI).
 bossX10="Bosslara ZORLUK carpaninin ustune gelen ek x2.5.", -- CLAUDE 2550 BOSS_X2_5 -- CLAUDE 2480 BOSS_X10: title only, the options + lines come from M.INFO_EXTRA.bossX10
 dbsz='Goku SSJ formunda DBSZ iskeleti ve DBSZ animasyonlari (deneme). Ara sahnelerde ve ozel skillerde oyunun iskeleti kullanilir.',
 dodge="UI / MUI formlarinda saldirilardan otomatik kacinma.\n\nRakip senden en fazla 10 kat gucluyse: %100.\nDaha guclu rakipte her +5 kat icin dusus:\n   UI: 12.5 puan (50 katta %0)\n   MUI: 5 puan (110 katta %0)\n   MUI2: 2.5 puan (210 katta %0)\n   MUI3: 1.25 puan (410 katta %0)\nCanin %50'nin altindayken eksik her %1 can icin +2 puan.\nKACINMA GUCU sonucu carpar; Kale BERSERK -10 puan.", -- job 1453 DODGE_REWORK
 profile='Tek tikla hazir oyun profili.\n\n   HIKAYE: zorluk WEAKLING (oyunun orijinali), muzik VANILLA + DRAGON BALL\n   DENGELI: zorluk MID-CLASS WARRIORS, muzik VANILLA + DRAGON BALL\n   SANDBOX: zorluk WEAKLING, muzik DRAGON BALL, kacinma gucu %150, yikim acik\n\nUc profil de UI/MUI KACINMA\'yi acar.\nSonra her ayari tek tek degistirebilirsin; elle degisince PROFIL: OZEL yazar.',
 radar='Ekranin sol ustunde Bulma tarzi ejder topu radari, sadece toplarin oldugu haritalarda.\n\nTuruncu noktalar: toplanmamis toplar; 1500 m disindakiler kenarda.\nM tusu da acar / kapar.',
 stZenkai='Saiyan Zenkai: cani %20 altina dusup tamamen iyilestiginde kalici +%25 guc. Toplam sayi ve carpan.',
 stAch='Acilan basarimlar ve son acilan.',
 stFights='Toplam dovus sayisi ve en uzun dovusun suresi (bundan sonraki dovuslerden sayilir).',
 stDamage='Tum dovuslerde rakiplere verilen toplam hasar.',
 stKills='Tum dovuslerde yenilen dusman sayisi.',
 stBalls='Su an elindeki ejder toplari ve Shenron\'dan istenen dilek sayisi.',
 stArmor='Shenron dilegi ile guclendirilen zirh parcalarinin carpanlari (H=kask, U=ust, L=alt).',
 dodgePower="Kacinma sansinin carpani.\n\nGuc orani ve dusuk can bonusundan sonra uygulanir; sonuc %0 - %100 arasinda kalir.\nAralik: %50 - %150. Varsayilan: %100.\nTikla, deger yaz, UYGULA ya da Enter.", -- job 1453
}
for k,v in pairs(SWINFO)do if INFO[k]==nil then INFO[k]=v end end -- job 1003
local function make(outer,canvas,cls,name,x,y,w,h,z)
 local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..cls),outer,FName(name),0,0,false,false,nil);assert(valid(o),'settings widget '..name)
 local s=canvas:AddChildToCanvas(o);s:SetMinimum({X=.5,Y=.5});s:SetMaximum({X=.5,Y=.5});s:SetPosition({X=x,Y=y});s:SetSize({X=w,Y=h});s:SetZOrder(z)
 o:SetVisibility(1);return o
end
local function text(outer,canvas,name,x,y,w,h,size,z)
 local t=make(outer,canvas,'TextBlock',name,x,y,w,h,z)
 pcall(function()local f=t:GetPropertyValue('Font');f.Size=size;t:SetFont(f)end)
 pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=.85,G=.88,B=.95,A=1},ColorUseRule=0})end)
 pcall(function()t:SetAutoWrapText(true)end)
 return t
end
local POP_N,POP_COLS,POP_DY=30,2,39 -- job 1384 list popup: entries, columns, row step
local function button(outer,canvas,name,x,y,w,h,z) -- job 1384: optional z (list popup)
 local b=make(outer,canvas,'Button',name,x,y,w,h,z or 32)
 local t=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),outer,FName(name..'Text'),0,0,false,false,nil);assert(valid(t))
 b:SetContent(t)
 pcall(function()local f=t:GetPropertyValue('Font');f.Size=14;t:SetFont(f)end);pcall(function()t:SetJustification(1)end)
 pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})end)
 return{button=b,text=t,was=false}
end
local toggles={}
local function def(key)return NEW[key]or toggles[key]end
local PROFILE_FILE='Mods/GokuKameMenu/profile.txt'
local PROFILES={'HIKAYE','DENGELI','SANDBOX'}
local PROFILE_SET={HIKAYE={diff='weakling',mix='mixed',dodge=100},DENGELI={diff='mid',mix='mixed',dodge=100},SANDBOX={diff='weakling',mix='db',dodge=150,destruction=true}} -- job 2175 ZORLUK_12: 'oyunun orijinal zorlugu' = WEAKLING x1 (was low)
function M.profileName()local v=rd(PROFILE_FILE);v=v and v:match('%u+');if not PROFILE_SET[v or'']then return'SEC'end -- job 1434b SETTINGS_AUDIT: OZEL once a profile value was changed by hand
 local p=PROFILE_SET[v];local on,pw=dodge();if difficulty()~=p.diff or mixMode()~=p.mix or not on or pw~=p.dodge then return'OZEL'end
 if p.destruction~=nil then local d=toggles.destruction;if d and d.on then local ok,x=pcall(d.on);if ok and(x==true)~=p.destruction then return'OZEL'end end end
 return v end
function M.applyProfile(name)
 local p=PROFILE_SET[name];if not p then return end
 wr(DIFF_FILE,p.diff);wr(MIX_FILE,p.mix);setDodge(true,p.dodge)
 if p.destruction~=nil then local d=toggles.destruction;if d and d.on and d.on()~=p.destruction then pcall(d.flip)end end
 wr(PROFILE_FILE,name)
end
function M.nextProfile()local cur=M.profileName();local n=PROFILES[1];for i,v in ipairs(PROFILES)do if v==cur then n=PROFILES[i%#PROFILES+1]end end;M.applyProfile(n)end
local function toast(text)pcall(function()require('goku_toast').push(text,{R=.55,G=.85,B=1},2)end)end
local function paint(c,on,col)pcall(function()c.button:SetBackgroundColor(on and(col or{R=.95,G=.62,B=.12,A=.95})or{R=.18,G=.18,B=.26,A=.95})end)end
-- Claude 2026-11-08 job 1405c SETTINGS_INFO_BOX (user 00:18: info texts overlap with 11 rows, a long row label overflows, EN info
--  partly Turkish): one shared info box right of the rows for the hovered row (IsHovered / keyboard focus; the last hovered or
--  clicked row stays): row name, the 'etkisiz' reason and the info, each its own TextBlock / FText (own lang key). The per-row
--  info texts stay hidden. No row -> hint. Row labels wrap and use font 12 above 30 shown characters.
M.INFO_HINT='Bir satirin uzerine gel: aciklamasi burada gorunur.'
-- Claude 2026-11-19 job 1592 SETTINGS_TEXTS (user 19.11, EN mode: new texts still Turkish; FORM USTALIGI / NON CANON FORMS descriptions
--  tidy, per hero, from the live data): both descriptions are short lines; the per-hero part is built at runtime from
--  Mods/GokuMod/mastery_table.txt (written by GokuMod goku_form_mastery at game start from its live tables / canon lists):
--  FORM USTALIGI = every mastery hero with its forms and level multipliers / ki drain, NON CANON FORMS = the non-canon forms this
--  switch opens. Every Turkish line has its English entry in goku_lang (FText translates line by line). The info body shrinks its
--  font until the text fits the box (the TextBlock does not scroll).
M.MASTERY_TABLE='Mods/GokuMod/mastery_table.txt'
local mtCache,mtAt=nil,-1e9
local function masteryData()
 local now=os.clock();if mtCache and now-mtAt<3 and now>=mtAt then return mtCache end;mtAt=now
 local d={heroes={},forms={},nc={},order={},src={},ncm={}}
 local f=io.open(M.MASTERY_TABLE,'r');if not f then mtCache=d;return d end
 for line in f:lines()do
  local p={};for x in(line..'|'):gmatch('([^|]*)|')do p[#p+1]=x end
  if p[1]=='H'and p[2]then d.heroes[p[2]]={base=tonumber(p[3])or 1,dyn=p[4]~=''and p[4]or nil};d.order[#d.order+1]=p[2];d.forms[p[2]]={}
  elseif p[1]=='F'and p[2]and d.forms[p[2]]then local lv={};for m,k in(p[4]or''):gmatch('([^:,]+):([^,]+)')do lv[#lv+1]={tonumber(m)or 0,tonumber(k)or 0}end;local t=d.forms[p[2]];t[#t+1]={label=p[3]or'?',lv=lv,sec=tonumber(p[5]),steps=(function()local t={};for x in(p[5]or''):gmatch('[^/]+')do t[#t+1]=tonumber(x)end;return t end)()} -- job 1650: seconds per level; job 1660: a/b/c = seconds of each step
  elseif p[1]=='S'and p[2]then d.src[p[2]]=p[3] -- job 1650: fusion -> source hero
  elseif p[1]=='X'then d.extra=tonumber(p[2]);d.lockRate=tonumber(p[3])
  elseif p[1]=='N'and p[2]then local t={};for x in(p[3]or''):gmatch('[^,]+')do t[#t+1]=x end;d.nc[#d.nc+1]={hero=p[2],forms=t}
  elseif p[1]=='M'and p[2]then local t={};for x in(p[3]or''):gmatch('[^,]+')do local a,b=x:match('^(.-):([^:]+)$');if a then t[#t+1]={a,tonumber(b)}end end;d.ncm[p[2]]=t end -- job 1652: non-canon multipliers
 end
 f:close();mtCache=d;return d
end
M.masteryData=masteryData
local function short(n)n=tonumber(n)or 0;local a=math.abs(n);local u,dv='',1
 if a>=1e12 then u,dv='T',1e12 elseif a>=1e9 then u,dv='B',1e9 elseif a>=1e6 then u,dv='M',1e6 elseif a>=1e4 then u,dv='K',1e3 end
 return numFmt(n/dv)..u end
M.short=short
local function packLines(items,width,sep)local out,cur={},''
 for _,it in ipairs(items)do if cur==''then cur=it elseif #cur+#sep+#it<=width then cur=cur..sep..it else out[#out+1]=cur;cur=it end end
 if cur~=''then out[#out+1]=cur end;return out end
-- Claude 2026-11-19 job 1650 INFO_FIT (user screenshot 19.11: the FORM USTALIGI list ran past the bottom of the box): the per-hero part shows
--  only the hero you play (GokuMod hero_passive_state.txt 'form <name>'; a fusion shows its source hero's table), one form per line with
--  its level time; the other heroes are named in one line (full values: hover a card on the T form wheel). Same for NON CANON FORMS.
M.HERO_STATE='Mods/GokuMod/hero_passive_state.txt'
function M.heroOfForm(n)
 n=tostring(n or'')
 for _,e in ipairs({{'^Black','Black'},{'^Broly','Broly'},{'^VegetaGohan','Gohan'},{'^VegetaTrunks','Trunks'},{'^VegetaGogeta','Gogeta'},{'^VegetaVegito','Vegito'},
  {'^VegetaKale','Kale'},{'^VegetaCaulifla','Caulifla'},{'^VegetaKefla','Kefla'},{'^Vegeta','Vegeta'}})do if n:find(e[1])then return e[2]end end
 return'Goku'
end
local heroC={at=-10}
function M.currentHero()
 local now=os.clock();if heroC.v and now-heroC.at<1 and now>=heroC.at then return heroC.v end;heroC.at=now
 local v='Goku';local f=io.open(M.HERO_STATE,'r')
 if f then for l in f:lines()do local n=l:match('^form%s+(%S+)');if n and n~='-'then v=M.heroOfForm(n)end end;f:close()end
 heroC.v=v;return v
end
function M.masteryList(hero)
 local d=masteryData();if #d.order==0 then return''end
 hero=hero or M.currentHero()
 local src=d.src[hero];local h=(d.heroes[hero]and hero)or(src and d.heroes[src]and src)or nil
 local out={'Asamalar (carpan / ki %/sn / asama suresi):'} -- job 1652 GRADE
 if not h then out[#out+1]=hero..': ustalik yok.'
 else local H=d.heroes[h];local fl=d.forms[h]or{};local mul=H.dyn and 1 or H.base
  if h~=hero then out[#out+1]=hero..': '..h..' ustaligi'end
  if H.dyn then out[#out+1]=h..' (taban x1, Goku Blue acilinca x'..numFmt(H.base)..'):'
  elseif math.abs(H.base-1)>1e-9 then out[#out+1]=h..' (taban x'..numFmt(H.base)..'):'
  else out[#out+1]=h..':'end
  for _,fm in ipairs(fl)do local ms,ks={},{}
   for _,v in ipairs(fm.lv)do ms[#ms+1]=M.wordsX(v[1]*mul);ks[#ks+1]=numFmt(v[2]*100)end -- job 1652 POWER_FMT: words
   out[#out+1]=fm.label..' x'..table.concat(ms,'/')..' ki '..table.concat(ks,'/')..' | '..(function()local o={};for _,v in ipairs(fm.steps or{})do o[#o+1]=string.format('%g',v/60)end;if #o==0 then o[1]=string.format('%g',(fm.sec or 600)/60)end;return table.concat(o,'/')end)()..' dk'end -- job 1660 steps
 end
 local others={};for _,o in ipairs(d.order)do if o~=h then others[#others+1]=o end end
 if #others>0 then out[#out+1]='Diger kahramanlar: '..table.concat(others,', ')end
 out[#out+1]='Tum degerler: T form tekerleginde kartin uzerine gel.'
 return table.concat(out,'\n')
end
-- job 1652 NC_POWER (user 'non cannonlar icinde carpani gosterilsin'): every non-canon form of the current hero with its live multiplier
--  (M lines of mastery_table.txt), compact: K / M / B / T, e-notation from 1e15 (SSJ5 x1.9e14 style)
-- job 1652 POWER_FMT: the shared formatter (goku_power_fmt, same file in GokuMod): '1,92 kentilyon' / '1.92 quintillion'
local PF;do local ok,m=pcall(require,'goku_power_fmt');if ok and type(m)=='table'then PF=m end end
function M.wordsX(n)if PF then local ok,s=pcall(PF.words,n);if ok and type(s)=='string'then return s end end;return short(n)end
function M.compactX(n)n=tonumber(n)or 0;if math.abs(n)>=1e15 then local m,e=string.format('%.1e',n):match('^(.-)e([%+%-]%d+)$');m=m:gsub('%.0$','');return m..'e'..tonumber(e)end;return short(n)end
function M.nonCanonList(hero)
 local d=masteryData();if #d.nc==0 then return''end
 hero=hero or M.currentHero()
 local out={'Bu anahtarin actigi canon olmayan formlar ve guc carpanlari:'};local others={}
 for _,e in ipairs(d.nc)do
  if e.hero==hero then out[#out+1]=e.hero..':'
   local items=e.forms;local mm=d.ncm[e.hero];if mm and #mm>0 then items={};for _,x in ipairs(mm)do items[#items+1]=x[1]..(x[2]and(' x'..M.wordsX(x[2]))or'')end end
   for _,l in ipairs(packLines(items,80,', '))do out[#out+1]=l end
  else others[#others+1]=e.hero..' '..#e.forms end
 end
 if #out==1 then out[#out+1]=hero..': -'end
 if #others>0 then out[#out+1]='Diger kahramanlar: '..table.concat(others,', ')end
 return table.concat(out,'\n')
end
M.INFO_EXTRA={swFormMastery=function()return M.masteryList()end,nonCanon=function()return M.nonCanonList()end}
for k,f in pairs(M.KB_EXTRA or{})do M.INFO_EXTRA[k]=f end -- CLAUDE 2650 KEYBINDS
-- job 2173 ZORLUK_INFO: one level per line (NPC multiplier = GokuMod goku_npc_power M.LEVELS[...][1]; bosses x10 on top except LOW), '>' + (SIMDI)
--  on the level in Mods/GokuMod/difficulty.txt (the row's own reader), then the boss / live / Numpad 3 lines.
M.DIFF_MULT={weakling='1',low='10',mid='100',elite='1.000',royal='10.000',divine='100.000',godly='1.000.000',destruction='10.000.000',angel='100.000.000',priest='1.000.000.000',zeno='10.000.000.000',toriyama='100.000.000.000'} -- job 2175 ZORLUK_12 (= goku_npc_power M.LEVELS)
-- job 2177 YARALAR_INFO: the 3 options one per line (current one '> .. (SIMDI)', wounds.txt read by the row's own reader), the SAVASCI
--  thresholds (GokuVisualPreview goku_wounds M.LOW .5 / M.HIGH .75 / M.HYST .02 / M.FADE .5) and the costume / Numpad 3 / coverage lines
--  (no wound twins for Kefla, Goku SSJ5, Vegeta Scouter: their UV2 differs - jobs 2001 / 2101).
M.INFO_EXTRA.wounds=function()
 local cur=M.woundsMode and M.woundsMode()or'off';local out={}
 for _,k in ipairs({'off','on','fighter'})do local t=({off="KAPALI: yara yok, eski gorunum (varsayilan)",on="HER ZAMAN ACIK: yaralar hep tam gorunur",fighter="SAVASCI: yaralar canina gore gelir"})[k]
  out[#out+1]=(k==cur and'> '..t..'  (SIMDI)'or'   '..t)end
 for _,t in ipairs({"%75 ustu: yara yok","%50 - %75: yarim yara","%50 ve alti: tam yara","Can yukselirken %2 tampon (%52 / %77), gecisler yarim saniye"})do out[#out+1]='      '..t end
 out[#out+1]=''
 for _,t in ipairs({"Kostumu degistirmez; F7 yirtik kostum ayri calisir.","Numpad 3 kahramanlarinda da gecerli, her biri kendi canina gore.","Sadece yara malzemesi olan formlarda gorunur: Kefla, Goku SSJ5 ve Vegeta Scouter'da yok."})do out[#out+1]=t end
 return table.concat(out,'\n')
end
-- job 2213 MERHAMET: the 3 options one per line (current one '> .. (SIMDI)', mercy.txt read by the row's own reader), the rules, the
--  sparing bonus and the kill warning; the tagline and the quote last (the option list stays at the top of the box).
M.INFO_EXTRA.mercy=function() -- job 2215 MERHAMET_GAIN (user: 'daginik bir aciklama olmasin'): 2173 / 2177 style, short lines,
 --  sections: options ('> .. (SIMDI)') / AFFETME (rule + the 3 live bonus lines) / exemption + limit / tagline + quote
 local cur=M.mercyMode and M.mercyMode()or'off';local out={}
 for _,k in ipairs({'off','on','noboss'})do local t=({off="KAPALI: normal hasar (varsayilan)",on="ACIK: vuruslarin kimseyi %10'un altina dusurmez",noboss="BOSSLAR HARIC: ayni, ama bosslar olebilir"})[k]
  out[#out+1]=(k==cur and'> '..t..'  (SIMDI)'or'   '..t)end
 out[#out+1]='';out[#out+1]="AFFETME: kilitli rakip %1-%25 caninda birakilir, VS biter, 30 m uzaklasirsin: kalici +%1 guc"
 for _,l in ipairs(M.mercyLines(mcEN()))do out[#out+1]=l end
 out[#out+1]='';out[#out+1]="Muaf: hikaye, gorev ve dalga dusmanlari normal hasar alir ve olebilir.";out[#out+1]="Sinir: siradan dusmanlardan EXP, coin, basarim ve rakip panosu odulu gelmez."
 out[#out+1]='';out[#out+1]="bundan daha iyisin <3";out[#out+1]="\"Kac kisi seni oldurmeden once merhamet diledi, sen yine de onlari oldurdun?! En iyi arkadasim Krillin'i oldururken merhamet gosterdin mi?!\""
 return table.concat(out,'\n')
end
M.INFO_EXTRA.difficulty=function()
 local cur=difficulty();local out={}
 for _,k in ipairs(DIFFS)do local line=DIFF_TEXT[k]..'  x'..M.DIFF_MULT[k]..(k=='weakling'and'  (oyunun orijinali)'or'')
  out[#out+1]=(k==cur and'> '..line..'  (SIMDI)'or'   '..line)end
 out[#out+1]='';out[#out+1]=bossX10()and"Bosslar: ayrica x2.5 (WEAKLING haric); alttaki BOSSLAR x2.5 satiri ile kapatilir."or"Bosslar: ek x2.5 KAPALI (BOSSLAR x2.5 satiri), normal dusmanlarla ayni carpan.";out[#out+1]="Degisiklik sahnedeki dusmanlara hemen uygulanir.";out[#out+1]="Numpad 3 rakipleri bundan etkilenmez: canlari ve hasarlari kendi gucunden gelir (form, GUC %, HASAR AZALTMA, GUC DENGESI); Numpad 3 menusundeki ZORLUK sadece yapay zekalarini degistirir."
 return table.concat(out,'\n')
end
-- job 2480 BOSS_X10: the 2 options ('> .. (SIMDI)', boss_x10.txt read by the row's own reader), then an example and the rules (2173 style).
M.INFO_EXTRA.bossX10=function() -- CLAUDE 2480 BOSS_X10
 local on=bossX10();local out={}
 for _,k in ipairs({true,false})do local t=k and"ACIK: bosslar ZORLUK carpaninin 2.5 kati (varsayilan)"or"KAPALI: bosslar normal dusmanlarla ayni carpani alir"
  out[#out+1]=(k==on and'> '..t..'  (SIMDI)'or'   '..t)end
 out[#out+1]=''
 for _,t in ipairs({"Ornek LOW-CLASS WARRIORS: ACIK boss x25, KAPALI boss x10.","WEAKLING'de fark yok (ikisi de x1).","Degisiklik sahnedeki bosslara hemen uygulanir, yukari ya da asagi.","Boss: oyunun boss / ara boss isareti olan dusmanlar.","MODU SIFIRLA bu ayari ACIK'a dondurur."})do out[#out+1]=t end
 return table.concat(out,'\n')
end
-- fit: largest font 15 .. 8 whose wrapped line count fits the body box (approx. 0.55 x size px per character)
function M.fitSize(text,w,h)
 w=tonumber(w)or 830;h=tonumber(h)or 470
 for size=15,8,-1 do local n=0
  for line in(tostring(text or'')..'\n'):gmatch('([^\n]*)\n')do n=n+math.max(1,math.ceil(#line*size*.6/w))end -- job 1650 INFO_FIT: wider glyph estimate
  if n*size*1.45<=h then return size end
 end
 return 8
end
local function infoShow()
 local box=panel.info;if not box then return end
 local r=nil;if panel.hover then for _,x in ipairs(panel.rows)do if x.key==panel.hover then r=x end end end
 local on=panel.shown==true
 local key=r and r.key or nil
 local head=r and r.label or'';local why=r and r.why or'';local body=key and(INFO[key]or'')or M.INFO_HINT
 if key and M.INFO_EXTRA[key]then local ok,x=pcall(M.INFO_EXTRA[key]);if ok and type(x)=='string'and x~=''then body=body..'\n\n'..x end end -- job 1592
 local sig=tostring(on)..'|'..tostring(key)..'|'..tostring(panel.lang)..'|'..head..'|'..why..'|'..body
 if sig==box.sig then return end;box.sig=sig
 for _,w in ipairs({box.bg,box.head,box.why,box.body})do pcall(function()w:SetVisibility(on and 3 or 1)end)end
 if not on then return end
 pcall(function()box.head:SetText(FText(head))end)
 pcall(function()box.why:SetText(FText(why))end)
 pcall(function()box.body:SetText(FText(body))end)
 -- job 2173 ZORLUK_INFO (user 21.11 screenshot: empty gap between title and text): the body sat at a fixed +104 px under the title for the
 --  orange reason line (why); with no reason and a title that fits on one line it starts at +40 px (64 px more room), else at +104 as before.
 --  Same for every info box; slot moves only on a change; any failure keeps the old place.
 if box.iy then local Lf=rawget(_G,'GokuL');local hs=head;if type(Lf)=='function'then local ok,v=pcall(Lf,head);if ok and type(v)=='string'then hs=v end end
  local compact=why==''and #hs*18*.6<=box.iw
  if compact~=box.compact then local dy=compact and 40 or 104;local okS=pcall(function()local s=box.body.Slot or box.body:GetPropertyValue('Slot');s:SetPosition({X=box.ix,Y=box.iy+dy});s:SetSize({X=box.iw,Y=box.ih0+104-dy})end)
   if okS then box.compact=compact;box.ih=box.ih0+104-dy;box.fs=nil end end end
 do local Lf=rawget(_G,'GokuL');local shown=body;if type(Lf)=='function'then local ok,v=pcall(Lf,body);if ok and type(v)=='string'then shown=v end end -- job 1592: font fits the box
  local size=M.fitSize(shown,box.iw,box.ih);if box.fs~=size then box.fs=size;pcall(function()local f=box.body:GetPropertyValue('Font');f.Size=size;box.body:SetFont(f)end)end end
 pcall(function()box.body:SetColorAndOpacity({SpecifiedColor=key and{R=.88,G=.9,B=.97,A=1}or{R=.55,G=.58,B=.66,A=1},ColorUseRule=0})end)
end
M.infoShow=function()return infoShow()end
M.INFO=INFO -- job 1405c (tests: language audit of every info text)
-- Claude 2026-11-13 job 1452 SETTINGS_ROW_WRAP: font size + wrap per translated label. M.ROW_W = text width inside a row (380 px button,
--  6 px padding each side), M.CHAR_K = px per character per font point (caps, UMG pt = 1.333 px). One line at the largest size 14 .. 10
--  that fits; else 2 lines at full width with 10 .. 9 (2 lines of 9-10 pt fit the 35 px rows of a 15-row tab).
M.ROW_W,M.CHAR_K,M.ROW_MAX,M.ROW_MIN1,M.ROW_MIN2=366,.82,14,10,9
function M.rowFit(n)
 n=math.max(1,tonumber(n)or 1)
 local one=math.floor(M.ROW_W/(M.CHAR_K*n))
 if one>=M.ROW_MIN1 then return math.min(M.ROW_MAX,one),false end
 return math.max(M.ROW_MIN2,math.min(M.ROW_MIN1,math.floor(2*M.ROW_W/(M.CHAR_K*n)))),true
end
local function rowFont(r,s) -- job 1405c / job 1452: single line that fits, 2 lines only for very long labels
 local Lf=rawget(_G,'GokuL');local shown=s;if type(Lf)=='function'then local ok,v=pcall(Lf,s);if ok and type(v)=='string'then shown=v end end
 local size,wrap=M.rowFit(#tostring(shown or''))
 if r.fs~=size then r.fs=size;pcall(function()local f=r.text:GetPropertyValue('Font');f.Size=size;r.text:SetFont(f)end)end
 if r.wrap~=wrap then r.wrap=wrap;pcall(function()r.text:SetAutoWrapText(wrap)end)end
end
function M.arrowsPlace() -- CLAUDE 2901 ZORLUK_ARROWS: arrows beside the ZORLUK row while it is shown
 local row;for _,r in ipairs(panel.rows)do if r.key=='difficulty'then row=r end end
 local vis=panel.shown==true and row~=nil and row.y~=nil
 for _,k in ipairs({'diffDown','diffUp'})do local b=panel.extra[k];if b and valid(b.button)then
  if vis then pcall(function()local s=b.button.Slot or b.button:GetPropertyValue('Slot');s:SetPosition({X=b.x,Y=row.y});s:SetSize({X=24,Y=row.h or 40})end)end
  b.vis=vis;pcall(function()b.button:SetVisibility(vis and 0 or 1);b.button:SetIsEnabled(vis)end)end end
end
local function refresh()
 for i,tb in ipairs(panel.tabs)do paint(tb,i==panel.tab,{R=.2,G=.5,B=.95,A=.95})end
 local lg=rawget(_G,'GokuLang');local cur=(lg and lg.enabled())or false -- job 1366: language switched -> tab / title texts again
 if cur~=panel.lang then panel.lang=cur;pcall(function()for i,tb in ipairs(panel.tabs)do if TABS[i]then tb.text:SetText(FText(TABS[i][1]));M.tabFit(tb,TABS[i][1])end end
  if valid(panel.title)then panel.title:SetText(FText('AYARLAR  (F1)'))end;if panel.extra.close then panel.extra.close.text:SetText(FText('KAPAT'))end end)end
 local tab=TABS[panel.tab];local sub=tab.sub -- job 1003 sub-tabs
 if sub and not sub[panel.sub]then panel.sub=1 end
 for i,sb in ipairs(panel.subs)do
  local s=sub and sub[i];local vis=panel.shown and s~=nil
  pcall(function()sb.button:SetVisibility(vis and 0 or 1);sb.button:SetIsEnabled(vis)end)
  if s then pcall(function()sb.text:SetText(FText(s[1]))end);paint(sb,i==panel.sub,{R=.35,G=.42,B=.7,A=.95})end
 end
 local keys=sub and sub[panel.sub][2]or tab[2];local row=0
 for _,r in ipairs(panel.rows)do r.key=nil end
 for _,key in ipairs(keys)do
  local d=def(key)
  local avail=d and(not d.available or d.available())
  if avail then
   row=row+1;local r=panel.rows[row]
   if r then
    r.key=key;pcall(function()r.text:SetText(FText(d.text()))end);paint(r,d.on(),d.colors and d.colors[1])
    r.label='';pcall(function()r.label=d.text()or''end);rowFont(r,r.label) -- job 1405c
    local why=nil;if d.inactive then local ok,v=pcall(d.inactive);if ok and type(v)=='string'then why=v end end -- job 1384 (audit): no effect -> grey
    if why then pcall(function()r.button:SetBackgroundColor({R=.09,G=.09,B=.11,A=.95})end)end
    pcall(function()r.text:SetColorAndOpacity({SpecifiedColor=why and{R=.5,G=.5,B=.55,A=1}or{R=1,G=1,B=1,A=1},ColorUseRule=0})end)
    r.why=why -- job 1405c: reason + info go to the shared info box (separate FText each), the per-row info stays hidden
    if not why and d.note then local okN,v=pcall(d.note);if okN and type(v)=='string'then r.why=v end end -- CLAUDE 2650 KEYBINDS: orange reason line, row not greyed
   end
  end
 end
 for i,r in ipairs(panel.rows)do
  local on=panel.shown and r.key~=nil
  pcall(function()r.button:SetVisibility(on and 0 or 1);r.button:SetIsEnabled(on);r.info:SetVisibility(1)end) -- job 1405c: row info hidden
  if not r.key then r.why=nil;r.label=nil end
 end
 pcall(M.arrowsPlace) -- CLAUDE 2901 ZORLUK_ARROWS
 pcall(infoShow) -- job 1405c
end
-- Claude 2026-11-14 job 1457 SETTINGS_F1: one panel, two hosts. 'ki' = the Ki menu canvas (main.lua attach, remembered in M.kiArgs),
--  'f1' = goku_settings_f1's own widget. ensureKi (Ki menu loop) closes the F1 host and attaches the panel back to the Ki menu.
function M.setToggles(list)M.toggleList=list end
function M.typing()if M.kbCap then return true end;local p=panel.pop;local inp=p and p.inputDef and p.input;if not valid(inp)then return false end
 local ok,v=pcall(function()return inp:HasKeyboardFocus()or inp:HasFocusedDescendants()end);return ok and v==true end
-- Claude 2026-11-14 job 1496 F1_SUBGRIDS: the VS MUZIK LISTESI / PATLAMA EFEKTLERI grids live on the same host as the panel (F1 canvas while
--  the F1 panel is open, the Ki canvas again with ensureKi); M.f1Sub = the row key whose grid is open from the F1 panel.
M.SUBGRIDS={vsTrack='goku_music_picker',blastFx='blast_fx_picker'}
local function gridsTo(outer,canvas,log)for _,mod in pairs(M.SUBGRIDS)do local ok,e=pcall(function()require(mod).attach(outer,canvas)end);if not ok and log then log('SETTINGS_F1 '..mod..' attach: '..tostring(e))end end end
local function gridsOff()for _,mod in pairs(M.SUBGRIDS)do pcall(function()require(mod).destroy()end)end end
function M.f1Attach(outer,canvas,log)M._f1=true;local ok,e=pcall(M.attach,outer,canvas,M.toggleList or(M.kiArgs and M.kiArgs.list)or{},log);M._f1=nil;assert(ok,e);M.f1Sub=nil;gridsTo(outer,canvas,log);M.gridHost='f1';M.open()end
function M.f1Detach()if M.host=='f1'then M.f1Sub=nil;if M.gridHost=='f1'then gridsOff();M.gridHost=nil end;pcall(function()if M.shown()then M.toggle()end end);M.destroy();M.host=nil end end
function M.ensureKi(log)
 if M.host=='f1'then local ok,F=pcall(require,'goku_settings_f1');if ok and F.isOpen()then pcall(F.close,'Ki menu opened')end;if M.host=='f1'then M.f1Detach()end end
 if M.host~='ki'and M.kiArgs and valid(M.kiArgs.canvas)then local a=M.kiArgs;M.attach(a.outer,a.canvas,a.list,log)
  if M.gridHost~='ki'then gridsTo(a.outer,a.canvas,log);M.gridHost='ki'end end -- job 1496: the grids go back to the Ki menu too
end
function M.attach(outer,canvas,list,log)
 M.destroy()
 local f1=M._f1==true;M.host=f1 and'f1'or'ki';if not f1 then M.kiArgs={outer=outer,canvas=canvas,list=list}end -- job 1457
 toggles={};for _,t in ipairs(list or{})do toggles[t.key]=t end
 for k,spec in pairs(M.NUMERIC_TOGGLES)do local t=toggles[k];if t and not t.menu then toggles[k]=M.numeric(setmetatable({},{__index=t}),spec)end end -- job 1588 typed values
 M._toggles=toggles -- job 1003 presets (destruction row of main.lua)
 panel.bg=make(outer,canvas,'Image','GokuSettingsBg',X0-20,Y0-120,W+40,770,30)
 pcall(function()panel.bg:SetColorAndOpacity({R=.015,G=.02,B=.04,A=.95})end)
 panel.title=text(outer,canvas,'GokuSettingsTitle',X0,Y0-110,700,40,22,31)
 pcall(function()panel.title:SetText(FText('AYARLAR  (F1)'))end) -- job 1457: F1 opens it too
 local TW=math.min(205,math.floor((W-210)/#TABS)) -- CLAUDE 2650 KEYBINDS: 6 tabs fit left of KAPAT (5 tabs = 205 px as before)
 for i,tab in ipairs(TABS)do
  local tb=button(outer,canvas,'GokuSettingsTab'..i,X0+(i-1)*TW,Y0-60,TW-5,44);tb.text:SetText(FText(tab[1]));tb.tw=TW-5;M.tabFit(tb,tab[1]);panel.tabs[i]=tb
 end
 panel.extra.close=button(outer,canvas,'GokuSettingsClose',X0+W-200,Y0-60,200,44);panel.extra.close.text:SetText(FText('KAPAT'))
 local NR=8;local NS=0
 for _,tab in ipairs(TABS)do if #tab[2]>NR then NR=#tab[2]end
  if tab.sub then if #tab.sub>NS then NS=#tab.sub end;for _,s in ipairs(tab.sub)do if #s[2]>NR then NR=#s[2]end end end end -- job 870/1003: rows = longest list
 local SWD=math.min(172,math.floor((W+20)/math.max(1,NS)));for i=1,NS do local sb=button(outer,canvas,'GokuSettingsSub'..i,X0+(i-1)*SWD,Y0-8,SWD-6,40);panel.subs[i]=sb end -- job 1397: 8 sub-tabs fit the panel -- job 1003 sub-tabs
 local TOP=NS>0 and 44 or 0
 local DY=math.min(70,math.floor((650-TOP-52)/(NR-1)))
 for i=1,NR do
  local r=button(outer,canvas,'GokuSettingsRow'..i,X0,Y0+TOP+(i-1)*DY,380,math.min(52,DY-4))
  r.info=text(outer,canvas,'GokuSettingsInfo'..i,X0+400,Y0+TOP+(i-1)*DY+4,W-400,math.min(60,DY-2),DY<64 and 12 or 13,31)
  pcall(function()r.text:SetAutoWrapText(false)end) -- job 1452 SETTINGS_ROW_WRAP: one line by default (was job 1405c AutoWrapText)
  pcall(function()local s=r.text:GetPropertyValue('Slot');s:SetHorizontalAlignment(0);s:SetPadding({Left=6,Top=0,Right=6,Bottom=0})end) -- job 1452: label fills the button width
  r.y=Y0+TOP+(i-1)*DY;r.h=math.min(52,DY-4) -- CLAUDE 2901 ZORLUK_ARROWS: row slot position for the arrows
  panel.rows[i]=r
 end
 -- CLAUDE 2901 ZORLUK_ARROWS (user 26.11 00:25 'zorluk seciminin yanlarina iki tane ok yerlestir, sagdakine basinca zorlugu artiracak soldaki azaltacak'):
 --  two owned Buttons '<' left of the row and '>' right of it, on the ZORLUK row only (moved to that row's slot in refresh, hidden elsewhere)
 pcall(function()for _,a in ipairs({{'diffDown','<',X0-27,-1},{'diffUp','>',X0+383,1}})do
  local b=button(outer,canvas,'GokuSettingsArrow_'..a[1],a[3],Y0+TOP,24,math.min(52,DY-4),34);b.text:SetText(FText(a[2]));b.x=a[3];b.step=a[4]
  pcall(function()local f=b.text:GetPropertyValue('Font');f.Size=18;b.text:SetFont(f)end);pcall(function()b.button:SetBackgroundColor({R=.85,G=.15,B=.15,A=.95})end)
  pcall(function()b.button:SetVisibility(1);b.button:SetIsEnabled(false)end);panel.extra[a[1]]=b end end)
 -- job 1405c shared info box (right of the rows, full height); failure -> no info box, rows still work
 local bok,berr=pcall(function()
  local IX,IW,IY=X0+400,W-400,Y0+TOP
  local IH=math.max(300,(NR-1)*DY+math.min(52,DY-4))
  local b={}
  b.bg=make(outer,canvas,'Image','GokuSettingsInfoBg',IX-10,IY-4,IW+10,IH+8,31)
  pcall(function()b.bg:SetColorAndOpacity({R=.04,G=.05,B=.09,A=.9})end)
  b.head=text(outer,canvas,'GokuSettingsInfoHead',IX,IY+4,IW-10,52,18,32)
  pcall(function()b.head:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})end)
  b.why=text(outer,canvas,'GokuSettingsInfoWhy',IX,IY+60,IW-10,40,14,32)
  pcall(function()b.why:SetColorAndOpacity({SpecifiedColor={R=1,G=.62,B=.3,A=1},ColorUseRule=0})end)
  b.body=text(outer,canvas,'GokuSettingsInfoBody',IX,IY+104,IW-10,IH-110,15,32)
  b.iw=IW-10;b.ih=IH-110 -- job 1592
  b.ix=IX;b.iy=IY;b.ih0=IH-110 -- job 2173 ZORLUK_INFO: body moves up when the box has no reason line and a one-line title (see infoShow)
  panel.info=b
 end)
 if not bok and log then log('SETTINGS_PANEL info box unavailable: '..tostring(berr))end
 -- job 1384: selection list popup (hidden until a d.menu row is clicked); failure -> those rows keep cycling
 local pok,perr=pcall(function()
  local p={items={},key=nil,opts={}}
  p.bg=make(outer,canvas,'Image','GokuSettingsPopBg',X0-10,Y0-14,W+20,652,40)
  pcall(function()p.bg:SetColorAndOpacity({R=.03,G=.035,B=.07,A=.98})end)
  p.title=text(outer,canvas,'GokuSettingsPopTitle',X0,Y0-6,W-230,36,17,41)
  p.close=button(outer,canvas,'GokuSettingsPopClose',X0+W-200,Y0-10,200,40,41);p.close.text:SetText(FText('KAPAT'))
  pcall(function()p.close.button:SetBackgroundColor({R=.25,G=.55,B=.3,A=.95})end)
  local per=math.ceil(POP_N/POP_COLS);local cw=math.floor((W-12*(POP_COLS-1))/POP_COLS)
  for i=1,POP_N do
   local col,row=math.floor((i-1)/per),(i-1)%per
   p.items[i]=button(outer,canvas,'GokuSettingsPop'..i,X0+col*(cw+12),Y0+40+row*POP_DY,cw,POP_DY-4,41)
   pcall(function()p.items[i].text:SetJustification(0)end)
  end
  -- Claude 2026-11-07 job 1403b PUNCH_DIST: optional typed value in the list title line (rows with d.input = {hint, value, apply(text)
  --  -> ok | false, message}): EditableTextBox + UYGULA (z 41, hidden otherwise). Failure -> the list works without the box.
  local iok,ierr=pcall(function()
   p.input=make(outer,canvas,'EditableTextBox','GokuSettingsPopInput',X0+W-640,Y0-10,220,40,41)
   pcall(function()p.input:SetPropertyValue('RevertTextOnEscape',true)end) -- job 1645: ESC in the box = old text back (never applied)
   pcall(function()p.input:GetPropertyValue('WidgetStyle').Font.Size=18 end);pcall(function()p.input:SetJustification(1)end)
   p.apply=button(outer,canvas,'GokuSettingsPopApply',X0+W-410,Y0-10,190,40,41);p.apply.text:SetText(FText('UYGULA'))
   pcall(function()p.apply.button:SetBackgroundColor({R=.12,G=.32,B=.9,A=.95})end);p.apply.button:SetVisibility(1)
  end)
  if not iok then p.input=nil;p.apply=nil;if log then log('SETTINGS_PANEL list input unavailable: '..tostring(ierr))end end
  panel.pop=p
 end)
 if not pok and log then log('SETTINGS_PANEL list popup unavailable: '..tostring(perr))end
 panel.shown=false
 if log then log('SETTINGS_PANEL attached ('..#TABS..' tabs)')end
end
local function each(fn)for _,c in ipairs(panel.tabs)do fn(c)end;for _,c in ipairs(panel.subs or{})do fn(c)end;for _,c in ipairs(panel.rows)do fn(c)end;for _,c in pairs(panel.extra)do fn(c)end
 if panel.pop then for _,c in ipairs(panel.pop.items)do fn(c)end;if panel.pop.close then fn(panel.pop.close)end;if panel.pop.apply then fn(panel.pop.apply)end end end -- job 1403b apply -- job 1384 list popup
-- Claude 2026-11-07 job 1384 PUNCH_TIER_MENU (user: 'yumruk kademesi menu gibi olsun'): rows with d.menu (YUMRUK KADEMESI) open a
--  selection list over the row area instead of cycling: d.options() -> {value,label,selected,current,locked}, d.choose(value).
--  2 columns x 15 owned Buttons (z 41) on a dark Image (z 40, blocks the rows behind); locked entries are disabled + grey and never
--  chosen; a choice applies at once, closes the list and refreshes the row. KAPAT / a tab / panel KAPAT / closing the menu close it.
local function popPaint(c,o)
 local col=o.locked and{R=.06,G=.06,B=.08,A=.9}or o.selected and{R=.95,G=.62,B=.12,A=.95}or o.current and{R=.2,G=.45,B=.85,A=.95}or{R=.18,G=.18,B=.26,A=.95}
 pcall(function()c.button:SetBackgroundColor(col)end)
 pcall(function()c.text:SetColorAndOpacity({SpecifiedColor=o.locked and{R=.42,G=.42,B=.48,A=1}or{R=1,G=1,B=1,A=1},ColorUseRule=0})end)
end
local function popShow(key,keep) -- keep: live re-read (tier changed), focus / press state untouched
 local p=panel.pop;if not p then return end
 local d=key and def(key);local opts
 if d and d.options then local ok,o=pcall(d.options);if ok and type(o)=='table'then opts=o end end
 if not opts then key=nil end
 p.key=key;p.opts=opts or{};local on=key~=nil
 pcall(function()p.bg:SetVisibility(on and 0 or 1)end);pcall(function()p.title:SetVisibility(on and 3 or 1)end)
 p.sig=nil;if on then pcall(function()p.sig=d.menuTitle and d.menuTitle()or'';p.title:SetText(FText(d.menuTitle and d.menuTitle()or d.text()))end)end
 pcall(function()p.close.button:SetVisibility(on and 0 or 1);p.close.button:SetIsEnabled(on)end);if not keep then p.close.was=true end
 if on then pcall(function()p.close.text:SetText(FText('KAPAT'))end)end
 do local inp=on and d and d.input or nil -- job 1403b typed value box
  p.inputDef=(p.input and p.apply)and inp or nil
  if p.input then pcall(function()p.input:SetVisibility(p.inputDef and 0 or 1)end)
   if p.inputDef and not keep then p.inputShown=inp.value and inp.value()or'';p.inputFocus=false;pcall(function()p.input:SetText(FText(p.inputShown))end);pcall(function()p.input:SetHintText(FText(inp.hint and inp.hint()or''))end)end end -- job 1645: + shown text
  if p.apply then pcall(function()p.apply.button:SetVisibility(p.inputDef and 0 or 1);p.apply.button:SetIsEnabled(p.inputDef~=nil)end);if not keep then p.apply.was=true end
   if p.inputDef then pcall(function()p.apply.text:SetText(FText('UYGULA'))end)end end
 end
 local focus,first
 for i,c in ipairs(p.items)do
  local o=on and p.opts[i]or nil;c.opt=o;if not keep then c.was=true end
  pcall(function()c.button:SetVisibility(o and 0 or 1);c.button:SetIsEnabled(o~=nil and not o.locked)end)
  if o then pcall(function()c.text:SetText(FText(o.label))end);popPaint(c,o)
   if o.selected and not o.locked then focus=c end;if not first and not o.locked then first=c end end
 end
 focus=focus or first
 if on and focus and not keep then pcall(function()focus.button:SetKeyboardFocus()end)end
 if on and not focus and not keep and p.inputDef and d.numberOnly then pcall(function()p.input:SetKeyboardFocus()end)end -- job 1645: number-only rows: straight into the box
end
M.popShow=popShow
function M.popKey()return panel.pop and panel.pop.key end
local function show(on)
 panel.shown=on;M.kbCap=nil -- CLAUDE 2650
 if valid(panel.bg)then panel.bg:SetVisibility(on and 0 or 1)end
 if valid(panel.title)then panel.title:SetVisibility(on and 3 or 1)end
 for _,c in ipairs(panel.tabs)do pcall(function()c.button:SetVisibility(on and 0 or 1);c.button:SetIsEnabled(on)end)end
 pcall(function()panel.extra.close.button:SetVisibility(on and 0 or 1);panel.extra.close.button:SetIsEnabled(on)end)
 each(function(c)c.was=true end)
 popShow(nil) -- job 1384: the list never stays open over a re-opened / closed panel
 refresh()
end
function M.open()show(true)end
-- Claude 2026-11-14 job 1496 F1_SUBGRIDS: F1 host only. f1SubTick ticks the open grid (true while one is open); when its KAPAT closed it the
--  panel comes back on the same tab. f1SubClose(back): close the grid (ESC), back = show the panel again.
function M.f1SubTick(log)
 local k=M.f1Sub;if not k then return false end
 local ok,G=pcall(require,M.SUBGRIDS[k]);if not ok or type(G)~='table'then M.f1Sub=nil;show(true);return false end
 pcall(G.tick,log)
 if not G.shown()then M.f1Sub=nil;show(true);if log then log('SETTINGS_F1 '..k..' grid closed -> panel')end end
 return true
end
function M.f1SubClose(back,log)
 local k=M.f1Sub;if not k then return end;M.f1Sub=nil
 pcall(function()local G=require(M.SUBGRIDS[k]);if G.shown()then G.toggle()end end)
 if back then show(true)end;if log then log('SETTINGS_F1 '..k..' grid closed (ESC)'..(back and' -> panel'or''))end
end
function M.toggle()show(not panel.shown)end
function M.shown()return panel.shown end
local function edge(c)
 local pressed=valid(c.button)and c.button:IsPressed()==true
 local hit=pressed and not c.was;c.was=pressed;return hit
end
-- job 1384: list popup clicks (nil = popup not handled, true = a setting changed)
local function popTick(log)
 local p=panel.pop
 if edge(p.close)then popShow(nil);return false end
 -- job 1645: Enter = the box loses the keyboard focus with a changed text (Slate commits + clears the focus on Enter; ESC reverts the
 --  text first, so an ESC or a click away with the old text applies nothing; KAPAT is checked above, so KAPAT never applies)
 local enter=false
 if p.inputDef then local f=false;pcall(function()f=p.input:HasKeyboardFocus()end)
  if p.inputFocus and not f then local t='';pcall(function()t=p.input:GetText():ToString()end);enter=t~=(p.inputShown or'')and t:find('%S')~=nil end
  p.inputFocus=f end
 if p.inputDef and(edge(p.apply)or enter)then -- job 1403b: typed value -> d.input.apply(text)
  local key=p.key;local d=def(key);local s='';pcall(function()s=p.input:GetText():ToString()end)
  local ok,res,msg=pcall(p.inputDef.apply,s)
  if ok and res then popShow(nil);refresh();pcall(function()toast(d.text())end);if log then pcall(function()log('SETTINGS '..key..' -> '..d.text()..' (yazildi: '..s..')')end)end;return true end
  local why=ok and(msg or'YAZILAMADI')or tostring(res)
  pcall(function()require('goku_toast').push(why,{R=1,G=.45,B=.35},3)end);if log then log('SETTINGS '..tostring(key)..' input refused: '..tostring(s)..' ('..tostring(why)..')')end
  return false
 end
 for _,c in ipairs(p.items)do
  if c.opt and edge(c)then
   local o,key=c.opt,p.key;local d=def(key)
   if o.locked or not d then return false end -- locked tiers are never chosen
   local ok,res=pcall(d.choose,o.value)
   popShow(nil);refresh()
   if not ok and log then log('SETTINGS '..key..' list error: '..tostring(res))end
   pcall(function()toast(d.text())end)
   if log then pcall(function()log('SETTINGS '..key..' -> '..d.text()..' (liste)')end)end
   return true
  end
 end
 return false
end
-- CLAUDE 2650 KEYBINDS: key capture of the KISAYOLLAR rows (runs from M.tick only while a row waits for a key)
local kbKeys={}
local function kbDown(pc,n)local k=kbKeys[n];if not k then k={KeyName=FName(n)};kbKeys[n]=k end;local ok,v=pcall(function()return pc:IsInputKeyDown(k)end);return ok and v==true end
M.kbDown=kbDown
M.KB_WAIT=10
local function kbDone(msg,col)M.kbCap=nil;each(function(c)c.was=true end);pcall(refresh);if msg then pcall(function()require('goku_toast').push(msg,col or{R=.55,G=.85,B=1},3)end)end end
function M.kbClick(id)
 local KB=M.KB;if not KB then return end
 local c=M.kbCap
 if c and c.id==id then -- second click while waiting: back to the default key
  local ok,why=KB.reset(id);local a=KB.BY_ID[id]
  kbDone(ok and(a.label..': '..KB.show(a.defB)..' (VARSAYILAN)')or('KISAYOL YAZILAMADI: '..tostring(why)),ok and nil or{R=1,G=.45,B=.35});return
 end
 M.kbCap={id=id,at=os.clock(),armed=false,tab=panel.tab,sub=panel.sub}
end
function M.kbTick(log)
 local c=M.kbCap;local KB=M.KB;if not c or not KB then return end
 local now=os.clock()
 if not panel.shown or panel.tab~=c.tab or panel.sub~=c.sub then M.kbCap=nil;pcall(refresh);return end
 if now-c.at>M.KB_WAIT or now<c.at then kbDone('KISAYOL: sure doldu, degismedi',{R=1,G=.75,B=.3});return end
 local pc=c.pc;if not valid(pc)then pcall(function()pc=require('UEHelpers').GetPlayerController()end);if not valid(pc)then pcall(function()pc=FindFirstOf('PlayerController')end)end;c.pc=pc end
 if not valid(pc)then return end
 if not c.armed then if not KB.anyDown(pc,kbDown)then c.armed=true end;return end -- the click / Enter that started it is released first
 if kbDown(pc,'Escape')then kbDone('KISAYOL: iptal edildi',{R=.8,G=.8,B=.8});return end
 local b=KB.capture(pc,kbDown);if not b then return end
 local a=KB.BY_ID[c.id];local ok,why=KB.set(c.id,b)
 if not ok then kbDone(tostring(why),{R=1,G=.45,B=.35});if log then log('SETTINGS kb '..c.id..' refused '..KB.format(b)..' ('..tostring(why)..')')end;return end
 local s=KB.state();local msg=a.label..': '..KB.show(b)
 if s.clash[c.id]then msg=msg..'  (CAKISMA)'elseif KB.pending(c.id)then msg=msg..' (YENIDEN BASLATINCA GECERLI)'end
 kbDone(msg,s.clash[c.id]and{R=1,G=.45,B=.35}or nil)
 if log then log('SETTINGS kb '..c.id..' -> '..KB.format(b))end
end
-- returns true when a setting changed (main.lua then refreshes its own Ki-menu buttons)
function M.tick(log)
 if panel.stale then panel.stale=nil;pcall(show,false);return end -- job 1434b SETTINGS_AUDIT: the native menu was closed while the panel was open -> hide it now (not during the close)
 if not panel.shown then return end
 if M.kbCap then pcall(M.kbTick,log)end -- CLAUDE 2650 KEYBINDS
 do local now=os.clock() -- job 1384 (audit): live rows (GUNCEL KADEME, YUMRUK KADEMESI ...) re-read every 1 s while the panel is open
  if now-(panel.liveAt or 0)>=1 or now<(panel.liveAt or 0)then panel.liveAt=now;pcall(refresh)
   local p=panel.pop;if p and p.key then local d=def(p.key);local ok,sig=pcall(function()return d.menuTitle and d.menuTitle()or''end)
    if ok and sig~=p.sig then pcall(popShow,p.key,true)end end end end
 if not(panel.pop and panel.pop.key)then -- job 1405c: the row under the mouse (or with keyboard focus) fills the info box
  for _,r in ipairs(panel.rows)do if r.key then
   local ok,h=pcall(function()return r.button:IsHovered()==true or r.button:HasKeyboardFocus()==true end)
   if ok and h then if panel.hover~=r.key then panel.hover=r.key;pcall(infoShow)end;break end
  end end
 end
 if panel.extra.close and edge(panel.extra.close)then show(false);return true end
 for i,tb in ipairs(panel.tabs)do if edge(tb)then popShow(nil);panel.tab=i;refresh();return false end end
 if TABS[panel.tab].sub then for i,sb in ipairs(panel.subs)do if TABS[panel.tab].sub[i]and edge(sb)then popShow(nil);panel.sub=i;refresh();return false end end end -- job 1003
 if panel.pop and panel.pop.key then return popTick(log)end -- job 1384: list open -> only the list (and tabs / KAPAT) react
 for _,k in ipairs({'diffDown','diffUp'})do local b=panel.extra[k] -- CLAUDE 2901 ZORLUK_ARROWS: '<' one level down, '>' one level up (no wrap)
  if b and b.vis and edge(b)then local d=def('difficulty');panel.hover='difficulty'
   local ok,ch=false,false;if d and d.step then ok,ch=pcall(d.step,b.step)end;refresh()
   if ok and ch then pcall(function()toast(d.text())end);if log then pcall(function()log('SETTINGS difficulty '..(b.step>0 and'+1'or'-1')..' -> '..d.text())end)end;return true end
   pcall(function()require('goku_toast').push(b.step>0 and'ZORLUK: EN YUKSEK SEVIYEDE'or'ZORLUK: EN DUSUK SEVIYEDE',{R=1,G=.75,B=.3},2)end);return false
  end end
 for _,r in ipairs(panel.rows)do
  if r.key and edge(r)then
   local d=def(r.key)
   panel.hover=r.key -- job 1405c: a clicked row fills the info box too
   if d.readonly then refresh();return false end -- job 810 stats rows
   if d.menu and d.options and d.choose and panel.pop then popShow(r.key);return false end -- job 1384 selection list
   if r.key=='blastFx'or r.key=='vsTrack'then show(false);d.flip();if M.host=='f1'then M.f1Sub=r.key;if log then log('SETTINGS_F1 '..r.key..' grid opened')end end;return true end -- job 1496: F1 host keeps the grid
   pcall(d.flip);refresh()
   pcall(function()toast(d.text())end) -- job 760: setting-change toast
   if log then pcall(function()log('SETTINGS '..r.key..' -> '..d.text())end)end
   return true
  end
 end
end
function M.closed()if M.host=='f1'then return end -- job 1457: the Ki menu closing does not touch the F1 panel
M.kbCap=nil;if panel.shown then panel.stale=true end;panel.shown=false; -- job 1434b SETTINGS_AUDIT -- CLAUDE 2650: kbCap
if panel.pop then panel.pop.key=nil end;each(function(c)c.was=false end)end -- job 1384: list state reset
function M.destroy()
 local function rm(o)if valid(o)then pcall(function()o:RemoveFromParent()end)end end
 rm(panel.bg);rm(panel.title)
 if panel.info then rm(panel.info.bg);rm(panel.info.head);rm(panel.info.why);rm(panel.info.body)end -- job 1405c
 if panel.pop then rm(panel.pop.bg);rm(panel.pop.title);rm(panel.pop.input)end -- job 1384; job 1403b input box
 each(function(c)rm(c.button);rm(c.info)end)
 panel={shown=false,tab=panel.tab or 1,sub=panel.sub or 1,tabs={},subs={},rows={},extra={},lang=false} -- job 1366 lang
end
-- Claude 2026-11-19 job 1579 PANEL_TRAVEL (scan 19.11f): the panel's widgets belong to the old world's Ki / F1 menu. After a map change
--  the next attach called M.destroy() = valid() + RemoveFromParent on them (stale-handle crash pattern). They are forgotten on a map
--  change (Lua only; the old menu takes them with it); the next attach builds the panel new as before. No feature change.
pcall(function()require('goku_travel_guard').listen(function()panel={shown=false,tab=panel.tab or 1,sub=panel.sub or 1,tabs={},subs={},rows={},extra={},lang=false};M.kiArgs=nil;M.host=nil;M.gridHost=nil;M.f1Sub=nil end)end)
return M
