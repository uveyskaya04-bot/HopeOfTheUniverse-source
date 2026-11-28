-- Claude 2026-10-22 (user 17:44 / 22:04): DBSZ facial expressions for Goku.
-- Source: Sparking ZERO /SS/MasterDataAsset/Facial/FacialExpressionData (94 records: Control -> Eye morph + Mouth morph,
-- plus MouthOpen / MouthClose for the talking flap). DBSZ montages carry no facial notifies (their game code picks the
-- expression), so the expression is chosen here from the same events goku_voice already detects (attack, heavy, hurt,
-- power-up, transform ...), with the DBSZ eye/mouth morph pairs, a lip flap while a voice clip plays and random blinks.
-- The morphs are the original DBSZ face morph targets kept on the imported Goku meshes (SSJ, SSJ2, SSB 48-52, SSJ4 22,
-- SSG 20; meshes without morphs simply ignore SetMorphTarget). Only the visible Goku component (active.component) is
-- driven; weights are blended (M.BLEND per second) and only changed values are sent.
local M={enabled=true,FLIGHT=true,MOUTH=1,SHOUT=.45,SETTLE=.35,BLEND=14,TICK=20,IDLE_WEIGHT=.55,BLINK_MIN=2.2,BLINK_MAX=5.5,BLINK_LEN=.13,FLAP=.09}
M.RESEND=.25;M.FREEZE=2 -- CLAUDE 1527 FACE_SMOOTH (user 16.11 'yuz animasyonu takiliyor ara sira'); TICK 33 -> 20 ms
-- Claude 2026-11-19 job 1643 FACE_SEAMLESS (user 19.11 'formlar arasi gecis olsun vs takiliyor'): the neutral window on a form change /
--  flight takeoff / landing is gone. History: v3 (22.10, crashes 22:42 / 22:47 right after the flight mesh came up) added M.SETTLE
--  0.35 s + the flight pause; v5 (same night, crashes 22:42-23:06 all inside UE4SS's Lua VM) found the real cause - the LoopAsync
--  thread ran this Lua state - and moved the face to a game-thread timer. SETTLE stayed as a guard. Now:
--  * no component handle is kept between ticks: sync() stores the visible component's PATH, every tick looks it up again
--    (StaticFindObject on the game thread) - a destroyed walk / flight component is never touched, the tick just waits;
--  * a new mesh / component is driven on the FIRST tick it is valid (M.SETTLE 0; aura_flow-style escape: set M.SETTLE again);
--  * the blended weights are carried over (form change, new pawn, mesh swap, transform end): only the 'sent' cache is dropped,
--    so the new mesh gets the current expression at once - no neutral frame, no blend-in from zero;
--  * a mesh without face morphs (log 13:51:54: 'Infusor2', morphs=0, ~1 s) is not adopted: the face keeps its state instead of
--    resetting twice; render-target sinks are kept by path too.
M.SETTLE=0
-- CLAUDE 1690 FACE_FRAME (user 20.11 'hala ara sira yuzler takiliyor, bu sorunu kokunden coz'; UE4SS.log 20.11 00:08-00:16):
--  * cadence: the 20 ms timer only fires on whole frames -> ~38 face updates/s (FACE_CADENCE ticks=1128-1164 / 30 s) while the body
--    animates every frame; blend, blink and lip flap moved in uneven 1-2 frame steps. The timer now asks for every frame (M.TICK 8 ms) and
--    a real-time guard (M.MIN_DT) keeps it at one face update per frame at most;
--  * cost per update: the pawn checks (lock-on enemy, dialogue, charge flag = 3-5 StaticFindObject + property reads per tick) are read every
--    M.CTX s and at once after an event / sync, not every tick; GetOwner only when M.FLIGHT is off; full re-send every M.RESEND .5 s (the
--    per-tick read-back of job 1589 still catches an engine reset in the same frame);
--  * hitch: after ANY gap > M.SNAP_GAP (game thread stalled by a load / menu build, or nothing drivable for a while) the face goes straight
--    to the CURRENT intended expression and every weight is sent again in that same tick. The old '> M.FREEZE (2 s) -> st.cur={}' reset put
--    a neutral face up after every 2+ s load and blended back from zero (the visible jump); it is gone;
--  * FACE_GAP now names the gap: 'late' (the Lua timer itself did not run = game thread busy; the slowest Lua callback of this state in
--    that window is added, see [GokuTravel] SLOW_LOOP) or 'held' (timer ran, nothing drivable: menu / morphless mesh / no component -
--    the 00:10:03 'FACE_GAP 1203 ms' was this case, Infusor2 without morphs, not a hitch).
M.TICK=8;M.MIN_DT=.006;M.CTX=.1;M.SNAP_GAP=.15;M.RESEND=.5
-- DBSZ FacialExpressionData records used here: Control = {eye, mouth, mouthOpen}
local X={
 Normal1={nil,nil,'LMT_00_Normal1'},
 Anger1Normal1={'MT_E_Anger1',nil,'LMT_00_Normal1'},
 Anger1Clench1={'MT_E_Anger1','LMT_01_Clench1','LMT_01_Shout1'},
 Anger1Shout1={'MT_E_Anger1','LMT_01_Shout1','LMT_01_Shout1'},
 Anger1Smile1Flip={'MT_E_Anger1','LMT_03_Smile1','LMT_03_Smile2'},
 Anger1Smile1={'MT_E_Anger1','LMT_02_Smile1','LMT_02_Smile2'},
 Anger2Clench3={'MT_E_Anger2','LMT_06_Clench3','LMT_06_Shout3'},
 Anger2Shout3={'MT_E_Anger2','LMT_06_Shout3','LMT_06_Shout3'},
 Anger2Smile1={'MT_E_Anger2','LMT_02_Smile1','LMT_02_Smile2'},
 Anger3Clench3={'MT_E_Anger3','LMT_06_Clench3','LMT_06_Shout3'},
 Anger3Shout3={'MT_E_Anger3','LMT_06_Shout3','LMT_06_Shout3'},
 CloseLeft1Clench3={'MT_E_CloseLeftEye1','LMT_06_Clench3','LMT_06_Shout3'},
 Close1Shout3={'MT_E_CloseBothEyes1','LMT_06_Shout3','LMT_06_Shout3'},
 Close1Clench3={'MT_E_CloseBothEyes1','LMT_06_Clench3','LMT_06_Shout3'},
 Close2Normal1={'MT_E_CloseBothEyes2','LMT_00_Normal1','LMT_00_Normal1'},
 Displeasure1Clench1={'MT_E_Displeasure1','LMT_01_Clench1','LMT_01_Shout1'},
 Surprise1Clench1={'MT_E_Surprise1','LMT_01_Clench1','LMT_01_Shout1'},
 Smile1Smile1={'MT_E_Smile1','LMT_02_Smile1','LMT_02_Smile2'},
 Smile1Clench2Flip={'MT_E_Smile1','LMT_05_Clench2','LMT_05_Smile3'},
 -- FACE_PREFS2 (user 01.11 10:09): idle faces for the Page Down list
 Smile1Big={'MT_E_Smile1','LMT_03_Smile2','LMT_03_Smile2'},Calm1Smile={'MT_E_Calm1','LMT_02_Smile1','LMT_02_Smile2'},
 Surprise1Normal={'MT_E_Surprise1','LMT_00_Normal1','LMT_01_Shout1'},Displeasure2={'MT_E_Displeasure1','LMT_07_Displeasure2','LMT_07_Displeasure2'},
 Sad1Normal={'MT_E_Sad1','LMT_07_Displeasure1','LMT_07_Displeasure1'},WinkSmile={'MT_E_CloseRightEye1','LMT_05_Smile3','LMT_05_Smile3'},
}
M.EXPRESSIONS=X
-- event -> {expression, hold seconds, weight}
M.EVENTS={
 attack={'Anger1Clench1',.55,1},heavy={'Anger2Clench3',.8,1},ki={'Anger1Clench1',.55,1},
 hurt={'CloseLeft1Clench3',.6,1},hurtHeavy={'Close1Shout3',1.0,1},block={'Displeasure1Clench1',.6,1},
 dodge={'Surprise1Clench1',.5,1},down={'Close2Normal1',4,1},low={'Displeasure1Clench1',3,.8},
 transform={'Anger3Shout3',3.2,1},laugh={'Smile1Smile1',2,1},beamCharge={'Anger2Clench3',2.2,1},beamFire={'Anger3Shout3',2.2,1},
}
M.POWER='Anger3Shout3'
-- CLAUDE 1730 FACE_CLENCH + FACE_UNSTICK (user 20.11 'sarj alirken RAAAGGH sesi haric yuz disini siksin; NEDEN HALA FORM GECISLERINDE VEYA SARJ
--  ALDIKTAN SONRA YUZ ANIMASYONLARI TAKILIYOR'; UE4SS.log 20.11 11:48-11:55):
--  * the log shows no hitch and no foreign writer (FACE_RESET 0, FACE_AUDIT back = sent, FACE_CADENCE ~73 updates/s). The face was frozen by
--    its OWN intent: after every form change FACE_AUDIT read 'top=MT_E_Anger3 1.00 ev=transform' at +1.5 / +4.5 / +7.5 s (11:52:42-48,
--    11:52:55-53:01, 11:53:51-57) - the transform event held the scream pose (eye Anger3 + mouth Shout3, its lip flap is Shout3 <-> Shout3 =
--    no motion) for the whole voice clip (up to 15 s) and blocked every other face (hurt, attack, block ...). While charging, M.POWER
--    (the same scream pose) was held for the WHOLE charge (47.6 s at 11:52:58-11:53:46) although the power scream clip lasts ~2-3 s;
--  * now: charging = teeth clenched (M.CHARGE, DBSZ Anger3 + LMT_06_Clench3, fallback LMT_01_Clench1 / any *Clench* mouth) except while a
--    scream clip plays (voice 'power' / 'transform': st.shoutUntil = the clip, at most M.SHOUT_MAX s); the transform face lasts the clip,
--    at most M.EVENT_MAX.transform s, and an urgent face (hurt / block / down) cuts it like the voice already does; a power scream ends the
--    transform face (goku_voice stopped that clip); charge end / form change / transform end drop the scream and re-send every weight;
--  * proof lines: FACE_STATE (every change of what drives the face, with how long the previous state lasted), FACE_CHARGE start|end
--    (+ the clench mouth this mesh has), FACE_HOLD (an event face held > M.HOLD_WARN s = must not happen any more).
M.CHARGE='Anger3Clench3';M.SHOUT_MAX=4;M.EVENT_MAX={transform=4};M.URGENT={hurt=true,hurtHeavy=true,down=true,block=true};M.HOLD_WARN=5
-- CLAUDE 1760 FACE_TRUECHARGE (user 20.11 'su yuz animasyonu takilmasindan biktim artik'; UE4SS.log 20.11 19:11-19:13 + screenshot ~19:12:20:
--  SSJ Goku standing, aura on, teeth clenched): the 1730 clench read PowerUp? of the walking character (goku_voice owner = the flight
--  pawn's PlayerReference). While flying that flag stays TRUE after the charge: KI_CHARGE_REGEN (GokuMod, PowerUp? of the POSSESSED pawn)
--  measured 4.0 s (19:11:05-19:11:09) and 1.7 s (-19:11:56) of real charging, but the face sat in charge-clench 19:11:05-19:13:26
--  ('was charge-clench 40.5 s / 41.4 s'; SOURCE_AURA phase=charge for the same 2 min, it reads the same character flag). Every combat
--  line face (attack / combatStart / combatEnd) beat the stale clench for a moment and the clench came back = the flip-flop.
--  * charging = the active pawn's PowerUp? (flight pawn = what the player holds, as KI_CHARGE_REGEN reads it) AND its PlayerReference's
--    PowerUp? (a boost sets only the pawn flag - aura FLY_CHARGE). Without a pawn flag (walking pawn) the character's flag as before;
--  * hard caps: one charge face max M.CHARGE_MAX s (then normal until the flag drops), beam face max M.BEAM_MAX s, beam chant max
--    M.BEAM_CHANT_MAX s, every event face max M.EVENT_HARD s, a scene script max M.SCRIPT_MAX s;
--  * priority: while a ki / beam charge drives the face only M.OVER_CHARGE faces (hurt / block / down / transform) cut in; attack / taunt /
--    combat line faces wait on their own timer (no clench <-> combat line flip-flop). FACE_CHARGE start names the signal (pawn+ref / owner).
M.CHARGE_MAX=20;M.BEAM_MAX=10;M.BEAM_CHANT_MAX=4;M.EVENT_HARD=5;M.SCRIPT_MAX=30;M.HOLD_WARN=6
M.OVER_CHARGE={transform=true,hurt=true,hurtHeavy=true,down=true,block=true}
-- CLAUDE 2701 KAME_MOUTH (user 24.11 11:33 'Kamehameha diyince agizlari animasyona girsin, konusma bitince sarjda dislerini siksin'): the beam
--  phase + shout clip come straight from GokuKameMenu (player_beam.txt ' voice=<clip> dur=<s>', read by goku_beam_mouth every .1 s): while the
--  charge line plays the mouth flaps over the clip length (TALK_MOUTH x TALK_OPEN x syllable rhythm), then teeth clenched until fire, the fire
--  shout opens wide (FIRE_OPEN), the rest of the beam = strained clench, 'none' (end / cancel) = the normal face. Wins over the ki-charge flag.
M.KAME={on=true,TALK_MOUTH='LMT_01_Shout1',TALK_OPEN=.85,FIRE_OPEN=.9,BLEND=30}
local okBM,BeamMouth=pcall(require,'goku_beam_mouth');if not okBM or type(BeamMouth)~='table'then BeamMouth=nil end
M.beamMouth=BeamMouth
local Preferences=require('goku_face_preferences')
local all={}
for _,e in pairs(X)do for i=1,3 do if e[i]then all[e[i]]=true end end end
all.MT_E_CloseBothEyes1=true
for _,k in ipairs({'MT_E_CloseRightEye1','MT_E_CloseRightEye2','MT_E_CloseBothEyes2','MT_E_Calm1','MT_E_Surprise3','MT_E_Anger2','LMT_01_Clench1','LMT_01_Shout1','LMT_02_Smile1','LMT_02_Smile2'})do all[k]=true end -- v7 fallback targets
local names={};for k in pairs(all)do names[#names+1]=k end;table.sort(names)
local fnames={}
local log=function()end
local function valid(o)if not o then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end -- job 1643: pcall
local function pathOf(full)if type(full)~='string'then return nil end;return full:match('^%S+%s+(.+)$')or full end
local function refind(path) -- job 1643: a fresh handle by path (game thread), never an old one
 if type(path)~='string'or path==''then return nil end
 local ok,o=pcall(StaticFindObject,path);if ok and o~=nil and valid(o)then return o end
end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local sinks={}
local st={cur={},sent={},nextBlink=0,blinkUntil=0}
-- v7 (user 23:22, Goku Black faces now carry their DBSZ morphs, 22-29 per face): a morph the current face does not have
-- is replaced by the closest one it has (e.g. the Black face has no left-eye close / flip smiles).
local FALLBACK={
 MT_E_CloseLeftEye1={'MT_E_CloseRightEye1','MT_E_CloseBothEyes1'},MT_E_CloseLeftEye2={'MT_E_CloseRightEye2','MT_E_CloseBothEyes2'},
 MT_E_Displeasure1={'MT_E_Anger1'},MT_E_Anger3={'MT_E_Anger2'},MT_E_Smile1={'MT_E_Calm1'},MT_E_Surprise1={'MT_E_Surprise3'},
 LMT_03_Smile1={'LMT_02_Smile1'},LMT_03_Smile2={'LMT_02_Smile2'},LMT_04_Clench2={'LMT_01_Clench1'},LMT_04_Smile3={'LMT_02_Smile2'},
 LMT_05_Clench2={'LMT_01_Clench1'},LMT_05_Smile3={'LMT_02_Smile2'},LMT_07_Displeasure1={'LMT_01_Clench1'},LMT_07_Displeasure2={'LMT_01_Shout1'},
 LMT_06_Clench3={'LMT_01_Clench1'},LMT_06_Shout3={'LMT_01_Shout1'},
}
local function pick(n)
 if not n or not st.avail or st.avail[n] then return n end
 for _,f in ipairs(FALLBACK[n] or {})do if st.avail[f] then return f end end
 -- Claude 2026-10-29 (user 11:06 'fullpower ssj broly kukrediginde agiz calismiyor'): faces without the DBSZ shout /
 -- clench names still open their mouth with the closest LMT_ target they do have.
 if n:find('^LMT_')then
  local want=n:find('Shout',1,true)and'Shout'or n:find('Clench',1,true)and'Clench'or n:find('Smile',1,true)and'Smile'or nil
  local best
  for name in pairs(st.avail)do if name:find('^LMT_')and want and name:find(want,1,true)and(not best or name>best)then best=name end end
  if not best and want=='Shout'then for name in pairs(st.avail)do if name:find('^LMT_')and(name:find('Open',1,true)or name:find('Mouth',1,true))then best=name;break end end end
  return best
 end
 return nil
end
-- v8 (user 23:42): UI / MUI families always wear the most serious DBSZ faces - no shouting, no smiles, no lip flap:
-- shouts become their clenched-teeth version, smiles / surprise become the angry stare, idle is the angry stare.
M.SERIOUS_FORMS={UI=true,MUI=true,MUI2=true,MUI3=true,BlackUI=true,BlackMUI=true,BlackMUI2=true,BlackMUI3=true}
M.SERIOUS={Anger1Shout1='Anger1Clench1',Anger2Shout3='Anger2Clench3',Anger3Shout3='Anger3Clench3',Close1Shout3='Close1Clench3',
 Smile1Smile1='Anger1Normal1',Smile1Clench2Flip='Anger1Clench1',Anger1Smile1='Anger1Normal1',Anger1Smile1Flip='Anger1Normal1',Anger2Smile1='Anger2Clench3',
 Surprise1Clench1='Anger1Clench1',Normal1='Anger1Normal1',Close2Normal1='Close1Clench3'}
M.SERIOUS_HERO={'UI$','MUI%d*$'} -- CLAUDE 1733: BrolyUI, VegetaKaleUI / MUI2, VegetaCauliflaMUI3, VegetaGogetaUI ... like Goku's UI family
local function serious()if not st.form then return false end;if M.SERIOUS_FORMS[st.form]then return true end
 if type(st.form)=='string'and(st.form:find('^Vegeta')or st.form:find('^Broly'))then for _,p in ipairs(M.SERIOUS_HERO)do if st.form:find(p)then return true end end end;return false end
local function ownerObj()return refind(st.ownerPath)end -- job 1643: the pawn / flight actor by path, looked up on use
local function flightObj()return refind(st.flightPath)end
local function dialogue()if next(sinks)~=nil then return true end;local o=ownerObj();return o~=nil and prop(o,'StartDialogue')==true end
function M.attachRenderTarget(c)local key=c:GetFullName();sinks[key]=pathOf(key);return key end -- job 1643: path, not the handle
function M.detachRenderTarget(key)if key then sinks[key]=nil end end
local function lockedEnemy()
 local o=ownerObj() -- job 1643
 if not o or prop(o,'TargetLocked')~=true then return false end
 local e=prop(o,'LockedOnEnemy');if not valid(e)then e=prop(o,'LockONActor')end
 if not valid(e)then return false end
 local h=tonumber(prop(e,'HealthAI'))or tonumber(prop(e,'Health'))
 return h==nil or h>0
end
local function combat(t)
 if lockedEnemy()then return true end
 if dialogue()then return false end
 return t<(st.combatUntil or 0)
end
-- CLAUDE 1690 FACE_FRAME: pawn context for the per-frame tick, read every M.CTX s (ctx.at=-1 = read on the next tick)
local ctx={at=-1}
-- CLAUDE 1732 FACE_BEAM (UE4SS.log 20.11 12:23-12:34: 20+ Kamehameha charges 'Goku_Kame_ChargeHold', no ki charge at all -> no FACE_CHARGE;
--  the 1730 clench only listened to PowerUp? = the ki charge). GokuKameMenu runs in its own Lua state and plays the charge clip as a dynamic
--  montage on the player mesh (kamehameha_engine PlaySlotAnimationAsDynamicMontage), so the face reads it from the engine: the anim inside
--  the active montage of the face component, every M.CTX s. Its 'Kamehame...' chant is a voice clip attached to the same mesh
--  (kamehameha_audio SpawnSoundAttached owner.mesh): while such a voice clip plays the mouth chants, otherwise the teeth are clenched.
--  If the attached sounds cannot be read, the first M.BEAM_CHANT s of the charge count as the chant.
M.BEAM_CLIPS={'ChargeHold','_1IN1','_2CG1','_0DEM'};M.BEAM_CHANT=2.2;M.BEAM_FACE='Anger2Clench3'
-- CLAUDE 1733 FACE_HEROES (user 20.11 'bu sese gore yaptigimiz yuz animasyonlarini diger herolarda da yap'): one face owner for every hero
--  (all heroes are forms on the same player mesh: Goku, Black, Broly, Vegeta, Gohan, Trunks, Mini Vegeta, Kale, Caulifla, Kefla, Gogeta,
--  Vegito). The ki charge / transform scream (1730) already read hero-neutral signals (PowerUp?, goku_voice 'power' / 'transform' of
--  the hero's own voice set). The beam charge (1732) is now hero-aware: the clip's source prefix names the beam (GokuKameMenu
--  special_beams / kamehameha_timeline), the beam picks its face (Broly's Mouth Beam keeps the jaw OPEN - the beam gathers in his mouth,
--  SZ_MouthBreathIn), the hero picks its flavour (Broly = Anger3), the voice banks of the hero are matched first (GV_ / BSC_ / BS_ /
--  BST_ / BSH_ / FS_ ...), a mesh without any clench mouth gets the DBSZ grimace (LMT_07_Displeasure1) instead of a closed mouth, and
--  the UI / MUI forms of every hero stay serious. Rush ultimates ('..._T_UDM_d00x_bw1_0DEM' melee startups) are no beam any more.
M.HERO_OF={{'^VegetaGogeta','Gogeta'},{'^VegetaVegito','Vegito'},{'^VegetaGohan','Gohan'},{'^VegetaTrunks','Trunks'},{'^VegetaMini','MiniVegeta'},
 {'^VegetaKefla','Kefla'},{'^VegetaKale','Kale'},{'^VegetaCaulifla','Caulifla'},{'^Vegeta','Vegeta'},{'^Broly','Broly'},{'^Black','Black'}}
function M.hero(form)form=type(form)=='string'and form or'';for _,r in ipairs(M.HERO_OF)do if form:find(r[1])then return r[2]end end;return'Goku'end
M.BEAM_KINDS={{'Goku_Kame_','Kamehameha'},{'A_0000_40_S_BST_','Kamehameha'},{'A_0020_31_S_BST_','FinalFlash'},{'A_0020_63_S_BST_','FinalFlash'},
 {'A_0020_60_S_BST_','GalickGun'},{'A_0554_S_BST_','GiganticCannon'},{'A_0555_S_BST_','MouthBeam'},{'A_0032_31_S_BST_','SpecialBeamCannon'},
 {'A_0100_00_T_UDM_a001','FinalKamehameha'},{'A_0100_02_T_UDM_a001','FinalKamehameha'},{'A_0110_00_T_UDM_a001','BigBang'},{'A_0110_S_BST_','Kamehameha'}}
X.Anger3Roar={'MT_E_Anger3','LMT_01_Shout1','LMT_06_Shout3'} -- Mouth Beam chant: the open jaw flaps wide <-> half, never closes
M.BEAM_FACES={MouthBeam={chant='Anger3Roar',hold='Anger3Shout3',open=true},SpecialBeamCannon={chant='Anger2Clench3',hold='Anger2Clench3'}}
M.HERO_BEAM={Broly={chant='Anger3Clench3',hold='Anger3Clench3'}};M.BEAM_DEFAULT={chant=M.BEAM_FACE,hold=M.CHARGE}
M.VOICE_BANKS={'GV_','BSC_','BS_','BST_','BSH_','FS_','XL_','TN_','RV_'}
M.HERO_VOICES={Goku={'GV_','BS_'},Black={'GV_','BS_'},Broly={'GV_','BSC_','BS_'},Vegeta={'BST_','BS_','GV_'},Gohan={'GV_','BSH_'},Trunks={'GV_'},
 MiniVegeta={'GV_'},Kale={'GV_'},Caulifla={'GV_'},Kefla={'GV_'},Gogeta={'FS_','GV_'},Vegito={'FS_','GV_'}}
M.CLENCH_ALT={'LMT_07_Displeasure1'}
local function clenchName()local m=pick('LMT_06_Clench3');if m then return m end;for _,n in ipairs(M.CLENCH_ALT)do if st.avail and st.avail[n]then return n end end;return nil end
local function beamFace()local f=ctx.beamKind and M.BEAM_FACES[ctx.beamKind];if f then return f end;return M.HERO_BEAM[M.hero(st.form)]or M.BEAM_DEFAULT end
local function beamKind(clip) -- kind of a beam CHARGE clip, nil = not a beam charge (fire / loop / end / melee / rush ultimate)
 local phase=false;for _,p in ipairs(M.BEAM_CLIPS)do if clip:find(p,1,true)then phase=true;break end end;if not phase then return nil end
 for _,r in ipairs(M.BEAM_KINDS)do if clip:find(r[1],1,true)==1 then return r[2]end end
 if clip:find('_BST_',1,true)or clip:find('Kame',1,true)then return'beam'end -- another hero's DBSZ beam super (BST) / any Kamehameha clip
 return nil
end
M.beamKind=beamKind
-- CLAUDE 1950 FACE_BEAM_CACHE (UE4SS.log 21.11 PERF goku_face 1018-1332 ms/min): the beam check (every M.CTX s) read the active montage's
--  SlotAnimTracks -> AnimSegments -> AnimReference chain every time, and GetFullName on every component attached to the face mesh (~46)
--  while a beam charged. The clip name is now read only when the active montage changes (same object address + same FName = same montage,
--  its clip never changes), and whether an attached component is an AudioComponent is remembered per component address (cleared at every
--  beam start / end). Same answers, same faces; fewer engine calls.
local clipMemo={addr=nil,fname=nil,name=nil};local audioKind,audioKindN={},0
local function forgetAudioKinds()audioKind={};audioKindN=0 end
local function montageClip(c) -- the AnimSequence inside the active montage (dynamic montages carry no useful name of their own)
 local ai=c:GetAnimInstance();if not valid(ai)then return nil end
 local m=ai:GetCurrentActiveMontage();if not valid(m)then return nil end
 local addr,fname;pcall(function()addr=m:GetAddress()end);pcall(function()fname=m:GetFName():ToString()end) -- CLAUDE 1950
 if addr~=nil and fname~=nil and clipMemo.addr==addr and clipMemo.fname==fname then return clipMemo.name end
 local name
 pcall(function()local tr=m:GetPropertyValue('SlotAnimTracks');local tk=tr[1];if tk and tk.get then tk=tk:get()end
  local s=tk.AnimTrack.AnimSegments[1];if s and s.get then s=s:get()end
  local r=s.AnimReference;if valid(r)then name=r:GetFName():ToString()end end)
 if not name then pcall(function()name=m:GetFName():ToString()end)end
 if addr~=nil and fname~=nil then clipMemo.addr,clipMemo.fname,clipMemo.name=addr,fname,name end -- CLAUDE 1950
 return name
end
local function beamClip(c)local clip=montageClip(c);if not clip then return nil end;local k=beamKind(clip);if k then return clip,k end;return nil end -- CLAUDE 1733: hero-aware
local function voiceBank(n,list)for i,p in ipairs(list)do if n:sub(1,#p)==p then return p,i end end end
local function voiceOn(c) -- name of a voice clip playing on an AudioComponent attached to c; readable=false when the list can't be read
 local found,readable,bank=false,false,nil;local alt,altBank,rank -- CLAUDE 1733: the hero's own voice banks first, in their order
 local own=M.HERO_VOICES[M.hero(st.form)]or M.VOICE_BANKS
 pcall(function()local ch=c:GetPropertyValue('AttachChildren')
  ch:ForEach(function(_,e)if rank==1 then return end;local o=e:get();if not valid(o)then return end
   local ad;pcall(function()ad=o:GetAddress()end) -- CLAUDE 1950: class answer remembered per component address
   local isAudio=nil;if ad~=nil then isAudio=audioKind[ad]end
   if isAudio==nil then isAudio=o:GetFullName():find('^AudioComponent')~=nil;if ad~=nil then if audioKindN>=512 then forgetAudioKinds()end;audioKind[ad]=isAudio;audioKindN=audioKindN+1 end end
   if not isAudio then return end
   -- 1950 | if not o:GetFullName():find('^AudioComponent')then return end
   local snd=o:GetPropertyValue('Sound');if not valid(snd)then return end
   local n=snd:GetFName():ToString()
   local b,i=voiceBank(n,own);local g=b or voiceBank(n,M.VOICE_BANKS)or((n:find('_US_',1,true)or n:find('_JP_',1,true))and'lang')
   if g and o:IsPlaying()then if b then if not rank or i<rank then found=n;bank=b;rank=i end elseif not alt then alt=n;altBank=g end end end)
  readable=true end)
 if not found and alt then found=alt;bank=altBank end
 return found,readable,bank
end
local function refreshCtx(t,c)
 if t<ctx.at then return end;ctx.at=t+M.CTX
 if c then local ok,clip,kind=pcall(beamClip,c);clip=ok and clip or nil;kind=clip and kind or nil -- CLAUDE 1732 FACE_BEAM (1733: + kind / hero)
  if (clip and not ctx.beam)or(ctx.beam and not clip)then forgetAudioKinds()end -- CLAUDE 1950: fresh component answers per beam
  if clip and not ctx.beam then st.beamAt=t;st.beamShoutLogged=nil;ctx.beamKind=kind;local f=beamFace()
   log('FACE_BEAM start clip='..clip..' kind='..tostring(kind)..' hero='..M.hero(st.form)..' form='..tostring(st.form)..' chant='..tostring(f.chant)..' hold='..tostring(f.hold)..' clench='..tostring(clenchName()))
  elseif ctx.beam and not clip then log(string.format('FACE_BEAM end (%.1f s) form=%s',t-(st.beamAt or t),tostring(st.form)));st.sent={} end
  ctx.beam=clip;ctx.voice=false;ctx.voiceBank=nil;if clip then ctx.beamKind=kind or ctx.beamKind else ctx.beamKind=nil end
  if clip then local okV,v,r,bk=pcall(voiceOn,c);if okV and r then ctx.voiceBank=bk end
   if okV and r then ctx.voice=v else ctx.voice=t<(st.beamAt or 0)+M.BEAM_CHANT and'(first '..M.BEAM_CHANT..' s)'or false end
   if ctx.voice and not st.beamShoutLogged then st.beamShoutLogged=true;log('FACE_BEAM chant '..tostring(ctx.voice)..' bank='..tostring(ctx.voiceBank or'timer')..' hero='..M.hero(st.form))end end
 end
 if BeamMouth and M.KAME.on then local okS,s=pcall(BeamMouth.read,t);s=okS and s or nil -- CLAUDE 2701 KAME_MOUTH
  if s~=ctx.kameSig then ctx.kameSig=s;st.sent={}
   if s then log(string.format('FACE_KAME %s voice=%s dur=%.2f mode=%s form=%s hero=%s mouth=%s clench=%s',s.phase,tostring(s.voice),s.len or 0,tostring(s.mode),tostring(st.form),M.hero(st.form),tostring(pick(M.KAME.TALK_MOUTH)),tostring(clenchName())))
   else log('FACE_KAME end -> normal face form='..tostring(st.form))end end
  if s and s.mode and M.BEAM_FACES[s.mode]then ctx.beamKind=s.mode end end
 local ok,v=pcall(lockedEnemy);ctx.locked=ok and v==true
 ok,v=pcall(dialogue);ctx.dialogue=ok and v==true
 ctx.raw=nil -- charge flag: read once per refresh (chargingC)
end
local function combatC(t)
 if ctx.locked then return true end
 if ctx.dialogue then return false end
 return t<(st.combatUntil or 0)
end
local COMBAT={attack=true,heavy=true,ki=true,hurt=true,hurtHeavy=true,block=true,dodge=true,beamCharge=true,beamFire=true}
local function idleExpression(form)
 local pref=Preferences.get();local e=Preferences.expressions[pref]
 if e then return e[1],e[2]end
 if M.SERIOUS_FORMS[form or '']then return 'Anger1Normal1',.85 end
 if (form or ''):find('^Black')then return 'Anger1Smile1',.6 end
 return 'Normal1',0
end
M.context={combat=combat,dialogue=dialogue,idle=idleExpression}
-- FACE_LINES (user 01.11 10:00 'her konusmaya ofkeli yuzle karsilik veriyor, metne gore yuz ifadesi'): the DBSZ battle lines carry
-- no subtitle text in the game data, so each line kind gets its own family-flavoured set of expressions and the clip id picks one
-- (the same line always shows the same face). Grunts keep the old combat faces.
M.GRUNTS={['0200']=1,['0201']=1,['0202']=1,['0204']=1,['0205']=1,['0206']=1,['0208']=1,['0209']=1,['0210']=1,['0212']=1,['0216']=1,['0218']=1,
 ['0230']=1,['0231']=1,['0246']=1,['0247']=1,['0248']=1,['0255']=1,['0256']=1,['0261']=1,['0324']=1,['0325']=1,['0326']=1,['0298']=1,['0314']=1,['0343']=1}
M.LINES={
 Goku={combatStart={'Smile1Smile1','Anger1Smile1','Anger1Normal1','Smile1Clench2Flip'},combatEnd={'Smile1Smile1','Smile1Clench2Flip','Normal1'},
  sentence={'Anger1Smile1','Anger1Clench1','Smile1Clench2Flip','Anger2Clench3'},laugh={'Smile1Smile1','Smile1Clench2Flip'},low={'Displeasure1Clench1','CloseLeft1Clench3'},grab={'Anger2Clench3'}},
 Vegeta={combatStart={'Anger1Smile1Flip','Anger2Smile1','Anger1Normal1'},combatEnd={'Anger1Smile1Flip','Anger1Normal1','Anger2Smile1'},
  sentence={'Anger1Smile1Flip','Anger2Clench3','Anger1Clench1','Anger2Smile1'},laugh={'Anger1Smile1Flip','Anger2Smile1'},low={'Displeasure1Clench1','Anger2Clench3'},grab={'Anger2Clench3'}},
 Black={combatStart={'Anger1Smile1Flip','Anger1Smile1','Anger2Smile1'},combatEnd={'Anger1Smile1Flip','Anger1Smile1'},
  sentence={'Anger1Smile1','Anger1Smile1Flip','Anger2Clench3'},laugh={'Anger1Smile1Flip','Smile1Clench2Flip'},low={'Displeasure1Clench1'},grab={'Anger2Clench3'}},
 Broly={combatStart={'Anger2Clench3','Anger3Shout3','Anger1Normal1'},combatEnd={'Anger1Normal1','Anger2Clench3'},
  sentence={'Anger2Clench3','Anger3Shout3','Anger3Clench3'},laugh={'Anger2Smile1','Anger1Smile1'},low={'Anger3Clench3','Displeasure1Clench1'},grab={'Anger3Shout3'}},
}
local function lineFamily(form)
 form=form or'';if form:find('^Broly')then return'Broly'end;if form:find('^Black')then return'Black'end
 if form:find('^VegetaGohan')then return'Goku'end;if form:find('^Vegeta')then return'Vegeta'end;return'Goku'
end
-- FACE_TEXT (user 01.11 10:20): the line's own subtitle decides the face (see goku_face_lines.lua); per character family.
local okLines,TEXT=pcall(require,'goku_face_lines');if not okLines then TEXT={}end
M.TEXT_FACES={
 Goku={h='Smile1Smile1',l='Smile1Clench2Flip',m='Anger1Smile1',a='Anger2Clench3',A='Anger3Shout3',d='Anger1Clench1',s='Surprise1Clench1',p='CloseLeft1Clench3',x='Sad1Normal',c='Normal1'},
 Vegeta={h='Anger2Smile1',l='Anger1Smile1Flip',m='Anger1Smile1Flip',a='Anger2Clench3',A='Anger3Shout3',d='Anger1Clench1',s='Surprise1Clench1',p='CloseLeft1Clench3',x='Sad1Normal',c='Anger1Normal1'},
 Black={h='Anger1Smile1',l='Anger1Smile1Flip',m='Anger1Smile1Flip',a='Anger2Clench3',A='Anger3Shout3',d='Anger1Clench1',s='Surprise1Clench1',p='CloseLeft1Clench3',x='Displeasure1Clench1',c='Anger1Smile1'},
 Broly={h='Anger1Smile1',l='Anger2Smile1',m='Anger2Smile1',a='Anger2Clench3',A='Anger3Shout3',d='Anger2Clench3',s='Surprise1Clench1',p='CloseLeft1Clench3',x='Displeasure1Clench1',c='Anger1Normal1'},
}
local function textKey(id)
 if not id or not st.form then return nil end
 local okV,Voice=pcall(require,'goku_voice');local v=okV and Voice.FORM_VARIANT and Voice.FORM_VARIANT[st.form]or'00'
 local chr
 if v:match('^%d%d$')then chr='0000_'..v
 elseif v=='B0'then chr='0800_00'elseif v=='B1'then chr='0800_01'
 elseif v=='R0'then chr='0554_00'elseif v:match('^R%d$')then chr='0555_00'
 else local a,b=v:match('^V(%d%d%d%d)(%d%d)$');if a then chr=a..'_'..b end end
 return chr and(chr..'_'..id)
end
local KEEP={hurt=true,hurtHeavy=true,down=true,block=true,dodge=true,transform=true,power=true,beamCharge=true,beamFire=true}
local function textFace(cat,id)
 if KEEP[cat]then return nil end
 local key=textKey(id);local code=key and TEXT[key];if not code then return nil end
 local fam=M.TEXT_FACES[lineFamily(st.form)]or M.TEXT_FACES.Goku;local name=fam[code]
 if name and not X[name]then name='Displeasure1Clench1'end
 return name
end
local function lineFace(cat,id)
 do local tf=textFace(cat,id);if tf then return tf end end
 local fam=M.LINES[lineFamily(st.form)]or M.LINES.Goku;local kind=cat
 if(cat=='attack'or cat=='heavy'or cat=='ki')then if id and not M.GRUNTS[id]and id:match('^%d+$')then kind='sentence'else return nil end end
 local list=fam[kind];if not list then return nil end
 local n=0;for c in tostring(id or cat):gmatch('%d')do n=n*7+tonumber(c)end
 return list[n%#list+1]
end
function M.event(cat,talk,id)
 ctx.at=-1 -- CLAUDE 1690: fresh pawn context on the next tick (the new face shows on the next frame)
 local lf=lineFace(cat,id)
 if lf and M.enabled then
  local t=os.clock();if cat~='combatEnd'and cat~='laugh'then st.combatUntil=t+7 end
  if not(st.ev and t<st.ev.untilT and(st.ev.cat=='transform'or st.ev.cat=='down'))then
   st.ev={cat=cat,name=lf,w=1,untilT=t+math.max(1.2,math.min(M.EVENT_HARD,(talk or 1)+.4)),at=t} -- CLAUDE 1760: max M.EVENT_HARD s (was 8)
   if talk then st.talkUntil=t+math.max(0,talk)end
  end
  return
 end
 if cat=='power'then st.chargeNeedsRelease=nil -- CLAUDE 1730: the scream clip = the open-mouth window of the charge face
  local t=os.clock();st.shoutUntil=t+math.min(M.SHOUT_MAX,math.max(.6,tonumber(talk)or 1));st.sent={}
  if st.ev and st.ev.cat=='transform'then st.ev=nil end -- goku_voice stopped the transform clip for this scream
  return end
 local e=M.EVENTS[cat];if not e or not M.enabled then return end
 local t=os.clock()
 if COMBAT[cat]then st.combatUntil=t+7 end
 if cat=='transform'and dialogue()and not st.transforming and not st.script then return end
 -- a stronger event is not cut by a weaker one (transform / down / hurt keep their face)
 if st.ev and t<st.ev.untilT and (st.ev.cat=='transform'or st.ev.cat=='down')and cat~='down'and not(st.ev.cat=='transform'and M.URGENT[cat])then return end -- CLAUDE 1730: hurt / block cut the transform face (the voice cut its clip too)
 local hold=math.max(e[2],(cat=='transform'or cat=='power')and math.min(15,talk or 0)or 0) -- Claude 2026-10-29: roar face lasts the whole scream
 if M.EVENT_MAX[cat]then hold=math.min(hold,math.max(e[2],M.EVENT_MAX[cat]))end -- CLAUDE 1730: ... at most M.EVENT_MAX s (was up to 15 s = the frozen face)
 st.ev={cat=cat,name=e[1],w=e[3],untilT=t+math.min(hold,M.EVENT_HARD),at=t} -- CLAUDE 1760: hard max
 if cat=='transform'then st.sent={};st.shoutUntil=nil end -- CLAUDE 1730
 if talk then st.talkUntil=t+math.max(0,talk)end
end
function M.sync(active,owner)
 if not active then return end
 local ownerKey=valid(owner)and owner:GetFullName()or nil
 if st.ownerKey~=ownerKey then st.combatUntil=0 end
 if st.ownerKey~=ownerKey or(st.form~=nil and st.form~=active.form)then
  st.ownerKey=ownerKey;st.key=nil;st.sent={} -- job 1643: st.cur / st.t carried over (no neutral frame on a form / pawn change)
  st.nextBlink=os.clock()+M.BLINK_MIN;st.blinkUntil=0
  -- A previous pawn/form event must not leak into its replacement. A real ongoing
  -- transform still owns its intentional scripted expression until finishTransform.
  if not active.transition then st.ev=nil;st.script=nil;st.talkUntil=0 end
  st.shoutUntil=nil;ctx.at=-1 -- CLAUDE 1730: goku_voice stops the running clip on a form change; fresh charge flag on the next tick
 end
 do local p;pcall(function()p=pathOf(active.component:GetFullName())end);if p~=st.compPath then ctx.at=-1 end;st.compPath=p end -- job 1643: path only, looked up every tick
 st.component=st.compPath~=nil;st.form=active.form;st.transforming=active.transition~=nil
 st.ownerPath=nil;st.flightPath=nil;pcall(function()st.ownerPath=valid(owner)and pathOf(owner:GetFullName())or nil end);pcall(function()st.flightPath=valid(active.actor)and pathOf(active.actor:GetFullName())or nil end) -- job 1643
end
-- v12 (user 22:16 'ssj ye donustukten sonra gene takiliyor'; log 22:15: aura idle at 15.9 s but the face kept the power-up shout):
-- the walking character's PowerUp? can stay true after the charge ends, so read it like the aura does - the active actor first,
-- then its PlayerReference - and never keep the charge face longer than the voice/aura charge allows.
local function chargeOwner()
 -- Use the same vital owner as voice/recharge audio; the flight pawn flag can remain stale.
 do local o=ownerObj();if o then return o end end -- job 1643
 local a=flightObj();if not a then return end
 local ref=prop(a,'PlayerReference');return valid(ref)and ref or a
end
-- 1760 FACE_TRUECHARGE: removed | local function rawCharging()local o=chargeOwner();return valid(o)and prop(o,'PowerUp?')==true or false end
local function rawCharging() -- CLAUDE 1760: the active pawn's flag AND its PlayerReference's; handles are looked up and used in this call only
 local a=flightObj();local pawnOn=a and prop(a,'PowerUp?')
 if type(pawnOn)=='boolean'then
  if not pawnOn then st.chargeSig='pawn';return false end
  local ref=prop(a,'PlayerReference');if not valid(ref)then ref=ownerObj()end
  local refOn=ref and prop(ref,'PowerUp?')
  if type(refOn)~='boolean'then st.chargeSig='pawn';return true end
  st.chargeSig='pawn+ref';return refOn
 end
 local o=chargeOwner();st.chargeSig='owner';return valid(o)and prop(o,'PowerUp?')==true or false
end
local function charging()
 local on=rawCharging()
 if st.chargeNeedsRelease then
  if not on then st.chargeNeedsRelease=nil end
  return false
 end
 return on
end
local function chargingC(t) -- CLAUDE 1690: charging() on the cached flag (1760: true signal + M.CHARGE_MAX cap)
 t=t or os.clock()
 if ctx.raw==nil then local ok,v=pcall(rawCharging);ctx.raw=ok and v==true end
 local on=ctx.raw
 if not on then st.chargeOnAt=nil end
 if st.chargeNeedsRelease then
  if not on then st.chargeNeedsRelease=nil end
  return false
 end
 if on then st.chargeOnAt=st.chargeOnAt or t
  if t-st.chargeOnAt>M.CHARGE_MAX then st.chargeNeedsRelease=true
   log(string.format('FACE_CHARGE cap: flag on for %.1f s (signal %s) -> normal face until it drops',t-st.chargeOnAt,tostring(st.chargeSig)));return false end
 end
 return on
end
function M.finishTransform()
 ctx.at=-1
 st.script=nil;st.ev=nil;st.transforming=false;st.talkUntil=0;st.sent={} -- job 1643: st.cur kept, blends to the next face
 st.shoutUntil=nil -- CLAUDE 1730
 st.chargeNeedsRelease=rawCharging()or nil
end
-- v10 (user 20:41 'yuz animasyonlari donusurken vermesi gereken tepkiyi vermiyor'): a scene can script the face over time -
-- entries {from, to, expression, weight, open mouth?, mouth factor}; no blinks, no lip flap while it runs (main.lua: gokuss3 scene).
function M.playScript(list,seconds)st.script={t0=os.clock(),list=list,untilT=os.clock()+math.min(tonumber(seconds)or 0,M.SCRIPT_MAX)};st.ev=nil end -- CLAUDE 1760: max M.SCRIPT_MAX s
function M.stopScript()st.script=nil end
local function scripted(t)
 local sc=st.script;if not sc then return nil end
 if t>=sc.untilT then st.script=nil;return nil end
 local e=t-sc.t0;local cur
 for _,r in ipairs(sc.list)do if e>=r[1]and e<r[2]then cur=r end end
 if not cur then return nil end
 local x=X[cur[3]]or X.Normal1;local w={}
 local eye,mouth=pick(x[1]),pick(cur[5]and x[3]or x[2])
 if eye then w[eye]=cur[4]end
 if mouth then w[mouth]=(w[mouth]or 0)+cur[4]*(cur[6]or 1)end
 return w
end
local function targets(t)
 do local w=scripted(t);if w then st.want='script';st.wantName='scene';return w end end -- CLAUDE 1730 FACE_STATE
 local w={}
 local name,weight
 local talking=t<(st.talkUntil or 0)
 local fighting=combatC(t);local peaceful=ctx.dialogue==true and not fighting and not st.transforming -- CLAUDE 1690: cached context
 local charge=chargingC(t);local src -- CLAUDE 1730 FACE_CLENCH
 local beamOn=ctx.beam and t-(st.beamAt or t)<M.BEAM_MAX -- CLAUDE 1760: beam face max M.BEAM_MAX s
 local km=ctx.kameSig and BeamMouth and BeamMouth.state(ctx.kameSig,t)or nil -- CLAUDE 2701 KAME_MOUTH: talk / clench / fire / hold / nil
 local busy=charge or beamOn or km~=nil -- CLAUDE 1760: a ki / beam charge drives the face; only M.OVER_CHARGE events cut in
 if peaceful then name,weight='Normal1',1;src='dialogue'
 elseif st.ev and t<st.ev.untilT and t<(st.ev.at or t)+M.EVENT_HARD+.05 and not(busy and not M.OVER_CHARGE[st.ev.cat])then name,weight=st.ev.name,st.ev.w;src='event:'..tostring(st.ev.cat) -- CLAUDE 1760
 elseif km and km.mode=='talk'then name,weight=beamFace().chant,1;talking=false;src='beam-kame-talk' -- CLAUDE 2701: the shout line plays: lip flap
 elseif km and km.mode=='fire'then name,weight='Anger3Shout3',1;talking=false;src='beam-kame-fire' -- CLAUDE 2701: fire shout: wide open
 elseif km then name,weight=beamFace().hold,1;talking=false;src=km.mode=='hold'and'beam-kame-hold'or'beam-kame-clench' -- CLAUDE 2701: teeth clenched until fire / while the beam streams
 elseif charge and t<(st.shoutUntil or 0)then name,weight=M.POWER,1;talking=true;src='charge-shout' -- the RAAAGGH clip plays: open scream
 elseif charge then name,weight=M.CHARGE,1;talking=false;src='charge-clench' -- the rest of the charge: teeth clenched
 elseif beamOn and ctx.voice and t-(st.beamAt or t)<M.BEAM_CHANT_MAX then name,weight=beamFace().chant,1;talking=true;src='beam-chant' -- CLAUDE 1732: 'Kamehame...' plays: the mouth chants (1733: face per beam / hero)
 elseif beamOn then local bf=beamFace();name,weight=bf.hold,1;talking=false;src=bf.open and'beam-open'or'beam-clench' -- CLAUDE 1732: rest of the beam charge: teeth clenched (1733: Mouth Beam = open jaw)
 else st.ev=nil;if fighting then name,weight='Anger1Normal1',.8;src='combat' else name,weight=idleExpression(st.form);src='idle' end end
 if serious()and not peaceful and (fighting or st.transforming or charge or beamOn or km or (st.ev and t<st.ev.untilT))then -- CLAUDE 1733: a Mouth Beam keeps its open jaw (no flap)
  if not((src=='beam-chant'or src=='beam-open')and beamFace().open)then name=M.SERIOUS[name]or name end;talking=false end
 st.want=src;st.wantName=name
 local e=X[name]or X.Normal1
 local eye,mouth,open=pick(e[1]),pick(e[2]),pick(e[3])
 if not mouth and e[2]and e[2]:find('Clench',1,true)and src and(src:find('charge',1,true)or src:find('beam',1,true))then mouth=clenchName()end -- CLAUDE 1733: no clench mouth -> DBSZ grimace
 if eye and weight>0 then w[eye]=weight end
 local m=mouth
 if talking and open then
  -- lip flap: alternate closed / open mouth like DBSZ MouthClose / MouthOpen while the voice plays
  local phase=math.floor(t/M.FLAP)%3
  m=(phase==0 and mouth)or open
 end
 -- v6 (user 23:18 / 23:20): only the shout mouth opens less (M.SHOUT); other mouths unchanged (M.MOUTH=1)
 if src=='beam-kame-talk'then local tm=pick(M.KAME.TALK_MOUTH)or open -- CLAUDE 2701: opening follows the clip (goku_beam_mouth.flap)
  if tm and weight>0 then w[tm]=(w[tm]or 0)+M.KAME.TALK_OPEN*(km and km.o or 0)end;m=nil end
 if m and weight>0 then local f=(src=='beam-kame-fire'and M.KAME.FIRE_OPEN)or(m:find('Shout',1,true)and M.SHOUT or M.MOUTH) -- CLAUDE 2701: fire shout wide
  if talking and m==mouth and m==open then f=f*(.82+.18*math.abs(math.sin(t*7)))end -- CLAUDE 1730: Shout3<->Shout3 flap = no motion; the scream breathes
  w[m]=(w[m]or 0)+weight*f end
 -- blink (not while the eyes are already shut by the expression)
 if t>=st.nextBlink then st.blinkUntil=t+M.BLINK_LEN;st.nextBlink=t+M.BLINK_MIN+math.random()*(M.BLINK_MAX-M.BLINK_MIN)end
 if t<st.blinkUntil and not(eye and eye:find('Close',1,true))then
  if eye then w[eye]=nil end
  w.MT_E_CloseBothEyes1=1
 end
 return w
end
local function apply(c,dt,t,snap)
 local want=targets(t)
 local k=snap and 1 or math.min(1,dt*((st.want=='beam-kame-talk'or st.want=='beam-kame-fire')and M.KAME.BLEND or M.BLEND)) -- CLAUDE 2701: lip flap needs a fast blend -- CLAUDE 1690: snap = after a gap straight to the intended face
 for _,n in ipairs(names)do
  local cur=st.cur[n]or 0;local goal=want[n]or 0
  if n=='MT_E_CloseBothEyes1' and goal==1 then cur=1 else cur=cur+(goal-cur)*k end
  if math.abs(cur)<.002 then cur=0 end
  st.cur[n]=cur
  local sent=st.sent[n]
  if sent==nil or math.abs(sent-cur)>.01 or(cur==0 and sent~=0)then
   fnames[n]=fnames[n]or FName(n)
   local ok=pcall(function()c:SetMorphTarget(fnames[n],cur,false)end)
   if ok then st.sent[n]=cur end
  end
 end
end
-- v9 (user 09:26 'agzini aciyor, dis olmasi gerekmiyor mu'): the DBSZ mouth section (material slot MI_MTH000: mouth inside +
-- teeth) was painted flat black by the old palette import. M_GokuMouth (GokuTeeth_P) samples the original DBSZ Mouth_00
-- texture; it is put on every MTH slot of the visible Goku mesh (checked again every 0.5 s, so form/costume re-applies keep it).
local mouthLib
function M.preload(logger)
 local lg=logger or log
 local D='/Game/GokuTeeth';local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local src=StaticFindObject(D..'/GokuTeethLibrary.GokuTeethLibrary')
 if not valid(src) and valid(reg)then pcall(function()src=reg:GetAsset({ObjectPath=FName(D..'/GokuTeethLibrary.GokuTeethLibrary'),PackageName=FName(D..'/GokuTeethLibrary'),PackagePath=FName(D),AssetName=FName('GokuTeethLibrary'),AssetClass=FName('ObjectLibrary')})end)end
 if valid(src)then mouthLib=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuTeethRetained'),0x80,0,false,false,src)end
 M.mouth=StaticFindObject(D..'/M_GokuMouth.M_GokuMouth')
 lg('FACE teeth material '..(valid(M.mouth)and'ready'or'MISSING'))
end
-- v10 (user 11:32 'brolynin bazen agzi acikken disleri gozukmuyor'): the Broly / Vegeta meshes carry hashed material
-- names (M_<hash>), so the MTH check never matched them although their slot is still the DBSZ common mouth
-- (slot M_39329332de9c_MI_MTH000 on all 33 Broly meshes). The mouth slot is now also found by its SLOT name.
local slotCache={}
local function mouthSlots(c)
 local key='';pcall(function()key=c:GetPropertyValue('SkeletalMesh'):GetFullName()end)
 if slotCache[key]then return slotCache[key]end
 local out={}
 pcall(function()
  local names=c:GetMaterialSlotNames()
  names:ForEach(function(_,e)local nm=e:get():ToString();if nm:find('MTH',1,true)then out[#out+1]=nm end end)
 end)
 if #out==0 then out={'M_39329332de9c_MI_MTH000','MI_MTH000'}end
 local idx={}
 for _,nm in ipairs(out)do local i=-1;pcall(function()i=c:GetMaterialIndex(FName(nm))end);if type(i)=='number'and i>=0 then idx[#idx+1]=i end end
 if key~=''then slotCache[key]=idx;if #idx>0 then log('FACE mouth slots '..key:match('[^.]+$')..': '..table.concat(idx,','))end end
 return idx
end
local function teeth(c)
 if not valid(M.mouth)then return end
 local n=0;pcall(function()n=c:GetNumMaterials()end)
 local done={}
 for i=0,n-1 do
  local m;pcall(function()m=c:GetMaterial(i)end)
  if valid(m)then
   local nm='';pcall(function()nm=m:GetFName():ToString()end)
   if nm:find('MTH',1,true)then done[i]=true;pcall(function()c:SetMaterial(i,M.mouth)end)end
  end
 end
 for _,i in ipairs(mouthSlots(c))do
  if not done[i]and i<n then
   local m;pcall(function()m=c:GetMaterial(i)end)
   if not(valid(m)and m:GetFullName()==M.mouth:GetFullName())then pcall(function()c:SetMaterial(i,M.mouth)end)end
  end
 end
end
-- CLAUDE FACE_FIX (jobs 3020+): copies the face timer never visits (photo form preview, cutscene copies) get the teeth material too
function M.applyTeeth(c)if c then pcall(teeth,c)end end
-- CLAUDE 1690 FACE_FRAME helpers: 'held' = the timer ran but there was no drivable face; Travel = this state's goku_travel_guard
local Travel
local function hold(t,why)if not st.holdSince then st.holdSince=t;st.holdWhy=why end end
local function slowNote(t,gap)
 local s=Travel and Travel.lastSlow
 if type(s)=='table'and type(s.at)=='number'and s.at>=t-gap-.05 and s.at<=t then return string.format('; slowest Lua callback then: %s %.0f ms',tostring(s.name),s.ms or 0)end
 return'; no Lua callback of this state over 100 ms (engine load / GC / another mod?)'
end
local function tick()
 if not M.enabled then return end
 local now=os.clock()
 if st.cbT and now>=st.cbT and now-st.cbT<M.MIN_DT then return end -- CLAUDE 1690: one face update per frame at most
 do local late=st.cbT and now-st.cbT or 0;if late>M.SNAP_GAP then st.lateGap=math.max(st.lateGap or 0,late)end end;st.cbT=now
 local c=refind(st.compPath);if not c then hold(now,'no component');return end -- job 1643: fresh handle every tick (old component destroyed = nothing touched)
 -- v3 (user 22:47 'error while flying'; crashes 22:42:26 / 22:47 right after the flight mesh came up): morphs are not
 -- driven on the flight pawn (BP_Player) for now, and after any mesh change nothing is sent for M.SETTLE seconds so
 -- the engine has rebuilt the new mesh's morph data first.
 if M.FLIGHT==false then local own;pcall(function()own=c:GetOwner():GetFullName()end) -- CLAUDE 1690: GetOwner only when the flight pause is on
 if own and own:find('BP_Player_C',1,true)then
  if st.flightLogged~=own then st.flightLogged=own;log('FACE paused on the flight pawn (crash isolation)')end
  st.key=nil;hold(now,'flight pause');return
 end end
 -- v2 (user 22:36: after a form change the face stayed neutral): the forms swap the SkeletalMesh on the SAME component,
 -- which resets its morph weights while our 'sent' cache still held them. The key now includes the mesh, and every
 -- 0.5 s all weights are re-sent anyway.
 local key=st.compPath -- CLAUDE 1690: the path we looked it up by (one GetFullName less per frame)
 pcall(function()local sk=c:GetPropertyValue('SkeletalMesh');if valid(sk)then key=key..'|'..sk:GetFullName()end end)
 if st.resendAt==nil or os.clock()>=st.resendAt then st.resendAt=os.clock()+M.RESEND;st.sent={}end -- CLAUDE 1527 FACE_SMOOTH: M.RESEND .25 s again (job 1481 had 1 s: a weight reset by the engine stayed up to 1 s = the 'takilma')
 if key~=st.key and st.noMorph and st.noMorph[key]then hold(now,'mesh without face morphs');return end -- job 1643: a mesh without face morphs is not adopted
 if key~=st.key then
  -- new visible mesh (form / flight change). job 1643: read its morphs first; the blended weights are carried over (st.cur kept,
  --  only 'sent' dropped) and applied in this same tick - no neutral window, no blend from zero.
  local count=-1;local set,current
  pcall(function()local sk=c:GetPropertyValue('SkeletalMesh');if valid(sk)then local a=sk:GetPropertyValue('MorphTargets');count=a:GetArrayNum()
   set={};a:ForEach(function(_,m)local o=m:get();if valid(o)then set[o:GetFName():ToString()]=true end end)
   -- Complete facial ownership includes photo/dialogue-only targets. Old weights
   -- outside the short expression palette otherwise stay latched indefinitely.
   current={};for n in pairs(set)do if n:find('^MT_E_')or n:find('^LMT_')then current[#current+1]=n end end
   table.sort(current)
  end end)
  if st.key and count==0 then st.noMorph=st.noMorph or{};st.noMorph[key]=true
   if (st.noMorphLogs or 0)<10 then st.noMorphLogs=(st.noMorphLogs or 0)+1;log('FACE_SKIP mesh without face morphs '..(key:match('|.*%.([^.]+)$')or'?')..' (face state kept)')end
   hold(now,'mesh without face morphs');return end
  st.key=key;st.sent={};st.settle=(M.SETTLE or 0)>0 and os.clock()+M.SETTLE or nil
  st.avail=set;if current then names=current end
  local carried={};for _,n in ipairs(names)do if st.cur[n]then carried[n]=st.cur[n]end end;st.cur=carried
  st.logged=(st.logged or 0)+1
  do -- FORM_AUDIT (user 31.10 20:04): palette coverage of this mesh
   local have,miss=0,{};for n in pairs(all)do if st.avail and st.avail[n]then have=have+1 else miss[#miss+1]=n end end;table.sort(miss)
   local total=0;for _ in pairs(all)do total=total+1 end
   log(string.format('FACE_AUDIT form=%s mesh=%s morphs=%s palette=%d/%d missing=%s clench=%s',tostring(st.form),(key:match('|.*%.([^.]+)$')or '?'),tostring(count),have,total,#miss==0 and'-'or table.concat(miss,',',1,math.min(#miss,12))..(#miss>12 and(' +'..(#miss-12))or''),tostring(clenchName()))..' hero='..M.hero(st.form)) -- CLAUDE 1730 clench (1733: + grimace fallback, hero)
   st.diag=0;st.diagAt=os.clock()+1.5
  end
  if st.logged<=30 then log('FACE driving '..((key:match('([^.:]+)|')or key))..' mesh '..(key:match('|.*%.([^.]+)$')or '?')..' form='..tostring(st.form)..' morphs='..tostring(count))
   local m={};for n in pairs(st.avail or{})do if n:find('^LMT_')then m[#m+1]=n end end;table.sort(m);log('FACE mouth targets: '..table.concat(m,' '))end
 end
 local t=now;local dt=t-(st.t or t);st.t=t
 -- The photo freeze suspends this timer. Resume from current intent, not the last
 -- blended blink/voice pose; keep the user's idle choice and active charge intact.
 -- CLAUDE 1527 FACE_SMOOTH: only a real freeze (photo mode, > M.FREEZE s) resets the blend; a game hitch of 0.5-2 s used to snap the
 -- face to neutral and blend it back (a visible jerk after every asset load). dt is clamped below as before.
 st.ticks=(st.ticks or 0)+1;if dt>.15 then st.gaps=(st.gaps or 0)+1 end;if dt>(st.maxdt or 0)then st.maxdt=dt end
 if t>=(st.cadAt or 0)then if st.cadAt and (st.gaps or 0)>0 then log(string.format('FACE_CADENCE 30 s: ticks=%d gaps>150ms=%d max=%.0f ms',st.ticks,st.gaps,(st.maxdt or 0)*1000))end;st.cadAt=t+30;st.ticks=0;st.gaps=0;st.maxdt=0 end
 -- 1690 FACE_FRAME: removed | if dt>M.FREEZE then st.cur={};st.sent={};st.blinkUntil=0;st.nextBlink=t+M.BLINK_MIN end
 -- Claude 2026-11-19 job 1589 FACE_GAP (user 19.11 'yuz animasyonu hala takiliyor'): a late game-thread timer = the face holds its pose
 --  while the body moves on. One line per gap (max 1 per 2 s, 60 per session) so a stutter in a video can be matched to the log.
 -- 1690: old FACE_GAP line (only 0.15-2 s, no cause) replaced below
 local snap=dt>M.SNAP_GAP -- CLAUDE 1690 FACE_FRAME: after any gap: no neutral reset, no slow blend from the old pose - the current intent at once
 if snap then
  st.sent={};if (st.blinkUntil or 0)>t then st.blinkUntil=0 end;if (st.nextBlink or 0)<t then st.nextBlink=t+M.BLINK_MIN end
  if t>=(st.gapLogAt or 0)and(st.gapLogs or 0)<60 then st.gapLogAt=t+2;st.gapLogs=(st.gapLogs or 0)+1
   local kind
   if st.holdSince then kind=string.format('held %.0f ms: %s',(t-st.holdSince)*1000,tostring(st.holdWhy))
   elseif (st.lateGap or 0)>M.SNAP_GAP then kind=string.format('late %.0f ms: the game thread did not run the Lua timer (load / menu build / photo / map load)%s',st.lateGap*1000,slowNote(t,st.lateGap))
   else kind='?' end
   log(string.format('FACE_GAP %.0f ms without a face update (%s) form=%s mesh=%s -> current expression set at once',dt*1000,kind,tostring(st.form),(st.key or''):match('[^.]+$')or'?'))
  end
 end
 st.holdSince=nil;st.holdWhy=nil;st.lateGap=nil
 if st.settle and t<st.settle then return end
 if st.teethAt==nil or t>=st.teethAt then st.teethAt=t+.5;pcall(teeth,c)end
 refreshCtx(t,c) -- CLAUDE 1690: pawn context every M.CTX s (1732: + the beam charge of the face component)
 -- Claude 2026-11-19 job 1589 FACE_RESET_WATCH: the 1527 notes name the cause of the 'takilma' - the engine drops the morph weights we
 --  set (mesh / pose re-init by another module) and the face stayed neutral until the next blind re-send (M.RESEND .25 s; job 1481 had
 --  1 s). Now the strongest weight we sent is read back EVERY tick (one GetMorphTarget call); if the mesh no longer holds it, the whole
 --  'sent' cache is dropped and every weight goes out again in this same tick (a reset is visible for one tick, ~25 ms, not up to 250 ms).
 --  Throttled FACE_RESET line (1 per 5 s, 40 per session) with the mesh and whether a montage plays, to find who resets it.
 do local best,bv=nil,.1;for n,v in pairs(st.sent)do if type(v)=='number'and v>bv and(st.avail==nil or st.avail[n])then best,bv=n,v end end
  if best then local back;pcall(function()back=c:GetMorphTarget(fnames[best]or FName(best))end)
   if type(back)=='number'and math.abs(back-bv)>.05 then st.sent={};st.resets=(st.resets or 0)+1
    if t>=(st.resetLogAt or 0)and(st.resetLogs or 0)<40 then st.resetLogAt=t+5;st.resetLogs=(st.resetLogs or 0)+1
     local am='';pcall(function()local ai=c:GetAnimInstance();am=ai:IsAnyMontagePlaying()and' montage'or''end)
     log(string.format('FACE_RESET mesh dropped %s %.2f -> %.2f, re-sent now (form=%s mesh=%s resets=%d)%s',best,bv,back,tostring(st.form),(st.key or''):match('[^.]+$')or'?',st.resets,am))end end end end
 do local chg=chargingC(t) -- CLAUDE 1730: charge start / end (cached flag, no extra engine call)
  if chg~=(st.wasCharging==true)then
   if chg then log(string.format('FACE_CHARGE start form=%s mesh=%s clench=%s shout=%s',tostring(st.form),(st.key or''):match('[^.]+$')or'?',tostring(clenchName()),tostring(pick('LMT_06_Shout3')))..' hero='..M.hero(st.form)..' signal='..tostring(st.chargeSig)) -- CLAUDE 1733 (1760: signal)
    st.chargeLogAt=t
   else st.shoutUntil=nil;st.sent={};log(string.format('FACE_CHARGE end form=%s after %.1f s -> %s face, all weights re-sent',tostring(st.form),t-(st.chargeLogAt or t),st.ev and t<st.ev.untilT and tostring(st.ev.cat)or'normal'))end -- CLAUDE 1760: + length
   st.wasCharging=chg;st.diag=0;st.diagAt=t+.4
  end end
 apply(c,math.max(0,math.min(.2,dt)),t,snap)
 if st.want~=st.stateSrc then -- CLAUDE 1730 FACE_STATE: what drives the face, and how long the previous driver lasted
  local was,held=st.stateSrc,t-(st.stateAt or t);st.stateSrc=st.want;st.stateAt=t;st.holdWarned=nil
  local key=tostring(was)..' '..tostring(st.want) -- CLAUDE 1732: every driver change; charge / beam / transform / scene always, the rest max 1 per s
  local key2=key:find('transform',1,true)or key:find('charge',1,true)or key:find('beam',1,true)or key:find('script',1,true)
  if (st.stateLogs or 0)<400 and(key2 or t>=(st.stateLogAt or 0))then st.stateLogs=(st.stateLogs or 0)+1;if not key2 then st.stateLogAt=t+1 end
   log(string.format('FACE_STATE %s %s (was %s %.1f s) form=%s mesh=%s',tostring(st.want),tostring(st.wantName),tostring(was),held,tostring(st.form),(st.key or''):match('[^.]+$')or'?'))end
 elseif not st.holdWarned and type(st.want)=='string'and st.want:find('^event:')and t-(st.stateAt or t)>M.HOLD_WARN then st.holdWarned=true
  log(string.format('FACE_HOLD %s %s held %.1f s (limit %d s) form=%s',st.want,tostring(st.wantName),t-st.stateAt,M.HOLD_WARN,tostring(st.form)))
 end
 for key,sink in pairs(sinks)do
  local sc=refind(sink) -- job 1643: sinks hold paths
  if not sc then sinks[key]=nil
  else for n,v in pairs(st.cur)do pcall(function()sc:SetMorphTarget(fnames[n]or FName(n),v,false)end)end end
 end
 -- v11 (user 22:11 'yuz animasyonlari gene takiliyor'): every 3 s one line - what we want vs what the mesh reports back
 if (st.diag or 0)<(rawget(_G,'GOKU_LOG_VERBOSE')==true and 60 or 3) and t>=(st.diagAt or 0) then st.diagAt=t+3;st.diag=(st.diag or 0)+1 -- LOG_FILTER face diag
  local best,bw=nil,0;for n,v in pairs(st.cur)do if v>bw then best,bw=n,v end end
  local back='?';if best then pcall(function()back=string.format('%.2f',c:GetMorphTarget(fnames[best]or FName(best)))end)end
  local am='';pcall(function()local ai=c:GetAnimInstance();am=ai:IsAnyMontagePlaying()and' montage'or''end)
  log(string.format('FACE_AUDIT live form=%s mesh=%s top=%s %.2f back=%s script=%s ev=%s src=%s%s',tostring(st.form),(st.key or''):match('[^.]+$')or'?',tostring(best),bw,back,tostring(st.script~=nil),tostring(st.ev and st.ev.cat),tostring(st.want),am)) -- CLAUDE 1730 src
 end
end
function M.start(logger)
 if M.started then return end;M.started=true
 log=logger or log
 -- v5 (user 23:06; four crashes 22:42-23:06 all inside UE4SS.dll's Lua VM, plus 'Ref was not function' registry errors):
 -- the LoopAsync thread touched this Lua state while the game thread ran Lua too. The face now ticks on a game-thread
 -- timer (goku_travel_guard.loop = LoopInGameThreadWithDelay), no async thread at all.
 local okT,Tr=pcall(require,'goku_travel_guard')
 if not okT or not Tr.loop then log('FACE: no game-thread timer');return end
 Travel=Tr -- CLAUDE 1690
 Tr.loop(M.TICK,function()
  if not M.enabled then return end
  if not st.component then local t=os.clock();st.cbT=t;hold(t,'no face synced');return end -- CLAUDE 1690: a running timer is not a 'late' gap
  local ok,why=pcall(tick)
  if not ok then st.component=nil;st.compPath=nil;log('FACE tick: '..tostring(why))end
 end)
 local ok,Travel=pcall(require,'goku_travel_guard')
 if ok and Travel.listen then Travel.listen(function()sinks={};st.component=nil;st.compPath=nil;st.ownerPath=nil;st.flightPath=nil;st.last=nil;st.key=nil;st.ev=nil;st.owner=nil;st.ownerKey=nil;st.flight=nil;st.script=nil;st.t=nil;st.avail=nil;st.nextBlink=0;st.blinkUntil=0;st.chargeNeedsRelease=nil;st.combatUntil=0;st.transforming=false;st.talkUntil=0;st.cur={};st.sent={};st.cbT=nil;st.holdSince=nil;st.holdWhy=nil;st.lateGap=nil;ctx.at=-1;st.shoutUntil=nil;st.wasCharging=nil;st.want=nil;st.stateSrc=nil;ctx.beam=nil;ctx.voice=nil;st.beamAt=nil;ctx.beamKind=nil;ctx.voiceBank=nil;st.chargeOnAt=nil;st.chargeSig=nil;st.chargeLogAt=nil;ctx.kameSig=nil end)end -- CLAUDE 1730 / 1732 / 1733 / 1760
 log('FACE ready: DBSZ expressions ('..#names..' morphs), blink, lip flap; job 1690 FACE_FRAME: one update per frame (timer '..M.TICK..' ms), snap after gaps; job 1730 FACE_CLENCH: charge = '..M.CHARGE..' except the scream clip (max '..M.SHOUT_MAX..' s), transform face max '..M.EVENT_MAX.transform..' s; job 1732 FACE_BEAM: Kamehameha / beam charge clench too, chant while its voice plays; job 1733 FACE_HEROES: every hero (beam kind / hero face / own voice banks / grimace fallback / hero UI serious); job 1760 FACE_TRUECHARGE: charge = pawn + PlayerReference PowerUp?, caps charge '..M.CHARGE_MAX..' s / beam '..M.BEAM_MAX..' s / chant '..M.BEAM_CHANT_MAX..' s / event '..M.EVENT_HARD..' s / scene '..M.SCRIPT_MAX..' s; job 2701 KAME_MOUTH: '..(BeamMouth and'shout lip flap from player_beam.txt, clench until fire, wide fire shout'or'goku_beam_mouth MISSING (off)'))
end
return M
