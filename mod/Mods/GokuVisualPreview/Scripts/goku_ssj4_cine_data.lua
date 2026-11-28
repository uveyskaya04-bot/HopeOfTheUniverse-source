-- Claude 2026-11-24 job 2750 SSJ4_CINE data, job 2770 VIDEO-SYNCED timeline (user 24.11: "kilit yerleri atlamisiz ... orjinal videoya
--  sadik kal"): Base -> SSJ4 animated transformation scene after Dragon Ball DAIMA ep. 19. SCENE TIME = VIDEO TIME (0:00-2:23) except one
--  silent gap: video 1:05.5-1:17.5 (no voice, slow close-ups) is played in 6 s instead of 12 (scene = video - 6 s after 1:17.5). Every shot
--  starts on a cut of the video (ref = its video seconds); the shots with other characters keep their length and show Goku alone (far
--  shots / Goku-only angles) while Goku's voice goes on. Read by goku_ssj4_cine.lua; edit here, not there.
-- job 2797 (user's test 24.11): SSJ at 13.8 (arms open), the empty far shots 0:45.3-0:51.1 and the other-character seconds 2:11-2:14.9
--  cut out (D.TIMEMAP), Goku's scream bridged over the other-character ranges 1:35.6-1:40.5 / 1:44.9-1:47.3 / 2:09-2:17 (voice track),
--  standing shots in a wide stance (GMSSJ intro upright part), SSJ3 completes at 1:00 (head up, burst), form intro lines with a smirk.
-- Units: seconds, cm, degrees. Scene clock = TransformClock (game audio time: pauses with the game).
-- Camera (each shot): the view looks at an AIM point on Goku; the camera sits at AIM + dist along the direction (az, el) in Goku's frame
--  as it was when the scene started (az 0 = in front of Goku looking at his face, 90 = his right side, 180 = behind; el > 0 = above).
--  A field can be a single value or {from,to} (eased over the shot). fov = horizontal degrees. shake = rotation jitter amplitude (deg).
--  off = {fwd, side, up} cm from the aim bone (the eye close-ups S01 / S21 / S28 / S30 use the centre between both eyes measured on our
--  form meshes, job 2755; they play the upright-head part 11.0-12.4 s of the gokuss3 clip). S01 az -3 / el -10: the camera position where
--  the Base front bang covers the least of Goku's right iris (job 2761 ray mask: 8.6 % hair).
-- Animation (each shot): a part of one of our cooked clips (CLIPS), played from 'from' to 'to' (clip seconds) stretched over the shot
--  (rate = (to-from)/shot length; slow motion = a short part over a long shot). 'alt' = the stand-in clip when the first is not installed.
-- Face (each shot): rows {from, to, expression, weight, open mouth, mouth factor} in shot seconds, made from the voice track's 50 ms
--  level (job 2770): during Goku's lines (D.LINES) a stern face whose mouth opens on every voiced 50 ms step (Anger1Shout1, factor =
--  loudness); screams (strain parts only) = Anger3Shout3 open; silence = clenched teeth while straining, stern neutral face while calm.
local D={VERSION=2809,LENGTH=125.14,FILE='Mods/GokuVisualPreview/ssj4_cine.txt'}
local A='/Game/GokuForms/Animations/ALS/'
local function dbsz(n)return A..n..'.'..n end
D.CLIPS={
 in41 ={path=dbsz('A_0000_41_A_STD_g001_FMC1_1IN'),len=3.5},     -- DBSZ power-up intro: stance -> deep hunch -> wide stance, fists
 lpot41={path=dbsz('A_0000_41_A_STD_g001_FMC1_LPOT'),len=1.0},
 ot22 ={path=dbsz('A_0000_22_A_STD_g001_FMC1_3OT'),len=.8333},   -- SSJ2 arrival: fists raised, flexing
 ot23 ={path=dbsz('A_0000_23_A_STD_g001_FMC1_3OT'),len=3.0833},  -- SSJ3 arrival: wide powered stance, head down -> stands up
 ot33 ={path=dbsz('A_0000_33_A_STD_g001_FMC1_3OT'),len=2.5667},  -- SSJ4 arrival: low crouch -> rises, fists
 ss3body={path='/Game/GokuSSJ3Cine/Animations/ALS/SS3MOD_Base2SSJ3_Body.SS3MOD_Base2SSJ3_Body',len=35.3,alt='ot23'}, -- gokuss3 35 s power-up (GokuSSJ3Cine_P)
 gmIntro={path='/Game/GokuMidSSJ/Animations/ALS/GMSSJ_Intro.GMSSJ_Intro',len=8.0833,alt='in41'}, -- Goku (Mid) hunched power-up loop (GokuMidSSJ_P)
}
-- the scene only starts when these always-installed clips load; otherwise the plain transformation runs (missing-asset fallback)
D.REQUIRED={'in41','ot23','ot33'}
-- job 2790 FLIGHT: in flight (flight skeleton) the ground clips cannot play; the scene uses these flight clips instead (goku_ssj4_cine
--  M.flightAnim): body = 'strain' shots the flight power-up part strainFrom-strainTo slowed over the shot, the SSJ4 reveal shots (ot33) the
--  flight arrival clip at the same share, 'calm' shots no montage (native hover idle). Both must load, otherwise the plain transformation runs.
local AF='/Game/GokuForms/Animations/Flight/'
D.CLIPS.fIn={path=AF..'A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN',len=2.0}
D.CLIPS.fOut={path=AF..'A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT',len=2.4}
D.FLIGHT={required={'fIn','fOut'},strain='fIn',strainFrom=.4,strainTo=1.9,reveal='fOut',calmUntil=13.8} -- job 2797: Base shots in flight = hover idle
-- aim points: bone + offsets in Goku's frame (fwd / side / up cm); 'h' = height above the feet when the bone cannot be read
D.AIM={eye={bone='head',fwd=9,side=3,up=11,h=168},mouth={bone='head',fwd=10,up=3,h=158},head={bone='head',up=6,h=165},
 chest={bone='spine_03',h=130},pelvis={bone='pelvis',h=100},feet={up=14,h=14},hand_r={bone='hand_r',h=110}}
-- shots. ref = the video seconds of the shot (each starts on a cut of the video). Other characters in the video -> Goku alone: S02 (0:04-0:08),
--  S09 / S13 (sphere / far), S20 (1:21-1:25, silent calm Goku), S23 (1:31), S25, S27,
--  S35 / S36 (2:09-2:17). STRICT (user 24.11): the voice track is fully muted over every shot where another character is on screen
--  (D.MUTED, video seconds; a Goku line that runs into one is faded out at the cut). Body state follows the original shot by shot:
--  strain / scream = wide-stance power-up parts of the clips, calm = the upright standing parts (ss3body 0-10.5 / 31.5-35.3 s).
D.SHOTS={
 {id='S01',name='GOZ YAKIN - goz rengi siyah -> yesil',t=0,d=4.17,ref={0,4.17},body='strain',anim={clip='ss3body',from=0.5,to=2.5},
  cam={aim='eye',az=-3,el=-10,dist={40,33},fov={24,21},off={8,-5.3,2.7}},
  face={{0,4.37,'Anger1Clench1',0.8}}},
 {id='S03',name='EGIK GUC TOPLAMA - 3/4 onden (yumruk, kambur)',t=4.17,d=2.91,ref={8.09,11},body='strain',fl={'fIn',0.4,1},anim={clip='in41',from=1,to=1.9},
  cam={aim='head',az=35,el=-6,dist={150,120},fov={36,34},shake=0.15},
  face={{0,0.05,'Anger1Clench1',0.8},{0.05,0.25,'Anger2Shout3',1,true,0.2},{0.25,0.7,'Anger2Shout3',1,true,0.3},{0.7,0.9,'Anger2Shout3',1,true,0.4},{0.9,1.6,'Anger2Shout3',1,true,0.5},{1.6,1.8,'Anger2Shout3',1,true,0.6},{1.8,1.85,'Anger3Shout3',1,true,0.7},{1.85,2.05,'Anger2Shout3',1,true,0.6},{2.05,3.11,'Anger2Shout3',1,true,0.5}}},
 {id='S04',name='GUC TOPLAMA - 3/4 onden yakin (henuz Base)',t=7.08,d=2,ref={11,13},body='strain',fl={'fIn',1,1.5},anim={clip='in41',from=1.9,to=2.4},
  cam={aim='head',az=25,el=-4,dist={110,95},fov=32,shake=0.25},
  face={{0,1.4,'Anger2Shout3',1,true,0.5},{1.4,1.5,'Anger2Shout3',1,true,0.6},{1.5,1.6,'Anger2Shout3',1,true,0.5},{1.6,1.65,'Anger2Shout3',1,true,0.6},{1.65,1.95,'Anger2Shout3',1,true,0.5},{1.95,2.2,'Anger2Shout3',1,true,0.6}}},
 {id='S05',name='CIGLIK YAKIN - kollar acilir, SSJ 13.8',t=9.08,d=1,ref={13,14},body='strain',fl={'fIn',1.5,1.9},anim={clip='in41',from=2.4,to=3},
  cam={aim='head',az=0,el=-8,dist={80,72},fov=32,shake=0.35},
  face={{0,0.4,'Anger2Shout3',1,true,0.5},{0.4,0.5,'Anger2Shout3',1,true,0.6},{0.5,0.55,'Anger3Shout3',1,true,0.7},{0.55,0.65,'Anger3Shout3',1,true,0.8},{0.65,1.2,'Anger3Shout3',1,true,0.9}}},
 {id='S06',name='TAM BOY SSJ - aura patlamasi, genis durus',t=10.08,d=3.5,ref={14,17.5},body='calm',anim={clip='ot23',from=1.6,to=3.08},
  cam={aim='chest',az={0,6},el=-4,dist={250,650},fov={36,30}},
  face={{0,0.05,'Anger3Shout3',1,true,1},{0.05,0.25,'Anger3Shout3',1,true,0.9},{0.25,0.4,'Anger3Shout3',1,true,0.8},{0.4,0.5,'Anger3Shout3',1,true,0.7},{0.5,0.6,'Anger2Shout3',1,true,0.6},{0.6,0.65,'Anger2Shout3',1,true,0.5},{0.65,0.7,'Anger2Shout3',1,true,0.4},{0.7,0.8,'Anger2Shout3',1,true,0.3},{0.8,1,'Anger2Clench3',0.8},{1,3.7,'Anger1Normal1',1}}},
 {id='S07',name='SSJ KONUSMA (L1) - Goku tam boy -> orta',t=13.58,d=3.5,ref={17.5,21},body='calm',anim={clip='ot23',from=2.6,to=3.08},
  cam={aim='eye',az=0,el=-4,dist={170,130},fov=32},
  face={{0,0.7,'Anger1Normal1',1},{0.7,0.75,'Anger1Shout1',0.8,false,0.6},{0.75,0.8,'Anger1Shout1',0.8},{0.8,0.85,'Anger1Shout1',0.8,false,0.9},{0.85,0.9,'Anger1Shout1',0.8,false,0.5},{0.9,1,'Anger1Smile1',0.8},{1,1.05,'Anger1Shout1',0.8,false,0.7},{1.05,1.1,'Anger1Shout1',0.8,false,0.8},{1.1,1.15,'Anger1Smile1',0.8},{1.15,1.2,'Anger1Shout1',0.8,false,0.8},{1.2,1.25,'Anger1Shout1',0.8,false,0.6},{1.25,1.3,'Anger1Smile1',0.8},{1.3,1.35,'Anger1Shout1',0.8,false,0.4},{1.35,1.45,'Anger1Shout1',0.8},{1.45,1.5,'Anger1Shout1',0.8,false,0.8},{1.5,1.55,'Anger1Shout1',0.8,false,0.4},{1.55,1.6,'Anger1Shout1',0.8,false,0.6},{1.6,1.65,'Anger1Shout1',0.8,false,0.7},{1.65,1.7,'Anger1Smile1',0.8},{1.7,1.75,'Anger1Shout1',0.8,false,0.4},{1.75,1.8,'Anger1Shout1',0.8,false,0.5},{1.8,1.85,'Anger1Shout1',0.8,false,0.9},{1.85,1.9,'Anger1Shout1',0.8,false,0.8},{1.9,1.95,'Anger1Shout1',0.8,false,0.6},{1.95,2.15,'Anger1Smile1',0.8},{2.15,2.2,'Anger1Shout1',0.8,false,0.9},{2.2,2.25,'Anger1Shout1',0.8},{2.25,2.35,'Anger1Shout1',0.8,false,0.4},{2.35,2.4,'Anger1Shout1',0.8,false,0.7},{2.4,2.45,'Anger1Shout1',0.8,false,0.4},{2.45,2.55,'Anger1Shout1',0.8,false,0.3},{2.55,2.6,'Anger1Shout1',0.8,false,0.7},{2.6,2.65,'Anger1Shout1',0.8,false,0.8},{2.65,2.7,'Anger1Shout1',0.8,false,0.4},{2.7,2.75,'Anger1Shout1',0.8,false,0.3},{2.75,2.85,'Anger1Smile1',0.8},{2.85,3.7,'Anger1Normal1',1}}},
 {id='S08',name='SSJ2 YAVAS YAKLASMA + KONUSMA (L2-L4)',t=17.08,d=10.53,ref={21,31.53},body='calm',anim={clip='ss3body',from=0.5,to=4.5},
  cam={aim='eye',az=0,el=-4,dist={160,100},fov=30},
  face={{0,1.75,'Anger1Normal1',1},{1.75,2,'Anger1Smile1',0.8},{2,2.05,'Anger1Shout1',0.8,false,0.7},{2.05,2.15,'Anger1Shout1',0.8,false,0.8},{2.15,2.2,'Anger1Shout1',0.8,false,0.7},{2.2,2.4,'Anger1Smile1',0.8},{2.4,2.45,'Anger1Shout1',0.8,false,0.4},{2.45,2.65,'Anger1Shout1',0.8,false,0.5},{2.65,2.8,'Anger1Shout1',0.8,false,0.6},{2.8,2.85,'Anger1Shout1',0.8,false,0.5},{2.85,2.9,'Anger1Shout1',0.8,false,0.3},{2.9,3,'Anger1Smile1',0.8},{3,4.55,'Anger1Normal1',1},{4.55,4.6,'Anger1Smile1',0.8},{4.6,4.7,'Anger1Shout1',0.8,false,0.7},{4.7,4.75,'Anger1Shout1',0.8,false,0.3},{4.75,4.8,'Anger1Shout1',0.8,false,0.6},{4.8,4.9,'Anger1Shout1',0.8,false,0.9},{4.9,4.95,'Anger1Shout1',0.8,false,0.8},{4.95,5,'Anger1Shout1',0.8,false,0.6},{5,5.2,'Anger1Smile1',0.8},{5.2,5.25,'Anger1Shout1',0.8,false,0.8},{5.25,5.3,'Anger1Shout1',0.8,false,0.5},{5.3,5.35,'Anger1Smile1',0.8},{5.35,5.4,'Anger1Shout1',0.8,false,0.7},{5.4,5.45,'Anger1Smile1',0.8},{5.45,5.5,'Anger1Shout1',0.8,false,0.3},{5.5,5.55,'Anger1Shout1',0.8,false,0.7},{5.55,5.6,'Anger1Shout1',0.8,false,0.9},{5.6,5.65,'Anger1Shout1',0.8,false,0.7},{5.65,5.75,'Anger1Shout1',0.8,false,0.4},{5.75,5.9,'Anger1Smile1',0.8},{5.9,5.95,'Anger1Shout1',0.8,false,0.3},{5.95,6,'Anger1Shout1',0.8,false,0.9},{6,6.05,'Anger1Shout1',0.8},{6.05,6.1,'Anger1Shout1',0.8,false,0.9},{6.1,6.15,'Anger1Shout1',0.8,false,0.6},{6.15,6.2,'Anger1Shout1',0.8,false,0.3},{6.2,6.3,'Anger1Smile1',0.8},{6.3,7.85,'Anger1Normal1',1},{7.85,7.9,'Anger1Smile1',0.8},{7.9,7.95,'Anger1Shout1',0.8,false,0.8},{7.95,8,'Anger1Shout1',0.8,false,0.9},{8,8.05,'Anger1Shout1',0.8,false,0.8},{8.05,8.1,'Anger1Shout1',0.8,false,0.6},{8.1,8.15,'Anger1Smile1',0.8},{8.15,8.2,'Anger1Shout1',0.8,false,0.5},{8.2,8.25,'Anger1Shout1',0.8,false,0.7},{8.25,8.3,'Anger1Shout1',0.8,false,0.8},{8.3,8.4,'Anger1Shout1',0.8,false,0.9},{8.4,8.45,'Anger1Shout1',0.8,false,0.8},{8.45,8.55,'Anger1Shout1',0.8,false,0.7},{8.55,8.65,'Anger1Smile1',0.8},{8.65,8.8,'Anger1Shout1',0.8,false,0.3},{8.8,8.9,'Anger1Smile1',0.8},{8.9,9.6,'Anger1Normal1',1},{9.6,9.65,'Anger2Clench3',0.8},{9.65,9.75,'Anger2Shout3',1,true,0.2},{9.75,9.8,'Anger2Shout3',1,true,0.3},{9.8,9.95,'Anger2Shout3',1,true,0.4},{9.95,10,'Anger2Shout3',1,true,0.5},{10,10.35,'Anger2Shout3',1,true,0.4},{10.35,10.4,'Anger2Shout3',1,true,0.5},{10.4,10.45,'Anger2Shout3',1,true,0.4},{10.45,10.73,'Anger2Shout3',1,true,0.5}}},
 {id='S09',name='UZAK KURULUS PLANI (kure yerine)',t=27.61,d=2.96,ref={31.53,34.49},body='strain',anim={clip='ss3body',from=13,to=14.5},
  cam={aim='chest',az={30,26},el=18,dist=4500,fov=30},
  face={{0,0.1,'Anger2Shout3',1,true,0.5},{0.1,0.15,'Anger2Shout3',1,true,0.4},{0.15,0.25,'Anger2Shout3',1,true,0.3},{0.25,0.4,'Anger2Shout3',1,true,0.2},{0.4,1,'Anger2Shout3',1,true,0.3},{1,1.2,'Anger2Shout3',1,true,0.4},{1.2,1.35,'Anger2Shout3',1,true,0.3},{1.35,1.9,'Anger2Shout3',1,true,0.4},{1.9,2.2,'Anger2Shout3',1,true,0.5},{2.2,2.5,'Anger2Shout3',1,true,0.6},{2.5,2.65,'Anger2Shout3',1,true,0.5},{2.65,2.85,'Anger2Shout3',1,true,0.4},{2.85,3.16,'Anger2Shout3',1,true,0.5}}},
 {id='S10',name='YUMRUK SIKMA',t=30.57,d=2.92,ref={34.49,37.41},body='strain',anim={clip='ss3body',from=14.5,to=16},
  cam={aim='chest',az=40,el=-15,dist={120,105},fov=40,roll=8,shake=0.4},
  face={{0,0.25,'Anger2Shout3',1,true,0.5},{0.25,0.35,'Anger2Shout3',1,true,0.6},{0.35,0.6,'Anger3Shout3',1,true,0.7},{0.6,0.8,'Anger2Shout3',1,true,0.6},{0.8,1.35,'Anger2Shout3',1,true,0.5},{1.35,1.85,'Anger2Shout3',1,true,0.6},{1.85,2.2,'Anger2Shout3',1,true,0.5},{2.2,2.35,'Anger2Shout3',1,true,0.4},{2.35,2.4,'Anger2Shout3',1,true,0.3},{2.4,2.8,'Anger2Shout3',1,true,0.4},{2.8,3.12,'Anger2Shout3',1,true,0.5}}},
 {id='S11',name='AGIZ YAKIN - ciglik',t=33.49,d=2.8,ref={37.41,40.21},body='strain',anim={clip='ot22',from=0,to=0.6},
  cam={aim='mouth',az=0,el=-10,dist={36,30},fov=30,shake=0.5},
  face={{0,0.05,'Anger2Shout3',1,true,0.5},{0.05,0.1,'Anger2Shout3',1,true,0.4},{0.1,0.15,'Anger2Clench3',0.8},{0.15,0.2,'Anger2Shout3',1,true,0.3},{0.2,0.25,'Anger2Shout3',1,true,0.4},{0.25,0.3,'Anger2Shout3',1,true,0.6},{0.3,0.35,'Anger3Shout3',1,true,0.7},{0.35,0.45,'Anger3Shout3',1,true,0.8},{0.45,2.15,'Anger3Shout3',1,true,0.9},{2.15,2.2,'Anger3Shout3',1,true,1},{2.2,2.65,'Anger3Shout3',1,true,0.9},{2.65,2.75,'Anger3Shout3',1,true,1},{2.75,3,'Anger3Shout3',1,true,0.9}}},
 {id='S12',name='UZAK PATLAMA - isik, yildirim, kirmizi toz',t=36.29,d=5.09,ref={40.21,45.3},body='strain',anim={clip='ss3body',from=16,to=19},
  cam={aim='chest',az={-35,-26},el=6,dist={2400,2200},fov=32,shake=0.45},
  face={{0,0.15,'Anger3Shout3',1,true,0.9},{0.15,0.6,'Anger3Shout3',1,true,1},{0.6,0.65,'Anger3Shout3',1,true,0.9},{0.65,2.15,'Anger3Shout3',1,true,1},{2.15,2.2,'Anger3Shout3',1,true,0.9},{2.2,2.25,'Anger3Shout3',1,true,1},{2.25,2.3,'Anger3Shout3',1,true,0.9},{2.3,2.35,'Anger3Shout3',1,true,1},{2.35,3.15,'Anger3Shout3',1,true,0.9},{3.15,3.6,'Anger3Shout3',1,true,0.8},{3.6,3.8,'Anger3Shout3',1,true,0.7},{3.8,3.95,'Anger2Shout3',1,true,0.6},{3.95,4.15,'Anger2Shout3',1,true,0.5},{4.15,4.3,'Anger2Shout3',1,true,0.4},{4.3,4.4,'Anger2Shout3',1,true,0.3},{4.4,4.65,'Anger2Shout3',1,true,0.2},{4.65,4.7,'Anger2Clench3',0.8},{4.7,4.8,'Anger2Shout3',1,true,0.2},{4.8,5.29,'Anger2Clench3',0.8}}},
 {id='S14',name='SSJ3 SAC UZAMASI - arkadan',t=41.38,d=5.3,ref={51.13,56.43},body='strain',anim={clip='ot23',from=0,to=0.8},
  cam={aim='head',az={140,125},el=12,dist={230,190},fov=38,shake=0.3},
  face={{0,0.35,'Anger2Clench3',0.8},{0.35,0.4,'Anger2Shout3',1,true,0.2},{0.4,0.45,'Anger2Shout3',1,true,0.3},{0.45,0.5,'Anger2Shout3',1,true,0.4},{0.5,0.55,'Anger2Shout3',1,true,0.5},{0.55,0.6,'Anger2Shout3',1,true,0.6},{0.6,0.75,'Anger3Shout3',1,true,0.7},{0.75,0.8,'Anger3Shout3',1,true,0.8},{0.8,0.85,'Anger3Shout3',1,true,0.7},{0.85,2.15,'Anger3Shout3',1,true,0.8},{2.15,2.75,'Anger3Shout3',1,true,0.7},{2.75,2.8,'Anger2Shout3',1,true,0.6},{2.8,3,'Anger3Shout3',1,true,0.7},{3,3.05,'Anger3Shout3',1,true,0.8},{3.05,3.1,'Anger3Shout3',1,true,0.7},{3.1,3.75,'Anger3Shout3',1,true,0.8},{3.75,4.35,'Anger3Shout3',1,true,0.9},{4.35,4.5,'Anger3Shout3',1,true,1},{4.5,4.65,'Anger3Shout3',1,true,0.9},{4.65,4.7,'Anger3Shout3',1,true,1},{4.7,4.8,'Anger3Shout3',1,true,0.9},{4.8,4.9,'Anger3Shout3',1,true,1},{4.9,5,'Anger3Shout3',1,true,0.9},{5,5.05,'Anger3Shout3',1,true,1},{5.05,5.2,'Anger3Shout3',1,true,0.9},{5.2,5.5,'Anger3Shout3',1,true,0.8}}},
 {id='S15',name='SSJ3 CIGLIK - egik',t=46.68,d=0.57,ref={56.43,57},body='strain',anim={clip='ot23',from=0.8,to=1.1},
  cam={aim='head',az=-22,el=8,dist={80,72},fov=34,roll=-12,shake=0.5},
  face={{0,0.77,'Anger3Shout3',1,true,0.8}}},
 {id='S16',name='SSJ3 TAM BOY - zorlanma surer (sarsinti, yildirim)',t=47.25,d=3.06,ref={57,60.06},body='strain',anim={clip='ss3body',from=20,to=23},
  cam={aim='chest',az={15,22},el=-10,dist={380,330},fov=38,shake=0.5},
  face={{0,0.65,'Anger3Shout3',1,true,0.8},{0.65,0.8,'Anger3Shout3',1,true,0.9},{0.8,0.85,'Anger3Shout3',1,true,0.8},{0.85,1.2,'Anger3Shout3',1,true,0.9},{1.2,1.8,'Anger3Shout3',1,true,1},{1.8,2,'Anger3Shout3',1,true,0.9},{2,2.2,'Anger3Shout3',1,true,1},{2.2,2.6,'Anger3Shout3',1,true,0.9},{2.6,3.26,'Anger3Shout3',1,true,1}}},
 {id='S17',name='SSJ3 TAMAMLANIR - sarj zirvesi',t=50.31,d=1.17,ref={60.06,61.23},body='strain',fl={'fIn',1.6,1.95},anim={clip='ot23',from=1.5,to=2.2},
  cam={aim='chest',az={-40,-30},el={-8,-2},dist={380,330},fov=40,shake=0.6},
  face={{0,0.05,'Anger3Shout3',1,true,1},{0.05,0.1,'Anger3Shout3',1,true,0.9},{0.1,0.3,'Anger3Shout3',1,true,0.7},{0.3,0.35,'Anger2Shout3',1,true,0.6},{0.35,0.5,'Anger2Shout3',1,true,0.5},{0.5,0.55,'Anger2Shout3',1,true,0.4},{0.55,0.65,'Anger2Shout3',1,true,0.3},{0.65,0.7,'Anger2Shout3',1,true,0.4},{0.7,0.8,'Anger2Shout3',1,true,0.5},{0.8,0.95,'Anger2Shout3',1,true,0.6},{0.95,1.1,'Anger3Shout3',1,true,0.7},{1.1,1.15,'Anger3Shout3',1,true,0.8},{1.15,1.37,'Anger2Clench3',1}}},
 {id='S17b',name='SSJ3 TAMAMLANDI - sarji birakir (gerilme cozulur)',t=51.48,d=1.37,ref={61.23,62.6},body='calm',relax=1.2,anim={clip='ot23',from=2.2,to=2.6},
  cam={aim='chest',az={-30,-25},el={-4,-6},dist={330,315},fov=40,shake=0.2},
  face={{0,1.57,'Anger1Normal1',1}}},
 {id='S17c',name='SSJ3 TAMAMLANDI - sakin nefes (pozdan cikis)',t=52.85,d=2.9,ref={62.6,65.5},body='calm',anim={clip='ot23',from=2.6,to=3},
  cam={aim='chest',az={-25,-20},el={-6,-10},dist={315,300},fov=40},
  face={{0,3.1,'Anger1Normal1',1}}},
 {id='S18',name='SSJ3 TANITIM - uzun sac (onden-yandan, isikli)',t=55.75,d=2,ref={65.5,67.5},body='calm',anim={clip='ot23',from=2.4,to=2.8},
  cam={aim='head',az={45,25},el={22,14},dist={260,230},fov=38},
  face={{0,2.2,'Anger1Normal1',1}}},
 {id='S18b',name='SSJ3 TANITIM - goz yakin (kassiz, keskin bakis)',t=57.75,d=2,ref={67.5,69.5},body='calm',anim={clip='ot23',from=2.8,to=2.95},
  cam={aim='eye',az=0,el=-3,dist={55,48},fov=24,off={8.2,0,4.1}},
  face={{0,2.2,'Anger1Normal1',1}}},
 {id='S18d',name='SSJ3 TANITIM - tam boy + kuyruk (arkadan-yandan)',t=59.75,d=2,ref={69.5,71.5},body='calm',anim={clip='ot23',from=2.5,to=3.08},
  cam={aim='pelvis',az={110,95},el=8,dist={400,360},fov=38},
  face={{0,2.2,'Anger1Normal1',1}}},
 {id='S19',name='SSJ3 TAM BOY - sakin + KONUSMA (L5)',t=61.75,d=3.91,ref={77.5,81.41},body='calm',anim={clip='ot23',from=2.6,to=3.08},
  cam={aim='eye',az=0,el=-4,dist={180,140},fov=32},
  face={{0,1.1,'Anger1Normal1',1},{1.1,1.15,'Anger1Smile1',0.8},{1.15,1.2,'Anger1Shout1',0.8,false,0.8},{1.2,1.3,'Anger1Shout1',0.8},{1.3,1.35,'Anger1Shout1',0.8,false,0.9},{1.35,1.4,'Anger1Shout1',0.8,false,0.6},{1.4,1.65,'Anger1Shout1',0.8,false,0.3},{1.65,1.7,'Anger1Shout1',0.8,false,0.5},{1.7,1.75,'Anger1Shout1',0.8,false,0.4},{1.75,1.9,'Anger1Shout1',0.8,false,0.3},{1.9,1.95,'Anger1Shout1',0.8,false,0.7},{1.95,2,'Anger1Shout1',0.8,false,0.4},{2,2.05,'Anger1Smile1',0.8},{2.05,2.1,'Anger1Shout1',0.8,false,0.7},{2.1,2.15,'Anger1Shout1',0.8,false,0.5},{2.15,2.25,'Anger1Shout1',0.8,false,0.3},{2.25,2.3,'Anger1Shout1',0.8,false,0.7},{2.3,2.35,'Anger1Shout1',0.8,false,0.8},{2.35,2.4,'Anger1Shout1',0.8,false,0.4},{2.4,2.5,'Anger1Shout1',0.8,false,0.3},{2.5,2.65,'Anger1Smile1',0.8},{2.65,2.7,'Anger1Shout1',0.8,false,0.6},{2.7,2.9,'Anger1Shout1',0.8,false,0.9},{2.9,2.95,'Anger1Shout1',0.8,false,0.7},{2.95,3.05,'Anger1Shout1',0.8,false,0.5},{3.05,3.1,'Anger1Shout1',0.8,false,0.4},{3.1,3.2,'Anger1Smile1',0.8},{3.2,3.25,'Anger1Shout1',0.8,false,0.3},{3.25,3.4,'Anger1Smile1',0.8},{3.4,4.11,'Anger1Normal1',1}}},
 {id='S20',name='GOKU YAN ACI - sessiz, sakin (diger karakter yerine; eski L6 Gomah sesi, kaldirildi)',t=65.66,d=4.01,ref={81.41,85.42},body='calm',anim={clip='ot23',from=2.6,to=3},
  cam={aim='head',az={60,50},el=-4,dist={140,120},fov=32},
  face={{0,4.21,'Anger1Normal1',1}}},
 {id='S21',name='SSJ3 YUZ YAKIN - sakin, konusma basliyor (L7)',t=69.67,d=2.75,ref={85.42,88.17},body='calm',anim={clip='ot23',from=2.7,to=3.08},
  cam={aim='eye',az=0,el=-4,dist={70,60},fov=26,off={8.2,0,4.1}},
  face={{0,2,'Anger1Normal1',1},{2,2.05,'Anger1Smile1',0.8},{2.05,2.1,'Anger1Shout1',0.8,false,0.5},{2.1,2.15,'Anger1Shout1',0.8,false,0.9},{2.15,2.2,'Anger1Shout1',0.8,false,0.6},{2.2,2.3,'Anger1Smile1',0.8},{2.3,2.35,'Anger1Shout1',0.8,false,0.4},{2.35,2.4,'Anger1Shout1',0.8,false,0.7},{2.4,2.45,'Anger1Shout1',0.8,false,0.3},{2.45,2.6,'Anger1Smile1',0.8},{2.6,2.65,'Anger1Shout1',0.8,false,0.4},{2.65,2.95,'Anger1Smile1',0.8}}},
 {id='S22',name='AGIZ ALTTAN - KONUSMA (L7 "Super Saiyan 3")',t=72.42,d=2.46,ref={88.17,90.63},body='calm',anim={clip='ot23',from=2.8,to=3.08},
  cam={aim='eye',az=0,el=-5,dist={90,75},fov=32},
  face={{0,0.25,'Anger1Smile1',0.8},{0.25,0.3,'Anger1Shout1',0.8,false,0.7},{0.3,0.35,'Anger1Shout1',0.8,false,0.8},{0.35,0.4,'Anger1Shout1',0.8,false,0.7},{0.4,0.5,'Anger1Shout1',0.8,false,0.6},{0.5,0.55,'Anger1Shout1',0.8,false,0.4},{0.55,0.6,'Anger1Shout1',0.8,false,0.3},{0.6,0.8,'Anger1Smile1',0.8},{0.8,0.85,'Anger1Shout1',0.8,false,0.3},{0.85,0.9,'Anger1Smile1',0.8},{0.9,0.95,'Anger1Shout1',0.8,false,0.3},{0.95,1,'Anger1Shout1',0.8,false,0.8},{1,1.1,'Anger1Shout1',0.8,false,0.7},{1.1,1.15,'Anger1Shout1',0.8,false,0.5},{1.15,1.2,'Anger1Smile1',0.8},{1.2,1.25,'Anger1Shout1',0.8,false,0.3},{1.25,1.45,'Anger1Smile1',0.8},{1.45,1.5,'Anger1Shout1',0.8},{1.5,1.55,'Anger1Shout1',0.8,false,0.9},{1.55,1.6,'Anger1Shout1',0.8,false,0.6},{1.6,1.7,'Anger1Shout1',0.8,false,0.5},{1.7,1.75,'Anger1Shout1',0.8,false,0.3},{1.75,1.85,'Anger1Shout1',0.8,false,0.5},{1.85,1.95,'Anger1Shout1',0.8,false,0.7},{1.95,2,'Anger1Shout1',0.8,false,0.4},{2,2.05,'Anger1Shout1',0.8,false,0.6},{2.05,2.1,'Anger1Shout1',0.8,false,0.5},{2.1,2.15,'Anger1Shout1',0.8,false,0.4},{2.15,2.2,'Anger1Shout1',0.8,false,0.3},{2.2,2.66,'Anger1Smile1',0.8}}},
 {id='S23',name='GOKU GOVDE - guc yukseliyor (diger karakter yerine)',t=74.88,d=1.21,ref={90.63,91.84},body='strain',anim={clip='ss3body',from=24,to=24.5},
  cam={aim='head',az=0,el=-3,dist={140,125},fov=32},
  face={{0,0.05,'Anger1Smile1',0.8},{0.05,1.41,'Anger2Clench3',0.8}}},
 {id='S24',name='SSJ3 GUC TOPLAMA - konusma ("...")',t=76.09,d=2.86,ref={91.84,94.7},body='strain',anim={clip='ss3body',from=24.5,to=26.2},
  cam={aim='chest',az=-30,el=0,dist={160,140},fov=36},
  face={{0,0.65,'Anger2Clench3',0.8},{0.65,0.7,'Anger2Shout3',1,true,0.2},{0.7,0.75,'Anger2Shout3',1,true,0.3},{0.75,1.05,'Anger2Shout3',1,true,0.4},{1.05,1.1,'Anger2Shout3',1,true,0.3},{1.1,1.3,'Anger2Clench3',0.8},{1.3,1.35,'Anger2Shout3',1,true,0.2},{1.35,1.45,'Anger2Shout3',1,true,0.3},{1.45,1.8,'Anger2Clench3',0.8},{1.8,1.85,'Anger2Shout3',1,true,0.2},{1.85,1.9,'Anger2Shout3',1,true,0.3},{1.9,1.95,'Anger2Shout3',1,true,0.4},{1.95,2.25,'Anger2Shout3',1,true,0.5},{2.25,2.35,'Anger2Shout3',1,true,0.6},{2.35,2.4,'Anger2Shout3',1,true,0.5},{2.4,2.45,'Anger2Shout3',1,true,0.6},{2.45,3.06,'Anger2Shout3',1,true,0.5}}},
 {id='S24b',name='SSJ4 DONUSUMU BASLAR - sarsinti, ciglik',t=78.95,d=0.85,ref={94.7,95.55},body='strain',anim={clip='ss3body',from=26.2,to=26.5},
  cam={aim='chest',az=-30,el=0,dist={150,140},fov=36,shake=0.8},
  face={{0,0.1,'Anger2Shout3',1,true,0.5},{0.1,0.65,'Anger2Shout3',1,true,0.6},{0.65,0.7,'Anger3Shout3',1,true,0.7},{0.7,1.05,'Anger2Shout3',1,true,0.6}}},
 {id='S25',name='GOKU AURA + mor parlama (diger karakter yerine; ciglik surer)',t=79.8,d=4.93,ref={95.55,100.475},body='strain',anim={clip='ss3body',from=26.5,to=27},
  cam={aim='chest',az={-110,-100},el=10,dist={650,480},fov=34,shake=0.4},
  face={{0,0.75,'Anger2Shout3',1,true,0.5},{0.75,0.8,'Anger2Shout3',1,true,0.4},{0.8,1.25,'Anger2Shout3',1,true,0.5},{1.25,1.85,'Anger2Shout3',1,true,0.4},{1.85,1.9,'Anger2Shout3',1,true,0.3},{1.9,2.05,'Anger2Shout3',1,true,0.4},{2.05,2.1,'Anger2Shout3',1,true,0.5},{2.1,2.15,'Anger2Shout3',1,true,0.4},{2.15,2.75,'Anger2Shout3',1,true,0.5},{2.75,3.35,'Anger2Shout3',1,true,0.6},{3.35,3.4,'Anger3Shout3',1,true,0.7},{3.4,3.45,'Anger2Shout3',1,true,0.6},{3.45,3.5,'Anger3Shout3',1,true,0.7},{3.5,3.7,'Anger2Shout3',1,true,0.6},{3.7,3.75,'Anger3Shout3',1,true,0.7},{3.75,3.85,'Anger2Shout3',1,true,0.6},{3.85,3.9,'Anger3Shout3',1,true,0.7},{3.9,3.95,'Anger2Shout3',1,true,0.6},{3.95,4,'Anger3Shout3',1,true,0.7},{4,4.05,'Anger2Shout3',1,true,0.6},{4.05,4.1,'Anger3Shout3',1,true,0.7},{4.1,4.35,'Anger2Shout3',1,true,0.6},{4.35,5.13,'Anger2Shout3',1,true,0.5}}},
 {id='S26',name='MAVI YILDIRIM TAM BOY + mor parlama',t=84.73,d=4.38,ref={100.475,104.855},body='strain',anim={clip='ss3body',from=27,to=29},
  cam={aim='chest',az=10,el=-6,dist={450,420},fov=38,shake=0.35},
  face={{0,1.8,'Anger2Shout3',1,true,0.5},{1.8,1.95,'Anger2Shout3',1,true,0.6},{1.95,2.1,'Anger3Shout3',1,true,0.7},{2.1,2.25,'Anger2Shout3',1,true,0.6},{2.25,3.5,'Anger3Shout3',1,true,0.7},{3.5,4.1,'Anger2Shout3',1,true,0.6},{4.1,4.25,'Anger2Shout3',1,true,0.5},{4.25,4.58,'Anger2Shout3',1,true,0.4}}},
 {id='S27',name='GOKU AURA + yildirim (diger karakter yerine)',t=89.11,d=2.46,ref={104.855,107.316},body='strain',anim={clip='ss3body',from=29,to=29.3},
  cam={aim='chest',az={-150,-140},el=12,dist={560,420},fov=34,shake=0.4},
  face={{0,0.15,'Anger2Shout3',1,true,0.5},{0.15,0.4,'Anger2Shout3',1,true,0.6},{0.4,0.45,'Anger3Shout3',1,true,0.7},{0.45,0.6,'Anger2Shout3',1,true,0.6},{0.6,1,'Anger3Shout3',1,true,0.7},{1,2.15,'Anger3Shout3',1,true,0.8},{2.15,2.66,'Anger3Shout3',1,true,0.7}}},
 {id='S28',name='YUZ + YILDIRIM',t=91.57,d=2.68,ref={107.316,110},body='strain',anim={clip='ss3body',from=11,to=11.7},
  cam={aim='eye',az=-18,el=-3,dist={62,54},fov=26,shake=0.2,off={8.2,0,4.1}},
  face={{0,0.05,'Anger3Shout3',1,true,0.7},{0.05,0.3,'Anger3Shout3',1,true,0.8},{0.3,0.35,'Anger3Shout3',1,true,0.7},{0.35,0.85,'Anger3Shout3',1,true,0.8},{0.85,1.05,'Anger3Shout3',1,true,0.9},{1.05,1.6,'Anger3Shout3',1,true,0.8},{1.6,1.7,'Anger3Shout3',1,true,0.7},{1.7,2.25,'Anger3Shout3',1,true,0.8},{2.25,2.45,'Anger3Shout3',1,true,0.9},{2.45,2.88,'Anger3Shout3',1,true,1}}},
 {id='S29',name='YILDIRIM - govde yakin',t=94.25,d=2,ref={110,112},body='strain',anim={clip='ss3body',from=29.3,to=30},
  cam={aim='chest',az=-25,el=0,dist={120,100},fov=40,shake=0.6},
  face={{0,0.25,'Anger3Shout3',1,true,1},{0.25,0.4,'Anger3Shout3',1,true,0.9},{0.4,0.65,'Anger3Shout3',1,true,0.8},{0.65,0.95,'Anger3Shout3',1,true,0.7},{0.95,1.25,'Anger2Shout3',1,true,0.6},{1.25,1.4,'Anger3Shout3',1,true,0.7},{1.4,1.95,'Anger3Shout3',1,true,0.8},{1.95,2.2,'Anger3Shout3',1,true,0.7}}},
 {id='S30',name='GOZ RENGI yesil -> kirmizi -> pembe',t=96.25,d=3,ref={112,115},body='strain',anim={clip='ss3body',from=11.7,to=12.4},
  cam={aim='eye',az=0,el=-4,dist={48,40},fov=24,off={8.2,0,4.1}},
  face={{0,0.05,'Anger3Shout3',1,true,0.7},{0.05,0.2,'Anger2Shout3',1,true,0.6},{0.2,0.25,'Anger2Shout3',1,true,0.5},{0.25,0.4,'Anger2Shout3',1,true,0.4},{0.4,0.45,'Anger2Clench3',0.8},{0.45,0.5,'Anger2Shout3',1,true,0.3},{0.5,0.55,'Anger2Shout3',1,true,0.4},{0.55,0.6,'Anger2Shout3',1,true,0.6},{0.6,0.7,'Anger3Shout3',1,true,0.7},{0.7,1.65,'Anger3Shout3',1,true,0.8},{1.65,2.05,'Anger3Shout3',1,true,0.7},{2.05,2.3,'Anger2Shout3',1,true,0.6},{2.3,2.65,'Anger3Shout3',1,true,0.7},{2.65,2.95,'Anger3Shout3',1,true,0.8},{2.95,3.2,'Anger3Shout3',1,true,0.7}}},
 {id='S31',name='YUZ CIGLIK + yildirim',t=99.25,d=1.87,ref={115,116.87},body='strain',anim={clip='ss3body',from=30,to=30.8},
  cam={aim='head',az=-20,el=-4,dist={75,68},fov=32,shake=0.5},
  face={{0,0.15,'Anger3Shout3',1,true,0.8},{0.15,0.4,'Anger3Shout3',1,true,0.9},{0.4,0.6,'Anger3Shout3',1,true,1},{0.6,0.65,'Anger3Shout3',1,true,0.9},{0.65,0.7,'Anger3Shout3',1,true,0.8},{0.7,0.75,'Anger3Shout3',1,true,0.7},{0.75,0.8,'Anger2Shout3',1,true,0.5},{0.8,0.95,'Anger2Shout3',1,true,0.4},{0.95,1,'Anger2Shout3',1,true,0.5},{1,1.1,'Anger2Shout3',1,true,0.6},{1.1,1.2,'Anger3Shout3',1,true,0.7},{1.2,1.35,'Anger3Shout3',1,true,0.8},{1.35,1.8,'Anger3Shout3',1,true,0.9},{1.8,2.07,'Anger3Shout3',1,true,0.8}}},
 {id='S32',name='UZAK TAM BOY',t=101.12,d=1.5,ref={116.87,118.37},body='strain',anim={clip='ss3body',from=30.8,to=31},
  cam={aim='chest',az=0,el=4,dist=1500,fov=34},
  face={{0,0.35,'Anger3Shout3',1,true,0.8},{0.35,0.9,'Anger3Shout3',1,true,0.7},{0.9,0.95,'Anger2Shout3',1,true,0.6},{0.95,1.05,'Anger2Shout3',1,true,0.5},{1.05,1.15,'Anger2Shout3',1,true,0.4},{1.15,1.2,'Anger2Shout3',1,true,0.3},{1.2,1.7,'Anger2Clench3',0.8}}},
 {id='S33',name='AURA + yildirim perdesi (alev yok)',t=102.62,d=5.8,ref={118.37,124.17},body='strain',anim={clip='ss3body',from=17,to=19},
  cam={aim='chest',az={-20,-12},el=5,dist={1400,1150},fov=34,shake=0.5},
  face={{0,0.25,'Anger2Clench3',0.8},{0.25,0.3,'Anger2Shout3',1,true,0.2},{0.3,0.35,'Anger2Shout3',1,true,0.3},{0.35,0.4,'Anger2Shout3',1,true,0.4},{0.4,0.45,'Anger2Shout3',1,true,0.6},{0.45,0.5,'Anger3Shout3',1,true,0.7},{0.5,0.6,'Anger3Shout3',1,true,0.8},{0.6,1.05,'Anger3Shout3',1,true,0.9},{1.05,1.5,'Anger3Shout3',1,true,0.8},{1.5,1.6,'Anger3Shout3',1,true,0.9},{1.6,1.65,'Anger3Shout3',1,true,0.8},{1.65,1.7,'Anger3Shout3',1,true,0.9},{1.7,1.9,'Anger3Shout3',1,true,0.8},{1.9,2.3,'Anger3Shout3',1,true,0.7},{2.3,2.4,'Anger2Shout3',1,true,0.6},{2.4,2.55,'Anger2Shout3',1,true,0.5},{2.55,3.05,'Anger2Shout3',1,true,0.4},{3.05,3.15,'Anger2Shout3',1,true,0.3},{3.15,3.5,'Anger2Shout3',1,true,0.4},{3.5,3.6,'Anger2Shout3',1,true,0.5},{3.6,4.15,'Anger2Shout3',1,true,0.6},{4.15,4.35,'Anger3Shout3',1,true,0.7},{4.35,4.4,'Anger2Shout3',1,true,0.6},{4.4,4.8,'Anger3Shout3',1,true,0.7},{4.8,4.85,'Anger3Shout3',1,true,0.8},{4.85,5.1,'Anger3Shout3',1,true,0.7},{5.1,5.2,'Anger3Shout3',1,true,0.8},{5.2,5.7,'Anger3Shout3',1,true,0.9},{5.7,6,'Anger3Shout3',1,true,0.8}}},
 {id='S34',name='GOKTEN ISIK SUTUNU + beyaz parlama',t=108.42,d=4.92,ref={124.17,129.087},body='strain',anim={clip='ss3body',from=19,to=21},
  cam={aim='chest',az=0,el=-12,dist=2000,fov=42,shake=0.4},
  face={{0,0.05,'Anger3Shout3',1,true,0.8},{0.05,0.1,'Anger3Shout3',1,true,0.9},{0.1,0.15,'Anger3Shout3',1,true,0.8},{0.15,0.3,'Anger3Shout3',1,true,0.7},{0.3,0.35,'Anger3Shout3',1,true,0.8},{0.35,0.45,'Anger3Shout3',1,true,0.7},{0.45,0.5,'Anger3Shout3',1,true,0.8},{0.5,1,'Anger3Shout3',1,true,0.7},{1,1.2,'Anger2Shout3',1,true,0.6},{1.2,1.3,'Anger2Shout3',1,true,0.5},{1.3,1.35,'Anger2Shout3',1,true,0.6},{1.35,1.4,'Anger3Shout3',1,true,0.7},{1.4,3.25,'Anger3Shout3',1,true,0.8},{3.25,3.65,'Anger3Shout3',1,true,0.7},{3.65,3.75,'Anger3Shout3',1,true,0.8},{3.75,4.25,'Anger3Shout3',1,true,0.7},{4.25,4.6,'Anger2Shout3',1,true,0.6},{4.6,4.65,'Anger2Shout3',1,true,0.5},{4.65,4.7,'Anger2Shout3',1,true,0.4},{4.7,5.12,'Anger2Clench3',0.8}}},
 {id='S36',name='DORUK - sutun, beyaza gidis (ciglik bitti)',t=113.34,d=0.77,ref={136.2,136.97},body='strain',anim={clip='ss3body',from=22,to=23},
  cam={aim='chest',az={-60,-70},el=-15,dist={500,350},fov=42,shake=1.2},
  face={{0,0.75,'Anger2Clench3',0.8},{0.75,0.97,'Anger2Clench3',1}}},
 {id='S37',name='BEYAZ EKRAN (SSJ4)',t=114.11,d=1.03,ref={136.97,138},body='calm',anim={clip='ss3body',from=0.5,to=1.5},
  cam={aim='chest',az=0,el=10,dist=600,fov=40},
  face={{0,1.23,'Anger1Normal1',1}}},
 {id='S41',name='SSJ4 KAPANIS - sirt + sac (sagdan sola)',t=115.14,d=2.5,ref={143,145.5},body='calm',anim={clip='ss3body',from=3.6,to=5.6},
  cam={aim='chest',az={130,165},el={12,18},dist={250,230},fov=38,track=false},
  face={{0,2.7,'Anger1Normal1',1}}},
 {id='S44',name='SSJ4 KAPANIS - gozler yakin (soldan saga)',t=117.64,d=2,ref={145.5,147.5},body='calm',anim={clip='ss3body',from=5.6,to=7},
  cam={aim='eye',az={-40,-8},el=-3,dist={60,50},fov=24,off={8.2,0,4.1},track=false},
  face={{0,2.2,'Anger1Normal1',1}}},
 {id='S43',name='SSJ4 KAPANIS - kuyruk (sagdan sola)',t=119.64,d=2,ref={147.5,149.5},body='calm',anim={clip='ss3body',from=7,to=8.4},
  cam={aim='pelvis',az={205,240},el={4,8},dist={190,175},fov=38,track=false},
  face={{0,2.2,'Anger1Normal1',1}}},
 {id='S45',name='SSJ4 KAPANIS - govde yakindan -> tam boy',t=121.64,d=3.5,ref={149.5,153},body='calm',anim={clip='ss3body',from=8.4,to=10.5},
  cam={aim='chest',az={0,0},el={0,4},dist={70,430},fov={40,38},track=false},
  face={{0,3.7,'Anger1Normal1',1}}},
}
-- form switches (our real form meshes, main.lua applyForm): the scene's own aura / aura sound follow automatically
-- no aura while Goku is still Base (scene seconds from, to)
-- job 2797: the scene is these video pieces back to back (scene second = video second minus the removed parts)
D.TIMEMAP={{0,4.17},{8.09,45.3},{51.13,71.5},{77.5,129.087},{136.2,138},{143,153}}
-- job 2797: of D.MUTED, these ranges carry Goku's own scream from the next Goku-only seconds instead of silence (his mouth may move)
D.BRIDGED={{95.55,100.475},{104.855,107.316}}
-- video seconds where another character is on screen: the voice track is silent there (job 2770 v2, strict rule)
D.MUTED={{4.17,8.09},{81.41,85.42},{90.63,91.84},{95.55,100.475},{104.855,107.316},{129.087,136.97}}
-- Goku's spoken lines (scene seconds; job 2770 v2: each checked on the video - Goku's face on screen, mouth moving; the old L6 was
--  Gomah's and is gone): the camera is on his face / mouth and the face rows flap the mouth through them
D.LINES={{14.33,16.38,'L1'},{18.88,20.03,'L2'},{21.68,23.33,'L3'},{24.98,25.93,'L4'},{62.9,65.1,'L5'},{71.7,74.88,'L7'}}
D.AURA_OFF={{0,9.88}}
D.FORMS={{t=0,form='Base'},{t=9.88,form='SSJ'},{t=17.58,form='SSJ2'},{t=43.75,form='SSJ3'},{t=114.34,form='SSJ4'}}
-- eye colour: the iris material slot (..EYE001) of the current mesh takes the eye material of form 'mi' as a dynamic instance and its
--  EyeColor / EyeColor2 move through 'colors' (linear RGB); if the material has no such parameters the slot simply switches at row start.
D.EYES={{t=1.0,d=1.6,mi='SSJ',colors={{.02,.02,.02},{.05,.75,.62}}},
 {t=96.65,d=2.2,mi='SSJ4',colors={{.05,.75,.62},{1.0,.22,.08},{1.0,.35,.62}}}}
-- screen flashes / fades: {t, from alpha, to alpha, seconds, colour, hold}
local W={1,1,1};local GOLD={1,.95,.7};local PURP={.65,.25,1};local BLK={0,0,0}
D.FADES={{0,1,0,0.45,BLK},{9.08,0.5,0,0.25,W},{9.88,0.6,0,0.35,GOLD},{17.58,0.55,0,0.3,W},{21.08,0.4,0,0.25,{.6,.85,1}},{27.08,0.4,0,0.25,{.6,.85,1}},{36.08,0.6,0,0.35,W},{39.08,0.45,0,0.3,{.6,.85,1}},{43.75,0.6,0,0.3,W},{50.31,0.6,0,0.3,GOLD},{51.25,0.7,0,0.35,W},{55.45,0,0.9,0.15,W,true},{55.7,0.9,0,0.3,W},{81.25,0.5,0,0.3,PURP},{87.25,0.5,0,0.3,PURP},{112.15,0,0.9,0.15,W,true},{112.4,0.9,0,0.35,W},{113.34,0,1,0.6,W,true},{114.14,1,1,0.1,W,true},{115.14,1,0,0.6,W}}
-- flat background sphere around Goku (the anime's yellow close-up backgrounds; the white of the reveal). Needs GokuSSJ3Audio_P's
--  SM_SS3Backdrop; missing -> no background, the world stays visible.
local YEL={R=1.6,G=1.45,B=.75,A=1};local WHT={R=3,G=3,B=3,A=1}
D.BACKDROP={{30.08,36.08,YEL},{41.38,47.25,YEL},{69.25,80.25,YEL},{91.25,101.25,YEL}}
-- Niagara systems of the game's FX packs (the same ones the SSJ3 scene / blast FX menu use)
D.NS={thunder='/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Thunder.NS_Thunder',spark='/Game/ImpactParticlesVol1/VFX/NS_ElectricitySpark.NS_ElectricitySpark',
 bigLightning='/Game/Lightning_Atack_VFX/Niagara/NS_Lightning_Aura.NS_Lightning_Aura',clap='/Game/ExplosionEffect/Niagara/THUNDERCLAP.THUNDERCLAP',kod='/Game/ExplosionEffect/Niagara/KODTHUNDER.KODTHUNDER',
 rays='/Game/ImpactParticlesVol1/VFX/NS_SparklesBurst.NS_SparklesBurst',transform='/Game/ExplosionVFX/Niagara/NS_ExplosionTransform.NS_ExplosionTransform',
 auraBurst='/Game/ExplosionVFX/Niagara/NS_ExplosionAura.NS_ExplosionAura',groundWave='/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Ground_ShockWave.NS_Ground_ShockWave',
 shock='/Game/Shockwaves/FX/NS_ShockWave_01.NS_ShockWave_01',smoke='/Game/Fantasy_Smoke_VFX/Effects/NS_Smoke_Sphere.NS_Smoke_Sphere',air='/Game/BigExplosions/Niagara/NS_Air_1.NS_Air_1',
 bigBoom='/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Explosions/NS_General_L_Ex_01.NS_General_L_Ex_01',boom='/Game/ImpactParticlesVol1/VFX/NS_BoomImpact.NS_BoomImpact',
 fire='/Game/ImpactParticlesVol1/VFX/NS_FireExplosion2.NS_FireExplosion2',sun='/Game/ExplosionEffect/Niagara/NS_sUN_Explosion05.NS_sUN_Explosion05',
 pillar='/Game/Ultimate_VFX/AOE_Abilities/MagicAEO/Niagara/Holy/NS_HolyAEO.NS_HolyAEO',lightningAoe='/Game/Ultimate_VFX/AOE_Abilities/MagicAEO_Optimal/Niagara/Lightning/NS_LightningAEO.NS_LightningAEO'}
local GOLDC={4,3.2,.8};local BLUE={.6,1.6,4};local RED={4,.6,.25};local DUST={1.2,.25,.12};local WHITE={4,4,4};local VIOLET={2.2,.6,4}
-- FX events. kind: ns (one system; at = body | ground | ring with n copies at radius r), strikes (lightning around Goku every 'every' s
--  between t and t2, rmin-rmax cm away), sparks (small bursts on the body), debris (physics rocks), crater (small voxel cuts in a ring,
--  only while KAME > YIKIM is on), column (a tall stack of systems from the sky down onto Goku),
--  pillar (job 2780: rises from the ground between t and t2, thin blue-violet c0 / s0 -> thick yellow-white c1 / s1, n levels step cm apart).
D.FX={
 {t=4.17,t2=9.88,kind='sparks',key='spark',every=.6,every2=.15,color=GOLDC,scale=.4,scale2=1.0},
 {t=9.88,kind='ns',key='transform',at='body',z=90,scale=1.2,color=GOLDC},
 {t=10.08,kind='ns',key='auraBurst',at='body',z=80,scale=1.4,color=GOLDC},
 {t=10.13,kind='ns',key='smoke',at='ring',n=6,r=420,scale=1.2,color=DUST},
 {t=21.08,kind='ns',key='bigLightning',at='body',z=100,scale=1.3,color=BLUE,life=1.2},{t=27.08,kind='ns',key='bigLightning',at='body',z=100,scale=1.3,color=BLUE,life=1.2},
 {t=30.08,t2=36.08,kind='sparks',key='spark',every=.4,color=BLUE,scale=.6},
 {t=36.08,kind='ns',key='auraBurst',at='body',z=100,scale=2.0,color=GOLDC},{t=36.48,t2=41.38,kind='strikes',key='thunder',every=.22,rmin=300,rmax=1500,color=BLUE,scale=1.6},
 {t=38.08,kind='ns',key='shock',at='ground',scale=3,color=GOLDC},{t=40.08,kind='ns',key='smoke',at='ring',n=10,r=700,scale=2.2,color=DUST},
 {t=40.08,kind='ns',key='air',at='ring',n=4,r=500,scale=1.5,color=DUST},{t=40.08,kind='crater',n=8,r=650,size=180},
 {t=43.75,kind='ns',key='transform',at='body',z=100,scale=1.5,color=GOLDC},{t=41.38,t2=50.25,kind='sparks',key='spark',every=.35,color=BLUE,scale=.7},
 {t=46.68,t2=50.31,kind='strikes',key='thunder',every=.2,rmin=200,rmax=700,color=BLUE,scale=1.4},
 {t=50.35,kind='ns',key='transform',at='body',z=100,scale=1.4,color=WHITE},
 {t=51.25,kind='ns',key='bigBoom',at='body',z=50,scale=1.6,color=WHITE},{t=51.35,kind='ns',key='shock',at='ground',scale=3,color=WHITE},
 {t=51.25,kind='debris',n=22,r=250,speed=2600,up=1800},{t=51.25,kind='crater',n=10,r=500,size=220},{t=51.35,kind='ns',key='smoke',at='ring',n=8,r=450,scale=1.6,color=DUST},
 {t=55.75,t2=61.75,kind='sparks',key='spark',every=.5,color=BLUE,scale=.7},{t=59.75,t2=61.75,kind='strikes',key='thunder',every=.35,rmin=250,rmax=800,color=BLUE,scale=1.3},
 {t=69.25,t2=80.25,kind='sparks',key='spark',every=.35,color=BLUE,scale=.8},
 {t=84.25,kind='ns',key='bigLightning',at='body',z=100,scale=1.6,color=BLUE,life=5},{t=84.25,t2=89.25,kind='strikes',key='thunder',every=.3,rmin=200,rmax=700,color=BLUE,scale=1.4},
 {t=87.25,kind='ns',key='lightningAoe',at='ground',scale=2,color=VIOLET},
 {t=80.25,t2=91.25,kind='sparks',key='spark',every=.3,color=BLUE,scale=.8},{t=79.8,t2=84.65,kind='strikes',key='thunder',every=.3,rmin=200,rmax=700,color=BLUE,scale=1.4},{t=89.05,t2=91.55,kind='strikes',key='thunder',every=.3,rmin=200,rmax=700,color=VIOLET,scale=1.4},
 {t=41.38,t2=51.48,kind='pulse',keys={'auraBurst'},at='body',z=90,tilt=40,every=.8,scale=1.2,color=GOLDC,life=2.5},{t=78.95,t2=114.14,kind='pulse',keys={'auraBurst'},at='body',z=90,tilt=40,every=.8,scale=1.3,color=GOLDC,life=2.5},
 {t=91.25,t2=101.25,kind='sparks',key='spark',every=.3,color=BLUE,scale=.8},
 {t=105.25,t2=108.25,kind='strikes',key='thunder',every=.12,rmin=500,rmax=900,color=BLUE,scale=2.0},
 {t=109.25,t2=111.05,kind='pillar',key='pillar',n=8,step=1100,every=.1,s0=2.6,s1=12,c0={1.3,.55,4},c1={4,3.5,2.2},life=3.5},{t=111.05,kind='ns',key='kod',at='body',z=100,scale=2,color=WHITE},
 {t=112.25,kind='ns',key='transform',at='body',z=100,scale=3,color=WHITE},{t=112.25,kind='crater',n=6,r=350,size=200},
 {t=111.05,t2=114.14,kind='pillar',key='pillar',n=8,step=1100,every=.15,s0=12,s1=16,c0={4,3.5,2.2},c1={4,4,3.6},life=3.5},
 {t=111.05,t2=114.14,kind='strikes',key='thunder',every=.12,rmin=300,rmax=1000,color=BLUE,scale=2.0},{t=108.25,t2=114.14,kind='sparks',key='spark',every=.25,color=WHITE,scale=1.0},
 {t=113.34,kind='ns',key='auraBurst',at='body',z=100,scale=1.8,color=GOLDC},{t=113.54,kind='ns',key='auraBurst',at='body',z=100,scale=2.6,color=WHITE},
 {t=114.64,kind='ns',key='kod',at='body',z=90,scale=1.4,color=RED},
}
-- sound cues: the first clip of 'clips' that is installed plays (2D). 'user:<Name>' = /Game/GokuSSJ4Cine/Audio/<Name> (the user's own files,
--  cooked into a later pack: drop a file with that name and it wins), 'voice:<variant>:<id>' = our DBSZ Goku voice set
--  (/Game/GokuWardrobe/Voice/<US|JP>/GV_..., variant 00 Base, 21 SSJ, 22 SSJ2, 23 SSJ3, 33 SSJ4), anything else = an asset path.
--  No audio is taken from the reference video.
-- job 2765 VOICE: the continuous Goku voice track (user's UVR vocal stem of the reference, HPF 70 Hz 12 dB/oct, laid ONE-TO-ONE on the
--  video clock (no stretch), other characters muted (2:10-2:17), -16 LUFS / -1 dBTP; pak ZZ_GokuSSJ4CineAudio_P). While it plays, the 'voice:' fallbacks of
--  D.SOUNDS are skipped (user slots and SFX stay). FILE = off -> no voice layer.
-- job 2780: vol 1.25 (the in-game test: the form aura loop covered it; the aura is also ducked while the scene runs)
D.VOICE={asset='/Game/GokuSSJ4Cine/Audio/V_GokuSes.V_GokuSes',lib='/Game/GokuSSJ4Cine/Runtime/GokuSSJ4CineAudioLibrary.GokuSSJ4CineAudioLibrary',
 vol=1.25,t0=0,FILE='Mods/GokuVisualPreview/ssj4_cine_voice.txt'}
D.SOUNDS={
 {t=0.2,slot='C01_Ruzgar',clips={'user:C01_Ruzgar'},vol=0.8},
 {t=1,slot='C02_GozParlama',clips={'user:C02_GozParlama'},vol=1},
 {t=4.17,slot='C03_Inleme',clips={'user:C03_Inleme','voice:00:0408'},vol=1},
 {t=4.17,slot='C04_GucToplama',clips={'user:C04_GucToplama','voice:00:0005'},vol=1},
 {t=9.08,slot='C06_Ciglik1',clips={'user:C06_Ciglik1','voice:21:0405'},vol=1},
 {t=9.88,slot='C05_SSJ',clips={'user:C05_SSJ'},vol=0.7},
 {t=10.08,slot='C07_AuraPatlama',clips={'user:C07_AuraPatlama'},vol=0.8},
 {t=17.58,slot='C08_SSJ2',clips={'user:C08_SSJ2','voice:22:0408'},vol=1},
 {t=33.08,slot='C09_Ciglik2',clips={'user:C09_Ciglik2','voice:22:0405'},vol=1},
 {t=36.08,slot='C10_Patlama1',clips={'user:C10_Patlama1','/Game/GokuDetonationAudio/Explosion_Shockwave.Explosion_Shockwave'},vol=0.8},
 {t=43.75,slot='C11_SSJ3',clips={'user:C11_SSJ3','voice:23:0004'},vol=1},
 {t=51.25,slot='C12_BeyazPatlama',clips={'user:C12_BeyazPatlama','/Game/GokuDetonationAudio/Explosion_Planet.Explosion_Planet'},vol=0.8},
 {t=76.25,slot='C13_Ciglik3',clips={'user:C13_Ciglik3','voice:23:0005'},vol=1},
 {t=84.25,slot='C14_Simsek',clips={'user:C14_Simsek','/Game/GokuShockAudio/ShockApproach.ShockApproach'},vol=0.7},
 {t=96.65,slot='C15_GozRengi',clips={'user:C15_GozRengi'},vol=1},
 {t=103.25,slot='C16_AtesKuresi',clips={'user:C16_AtesKuresi','voice:23:0004'},vol=1},
 {t=108.25,slot='C17_IsikSutunu',clips={'user:C17_IsikSutunu','/Game/GokuDetonationAudio/Explosion_Space.Explosion_Space'},vol=0.8},
}
-- no skip key (user 24.11 'hayir sahne devam etsin'): only the forced ends (pawn change, F2, map change, error) cut the scene short
-- END HOOK (user: the end of the anime scene - SSJ4 grabs the rock, climbs out, poses - is NOT made; a short animation of the user's
--  choice goes here later). clip = a CLIPS key or a full asset path, seconds = how long it plays, cam = a shot 'cam' table (nil = the last
--  shot's camera held). nil clip = the scene ends after the last shot and the game camera blends back.
D.END={clip=nil,from=0,seconds=0,cam=nil}
return D
