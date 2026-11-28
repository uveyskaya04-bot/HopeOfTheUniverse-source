-- Claude 2026-11-25 job 2923-2925 SSB_CINE data v3 (user test of v2 / job 2920; 2924 hair / eye fades; 2925 dither fades, form aura in the scene colours, SSB rings, S14 pull-back, scream tail): SSG -> SSB after Dragon Ball Super: Broly.
-- SCENE TIME = VIDEO TIME - 14.431 (the cut right after the rip; 43.169 s, 25 shots, every shot starts on a cut of the video; ref = video s).
-- v3: * FX: NO streak / burst / pillar systems any more (the white-yellow streaks of the test were the scene NS_ExplosionAura pulses + the
--       form aura transform layers). One calm body aura of the scene (D.SCENE_AURA: the game SpiritAura on Goku's mesh, recoloured
--       red -> gold (video 17.1) -> green (22.6) -> cyan (29.5) -> blue (36.45), bigger at the bursts); the form aura is off meanwhile
--       (fallback when SpiritAura is missing: the form aura in calm layers with the colour family of D.AURA_FAMILY).
--     * body clip v3: no gorilla hunch at video 26.4-29 (arched back, head up), the scream with fists at the waist (31.8-35.4), the SSB
--       burst with the arms open low; breathing + strain tremor baked over the whole clip ('vucut cok pasif').
--     * the MUI-like silver hair + brows of video 30.15-31.4 (D.HAIR: MUI hair / brow materials on those slots, then back) and two short
--       blue hair flickers at video 34.3 / 34.9 (SSB hair) - no form switch.
--     * audio v3: the filler scream over Broly's range (video 38.7-41.1) and the growl after it removed: after the SSB scream only music.
-- Goku keeps the player's costume. Off: Mods/GokuVisualPreview/ssb_cine.txt = off. ASCII only.
local D={VERSION=2925,LENGTH=43.169,T0=14.431,FILE='Mods/GokuVisualPreview/ssb_cine.txt',FROM='SSG',TO='SSB',KEEP_BURST=false}
local A='/Game/GokuSSBCine3/Animations/'
D.CLIPS={
 ssbBody={path=A..'ALS/SSB_Cine_Body.SSB_Cine_Body',len=43.169},   -- own keyed body clip, scene clock
 ssbF={path=A..'Flight/SSB_Cine_Body.SSB_Cine_Body',len=43.169},   -- the same clip on the flight skeleton
}
D.REQUIRED={'ssbBody'}
-- flight: every shot plays its own part of the flight copy (fl), same poses
D.FLIGHT={required={'ssbF'},strain='ssbF',strainFrom=0,strainTo=43.169,reveal='ssbF'}
D.AIM={eye={bone='head',fwd=9,side=3,up=11,h=168},mouth={bone='head',fwd=10,up=3,h=158},head={bone='head',up=6,h=165},
 chest={bone='spine_03',h=130},pelvis={bone='pelvis',h=100},feet={up=14,h=14},hand_r={bone='hand_r',h=110}}
D.SHOTS={
 {id='S01',name='GENIS - yirtik ustu firlatir, sonra genis durus',t=0,d=2.669,ref={14.431,17.1},body='own',fl={'ssbF',0,2.669},anim={clip='ssbBody',from=0,to=2.669},
  cam={aim='chest',az={-8,-4},el=2,dist={560,520},fov=34},
  face={{0,0.15,'Anger2Clench3',0.9},{0.15,0.25,'Anger2Shout3',1,true,0.2},{0.25,0.3,'Anger2Shout3',1,true,0.4},{0.3,0.35,'Anger2Shout3',1,true,0.5},{0.35,0.45,'Anger2Shout3',1,true,0.6},{0.45,0.55,'Anger3Shout3',1,true,0.7},{0.55,0.6,'Anger2Shout3',1,true,0.6},{0.6,0.65,'Anger2Shout3',1,true,0.5},{0.65,1.05,'Anger2Clench3',0.9},{1.05,1.2,'Anger2Shout3',1,true,0.2},{1.2,1.35,'Anger2Clench3',0.9},{1.35,1.5,'Anger2Shout3',1,true,0.2},{1.5,1.75,'Anger2Clench3',0.9},{1.75,2.25,'Anger2Shout3',1,true,0.2},{2.25,2.45,'Anger2Clench3',0.9},{2.45,2.6,'Anger2Shout3',1,true,0.2},{2.6,2.87,'Anger2Shout3',1,true,0.3}}},
 {id='S02',name='ALTIN AURA PATLAR - genis',t=2.669,d=0.793,ref={17.1,17.893},body='own',fl={'ssbF',2.669,3.462},anim={clip='ssbBody',from=2.669,to=3.462},
  cam={aim='chest',az=0,dist={520,500},el=3,fov=36,shake=0.6},
  face={{0,0.1,'Anger2Shout3',1,true,0.4},{0.1,0.2,'Anger2Shout3',1,true,0.5},{0.2,0.3,'Anger2Shout3',1,true,0.4},{0.3,0.4,'Anger2Shout3',1,true,0.3},{0.4,0.5,'Anger2Shout3',1,true,0.2},{0.5,0.99,'Anger2Clench3',0.9}}},
 {id='S03',name='YUZ COK YAKIN - kirmizi gozler, dis sikili (altin aura)',t=3.462,d=2.567,ref={17.893,20.46},body='own',fl={'ssbF',3.462,6.029},anim={clip='ssbBody',from=3.462,to=6.029},
  cam={aim='eye',az=0,dist={75,48},el=-4,fov=28,off={8.2,0,4.1},shake=0.5},
  face={{0,0.3,'Anger2Clench3',0.9},{0.3,1,'Anger2Shout3',1,true,0.2},{1,1.1,'Anger2Shout3',1,true,0.3},{1.1,1.2,'Anger2Shout3',1,true,0.4},{1.2,1.3,'Anger2Shout3',1,true,0.5},{1.3,1.7,'Anger2Shout3',1,true,0.4},{1.7,1.75,'Anger2Shout3',1,true,0.3},{1.75,2,'Anger2Clench3',0.9},{2,2.35,'Anger2Shout3',1,true,0.2},{2.35,2.77,'Anger2Shout3',1,true,0.3}}},
 {id='S04',name='UZAK GENIS - sari isik sutunu, yesile doner',t=6.029,d=3.522,ref={20.46,23.982},body='own',fl={'ssbF',6.029,9.551},anim={clip='ssbBody',from=6.029,to=9.551},
  cam={aim='chest',az={0,4},dist={1900,1700},el=6,fov=30,shake=0.5},
  face={{0,0.55,'Anger2Shout3',1,true,0.3},{0.55,0.85,'Anger2Clench3',0.9},{0.85,1.05,'Anger2Shout3',1,true,0.2},{1.05,1.15,'Anger2Shout3',1,true,0.3},{1.15,1.25,'Anger2Shout3',1,true,0.5},{1.25,1.7,'Anger2Shout3',1,true,0.6},{1.7,2.45,'Anger2Shout3',1,true,0.5},{2.45,2.55,'Anger2Shout3',1,true,0.6},{2.55,2.6,'Anger2Shout3',1,true,0.5},{2.6,2.65,'Anger2Shout3',1,true,0.6},{2.65,2.95,'Anger2Shout3',1,true,0.5},{2.95,3,'Anger2Shout3',1,true,0.4},{3,3.2,'Anger2Clench3',0.9},{3.2,3.4,'Anger2Shout3',1,true,0.2},{3.4,3.72,'Anger2Shout3',1,true,0.3}}},
 {id='S05',name='YAN YUZ YAKIN - camgobegi cizgiler',t=9.551,d=2.462,ref={23.982,26.444},body='own',fl={'ssbF',9.551,12.013},anim={clip='ssbBody',from=9.551,to=12.013},
  cam={aim='head',az={70,62},dist={95,85},el=0,fov=32,shake=0.35},
  face={{0,0.05,'Anger2Shout3',1,true,0.3},{0.05,0.35,'Anger2Shout3',1,true,0.2},{0.35,0.6,'Anger2Clench3',0.9},{0.6,0.7,'Anger2Shout3',1,true,0.2},{0.7,0.8,'Anger2Shout3',1,true,0.3},{0.8,1.25,'Anger2Shout3',1,true,0.4},{1.25,1.3,'Anger2Shout3',1,true,0.5},{1.3,1.35,'Anger2Shout3',1,true,0.4},{1.35,1.65,'Anger2Clench3',0.9},{1.65,1.75,'Anger2Shout3',1,true,0.2},{1.75,1.8,'Anger2Shout3',1,true,0.3},{1.8,1.85,'Anger2Shout3',1,true,0.4},{1.85,1.9,'Anger2Shout3',1,true,0.3},{1.9,2,'Anger2Shout3',1,true,0.4},{2,2.05,'Anger2Shout3',1,true,0.3},{2.05,2.3,'Anger2Clench3',0.9},{2.3,2.45,'Anger2Shout3',1,true,0.2},{2.45,2.66,'Anger2Clench3',0.9}}},
 {id='S06',name='GOVDE - enerji iter, yirtik ust',t=12.013,d=2.585,ref={26.444,29.029},body='own',fl={'ssbF',12.013,14.598},anim={clip='ssbBody',from=12.013,to=14.598},
  cam={aim='chest',az={-30,-24},el=35,dist={260,235},fov=36,shake=0.3},
  face={{0,0.2,'Anger2Clench3',0.9},{0.2,0.35,'Anger2Shout3',1,true,0.2},{0.35,0.5,'Anger2Shout3',1,true,0.3},{0.5,0.65,'Anger2Clench3',0.9},{0.65,0.8,'Anger2Shout3',1,true,0.2},{0.8,0.85,'Anger2Shout3',1,true,0.3},{0.85,1.05,'Anger2Shout3',1,true,0.4},{1.05,1.1,'Anger2Shout3',1,true,0.5},{1.1,1.2,'Anger2Shout3',1,true,0.4},{1.2,1.5,'Anger2Shout3',1,true,0.5},{1.5,1.95,'Anger2Shout3',1,true,0.4},{1.95,2.2,'Anger2Shout3',1,true,0.5},{2.2,2.35,'Anger2Shout3',1,true,0.6},{2.35,2.79,'Anger2Shout3',1,true,0.5}}},
 {id='S07',name='GOGUS YAKIN - camgobegi isik',t=14.598,d=0.501,ref={29.029,29.53},body='own',fl={'ssbF',14.598,15.099},anim={clip='ssbBody',from=14.598,to=15.099},
  cam={aim='chest',az=20,el=30,dist=150,fov=38,shake=0.5},
  face={{0,0.35,'Anger2Shout3',1,true,0.5},{0.35,0.7,'Anger2Shout3',1,true,0.4}}},
 {id='S08',name='GOGUS KARANLIK YAKIN',t=15.099,d=0.5,ref={29.53,30.03},body='own',fl={'ssbF',15.099,15.599},anim={clip='ssbBody',from=15.099,to=15.599},
  cam={aim='chest',az=0,el=-10,dist=75,fov=38,shake=0.25},
  face={{0,0.15,'Anger2Shout3',1,true,0.4},{0.15,0.25,'Anger2Shout3',1,true,0.3},{0.25,0.4,'Anger2Shout3',1,true,0.2},{0.4,0.7,'Anger2Clench3',0.9}}},
 {id='S09',name='BEYAZ FLAS - SSG yuz ciglik',t=15.599,d=1.21,ref={30.03,31.24},body='own',fl={'ssbF',15.599,16.809},anim={clip='ssbBody',from=15.599,to=16.809},
  cam={aim='eye',az=0,dist=60,el=-3,fov=26,off={8.2,0,4.1},shake=0.3},
  face={{0,0.1,'Anger2Clench3',0.9},{0.1,0.15,'Anger2Shout3',1,true,0.2},{0.15,0.2,'Anger2Clench3',0.9},{0.2,0.45,'Anger2Shout3',1,true,0.2},{0.45,0.6,'Anger2Shout3',1,true,0.3},{0.6,1.05,'Anger2Shout3',1,true,0.4},{1.05,1.41,'Anger2Shout3',1,true,0.3}}},
 {id='S10',name='YUZ YAN - ciglik',t=16.809,d=0.83,ref={31.24,32.07},body='own',fl={'ssbF',16.809,17.639},anim={clip='ssbBody',from=16.809,to=17.639},
  cam={aim='head',az=35,dist=110,el=-2,fov=32,shake=0.4},
  face={{0,0.15,'Anger2Shout3',1,true,0.3},{0.15,0.35,'Anger2Clench3',0.9},{0.35,0.45,'Anger2Shout3',1,true,0.2},{0.45,0.5,'Anger2Shout3',1,true,0.3},{0.5,0.6,'Anger2Shout3',1,true,0.4},{0.6,1.03,'Anger2Shout3',1,true,0.5}}},
 {id='S11',name='ON - yesil/sari aura, kabarciklar, ciglik',t=17.639,d=3.38,ref={32.07,35.45},body='own',fl={'ssbF',17.639,21.019},anim={clip='ssbBody',from=17.639,to=21.019},
  cam={aim='chest',az={0,3},el=-4,dist={260,230},fov=36,shake=0.2},
  face={{0,0.25,'Anger2Shout3',1,true,0.5},{0.25,0.5,'Anger2Shout3',1,true,0.4},{0.5,0.8,'Anger2Shout3',1,true,0.3},{0.8,1,'Anger2Shout3',1,true,0.2},{1,1.55,'Anger2Shout3',1,true,0.3},{1.55,1.8,'Anger2Clench3',0.9},{1.8,1.85,'Anger2Shout3',1,true,0.2},{1.85,1.9,'Anger2Shout3',1,true,0.3},{1.9,2,'Anger2Shout3',1,true,0.4},{2,2.05,'Anger2Shout3',1,true,0.5},{2.05,2.1,'Anger2Shout3',1,true,0.4},{2.1,3.05,'Anger2Shout3',1,true,0.5},{3.05,3.25,'Anger2Shout3',1,true,0.4},{3.25,3.3,'Anger2Shout3',1,true,0.3},{3.3,3.58,'Anger2Clench3',0.9}}},
 {id='S12',name='SSG YUZ COK YAKIN - kirmizi gozler',t=21.019,d=0.8,ref={35.45,36.25},body='own',fl={'ssbF',21.019,21.819},anim={clip='ssbBody',from=21.019,to=21.819},
  cam={aim='eye',az=0,dist=45,el=-3,fov=22,off={8.2,0,4.1},shake=0.5},
  face={{0,0.2,'Anger2Clench3',0.9},{0.2,0.3,'Anger2Shout3',1,true,0.2},{0.3,0.35,'Anger2Shout3',1,true,0.3},{0.35,0.55,'Anger2Shout3',1,true,0.4},{0.55,0.7,'Anger2Clench3',0.9},{0.7,0.75,'Anger2Shout3',1,true,0.2},{0.75,1,'Anger2Shout3',1,true,0.3}}},
 {id='S13',name='BEYAZ EKRAN - kirmizi goz (SSB burada)',t=21.819,d=0.45,ref={36.25,36.7},body='own',fl={'ssbF',21.819,22.269},anim={clip='ssbBody',from=21.819,to=22.269},
  cam={aim='eye',az=0,dist=50,el=-3,fov=22,off={8.2,0,4.1},shake=0.8},
  face={{0,0.05,'Anger2Shout3',1,true,0.3},{0.05,0.25,'Anger2Shout3',1,true,0.4},{0.25,0.65,'Anger2Clench3',0.9}}},
 {id='S14',name='SSB CIGLIK - yuz',t=22.269,d=0.55,ref={36.7,37.25},body='own',fl={'ssbF',22.269,22.819},anim={clip='ssbBody',from=22.269,to=22.819},
  cam={aim='chest',az=0,el=-3,dist={70,230},fov=36,shake=0.9},
  face={{0,0.1,'Anger2Clench3',0.9},{0.1,0.15,'Anger2Shout3',1,true,0.2},{0.15,0.2,'Anger2Shout3',1,true,0.3},{0.2,0.25,'Anger2Shout3',1,true,0.4},{0.25,0.3,'Anger2Shout3',1,true,0.5},{0.3,0.4,'Anger2Shout3',1,true,0.6},{0.4,0.45,'Anger3Shout3',1,true,0.7},{0.45,0.5,'Anger2Shout3',1,true,0.6},{0.5,0.75,'Anger3Shout3',1,true,0.7}}},
 {id='S15',name='UZAK PATLAMA - mavi halka, kar savrulur',t=22.819,d=1.455,ref={37.25,38.705},body='own',fl={'ssbF',22.819,24.274},anim={clip='ssbBody',from=22.819,to=24.274},
  cam={aim='chest',az=0,dist={2100,1900},el=10,fov=32,shake=0.9},
  face={{0,0.05,'Anger3Shout3',1,true,0.7},{0.05,0.1,'Anger3Shout3',1,true,0.8},{0.1,0.2,'Anger3Shout3',1,true,0.7},{0.2,0.35,'Anger2Shout3',1,true,0.6},{0.35,0.4,'Anger2Shout3',1,true,0.5},{0.4,0.5,'Anger2Shout3',1,true,0.4},{0.5,0.95,'Anger2Clench3',0.9},{0.95,1.66,'Anger2Shout3',1,true,0.2}}},
 {id='S16',name='UZAK MAVI SUTUN - baska aci (Broly yerine)',t=24.274,d=2.378,ref={38.705,41.083},body='own',fl={'ssbF',24.274,26.652},anim={clip='ssbBody',from=24.274,to=26.652},
  cam={aim='chest',az={40,34},dist={1700,1600},el=6,fov=32,shake=0.1},
  face={{0,0.05,'Anger2Shout3',1,true,0.2},{0.05,0.15,'Anger2Shout3',1,true,0.3},{0.15,0.55,'Anger2Shout3',1,true,0.2},{0.55,0.95,'Anger2Clench3',0.9},{0.95,2.35,'Anger2Shout3',1,true,0.2},{2.35,2.58,'Anger2Clench3',0.9}}},
 {id='S17',name='UZAK - mavi sutun yerden yukselir, kar ucar',t=26.652,d=5.505,ref={41.083,46.588},body='own',fl={'ssbF',26.652,32.157},anim={clip='ssbBody',from=26.652,to=32.157},
  cam={aim='chest',az={0,8},dist={2400,2000},el=8,fov=30,shake=0.1},
  face={{0,0.15,'Anger2Shout3',1,true,0.2},{0.15,3.6,'Anger2Clench3',0.9},{3.6,3.85,'Anger2Shout3',1,true,0.2},{3.85,5.15,'Anger2Clench3',0.9},{5.15,5.3,'Anger2Shout3',1,true,0.2},{5.3,5.5,'Anger2Clench3',0.9},{5.5,5.71,'Anger1Normal1',1}}},
 {id='S18',name='SSB ORTAYA CIKAR - aurada ayakta',t=32.157,d=3.462,ref={46.588,50.05},body='own',fl={'ssbF',32.157,35.619},anim={clip='ssbBody',from=32.157,to=35.619},
  cam={aim='chest',az={0,0},el={-6,-4},dist={400,360},fov=34},
  face={{0,3.66,'Anger1Normal1',1}}},
 {id='S19',name='YUZ YAKIN - sakin, kararli',t=35.619,d=2.002,ref={50.05,52.052},body='own',fl={'ssbF',35.619,37.621},anim={clip='ssbBody',from=35.619,to=37.621},
  cam={aim='eye',az=0,dist={70,58},el=-3,fov=26,off={8.2,0,4.1}},
  face={{0,2.2,'Anger1Normal1',1}}},
 {id='S20',name='GOZ COK YAKIN - sol goz',t=37.621,d=1.21,ref={52.052,53.262},body='own',fl={'ssbF',37.621,38.831},anim={clip='ssbBody',from=37.621,to=38.831},
  cam={aim='eye',az=-6,dist=34,el=-2,fov=20,off={8.2,-3.2,4.1}},
  face={{0,1.41,'Anger1Normal1',1}}},
 {id='S21',name='IKI GOZ COK YAKIN',t=38.831,d=1.042,ref={53.262,54.304},body='own',fl={'ssbF',38.831,39.873},anim={clip='ssbBody',from=38.831,to=39.873},
  cam={aim='eye',az=0,dist=45,el=-2,fov=22,off={8.2,0,4.1}},
  face={{0,1.24,'Anger1Normal1',1}}},
 {id='S22',name='GOKU KONUSUR - yuz (L1)',t=39.873,d=1.001,ref={54.304,55.305},body='own',fl={'ssbF',39.873,40.874},anim={clip='ssbBody',from=39.873,to=40.874},
  cam={aim='eye',az=0,dist={110,100},el=-4,fov=30},
  face={{0,0.25,'Anger1Normal1',1},{0.25,0.35,'Anger1Shout1',0.8,false,0.3},{0.35,0.4,'Anger1Shout1',0.8,false,0.4},{0.4,0.55,'Anger1Shout1',0.8,false,0.5},{0.55,0.65,'Anger1Shout1',0.8,false,0.6},{0.65,0.75,'Anger1Shout1',0.8,false,0.7},{0.75,0.85,'Anger1Shout1',0.8,false,0.6},{0.85,0.95,'Anger1Shout1',0.8,false,0.4},{0.95,1.2,'Anger1Shout1',0.8,false,0.5}}},
 {id='S23',name='ATILIS POZU - aura',t=40.874,d=0.835,ref={55.305,56.14},body='own',fl={'ssbF',40.874,41.709},anim={clip='ssbBody',from=40.874,to=41.709},
  cam={aim='chest',az={75,70},el=4,dist={520,480},fov=36},
  face={{0,0.05,'Anger1Shout1',0.8,false,0.5},{0.05,0.1,'Anger2Shout3',1,true,0.2},{0.1,1.03,'Anger2Clench3',0.9}}},
 {id='S24',name='BEYAZ FLAS',t=41.709,d=0.12,ref={56.14,56.26},body='own',fl={'ssbF',41.709,41.829},anim={clip='ssbBody',from=41.709,to=41.829},
  cam={aim='chest',az=70,el=4,dist=480,fov=36},
  face={{0,0.32,'Anger2Clench3',0.9}}},
 {id='S25',name='UZAK - comelip guc toplar (bitis pozu, yerinde)',t=41.829,d=1.34,ref={56.26,57.6},body='own',fl={'ssbF',41.829,43.169},anim={clip='ssbBody',from=41.829,to=43.169},
  cam={aim='chest',az={85,88},el=5,dist={900,860},fov=34},
  face={{0,1.54,'Anger2Clench3',0.9}}},
}
-- scene seconds: Broly's shot (S16) is the blue column from another angle; Goku's spoken line
D.MUTED={{24.274,26.652}}
D.BRIDGED={{24.274,26.652}}
D.LINES={{39.969,40.869,'L1'}}
D.AURA_OFF={}
D.FORMS={{t=0,form='SSG'},{t=22.019,form='SSB'}}
D.EYES={}
local W={1,1,1};local GOLD={1,.95,.7};local BLK={0,0,0}
-- {t, from alpha, to alpha, seconds, colour, hold}: only the original's whites (video 30.03 light, 36.2-36.62 the transform white, 56.14)
D.FADES={{0,1,0,0.4,BLK},{2.669,0.35,0,0.3,GOLD},{15.599,0,0.55,0.06,W,true},{15.719,0.55,0,0.25,W},{21.769,0,1,0.06,W,true},{22.189,1,0,0.3,W},{41.709,0,0.9,0.05,W,true},{41.829,0.9,0,0.3,W}}
D.BACKDROP={}
D.NS={shock='/Game/Shockwaves/FX/NS_ShockWave_01.NS_ShockWave_01'}
-- job 2925 (user: 'donusum aninda etrafa biraz efekt ... sarsilmayi ve dalgalanmayi temsil etsin'): only at the SSB change - three faint
--  blue shockwave rings (ground, body, ground at the far shot) + the shots' camera shake; still no streaks, bursts, pillars or sparks
local RING={.35,.7,1.6}
D.FX={{t=22.019,kind='ns',key='shock',at='ground',scale=2.0,color=RING,life=2},{t=22.269,kind='ns',key='shock',at='body',z=110,scale=1.3,color=RING,life=2},
 {t=22.819,kind='ns',key='shock',at='ground',scale=3.2,color=RING,life=2.5}}
local RED={1,.08,.1};local GOLDA={1,.68,.1};local GREEN={.25,1,.12};local CYAN={.12,.95,1};local BLUE={.08,.45,1}
-- {scene s, colour, ScaleAura}: the colour shifts of the original (0.4 s blends), bigger at the gold burst, the scream and the SSB burst
D.SCENE_AURA={path='/Game/DynamicAuraVFX2/Niagara/SkeletalMesh/SpiritAura.SpiritAura',bright=1.5,blend=.4,scale=2.2,dbsz=true,keys={
 {0,RED,1.8},{2.669,GOLDA,3.2},{3.462,GOLDA,2.4},{8.169,GREEN,2.6},{15.069,CYAN,2.8},{15.599,CYAN,3.2},{22.019,BLUE,3.8},{22.819,BLUE,3.2},
 {32.157,BLUE,2.2},{40.874,BLUE,2.8}}}
D.AURA_PHASE='idle' -- job 2925 (user: 'o renklere uygun bizim auralar da olsun'): our form aura stays on beside the scene aura, calm layers only
D.AURA_FAMILY={{0,'Vermilion'},{2.669,'Gold_A'},{8.169,'Gold_C'},{15.069,'Opal'},{22.019,'Appetite'}}
-- job 2924 (user: 'sac beyaz olunca gozler de beyaz olsun, daha smooth gecis'): cross-fades {t,t2,form,tags,fin,fout,on}, materials only, no form switch:
--  silver MUI hair + brows + eyes (video 29.95-31.75, in .5 / out .55 s), two soft blue hair pulses (34.22, 34.82), the SSB change through
--  silver: SSG hair -> silver into the white (35.88-36.2), the SSB hair starts silver under the white and fades to blue (36.45-37.38)
D.HAIR={{t=15.519,t2=17.319,form='MUI',tags={'HIR','EYB','EYE000','EYE001'},fin=.5,fout=.55,on='SSG'},
 {t=19.789,t2=20.089,form='SSB',tags={'HIR'},fin=.12,fout=.16,on='SSG'},{t=20.389,t2=20.689,form='SSB',tags={'HIR'},fin=.12,fout=.16,on='SSG'},
 {t=21.449,t2=22.019,form='MUI',tags={'HIR','EYB'},fin=.3,fout=0,on='SSG'},{t=22.019,t2=22.949,form='MUI',tags={'HIR','EYB'},fin=0,fout=.7,on='SSB'}}
-- one voice + music track (the video's own audio from 14.431, Broly removed); vol 1.0
D.VOICE={asset='/Game/GokuSSBCine4/Audio/V_GokuSSBSes4.V_GokuSSBSes4',lib='/Game/GokuSSBCine4/Runtime/GokuSSBCine4Library.GokuSSBCine4Library',
 vol=1.0,t0=0,FILE='Mods/GokuVisualPreview/ssb_cine_voice.txt'}
-- user slots only (the track carries the scene's own sound); voice: stand-ins play only when the track is missing
D.SOUNDS={
 {t=2.669,slot='B01_AuraAltin',clips={'user:B01_AuraAltin','voice:43:0405'},vol=1},
 {t=22.019,slot='B02_SSB',clips={'user:B02_SSB','voice:43:0005'},vol=1},
}
D.END={clip=nil,from=0,seconds=0,cam=nil}
return D
