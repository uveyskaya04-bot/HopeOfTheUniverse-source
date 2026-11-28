-- Claude 2026-11-18 job 1539 FORM_MASTERY + NON_CANON (user 21:50 / 21:59 / 22:04 + answers, TEST phase). Two AYARLAR > OYNANIS > DOVUS rows:
--  'FORM USTALIGI' (Mods/GokuMod/form_mastery_mode.txt = off -> KAPALI; no file = ACIK) and 'NON CANON FORMS'
--  (Mods/GokuMod/noncanon_forms.txt = on -> ACIK; no file = KAPALI). Canon lists: goku_canon_forms.lua (data, edit there).
-- FORM USTALIGI KAPALI = exactly the old unlocks / multipliers / ki (no mod ki drain). ACIK, for the mastery heroes (Goku, Vegeta, Gohan):
--  * chain = the hero's enabled CANON forms ordered by their load-time multiplier (Goku: Base SSJ SSJ2 SSJ3 SSJ4 SSG SSB UI MUI). Base and
--    SSJ are open; every other form opens when the form before it is complete ("FORM_MASTERY unlock <form>" + toast). Forms opened before
--    (orb capacity / Shenron) stay open (snapshot once, when ACIK starts).
--  * progress = game time (GetTimeSeconds, a paused game counts nothing) IN the form, 5 or 10 min per level (job 1650: LEVEL_SEC_BY), saved in
--    Mods/GokuMod/form_mastery.txt (never in a save). n table levels -> complete at level n; no table -> 1 level, complete after 10 min.
--    job 1650: a complete (mastered) form opens the next form only after EXTRA_SEC (5 min) more in it.
--  * a table form uses its level's multiplier (x hero base: Vegeta x1.5, Gohan x5000, goku_hero_base_power) and ki drain (% of max ki
--    per second; not while charging, not in a native 9 Days form). Ki 0 -> the hero's Base; a draining form waits for REFILL (25 %) ki.
--  * fusions (Gogeta / Vegito / Kefla, goku_canon_forms.shared): Goku's mastery of the same form (level multiplier x the job 1538 fusion
--    base, ki drain), open iff Goku's form is open, fusion time counts for Goku's form.
-- NON CANON FORMS KAPALI: non-canon rows get row.disabled (no index shift, apply refuses them, wheels / Z / F8 / F9 / Numpad 3 / Shenron
--  / photo list skip them via row.disabled or _G.GokuFormHidden); ACIK: shown and all open. Heroes not in goku_canon_forms (Broly) untouched.
-- Rows are switched IN PLACE (like job 1538 FUSION_BASE): player power, companions, rival, ranks and Shenron read the same value.
local M={FILE='Mods/GokuMod/form_mastery.txt',MODE_FILE='Mods/GokuMod/form_mastery_mode.txt',NC_FILE='Mods/GokuMod/noncanon_forms.txt',
 TOAST='Mods/GokuKameMenu/toast.txt',LEVEL_SEC=1200,REFILL=.25,SAVE_EVERY=15,MODE_EVERY=.5,DT_MAX=1,REVERT_EVERY=1,
 DRAIN_SCALE=.5} -- job 1544 (user-approved): every mastery ki drain halved (tables keep the user's original numbers); mode files read every 0.5 s
-- {multiplier (Goku), ki drain per second (fraction of max ki)}; the last level stays once the form is complete
-- Claude 2026-11-19 job 1655 LAST_GRADE_FREE (user-approved: 'her formun son grade'i 0 ki tuketsin'): the LAST grade of every table drains
--  0 ki (SSJ3 / SSG / SSB / UI / SSBE / UE changed; SSJ / SSJ2 / SSJ4 / MUI / ULTIMATE / BEAST already 0); the other grades unchanged.
M.TABLES={
 SSJ={{50,.05},{60,.04},{70,.02},{80,0}},
 SSJ2={{100,.03},{125,.02},{150,.01},{150,0}}, -- job 1656 (user-approved): x100 ki 1.5 / x125 ki 1 / x150 ki 0.5 / x150 ki 0
 SSJ3={{200,.05},{250,.03},{300,.015},{400,0}}, -- job 1657 (user-approved): x200 ki 2.5 / x250 ki 1.5 / x300 ki 0.75 / x400 ki 0
 SSJ4={{4000,0},{40000,0},{200000,0},{400000,0}}, -- job 2060 (user 21.11): 4 grades x4000 / x40000 / x200000 / x400000 (was x12000 / x80000 / x400000), ki 0, steps 10 / 15 / 20 min
 SSG={{2.5e5,.09},{5e5,.06},{1e6,.03},{2.5e6,0}}, -- CLAUDE 2557 SSG_GRADES (user 23.11 23:50): A1 x250.000 / A2 x500.000 / A3 x1.000.000 / A4 x2.500.000 (was 1e5 / 2.5e5 / 5e5 / 1e6); ki drain and step times unchanged (job 2060)
 SSB={{2e+07,.03},{3e+07,.02},{5e+07,.01},{7.5e+07,0}}, -- job 1657 (user-approved): x2e+07 ki 1.5 / x3e+07 ki 1 / x5e+07 ki 0.5 / x7.5e+07 ki 0
 UI={{2.5e+09,.05},{5e+09,.025},{1e+10,.01},{2.5e+10,0}}, -- job 1657 (user-approved): x2.5e+09 ki 2.5 / x5e+09 ki 1.25 / x1e+10 ki 0.5 / x2.5e+10 ki 0
 MUI={{2.5e11,.05},{1e12,.025},{5e12,.01},{2.5e13,0}}, -- CLAUDE 3020 (user 27.11 17:46): A1 x250 billion / A2 x1 trillion / A3 x5 trillion / A4 x25 trillion, ki unchanged (was 1e11 / 2.5e11 / 5e11 / 1e12)
 -- job 1541 (user 22:38): the hero's OWN row multiplier (x hero base: Vegeta x1.5, Gohan x5000)
 SSBE={{1e+09,.05},{2.5e+09,.03},{5e+09,.02},{1e+10,0}}, -- job 1657 (user-approved): x1e+09 ki 2.5 / x2.5e+09 ki 1.5 / x5e+09 ki 1 / x1e+10 ki 0
 UE={{1e11/1.5,.05},{2.5e11/1.5,.03},{5e11/1.5,0}}, -- CLAUDE 3020 (user 27.11 17:46): Vegeta (hero base x1.5) A1 x100 billion / A2 x250 billion / A3 x500 billion, ki unchanged
 ULTIMATE={{2500,0},{5000,0},{10000,0},{12500,0}}, -- job 1657 (user-approved): x2500 ki 0 / x5000 ki 0 / x10000 ki 0 / x12500 ki 0
 BEAST={{5e7,.06},{1e8,.04},{1.5e8,.025},{5e8,0}}, -- CLAUDE 3021 (user 27.11 17:51): grades 1-3 x2 (ki unchanged), A4 x500 million; x Gohan base 5000 = x250 / x500 / x750 billion / x2.5 trillion
 FPSSJ={{5e4,.04},{2.5e5,.02},{5e5,0}}, -- CLAUDE 3021 (user 27.11 17:48 'a4 degil a1 uzerinden'): Broly FULL POWER SSJ x Ikari cap 5e7 = Broly SSJ A1 (x2.5e9) x1000 / x5000 / x10000 (x2.5e12 / x1.25e13 / x2.5e13), ki 2 / 1 / 0 % per s
}
local S={on=true,nc=false,init=false,lastMode=nil,forms={},dirty=false,savedAt=-1e9,modeAt=-1e9,lastName=nil,lastNow=nil,kiLocked=false,
 revertAt=-1e9,seenIdx=nil,seenMult=nil,ver=0}
M.S=S
M.chains={};M.info={};M.share={};M.byName={};M.index={};M.famOf={};M.famBase={};M.noncanon={};M.fallback={}
-- job 1540 MUI_REWARD (user 22:25): Goku's MUI mastered (L4, FORM USTALIGI ACIK) -> GokuVisualPreview goku_instinct gives the UI dodge at
--  REWARD_CHANCE in every other Goku form and the fusions sharing his mastery; flag file written on change (poll, 2 s)
M.REWARD_FILE='Mods/GokuVisualPreview/mastery_dodge.txt';M.REWARD_CHANCE=.75
local log=function()end
local V -- goku_vegeta_assets (job 1538 fusion bases)
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
local function clock()return os.clock()end
local function toast(text,rgb,sec)pcall(function()local f=io.open(M.TOAST,'a');if f then f:write(text..'|'..(rgb or'1,.85,.2')..'|'..tostring(sec or 4)..'\n');f:close()end end)end
M.toast=toast
local function pct(d)return string.format('%g',math.floor(d*10000+.5)/100)end -- job 1544: 2 decimals (halved drains: 1.25 %, 3.75 %)
M.pct=pct
local function rowTitle(r)return tostring(r.title or r.name)end
-- job 1652 POWER_FMT: digits + words (goku_power_fmt, same file in GokuKameMenu)
local PF;do local ok,m=pcall(require,'goku_power_fmt');if ok and type(m)=='table'then PF=m end end
-- Claude 2026-11-19 job 1650 LEVEL_TIME (user 19.11: 'ssj-2-3-4-god her seviye 5 dk de bir level alsin ondan sonra ki formlar 10 dk olsun.
--  ultimate de 5 dk'): seconds per mastery level by mastery TABLE (goku_canon_forms.mastery maps every hero's form to a table, so Vegeta God,
--  Gohan SSJ1-3 / Ultimate, Trunks, Black SSJ1-3, Kale SSJ / Berserk (SSJ3 table), Caulifla follow it; Gogeta / Vegito / Kefla use their
--  source form). Every other table (SSB / Rose, SSBE, UI, MUI, UE, BEAST) and forms without a table: LEVEL_SEC (10 min). The saved seconds
--  are kept; the level is recomputed from them (a shorter time can raise a saved level at once; M.migrate opens what that completes).
-- job 1650 MASTERED_EXTRA (user-approved): a mastered form (last level reached) opens the next form of its chain only after EXTRA_SEC more
--  in it (5 min for every form); a next form that is already open stays open (nothing is ever locked again).
-- job 1657 (user-approved): every grade time doubled (10 / 20 min) and the mastered wait 5 -> 20 min; saved seconds kept (grades recomputed,
--  open forms stay open)
M.LEVEL_SEC_BY={SSJ=600,SSJ2=600,SSJ3=600,SSJ4=600,SSG=600,ULTIMATE=600}
M.EXTRA_SEC=1200
-- Claude 2026-11-21 job 2122 SSJ_BASE_GATE (user: 'SSJ formu taban formunda 20 dk gecirince acilacak'): for the heroes of BASE_GATE (Goku,
--  Vegeta, Gohan; the fusions Gogeta / Vegito follow Goku) SSJ (chain pos 2) is no longer open from the start: it opens after BASE_SEC (20 min) of
--  game time in the hero's Base (lock-on x1.15 and pause as for every mastery time; Gogeta / Vegito Base count for Goku's Base; GokuMod main.lua
--  also counts Goku's Base before the first form pick, while no form session exists yet). Saved as '<hero> <Base row> <sec> 0' in
--  form_mastery.txt (capped at BASE_SEC, nothing counted once SSJ is open). An SSJ already open (saved unlocked flag) or with saved SSJ seconds
--  stays open; nothing is ever locked again. Other mastery heroes (Trunks, Black, Kale, Caulifla): SSJ open from the start as before.
--  T wheel hover: SSJ card 'Gerekli: BASE formunda 20 dk (kalan mm:ss)', Base card '<SSJ> acilmasina: mm:ss'. Shenron wish 1 in Base = the wait ends.
M.BASE_SEC=1200
M.BASE_GATE={Goku=true,Vegeta=true,Gohan=true}
function M.baseGated(name)local inf=M.info[name];return inf~=nil and inf.pos==1 and M.BASE_GATE[inf.fam]==true end
-- seconds still needed in the Base `name` before its SSJ opens (0 = done; nil = not a gated Base)
function M.baseLeft(name)if not M.baseGated(name)then return nil end;local e=S.forms[name];return math.max(0,M.baseSec(name)-(tonumber(e and e.sec)or 0))end -- CLAUDE 3010
--function M.levelSec(name)local inf=M.info[name];local k=inf and inf.canon;return tonumber(k and M.LEVEL_SEC_BY[k])or M.LEVEL_SEC end -- jobs 1650-1657 (flat)
-- Claude 2026-11-20 job 1660 GRADE_STEPS (user-approved): the time of a grade is set per STEP. Forms up to and including God (SSJ, SSJ2,
--  SSJ3, SSJ4, SSG tables + ULTIMATE): A1->A2 10 min, A2->A3 15 min, A3->A4 20 min; forms after God (every other table: SSB / Rose, SSBE, UI,
--  MUI, UE, BEAST, and forms without a table) 25 % more: 12.5 / 18.75 / 25 min. A table with fewer grades uses the first steps (UE 3 grades =
--  12.5 / 18.75; job 2060: SSJ4 has 4 grades). Thresholds are the step sums (pre-God A4 at 45 min). The mastered wait (EXTRA_SEC 20 min), the lock-on rate and pause unchanged.
M.STEPS={pre={600,900,1200},post={750,1125,1500}}
M.PRE_GOD={SSJ=true,SSJ2=true,SSJ3=true,SSJ4=true,SSG=true,ULTIMATE=true}
function M.stepGroup(name)local inf=M.info[name];local k=inf and inf.canon;return(k and M.PRE_GOD[k])and M.STEPS.pre or M.STEPS.post end
-- seconds of each step of `name` (n grades -> n-1 steps; a 1-grade form: one step = complete)
-- CLAUDE 3010 VEGETA_HALF (user 27.11 15:24: 'vegetanin ssj4 e kadar olan formlarinin ustalik sureleri yariya insin'): for the forms of HALF
--  (Vegeta Base gate, SSJ, SSJ2, SSJ3, SSJ4) every mastery time is halved: grade steps 5 / 7.5 / 10 min, the Base gate 10 min, the mastered
--  wait 10 min. Saved seconds kept (grades recomputed, M.migrate opens what that completes; nothing is locked again).
M.HALF={Vegeta={SSJ=true,SSJ2=true,SSJ3=true,SSJ4=true}}
function M.halved(name)local inf=M.info[name];local h=inf and M.HALF[inf.fam];return h~=nil and(inf.pos==1 or h[inf.canon]==true)end
function M.extraSec(name)return M.halved(name)and M.EXTRA_SEC//2 or M.EXTRA_SEC end
function M.baseSec(name)return M.halved(name)and M.BASE_SEC//2 or M.BASE_SEC end
function M.stepsOf(name)local g=M.stepGroup(name);local n=M.levelsOf(name);local h=M.halved(name);local t={};for i=1,math.max(1,n-1)do local v=g[math.min(i,#g)];if h then v=v/2;v=math.tointeger(v)or v end;t[i]=v end;return t end
function M.levelSec(name)return M.stepsOf(name)[1]end -- first step (single-grade forms, compatibility)
local function titleOf(inf)return rowTitle(inf.row)end

-- ---------- file ----------
function M.parse(text)
 local st={forms={},init=false,lastMode=nil}
 for line in tostring(text or''):gmatch('[^\r\n]+')do
  local l=line:match('^%s*(.-)%s*$')
  if l~=''and l:sub(1,1)~='#'then
   local k,v=l:match('^(%S+)%s+(%S+)$')
   if k=='mode'then st.lastMode=(v=='off')and'off'or'on'
   elseif k=='init'then st.init=(v=='1')
   elseif k=='buff'then st.buff=tonumber(v) -- Claude 2026-11-22 job 2185 MASTERY_BUFF
   elseif k=='heroes'then st.heroes={};for h in v:gmatch('[^,]+')do st.heroes[h]=true end -- job 1546: heroes whose old unlocks were taken
   else local h,n,sec,u=l:match('^(%S+)%s+(%S+)%s+([%d%.eE%+%-]+)%s+([01])$') -- job 1546: v2 line = <hero> <form> <sec> <0|1>
    if not h then n,sec,u=l:match('^(%S+)%s+([%d%.eE%+%-]+)%s+([01])$');if n then st.v1=(st.v1 or 0)+1 end end -- v1 line (shared file, jobs 1539-1545)
    if n and tonumber(sec)then st.forms[n]={sec=math.max(0,tonumber(sec)),unlocked=(u=='1'),hero=h}end end
  end
 end
 return st
end
-- job 1546 PER_HERO: progress is kept per hero (every form row belongs to one hero; a fusion form writes to its source hero's form)
function M.heroOf(n)local f=M.famOf[n];return f or'Goku'end
function M.serialize(st)
 local out={'# Claude job 1539 / 1546 FORM_MASTERY v2: <hero> <form> <seconds in the form> <unlocked 0|1> (5 / 10 min per level + 5 min mastered, job 1650), one block per hero. Moving this file away = start over.',
  'mode '..(st.lastMode=='off'and'off'or'on'),'init '..(st.init and'1'or'0')}
  if tonumber(st.buff)and st.buff>0 then out[#out+1]=string.format('buff %.1f',st.buff)end -- Claude 2026-11-22 job 2185 MASTERY_BUFF
 do local hs={};for h in pairs(st.heroInit or{})do hs[#hs+1]=h end;table.sort(hs);if #hs>0 then out[#out+1]='heroes '..table.concat(hs,',')end end
 local names={};for n in pairs(st.forms)do names[#names+1]=n end
 table.sort(names,function(a,b)local ha,hb=M.heroOf(a),M.heroOf(b);if ha~=hb then return ha<hb end;return a<b end)
 for _,n in ipairs(names)do local e=st.forms[n];out[#out+1]=string.format('%s %s %.1f %d',M.heroOf(n),n,e.sec or 0,e.unlocked and 1 or 0)end
 return table.concat(out,'\n')..'\n'
end
function M.load()
 S.buff=nil;S.buffLast=nil -- Claude 2026-11-22 job 2185 MASTERY_BUFF: a save without a file has no buff
 local f=io.open(M.FILE,'r');if not f then return false end
 local t=f:read('*a');f:close();local st=M.parse(t);S.forms=st.forms;S.init=st.init;S.lastMode=st.lastMode;S.migrate=st.v1
 S.buff=st.buff;S.buffLast=nil -- Claude 2026-11-22 job 2185 MASTERY_BUFF
 S.heroInit=st.heroes or{};if st.init and not st.heroes then S.heroInit={Goku=true,Vegeta=true,Gohan=true}end -- v1 file: these three were snapshotted by job 1539
 return true
end
function M.save()
 local ok=pcall(function()local f=io.open(M.FILE,'w');if f then f:write(M.serialize(S));f:close()end end)
 S.dirty=false;S.savedAt=clock();return ok
end
local function firstLine(path)local f=io.open(path,'r');if not f then return nil end;local v=f:read('*l')or'';f:close();return v end
-- job 1650 ALWAYS_ON (user 19.11: 'form ustaligini acip kapatmaya gerek yok'): FORM USTALIGI is always ACIK; form_mastery_mode.txt is no longer
--  read (the settings row is info only). The KAPALI code paths (S.on false) stay but are never reached.
--function M.readMode()local v=firstLine(M.MODE_FILE);return not(v and v:lower():match('^%s*off'))end
function M.readMode()return true end
function M.readNonCanon()local v=firstLine(M.NC_FILE);return(v and v:lower():match('^%s*on'))~=nil end
-- Claude 2026-11-19 job 1657 NC_GATE (user-approved): NON CANON FORMS can be switched on only once GOKU's MUI is mastered (MUI at its last
--  grade; fusions / other heroes do not count). Until then the switch file is forced back to 'off' (non-canon rows hidden by the usual
--  setNonCanon rules) and Mods/GokuMod/noncanon_unlocked.txt = 0 tells the AYARLAR row (GokuKameMenu) to show KILITLI; 1 + a toast when MUI
--  reaches its last grade.
M.NC_UNLOCK_FILE='Mods/GokuMod/noncanon_unlocked.txt'
function M.ncUnlocked()return M.info.MUI~=nil and M.complete('MUI')==true end
function M.ncSync()
 local u=M.ncUnlocked();if S.ncU==u then return u end;local first=S.ncU==nil;S.ncU=u
 pcall(function()local f=io.open(M.NC_UNLOCK_FILE,'w');if f then f:write(u and'1'or'0');f:close()end end)
 if u and not first then log('FORM_MASTERY NC_GATE: Goku MUI tamam -> NON CANON FORMS acilabilir');toast('MUI USTALIGI TAMAM: NON CANON FORMS artik AYARLAR > FORMLAR da acilabilir!','.8,.52,1',7)end
 return u
end
function M.readNonCanonGated()
 local on=M.readNonCanon();if not on then return false end
 if M.ncSync()then return true end
 pcall(function()local f=io.open(M.NC_FILE,'w');if f then f:write('off');f:close()end end) -- forced back to KAPALI
 if not S.ncForcedLog then S.ncForcedLog=true;log('FORM_MASTERY NC_GATE: NON CANON FORMS ACIK ama Goku MUI ustaligi yok -> KAPALI')end
 return false
end

-- ---------- mastery maths ----------
function M.levelsOf(name)local inf=M.info[name];return inf and inf.tbl and #inf.tbl or 1 end
local function entry(name)local e=S.forms[name];if not e then e={sec=0,unlocked=false};S.forms[name]=e end;return e end
-- -> level (1..n), n, complete, seconds left to the next level (or to completion; nil when complete)
function M.level(name)
 local e=S.forms[name];local sec=e and e.sec or 0;local n=M.levelsOf(name);local st=M.stepsOf(name) -- job 1660: per step
 if n<=1 then local done=sec>=st[1];return 1,1,done,(not done)and(st[1]-sec)or nil end
 local l,acc=1,0
 for i=1,n-1 do acc=acc+st[i];if sec>=acc then l=i+1 else return l,n,false,acc-sec end end
 return n,n,true,nil
end
function M.complete(name)local _,_,d=M.level(name);return d end
-- job 1650: seconds at which the form is mastered; the next form of the chain; seconds still needed in a mastered form before the next
--  form opens (0 = ready, nil = not mastered yet)
function M.doneAt(name)local t=0;for _,v in ipairs(M.stepsOf(name))do t=t+v end;return t end -- job 1660: sum of the steps
function M.nextOf(name)local inf=M.info[name];if not inf or not M.chains[inf.fam]then return nil end;return M.chains[inf.fam][inf.pos+1]end
function M.extraLeft(name)if not M.complete(name)then return nil end;local e=S.forms[name];local sec=e and e.sec or 0;return math.max(0,M.doneAt(name)+M.extraSec(name)-sec)end -- CLAUDE 3010
function M.ready(name)local x=M.extraLeft(name);return x~=nil and x<=0 end
local function fusionBase(fam)if not V then return nil end;return(V.fusionGod and V.FUSION_POST or V.FUSION_PRE)[fam]end
-- job 1546 GOHAN_BASE (user): Gohan's hero base is x1 until Goku's SSB (Blue) is open (FormUnlocks.allowed('SSB'), Shenron grants
--  included), then x5000 (goku_hero_base_power). Every Gohan row follows (tables, Base, rows without a table, non-canon rows), live.
M.DYN_BASE={Gohan='SSB'};M.base={}
function M.heroBase(fam)local b=tonumber(M.base[fam])or 1;if M.DYN_BASE[fam]and S.dynOpen and S.dynOpen[fam]==false then return 1 end;return b end
local function dynK(fam)local b=tonumber(M.base[fam])or 1;if b<=0 then return 1 end;return M.heroBase(fam)/b end
-- -> multiplier, ki drain per second of the CURRENT level (ACIK) or the load-time / job 1538 value (KAPALI / no table)
function M.values(name)
 local sh=M.share[name]
 if sh then
  local r=sh.row;local old=(V and V.fusionGod==false)and r.fusionPre or r.fusionPost or r.masteryOrig
  local gi=M.info[sh.goku];local fb=fusionBase(sh.fam)
  if S.on and gi and gi.tbl and fb then local v=gi.tbl[(M.level(sh.goku))];return fb*v[1],v[2]*M.DRAIN_SCALE end
  return old,0
 end
 local inf=M.info[name]
 if not inf then local r=M.byName[name];local f=M.famOf[name];if r and f and M.DYN_BASE[f]then return(r.masteryOrig or r.multiplier)*dynK(f),0 end;return nil,0 end
 if not S.on or not inf.tbl then return inf.orig*dynK(inf.fam),0 end
 local v=inf.tbl[(M.level(name))];return v[1]*M.heroBase(inf.fam),v[2]*M.DRAIN_SCALE -- job 1544: drain x0.5; job 1546: live hero base
end
function M.drainOf(name)if not S.on then return 0 end;local _,d=M.values(name);return d or 0 end
function M.unlocked(name)
 if name=='Base'then return true end
 local inf=M.info[name];if not inf then return nil end
 if inf.pos==1 or(inf.pos==2 and not M.BASE_GATE[inf.fam])then return true end -- job 2122: a gated SSJ waits for BASE_SEC in Base
 local e=S.forms[name];if e and(e.unlocked or(inf.pos==2 and(tonumber(e.sec)or 0)>0))then return true end -- job 2122: saved SSJ progress = open
 local prev=M.chains[inf.fam][inf.pos-1]
 if inf.pos==2 then local x=prev and M.baseLeft(prev.row.name);return x~=nil and x<=0 end -- job 2122
 return prev~=nil and M.ready(prev.row.name) -- job 1650: mastered + EXTRA_SEC
end
-- the mastery form that counts / shows for `name` (a fusion form -> Goku's form)
function M.target(name)local sh=M.share[name];if sh then return sh.goku end;return name end

-- ---------- build ----------
local function set(list)local s={};for _,n in ipairs(list or{})do s[n]=true end;return s end
function M.build(forms,familyOf,base,data)
 M.chains={};M.info={};M.share={};M.byName={};M.index={};M.famOf={};M.famBase={};M.noncanon={};M.forms=forms
 data=type(data)=='table'and data or{};M.fallback=data.fallback or{};M.crystal=data.crystal or{} -- CLAUDE 3018
 local canon={};for fam,list in pairs(data.canon or{})do canon[fam]=set(list)end
 for i,r in ipairs(forms)do if type(r)=='table'and type(r.name)=='string'then
  M.index[r.name]=i;M.byName[r.name]=r;r.masteryOrig=r.masteryOrig or r.multiplier
  local ok,f=pcall(familyOf,r.name);f=ok and f or nil;M.famOf[r.name]=f
  local cs=f and canon[f]
  if cs then
   if cs[r.name]then r.canonForm=true else r.noncanon=true;M.noncanon[#M.noncanon+1]=r end
   if not r.disabled and(not M.famBase[f]or(tonumber(r.masteryOrig)or 0)<(tonumber(forms[M.famBase[f]].masteryOrig)or 0))then M.famBase[f]=i end
  end
 end end
 -- job 1539b: removed forms (goku_canon_forms.removed) are out of the game in every mode
 for _,n in ipairs(data.removed or{})do local r=M.byName[n];if r then r.removedForm=true;r.disabled=true;r.ncHid=nil end end
 for fam,map in pairs(data.mastery or{})do
  local rows={}
  for i,r in ipairs(forms)do
   if type(r)=='table'and r.canonForm and not r.disabled and not r.fusionFam and M.famOf[r.name]==fam and tonumber(r.multiplier)and not(data.skip or{})[r.name]then rows[#rows+1]={row=r,i=i,orig=r.masteryOrig}end -- CLAUDE 3018: skip
  end
  table.sort(rows,function(a,b)if a.orig~=b.orig then return a.orig<b.orig end;return a.i<b.i end)
  local hb=tonumber((data.heroBase or{})[fam])or tonumber(base[fam])or 1;M.base[fam]=hb -- CLAUDE 3018: data.heroBase (Broly = Ikari cap)
  for p,x in ipairs(rows)do
   local canonKey=map[x.row.name]
   x.fam=fam;x.pos=p;x.canon=canonKey;x.tbl=canonKey and M.TABLES[canonKey]or nil;x.base=hb
   if x.row.tierMultiplier==nil then x.row.tierMultiplier=x.orig end -- tiers stay the load-time power (FormUnlocks.build already ran)
   M.info[x.row.name]=x
  end
  M.chains[fam]=rows
 end
 for fam,map in pairs(data.shared or{})do for name,goku in pairs(map)do
  local r=M.byName[name];if r and r.canonForm and(goku=='Base'or M.info[goku]or M.byName[goku])then M.share[name]={row=r,fam=fam,goku=goku}end -- job 1546: the source may be a hero without mastery yet (Kefla -> Caulifla)
 end end
end
-- rows switched in place; -> list of changed names
function M.applyMultipliers()
 local changed={}
 local function put(name,r)local v=M.values(name);if finite(v)and r.multiplier~=v then r.multiplier=v;changed[#changed+1]=name end end
 for name,inf in pairs(M.info)do if inf.tbl or M.DYN_BASE[inf.fam]then put(name,inf.row)end end
 for name,r in pairs(M.byName)do local f=M.famOf[name];if f and M.DYN_BASE[f]and not M.info[name]and not r.fusionFam then put(name,r)end end -- job 1546: Gohan rows without mastery
 if V then for name,sh in pairs(M.share)do if sh.goku~='Base'and M.info[sh.goku]and M.info[sh.goku].tbl then put(name,sh.row)end end end
 if #changed>0 and type(M.onChange)=='function'then pcall(M.onChange,changed)end
 return changed
end
-- Forms index of the Base of the hero of `name`
function M.baseIndex(name)local f=M.famOf[name];local i=f and M.famBase[f]
 if f and(not i or(M.forms[i]and M.forms[i].disabled))then local fb=M.fallback[f];i=fb and M.index[fb]or i end -- job 1540: Mini Vegeta -> Vegeta Base
 return i end

-- ---------- non canon ----------
function M.hidden(name)
 if type(name)~='string'then return false end
 if S.nc then local r=M.byName[name];if not r and name:sub(1,4)=='Goku'then r=M.byName[name:sub(5)]end;return r~=nil and r.removedForm==true end
 local r=M.byName[name];if not r and name:sub(1,4)=='Goku'then r=M.byName[name:sub(5)]end -- companion ids: OWN_Goku<form>
 return r~=nil and(r.noncanon==true or r.removedForm==true)
end
function M.setNonCanon(on,force)
 if S.nc==on and not force then return false end
 S.nc=on
 for _,r in ipairs(M.noncanon)do -- only rows hidden HERE are shown again (SSB4 / shelved / removed rows stay disabled)
  if r.removedForm then r.disabled=true;r.ncHid=nil
  elseif on then if r.ncHid then local bi=M.famBase[M.famOf[r.name]];local br=bi and M.forms[bi];r.ncHid=nil;if not(br and br.disabled)then r.disabled=nil end end -- a shelved hero (Black: its Base disabled) stays shelved
  elseif not r.disabled then r.disabled=true;r.ncHid=true end
 end
 S.ver=S.ver+1;_G.GokuFormHiddenVer=S.ver
 log('FORM_MASTERY NON CANON FORMS '..(on and'ACIK'or'KAPALI')..' ('..#M.noncanon..' form)')
 return true
end

-- ---------- events ----------
local function describe(name)local v,d=M.values(name);return string.format('x%.4g, ki %s%%/s',v or 0,pct(d or 0))end
local function after(name,bl,bdone,bready)
 local inf=M.info[name];local l,n,done=M.level(name)
 if l>bl then
  M.applyMultipliers()
  log(string.format('FORM_MASTERY %s %s L%d (%s)',inf.fam,name,l,describe(name)))
  local v,d=M.values(name)
  toast(string.format('%s %s USTALIK A%d/%d: x%s, ki %%%s/sn',inf.fam:upper(),titleOf(inf),l,n,PF and PF.words(v or 0)or string.format('%.3g',v or 0),pct(d or 0)),'1,.85,.2',5)
 end
 -- job 1650 MASTERED_EXTRA: complete = mastered; the next form opens EXTRA_SEC later (ready)
 local ready=M.ready(name);local nx=M.chains[inf.fam][inf.pos+1]
 local was=nx~=nil and(nx.pos<=2 or(S.forms[nx.row.name]~=nil and S.forms[nx.row.name].unlocked==true))
 if done and not bdone then
  log(string.format('FORM_MASTERY %s %s complete (L%d/%d)',inf.fam,name,l,n))
  if not nx then toast(titleOf(inf)..' USTALIGI TAMAM (son form)','.4,1,.4',5)
  elseif was then toast(titleOf(inf)..' USTALIGI TAMAM','.4,1,.4',4)
  elseif not ready then toast(string.format('%s USTALIGI TAMAM: %s icin bu formda %d dk daha',titleOf(inf),titleOf(nx),math.ceil(M.extraSec(name)/60)),'.4,1,.4',6)end -- CLAUDE 3010
  if name=='MUI'then toast('MUI USTALIGI: UI kacinma %'..math.floor(M.REWARD_CHANCE*100)..' tum formlarda','.75,.85,1',7);pcall(M.rewardSync)end -- job 1540
 end
 if ready and not bready and nx then
  entry(nx.row.name).unlocked=true
  if not was then log('FORM_MASTERY unlock '..nx.row.name);toast(string.format('%s USTALIGI TAMAM: %s %s ACILDI!',titleOf(inf),inf.fam:upper(),titleOf(nx)),'.4,1,.4',6)end
 end
 if(done and not bdone)or(ready and not bready)or l>bl then M.save()end
end
-- add seconds to a mastery form (game time spent in it / in its fusion form, or a Shenron wish)
function M.add(name,sec)
 local inf=M.info[name];if not inf or inf.pos==1 or not(sec>0)then return false end
 local bl,_,bdone=M.level(name);local bready=M.ready(name);local e=entry(name);e.sec=e.sec+sec;e.unlocked=true;S.dirty=true
 after(name,bl,bdone,bready);return true
end
-- job 2122: game time in a gated Base -> its SSJ opens at BASE_SEC (log + toast + save once); nothing is counted once SSJ is open
function M.baseAdd(name,sec)
 sec=tonumber(sec);if not M.baseGated(name)or not(sec and sec>0)then return false end
 local inf=M.info[name];local nx=M.chains[inf.fam][2];if not nx or M.unlocked(nx.row.name)then return false end
 local bs=M.baseSec(name) -- CLAUDE 3010
 local e=entry(name);e.sec=math.min(bs,(tonumber(e.sec)or 0)+sec);S.dirty=true
 if e.sec>=bs then entry(nx.row.name).unlocked=true
  log('FORM_MASTERY unlock '..nx.row.name..' (Base '..math.floor(bs/60)..' dk, job 2122)')
  toast(string.format('%s USTALIGI TAMAM: %s %s ACILDI!',M.formLabel(inf.fam,name),inf.fam:upper(),titleOf(nx)),'.4,1,.4',6);M.save()
 end
 return true
end
-- job 1650: saved progress under the new level times / EXTRA_SEC: every next form whose previous form is already ready opens now (logged +
--  toast once, saved); an open form is never locked again. -> number of forms opened
function M.migrate()
 if not S.init then return 0 end
 local n=0
 for fam,ch in pairs(M.chains)do for i,x in ipairs(ch)do local nx=ch[i+1]
  if x.pos>1 and nx and M.ready(x.row.name)then local e=S.forms[nx.row.name]
   if not(e and e.unlocked)then entry(nx.row.name).unlocked=true;n=n+1;log('FORM_MASTERY unlock '..nx.row.name..' (job 1650 seviye sureleri)')
    toast(string.format('%s USTALIGI TAMAM: %s %s ACILDI!',titleOf(x),fam:upper(),titleOf(nx)),'.4,1,.4',6)end
  end end end
 if n>0 then M.save()end
 return n
end
-- Claude 2026-11-19 job 1650 LOCK_RATE (user-approved): while the player is LOCKED ON to a target (the game's own LockONActor on the
--  PlayerReference character, else on the pawn - the same signal goku_fun / goku_companion_ai / goku_power_extras read in this Lua state)
--  every game second in the form counts LOCK_RATE (1.25) s of mastery: levels and the mastered EXTRA_SEC alike. Paused = nothing (as before);
--  the returned dt (ki drain) stays real time. Read fresh on every tick (game thread), no UObject kept. M.lockProbe is replaceable (tests).
M.LOCK_RATE=1.15 -- job 1657 (user-approved): 1.25 -> 1.15
-- Claude 2026-11-22 job 2185 MASTERY_BUFF (user: 'shenronda ki form ustaligini +1 eklemek yerine 5 dk boyunca %50 daha hizli ustalik puani olarak
--  ekle'): Shenron wish 1 / the tournament form reward give BUFF_SEC of PLAY time in which every mastery second (any form, the Base gate too)
--  counts x BUFF_RATE (on top of the lock-on rate). Kept in form_mastery.txt ('buff <seconds left>', per save since job 2181); it runs down only
--  while the game time runs (pause / menu / game closed = nothing). A second wish while active sets 5:00 again (no stacking).
M.BUFF_RATE=1.5;M.BUFF_SEC=300
function M.buffLeft()local b=tonumber(S.buff)or 0;if b>0 then return b end;return 0 end
function M.buffRate()if M.buffLeft()>0 then return M.BUFF_RATE end;return 1 end
function M.buffTick(now)
 if not finite(now)then S.buffLast=nil;return end
 if S.buffLast and now>S.buffLast and M.buffLeft()>0 then local d=math.min(M.DT_MAX,now-S.buffLast);S.buff=math.max(0,S.buff-d);S.dirty=true
  if S.buff<=1e-6 then S.buff=nil;log('FORM_MASTERY buff bitti');toast('USTALIK HIZI bitti','.8,.8,.8',4)end end
 S.buffLast=now
end
function M.wishBuff()
 if not S.on or not S.init then return nil end
 local had=M.buffLeft()>0;S.buff=M.BUFF_SEC;S.dirty=true;M.save()
 log(string.format('FORM_MASTERY buff x%g %d s%s',M.BUFF_RATE,M.BUFF_SEC,had and' (yeniden 5:00, ust uste binmez)'or''))
 return{name='buff',title='USTALIK HIZI',mastery='USTALIK HIZI +%50 - 5:00',buff=true,reset=had}
end
function M.lockedOn()
 local ok,res=pcall(function()
  local okU,U=pcall(require,'UEHelpers');if not okU or type(U)~='table'then return false end
  local pc=U.GetPlayerController();if not(pc and pc:IsValid())then return false end
  local pawn=pc:K2_GetPawn();if not(pawn and pawn:IsValid())then return false end
  local function lk(o)local t;pcall(function()t=o:GetPropertyValue('LockONActor')end);if t and t:IsValid()then return t end end
  local owner;pcall(function()owner=pawn:GetPropertyValue('PlayerReference')end)
  local t=(owner and owner:IsValid()and lk(owner))or lk(pawn);if not t then return false end
  local dead;pcall(function()dead=t:GetPropertyValue('dead?')end);return dead~=true
 end)
 return ok and res==true
end
M.lockProbe=function()return M.lockedOn()end
-- -> true while the lock-on rate was active on a recent tick (hover panel)
function M.lockActive()return S.lockOn==true and clock()-(S.lockAt or -1e9)<1.5 end
-- job 1656 FORM_TIMER (AYARLAR > OYNANIS > FORMLAR 'FORM SAYACI', Mods/GokuMod/form_timer.txt 'off' = KAPALI, default ACIK): while the player
--  is in a mastery form, one HUD line through goku_toast slot '@formtimer@' (GokuKameMenu, left-middle, fades in / out with goku_fx_present),
--  rewritten once per second: '<FORM> A2/4 03:47' / mastered: 'USTA - <NEXT>: 04:12'; nothing when the form is complete and its next form
--  open, in Base / a non-mastery form, or while paused (the line fades out 1.6 s after the last write).
M.TIMER_FILE='Mods/GokuMod/form_timer.txt'
function M.timerOn()local now=clock();if S.tmrAt==nil or now-S.tmrAt>=2 or now<S.tmrAt then S.tmrAt=now;local v=firstLine(M.TIMER_FILE);S.tmrOn=not(v and v:lower():match('^%s*off'))end;return S.tmrOn end
function M.hudLine(name)
 local t=M.target(name);local inf=M.info[t];if not S.on or not S.init or not inf or inf.pos==1 then return nil end
 local l,n,done,left=M.level(t);local lab=M.formLabel(inf.fam,t)
 if not done then return string.format('%s A%d/%d %s',lab,l,n,M.clockText(left or 0,t))end
 local x,nx=M.waitLeft(t);if x then return'USTA - '..M.formLabel(nx.fam,nx.row.name)..': '..M.clockText(x,t)end
 return nil
end
function M.hudTick(name)
 local now=clock();if S.hudAt and now-S.hudAt<1 and now>=S.hudAt then return end;S.hudAt=now
 if not M.timerOn()then return end
 local ok,line=pcall(M.hudLine,name);if ok and type(line)=='string'then toast('@formtimer@'..line,'1,.85,.2',1.6)end
end
-- per tick: name = the player's current form, now = game seconds (nil = unknown / paused) -> dt (0 when nothing counted)
function M.step(name,now)
 local bRate=M.buffRate();pcall(M.buffTick,now) -- Claude 2026-11-22 job 2185 MASTERY_BUFF: the rate of this tick, then the play time runs down (also outside mastery forms)
 local t=M.target(name)
 if not S.on or not S.init or not finite(now)or not(M.info[t]or M.share[name])then S.lastName=nil;S.lastNow=nil;return 0 end
 if S.lastName~=name or not S.lastNow or now<S.lastNow then S.lastName=name;S.lastNow=now;return 0 end
 local dt=math.min(M.DT_MAX,now-S.lastNow);S.lastNow=now;if not(dt>0)then return 0 end
 local rate=1;do local okL,on=pcall(M.lockProbe);S.lockOn=okL and on==true;S.lockAt=clock();if S.lockOn then rate=M.LOCK_RATE end end -- job 1650 LOCK_RATE
 rate=rate*bRate -- Claude 2026-11-22 job 2185 MASTERY_BUFF
 if M.info[t]and M.info[t].pos>1 then M.add(t,dt*rate) -- job 1659 HUD_OFF (user: 'sayac ekranin solunda degil, formun uzerine getirince cikmali'): HUD line off
  --[[job 1659 HUD_OFF]] --pcall(M.hudTick,name) -- job 1656 FORM_TIMER (functions kept, never called)
 elseif M.baseGated(t)then M.baseAdd(t,dt*rate) -- job 2122 SSJ_BASE_GATE: Base time (Gogeta / Vegito Base -> Goku's Base)
 elseif M.share[name]and t~='Base'and M.byName[t]then local e=entry(t);e.sec=e.sec+dt*rate;S.dirty=true end -- job 1546: Kefla time kept for Caulifla (no levels until Caulifla has tables)
 if S.dirty and clock()-S.savedAt>=M.SAVE_EVERY then M.save()end
 return dt
end
function M.idle()S.lastName=nil;S.lastNow=nil;S.buffLast=nil;if S.dirty and clock()-S.savedAt>=M.SAVE_EVERY then M.save()end end
-- the row of the current form changed since the last tick (level up / mode switch / Shenron) -> re-apply it
function M.changed(index,mult)
 local was=S.seenIdx==index and S.seenMult;S.seenIdx=index;S.seenMult=mult
 return was~=nil and was~=false and was~=mult
end

-- ---------- mode / snapshot ----------
-- the old unlocks (orb capacity + Shenron) taken once when ACIK starts (first start or after KAPALI): they stay open, mastery L1
function M.snapshot(orig,only) -- job 1546: only = one hero (a hero that got mastery later: Trunks / Black / Kale / Caulifla)
 local n=0;S.heroInit=S.heroInit or{}
 -- job 2122: a gated SSJ (Goku / Vegeta / Gohan) is not taken from the old unlocks
 for name,inf in pairs(M.info)do if inf.pos>1 and not(inf.pos==2 and M.BASE_GATE[inf.fam])and(not only or inf.fam==only)then local ok,yes=pcall(orig,name);if ok and yes and not(S.forms[name]and S.forms[name].unlocked)then entry(name).unlocked=true;n=n+1 end end end
 if only then S.heroInit[only]=true else for f in pairs(M.chains)do S.heroInit[f]=true end;S.init=true;S.lastMode='on'end
 M.save()
 log('FORM_MASTERY snapshot'..(only and(' '..only)or'')..': '..n..' formun eski kilidi acik kaldi (mastery L1)')
 return n
end
function M.setOn(on)
 if S.on==on then return false end
 S.on=on;M.applyMultipliers();log('FORM_MASTERY mode '..(on and'ACIK'or'KAPALI'))
 if not on and S.init and S.lastMode~='off'then S.lastMode='off';M.save()end
 return true
end
-- every tick: mode files (2 s), then the snapshot once the save is loaded (hasCapacity)
function M.poll(hasCapacity,force)
 local now=clock()
 if force or now-S.modeAt>=M.MODE_EVERY or now<S.modeAt then S.modeAt=now;M.setOn(M.readMode());pcall(M.ncSync);M.setNonCanon(M.readNonCanonGated())end -- job 1657 NC_GATE
 if S.on and hasCapacity and(not S.init or S.lastMode=='off')and M.orig then M.snapshot(M.orig)end
 if S.on and hasCapacity and S.init and M.orig then for f in pairs(M.chains)do if not(S.heroInit or{})[f]then M.snapshot(M.orig,f)end end end -- job 1546
 pcall(M.rewardSync)
 if force or now-(S.tabAt or -1e9)>=3 or now<(S.tabAt or 0)then S.tabAt=now -- job 1652: table file follows live multipliers (non-canon list)
  if M.ncSig()~=S.tabSig then pcall(M.writeTable)end end
 if hasCapacity and M.U and(force or now-(S.dynAt or -1e9)>=1 or now<(S.dynAt or 0))then S.dynAt=now;S.dynOpen=S.dynOpen or{}
  for fam,gate in pairs(M.DYN_BASE)do local ok,yes=pcall(M.U.allowed,gate)
   if ok and S.dynOpen[fam]~=(yes==true)then S.dynOpen[fam]=(yes==true);M.applyMultipliers();log(string.format('GOHAN_BASE %s gate %s=%s base=x%g',fam,gate,tostring(yes==true),M.heroBase(fam)))end end end
end
function M.rewardOn()return S.on and S.init and M.info.MUI~=nil and M.complete('MUI')end
function M.rewardSync()
 local on=M.rewardOn()==true;if S.reward==on then return end;S.reward=on
 local f=io.open(M.REWARD_FILE,'w');if f then f:write(on and('1 '..M.REWARD_CHANCE)or'0');f:close()end
 log('FORM_MASTERY MUI_REWARD '..(on and('ACIK: UI kacinma %'..math.floor(M.REWARD_CHANCE*100)..' tum formlarda')or'kapali'))
end

-- ---------- unlock gate / ki / UI ----------
function M.allowed(orig,name,...)
 local r=M.byName[name]
 if r and r.removedForm then local _,needed=orig(name,...);return false,needed end -- job 1539b
 if r and r.noncanon then if S.nc then return true,0 end;local _,needed=orig(name,...);return false,needed end
 if not S.on or not S.init then return orig(name,...)end
 if(M.crystal or{})[name]then return orig(name,...)end -- CLAUDE 3018: Broly IKARI / SSJ keep the crystal-capacity unlock
 local sh=M.share[name]
 local hi=S.heroInit or{}
 if sh and M.info[sh.goku]and not hi[M.info[sh.goku].fam]then return orig(name,...)end -- job 1546: hero not snapshotted yet -> old rule
 if M.info[name]and not hi[M.info[name].fam]then return orig(name,...)end
 if sh then local _,needed=orig(name,...)
  if sh.goku=='Base'or M.info[sh.goku]then return M.unlocked(sh.goku)==true,needed end
  return(orig(sh.goku,...))==true,needed end -- job 1546: a source without mastery (Caulifla): the source form's own unlock
 if not M.info[name]then return orig(name,...)end
 local _,needed=orig(name,...)
 return M.unlocked(name)==true,needed
end
-- once per REVERT_EVERY s -> true (a revert to Base may be tried now)
function M.revertDue()local now=clock();if now-S.revertAt<M.REVERT_EVERY and now>=S.revertAt then return false end;S.revertAt=now;return true end
-- ki reached 0 in a draining form -> true when a revert to Base should be tried now
function M.kiOut(name)
 S.kiLocked=true;if not M.revertDue()then return false end
 if not S.kiLog then S.kiLog=true;log('FORM_MASTERY ki 0 in '..tostring(name)..' -> Base');toast('KI BITTI: Base forma donuldu (ki %'..math.floor(M.REFILL*100)..' olunca tekrar donusebilirsin)','1,.45,.3',5)end
 return true
end
-- -> message when a draining form must wait for ki (after a ki-0 revert), else nil
function M.kiBlock(name,actor)
 if not S.on or not S.kiLocked or M.drainOf(name)<=0 then return nil end
 local ki,km;pcall(function()ki=actor:GetPropertyValue('KiMeter');km=actor:GetPropertyValue('KiMeterMaximum')end)
 if finite(ki)and finite(km)and km>0 and ki>=km*M.REFILL then S.kiLocked=false;S.kiLog=nil;return nil end
 toast('Ki yetersiz: %'..math.floor(M.REFILL*100)..' olunca donusebilirsin (sarj et)','1,.45,.3',3)
 return string.format('FORM_MASTERY ki yetersiz: %s icin ki %%%d gerekli',tostring(name),math.floor(M.REFILL*100))
end
-- job 1660: step minutes as text, '10/15/20 dk' (12.5 / 18.75 kept)
function M.minsList(t)local o={};for _,v in ipairs(t)do o[#o+1]=string.format('%g',v/60)end;return table.concat(o,'/')end
function M.stepsText(name)return M.minsList(M.stepsOf(name))..' dk'end
local function mins(sec)if sec>=60 then return math.ceil(sec/60)..' dk'end;return math.ceil(sec)..' sn'end
M.mins=mins
-- Claude 2026-11-19 job 1656 LIVE_COUNTDOWN (user: 'ustalik sayaclarini dinamik hale getir, geri sayimi olsun'): remaining time as mm:ss
--  (h:mm:ss from 1 h). For the form the player is in now while the lock-on rate is active, the game seconds still needed are divided by
--  LOCK_RATE (the real time left). Pause counts nothing (the step does not run), so the shown time simply stops.
function M.clockText(sec,t)
 sec=tonumber(sec)or 0;if t and M.lockActive()and S.lastName and M.target(S.lastName)==t then sec=sec/M.LOCK_RATE end
 -- CLAUDE 2558 BUFF_TICK (user 24.11 12:53): the Shenron buff no longer shortens the shown time; the countdown itself now runs x1.5 fast while the buff lasts (was: real time left + a second timer line)
 local s=math.max(0,math.ceil(sec-1e-9));local h,m=math.floor(s/3600),math.floor(s%3600/60);s=s%60
 if h>0 then return string.format('%d:%02d:%02d',h,m,s)end;return string.format('%02d:%02d',m,s)
end
-- job 1650: mastered and the next form still waits for EXTRA_SEC -> seconds left, else nil
local function waitLeft(t)local nx=M.nextOf(t);local x=M.extraLeft(t);if nx and x and x>0 and not M.unlocked(nx.row.name)then return x,nx end end
M.waitLeft=waitLeft
function M.cardNote(name)
 if not S.on or not S.init then return nil end
 local t=M.target(name);local inf=M.info[t];if not inf or inf.pos==1 then return nil end
 local l,n,done,left=M.level(t)
 if done then local x=waitLeft(t);if x then return'USTA: '..M.clockText(x,t)end;return'MASTERED'end -- CLAUDE 2555 MASTERED (user 23.11 19:10: 'tamam yerine Mastered yazsin'; was 'UST TAMAM')
 return string.format('UST A%d/%d %s',l,n,M.clockText(left or 0,t)) -- job 1652 GRADE (anime 'asama' / grade); job 1656 mm:ss
end
function M.lockText(name)
 if not S.on or not S.init then return nil end
 local sh=M.share[name]
 if sh then local gi=M.info[sh.goku];if not gi or M.unlocked(sh.goku)then return nil end;return gi.fam:upper()..' '..titleOf(gi):sub(1,8)..' GEREKLI'end
 local inf=M.info[name];if not inf or inf.pos<=1 or M.unlocked(name)then return nil end
 local prev=M.chains[inf.fam][inf.pos-1]
 if inf.pos==2 then return'USTALIK: '..M.formLabel(inf.fam,prev.row.name)..' '..math.floor(M.baseSec(prev.row.name)/60)..' dk'end -- job 2122; CLAUDE 3010
 return'USTALIK: '..titleOf(prev):sub(1,12)
end
-- Shenron wish 1 / tournament form reward (goku_fun): +1 mastery level on the current form (a fusion form -> Goku's form); Base or a
--  complete form -> the first open, incomplete form of the hero's chain. -> {name,title,mastery=text} or nil (old wish)
-- job 1650: a mastered form whose next form still waits (EXTRA_SEC) counts as unfinished: the wish completes that wait (= its '+1 level')
function M.wish(current)
 if not S.on or not S.init then return nil end
 local t=M.target(current or'')
 local inf=M.info[t];if not inf and t=='Base'then inf=M.chains.Goku and M.chains.Goku[1]end
 if not inf then return nil end
 local function open(x)return not M.complete(x.row.name)or waitLeft(x.row.name)~=nil end
 local target=inf
 if inf.pos==1 or not open(inf)then
  target=nil;for _,x in ipairs(M.chains[inf.fam])do if x.pos>1 and M.unlocked(x.row.name)and open(x)then target=x;break end end
 end
 if not target then -- job 2122: in a gated Base whose SSJ still waits -> the wish ends the wait
  local b=M.chains[inf.fam][1];local x=b and M.baseLeft(b.row.name)
  if inf.pos==1 and x and x>0 then M.baseAdd(b.row.name,x);log('FORM_MASTERY wish '..b.row.name..' Base suresi tamam')
   return{name=b.row.name,title=b.row.title,mastery=string.format('%s USTALIGI A1/1 (TAMAM)',M.formLabel(inf.fam,b.row.name))}end
  return nil
 end
 local name=target.row.name;local l,n,done,left=M.level(name);local e=entry(name)
 local add=done and(M.doneAt(name)+M.extraSec(name)-e.sec)or(left or 0) -- job 1660: up to the next step
 M.add(name,math.max(add,0.001))
 local l2,n2,done=M.level(name)
 log(string.format('FORM_MASTERY wish %s +1 level -> L%d/%d%s',name,l2,n2,done and' (tamam)'or''))
 return{name=name,title=target.row.title,mastery=string.format('%s USTALIGI A%d/%d%s',titleOf(target),l2,n2,done and' (TAMAM)'or'')}
end

-- Claude 2026-11-19 job 1650 HOVER_INFO (user: 'fareyi o formun uzerine getirince bir sey olmuyor'): the lines of the T wheel hover panel
--  (form_radial) for one card: {title=, body={...}, alert={...}} (ASCII Turkish, goku_lang translates them piece by piece). Pure (no UObject).
--  allowed / needed = the wheel's unlock gate result for the card.
local function shortNum(n)n=tonumber(n)or 0;local a=math.abs(n);local u,dv='',1
 if a>=1e15 then return(string.format('%.3g',n):gsub('e%+0*','e'))end -- job 1652: 1.92e32
 if a>=1e12 then u,dv='T',1e12 elseif a>=1e9 then u,dv='B',1e9 elseif a>=1e6 then u,dv='M',1e6 elseif a>=1e4 then u,dv='K',1e3 end
 local v=n/dv;local s=string.format('%.2f',v):gsub('0+$',''):gsub('%.$','');return s..u end
M.shortNum=shortNum
M.DODGE={UI={10,100,5,12.5},MUI={10,100,5,5}} -- goku_instinct job 1453: 100 % up to 10x enemy power, -STEP points per +5x
function M.hoverInfo(name,allowed,needed)
 local r=M.byName[name];local body,alert={},{}
 local t=M.target(name);local inf=M.info[t];local sh=M.share[name]
 local v=r and tonumber(r.multiplier);local mv=M.values(name);if finite(mv)then v=mv end
 if v then body[#body+1]='GUC: x'..(PF and PF.full(v)or shortNum(v))end
 local mastery=S.on and S.init and inf~=nil
 if S.on and inf and inf.tbl then local l=M.level(t);local lv=inf.tbl[l]
  local b=1;if sh then b=fusionBase(sh.fam)or 1 else b=M.heroBase(inf.fam)end
  if lv then body[#body+1]='Asama carpani: x'..(PF and PF.full(lv[1])or shortNum(lv[1]))end -- job 1652 (user: 'kahraman tabani yaziyor onu kapat'): GUC above = the final multiplier
 end
 if mastery and inf.pos>1 then
  local l,n,done,left=M.level(t)
  body[#body+1]='USTALIK: A'..l..'/'..n..' | Asama sureleri: '..M.stepsText(t) -- job 1660
  if not done then body[#body+1]='Sonraki asama: '..M.clockText(left or 0,t)
  else local x,nx=waitLeft(t);if x then body[#body+1]='USTA - '..titleOf(nx)..' icin '..M.clockText(x,t)else body[#body+1]='USTALIK TAMAM'end end
 end
 if mastery and inf.pos==1 then local x=M.baseLeft(t);local nx=M.nextOf(t);if x and x>0 and nx and not M.unlocked(nx.row.name)then body[#body+1]=M.formLabel(nx.fam,nx.row.name)..' acilmasina: '..M.clockText(x,t)end end -- job 2122
 -- CLAUDE 2558 BUFF_TICK: no separate 'Ustalik hizi +%50: mm:ss' line any more (user: ikinci sayac yerine geri sayim hizlansin)
 if mastery and inf.pos>1 then body[#body+1]=M.lockActive()and('Ustalik hizi: x'..M.LOCK_RATE..' (kilit)')or('Kilitli hedefte ustalik x'..M.LOCK_RATE..' hizli')end
 local d=M.drainOf(name);if d>0 then body[#body+1]='Ki tuketimi: %'..pct(d)..'/sn'else body[#body+1]='Ki tuketimi yok'end
 local key=inf and inf.canon
 if not key then local dn=tostring(name):match('(M?UI)$');if dn and(tostring(name):find('Gogeta',1,true)or tostring(name):find('Vegito',1,true)or name==dn)then key=dn end end
 if key=='UI'or key=='MUI'then local q=M.DODGE[key];body[#body+1]=string.format('Oto kacinma: %gx guce kadar %%%g, her +%gx -%%%g',q[1],q[2],q[3],q[4])
  if key=='MUI'and S.on and not M.rewardOn()then body[#body+1]='MUI ustaligi odulu: tum formlarda %'..math.floor(M.REWARD_CHANCE*100)..' UI kacinma'end
 elseif M.rewardOn()and(M.famOf[name]=='Goku'or(sh and sh.goku~=nil and M.info[sh.goku]and M.info[sh.goku].fam=='Goku'))then body[#body+1]='MUI odulu aktif: tum formlarda %'..math.floor(M.REWARD_CHANCE*100)..' UI kacinma'end
 if allowed==false then alert[#alert+1]='KILITLI'
  if r and r.removedForm then alert[#alert+1]='Oyundan cikarildi'
  elseif r and r.noncanon and not S.nc then alert[#alert+1]=M.ncUnlocked()and'NON CANON FORMS: KAPALI'or'NON CANON FORMS: KILITLI (MUI ustaligi gerekli)'
  elseif S.on and S.init and(M.info[t]and M.info[t].pos>1)and not M.unlocked(t)then -- job 2122: pos 2 (gated SSJ) too
   local si=M.info[t];local prev=M.chains[si.fam][si.pos-1];local pn=prev.row.name;local who=sh and(si.fam..' ')or''
   if si.pos==2 then alert[#alert+1]='Gerekli: '..who..M.formLabel(si.fam,pn)..' formunda '..math.floor(M.baseSec(pn)/60)..' dk (kalan '..M.clockText(M.baseLeft(pn)or 0,pn)..')' -- job 2122
   elseif not M.complete(pn)then local l,n=M.level(pn);alert[#alert+1]='Gerekli: '..who..titleOf(prev)..' ustaligi A'..n..'/'..n..' (simdi A'..l..')' -- CLAUDE 2556 REQ_LEVEL (user 23.11 19:15: SSB icin SSG asama 4 lazim; showed the current level as if it were the requirement)
   else alert[#alert+1]='Gerekli: '..who..titleOf(prev)..' formunda '..M.clockText(M.extraLeft(pn)or 0,pn)..' daha'end
  elseif tonumber(needed)and tonumber(needed)>0 then alert[#alert+1]='Gerekli: '..math.floor(tonumber(needed))..' lvl (orb kapasitesi)'end
 end
 local title=(r and rowTitle(r)or tostring(name)):upper()
 if r and r.noncanon then title=title..' (NON CANON)'end -- job 1652 (user 'non cannonlar icinde carpani gosterilsin'): power / ki lines as above, no mastery lines
 return{title=title,body=body,alert=alert}
end

-- Claude 2026-11-19 job 1592 MASTERY_TABLE (user 19.11: AYARLAR descriptions per hero, from the live data): at init (after build, before
--  NON CANON hides rows) Mods/GokuMod/mastery_table.txt is written for the GokuKameMenu settings panel (another Lua state):
--  H|hero|base|dyn gate   F|hero|LABEL|mult:ki,mult:ki,...   (table multiplier x1, ki = fraction of max ki per s after DRAIN_SCALE)
--  S|fusion|source hero    N|hero|TITLE,TITLE,...   (job 1650: F lines end with |<seconds per level>; X|<mastered extra seconds>)   (non-canon forms the NON CANON FORMS switch opens; removed / disabled rows left out)
M.TABLE_OUT='Mods/GokuMod/mastery_table.txt'
M.HERO_ORDER={'Goku','Vegeta','Gohan','Trunks','Black','Gogeta','Vegito','Kale','Caulifla','Kefla','Broly'}
local LABEL={SSG='GOD',SSB='BLUE',SSBE='SSB EVOLVED',UltraEgo2='ULTRA EGO',UltraEgo='ULTRA EGO',AFSSJ3='SSJ3',God='GOD',Blue='BLUE'}
function M.formLabel(fam,name)
 local s=tostring(name)
 for _,p in ipairs({'Vegeta'..tostring(fam),'Black','Vegeta'})do if s:sub(1,#p)==p and #s>#p then s=s:sub(#p+1);break end end
 return(LABEL[s]or s):upper()
end
local function ascii(s)return(tostring(s or''):gsub('[^%w %-%+%.%(%)/]',''))end
function M.ncSig()local t={};for _,r in ipairs(M.noncanon)do t[#t+1]=tostring(r.multiplier)..(r.removedForm and'r'or'')end;return table.concat(t,',')end -- job 1652
function M.writeTable()
 local out={'v1'}
 for _,fam in ipairs(M.HERO_ORDER)do local ch=M.chains[fam]
  if ch then
   out[#out+1]='H|'..fam..'|'..string.format('%g',tonumber(M.base[fam])or 1)..'|'..(M.DYN_BASE[fam]or'')
   for _,x in ipairs(ch)do if x.pos>1 then
    local lv={}
    if x.tbl then for _,v in ipairs(x.tbl)do lv[#lv+1]=string.format('%g:%g',v[1],v[2]*M.DRAIN_SCALE)end
    else local b=tonumber(x.base)or 1;if b<=0 then b=1 end;lv[1]=string.format('%g:0',(tonumber(x.orig)or 0)/b)end
    local st={};for _,v in ipairs(M.stepsOf(x.row.name))do st[#st+1]=string.format('%g',v)end
    out[#out+1]='F|'..fam..'|'..M.formLabel(fam,x.row.name)..'|'..table.concat(lv,',')..'|'..table.concat(st,'/') -- job 1650: 5th field = seconds per level; job 1660: seconds of each step a/b/c
   end end
  end
 end
 local src={};for _,s in pairs(M.share)do src[s.fam]=M.famOf[s.goku]or'Goku'end
 for _,f in ipairs(M.HERO_ORDER)do if src[f]then out[#out+1]='S|'..f..'|'..src[f]end end
 out[#out+1]='X|'..math.floor(M.EXTRA_SEC+.5)..'|'..string.format('%g',M.LOCK_RATE) -- job 1650: mastered extra seconds | lock-on rate
 -- job 1652 NC_POWER: rows hidden by NON CANON KAPALI (ncHid) still count; M|hero|TITLE:multiplier,... = the live effective multiplier of every
 --  non-canon form (row multiplier = hero base, Gohan Blue gate, Kefla rule, fusion base already applied in place), for the AYARLAR list
 local nc,ncm={},{};for _,r in ipairs(M.noncanon)do if not r.removedForm and(not r.disabled or r.ncHid)then local f=M.famOf[r.name]or'?';nc[f]=nc[f]or{};ncm[f]=ncm[f]or{};local t=ascii(r.title or r.name):upper()
  if t~=''then nc[f][#nc[f]+1]=t;ncm[f][#ncm[f]+1]=t..':'..string.format('%.4g',tonumber(r.multiplier)or 0)end end end
 for _,f in ipairs(M.HERO_ORDER)do if nc[f]and #nc[f]>0 then out[#out+1]='N|'..f..'|'..table.concat(nc[f],',')end end
 for _,f in ipairs(M.HERO_ORDER)do if ncm[f]and #ncm[f]>0 then out[#out+1]='M|'..f..'|'..table.concat(ncm[f],',')end end
 local body=table.concat(out,'\n')..'\n';S.tabSig=M.ncSig()
 local f=io.open(M.TABLE_OUT,'w');if not f then return false end;f:write(body);f:close()
 log('FORM_MASTERY table -> '..M.TABLE_OUT..' ('..#out..' lines)')
 return true
end
function M.init(o)
 log=o.log or log;V=o.vegeta
 local base={Goku=1};local okB,B=pcall(require,'goku_hero_base_power');if okB and type(B)=='table'and type(B.base)=='table'then for k,v in pairs(B.base)do base[k]=v end end
 local okD,data=pcall(require,'goku_canon_forms');if not okD then log('FORM_MASTERY goku_canon_forms: '..tostring(data));data={}end
 M.build(o.forms,o.familyOf,base,data)
 pcall(M.writeTable) -- job 1592: for the AYARLAR descriptions (rows not yet hidden by NON CANON)
 M.load()
 do local okM,nM=pcall(M.migrate);log('FORM_MASTERY LEVEL_TIME (job 1660): GOD dahil '..M.minsList(M.STEPS.pre)..' dk, GOD sonrasi '..M.minsList(M.STEPS.post)..' dk, kilit x'..M.LOCK_RATE..', usta +'..math.floor(M.EXTRA_SEC/60)..' dk; '..(okM and(tostring(nM)..' form acildi')or('migrate: '..tostring(nM))))end
 local U=o.unlocks
 if U then
  local orig=U.allowed;M.orig=orig;M.U=U
  U.allowed=function(name,...)return M.allowed(orig,name,...)end
  U.lockText=M.lockText;U.cardNote=M.cardNote;U.kiBlock=M.kiBlock
 end
 _G.GokuFormHidden=M.hidden
 -- job 2181 SAVE_SLOT: before = flush the old slot's times, after = the new slot's file (missing = fresh: Base only, SSJ behind the Base gate)
 pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='before'then if S.dirty then M.save()end;return end;S.forms={};S.init=false;S.lastMode=nil;S.migrate=nil;S.heroInit={};S.ncU=nil;S.reward=nil;S.dynOpen=nil;S.dirty=false;M.load();pcall(M.migrate);pcall(M.ncSync);pcall(M.rewardSync);M.applyMultipliers();log('FORM_MASTERY yeni kayit: '..tostring(S.init and'dosya var'or'dosya yok (taze)')) end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
 _G.GokuFormModesPoll=function()M.poll(false,true)end -- job 1544: form wheels read the FORM USTALIGI / NON CANON files at once when they open
 S.on=M.readMode();S.modeAt=clock()
 pcall(M.ncSync);M.setNonCanon(M.readNonCanonGated(),true) -- job 1657 NC_GATE
 M.applyMultipliers()
 local n,ns=0,0;for _ in pairs(M.info)do n=n+1 end;for _ in pairs(M.share)do ns=ns+1 end
 log(string.format('FORM_MASTERY hazir: %s, %d form (Goku %d / Vegeta %d / Gohan %d), fuzyon %d, non canon %d (%s), dosya %s',S.on and'ACIK'or'KAPALI',n,
  #(M.chains.Goku or{}),#(M.chains.Vegeta or{}),#(M.chains.Gohan or{}),ns,#M.noncanon,S.nc and'ACIK'or'KAPALI',S.init and'var'or'yok (ilk acilista eski kilitler korunur)'))
 return M
end
return M
