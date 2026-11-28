-- Claude 2026-11-07 job 1377 PUNCH_TIERS (user: 'yumruk sok dalgasi + itis, oyunun kendi guc kademesine gore'; table + rules approved,
--  13:17 extra: EFEKT DUZ / AGIR / HER VURUS / KAPALI). COMBAT_SKILLS feature (GokuKameMenu state, 50 ms hub tick).
--  Tier = the game's own POWER SCALING rank: rating = sum of the 7 SaveBuffer stats (Health/Energy/Melee/Spirit/Fury/Solar/Beam
--  NumberStatF, job 1376 writes them x Zenkai), tier = highest i with rating >= RankNumbers[i] (InGameMenuWidget CDO arrays
--  RankNumbers / RankNames, read at runtime; hard-coded fallback = the 29 values of the game). Companions (GokuCompanion + RealmAlly)
--  get their own tier: player rating x (companion Damage / player's best damage stat at form x1).
--  Hits: no Blueprint hooks (they fail in this UE4SS build) - an enemy near an attacker whose native melee montage is playing loses
--  health -> that is a punch of that attacker (heavy = heavy / finisher montage or the native Crushing? / IsStrongMelee? / PlayerCrush
--  flags). Effects / knockback per the approved tier table; knockback direction = camera forward (player) / attacker->target (companion),
--  kinematic swept flight (16 ms game-thread loop only while something flies; scaled by the world time dilation). FAR = flies 10 km,
--  hidden 2.5 s, falls back in front of the player. ORBIT = flies away, hidden, defeated (native death route). ERASE = hidden + defeated.
--  Bosses / story NPCs (Boss flags / tags / class name, named catalogue classes), companions and the training dummy are never orbited /
--  erased (FAR instead). Heavy screen effects at most once per 10 s. Settings: AYARLAR > OYNANIS > YUMRUK GUCU (rows from M.rows()).
--  Files: Mods/GokuKameMenu/punch_effect.txt (light|heavy|every|off, default heavy), punch_tier.txt (auto|1..29), punch_erase.txt
--  (on|off, default off). Mods/GokuKameMenu/punch_flight.txt: launched companion bodies (GokuMod SKYGUARD / dash leave them alone).
-- Claude 2026-11-07 job 1383 PUNCH_FIX (user 15:0x 'seviyeye gore vurusu secemiyorum, rakibe vuruyorum ya belli bir sure ona yapisik
--  ilerleyebiliyorum'; 15:12 'hafif tier mantigi opsiyonel olsun'):
--  * tier: a 0 / missing stat reading (map load, menu) no longer drops the live tier to 1 (log 14:52:39 / 14:53:53); the last good tier is
--    kept in punch_tier_known.txt so YUMRUK KADEMESI cycles OTOMATIK, 1 .. current tier even before the first rating; the row shows
--    'chosen/current NAME' and every change is logged (PUNCH_TIERS choice ...).
--  * no drag: a launched target ignores the player's capsule while it flies (IgnoreActorWhenMoving both ways, restored 0.6 s after the
--    flight), the player's melee lock / chase on it is dropped for long flights (LockONActor / ClosestActor / LockedOnEnemy ->
--    StopLockOn / ResetClosestActor / StopLocationEnemy, else nil), and the flight starts at least 3.5 m in front of the player; the player
--    is never moved. Camera direction kept.
--  * EFEKT semantics: a hit gets the effects only in its mode (AGIR = heavy, DUZ = normal, HER = all, KAPALI = none); every other hit
--    (HAFIF VURUS row): %30 ITIS (default) = 30 % plain knockback, no shockwave / area / FAR / ORBIT; TAM KADEME = the tier's full
--    knockback + FAR / ORBIT, still without shockwave / area / screen effects. Training dummy (tag GokuDummy): at most 3 m knockback.
-- Claude 2026-11-07 job 1386 PUNCH_AIM_IMPACT (user: 'punch power'da rakip benden gucluyse veya zayifsa veya esit gucteyse itsin
--  secenegi ekle; ben nereye bakarsam oraya firlasin direkt orasi; bir yere carparsa her power scale'e gore bir krater olussun'):
--  * GUCLU / ESIT / ZAYIF RAKIBI IT rows (punch_push_strong / _equal / _weak.txt, on|off, default on). Power = the TEMPO / target HUD
--    rating sqrt(max health) x sqrt(best damage) (player: HealthMaximumPlayer incl. uncapped form health x power fraction;
--    goku_tempo.comparison when it is about this target); companion = its own sqrt(health x damage), else the job 1377 Damage
--    ratio. Equal = my / enemy power inside 1/1.1 .. 1.1 (the power bar's +-10 %). Toggle KAPALI -> that target gets no knockback /
--    FAR / ORBIT / ERASE (damage + native hit only); shockwave visuals still per EFEKT. Unknown power -> pushed (old behaviour).
--  * aim: a player's punch sends the target straight to the crosshair point: one camera line trace along the view (ignores the
--    player, the target, friendly companions, flying targets) up to the target's spot on the ray + the knockback distance (FAR /
--    ORBIT: 10 km); no hit -> the ray point at that distance. Straight swept line, no arc; FAR / ORBIT keep their after-arrival
--    behaviour; job 1383 no-drag kept. Companions keep attacker -> target.
--  * impact: the flight's first blocking sweep hit (or arrival on the aimed surface) = one impact per flight, >= 0.5 s apart:
--    dust / blast FX + shake by tier, voxel sphere cut r = M.IMPACT_M (tier 3: 1.2 m ... 15: 36 m, >= 16: 40 m cap) on editable voxel
--    ground while YIKIM is on (kamehameha_terrain.carveSphere, job 1378 budget); other surfaces / YIKIM off / dummy: FX only.
--    Log 'PUNCH_TIERS IMPACT tier N <surface> r=..m'.
-- Claude 2026-11-07 job 1387 PUNCH_FX_AT_HIT (user 19:19 'power scaling'e gore benim vurdugum yerde o efekt cikmali, onun carptigi
--  yerde degil'): all tier-scaled effects only at the hit point (target position when hit); the landing impact = crater only + small
--  fixed dust, no tier FX / shake. Shockwave crater at the hit kept. Logs 'PUNCH_TIERS FX at hit tier N', IMPACT '(crater only)'.
-- Claude 2026-11-07 job 1389 PUNCH_FAR_GROUND (user 20:00 'vurduktan sonra rakip gokyuzune gidiyor, kamera yere bakarken vurdum'):
--  aim ray on a surface -> FAR / ORBIT / ERASE tiers (bosses too) fly straight there and STAY (impact there, normal damage only);
--  only a ray that hit nothing gives FAR hiding (fall back ON THE GROUND via a down trace, +1 m), ORBIT defeat or ERASE.
--  (user 20:02) punch craters (shockwave at the hit + landing impact) no longer depend on YIKIM: always on editable voxel ground.
-- Claude 2026-11-07 job 1390 CRATER_LOCK (user 20:10 'krater boyutu arttikca estetikligi bozuluyor ve kilitlendigim rakipten mesafe
--  fark etmeksizin eger olmediyse kilit bozulmasin'; 20:11 'kraterin cok derin olmasina gerek yok'): punch craters = wide shallow
--  bowls (depth = r x 0.18, 0.5 .. 6 m) in 3 waves + irregular edge + low rim + dark floor dust; the lock on a live target is kept
--  (1383 lock drop removed, only the native chase is stopped) and written back when the game drops it. See CRATER_SHAPE / LOCK_KEEP.
-- Claude 2026-11-07 job 1391 IMPACT_FX (user 20:30): landing impact = crater + dust cloud, low dust ring, flying stone chunks, ki flash
--  + sparks (aura colour), hit-stop and deep thud, all sized by the crater radius (no crater -> small fixed); no shake. Punched targets
--  fly at half speed (same distance, twice the time; FAR / ORBIT too). See IMPACT_FX.
-- Claude 2026-11-07 job 1392 IMPACT_PHYSICAL (user 20:47 'elektrik patlamasi gibi ... fizik kurallarina uyalim'): landing impact without
--  glowing / energy FX: matte earth dust (cloud, outward ring, settling), stones with gravity / bounce / friction, a short friction slide
--  of the target along the surface with a dust trail; hit-stop and thud kept. See IMPACT_PHYSICAL.
local M={}
local Hub,L
M.EFFECT_FILE='Mods/GokuKameMenu/punch_effect.txt';M.TIER_FILE='Mods/GokuKameMenu/punch_tier.txt';M.ERASE_FILE='Mods/GokuKameMenu/punch_erase.txt'
M.FLIGHT_FILE='Mods/GokuKameMenu/punch_flight.txt'
M.LIGHT_FILE='Mods/GokuKameMenu/punch_light.txt';M.KNOWN_FILE='Mods/GokuKameMenu/punch_tier_known.txt' -- job 1383
M.FILES={M.EFFECT_FILE,M.TIER_FILE,M.ERASE_FILE,M.LIGHT_FILE}
-- Claude 2026-11-07 job 1402b PUNCH_HITFX (user 23:09 'punch power'daki vurunca cikacak olan efektleri kapatma secenegi'): row VURUS
--  EFEKTLERI (Mods/GokuKameMenu/punch_hitfx.txt, on|off, default on). KAPALI: no visual effect of a punch - at the hit point no dust /
--  shock sphere / rings / flash / camera shake / tier specials (heavy screen effects: slow-mo, time stop, B&W, glitch, wire, fake
--  crash, silence, sky); at the impact site no dust cloud / ring / stones / hit-stop / thud, no crater floor dust. Gameplay unchanged:
--  knockback / FAR / ORBIT / ERASE, area damage, power push toggles, lock keep, friction slide; craters stay (terrain, not an effect).
M.HITFX_FILE='Mods/GokuKameMenu/punch_hitfx.txt';M.FILES[#M.FILES+1]=M.HITFX_FILE
-- Claude 2026-11-14 job 1488 IMPACT_FX (user: 'vurus efektleri kapali iken yere carpma efektleri kalsin'): VURUS EFEKTLERI now gates only
--  the on-hit effects of a punch (shock sphere / rings / dust + flash at the hit point / shake / tier specials). The ground impact of a
--  character slamming into the ground (impactFx: dust cloud, ring, stones, hit-stop, thud; the crater floor dust) follows the new row
--  YERE CARPMA EFEKTLERI (Mods/GokuKameMenu/punch_groundfx.txt, on|off, default on): punch flight landings, NPC_PUNCH player landing,
--  RIVAL_SLAM. The voxel crater itself is never gated. Log: PUNCH_TIERS IMPACT_FX kept (hit fx off) <what>.
--  + LAND_SFX: while SESLER = DRAGON BALL a ground impact plays DBSZ Landing_S / JMP_BIG_LANDING (dbsz_sfx.playLand) instead of the
--  SZ thud; a player launched by NPC_PUNCH that lands after a real flight (not the big crater one) gets the Landing_S too.
M.GROUNDFX_FILE='Mods/GokuKameMenu/punch_groundfx.txt';M.FILES[#M.FILES+1]=M.GROUNDFX_FILE
-- Claude 2026-11-07 job 1403b PUNCH_DIST (user 23:20 .. 23:25 'vurdugum rakip oraya yazdigim sayi kadar (en fazla 5 km) firlasin; secili
--  seviyeye bagli firlatma mesafesi gecersiz kalsin ama topraga carpinca olusacak etki yine o seviyeye bagli kalsin'; 23:23 sadece
--  gucumun en fazla 1/4'u olan rakiplerde; 23:24/25 ayri satir MESAFE SINIRI: 1/4 GUC / BUTUN SEVIYELER):
--  rows FIRLATMA MESAFESI (punch_dist.txt off | 1..5000 m, list + typed value) and MESAFE SINIRI (punch_dist_rule.txt quarter | all).
--  Player punches only: distance set AND (all levels or enemy power <= 1/4 of mine; M.powers, unknown = no) AND the push toggle of
--  that relation ACIK AND no training dummy -> the target flies that distance along the camera aim (aim ray: a closer surface stops
--  it there), mode kb (no FAR hiding / ORBIT / ERASE of the hit target); HAFIF VURUS %30 ITIS hits without effects: 30 % of it.
--  Crater / hit + impact FX / area damage / area ERASE stay with the selected KADEME. Flight time: M.flightTime (half speed, <= 3.2 s).
M.DIST_FILE='Mods/GokuKameMenu/punch_dist.txt';M.DIST_RULE_FILE='Mods/GokuKameMenu/punch_dist_rule.txt'
M.FILES[#M.FILES+1]=M.DIST_FILE;M.FILES[#M.FILES+1]=M.DIST_RULE_FILE
M.DIST_MIN=1;M.DIST_MAX=5000;M.DIST_RATIO=.25
M.DIST_PRESETS={10,25,50,100,150,200,250,300,500,750,1000,1500,2000,2500,3000,4000,5000}
-- text -> metres (integer 1 .. 5000) | nil,'off' | nil,'bad'; second value true when clamped
function M.parseDist(s)
 if type(s)~='string'then return nil,'off'end
 local t=s:lower():gsub('^%s+',''):gsub('%s+$','')
 if t==''or t:match('^off')or t:match('^kapal')or t:match('^yok')then return nil,'off'end
 local num,unit=t:match('^(%d*[%.,]?%d+)%s*(%a*)$')
 if not num then return nil,'bad'end
 local v=tonumber((num:gsub(',','.')));if not(v and v==v and math.abs(v)<math.huge)then return nil,'bad'end
 if unit=='km'then v=v*1000 elseif unit~=''and unit~='m'and unit~='metre'and unit~='meter'then return nil,'bad'end
 if v<=0 then return nil,'off'end
 local clamped=false
 if v<M.DIST_MIN then v=M.DIST_MIN;clamped=true end
 if v>M.DIST_MAX then v=M.DIST_MAX;clamped=true end
 return math.floor(v+.5),clamped
end
-- does the custom distance apply? rule 'all' | 'quarter'; me / en = powers (sqrt(max HP) x sqrt(best damage))
function M.distApplies(rule,me,en)
 if rule=='all'then return true end
 me,en=tonumber(me),tonumber(en)
 if not(me and en and me==me and en==en and math.abs(me)<math.huge and math.abs(en)<math.huge)or me<=0 or en<=0 then return false end
 return en<=me*M.DIST_RATIO
end
M.DUMMY_KB=300;M.FRONT_MIN=350;M.UNLOCK_MIN=2000;M.IGNORE_HOLD=.6 -- job 1383 (cm / cm / cm / s)
M.HEAVY_CD=10;M.NORMAL_KB=.30;M.FAR_DIST=1000000;M.FAR_HIDE=2.5;M.ORBIT_T=1.2;M.FAR_T=2.0 -- job 1391: ORBIT / FAR flights take twice as long (were .6 / 1.0)
M.FLIGHT_SLOW=2 -- job 1391 (user 20:30): punched targets fly at half speed (same distance, twice the time)
-- Claude 2026-11-08 job 1411b PUNCH_SPEED (user 13:39 'vurunca belli bir hizda firliyor o firlama hizini da ayarlayabilelim, taban hizi
--  su anki hizdan alip maks 100 kat olsun'): row FIRLATMA HIZI (punch_speed.txt, x1 .. x100, default x1 = the speed above). Player
--  punches only: flight time = today's time / multiplier (M.flightTime incl. the 1403b LAUNCH DISTANCE flight, FAR / ORBIT caps), floor
--  M.SPEED_T_MIN. Same line, same end point (u = min(1, t / T) snaps onto it), one impact. Multiplier > 1: each step > M.TUNNEL_STEP is
--  line-traced first (M.tunnelGuard), a surface clamps the step there and ends the flight. Slide after the impact: x1 speed (f.T0).
M.SPEED_FILE='Mods/GokuKameMenu/punch_speed.txt';M.FILES[#M.FILES+1]=M.SPEED_FILE
M.SPEED_MIN=1;M.SPEED_MAX=100;M.SPEED_PRESETS={1,1.5,2,3,5,10,20,50,100};M.SPEED_T_MIN=.005;M.TUNNEL_STEP=150
-- text -> multiplier (1 .. 100, 2 decimals) | nil,'bad' | nil,'empty'; second value true when clamped. '5', 'x5', '5x', '2,5', '2.5'
function M.parseSpeed(s)
 if type(s)~='string'then return nil,'bad'end
 local t=s:lower():gsub('^%s+',''):gsub('%s+$','')
 if t==''then return nil,'empty'end
 t=t:gsub('^x%s*',''):gsub('%s*x$','')
 if not t:match('^%d*[%.,]?%d+$')then return nil,'bad'end
 local v=tonumber((t:gsub(',','.')));if not(v and v==v and math.abs(v)<math.huge)then return nil,'bad'end
 local clamped=false
 if v<M.SPEED_MIN then v=M.SPEED_MIN;clamped=true end
 if v>M.SPEED_MAX then v=M.SPEED_MAX;clamped=true end
 return math.floor(v*100+.5)/100,clamped
end
function M.speedFmt(v)v=tonumber(v)or 1;if v==math.floor(v)then return string.format('%d',math.floor(v))end;return string.format('%g',v)end
-- flight time with the multiplier (pure): base T (s), multiplier -> T
function M.speedTime(T,spd)spd=tonumber(spd)or 1;if not(spd==spd and spd>1)then return T end;return math.max(M.SPEED_T_MIN,T/math.min(M.SPEED_MAX,spd))end
-- the point on the segment a -> b, margin (cm) before the surface point p (pure, never behind a, never beyond b)
function M.clampSeg(a,b,p,margin)
 local d={X=b.X-a.X,Y=b.Y-a.Y,Z=b.Z-a.Z};local l=math.sqrt(d.X*d.X+d.Y*d.Y+d.Z*d.Z)
 if not(l==l and l>0 and l<math.huge)then return{X=a.X,Y=a.Y,Z=a.Z}end
 local u={X=d.X/l,Y=d.Y/l,Z=d.Z/l};local k=(p.X-a.X)*u.X+(p.Y-a.Y)*u.Y+(p.Z-a.Z)*u.Z-(tonumber(margin)or 0)
 if k<0 then k=0 elseif k>l then k=l end
 return{X=a.X+u.X*k,Y=a.Y+u.Y*k,Z=a.Z+u.Z*k}
end
-- flight position at time t (pure): start, dir, dist, t, T -> want, u (u = 1 exactly at / after T: the end point, never beyond)
function M.flightWant(start,dir,dist,t,T)
 local u=math.min(1,t/T);local s=1-(1-u)*(1-u)
 return{X=start.X+dir.X*dist*s,Y=start.Y+dir.Y*dist*s,Z=start.Z+dir.Z*dist*s},u
end
M.HIT_RANGE=900;M.SCAN_RANGE=1500;M.WINDOW=.45;M.MAX_AREA=48;M.MAX_FX=10;M.FX_LIFE=3
M.CDO='/Game/AdvancedLocomotionV3/Blueprints/InGameMenuWidget.Default__InGameMenuWidget_C'
M.STATS={'HealthNumberStatF','EnergyNumberStatF','MeleeNumberStatF','SpiritNumberStatF','FuryNumberStatF','SolarNumberStatF','BeamNumberStatF'}
M.FALLBACK={0,100,300,600,1000,2000,5000,10000,1e5,2.5e7,5e8,5e9,2e10,6e10,1.8e11,5.4e11,1.5e12,4.5e12,3.5e13,5e13,1.5e14,5e14,2e15,1e16,5e16,9e16,1e21,1e30,1e33}
M.FALLBACK_NAMES={'PLANETARY','STELLAR','SOLAR SYSTEM','MULTI SYSTEM','GALACTIC','MULTI GALACTIC','UNIVERSAL','HIGH UNIVERSAL','MULTIVERSAL',
 'COMPLEX MULTIVERSAL','HYPERVERSAL','HIGH HYPERVERSAL','OUTERVERSAL','HIGH OUTERVERSAL','TRANSVERSAL','HIGH TRANSVERSAL','ASCENDVERSAL',
 'HIGH ASCENDVERSAL','EXOVERSAL','APEXVERSAL','ZENITHVERSAL','NOVAVERSAL','ASTRAVERSAL','METAVERSAL','ULTIVERSAL','DEVELOVERSAL','ENGIVERSAL',
 'SYSTEMBREAKER','THE MUZAYA PARADOX'}
M.thresholds=M.FALLBACK;M.names=M.FALLBACK_NAMES;M.source='fallback'
-- approved table: r = shockwave radius (m), vis = visual scale, dmg = % of the punch damage to others in r, kb = knockback (m) or FAR /
-- ORBIT / ERASE / ERASEALL, fx = environment + special (heavy screen effects marked in M.HEAVY_FX)
M.T={
 {r=2,vis=.5,dmg=0,kb=3,fx={}},
 {r=4,vis=.8,dmg=5,kb=8,fx={}},
 {r=8,vis=1.2,dmg=10,kb=20,fx={'crack'}},
 {r=15,vis=1.8,dmg=15,kb=50,fx={'crater'}},
 {r=30,vis=2.5,dmg=20,kb=120,fx={'crater','dustring'}},
 {r=60,vis=3.5,dmg=25,kb=300,fx={'crater'}},
 {r=120,vis=5,dmg=30,kb=800,fx={'crater','flash'}},
 {r=200,vis=6,dmg=35,kb=1200,fx={'slowmo'}},
 {r=350,vis=7,dmg=40,kb=2000,fx={'skydark'}},
 {r=600,vis=8,dmg=45,kb=3000,fx={'ring2'}},
 {r=1000,vis=9,dmg=50,kb=4000,fx={'chroma'}},
 {r=1500,vis=10,dmg=55,kb=5000,fx={'quake'}},
 {r=2000,vis=11,dmg=60,kb=6000,fx={'timestop3'}},
 {r=2500,vis=12,dmg=65,kb=7000,fx={'ring3'}},
 {r=3500,vis=13,dmg=70,kb=8000,fx={'skyshift'}},
 {r=5000,vis=14,dmg=75,kb=10000,fx={'quakemap'}},
 {r=5000,vis=15,dmg=80,kb='FAR',fx={}},
 {r=5000,vis=16,dmg=85,kb='FAR',fx={'timestop5'}},
 {r=5000,vis=17,dmg=90,kb='FAR',fx={'bw'}},
 {r=5000,vis=18,dmg=92,kb='FAR',fx={'ringN','lightning'}},
 {r=5000,vis=19,dmg=94,kb='FAR',fx={'skycrack','flash'}},
 {r=5000,vis=20,dmg=96,kb='FAR',fx={'supernova','flash'}},
 {r=5000,vis=20,dmg=97,kb='ORBIT',fx={'starfield','timestop10'}},
 {r=5000,vis=20,dmg=98,kb='ORBIT',fx={'glitch'}},
 {r=5000,vis=20,dmg=99,kb='ORBIT',fx={'glitch','silence'}},
 {r=5000,vis=20,dmg=100,kb='ERASE',fx={'devtext'}},
 {r=5000,vis=20,dmg=100,kb='ERASE',fx={'wire'}},
 {r=5000,vis=20,dmg=100,kb='ERASE',fx={'crash'}},
 {r=5000,vis=20,dmg=100,kb='ERASEALL',fx={'freeze','white'}},
}
M.HEAVY_FX={slowmo=true,skydark=true,chroma=true,timestop3=true,skyshift=true,timestop5=true,bw=true,skycrack=true,timestop10=true,
 glitch=true,silence=true,wire=true,crash=true,freeze=true}
M.CRATER_M={[3]=1.2,[4]=2.5,[5]=5,[6]=8} -- crater sphere radius (m) by tier, tier >= 7: 12 m (huge); only on editable voxel ground + YIKIM on
M.EFFECTS={'heavy','light','every','off'}
M.EFFECT_TEXT={light='EFEKT: DUZ VURUS',heavy='EFEKT: AGIR VURUS',every='EFEKT: HER VURUS',off='EFEKT: KAPALI'}
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local function rd(p)local f=io.open(p,'r');if not f then return nil end;local s=f:read('*l');f:close();return s end
local function wr(p,s)pcall(function()local f=io.open(p,'w');if f then f:write(s);f:close()end end)end
-- ---------------------------------------------------------------- job 1386 PUNCH_AIM_IMPACT pure rules (mock tested)
M.PUSH_KINDS={'strong','equal','weak'}
M.PUSH_FILES={strong='Mods/GokuKameMenu/punch_push_strong.txt',equal='Mods/GokuKameMenu/punch_push_equal.txt',weak='Mods/GokuKameMenu/punch_push_weak.txt'}
M.PUSH_KEYS={strong='punchStrong',equal='punchEqual',weak='punchWeak'}
M.PUSH_TEXT={strong='GUCLU RAKIBI IT: ',equal='ESIT RAKIBI IT: ',weak='ZAYIF RAKIBI IT: '}
for _,k in ipairs(M.PUSH_KINDS)do M.FILES[#M.FILES+1]=M.PUSH_FILES[k]end -- MODU SIFIRLA
M.EQUAL_TOL=1.1
M.IMPACT_M={[3]=1.2,[4]=2.5,[5]=5,[6]=8,[7]=12,[8]=15,[9]=18,[10]=21,[11]=24,[12]=27,[13]=30,[14]=33,[15]=36} -- m; >= 16: IMPACT_MAX
M.IMPACT_MAX=40;M.IMPACT_GAP=.5;M.AIM_MIN=50
M.IMPACT_DUST=.6 -- job 1387: fixed small dust puff at the landing impact (never tier scaled)
function M.impactRadius(tier)
 tier=math.floor(tonumber(tier)or 1);if tier<3 then return 0 end
 return math.min(M.IMPACT_MAX,M.IMPACT_M[tier]or M.IMPACT_MAX)
end
-- my / enemy power -> 'strong' (enemy stronger), 'weak' (enemy weaker), 'equal' (within +-10 %), nil (unknown)
function M.relation(me,enemy,tol)
 tol=tol or M.EQUAL_TOL;me=tonumber(me);enemy=tonumber(enemy)
 if not(finite(me)and finite(enemy))or me<=0 or enemy<=0 then return nil end
 local r=me/enemy
 if not finite(r)then return'weak'end
 if r>=tol then return'weak'elseif r<=1/tol then return'strong'end
 return'equal'
end
function M.pushAllowed(rel,push)
 if rel==nil or type(push)~='table'then return true end
 return push[rel]~=false
end
local function dot(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function onRay(o,d,k)return{X=o.X+d.X*k,Y=o.Y+d.Y*k,Z=o.Z+d.Z*k}end
-- crosshair destination: camera point, unit view direction, target position, knockback (cm), trace(a,b) -> point, info | nil
function M.aimDest(cam,fwd,tpos,dist,trace)
 local t=math.max(0,dot({X=tpos.X-cam.X,Y=tpos.Y-cam.Y,Z=tpos.Z-cam.Z},fwd))
 local far=onRay(cam,fwd,t+math.max(0,tonumber(dist)or 0))
 local p,info=trace(cam,far)
 if p and dot({X=p.X-cam.X,Y=p.Y-cam.Y,Z=p.Z-cam.Z},fwd)<=t then p,info=trace(onRay(cam,fwd,t),far)end -- hit before the target: from its spot
 if p then return{X=p.X,Y=p.Y,Z=p.Z},true,info end
 return far,false,nil
end
M.dot=dot
-- ---------------------------------------------------------------- pure rules (mock tested)
function M.tierOf(rating,th)
 th=th or M.thresholds;rating=tonumber(rating)
 if not finite(rating)then return 1 end
 local best=1
 for i=1,#th do if rating>=th[i]then best=i end end
 return best
end
-- choice: 'auto' or a number; current: the live tier. Manual is capped by (falls back to) the live tier.
function M.effective(choice,current)
 current=math.max(1,math.min(#M.T,math.floor(tonumber(current)or 1)))
 local n=tonumber(choice);if not n then return current end
 n=math.floor(n);if n<1 then return current end
 return math.min(n,current)
end
function M.nextChoice(choice,current)
 current=math.max(1,math.min(#M.T,math.floor(tonumber(current)or 1)))
 local n=tonumber(choice)
 if not n then return 1 end
 if n>current then return 1 end -- job 1384 (audit): a choice above the live tier restarts at 1 instead of jumping to OTOMATIK
 if n>=current then return'auto'end
 return n+1
end
function M.dirFromRotation(rot)
 local p=math.rad(tonumber(rot and rot.Pitch)or 0);local y=math.rad(tonumber(rot and rot.Yaw)or 0)
 return{X=math.cos(p)*math.cos(y),Y=math.cos(p)*math.sin(y),Z=math.sin(p)}
end
-- does this hit get the effects in this EFEKT mode? (job 1383: AGIR = heavy only, DUZ = normal only, HER = all, KAPALI = none)
function M.effectHit(kind,mode)
 if mode=='every'then return true elseif mode=='light'then return kind=='normal'elseif mode=='heavy'then return kind=='heavy'end
 return false
end
-- what a hit does. kind 'normal'|'heavy', mode light|heavy|every|off, erase on/off, protected (boss / story / companion / dummy),
-- opt = {light='30'|'full' (HAFIF VURUS: hits without effects), dummy=true (training dummy: small knockback only)}
function M.plan(tier,kind,mode,eraseOn,protected,opt)
 opt=opt or{}
 local row=M.T[math.max(1,math.min(#M.T,tier or 1))];if not row then return nil end
 if mode=='off'then return nil end
 local full=M.effectHit(kind,mode)
 local kbm=type(row.kb)=='number'and row.kb or 10000
 local p
 if not full and opt.light~='full'then p={tier=tier,shock=false,action='kb',dist=kbm*100*M.NORMAL_KB,fx={},dmg=0,r=0}
 else
  local action='kb';local k=row.kb
  if k=='FAR'then action='far'elseif k=='ORBIT'then action='orbit'elseif k=='ERASE'then action='erase'elseif k=='ERASEALL'then action='eraseAll'end
  if(action=='erase'or action=='eraseAll')and not eraseOn then action='orbit'end
  local all=action=='eraseAll'
  if protected and(action=='orbit'or action=='erase'or action=='eraseAll')then action='far'end
  if full then p={tier=tier,shock=true,action=action,eraseOthers=all and eraseOn,dist=(action=='kb')and kbm*100 or M.FAR_DIST,fx=row.fx,dmg=row.dmg,r=row.r*100,vis=row.vis}
  else -- TAM KADEME: full knockback / FAR / ORBIT of the tier, no shockwave / area / screen effects / erase of others
   if action=='eraseAll'then action='erase'end
   p={tier=tier,shock=false,action=action,dist=(action=='kb')and kbm*100 or M.FAR_DIST,fx={},dmg=0,r=0,vis=row.vis}
  end
 end
 if opt.dummy then p.action='kb';p.eraseOthers=false;p.dist=math.min(p.dist or 0,M.DUMMY_KB)end
 return p
end
-- heavy screen effects: one shared 10 s cooldown
M.cd={at=-1e9}
function M.heavyReady(now)return now-M.cd.at>=M.HEAVY_CD or now<M.cd.at end
function M.heavyUse(now)if M.heavyReady(now)then M.cd.at=now;return true end;return false end
-- story protection (same signals as GokuMod goku_npc_power.isBoss + flags + named catalogue classes)
M.STORY={}
for _,n in ipairs({'AfranBoss','BabyfaceAssassin','BlackSuit','BombBoss_Character_Child','BountyHunter_01','BountyHunter_02','BountyHunter_03','BountyHunter_04',
 'BruteCharacter','CyborgCharacterFlying','CyborgCharacter_Child','Cynthia_Character','DimensionBeing','DimensionBeingPrison','DragonArctic_Character_Child1',
 'Electron','EscapedPrisoner_Character1','Ethereal_Character1','GATEKEEPERMIRROR_Child','GENERAL_AD_01','GeneralBoss_Character','GeneralBoss_CharacterFifth',
 'GeneralBoss_CitySaga','GiantApe_Character_Child','Grakzul_Character','Grakzul_Character100','Grakzul_CharacterP2','Grakzul_CharacterP2100','Grakzul_CharacterP3',
 'Grakzul_CharacterP3100','Haytham_Character','Haytham_CharacterFifth','Icon_Character','Idris_Character','Idris_Character100Percent','Idris_CharacterRealm',
 'Kod_Character1','Kod_Character2','Kod_Character3','Kod_Character4','Kod_Character5','Kod_CharacterMirror','Laith_Character','Laith_CharacterFifth',
 'Mahir_Character2','Mod_1','Mod_2','Mod_3','Mod_4','MuzayaPride2_Character3','MuzayaPride3_Character3','MuzayaPride_Character2','Muzaya_Character1',
 'NobiWarriorOne','NobiWarriorOne100','Nuetron_Character','Odin_Child','PlayerCheatAI_Character1','RAID_BOSS_ONE','RAID_BOSS_TWO','RAID_ELITE',
 'RazulRevenge_Character1','RazulRevenge_Dimensional','RazulRevenge_FullPower','RazulRevenge_Mirror','Razul_Character','Razul_Character100Percent',
 'Rep_Character2_Child','RogueDestroyer','Senzusim','Sniper_Gaurdian_Child','Sniper_Gaurdian_Mirror','Sniper_Gaurdian_Realm','SpiritGiantBoss','SpunkDKelly',
 'StaffCharacter_Child','StrongestFifth','UniversalPrince','UniversalPrincess','Vamp_Character','Vamp_CharacterFifth','Vamp_CharacterFifthFinalCycle'})do M.STORY[n..'_C']=true end
M.BOSS_FIELDS={'Boss?','Subboss?','Boss Music?','bIsBoss','IsBoss','bBoss','bIsRaidBoss','RaidBoss?','Tutorial?'}
M.BOSS_TAGS={'Boss','boss','BOSS','RaidBoss','MiniBoss','SubBoss','GokuCompanion','GokuDummy','Story','Quest'}
-- info: {class=string, flags={field=bool}, tags={tag=true}}
function M.protectedInfo(info)
 for _,k in ipairs(M.BOSS_FIELDS)do if info.flags and info.flags[k]==true then return true,'flag '..k end end
 for _,t in ipairs(M.BOSS_TAGS)do if info.tags and info.tags[t]then return true,'tag '..t end end
 local c=info.class or''
 if M.STORY[c]then return true,'story '..c end
 local lc=c:lower()
 if lc:find('boss',1,true)or lc:find('raid',1,true)or lc:find('tutorial',1,true)then return true,'class '..c end
 return false
end
-- ---------------------------------------------------------------- settings (files)
local cache={at=-1}
local function settings()
 local now=os.clock()
 if now-cache.at<1 and now>=cache.at then return cache end
 cache.at=now
 local e=((rd(M.EFFECT_FILE)or''):lower():match('%a+'))
 cache.effect=M.EFFECT_TEXT[e or'']and e or'heavy'
 local t=(rd(M.TIER_FILE)or''):lower()
 cache.choice=tonumber(t:match('%d+'))or'auto'
 cache.erase=((rd(M.ERASE_FILE)or''):lower():match('^%s*on'))~=nil
 cache.light=((rd(M.LIGHT_FILE)or''):lower():match('^%s*full'))and'full'or'30' -- job 1383 HAFIF VURUS
 cache.push={} -- job 1386 GUCLU / ESIT / ZAYIF RAKIBI IT (default on)
 for _,k in ipairs(M.PUSH_KINDS)do cache.push[k]=((rd(M.PUSH_FILES[k])or''):lower():match('^%s*off'))==nil end
 cache.hitfx=((rd(M.HITFX_FILE)or''):lower():match('^%s*off'))==nil -- job 1402b VURUS EFEKTLERI (default on)
 cache.groundfx=((rd(M.GROUNDFX_FILE)or''):lower():match('^%s*off'))==nil -- job 1488 YERE CARPMA EFEKTLERI (default on)
 cache.dist=M.parseDist(rd(M.DIST_FILE)) -- job 1403b FIRLATMA MESAFESI (m, nil = KAPALI)
 cache.distRule=((rd(M.DIST_RULE_FILE)or''):lower():match('^%s*all'))and'all'or'quarter' -- job 1403b MESAFE SINIRI (default 1/4 GUC)
 cache.speed=M.parseSpeed(rd(M.SPEED_FILE)or'1')or 1 -- job 1411b FIRLATMA HIZI (x1 .. x100, default x1)
 return cache
end
M.settings=settings
function M.fxOn()return settings().hitfx~=false end -- job 1402b
function M.groundFxOn()return settings().groundfx~=false end -- job 1488
function M.invalidate()cache.at=-1 end
-- ---------------------------------------------------------------- live state
local S={attackers={},cands={},supp={},flights={},fx={},sched={},rating=nil,ratingAt=-1,tier=1,cdoTry=0,cdoAt=-1,flags={},logged={},
 compAt=-1,comps={},candAt=-1,shockAt={},pp=nil,time=nil,sky=nil,sound=nil,quake=nil,flightLoop=false,flightFile=nil,lastFlightWrite=-1}
M.state=S
do local k=tonumber(((rd(M.KNOWN_FILE)or''):match('%d+')));if k and k>=1 and k<=#M.T then S.tier=math.floor(k)end end -- job 1383: last good tier
local log=function(s)if L then L.log(s)end end
local function once(k,s)if not S.logged[k]then S.logged[k]=true;log(s)end end
local function loc(a)local ok,v=pcall(function()return a:K2_GetActorLocation()end);if ok and v and finite(v.X)then return{X=v.X,Y=v.Y,Z=v.Z}end end
local function fname(a)local ok,n=pcall(function()return a:GetFullName()end);return ok and n or''end
local function hasTag(a,t)local ok,v=pcall(function()return a:ActorHasTag(FName(t))end);return ok and v==true end
local function className(a)return(fname(a):match('^(%S+)'))or''end
function M.isProtected(a)
 local info={class=className(a),flags={},tags={}}
 for _,k in ipairs(M.BOSS_FIELDS)do if L.prop(a,k)==true then info.flags[k]=true end end
 for _,t in ipairs(M.BOSS_TAGS)do if hasTag(a,t)then info.tags[t]=true end end
 if L.prop(a,'Invincible')==true then return true,'invincible'end
 return M.protectedInfo(info)
end
-- thresholds / names from the widget CDO (once; retried every 10 s, at most 30 times)
local function readArray(arr,conv)
 local out={}
 local ok=pcall(function()arr:ForEach(function(_,v)local x=v;pcall(function()x=v:get()end);out[#out+1]=conv(x)end)end)
 if ok and #out>0 then return out end
end
local function readCDO()
 local cdo=StaticFindObject(M.CDO);if not L.valid(cdo)then return false end
 local nums=readArray(L.prop(cdo,'RankNumbers'),function(x)return tonumber(x)end)
 local good=nums and #nums==#M.T
 if good then for i=1,#nums do if not finite(nums[i])or(i>1 and nums[i]<nums[i-1])then good=false end end end
 if not good then once('cdo-bad','PUNCH_TIERS RankNumbers unusable ('..tostring(nums and #nums)..' values) -> built-in table');return true end
 M.thresholds=nums;M.source='widget'
 local names=readArray(L.prop(cdo,'RankNames'),function(x)local s;pcall(function()s=x:ToString()end);if type(x)=='string'then s=x end;return s end)
 local nok=names and #names==#M.T
 if nok then for i=1,#names do if type(names[i])~='string'or not names[i]:find('%a')then nok=false end end end
 if nok then M.names=names end
 log(string.format('PUNCH_TIERS thresholds from InGameMenuWidget CDO (%d, names %s): %s',#nums,nok and'widget'or'built-in',table.concat({tostring(nums[2]),tostring(nums[10]),tostring(nums[29])},' / ')))
 return true
end
local function statSum(owner)
 local buf=L.prop(owner,'SaveBuffer');if not L.valid(buf)then return nil end
 local s=0;local n=0
 for _,k in ipairs(M.STATS)do local v=tonumber(L.prop(buf,k));if finite(v)then s=s+v;n=n+1 end end
 if n==0 then return nil end;return s
end
local function bestDamage(a)
 local d=0;for _,k in ipairs({'MeleeDamage','BigProjectileDamage','MultiProjectileDamage','BeamDamage','Damage'})do local v=tonumber(L.prop(a,k));if finite(v)and v>d then d=v end end
 return d
end
function M.rating()return S.rating end
function M.currentTier()return S.tier or 1 end
function M.tierName(i)return M.names[i]or M.FALLBACK_NAMES[i]or tostring(i)end
-- companion rating = player rating x companion Damage / player's best damage at form x1
function M.companionRating(playerRating,compDamage,playerBest,formMult)
 if not finite(playerRating)or not finite(compDamage)or compDamage<=0 then return playerRating end
 local base=(tonumber(playerBest)or 0)/math.max(1,tonumber(formMult)or 1)
 if not finite(base)or base<=0 then return playerRating end
 return playerRating*compDamage/base
end
-- ---------------------------------------------------------------- job 1386 power estimate (goku_tempo / target HUD formula)
M.DMG_KEYS={'Damage','MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','ExtinctionDamage'}
local function dmgOf(a)local b=0;for _,k in ipairs(M.DMG_KEYS)do local v=tonumber(L.prop(a,k));if finite(v)and v>b then b=v end end;return b end
function M.prOf(hp,dmg)
 hp,dmg=tonumber(hp),tonumber(dmg);if not(finite(hp)and finite(dmg))or hp<=0 or dmg<=0 then return nil end
 local pr=math.sqrt(hp)*math.sqrt(dmg);if finite(pr)and pr>0 then return pr end
end
function M.playerPR(g)
 local hp=tonumber(L.prop(g,'HealthMaximumPlayer'));if not finite(hp)or hp<=0 then return nil end
 if hp>=1.9e9 then -- GokuMod caps engine health: form-scaled virtual health like goku_tempo
  local buf=L.prop(g,'SaveBuffer');local base=L.valid(buf)and tonumber(L.prop(buf,'HealthNumberStat'))or nil;local fm=tonumber(L.prop(g,'TransformMultipler'))
  if finite(base)and base>0 and finite(fm)and fm>0 then local v=math.max(6,math.min(1.9e9,base))*fm;if finite(v)and v>hp then hp=v end end
 end
 local fr=1;pcall(function()fr=require('goku_power_fraction').fraction()end);fr=tonumber(fr)or 1
 if fr==0 then return 1e-150 end
 return M.prOf(hp*fr,dmgOf(g))
end
function M.actorPR(a)
 local hp
 for _,k in ipairs({'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})do local v=tonumber(L.prop(a,k));if finite(v)and v>0 then hp=v;break end end
 if not hp then for _,k in ipairs({'Health','HealthAI','Health64'})do local v=tonumber(L.prop(a,k));if finite(v)and v>0 then hp=v;break end end end
 do local okV,V=pcall(require,'goku_companion_virtual');if okV and type(V)=='table'and hp then local k,kd=V.of(a);if k~=1 or kd~=1 then return M.prOf(hp*k,(tonumber(dmgOf(a))or 0)*kd)end end end -- job 1491 VIRTUAL_STATS
 return M.prOf(hp,dmgOf(a))
end
-- attacker power, enemy power, source
function M.powers(ctx,att,target)
 if att.npc then return att.me,att.en,'npc'end -- job 1710 NPC_SAME_PUNCH: NPC = the attacker, the player = the target (both read at the hit)
 local en=M.actorPR(target)
 if att.player then
  local T=package.loaded['goku_tempo'];local c=T and T.comparison
  if type(c)=='table'and c.target==fname(target)and finite(c.player)and finite(c.enemy)and c.enemy>0 then return c.player,c.enemy,'tempo'end
  return M.playerPR(ctx.owner),en,'calc'
 end
 local a=att.actors and att.actors[1];local me=L.valid(a)and M.actorPR(a)or nil
 if not me then local p=M.playerPR(ctx.owner);if p then me=M.companionRating(p,tonumber(L.prop(a,'Damage')),S.best,S.formMult)end end
 return me,en,'companion'
end
-- ---------------------------------------------------------------- melee classification (same words as goku_voice)
local PAT={
 {'dodge',{'dodge','roll','evade','teleport','dash','step'}},
 {'block',{'block','guard','parry','defen','shield'}},
 {'heavy',{'heavy','kick','smash','finish','charged','uppercut','slam','throw','grab','stomp','hammer'}},
 {'ki',{'kiblast','ki_','blast','shoot','projectile','cast','kod','fire','energy','beam'}},
 {'attack',{'attack','punch','combo','melee','strike','jab','hook','atk','hit_','slash','swing','string'}},
}
local IGN={'kame','goku_','transform','hitreact','hit_react','react','stun','knock','death','getup','get_up','powerup','power_up','charge'}
function M.classify(name)
 local n=tostring(name or''):lower();if n==''or n:find('^animmontage_')then return nil end
 for _,w in ipairs(IGN)do if n:find(w,1,true)then return nil end end
 for _,p in ipairs(PAT)do for _,w in ipairs(p[2])do if n:find(w,1,true)then return p[1]end end end
end
local function montageOf(mesh)
 local ok,n=pcall(function()local ai=mesh:GetAnimInstance();if not L.valid(ai)then return nil end;local m=ai:GetCurrentActiveMontage();if not L.valid(m)then return nil end;return m:GetFName():ToString()end)
 if ok then return n end
end
local HEAVY_FLAGS={'Crushing?','IsStrongMelee?','PlayerCrush'}
-- updates one attacker record {actors={...}} -> lastAttack / lastHeavy
-- heavy stays armed for the whole move that started with it (a heavy blow lands 0.3-0.8 s after the flag rises): cleared when the
-- montage changes (unless the flag rose < 0.15 s ago) or after 0.4 s without any melee montage
local function pollAttacker(rec,now)
 local attack,heavy=false,false;local names={}
 for _,a in ipairs(rec.actors)do
  if L.valid(a)then
   local mesh=L.prop(a,'Mesh')
   if L.valid(mesh)then local mn=montageOf(mesh);names[#names+1]=tostring(mn);local c=M.classify(mn);if c=='attack'then attack=true elseif c=='heavy'then attack=true;heavy=true end end
   for _,f in ipairs(HEAVY_FLAGS)do local v=L.prop(a,f)
    if v~=nil then S.flags[f]=true end
    local key=fname(a)..f
    if v==true and rec.fl[key]~=true then heavy=true end -- rising edge (combo 5 / heavy melee set it right before the montage)
    rec.fl[key]=v
   end
  end
 end
 local sig=table.concat(names,'|')
 if sig~=rec.sig then rec.sig=sig;if not(rec.lastHeavy and now-rec.lastHeavy<.15 and now>=rec.lastHeavy)then rec.armed=false end end
 if attack then rec.lastAttack=now elseif rec.lastAttack and now-rec.lastAttack>.4 then rec.armed=false end
 if attack and rec.player then pcall(M.bridgeAttack,rec,now,heavy or rec.armed==true)end -- job 1489 SESLER: tells GokuVisualPreview goku_sfx
 if heavy then rec.lastHeavy=now;rec.armed=true end
end
M.pollAttacker=function(rec,now)return pollAttacker(rec,now)end
-- Claude 2026-11-14 job 1489 SFX_FIX2: bridge for GokuVisualPreview goku_sfx (SESLER: DRAGON BALL (SADECE BEN)): the player attacking
--  (Mods/GokuVisualPreview/sfx_player_att.txt '<os.clock> <heavy 0|1> x y z', at most 10 writes/s) and each player hit this module detects
--  (sfx_player_hit.txt '<os.clock> <normal|heavy> <victim full name>'), so the game's hit sound of that victim gets the DBSZ hit.
M.BR_ATT='Mods/GokuVisualPreview/sfx_player_att.txt';M.BR_HIT='Mods/GokuVisualPreview/sfx_player_hit.txt'
local function brOn()local ok,D=pcall(require,'dbsz_sfx');return ok and type(D)=='table'and D.dbOn and D.dbOn()==true end -- only with SESLER DRAGON BALL
function M.bridgeAttack(rec,now,heavy)if S.brAt and now-S.brAt<(heavy and .05 or .1)and now>=S.brAt then return end;if not brOn()then return end;S.brAt=now
 local p;for _,a in ipairs(rec.actors or{})do p=p or loc(a)end;p=p or{X=0,Y=0,Z=0}
 wr(M.BR_ATT,string.format('%.3f %d %.1f %.1f %.1f',now,heavy and 1 or 0,p.X,p.Y,p.Z))end
function M.bridgeHit(now,a,kind)if not brOn()then return end;wr(M.BR_HIT,string.format('%.3f %s %s',now,kind=='heavy'and'heavy'or'normal',fname(a)))end
-- ---------------------------------------------------------------- FX helpers
local SUN='/Game/ExplosionEffect/Niagara/NS_sUN_Explosion05';local DUST='/Game/ExplosionEffect/Niagara/NS_Fx_Explosion08'
local STARS='/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04'
local function fxTick(now)
 for i=#S.fx,1,-1 do local f=S.fx[i];if now>=f.die or now<f.t0 then L.killFx(f.c);table.remove(S.fx,i)end end
end
local function spawn(ctx,path,at,scale,life,size)
 if #S.fx>=M.MAX_FX then return nil end
 local c=L.spawnFx(ctx,path,at,scale);if not L.valid(c)then once('fx'..path,'PUNCH_TIERS fx missing '..path);return nil end
 if size then for _,n in ipairs({'EffectSize','User.EffectSize'})do pcall(function()c:SetVariableFloat(FName(n),size)end)end
  for _,n in ipairs({'ScaleColor','User.ScaleColor'})do pcall(function()c:SetVariableFloat(FName(n),10)end)end
  for _,n in ipairs({'Color','User.Color'})do pcall(function()c:SetVariableLinearColor(FName(n),{R=.75,G=.85,B=1,A=1})end)end end
 local now=os.clock();S.fx[#S.fx+1]={c=c,t0=now,die=now+(life or M.FX_LIFE)};return c
end
local function later(dt,fn)S.sched[#S.sched+1]={at=os.clock()+dt,fn=fn}end
local function schedTick(now)
 local i=1
 while i<=#S.sched do local e=S.sched[i];if now>=e.at then table.remove(S.sched,i);local ok,why=pcall(e.fn);if not ok then once('sched'..tostring(why),'PUNCH_TIERS '..tostring(why))end else i=i+1 end end
end
local function fade(pc,from,to,dur,col,hold)
 pcall(function()local cm=L.prop(pc,'PlayerCameraManager');cm:StartCameraFade(from,to,dur,{R=col[1],G=col[2],B=col[3],A=1},false,hold==true)end)
end
local function flash(pc,col,sec)fade(pc,1,0,sec or .5,col or{1,1,1})end
local function shake(ctx,k)
 local done=false
 for _,a in ipairs({ctx.owner,ctx.pawn})do if not done and L.valid(a)then done=pcall(function()a:CameraShake(k)end)end end
end
-- world time: own dilation with exact restore of the previous value; skipped while ZAMAN (goku_tempo) runs the world
local function tempoActive()local ok,t=pcall(require,'goku_tempo');return ok and type(t)=='table'and t.active==true end
local function dilation(pc)local d=1;pcall(function()d=L.gs():GetGlobalTimeDilation(pc)end);return finite(d)and d>0 and d or 1 end
local function timeEffect(pc,dil,real)
 if tempoActive()then once('tempo','PUNCH_TIERS time effects skipped while ZAMAN is on');return false end
 local now=os.clock()
 if S.time then S.time.untilAt=math.max(S.time.untilAt,now+real);pcall(function()L.gs():SetGlobalTimeDilation(pc,dil)end);return true end
 S.time={pc=pc,prev=dilation(pc),untilAt=now+real}
 if S.time.prev<.5 then S.time=nil;return false end -- someone else slowed the world: leave it
 pcall(function()L.gs():SetGlobalTimeDilation(pc,dil)end);return true
end
local function timeTick(now,force)
 if S.time and(force or now>=S.time.untilAt or now<S.time.untilAt-30)then local t=S.time;S.time=nil;pcall(function()L.gs():SetGlobalTimeDilation(t.pc,t.prev or 1)end)end
end
-- post process on the player's view camera (FollowCamera / Camera), every touched field restored exactly
local PPF={'ColorSaturation','ColorContrast','ColorGain','SceneFringeIntensity'}
local function camOf(pawn)
 for _,k in ipairs({'FollowCamera','Camera','CameraComponent'})do local c=L.prop(pawn,k);if L.valid(c)then return c end end
end
local function v4(t)if type(t)=='number'then return{X=t,Y=t,Z=t,W=1}end;return{X=t[1],Y=t[2],Z=t[3],W=1}end
local function ppBegin(pawn)
 if S.pp then return S.pp end
 local c=camOf(pawn);if not c then once('nocam','PUNCH_TIERS no view camera component for post process');return nil end
 local s=L.prop(c,'PostProcessSettings');if not s then return nil end
 local saved={w=L.prop(c,'PostProcessBlendWeight')}
 for _,k in ipairs(PPF)do
  local v=s[k];local o=s['bOverride_'..k]
  if type(v)=='number'then saved[k]=v else local ok,cp=pcall(function()return{X=v.X,Y=v.Y,Z=v.Z,W=v.W}end);saved[k]=ok and cp or nil end
  saved['bOverride_'..k]=o
 end
 S.pp={c=c,saved=saved};return S.pp
end
local function ppSet(vals)
 local p=S.pp;if not p or not L.valid(p.c)then return end
 pcall(function()
  local s=p.c:GetPropertyValue('PostProcessSettings')
  for k,v in pairs(vals)do s['bOverride_'..k]=true;s[k]=type(v)=='number'and k=='SceneFringeIntensity'and v or(type(v)=='table'and v.X and v or v4(v))end
  p.c:SetPostProcessBlendWeight(1)
 end)
end
local function ppEnd()
 local p=S.pp;S.pp=nil;if not p or not L.valid(p.c)then return end
 pcall(function()
  local s=p.c:GetPropertyValue('PostProcessSettings')
  for _,k in ipairs(PPF)do if p.saved[k]~=nil then s[k]=p.saved[k]end;if p.saved['bOverride_'..k]~=nil then s['bOverride_'..k]=p.saved['bOverride_'..k]end end
  if finite(p.saved.w)then p.c:SetPostProcessBlendWeight(p.saved.w)end
 end)
end
local function ppEffect(ctx,dur,stepFn)
 if not ppBegin(ctx.pawn)then return false end
 S.ppFx={untilAt=os.clock()+dur,step=stepFn};pcall(stepFn,0);return true
end
local function ppTick(now,force)
 local e=S.ppFx
 if e and(force or now>=e.untilAt or now<e.untilAt-30)then S.ppFx=nil;ppEnd();return end
 if e then pcall(e.step,now)end
end
-- sky lights dimmed (directional + sky light), restored exactly
local function skyTick(now,force)
 local s=S.sky;if not s then return end
 if force or now>=s.untilAt or now<s.untilAt-30 then S.sky=nil;for _,l in ipairs(s.lights)do if L.valid(l.c)then pcall(function()l.c:SetIntensity(l.v)end)end end end
end
local function skyDim(k,dur)
 if S.sky then S.sky.untilAt=math.max(S.sky.untilAt,os.clock()+dur);return end
 local lights={}
 for _,cls in ipairs({'DirectionalLightComponent','SkyLightComponent'})do local ok,list=pcall(FindAllOf,cls)
  for _,c in ipairs(ok and list or{})do if L.valid(c)and #lights<16 then local v=tonumber(L.prop(c,'Intensity'));if finite(v)then lights[#lights+1]={c=c,v=v}end end end end
 S.sky={lights=lights,untilAt=os.clock()+dur}
 for _,l in ipairs(lights)do pcall(function()l.c:SetIntensity(l.v*k)end)end
end
-- 1 s silence: a runtime SoundMix with the engine Master class at volume 0 (popped again); best effort
local function soundTick(now,force)
 local s=S.sound;if not s then return end
 if force or now>=s.untilAt or now<s.untilAt-30 then S.sound=nil;pcall(function()L.gs():PopSoundMixModifier(s.pc,s.mix)end);pcall(function()L.gs():ClearSoundMixClassOverride(s.pc,s.mix,s.class,.1)end)end
end
local function silence(pc,dur)
 if S.sound then return end
 local ok,why=pcall(function()
  local mixCls=StaticFindObject('/Script/Engine.SoundMix');local class=L.find('/Engine/EngineSounds/Master.Master','SoundClass')
  assert(L.valid(mixCls)and L.valid(class),'SoundMix / Master class')
  if not L.valid(S.mixObj)then S.mixN=(S.mixN or 0)+1;S.mixObj=StaticConstructObject(mixCls,pc,FName('GokuPunchSilence'..S.mixN),0,0,false,false,nil)end
  local mix=S.mixObj;assert(L.valid(mix),'mix')
  L.gs():SetSoundMixClassOverride(pc,mix,class,0,1,.05,true);L.gs():PushSoundMixModifier(pc,mix)
  S.sound={pc=pc,mix=mix,class=class,untilAt=os.clock()+dur}
 end)
 if not ok then once('silence','PUNCH_TIERS silence unavailable: '..tostring(why))end
end
local function quake(ctx,k,dur)S.quake={ctx=ctx,k=k,untilAt=os.clock()+dur,next=0}end
local function quakeTick(now)
 local q=S.quake;if not q then return end
 if now>=q.untilAt or now<q.untilAt-30 then S.quake=nil;return end
 if now>=q.next then q.next=now+.3;shake(q.ctx,q.k)end
end
local function toast(t,col,sec)pcall(function()require('goku_toast').push(t,col or{R=1,G=1,B=1},sec or 2.5)end)end
local function cmOfAny(a)local cm=L.prop(a,'CharacterMovement');if L.valid(cm)then return cm end end
-- ---------------------------------------------------------------- terrain (Kamehameha voxel carve, YIKIM switch respected)
local terrain
local function onGround(a)local cm=cmOfAny(a);if not cm then return false end;local ok,v=pcall(function()return cm:IsMovingOnGround()end);return ok and v==true end
-- ---------------------------------------------------------------- job 1390 CRATER_SHAPE (user 20:10 'krater boyutu arttikca estetikligi
--  bozuluyor', 20:11 'kraterin cok derin olmasina gerek yok'): a wide shallow bowl instead of one big sphere: depth = radius x 0.18
--  (min 0.5 m, max 6 m, never deeper than radius x 0.45), deepest in the centre. Small craters = one sphere cap with exactly that
--  depth; big ones = a centre cap + rings of capped spheres (each reaching the bowl depth at its spot), opened in 3 waves (0 / 0.1 /
--  0.2 s, terrain queue + its per-tick budget); 4-8 small irregular nicks with decreasing radius at the edge, a low rim of small
--  AddSphere mounds (r >= 5 m, when the native AddSphere works), dark dust on the floor. Radius table unchanged.
M.CRATER_DEPTH_K=.18;M.CRATER_DEPTH_MIN=.5;M.CRATER_DEPTH_MAX=6;M.CRATER_CUT_MAX=28;M.CRATER_MAX_CUTS=48;M.CRATER_RIM=true;M.CRATER_WAVE=.1
function M.craterDepth(r)
 r=tonumber(r)or 0;if r<=0 then return 0 end
 return math.min(r*.45,math.max(M.CRATER_DEPTH_MIN,math.min(M.CRATER_DEPTH_MAX,r*M.CRATER_DEPTH_K)))
end
local function lcg(seed)
 local s=math.floor(math.abs(tonumber(seed)or 1))%2147483646+1
 return function()s=(s*16807)%2147483647;return s/2147483647 end
end
-- cuts in a local frame (metres): x / y on the surface, z along the surface normal (out of the ground); kind 'cut' | 'add'
function M.craterPlan(r,voxelM,seed)
 local d=M.craterDepth(r);local cuts={};if d<=0 then return cuts,0 end
 local cutMax=math.max(1,math.min(M.CRATER_CUT_MAX,28*(tonumber(voxelM)or 1)))
 local rnd=lcg(seed)
 local function cut(x,y,depth,rho,wave,kind)cuts[#cuts+1]={x=x,y=y,z=(kind=='add')and depth or rho-depth,r=rho,wave=wave,kind=kind or'cut'}end
 local function bowl(x)local k=x/r;return d*math.max(0,1-k*k)end
 local function capR(rho,dep)return math.sqrt(math.max(0,2*rho*dep-dep*dep))end
 local Rs=(r*r+d*d)/(2*d)
 if Rs<=cutMax then cut(0,0,d,Rs,1)
 else
  local rho=cutMax;cut(0,0,d,rho,1)
  local x=0
  for k=1,10 do
   x=x+math.max(r*.1,.75*capR(rho,bowl(x)))
   if x>r*.9 or x+capR(rho,bowl(x))>r*1.12 then break end -- the bowl edge stays at the crater radius
   local dep=bowl(x);local n=math.min(12,math.max(3,math.ceil(2*math.pi*x/(1.2*math.max(.5,capR(rho,dep))))))
   local a0=rnd()*2*math.pi
   for i=1,n do local a=a0+i*2*math.pi/n;local xx=x*(1+(rnd()-.5)*.08);cut(xx*math.cos(a),xx*math.sin(a),bowl(xx),rho,(k%2==1)and 2 or 3)end
  end
 end
 -- irregular edge: 4..8 small nicks, decreasing radius
 local nn=4+math.floor(rnd()*5)
 for i=1,nn do
  local a=rnd()*2*math.pi;local x=r*(.78+.17*rnd());local rho=r*(.2-.1*(i-1)/(nn-1))
  local dep=math.max(.05,math.min(bowl(x)+.12*d,rho*.6));cut(x*math.cos(a),x*math.sin(a),dep,math.max(rho,dep*1.2),3)
 end
 -- low rim (small mounds just outside the edge)
 if M.CRATER_RIM and r>=5 then
  local a0=rnd()*2*math.pi
  for i=1,6 do local a=a0+i*math.pi/3+(rnd()-.5)*.4;local x=r*(1.03+.06*rnd());local rho=math.min(3,r*.07);cut(x*math.cos(a),x*math.sin(a),-rho*.7,rho,3,'add')end
 end
 while #cuts>M.CRATER_MAX_CUTS do table.remove(cuts)end
 return cuts,d
end
-- depth (m) of the carved bowl at local (x, y): union of the 'cut' spheres (mock / audit)
function M.craterDepthAt(cuts,x,y)
 local best=0
 for _,c in ipairs(cuts)do if c.kind=='cut'then local h2=c.r*c.r-(x-c.x)^2-(y-c.y)^2
  if h2>0 then local dep=-(c.z-math.sqrt(h2));if dep>best then best=dep end end end end
 return best
end
local voxLib,sphLib
local function vec3(v)local ok,r=pcall(function()return{X=v.X,Y=v.Y,Z=v.Z}end);if ok and r and finite(r.X)and finite(r.Y)and finite(r.Z)then return r end end
local function downHit(ctx,ign,p,up,down)
 local lib=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');if not L.valid(lib)then return nil end
 local list={};for _,a in ipairs(ign or{})do if L.valid(a)then list[#list+1]=a end end
 for _,a in ipairs({ctx.pawn,ctx.owner})do if L.valid(a)then list[#list+1]=a end end
 local hit={};local col={R=0,G=0,B=0,A=0}
 local ok,yes=pcall(function()return lib:LineTraceSingle(ctx.pawn,{X=p.X,Y=p.Y,Z=p.Z+up},{X=p.X,Y=p.Y,Z=p.Z-down},0,false,list,0,hit,true,col,col,0)end)
 if ok and yes then return vec3(hit.ImpactPoint)end
end
M.downHit=downHit
local carveLogs=0
local function terrainOf()
 if not terrain then local T=require('kamehameha_terrain')
  terrain=T.new(function(s)if tostring(s):find('KAME_TERRAIN sphere carve',1,true)then carveLogs=carveLogs+1;if carveLogs>3 then return end end;log(s)end)end -- job 1390: one carve line per cut was spam
 return terrain
end
-- at = surface point, n = unit surface normal (world up for ground), rm = radius (m); returns cuts queued (0 = no editable voxel ground)
local function carveBowl(ctx,at,n,rm,tag)
 if not L.valid(voxLib)then voxLib=StaticFindObject('/Script/Voxel.Default__VoxelBlueprintLibrary')end
 local w;pcall(function()w=voxLib:GetVoxelWorldContainingPosition(ctx.pawn,at)end)
 if not L.valid(w)then pcall(function()w=voxLib:GetVoxelWorldContainingPosition(ctx.pawn,{X=at.X-n.X*50,Y=at.Y-n.Y*50,Z=at.Z-n.Z*50})end)end
 if not L.valid(w)then return 0 end
 local vs=tonumber(L.prop(w,'VoxelSize'))or 100;if not finite(vs)or vs<=0 then vs=100 end
 local cuts,d=M.craterPlan(rm,vs/100,math.floor(at.X)+math.floor(at.Y)*7)
 local ax=math.abs(n.Z)<.9 and{X=0,Y=0,Z=1}or{X=1,Y=0,Z=0}
 local u={X=ax.Y*n.Z-ax.Z*n.Y,Y=ax.Z*n.X-ax.X*n.Z,Z=ax.X*n.Y-ax.Y*n.X};local ul=math.sqrt(u.X^2+u.Y^2+u.Z^2);u={X=u.X/ul,Y=u.Y/ul,Z=u.Z/ul}
 local v={X=n.Y*u.Z-n.Z*u.Y,Y=n.Z*u.X-n.X*u.Z,Z=n.X*u.Y-n.Y*u.X}
 local function world(c)return{X=at.X+(u.X*c.x+v.X*c.y+n.X*c.z)*100,Y=at.Y+(u.Y*c.x+v.Y*c.y+n.Y*c.z)*100,Z=at.Z+(u.Z*c.x+v.Z*c.y+n.Z*c.z)*100}end
 local T=terrainOf();local rims=0
 local function run(wave)
  for _,c in ipairs(cuts)do if c.wave==wave then
   if c.kind=='cut'then pcall(T.carveSphere,{actor=ctx.pawn},world(c),c.r*100)
   elseif M.RIM_OK~=false then
    if not L.valid(sphLib)then sphLib=StaticFindObject('/Script/Voxel.Default__VoxelSphereTools')end
    local ok,why=pcall(function()sphLib:AddSphere({},{},w,world(c),c.r*100,true,false,true,true)end)
    if ok then rims=rims+1 else M.RIM_OK=false;once('rim','PUNCH_TIERS CRATER rim AddSphere unavailable -> no rim ('..tostring(why)..')')end
   end
  end end
 end
 run(1);later(M.CRATER_WAVE,function()if L.valid(w)then run(2)end end)
 later(2*M.CRATER_WAVE,function()if L.valid(w)then run(3)
  local c=M.groundFxOn()and L.spawnFx(ctx.pawn,M.DUST_FX or DUST,world({x=0,y=0,z=-d*.6}),math.max(.06,math.min(1,rm*100/2000*.5))) -- dark matte dust on the floor (job 1392: smoke, not the glowing explosion)
  if L.valid(c)then for _,k in ipairs({'Color','User.Color'})do pcall(function()c:SetVariableLinearColor(FName(k),{R=.07,G=.055,B=.045,A=1})end)end
   S.fx[#S.fx+1]={c=c,t0=os.clock(),die=os.clock()+2.5}end end end)
 if(S.craterN or 0)<60 then S.craterN=(S.craterN or 0)+1
  log(string.format('PUNCH_TIERS CRATER %s r=%.1fm depth=%.1fm cuts=%d waves=3 rim=%s',tag or'?',rm,d,#cuts,M.CRATER_RIM and M.RIM_OK~=false and'on'or'off'))end
 return #cuts
end
M.carveBowl=function(...)return carveBowl(...)end
local function crater(ctx,at,m,target)
 local now=os.clock();if S.craterAt and now-S.craterAt<1.2 and now>=S.craterAt then return end;S.craterAt=now
 -- job 1389: independent of YIKIM; job 1390: shallow bowl on the ground under the hit
 local g=downHit(ctx,{target},at,60,400);if not g then return end
 pcall(M.carveBowl,ctx,g,{X=0,Y=0,Z=1},m,'hit')
end
-- ---------------------------------------------------------------- damage / kill / hide
local function suppress(a,sec)S.supp[fname(a)]=os.clock()+(sec or .35)end
local function hideAndKill(a)
 suppress(a,1);local hp=L.hp(a)
 local Mc=package.loaded['goku_cs_mercy'];local spared=Mc and Mc.ctx==0 and Mc.applies and Mc.applies(a) -- job 2213 MERHAMET: never hide a target the hit cannot defeat
 if not spared then pcall(function()a:SetActorHiddenInGame(true)end)end
 local dealt=L.damage(a,math.max(1,(tonumber(hp)or 1)*4+1),{explosion=true})
 return dealt
end
local function hostilesAt(ctx,center,radius,limit)
 local out={};local r2=radius*radius;local me='';pcall(function()me=L.prop(ctx.pawn,'PlayerReference'):GetFullName()end)
 for _,cls in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'})do
  local ok,all=pcall(FindAllOf,cls)
  for _,a in ipairs(ok and all or{})do
   if #out>=limit then return out end
   if L.enemy(a,ctx.pawn,me)then local q=loc(a);if q then local d=(q.X-center.X)^2+(q.Y-center.Y)^2+(q.Z-center.Z)^2;if d<=r2 then out[#out+1]={a=a,d=d,at=q}end end end
  end
 end
 return out
end
-- ---------------------------------------------------------------- flights (kinematic, swept)
local function writeFlights()
 local now=os.time();local lines={}
 for _,f in ipairs(S.flights)do if f.comp then lines[#lines+1]=f.name..'\t'..tostring(now+math.ceil((f.left or 4))+3)end end
 local s=table.concat(lines,'\n')
 if s~=S.flightFile then S.flightFile=s;wr(M.FLIGHT_FILE,s)end
end
local function cmOf(a)local cm=L.prop(a,'CharacterMovement');if L.valid(cm)then return cm end end
local function setMode(a,m)local cm=cmOf(a);if cm then pcall(function()cm:SetMovementMode(m,0)end)end end
local function zeroVel(a)local cm=cmOf(a);if cm then pcall(function()cm:SetPropertyValue('Velocity',{X=0,Y=0,Z=0})end)end end
local function ease(u)return 1-(1-u)*(1-u)end
function M.flightTime(distCm)return M.FLIGHT_SLOW*math.max(.25,math.min(1.6,.3+.45*math.log(distCm/100+1,10)))end -- job 1391: x2 time
-- job 1386 IMPACT: hit result helpers (UE4 Actor weak pointer / UE5 HitObjectHandle / component owner)
local function resolveObj(v)
 if v==nil then return nil end
 -- Claude 2026-11-22 job 2282 AACTOR_TYPE (user 15:44 'duzelt'; found by job 2281): UE4SS 3.0.1 types actors 'AActor' (components 'UObject'),
 --  so the old kind=='UObject' test dropped every hit ACTOR: no obstacle / impact actor, 'Beam contact: none'. Any object type is accepted
 --  now (IsValid decides); TrivialObject / plain values never pass.
 local ok,k=pcall(function()return v:type()end);if not ok or k=='TrivialObject'then return nil end
 if k~='FWeakObjectPtr'then if L.valid(v)then return v end;return nil end
 if k=='FWeakObjectPtr'then local g,o=pcall(function()return v:Get()end);if g and o and L.valid(o)then return o end end
end
local function hitObj(hit)
 if type(hit)~='table'then return nil end
 local o;pcall(function()o=resolveObj(hit.HitObjectHandle and hit.HitObjectHandle.Actor)end)
 if not o then pcall(function()o=resolveObj(hit.Actor)end)end
 if not o then pcall(function()local c=resolveObj(hit.Component);if c then o=resolveObj(c:GetOwner())end end)end
 return o
end
local function hitName(hit)local o=hitObj(hit);if not o then return'?'end;local n=className(o):gsub('_C$','');return n end
M.hitName=hitName
local function vecOf(v)local ok,r=pcall(function()return{X=v.X,Y=v.Y,Z=v.Z}end);if ok and r and finite(r.X)and finite(r.Y)and finite(r.Z)then return r end end
-- one impact per flight, >= M.IMPACT_GAP s apart: FX by tier + voxel sphere cut (editable voxel ground + YIKIM on)
-- ---------------------------------------------------------------- job 1391 IMPACT_FX (user 20:30): at the landing impact, sized by the
--  CRATER radius (no crater: non-voxel / dummy -> small fixed size), only spawned at the impact: rising dust cloud, low dust ring going
--  outwards, 4-10 flying stone chunks (owned StaticMeshActors, no collision, ballistic, shrink + destroyed after 2-4 s, <= 30 alive),
--  short ki flash + sparks in the target's aura colour (else warm white), hit-stop 0.05-0.1 s (global dilation; skipped while ZAMAN
--  is on, its own 0.5 s gap, not the 10 s heavy cooldown), deep thud (Sparking ZERO SE, lower pitch / louder with r). No shake.
M.IFX_MAX=24;M.ROCK_MAX=30;M.IFX_SMALL=1.5;M.HITSTOP_GAP=.5;M.HITSTOP_DIL=.05
M.ROCK_MESHES={'/Engine/BasicShapes/Cube.Cube','/Engine/BasicShapes/Cylinder.Cylinder','/Engine/BasicShapes/Sphere.Sphere'}
M.ROCK_MAT='/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial'
M.THUD={small={'SZ_HitLB','SZ_Smash'},big={'SZ_BlowOff','SZ_Smash'}}
local function clampN(x,a,b)if x<a then return a elseif x>b then return b end;return x end
-- pure sizes (mock tested): r = crater radius (m), 0 = no crater
-- job 1392 IMPACT_PHYSICAL (user 20:47 'yere carpinca elektrik patlamasi gibi bir efekt cikiyor, daha cok impact tarzinda, buyuden cok
--  fizik kurallarina uyalim'): no glowing / energy FX at the landing any more (no ki flash, no sparks, no NS_sUN / NS_Fx_Explosion08):
--  matte earth dust (Fantasy_Smoke NS_Smoke_Sphere, tinted brown-grey, no glow), a low ring of dust puffs pushed outwards, stone chunks
--  with gravity, bounce (restitution) and ground friction, settling dust; the flown target slides a few metres along the surface in its
--  flight direction and stops by friction (with a short dust trail). Hit-stop and thud kept. Sizes from the crater radius.
M.DUST_FX='/Game/Fantasy_Smoke_VFX/Effects/NS_Smoke_Sphere';M.DUST_COL={R=.34,G=.29,B=.23,A=1}
M.ROCK_REST=.3;M.ROCK_MU=.7;M.SLIDE_MU=.8;M.G=980;M.SLIDE_MIN=150;M.SLIDE_MAX_K=12;M.TRAIL_MAX=4
function M.impactFxPlan(r,seed)
 local cr=(tonumber(r)or 0)>0;local s=cr and r or M.IFX_SMALL
 local rnd=lcg(seed or 1)
 local p={size=s,crater=cr,
  cloud=clampN(s*100/2000*.8,.08,1.6),cloud2=clampN(s*100/2000*.6,.06,1.2),cloudUp=80+s*12,settle=clampN(s*100/2000*1.1,.1,2),
  ringN=cr and math.min(8,4+math.floor(s/6))or 4,ringR=math.max(150,s*90),ringScale=clampN(s*100/2000*.3,.05,.6),ring2=cr and s>=5,
  rocks=cr and math.min(10,4+math.floor(s/5))or 4,rockScale=clampN(.12+.018*s,.12,.8),
  stop=cr and math.min(.1,.05+s/800)or .05,pitch=clampN(1.1-s/60,.6,1.1),vol=clampN(.6+s/40,.6,1.6),rockList={},
  slideMax=M.SLIDE_MIN+s*M.SLIDE_MAX_K}
 for i=1,p.rocks do
  local a=rnd()*2*math.pi;local out=(250+s*22)*(.6+.8*rnd());local up=(380+s*28)*(.7+.6*rnd())
  p.rockList[i]={a=a,out=out,up=up,life=2+2*rnd(),sx=.7+.6*rnd(),sy=.7+.6*rnd(),sz=.6+.5*rnd(),spin={P=(rnd()-.5)*720,Y=(rnd()-.5)*720,R=(rnd()-.5)*720}}
 end
 return p
end
-- slide along the surface (pure): impact speed v (cm/s), flight dir, surface normal -> {dir, dist, v0, decel} or nil
function M.slidePlan(v,dir,n,maxCm)
 local dn=dir.X*n.X+dir.Y*n.Y+dir.Z*n.Z
 local h={X=dir.X-n.X*dn,Y=dir.Y-n.Y*dn,Z=dir.Z-n.Z*dn};local hl=math.sqrt(h.X^2+h.Y^2+h.Z^2)
 if not finite(v)or v<=0 or hl<.15 or n.Z<.7 then return nil end -- straight down / walls: no slide
 local vt=v*hl;local decel=M.SLIDE_MU*M.G
 local d=math.max(M.SLIDE_MIN,math.min(maxCm or 600,vt*vt/(2*decel)))
 return{dir={X=h.X/hl,Y=h.Y/hl,Z=h.Z/hl},dist=d,v0=math.sqrt(2*decel*d),decel=decel,t=math.sqrt(2*decel*d)/decel}
end
-- one rock physics step (pure): gravity, bounce on the floor (restitution), ground friction
function M.rockStep(r,dt)
 local g=M.G
 r.v.Z=r.v.Z-g*dt
 r.p={X=r.p.X+r.v.X*dt,Y=r.p.Y+r.v.Y*dt,Z=r.p.Z+r.v.Z*dt}
 if r.p.Z<=r.floor then
  r.p.Z=r.floor
  if r.v.Z<-60 then r.v.Z=-r.v.Z*M.ROCK_REST;r.v.X=r.v.X*.8;r.v.Y=r.v.Y*.8;r.spin={P=r.spin.P*.6,Y=r.spin.Y*.6,R=r.spin.R*.6}
  else r.v.Z=0
   local hv=math.sqrt(r.v.X^2+r.v.Y^2);local dv=M.ROCK_MU*g*dt
   if hv<=dv then r.v.X,r.v.Y=0,0;r.spin={P=r.spin.P*.8,Y=r.spin.Y*.8,R=r.spin.R*.8}else r.v.X=r.v.X*(hv-dv)/hv;r.v.Y=r.v.Y*(hv-dv)/hv end
  end
 end
 return r
end
S.ifx={};S.rocks={};S.slides={} -- job 1392: + target slides
local function ifx(ctx,path,at,scale,life,size,col,glow)
 if #S.ifx>=M.IFX_MAX then return nil end
 local c=L.spawnFx(ctx.pawn,path,at,scale);if not L.valid(c)then return nil end
 if size then for _,k in ipairs({'EffectSize','User.EffectSize'})do pcall(function()c:SetVariableFloat(FName(k),size)end)end end
 if glow then for _,k in ipairs({'ScaleColor','User.ScaleColor'})do pcall(function()c:SetVariableFloat(FName(k),glow)end)end end
 if col then for _,k in ipairs({'Color','User.Color'})do pcall(function()c:SetVariableLinearColor(FName(k),col)end)end end
 local now=os.clock();S.ifx[#S.ifx+1]={c=c,t0=now,die=now+(life or 2),soft=now+math.max(.2,(life or 2)-1.5)};return c
end
local function ifxTick(now)for i=#S.ifx,1,-1 do local x=S.ifx[i] -- job 1392: Deactivate first (particles settle / fade), removed at die
 if x.soft and now>=x.soft and not x.off then x.off=true;pcall(function()x.c:Deactivate()end)end
 if now>=x.die or now<x.t0 then L.killFx(x.c);table.remove(S.ifx,i)end end end
M.ifxTick=ifxTick
local rockMesh,rockMat,rockTried
local function rockAssets()
 if L.valid(rockMesh)then return rockMesh end
 -- Claude 2026-11-15 job 1520 (audit #8): was a synchronous LoadAsset in the impact path; now goku_skill_preload.get (resident -> used, else queued for the
 --  idle loader and skipped this time, never blocking; a later impact uses it)
 local okP,SP=pcall(require,'goku_skill_preload');if not(okP and type(SP)=='table'and SP.get)then SP=nil end
 local function get(p,cls)if SP then return SP.get(p,cls)end;return StaticFindObject(p)end
 for _,p in ipairs(M.ROCK_MESHES)do local o=get(p,'StaticMesh');if L.valid(o)then rockMesh=o;break end end
 if not L.valid(rockMat)then local m=get(M.ROCK_MAT,'Material');rockMat=L.valid(m)and m or nil end
 if not rockMesh and not rockTried then rockTried=true;once('rocks','PUNCH_TIERS IMPACT_FX stone mesh not resident yet -> queued for the idle preload, no chunks this time')end
 return rockMesh
end
local function rockKill(r)pcall(function()if L.valid(r.a)then r.a:K2_DestroyActor()end end)end
local function debrisLoop()
 local now=os.clock();if S.debrisAt and(now-S.debrisAt>1 or now<S.debrisAt)then pcall(M.afterGap,now)end;local dt=math.max(0,math.min(.05,now-(S.debrisAt or now)));S.debrisAt=now
 local ctx=S.debrisCtx;local k=1;if ctx then k=math.min(1,dilation(ctx.pc))end;dt=dt*k
 timeTick(now);ifxTick(now) -- hit-stop restore + impact FX cleanup at 16 ms accuracy
 for i=#S.rocks,1,-1 do local r=S.rocks[i]
  r.t=r.t+dt
  if r.t>=r.life or not L.valid(r.a)then rockKill(r);table.remove(S.rocks,i)
  else
   M.rockStep(r,dt) -- job 1392: gravity + bounce + friction
   r.rot={Pitch=r.rot.Pitch+r.spin.P*dt,Yaw=r.rot.Yaw+r.spin.Y*dt,Roll=r.rot.Roll+r.spin.R*dt}
   local w=r.w -- job 1534 PERF: no engine call when nothing changed (a resting rock, or the world slowed to ~0 by ZAMAN)
   if not w or math.abs(r.p.X-w.X)+math.abs(r.p.Y-w.Y)+math.abs(r.p.Z-w.Z)>.5 or math.abs(r.rot.Pitch-w.P)+math.abs(r.rot.Yaw-w.W)+math.abs(r.rot.Roll-w.R)>.5 then
    r.w={X=r.p.X,Y=r.p.Y,Z=r.p.Z,P=r.rot.Pitch,W=r.rot.Yaw,R=r.rot.Roll}
    pcall(function()r.a:K2_SetActorLocationAndRotation(r.p,r.rot,false,{},true)end)
   end
   local left=r.life-r.t;if left<.6 then local q=math.max(.05,left/.6)*r.s;if not r.wq or math.abs(q-r.wq)>r.s*.01 then r.wq=q;pcall(function()r.c:SetWorldScale3D({X=q*r.sx,Y=q*r.sy,Z=q*r.sz})end)end end
  end
 end
 -- job 1392: the target slides along the surface and stops by friction (swept; a wall / rock stops it); short dust trail
 for i=#S.slides,1,-1 do local s=S.slides[i]
  local step=math.min(s.left,s.v*dt);local stop=not L.valid(s.a)or step<=0
  local tiny=not stop and step<.5 -- job 1534 PERF: a sub-5 mm step (world slowed by ZAMAN) only advances the slide clock, no engine call
  if tiny then s.v=s.v-s.decel*dt;if s.v<=0 then stop=true end end
  if not stop and not tiny then
   local want={X=s.p.X+s.dir.X*step,Y=s.p.Y+s.dir.Y*step,Z=s.p.Z+s.dir.Z*step}
   pcall(function()s.a:K2_SetActorLocation(want,true,{},true)end);zeroVel(s.a)
   local q=loc(s.a)or want;local got=math.sqrt((q.X-s.p.X)^2+(q.Y-s.p.Y)^2+(q.Z-s.p.Z)^2)
   s.p=q;s.left=s.left-step;s.v=s.v-s.decel*dt
   if step>5 and got<step*.3 then stop=true end
   s.next=s.next-got;if s.next<=0 and s.trail<M.TRAIL_MAX then s.next=100;s.trail=s.trail+1;ifx(s.ctx,M.DUST_FX,{X=q.X,Y=q.Y,Z=q.Z-60},.06,1.8,nil,s.col)end
   if s.v<=0 or s.left<=0 then stop=true end
  end
  if stop then if L.valid(s.a)then setMode(s.a,3)end;table.remove(S.slides,i)end
 end
 if #S.rocks==0 and not S.time and #S.ifx==0 and #S.slides==0 then S.debrisOn=false;return true end
end
local function debrisStart(ctx)
 S.debrisCtx=ctx
 local now=os.clock()
 if not S.debrisOn or now-(S.debrisAt or now)>1 or now<(S.debrisAt or now)then S.debrisOn=true;S.debrisAt=now;S.debrisGen=(S.debrisGen or 0)+1;local gen=S.debrisGen
  require('goku_travel_guard').loop(16,function()if gen~=S.debrisGen then return true end;return debrisLoop()end,'goku_cs_punch_debris')end -- job 1534 PERF: a restarted loop retires the old one (paused loops used to pile up, 16 ms each) -- watchdog: a loop stopped by travel is restarted
end
local function spawnRock(ctx,at,R,u,v,n)
 if #S.rocks>=M.ROCK_MAX then return false end
 local mesh=rockAssets();if not mesh then return false end
 local world;pcall(function()world=ctx.pawn:GetWorld()end);if not L.valid(world)then return false end
 local dir={X=u.X*math.cos(R.a)+v.X*math.sin(R.a),Y=u.Y*math.cos(R.a)+v.Y*math.sin(R.a),Z=u.Z*math.cos(R.a)+v.Z*math.sin(R.a)}
 local p={X=at.X+n.X*40+dir.X*30,Y=at.Y+n.Y*40+dir.Y*30,Z=at.Z+n.Z*40+dir.Z*30}
 local rot={Pitch=R.spin.P,Yaw=R.spin.Y,Roll=R.spin.R}
 local a;pcall(function()a=world:SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),p,rot)end);if not L.valid(a)then return false end
 local c=L.prop(a,'StaticMeshComponent')
 pcall(function()c:SetMobility(2);c:SetCollisionEnabled(0);c:SetCastShadow(false);c:SetStaticMesh(mesh)end) -- no collision: never pushes the player
 if rockMat then pcall(function()local mid=c:CreateDynamicMaterialInstance(0,rockMat,FName('None'));if L.valid(mid)then mid:SetVectorParameterValue(FName('Color'),{R=.18,G=.14,B=.1,A=1})end end)end
 local s=R.s;pcall(function()c:SetWorldScale3D({X=s*R.sx,Y=s*R.sy,Z=s*R.sz})end)
 S.rocks[#S.rocks+1]={a=a,c=c,p=p,v={X=dir.X*R.out+n.X*R.up,Y=dir.Y*R.out+n.Y*R.up,Z=dir.Z*R.out+n.Z*R.up},rot=rot,spin=R.spin,t=0,life=R.life,s=s,sx=R.sx,sy=R.sy,sz=R.sz,floor=at.Z-30}
 return true
end
local function auraOf(a)
 for _,k in ipairs({'AuraColor','KiColor','Aura Color','AuraColour'})do local c=L.prop(a,k)
  local ok,col=pcall(function()return{R=c.R,G=c.G,B=c.B,A=1}end)
  if ok and col and finite(col.R)and finite(col.G)and finite(col.B)and(col.R+col.G+col.B)>.05 then return col,k end end
 return{R=1,G=.88,B=.55,A=1},'default'
end
M.auraOf=auraOf
local function hitStop(ctx,sec)
 local now=os.clock()
 if S.hsAt and now-S.hsAt<M.HITSTOP_GAP and now>=S.hsAt then return false end
 if tempoActive()then once('hstempo','PUNCH_TIERS IMPACT_FX hit-stop skipped while ZAMAN is on');return false end
 S.hsAt=now;return timeEffect(ctx.pc,M.HITSTOP_DIL,sec)==true
end
-- job 1488: bare (no ground impact FX) only when YERE CARPMA EFEKTLERI is KAPALI; VURUS EFEKTLERI KAPALI keeps them (logged)
function M.groundBare(what)local on=M.groundFxOn()
 if on and not M.fxOn()and(S.keptN or 0)<20 then S.keptN=(S.keptN or 0)+1;log('PUNCH_TIERS IMPACT_FX kept (hit fx off) '..tostring(what or'impact'))end
 return not on end
-- job 1488 LAND_SFX: DBSZ landing sound for a ground impact (true = played, then no SZ thud); land = {big=bool, why=text}
function M.landSfx(ctx,f,at,p,land)
 local big;if type(land)=='table'and land.big~=nil then big=land.big==true else big=(type(p)=='table'and tonumber(p.size)or 0)>=5 end
 local ok,played=pcall(function()return require('dbsz_sfx').playLand(big,at,ctx and ctx.pawn or nil,type(land)=='table'and land.why or'impact')end)
 return ok and played==true end
local function impactFx(ctx,f,at,n,r,bare,land)
 local p=M.impactFxPlan(r,math.floor(at.X)+math.floor(at.Y)*3)
 local ax=math.abs(n.Z)<.9 and{X=0,Y=0,Z=1}or{X=1,Y=0,Z=0}
 local u={X=ax.Y*n.Z-ax.Z*n.Y,Y=ax.Z*n.X-ax.X*n.Z,Z=ax.X*n.Y-ax.Y*n.X};local ul=math.sqrt(u.X^2+u.Y^2+u.Z^2);u={X=u.X/ul,Y=u.Y/ul,Z=u.Z/ul}
 local v={X=n.Y*u.Z-n.Z*u.Y,Y=n.Z*u.X-n.X*u.Z,Z=n.X*u.Y-n.Y*u.X}
 local function off(x,y,z)return{X=at.X+u.X*x+v.X*y+n.X*z,Y=at.Y+u.Y*x+v.Y*y+n.Y*z,Z=at.Z+u.Z*x+v.Z*y+n.Z*z}end
 local col=M.DUST_COL
 if bare then -- job 1402b VURUS EFEKTLERI KAPALI: no dust / ring / stones / hit-stop / thud; the friction slide (movement) stays, no trail
  if f.a and f.dir and not f.dummy then local sl=M.slidePlan((f.dist or 0)/math.max(.1,f.T0 or f.T or 1),f.dir,n,p.slideMax) --[[ job 1411b: x1 speed ]]
   if sl and L.valid(f.a)then local q=loc(f.a);if q then S.slides[#S.slides+1]={a=f.a,name=f.name,p=q,dir=sl.dir,v=sl.v0,decel=sl.decel,left=sl.dist,trail=M.TRAIL_MAX,next=0,col=col,ctx=ctx};debrisStart(ctx)end end
  end
  pcall(M.landSfx,ctx,f,at,p,land) -- job 1488: the DBSZ landing sound follows SESLER, not this row
  return p,0
 end
 -- 1 matte earth dust cloud, rising a little and settling
 ifx(ctx,M.DUST_FX,off(0,0,40),p.cloud,4,nil,col)
 later(.3,function()ifx(ctx,M.DUST_FX,off(0,0,p.cloudUp),p.cloud2,3.5,nil,col)end)
 later(1.2,function()ifx(ctx,M.DUST_FX,off(0,0,15),p.settle,3.5,nil,col)end) -- settling dust, low and wide
 -- 2 low dust ring pushed outwards (two rings: at the edge, then further out)
 for i=1,p.ringN do local a=i*2*math.pi/p.ringN;ifx(ctx,M.DUST_FX,off(math.cos(a)*p.ringR,math.sin(a)*p.ringR,20),p.ringScale,2.5,nil,col)end
 if p.ring2 then later(.2,function()for i=1,p.ringN do local a=(i+.5)*2*math.pi/p.ringN;ifx(ctx,M.DUST_FX,off(math.cos(a)*p.ringR*1.5,math.sin(a)*p.ringR*1.5,15),p.ringScale*.8,2.2,nil,col)end end)end
 -- 3 stone chunks (gravity, bounce, friction: M.rockStep)
 local made=0
 for _,R in ipairs(p.rockList)do R.s=p.rockScale;if spawnRock(ctx,at,R,u,v,n)then made=made+1 end end
 -- target slide along the surface (friction)
 local slid=nil
 if f.a and f.dir and not f.dummy then
  local sp=(f.dist or 0)/math.max(.1,f.T0 or f.T or 1) -- job 1411b PUNCH_SPEED: slide from the x1 speed (not longer when faster)
  local sl=M.slidePlan(sp,f.dir,n,p.slideMax)
  if sl and L.valid(f.a)then local q=loc(f.a)
   if q then S.slides[#S.slides+1]={a=f.a,name=f.name,p=q,dir=sl.dir,v=sl.v0,decel=sl.decel,left=sl.dist,trail=0,next=0,col=col,ctx=ctx};slid=sl end end
 end
 -- 9 hit-stop, 10 thud
 local stopped=hitStop(ctx,p.stop)
 local snd=p.size>=12 and M.THUD.big or M.THUD.small
 local okL,landed=pcall(M.landSfx,ctx,f,at,p,land) -- job 1488 LAND_SFX (SESLER DRAGON BALL)
 if not(okL and landed)then pcall(function()require('dbsz_sfx').play(snd,f.a,p.vol,p.pitch)end)end
 debrisStart(ctx)
 if(S.ifxN or 0)<60 then S.ifxN=(S.ifxN or 0)+1
  log(string.format('PUNCH_TIERS IMPACT_FX r=%.1fm%s dust=%.2f ring=%d rocks=%d slide=%s stop=%s pitch=%.2f vol=%.2f (physical)',p.size,p.crater and''or' (no crater, small)',p.cloud,p.ringN,made,slid and string.format('%.1fm',slid.dist/100)or'-',stopped and string.format('%.2fs',p.stop)or'skip',p.pitch,p.vol))end
 return p,made
end
M.impactFx=function(...)return impactFx(...)end
local function impact(ctx,f,at,hit)
 if f.cratered then return end;f.cratered=true
 local now=os.clock()
 if S.impactAt and now-S.impactAt<M.IMPACT_GAP and now>=S.impactAt then return end
 S.impactAt=now
 local tier=f.tier or 1;local m=M.impactRadius(tier);local vis=f.vis or 1
 local n=type(hit)=='table'and vecOf(hit.ImpactNormal)or nil
 if not n or n.X*n.X+n.Y*n.Y+n.Z*n.Z<.25 then n={X=-f.dir.X,Y=-f.dir.Y,Z=-f.dir.Z}end
 -- job 1391: the fixed 1387 dust puff is replaced by the crater-sized impact FX below (still no tier FX / shake here)
 local surface='no-crater'
 if m>0 then
  local T=require('kamehameha_terrain')
  if f.dummy then surface='dummy'
  else
   local nn=(n.Z>.7)and{X=0,Y=0,Z=1}or n -- job 1390: shallow bowl (ground: world up)
   local ok,cuts=pcall(M.carveBowl,ctx,at,nn,m,'impact')
   surface=(ok and(tonumber(cuts)or 0)>0)and'voxel'or'nonvoxel'
  end
 end
 pcall(impactFx,ctx,f,at,(n.Z>.7)and{X=0,Y=0,Z=1}or n,surface=='voxel'and m or 0,M.groundBare('punch impact'),{big=m>=5,why='punch impact '..className(f.a)}) -- job 1391; job 1488: bare only when YERE CARPMA EFEKTLERI KAPALI
 if(S.impactN or 0)<60 then S.impactN=(S.impactN or 0)+1
  local what=hitName(hit);if what=='?'and f.what then what=f.what end
  log(string.format('PUNCH_TIERS IMPACT tier %d %s r=%.1fm (crater + impact fx) (%s, %s %s)',tier,surface,(surface=='voxel'and m or 0),what,className(f.a),f.mode))end
 return surface
end
M.impact=function(ctx,f,at,hit)return impact(ctx,f,at,hit)end
local function endFlight(f,ctx,why)
 f.done=true
 if why=='impact'and f.at then pcall(impact,ctx,f,f.at,f.hit)end -- job 1386: every mode / tier (FX; voxel cut from tier 3)
 if f.mode=='kb'then setMode(f.a,f.keepFly and 5 or 3) -- job 1710: a player hit while flying keeps flying
  if why~='impact'then pcall(function()f.a:LaunchCharacter({X=f.dir.X*600,Y=f.dir.Y*600,Z=math.min(0,f.dir.Z)*600},true,true)end)end
 elseif f.mode=='orbit'and why=='impact'then setMode(f.a,3);zeroVel(f.a);log('PUNCH_TIERS ORBIT '..className(f.a)..' stays on the surface (no defeat)') -- job 1389
 elseif f.mode=='orbit'then local Mc=f.byOther and package.loaded['goku_cs_mercy'];if Mc and Mc.other then pcall(Mc.other,hideAndKill,f.a)else pcall(hideAndKill,f.a)end;log('PUNCH_TIERS ORBIT '..className(f.a)..' defeated')
 end
end
-- job 1389: ground under a point (down trace), nil when none
local groundLib
function M.groundAt(ctx,f,x,y,z)
 if not L.valid(groundLib)then groundLib=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')end;if not L.valid(groundLib)then return nil end
 local ign={f.a};for _,p in ipairs({ctx.pawn,ctx.owner})do if L.valid(p)then ign[#ign+1]=p end end
 local hit={};local col={R=0,G=0,B=0,A=0}
 local ok,yes=pcall(function()return groundLib:LineTraceSingle(ctx.pawn,{X=x,Y=y,Z=z+5000},{X=x,Y=y,Z=z-50000},0,false,ign,0,hit,true,col,col,0)end)
 if ok and yes then return vecOf(hit.ImpactPoint)end
end
local function fallBack(ctx,f)
 local P=f.anchor or loc(ctx.pawn)or f.start;local fw=M.dirFromRotation({Pitch=0,Yaw=f.yaw or 0}) -- job 1710: a player launched by an NPC lands beyond that NPC (its spot at the hit)
 local h=math.sqrt(f.dir.X*f.dir.X+f.dir.Y*f.dir.Y);if h>.2 then fw={X=f.dir.X/h,Y=f.dir.Y/h,Z=0}end -- projection of the flight direction
 local hh=90;pcall(function()local v=L.prop(f.a,'CapsuleComponent'):GetScaledCapsuleHalfHeight();if finite(v)and v>0 then hh=v end end)
 local x,y=P.X+fw.X*4000,P.Y+fw.Y*4000;local g=M.groundAt(ctx,f,x,y,P.Z);local where='ahead'
 if not g then x,y=P.X+fw.X*400,P.Y+fw.Y*400;g=M.groundAt(ctx,f,x,y,P.Z);where='player'end
 local to=g and{X=g.X,Y=g.Y,Z=g.Z+100+hh}or{X=x,Y=y,Z=P.Z+100};if not g then where='no ground'end
 pcall(function()f.a:K2_SetActorLocation(to,false,{},true)end);pcall(function()f.a:SetActorHiddenInGame(false)end)
 setMode(f.a,f.keepFly and 5 or 3);zeroVel(f.a);f.done=true -- job 1710: a player hit while flying keeps flying
 log(string.format('PUNCH_TIERS FAR %s falls back on the ground (%s, z=%.0f)',className(f.a),where,to.Z))
end
-- job 1411b PUNCH_SPEED anti-tunnelling: line trace of one flight step (before -> want), nil when free / short / no trace
local tunLib
function M.tunnelGuard(ctx,f,a,b)
 local d={X=b.X-a.X,Y=b.Y-a.Y,Z=b.Z-a.Z};local l=math.sqrt(dot(d,d))
 if not finite(l)or l<M.TUNNEL_STEP then return nil end
 if not L.valid(tunLib)then tunLib=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')end;if not L.valid(tunLib)then return nil end
 local ign={f.a};for _,p in ipairs({ctx.pawn,ctx.owner})do if L.valid(p)then ign[#ign+1]=p end end
 for _,c in ipairs(S.comps or{})do if L.valid(c)then ign[#ign+1]=c end end
 for _,g in ipairs(S.flights)do if g~=f and L.valid(g.a)then ign[#ign+1]=g.a end end
 local hit={};local col={R=0,G=0,B=0,A=0}
 local ok,yes=pcall(function()return tunLib:LineTraceSingle(ctx.pawn,a,b,0,false,ign,0,hit,true,col,col,0)end)
 if not(ok and yes)then return nil end
 local p=vecOf(hit.ImpactPoint);if not p then return nil end
 local cr=40;pcall(function()local v=L.prop(f.a,'CapsuleComponent'):GetScaledCapsuleRadius();if finite(v)and v>0 then cr=v end end)
 return{want=M.clampSeg(a,b,p,cr+5),p=p,hit=hit,what=hitName(hit)}
end
local function flightStep(ctx,f,dt)
 if not L.valid(f.a)then f.done=true;return end
 if f.player and f.phase~='away'then pcall(M.noChase,ctx,f.a,false)end -- job 1390: no chase while it flies
 f.left=(f.left or 0)
 if f.phase=='away'then
  f.awayLeft=f.awayLeft-dt
  if f.awayLeft<=0 then fallBack(ctx,f)end -- job 1389: back ON THE GROUND (no 150 m drop)
  return
 end
 f.t=f.t+dt;local u=math.min(1,f.t/f.T);local s=ease(u)
 local want={X=f.start.X+f.dir.X*f.dist*s,Y=f.start.Y+f.dir.Y*f.dist*s,Z=f.start.Z+f.dir.Z*f.dist*s}
 local before=loc(f.a);local hit={}
 local tun=nil -- job 1411b PUNCH_SPEED: fast flights trace the step first, a surface clamps it (no tunnelling through walls / ground)
 if(f.spd or 1)>1 and before then local okT,r=pcall(M.tunnelGuard,ctx,f,before,want);if okT and r then tun=r;want=r.want end end
 pcall(function()f.a:K2_SetActorLocation(want,true,hit,true)end);zeroVel(f.a)
 local after=loc(f.a)
 if tun then f.at=tun.p;f.hit=tun.hit;u=1;f.blocked=true;f.what=tun.what~='?'and tun.what or f.what -- job 1411b: ends here, one impact
  if(S.tunN or 0)<30 then S.tunN=(S.tunN or 0)+1;log(string.format('PUNCH_TIERS SPEED x%s %s stopped on %s (step trace, no tunnelling)',M.speedFmt(f.spd),className(f.a),tostring(tun.what)))end end
 f.left=(1-u)*f.T+(f.mode=='far'and M.FAR_HIDE or 0)
 if before and after then
  local req=math.sqrt((want.X-before.X)^2+(want.Y-before.Y)^2+(want.Z-before.Z)^2)
  local got=math.sqrt((after.X-before.X)^2+(after.Y-before.Y)^2+(after.Z-before.Z)^2)
  local hb=false;pcall(function()hb=hit.bBlockingHit==true and hit.bStartPenetrating~=true end)
  if u>.02 and req>20 and(got<req*.35 or(hb and got<req*.9))then f.at=vecOf(hit.ImpactPoint)or after;f.hit=hit;u=1;f.blocked=true end -- job 1386: sweep hit
 end
 if u>=1 and not f.blocked and f.aimHit then f.at=f.surf or after or f.dest;f.hit=f.surfHit;f.blocked=true end -- job 1386: arrived on the aimed surface
 if u>=1 then
  if f.mode=='far'and f.blocked then if f.at then pcall(impact,ctx,f,f.at,f.hit)end -- job 1389: surface reached -> stays there
   setMode(f.a,f.keepFly and 5 or 3);zeroVel(f.a);f.done=true;log('PUNCH_TIERS FAR '..className(f.a)..' stays on the surface (no hiding)')
  elseif f.mode=='far'then
   if not f.noHide then pcall(function()f.a:SetActorHiddenInGame(true)end)end;f.phase='away';f.awayLeft=M.FAR_HIDE;zeroVel(f.a) -- job 1710: the player's own body is never hidden
  else endFlight(f,ctx,f.blocked and'impact'or'end')end
 end
end
local flightCtx
local function flightLoop()
 local now=os.clock();if S.flightAt and(now-S.flightAt>1 or now<S.flightAt)then pcall(M.afterGap,now)end;local dtReal=math.max(0,math.min(.1,now-(S.flightAt or now)));S.flightAt=now
 local ctx=flightCtx;if not ctx or #S.flights==0 then S.flightLoop=false;writeFlights();return true end
 local dt=dtReal*math.min(1,dilation(ctx.pc))
 for i=#S.flights,1,-1 do local f=S.flights[i]
  local ok,why=pcall(flightStep,ctx,f,dt);if not ok then f.done=true;once('fl'..tostring(why),'PUNCH_TIERS flight '..tostring(why))end
  if f.done then pcall(M.releaseIgnore,f);table.remove(S.flights,i)end
 end
 if now-S.lastFlightWrite>.5 then S.lastFlightWrite=now;writeFlights()end
 if #S.flights==0 then S.flightLoop=false;writeFlights();return true end
end
local function flying(a)local n=fname(a);for _,f in ipairs(S.flights)do if f.name==n then return true end end;return false end
M.flying=flying
-- job 1383 NO_DRAG: the flying target and the player's capsules ignore each other while it flies (restored M.IGNORE_HOLD s later)
local function prims(a)
 local out,seen={},{}
 for _,c in ipairs({L.prop(a,'CapsuleComponent'),(function()local ok,r=pcall(function()return a:K2_GetRootComponent()end);if ok then return r end end)()})do
  if L.valid(c)then local n=fname(c);if not seen[n]then seen[n]=true;out[#out+1]=c end end
 end
 return out
end
function M.ignorePair(a,b,on)
 local n=0
 for _,c in ipairs(prims(a))do if pcall(function()c:IgnoreActorWhenMoving(b,on)end)then n=n+1 end end
 for _,c in ipairs(prims(b))do if pcall(function()c:IgnoreActorWhenMoving(a,on)end)then n=n+1 end end
 return n
end
local function playerActors(ctx)local out={};local seen={}
 for _,a in ipairs({ctx.pawn,ctx.owner})do if L.valid(a)then local n=fname(a);if not seen[n]then seen[n]=true;out[#out+1]=a end end end
 return out
end
local function same(a,b)if not(L.valid(a)and L.valid(b))then return false end;return fname(a)==fname(b)end
-- the player's native melee lock / chase on this target (LockONActor, ClosestActor, LockedOnEnemy): the game's own reset first, else nil
M.LOCKS={{'LockONActor','StopLockOn'},{'ClosestActor','ResetClosestActor'},{'LockedOnEnemy',nil},{'VanishTarget',nil}}
function M.unlock(ctx,target)
 local done={}
 for _,p in ipairs(playerActors(ctx))do
  local hit=false
  for _,lk in ipairs(M.LOCKS)do
   if same(L.prop(p,lk[1]),target)then hit=true
    if lk[2]then pcall(function()p[lk[2]](p)end)end
    if same(L.prop(p,lk[1]),target)then pcall(function()p:SetPropertyValue(lk[1],nil)end)end
    if lk[1]=='LockONActor'and L.prop(p,'TargetLocked')==true and not L.valid(L.prop(p,'LockONActor'))then pcall(function()p:SetPropertyValue('TargetLocked',false)end)end
    done[#done+1]=lk[1]..(same(L.prop(p,lk[1]),target)and'(kaldi)'or'')
   end
  end
  if hit then pcall(function()p:StopLocationEnemy()end)end
 end
 if #done>0 then once('unlock'..table.concat(done,','),'PUNCH_TIERS NO_DRAG player lock dropped: '..table.concat(done,', '))end
 return done
end
-- flight start at least M.FRONT_MIN in front of the attacker along the knockback direction (no overlap with the player)
function M.frontStart(start,P,dir,min)
 if not P then return start,false end
 local along=(start.X-P.X)*dir.X+(start.Y-P.Y)*dir.Y+(start.Z-P.Z)*dir.Z
 if along>=min then return start,false end
 local k=min-along
 return{X=start.X+dir.X*k,Y=start.Y+dir.Y*k,Z=start.Z+dir.Z*k},true
end
local function releaseIgnore(f)
 if f.ignRel or not f.ign then return end;f.ignRel=true
 -- job 1534 STALE_HANDLE: names now, the objects are looked up again when it runs (the target may be gone by then)
 local an=f.name;local pn={};for _,p in ipairs(f.ign)do if L.valid(p)then pn[#pn+1]=fname(p)end end
 later(M.IGNORE_HOLD,function()local T=require('goku_travel_guard');local a=T.refind(an);if a then for _,n in ipairs(pn)do local p=T.refind(n);if p then M.ignorePair(a,p,false)end end end end)
end
M.releaseIgnore=releaseIgnore
-- job 1386 AIM: the crosshair point (camera line trace, one per punch)
local sysLib
function M.aim(ctx,target,center,dist)
 local cm=L.prop(ctx.pc,'PlayerCameraManager');if not L.valid(cm)then return nil end
 local cam,rot
 pcall(function()local v=cm:GetCameraLocation();cam={X=v.X,Y=v.Y,Z=v.Z}end)
 pcall(function()local r=cm:GetCameraRotation();rot={Pitch=r.Pitch,Yaw=r.Yaw}end)
 if not(rot and finite(rot.Pitch)and finite(rot.Yaw))then rot=nil;pcall(function()local r=ctx.pc:GetControlRotation();rot={Pitch=r.Pitch,Yaw=r.Yaw}end)end
 if not(cam and finite(cam.X)and finite(cam.Y)and finite(cam.Z)and rot)then return nil end
 local fwd=M.dirFromRotation(rot)
 if not L.valid(sysLib)then sysLib=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')end;if not L.valid(sysLib)then return nil end
 local ign=playerActors(ctx);ign[#ign+1]=target
 for _,c in ipairs(S.comps or{})do if L.valid(c)then ign[#ign+1]=c end end
 for _,f in ipairs(S.flights)do if L.valid(f.a)then ign[#ign+1]=f.a end end
 local col={R=0,G=0,B=0,A=0};local n=0
 local function trace(a,b)
  n=n+1;local hit={}
  local ok,yes=pcall(function()return sysLib:LineTraceSingle(ctx.pawn,a,b,0,false,ign,0,hit,true,col,col,0)end)
  if ok and yes then local p=vecOf(hit.ImpactPoint);if p then return p,{what=hitName(hit),n=vecOf(hit.ImpactNormal)}end end
 end
 local dest,hitOk,what=M.aimDest(cam,fwd,center,dist,trace)
 return{dest=dest,hit=hitOk,what=what and what.what,n=what and what.n,traces=n}
end
-- Claude 2026-11-20 job 1710 NPC_SAME_PUNCH (user, approved: 'npc punch power benim punch power'im ile ayni olsun (her konuda), bir sey
--  haric, o da yon: benim itilecegim, ben nereye bakiyorsam tam tersi aciya firlicam. Ben punch power ayarlarini nasil sectiysem npc de ayni
--  sekilde kullanabilecek'): an NPC hit on the player runs through M.apply / launch / flight / impact like the player's own punch. Pure parts:
--  * M.facingOpposite: 'nereye bakiyorsam' = the camera / control rotation (the same reading as job 1386 'ben nereye bakarsam oraya
--    firlasin' = the crosshair); actor forward vector only when the control rotation is unreadable. Launch = yaw + 180, pitch = - camera
--    pitch (looking down -> launched up and back), clamped to 0 .. 60 deg on the ground (never into the ground under the feet), -60 .. 60
--    in the air. Straight line like the player's punch (no arc); a surface on that line stops it there (M.npcAim, the crosshair trace
--    replaced by a trace from the player along that line).
--  * M.npcTier: the player's tier is the rating (7-stat sum) -> tier; an NPC has no such stats, so its rating = the player's rating x
--    (NPC power / player power) (the 1377 companion rule with the full power ratio): equal power = the player's tier. A manual YUMRUK
--    KADEMESI choice caps it like a companion's.
M.NPC_PITCH_MAX=60
local function normDeg(x)x=tonumber(x)or 0;if not finite(x)then return 0 end;x=x%360;if x>180 then x=x-360 end;return x end
M.normDeg=normDeg
local function atan2(y,x)if x>0 then return math.atan(y/x)elseif x<0 then return math.atan(y/x)+(y>=0 and math.pi or-math.pi)elseif y>0 then return math.pi/2 elseif y<0 then return-math.pi/2 end;return 0 end -- any Lua (5.1 .. 5.4)
-- rot = control rotation {Pitch, Yaw} or nil, fw = actor forward vector (fallback), air = not on the ground -> unit dir, source, yaw, pitch
function M.facingOpposite(rot,fw,air)
 local yaw,pitch,src
 if type(rot)=='table'and finite(tonumber(rot.Yaw))then yaw=normDeg(rot.Yaw);pitch=normDeg(rot.Pitch);src='camera'
 elseif type(fw)=='table'and finite(tonumber(fw.X))and finite(tonumber(fw.Y))and fw.X*fw.X+fw.Y*fw.Y>1e-6 then yaw=math.deg(atan2(fw.Y,fw.X));pitch=0;src='actor'
 else return{X=-1,Y=0,Z=0},'none',180,0 end
 local by=normDeg(yaw+180);local bp=-pitch;local lo=air and-M.NPC_PITCH_MAX or 0
 if bp<lo then bp=lo elseif bp>M.NPC_PITCH_MAX then bp=M.NPC_PITCH_MAX end
 return M.dirFromRotation({Pitch=bp,Yaw=by}),src,by,bp
end
-- rating = the player's rating (7-stat sum), ratio = NPC power / player power, choice / cur = YUMRUK KADEMESI choice / the player's live tier
function M.npcTier(rating,ratio,choice,cur)
 cur=math.max(1,math.min(#M.T,math.floor(tonumber(cur)or 1)))
 rating,ratio=tonumber(rating),tonumber(ratio)
 local t
 if ratio==math.huge and rating and rating>0 then t=#M.T
 elseif not(finite(rating)and rating>0 and finite(ratio)and ratio>0)then t=cur
 else local v=rating*ratio;t=(v==math.huge)and #M.T or M.tierOf(v)end
 if type(choice)=='number'then t=math.min(t,M.effective(choice,cur))end
 return t
end
-- the crosshair trace of the player's punch, for an NPC punch: from the player along att.dir (ignores the player, the attacker, companions, flights)
function M.npcAim(ctx,att,center,dist)
 if not(att and att.dir and center)then return nil end
 if not L.valid(sysLib)then sysLib=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')end;if not L.valid(sysLib)then return nil end
 local ign=playerActors(ctx);for _,x in ipairs(att.actors or{})do if L.valid(x)then ign[#ign+1]=x end end
 for _,c in ipairs(S.comps or{})do if L.valid(c)then ign[#ign+1]=c end end
 for _,f in ipairs(S.flights)do if L.valid(f.a)then ign[#ign+1]=f.a end end
 local col={R=0,G=0,B=0,A=0};local n=0
 local function trace(a,b)
  n=n+1;local hit={}
  local ok,yes=pcall(function()return sysLib:LineTraceSingle(ctx.pawn,a,b,0,false,ign,0,hit,true,col,col,0)end)
  if ok and yes then local p=vecOf(hit.ImpactPoint);if p then return p,{what=hitName(hit),n=vecOf(hit.ImpactNormal)}end end
 end
 local o={X=center.X,Y=center.Y,Z=center.Z+60} -- the flight starts 60 cm above the actor spot (launch)
 local dest,hitOk,what=M.aimDest(o,att.dir,o,dist,trace)
 return{dest=dest,hit=hitOk,what=what and what.what,n=what and what.n,traces=n}
end
function M.aimFor(ctx,att,target,center,dist)if att.npc then return M.npcAim(ctx,att,center,dist)end;return M.aim(ctx,target,center,dist)end
local function launch(ctx,a,dir,dist,mode,tier,att,aim)
 if flying(a)then return end
 local start=loc(a);if not start then return end
 start.Z=start.Z+60
 local yaw=0;pcall(function()yaw=ctx.pc:GetControlRotation().Yaw end)
 local nominal=dist;local dummy=hasTag(a,'GokuDummy')
 -- job 1386 AIM: straight line from the target to the crosshair point
 local dest,full=nil,false
 local surf=nil
 if aim and aim.dest then
  local to=aim.dest
  if aim.hit and aim.n then -- the body ends touching the aimed surface point (capsule centre = point + normal x capsule size)
   local cap=L.prop(a,'CapsuleComponent');local hh,cr=90,40
   pcall(function()local v=cap:GetScaledCapsuleHalfHeight();if finite(v)and v>0 then hh=v end end)
   pcall(function()local v=cap:GetScaledCapsuleRadius();if finite(v)and v>0 then cr=v end end)
   local nl=math.sqrt(dot(aim.n,aim.n));if finite(nl)and nl>.5 then local n={X=aim.n.X/nl,Y=aim.n.Y/nl,Z=aim.n.Z/nl};local k=(math.abs(n.Z)>.7 and hh or cr)+2
    to={X=to.X+n.X*k,Y=to.Y+n.Y*k,Z=to.Z+n.Z*k};surf={p=aim.dest,hit={ImpactNormal=n}}end
  end
  local d={X=to.X-start.X,Y=to.Y-start.Y,Z=to.Z-start.Z};local l=math.sqrt(dot(d,d))
  if finite(l)and l>1 then dir={X=d.X/l,Y=d.Y/l,Z=d.Z/l};dist=l;dest=to;full=true end end
 if dummy and dist>M.DUMMY_KB then dist=M.DUMMY_KB;full=false end -- job 1383 dummy rule
 -- job 1383 NO_DRAG
 local ign={}
 if att==nil or att.player then ign=playerActors(ctx)elseif att.actors and L.valid(att.actors[1])then ign={att.actors[1]}end
 for _,p in ipairs(ign)do M.ignorePair(a,p,true)end
 if att==nil or att.player then pcall(M.noChase,ctx,a,true)end -- job 1390: lock kept, only the native chase on this target is stopped
 S.launchedAt=S.launchedAt or{};S.launchedAt[fname(a)]=os.clock()
 local long=mode~='kb'or nominal>=M.UNLOCK_MIN -- short pushes (dummy, low tiers) keep their start: the ignore pair is enough
 local moved=false;if long then start,moved=M.frontStart(start,loc(ign[1]or ctx.pawn),dir,M.FRONT_MIN)end
 if moved and dest then dist=math.max(M.AIM_MIN,dot({X=dest.X-start.X,Y=dest.Y-start.Y,Z=dest.Z-start.Z},dir));if dummy then dist=math.min(dist,M.DUMMY_KB)end end
 if moved then pcall(function()a:K2_SetActorLocation(start,false,{},true)end)end
 local T=mode=='far'and M.FAR_T or mode=='orbit'and M.ORBIT_T or M.flightTime(dist)
 if dest and mode~='kb'then T=math.min(T,M.flightTime(dist))end
 local T0=T;local spd=1 -- job 1411b PUNCH_SPEED: player punches fly FIRLATMA HIZI times faster (same line / end point), T0 = x1 time
 if att==nil or att.player or att.npc then spd=M.speedMul()end -- job 1710: an NPC punch on the player uses FIRLATMA HIZI too
 T=M.speedTime(T,spd)
 if spd>1 and(S.spdN or 0)<40 then S.spdN=(S.spdN or 0)+1
  log(string.format('PUNCH_TIERS SPEED x%s %s %.1fm %s: %.3fs (x1 %.2fs)',M.speedFmt(spd),className(a),dist/100,mode,T,T0))end
 local f={a=a,name=fname(a),start=start,dir=dir,dist=dist,mode=mode,tier=tier,vis=(M.T[tier]or M.T[1]).vis,t=0,yaw=yaw,ign=ign,
  T=T,T0=T0,spd=spd,byOther=att~=nil and not att.player,comp=hasTag(a,'GokuCompanion'),dest=dest,aimHit=full and aim.hit==true,dummy=dummy,surf=surf and surf.p,surfHit=surf and surf.hit,what=aim and aim.what,
  player=(att==nil or att.player)==true, -- job 1390
  npcHit=(att~=nil and att.npc==true)or nil,anchor=att and att.npc and att.anchor or nil,keepFly=att and att.npc and att.keepFly or nil,noHide=att and att.npc or nil} -- job 1710 NPC_SAME_PUNCH
 if dest and(S.aimN or 0)<40 then S.aimN=(S.aimN or 0)+1
  log(string.format('PUNCH_TIERS AIM %s -> %s %.1fm (%s, %d trace)',className(a),aim.hit and'hit'or'ray',dist/100,tostring(aim.what or'-'),aim.traces or 0))end
 setMode(a,5);zeroVel(a)
 S.flights[#S.flights+1]=f;flightCtx=ctx
 if f.comp then writeFlights()end
 if not S.flightLoop then S.flightLoop=true;S.flightAt=os.clock()
  local Travel=require('goku_travel_guard');Travel.loop(16,flightLoop,'goku_cs_punch_flight')end
 M._last=f -- job 1710: read (and cleared) by M.npcPunch right after M.apply
 return f
end
-- ---------------------------------------------------------------- job 1390 LOCK_KEEP (user 20:10 'kilitlendigim rakipten mesafe fark
--  etmeksizin eger olmediyse kilit bozulmasin'): the 1383 lock drop is gone; while a punched target flies only the native chase
--  targets (ClosestActor / VanishTarget) are cleared + StopLocationEnemy, the lock (LockONActor / TargetLocked) stays. When the
--  game's lock on a live target drops (distance, flight, hiding) it is written back every tick (LockONActor + TargetLocked on the
--  player's ALS character and pawn). Released when the target dies / is gone, the player locks another target, or the player
--  released it: a lock key (M.LOCK_KEYS) pressed within 0.8 s, or the drop happened near (< 25 m), visible and without a punch
--  flight in the last 10 s. While FAR hides the target nothing is forced (restored after it falls back).
M.LOCK_KEYS={'MiddleMouseButton','Tab','Gamepad_RightThumbstick'};M.LOCK_NEAR=2500;M.LOCK_RECENT=10;M.LOCK_KEY_WIN=.8
local lockKeys={}
local function lockActor(ctx)
 for _,p in ipairs({ctx.owner,ctx.pawn})do local t=L.prop(p,'LockONActor');if L.valid(t)then return t end end
end
local function lockedFlag(ctx)for _,p in ipairs({ctx.owner,ctx.pawn})do if L.prop(p,'TargetLocked')==true then return true end end;return false end
local function deadOf(a)
 if not L.valid(a)then return true end
 for _,k in ipairs({'dead?','IsDead','IsDead?','AIHealthEmpty'})do if L.prop(a,k)==true then return true end end
 local hp=L.hp(a);return finite(hp)and hp<=0
end
function M.noChase(ctx,target,first)
 local hit=false
 for _,p in ipairs(playerActors(ctx))do
  for _,k in ipairs({'ClosestActor','VanishTarget'})do if same(L.prop(p,k),target)then hit=true;pcall(function()p:SetPropertyValue(k,nil)end)end end
  if first or hit then pcall(function()p:StopLocationEnemy()end)end
 end
 if hit or first then once('nochase','PUNCH_TIERS NO_DRAG chase stopped (lock kept): ClosestActor / VanishTarget / StopLocationEnemy')end
 return hit
end
function M.lockWrite(ctx,t)
 local n=0
 for _,p in ipairs(playerActors(ctx))do
  if pcall(function()p:SetPropertyValue('LockONActor',t)end)then n=n+1 end
  pcall(function()p:SetPropertyValue('TargetLocked',true)end)
 end
 return n
end
local function keyDown(pc,name)local k=lockKeys[name];if not k then k={KeyName=FName(name)};lockKeys[name]=k end
 local ok,d=pcall(function()return pc:IsInputKeyDown(k)end);return ok and d==true end
-- pure decision (mock tested): what to do when the lock on the remembered target is gone
-- s = {dead, other (player locked another target), keyAt, now, dist (cm), hidden (FAR away), recent (punch flight <= 10 s)}
function M.lockDecision(s)
 if s.dead then return'release','dead'end
 if s.other then return'follow','other target'end
 if s.keyAt and s.now-s.keyAt<=M.LOCK_KEY_WIN and s.now>=s.keyAt then return'release','player key'end
 if s.hidden then return'hold','hidden'end
 if s.recent or(s.dist and s.dist>=M.LOCK_NEAR)then return'restore',s.recent and'flight'or'distance'end
 return'release','player (near, no flight)'
end
function M.lockTick(ctx,now)
 if ctx.menu then if S.lock and not L.valid(S.lock.a)then log('PUNCH_TIERS LOCK released '..tostring(S.lock.name)..' (gone)');S.lock=nil end;return end -- job 1534: still checked while a menu is open
 local K=S.lock
 for _,k in ipairs(M.LOCK_KEYS)do local d=keyDown(ctx.pc,k);if d and not(S.lockKeyWas or{})[k]then S.lockKeyAt=now end;S.lockKeyWas=S.lockKeyWas or{};S.lockKeyWas[k]=d end
 local cur=lockActor(ctx);local on=cur~=nil and lockedFlag(ctx)
 do local u=false;pcall(function()u=(cur~=nil and M.underTarget(ctx,cur))or(K~=nil and M.underTarget(ctx,K.a))end) -- job 1454: no lock (teleport target) under the world
  if u then local t=cur or K.a;for _,p in ipairs(playerActors(ctx))do pcall(function()p:SetPropertyValue('VanishTarget',nil)end);pcall(function()p:SetPropertyValue('ClosestActor',nil)end)
    if same(L.prop(p,'LockONActor'),t)then pcall(function()p:StopLockOn()end);pcall(function()p:SetPropertyValue('LockONActor',nil)end);pcall(function()p:SetPropertyValue('TargetLocked',false)end)end end
   S.lock=nil;if(S.underLockN or 0)<20 then S.underLockN=(S.underLockN or 0)+1;log('PUNCH_TIERS LOCK released '..className(t)..' (under the world: no teleport there)')end;return end end
 if on then
  if not K or not same(K.a,cur)then S.lock={a=cur,name=fname(cur),restored=0};return end
  K.lastOk=now
  local la=(S.launchedAt or{})[K.name]
  if la and K.keptFor~=la and now-la>=.5 and now>=la then K.keptFor=la;local P,Q=loc(ctx.pawn),loc(cur)
   log(string.format('PUNCH_TIERS LOCK kept %s dist=%.0fm (punch flight)',className(cur),(P and Q)and math.sqrt((P.X-Q.X)^2+(P.Y-Q.Y)^2+(P.Z-Q.Z)^2)/100 or 0))end
  return
 end
 if not K then return end
 if not L.valid(K.a)then S.lock=nil;log('PUNCH_TIERS LOCK released '..tostring(K.name)..' (gone)');return end
 local P=loc(ctx.pawn);local Q=loc(K.a);local dist=(P and Q)and math.sqrt((P.X-Q.X)^2+(P.Y-Q.Y)^2+(P.Z-Q.Z)^2)or nil
 local hidden=false;local fl=false
 for _,f in ipairs(S.flights)do if f.name==K.name then fl=true;if f.phase=='away'then hidden=true end end end
 local la=(S.launchedAt or{})[K.name];local recent=fl or(la~=nil and now-la<=M.LOCK_RECENT and now>=la)
 local act,why=M.lockDecision({dead=deadOf(K.a),other=cur~=nil and not same(cur,K.a),keyAt=S.lockKeyAt,now=now,dist=dist,hidden=hidden,recent=recent})
 if act=='release'then S.lock=nil;log('PUNCH_TIERS LOCK released '..className(K.a)..' ('..why..')')
 elseif act=='follow'then S.lock={a=cur,name=fname(cur),restored=0}
 elseif act=='hold'then if not K.heldLog then K.heldLog=true;log(string.format('PUNCH_TIERS LOCK kept %s dist=%.0fm (hidden, not forced)',className(K.a),(dist or 0)/100))end
 else
  M.lockWrite(ctx,K.a);K.restored=(K.restored or 0)+1
  if K.restored==1 or now-(K.logAt or -99)>=5 then K.logAt=now;log(string.format('PUNCH_TIERS LOCK restored %s dist=%.0fm (%s, x%d)',className(K.a),(dist or 0)/100,why,K.restored))end
 end
end
-- ---------------------------------------------------------------- the effect of one hit
local function special(ctx,key,center,plan)
 local now=os.clock();local pc=ctx.pc;local vis=plan.vis or 1
 if key=='crack'or key=='crater'then return -- cumulative ground crater in M.apply (tier >= 3, target on the ground)
 elseif key=='dustring'then for i=0,2 do local a=i*2.094;pcall(spawn,ctx.pawn,DUST,{X=center.X+math.cos(a)*600,Y=center.Y+math.sin(a)*600,Z=center.Z},1.2,2)end
 elseif key=='flash'or key=='white'then flash(pc,{1,1,1},key=='white'and 1.2 or .45)
 elseif key=='slowmo'then timeEffect(pc,.15,.2)
 elseif key=='timestop3'then timeEffect(pc,.0001,.3)
 elseif key=='timestop5'then timeEffect(pc,.0001,.5)
 elseif key=='timestop10'then timeEffect(pc,.0001,1)
 elseif key=='freeze'then timeEffect(pc,.0001,1);fade(pc,1,0,1.4,{1,1,1})
 elseif key=='skydark'then skyDim(.15,1.2)
 elseif key=='skyshift'then ppEffect(ctx,1.0,function()ppSet({ColorGain={1.35,.55,1.45}})end)
 elseif key=='chroma'then ppEffect(ctx,.7,function(t)local k=math.max(0,(tonumber(t)or 0)-now);ppSet({SceneFringeIntensity=5*(1-math.min(1,k/.7))+1})end)
 elseif key=='bw'then ppEffect(ctx,.7,function()ppSet({ColorSaturation=0})end);flash(pc,{1,1,1},.3)
 elseif key=='glitch'then ppEffect(ctx,.6,function()local r=math.random;ppSet({SceneFringeIntensity=3+r()*5,ColorGain={.5+r(),.5+r(),.5+r()}})end);shake(ctx,.6)
 elseif key=='wire'then ppEffect(ctx,.6,function()ppSet({ColorSaturation=0,ColorContrast=2.4,ColorGain={.35,1.15,1.6}})end) -- wireframe substitute (no viewmode in Shipping)
 elseif key=='crash'then timeEffect(pc,.0001,.5);fade(pc,0,1,.03,{0,0,0},true);toast('KRITIK HATA: GUC SINIRI ASILDI',{R=1,G=.3,B=.3},1.2)
  later(.5,function()fade(pc,1,0,.25,{0,0,0})end)
 elseif key=='silence'then silence(pc,1)
 elseif key=='devtext'then toast('DEVELOPER MODE',{R=.3,G=1,B=.4},3)
 elseif key=='ring2'or key=='ring3'or key=='ringN'then
  local n=key=='ring2'and 2 or key=='ring3'and 3 or 4
  for i=1,n-1 do later(.15*i,function()pcall(spawn,ctx.pawn,SUN,center,1,1.2,math.min(80,3*vis*(1+.6*i)))end)end
 elseif key=='lightning'then for i=0,2 do later(.12*i,function()flash(pc,{.7,.8,1},.15)end)end
 elseif key=='skycrack'then pcall(spawn,ctx.pawn,STARS,{X=center.X,Y=center.Y,Z=center.Z+30000},8,2.5)
 elseif key=='supernova'then pcall(spawn,ctx.pawn,SUN,center,1,2.5,80)
 elseif key=='starfield'then pcall(spawn,ctx.pawn,STARS,center,3,3)
 elseif key=='quake'then quake(ctx,1.5,2)
 elseif key=='quakemap'then quake(ctx,3,2.5)
 end
end
local function applyRaw(ctx,att,target,drop,kind) -- job 2213: M.apply below
 local st=settings()
 local tier=att.tier or 1
 local prot,why
 if att.npc then prot,why=true,'player (NPC_PUNCH)'else prot,why=M.isProtected(target)end
 if not prot and att.player then local Mc=package.loaded['goku_cs_mercy'];if Mc and Mc.applies and Mc.applies(target)then prot,why=true,'MERHAMET'end end -- job 2213: no ORBIT / ERASE defeat (FAR instead) -- job 1710: the player is never orbited / erased (FAR instead)
 local dummy=not att.npc and hasTag(target,'GokuDummy') -- job 1383: training dummy = small knockback only
 local plan=M.plan(tier,kind,st.effect,st.erase,prot,{light=st.light,dummy=dummy})
 if not plan then return nil end
 local now=os.clock()
 local center=loc(target)or loc(ctx.pawn);if not center then return nil end
 -- job 1386: GUCLU / ESIT / ZAYIF RAKIBI IT (power read only when a toggle is KAPALI)
 local push=st.push or{};local allOn=push.strong~=false and push.equal~=false and push.weak~=false
 local rel,meP,enP,prSrc,pushOk=nil,nil,nil,nil,true
 if not allOn then local ok,a,b,c=pcall(M.powers,ctx,att,target);if ok then meP,enP,prSrc=a,b,c end
  rel=M.relation(meP,enP);pushOk=M.pushAllowed(rel,push)end
 local function othersOk(o)if allOn then return true end;local ok,p=pcall(M.actorPR,o);return M.pushAllowed(M.relation(meP,ok and p or nil),push)end
 -- direction: camera forward (player) / attacker -> target (companion)
 local dir
 if att.player then local rot;pcall(function()rot=ctx.pc:GetControlRotation()end);dir=M.dirFromRotation(rot)
 elseif att.npc then dir=att.dir -- job 1710: the exact opposite of the player's facing (M.facingOpposite)
 else local A=loc(att.actors[1])or center;local dx,dy,dz=center.X-A.X,center.Y-A.Y,center.Z-A.Z;local l=math.sqrt(dx*dx+dy*dy+dz*dz);if l<1 then dx,dy,dz,l=1,0,0,1 end;dir={X=dx/l,Y=dy/l,Z=dz/l}end
 local shockOk=plan.shock and now-(S.shockAt[att.key]or -9)>=(st.effect=='every'and .2 or .35)
 if plan.shock and shockOk then
  S.shockAt[att.key]=now
  local vis=plan.vis or 1
  if(S.fxN or 0)<60 then S.fxN=(S.fxN or 0)+1;log(string.format('PUNCH_TIERS FX at hit tier %d %s (%.0f %.0f %.0f)',tier,className(target),center.X,center.Y,center.Z))end -- job 1387
  local fxOn=st.hitfx~=false -- job 1402b VURUS EFEKTLERI KAPALI: no FX / shake / specials, crater + area damage stay
  if fxOn then
  pcall(spawn,ctx.pawn,DUST,center,math.min(6,.25+.3*vis),2)
  pcall(spawn,ctx.pawn,SUN,center,1,1.5,math.max(1.2,math.min(80,3*vis)))
  if tier>=2 then shake(ctx,math.min(3,.3+.1*tier))end
  elseif(S.nofxN or 0)<20 then S.nofxN=(S.nofxN or 0)+1;log('PUNCH_TIERS hit fx off (VURUS EFEKTLERI KAPALI) tier '..tier)end
  if tier>=3 and onGround(target)then pcall(crater,ctx,center,M.CRATER_M[tier]or 12,target)end -- crack / small / medium / big / huge (>= 7); job 1390 bowl
  local heavyOk=nil
  for _,k in ipairs(fxOn and plan.fx or{})do
   if M.HEAVY_FX[k]then if heavyOk==nil then heavyOk=M.heavyUse(now)end;if heavyOk then pcall(special,ctx,k,center,plan)end
   else pcall(special,ctx,k,center,plan)end
  end
  -- area damage / ERASE all
  if not att.npc and((plan.dmg or 0)>0 or plan.eraseOthers)then -- job 1710: no area damage / erase from an NPC punch (damage = the game + ZORLUK)
   local list=hostilesAt(ctx,center,plan.r,M.MAX_AREA);local tn=fname(target);local hit,erased=0,0
   for _,h in ipairs(list)do if fname(h.a)~=tn then
    if plan.eraseOthers and not(M.isProtected(h.a))and othersOk(h.a)and not(att.player and package.loaded['goku_cs_mercy']and package.loaded['goku_cs_mercy'].applies(h.a))then -- job 2213 if pcall(hideAndKill,h.a)then erased=erased+1 end -- job 1386
    elseif(plan.dmg or 0)>0 then suppress(h.a);if(L.damage(h.a,drop*plan.dmg/100)or 0)>0 then hit=hit+1 end end
   end end
   if hit+erased>0 then log(string.format('PUNCH_TIERS area tier %d r=%.0fm: %d hit (%d%%), %d erased',tier,plan.r/100,hit,plan.dmg,erased))end
  end
 end
 -- job 1403b PUNCH_DIST: FIRLATMA MESAFESI overrides the tier's launch distance (player, 1/4 power or BUTUN SEVIYELER, push allowed)
 local custom=nil
 if st.dist and(att.player or att.npc)and not dummy and pushOk then -- job 1710: + NPC punches on the player
  local me2,en2=meP,enP
  if st.distRule~='all'and allOn then local ok,a,b,c=pcall(M.powers,ctx,att,target);if ok then me2,en2,prSrc=a,b,c end end
  if M.distApplies(st.distRule,me2,en2)then
   local lightK=(not M.effectHit(kind,st.effect)and st.light~='full')and M.NORMAL_KB or 1
   custom=st.dist*100*lightK;plan.customDist=custom
  elseif(S.distSkipN or 0)<30 then S.distSkipN=(S.distSkipN or 0)+1
   log(string.format('PUNCH_TIERS DIST not applied: %s (me %.4g / enemy %.4g, %s) - above 1/4 of my power or unknown, tier distance',className(target),tonumber(me2)or 0,tonumber(en2)or 0,tostring(prSrc)))end
 end
 -- the hit target (job 1386: power-relative push toggles, crosshair aim for the player's punches)
 if not pushOk then
  if(S.skipN or 0)<30 then S.skipN=(S.skipN or 0)+1
   log(string.format('PUNCH_TIERS push skipped: %s enemy %s (me %.4g / enemy %.4g, %s) - %sKAPALI',tostring(rel),className(target),meP or 0,enP or 0,tostring(prSrc),M.PUSH_TEXT[rel]or''))end
 elseif custom then -- job 1403b: straight to the typed distance along the aim, kb (no FAR / ORBIT / ERASE of this target)
  local aim=nil
  local ok,a=pcall(M.aimFor,ctx,att,target,center,custom);if ok then aim=a else once('aim'..tostring(a),'PUNCH_TIERS aim '..tostring(a))end
  launch(ctx,target,dir,custom,'kb',tier,att,aim)
  if(S.distN or 0)<40 then S.distN=(S.distN or 0)+1
   log(string.format('PUNCH_TIERS DIST %s %.0fm (%s, tier %d %s -> kb, crater / impact by tier)%s',className(target),custom/100,st.distRule=='all'and'BUTUN SEVIYELER'or'1/4 GUC',tier,tostring(plan.action),aim and aim.hit and(' surface '..tostring(aim.what))or''))end
 elseif plan.action=='erase'or plan.action=='eraseAll'then
  local aim=nil -- job 1389: ERASE only when the aim ray hit nothing; on a surface: straight there, normal damage + impact
  if att.player then local ok,a=pcall(M.aim,ctx,target,center,M.FAR_DIST);if ok then aim=a else once('aim'..tostring(a),'PUNCH_TIERS aim '..tostring(a))end end
  if aim and aim.hit then log('PUNCH_TIERS ERASE skipped: aim on a surface ('..tostring(aim.what)..') -> '..className(target)..' flies there');launch(ctx,target,dir,M.FAR_DIST,'kb',tier,att,aim)
  else pcall(hideAndKill,target);toast('SILINDI!',{R=1,G=.4,B=.9},2);log('PUNCH_TIERS ERASE '..className(target))end
 else
  local mode=plan.action=='orbit'and'orbit'or plan.action=='far'and'far'or'kb'
  local dist=mode~='kb'and M.FAR_DIST or plan.dist
  if dist and dist>0 then
   local aim=nil
   if att.player or att.npc then local ok,a=pcall(M.aimFor,ctx,att,target,center,dist);if ok then aim=a else once('aim'..tostring(a),'PUNCH_TIERS aim '..tostring(a))end end
   launch(ctx,target,dir,dist,mode,tier,att,aim)
   if mode=='orbit'and not(aim and aim.hit)then toast('YORUNGEYE FIRLATILDI!',{R=.6,G=.8,B=1},2)end -- job 1389: no defeat on a surface
   if mode~='kb'and aim and aim.hit then log('PUNCH_TIERS '..mode:upper()..' on a surface ('..tostring(aim.what)..'): '..className(target)..' stays there')end
  end
 end
 if(plan.shock or plan.action~='kb')and(S.logN or 0)<40 then S.logN=(S.logN or 0)+1
  log(string.format('PUNCH_TIERS %s %s tier %d %s -> %s %s dmg %.3g%s',att.player and'player'or att.npc and('npc '..className(att.actors[1]))or'companion',kind,tier,M.tierName(tier),className(target),plan.action,drop,prot and(' (protected: '..tostring(why)..')')or''))end
 return plan
end
-- Claude 2026-11-21 job 2213 MERHAMET: a Numpad 3 companion's punch (its area hits, ORBIT defeat) is not the player's hit: goku_cs_mercy leaves it alone
function M.apply(ctx,att,target,drop,kind)
 local Mc=package.loaded['goku_cs_mercy'];if Mc and Mc.other and att and not att.player then return Mc.other(applyRaw,ctx,att,target,drop,kind)end
 return applyRaw(ctx,att,target,drop,kind)
end
-- ---------------------------------------------------------------- job 1444 STUN_GUARD + NPC_PUNCH (incoming hits on the player)
-- Claude 2026-11-13 job 1444 (user, two optional rules, AYARLAR > OYNANIS > DOVUS, default on):
--  ZAYIF RAKIP SERSEMLETEMEZ (Mods/GokuKameMenu/stun_immune.txt): an attacker whose power is <= 10 % of the player's (same formula as the
--   GUCLU / ESIT / ZAYIF push rows: sqrt(max health x best damage); player = M.playerPR incl. GUC %; a Numpad 3 rival = its Damage with
--   the player's health / damage proportion) still deals damage but cannot stun / stagger / knock down / launch / guard-break the player:
--   0.9 s after its hit the player's hit-reaction / stun / knock-down / get-up clips are stopped (and refused at Montage_Play while the
--   window is open), Stunned / PlayerRagdoll? cleared, a native launch's velocity removed, a guard broken by it put back. While only weak
--   attackers swing within 9 m the window is armed in advance (no first-frame stun). A hit of a stronger attacker closes it.
--  NPC YUMRUK GUCU (Mods/GokuKameMenu/npc_punch_power.txt): every NPC hit on the player (native NPCs and Numpad 3 rivals; attacker = the
--   swinging hostile within 9 m, else a ki / beam caster within 80 m, else the nearest within 4.5 m) knocks the player back by power:
--   distance = 3 m x ratio^0.75 (heavy x1.6, ki / beam x0.6, blocked x0.3), clamped 0.4 .. 60 m; a much stronger attacker launches
--   the player in an arc (higher with the ratio), a weaker one barely pushes, <= 10 % none. One push per 0.35 s. Landing of a big
--   launch (ratio >= 10, >= 15 m) = crater + impact FX like a punch landing. Under-world guard: a launched player more than 60 m below
--   the launch point / last ground spot within 5 s is put back at the launch point. Log: NPC_PUNCH / STUN_GUARD lines.
M.STUN_FILE='Mods/GokuKameMenu/stun_immune.txt';M.NPCPUNCH_FILE='Mods/GokuKameMenu/npc_punch_power.txt'
M.WEAK_RATIO=.1;M.IMMUNE_T=.9;M.PREARM_T=.6;M.INC_MELEE=900;M.INC_NEAR=450;M.INC_RANGED=8000;M.INC_SCAN=1500
M.INC_KB_EQUAL=300;M.INC_KB_MIN=40;M.INC_KB_MAX=6000;M.INC_GAP=.35;M.INC_UNDER=6000;M.INC_GUARD_T=5
local INC={immuneUntil=0,owners={},n=0}
M.INC=INC
local swc={}
local function swOn(p)local now=os.clock();local c=swc[p];if c and now-c.at<1 and now>=c.at then return c.v end
 local v=rd(p);local on=not((v or''):lower():match('off'));swc[p]={at=now,v=on};return on end
function M.stunOn()return swOn(M.STUN_FILE)end
function M.npcPunchOn()return swOn(M.NPCPUNCH_FILE)end
-- Claude 2026-11-14 job 1484 FLIGHT_GUARD (user: 'ucarken NPC vurunca ucus birkac saniye kesiliyor', also with NPC YUMRUK GUCU off):
--  UCUSTA VURULUNCA DUSMEME (Mods/GokuKameMenu/flight_hit_guard.txt, default on): a hit of an attacker weaker than the player (power ratio
--  < 1, the stun-guard measure) while the flight pawn flies -> for 1.5 s the flight movement mode is put back at once when it drops.
M.FLIGHTGUARD_FILE='Mods/GokuKameMenu/flight_hit_guard.txt';M.FG_T=1.5
function M.flightGuardOn()return swOn(M.FLIGHTGUARD_FILE)end
local function ilog(s)INC.n=INC.n+1;if INC.n<=200 then log(s)end end
-- pure: knockback distance (cm) for attacker / player power ratio r
function M.incomingDist(r,heavy,ranged,blocked)
 r=tonumber(r);if not(r and r==r and r>M.WEAK_RATIO)then return 0 end
 if r>1e12 then r=1e12 end
 local d=M.INC_KB_EQUAL*r^.75*(heavy and 1.6 or 1)*(ranged and .6 or 1)*(blocked and .3 or 1)
 return math.max(M.INC_KB_MIN,math.min(M.INC_KB_MAX,d))
end
-- pure: launch velocity for distance d (cm) along the unit horizontal dir; ground = ballistic arc (dist = 2 v^2 up / g), flight = flat
function M.incomingVel(dir,d,r,flying)
 if flying then local v=math.max(200,math.min(4000,d*1.8));return{X=dir.X*v,Y=dir.Y*v,Z=60}end
 local up=math.max(.12,math.min(.6,.12+.15*math.log(math.max(1,tonumber(r)or 1),10)))
 local v=math.sqrt(math.max(1,d)*980/(2*up));v=math.max(200,math.min(5000,v))
 return{X=dir.X*v,Y=dir.Y*v,Z=v*up}
end
local REACT={'hitreact','hit_react','react','stun','flinch','stagger','knock','hurt','getup','get_up','ragdoll','guardbreak','guard_break','launched','blowoff','blow_off'}
function M.isReact(n)
 n=tostring(n or''):lower();if n==''or n:find('animmontage_',1,true)then return false end
 local short=n:match('[%.:/]([^%.:/]+)$')or n
 if short:find('^hit')or short:find('_hit',1,true)or short:find('^dmg_')or short:find('damage',1,true)then return true end
 for _,w in ipairs(REACT)do if short:find(w,1,true)then return true end end
 return false
end
local function bodies(ctx)local out,seen={},{};for _,b in ipairs({ctx.pawn,ctx.owner})do if L.valid(b)and not seen[fname(b)]then seen[fname(b)]=true;out[#out+1]=b end end;return out end
local function clean(ctx,first)
 local n=0
 for _,b in ipairs(bodies(ctx))do
  if L.prop(b,'Stunned')==true then pcall(function()b:SetPropertyValue('Stunned',false)end);n=n+1 end
  if L.prop(b,'PlayerRagdoll?')==true then pcall(function()b:SetPropertyValue('PlayerRagdoll?',false)end);n=n+1 end
  pcall(function()local m=L.prop(b,'Mesh');local ai=m:GetAnimInstance();local cur=ai:GetCurrentActiveMontage()
   if L.valid(cur)and M.isReact(cur:GetFullName())then ai:Montage_Stop(.05,cur);n=n+1 end end)
 end
 if first then
  local cm=cmOfAny(ctx.pawn);local mode=cm and L.prop(cm,'MovementMode')
  if cm and mode==3 then pcall(function()local v=L.prop(cm,'Velocity');local vz=tonumber(v.Z)or 0;local h=math.sqrt((tonumber(v.X)or 0)^2+(tonumber(v.Y)or 0)^2)
   if vz>300 or h>1500 then cm:SetPropertyValue('Velocity',{X=0,Y=0,Z=math.min(0,vz)});n=n+1 end end)end
  if INC.blocking and L.prop(ctx.owner,'Blocking')==false then local ki=tonumber(L.prop(ctx.owner,'KiMeter'))
   if not(ki and ki<=0)then pcall(function()ctx.owner:SetPropertyValue('Blocking',true)end);n=n+1;ilog('STUN_GUARD guard kept (a weak attacker cannot break it)')end end
 end
 INC.cleaned=(INC.cleaned or 0)+n
 return n
end
M.incClean=function(ctx,first)return clean(ctx,first)end
local function hookOnce()
 if INC.hookTried then return end;INC.hookTried=true
 if type(RegisterHook)~='function'then return end
 INC.hooked=pcall(RegisterHook,'/Script/Engine.AnimInstance:Montage_Play',function(context,montage)
  pcall(function()
   if os.clock()>=INC.immuneUntil then return end
   local ai=context:get();local m=montage:get();if not(L.valid(ai)and L.valid(m))then return end
   local o=ai:GetOwningActor();if not(L.valid(o)and INC.owners[fname(o)])then return end
   if M.isReact(m:GetFullName())then montage:set(nil);INC.refused=(INC.refused or 0)+1 end
  end)
 end)
 log('STUN_GUARD Montage_Play guard '..(INC.hooked and'on'or'unavailable (tick cleanup only)'))
end
local function compPR(ctx,a)
 local d=tonumber(L.prop(a,'Damage'));local ph=tonumber(L.prop(ctx.owner,'HealthMaximumPlayer'));local pd=dmgOf(ctx.owner)
 do local okV,V=pcall(require,'goku_companion_virtual');if okV and type(V)=='table'and d then local _,kd=V.of(a);d=d*kd end end -- Claude 2026-11-14 job 1491 VIRTUAL_STATS
 if not(finite(d)and d>0 and finite(ph)and ph>0 and finite(pd)and pd>0)then return M.actorPR(a)end
 return M.prOf(d*ph/pd,d)
end
function M.attackerPR(ctx,a)if hasTag(a,'GokuCompanion')then return compPR(ctx,a)end;return M.actorPR(a)end
local function swingOf(a)
 local mn;local mesh=L.prop(a,'Mesh');if L.valid(mesh)then mn=montageOf(mesh)end
 local c=M.classify(mn);local hv=false;for _,f in ipairs(HEAVY_FLAGS)do if L.prop(a,f)==true then hv=true end end
 return c,hv
end
-- the attacker of a hit that just landed: swinging hostile <= 9 m, else ki / beam caster <= 80 m, else nearest <= 4.5 m
function M.incAttacker(ctx)
 local best,bd,heavy,ranged
 for _,h in ipairs(L.hostiles(ctx.pawn,M.INC_RANGED))do
  local c,hv=swingOf(h.a);local score
  if(c=='attack'or c=='heavy'or hv)and h.d<=M.INC_MELEE then score=h.d
  elseif c=='ki'then score=h.d+M.INC_MELEE
  elseif h.d<=M.INC_NEAR then score=h.d+2*M.INC_MELEE end
  if score and(not bd or score<bd)then best,bd,heavy,ranged=h.a,score,(c=='heavy'or hv),c=='ki'end
 end
 return best,heavy,ranged
end
local function kaioken()return false end -- CLAUDE 2440 SHELF_CLEAN: Kaioken is shelved for good; no kaioken_state.txt read per incoming hit
local function knock(ctx,a,r,heavy,ranged,blocked,now)
 if INC.kbAt and now-INC.kbAt<M.INC_GAP and now>=INC.kbAt then return end
 do local ok,R=pcall(require,'goku_rush');if ok and R.busy and R.busy()then return end end
 local P=loc(ctx.pawn);local A=loc(a);if not(P and A)then return end
 local dx,dy=P.X-A.X,P.Y-A.Y;local l=math.sqrt(dx*dx+dy*dy)
 if l<1 then local fw;pcall(function()fw=a:GetActorForwardVector()end);dx,dy=fw and tonumber(fw.X)or 1,fw and tonumber(fw.Y)or 0;l=math.sqrt(dx*dx+dy*dy);if l<1e-6 then dx,dy,l=1,0,1 end end
 local dir={X=dx/l,Y=dy/l}
 local d=M.incomingDist(r,heavy,ranged,blocked);if d<=0 then return end
 local cm=cmOfAny(ctx.pawn);local mode=cm and L.prop(cm,'MovementMode')
 local vel=M.incomingVel(dir,d,r,mode==5)
 INC.kbAt=now
 local ok=pcall(function()ctx.pawn:LaunchCharacter(vel,true,true)end)
 if ok then INC.launch={t0=now,start=P,r=r,d=d,big=(r>=10 and d>=1500),landed=false}end
 ilog(string.format('NPC_PUNCH %s -> player %.1f m (power x%.3g%s%s%s, v %.0f/%.0f)%s',className(a),d/100,r,heavy and' heavy'or'',ranged and' ki/beam'or'',blocked and' blocked'or'',
  math.sqrt(vel.X^2+vel.Y^2),vel.Z,ok and''or' LAUNCH FAILED'))
end
-- job 1710 NPC_SAME_PUNCH: one NPC hit on the player -> M.apply with att = {npc, tier = M.npcTier, me = NPC power, en = player power,
--  dir = M.facingOpposite}: EFEKT / HAFIF VURUS / YUMRUK KADEMESI / FIRLATMA MESAFESI + MESAFE SINIRI / FIRLATMA HIZI / GUCLU-ESIT-ZAYIF
--  RAKIBI IT / VURUS EFEKTLERI / YERE CARPMA EFEKTLERI / SILME (player: FAR instead) exactly as for the player's punch. Ki / beam hits are not
--  punches (the player's ki blasts get no punch either). Returns the plan action (or why nothing happened) and the flight.
function M.npcPunch(ctx,a,heavy,ranged,drop,now,pp,ap)
 if INC.kbAt and now-INC.kbAt<M.INC_GAP and now>=INC.kbAt then return'gap'end
 do local ok,R=pcall(require,'goku_rush');if ok and R.busy and R.busy()then return'rush'end end
 if ranged then if(INC.rangedN or 0)<10 then INC.rangedN=(INC.rangedN or 0)+1;ilog('NPC_PUNCH '..className(a)..' ki / beam hit: not a punch (like your own ki blasts), no launch')end;return'ranged'end
 local st=settings()
 if st.effect=='off'then if(INC.offN or 0)<5 then INC.offN=(INC.offN or 0)+1;ilog('NPC_PUNCH '..className(a)..': EFEKT KAPALI -> only the game reaction (same as your punches)')end;return'off'end
 if flying(ctx.pawn)then return'flying'end
 local P=loc(ctx.pawn);local A=loc(a);if not(P and A)then return'noloc'end
 local rot;pcall(function()local r=ctx.pc:GetControlRotation();rot={Pitch=r.Pitch,Yaw=r.Yaw}end)
 local fw=nil;if not(rot and finite(tonumber(rot.Yaw)))then rot=nil;pcall(function()local v=ctx.pawn:GetActorForwardVector();fw={X=v.X,Y=v.Y,Z=v.Z}end)end
 local cm=cmOfAny(ctx.pawn);local md=cm and L.prop(cm,'MovementMode')
 local dir,src,by,bp=M.facingOpposite(rot,fw,not onGround(ctx.pawn))
 local ratio=ap/pp
 local tier=M.npcTier(S.rating or M.thresholds[S.tier or 1],ratio,st.choice,S.tier)
 local att={npc=true,key='npc '..fname(a),actors={a},tier=tier,me=ap,en=pp,dir=dir,anchor=A,keepFly=md==5}
 INC.kbAt=now;M._last=nil
 local okA,plan=pcall(M.apply,ctx,att,ctx.pawn,tonumber(drop)or 0,heavy and'heavy'or'normal')
 local f=M._last;M._last=nil
 if not okA then ilog('NPC_PUNCH apply '..tostring(plan));plan=nil end
 if f and f.npcHit then INC.launch={t0=now,start=P,r=ratio,d=f.dist,big=false,landed=false,flight=f}end
 ilog(string.format('NPC_PUNCH %s -> player tier %d %s (power x%.3g, %s, EFEKT %s) facing %s -> launch yaw %.0f pitch %.0f: %s%s',className(a),tier,M.tierName(tier),ratio,
  heavy and'heavy'or'normal',st.effect,src,by,bp,plan and tostring(plan.action)or'no plan',f and string.format(' %.1f m %s x%s',(f.dist or 0)/100,f.mode,M.speedFmt(f.spd))or' (no flight)'))
 return plan and plan.action or'none',f
end
local function guardTick(ctx,now)
 local P=loc(ctx.pawn);if not P then return end
 local cm=cmOfAny(ctx.pawn);local mode=cm and L.prop(cm,'MovementMode')
 if mode==1 or mode==2 then INC.groundZ=P.Z end
 local f=INC.launch;if not f then return end
 if now-f.t0>M.INC_GUARD_T or now<f.t0 then INC.launch=nil;return end
 local ref=math.min(f.start.Z,INC.groundZ or f.start.Z)
 if M.INC_UNDER_ON and P.Z<ref-M.INC_UNDER and mode~=5 then -- job 1560 FALL_GUARD_OFF: only with M.INC_UNDER_ON -- job 1454: a flying player may descend (no false guard during flight / rush)
  pcall(function()ctx.pawn:K2_SetActorLocation({X=f.start.X,Y=f.start.Y,Z=f.start.Z+150},false,{},true)end)
  if cm then pcall(function()cm:StopMovementImmediately()end)end
  ilog(string.format('NPC_PUNCH under-world guard: player %.0f m below the launch point -> back at it',(ref-P.Z)/100));INC.launch=nil;return
 end
 local fl=f.flight -- job 1710: the punch flight moves the player; its impact plays the landing (no second sound), else Landing_S once down
 if fl and not fl.done then f.t0=now;f.air=true;return end
 if fl and fl.cratered then f.landed=true end
 if not f.big and not f.landed then -- job 1488 LAND_SFX: a smaller launch that really left the ground -> Landing_S when it lands
  if not onGround(ctx.pawn)then f.air=true elseif f.air and now-f.t0>=.25 then f.landed=true
   pcall(function()require('dbsz_sfx').playLand(false,{X=P.X,Y=P.Y,Z=P.Z-90},ctx.pawn,'player launched (NPC_PUNCH)')end)end
 end
 if f.big and not f.landed and now-f.t0>=.25 and onGround(ctx.pawn)then f.landed=true
  local at={X=P.X,Y=P.Y,Z=P.Z-90};local rm=math.max(1.2,math.min(8,1.2+2*math.log(f.r,10)))
  local okc,cuts=pcall(M.carveBowl,ctx,at,{X=0,Y=0,Z=1},rm,'npc punch');local vox=okc and(tonumber(cuts)or 0)>0
  pcall(M.impactFx,ctx,{},at,{X=0,Y=0,Z=1},vox and rm or 0,M.groundBare('npc punch landing'),{big=true,why='player launched (NPC_PUNCH)'}) -- job 1488
  ilog(string.format('NPC_PUNCH landing impact r=%.1fm %s',rm,vox and'voxel'or'no voxel ground'))
 end
end
function M.incomingTick(ctx,now)
 local stunOn,pushOn=M.stunOn(),M.npcPunchOn()
 INC.owners={};for _,b in ipairs(bodies(ctx))do INC.owners[fname(b)]=true end
 pcall(guardTick,ctx,now)
 if stunOn then hookOnce()end
 local fgOn=M.flightGuardOn() -- job 1484 FLIGHT_GUARD
 do local cm=cmOfAny(ctx.pawn);local md=cm and L.prop(cm,'MovementMode');local fp=className(ctx.pawn)=='BP_Player_C'
  if fp and md==5 then INC.flyAt=now end
  if fp and cm and md~=5 and INC.fgUntil and now<INC.fgUntil and now>=INC.fgUntil-M.FG_T-1 then
   if fgOn then pcall(function()cm:SetMovementMode(5,0)end);INC.fgN=(INC.fgN or 0)+1;if INC.fgN<=10 then ilog(string.format('FLIGHT_GUARD flight kept after a weaker hit (movement mode %s -> flying)',tostring(md)))end end
  end
 end
 local inWin=now<INC.immuneUntil and now>=INC.immuneUntil-M.IMMUNE_T-1
 if inWin and stunOn then pcall(clean,ctx,false)end
 -- pre-arm: only weak attackers swinging near the player (0.5 s scan)
 if stunOn and not ctx.menu and(not INC.preAt or now-INC.preAt>=.5 or now<INC.preAt)then INC.preAt=now
  local weak,strong=false,false;local pp=M.playerPR(ctx.owner)
  if finite(pp)and pp>0 then for _,h in ipairs(L.hostiles(ctx.pawn,M.INC_SCAN))do local c,hv=swingOf(h.a)
   if(c=='attack'or c=='heavy'or c=='ki'or hv)then local ap=M.attackerPR(ctx,h.a);if finite(ap)and ap/pp<=M.WEAK_RATIO then weak=true else strong=true end end end end
  if weak and not strong then INC.immuneUntil=math.max(INC.immuneUntil,now+M.PREARM_T)end
  if strong and INC.immuneUntil>now then INC.immuneUntil=now end
 end
 local hp=tonumber(L.prop(ctx.owner,'HealthPlayer'));local mx=tonumber(L.prop(ctx.owner,'HealthMaximumPlayer'))
 local blocking=L.prop(ctx.owner,'Blocking')==true or L.prop(ctx.pawn,'Blockin')==true
 local wasBlocking=INC.blocking;INC.blocking=blocking
 if not(finite(hp)and finite(mx)and mx>0)then INC.last=nil;return end
 local last=INC.last;INC.last=hp
 if ctx.menu or not last or hp>=last or hp<=0 or not(stunOn or pushOn or fgOn)then return end -- job 1484: + FLIGHT_GUARD
 local drop=last-hp
 if kaioken()and drop<mx*.004 then return end
 if INC.hitAt and now-INC.hitAt<.12 and now>=INC.hitAt then return end
 local a,heavy,ranged=M.incAttacker(ctx);if not a then return end
 INC.hitAt=now
 local pp=M.playerPR(ctx.owner);local ap=M.attackerPR(ctx,a)
 if not(finite(pp)and pp>0 and finite(ap)and ap>0)then ilog('NPC_PUNCH power unknown for '..className(a)..' - no rule applied');return end
 local r=ap/pp;local weak=r<=M.WEAK_RATIO
 if INC.flyAt and now-INC.flyAt<.6 and now>=INC.flyAt then -- job 1484 FLIGHT_GUARD: the hit came while flying
  if fgOn and r<1 then INC.fgUntil=now+M.FG_T elseif(INC.fgStrong or 0)<5 then INC.fgStrong=(INC.fgStrong or 0)+1;ilog(string.format('FLIGHT_GUARD %s power x%.3g of mine: %s',className(a),r,fgOn and'stronger, the game reaction stays'or'off'))end
 end
 if not(stunOn or pushOn)then return end
 if weak and stunOn then INC.immuneUntil=now+M.IMMUNE_T;INC.blocking=wasBlocking;local n=0;pcall(function()n=clean(ctx,true)end)
  ilog(string.format('STUN_GUARD %s power x%.3g of mine (<= 10 %%): damage %.4g kept, no stagger (%d cleared)',className(a),r,drop,n))
 elseif not weak and INC.immuneUntil>now then INC.immuneUntil=now end
 -- job 1710 NPC_SAME_PUNCH: the old power-ratio knock (knock above, kept, not called) -> the player's own punch rules (M.npcPunch)
 if pushOn and weak and stunOn then ilog(string.format('NPC_PUNCH %s power x%.3g <= 10 %%: no push (ZAYIF RAKIP SERSEMLETEMEZ)',className(a),r))
 elseif pushOn then local ok,e=pcall(M.npcPunch,ctx,a,heavy,ranged,drop,now,pp,ap);if not ok then ilog('NPC_PUNCH '..tostring(e))end end
end
-- ---------------------------------------------------------------- job 1454 PLAYER_GUARD (F under the map)
-- Claude 2026-11-13 job 1454 (user: 'bazen karaktere F basayim derken haritanin altina isinliyor'). Cause in UE4SS.log 13.11 22:54: a
--  punched Numpad 3 rival fell through the voxel ground (PUNCH_TIERS FX at hit ... Z -189626, SKYGUARD 1039 m below) while the job 1390
--  LOCK_KEEP kept / re-wrote the player's lock on it ('LOCK kept ... dist=137m'); a teleport to the locked target (native F / vanish to
--  the lock target, the Goku ISINLANMA REFLEKSI passive) then put the player next to it - under the map. Now:
--  * a lock (native or kept) on a target that is falling more than 60 m below the player's last ground spot is dropped (no teleport
--    target under the world);
--  * PLAYER_GUARD: the last walking spot is remembered; within 4 s after F (rising edge) or a position jump > 25 m in one tick, a player
--    more than 60 m below that spot is put back on it; any fall more than 300 m below it for 1.5 s is undone too. Log PLAYER_GUARD.
-- Claude 2026-11-19 job 1560 FALL_GUARD_OFF (user: 'dusme korumasini tamamen kaldir, sorun cikiyor mu bakalim'; suspected of the off-map spawn
--  after a fast travel to The Past and of teleports while moving): PLAYER_GUARD (walking spot + 60 m / 300 m put-back) and the NPC_PUNCH
--  under-world put-back are OFF. Nothing deleted: set M.PG_ON=true (PLAYER_GUARD) and / or M.INC_UNDER_ON=true (launch put-back) to bring them back.
M.PG_ON=false;M.INC_UNDER_ON=false
M.PG_UNDER=6000;M.PG_DEEP=30000;M.PG_ARM=4;M.PG_JUMP=2500;M.PG_FALL_T=1.5;M.PG_GROUND_AGE=180
local PG={}
M.PG=PG
-- pure: s = {z, ground (Z of the last walking spot), armed (F / jump window), falling, fallFor} -> put back?, why
function M.pgDecide(s)
 if not(s.ground and finite(s.z))then return false end
 if s.armed and s.z<s.ground-M.PG_UNDER then return true,'after F / teleport'end
 if s.falling and(s.fallFor or 0)>=M.PG_FALL_T and s.z<s.ground-M.PG_DEEP then return true,'falling far below the ground'end
 return false
end
function M.underTarget(ctx,t)
 if not L.valid(t)or flying(t)then return false end
 local Q=loc(t);local g=PG.ground;if not(Q and g)then return false end
 if Q.Z>=g.Z-M.PG_UNDER then return false end
 local ok,on=pcall(onGround,t);return not(ok and on)
end
function M.playerGuardTick(ctx,now)
 if not M.PG_ON then PG.ground=nil;return end -- job 1560 FALL_GUARD_OFF (no walking spot, no put-back)
 local P=loc(ctx.pawn);if not P then return end
 local cm=cmOfAny(ctx.pawn);local mode=cm and L.prop(cm,'MovementMode')
 if mode==1 or mode==2 then PG.ground={X=P.X,Y=P.Y,Z=P.Z};PG.groundAt=now end
 local fd=keyDown(ctx.pc,'F');if fd and not PG.fWas then PG.armUntil=now+M.PG_ARM;PG.why='F'end;PG.fWas=fd
 if PG.last and PG.lastAt and now-PG.lastAt<.5 and now>=PG.lastAt then
  local d=math.sqrt((P.X-PG.last.X)^2+(P.Y-PG.last.Y)^2+(P.Z-PG.last.Z)^2)
  if d>M.PG_JUMP then PG.armUntil=now+M.PG_ARM;PG.why=string.format('jump %.0f m',d/100)end
 end
 PG.last=P;PG.lastAt=now
 if mode==3 then PG.fallAt=PG.fallAt or now else PG.fallAt=nil end
 local g=PG.ground;if g and PG.groundAt and(now-PG.groundAt>M.PG_GROUND_AGE or now<PG.groundAt)then g=nil end
 local armed=PG.armUntil~=nil and now<PG.armUntil and now>=PG.armUntil-M.PG_ARM-1
 local put,why=M.pgDecide({z=P.Z,ground=g and g.Z,armed=armed,falling=mode==3,fallFor=PG.fallAt and now-PG.fallAt or 0})
 if put then
  pcall(function()ctx.pawn:K2_SetActorLocation({X=g.X,Y=g.Y,Z=g.Z+120},false,{},true)end)
  if cm then pcall(function()cm:StopMovementImmediately()end)end
  log(string.format('PLAYER_GUARD %s (%s): player %.0f m below the last ground spot -> back on it',why,tostring(PG.why or'-'),(g.Z-P.Z)/100))
  PG.armUntil=nil;PG.fallAt=nil;PG.last=nil;PG.n=(PG.n or 0)+1
 end
end
-- ---------------------------------------------------------------- hub hooks
function M.init(h,l)Hub,L=h,l end
function M.reset()
 timeTick(0,true);ppTick(0,true);skyTick(0,true);soundTick(0,true);S.quake=nil
 for _,f in ipairs(S.flights)do if L.valid(f.a)then pcall(function()f.a:SetActorHiddenInGame(false)end)
  for _,p in ipairs(f.ign or{})do if L.valid(p)then pcall(M.ignorePair,f.a,p,false)end end end end -- job 1383
 S.flights={};S.cands={};S.attackers={};S.sched={};S.supp={};S.comps={};S.compAt=-1;S.candAt=-1;S.rating=nil;S.ratingAt=-1;terrain=nil;S.scanCache=nil;S.lock=nil
 for _,f in ipairs(S.fx)do L.killFx(f.c)end;S.fx={};S.flightFile=nil;wr(M.FLIGHT_FILE,'')
 for _,x in ipairs(S.ifx or{})do L.killFx(x.c)end;S.ifx={};for _,r in ipairs(S.rocks or{})do pcall(function()if L.valid(r.a)then r.a:K2_DestroyActor()end end)end;S.rocks={};S.debrisOn=false -- job 1391
 S.slides={} -- job 1392
end
local function scanCompanions(ctx,now)
 local out={}
 for _,cls in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C'})do
  local c=S.scanCache and S.scanCache[cls];local ok,all -- job 1534 PERF: a candidate scan of the last 0.5 s is reused
  if c and now-c.t<=.5 and now>=c.t then ok,all=true,c.list else ok,all=pcall(FindAllOf,cls)end
  for _,a in ipairs(ok and all or{})do if #out<8 and L.valid(a)and L.friendly(a)then out[#out+1]=a end end
 end
 return out
end
-- Claude 2026-11-12 job 1436b RIVAL_SLAM: GokuMod goku_companion_ai (another Lua state) asks for the impact of a Numpad 3 rival's ground /
--  wall slam through Mods/GokuKameMenu/rival_slam.txt ('slam <os.clock> x y z nx ny nz r'): the same crater (carveBowl, editable voxel
--  ground only) + impact FX as a punch landing (VURUS EFEKTLERI KAPALI -> bare). Read every 0.1 s, each request once, <= 3 s old.
M.RSLAM_FILE='Mods/GokuKameMenu/rival_slam.txt'
function M.rivalSlamTick(ctx,now)
 if S.rsAt and now-S.rsAt<.1 and now>=S.rsAt then return end;S.rsAt=now
 local f=io.open(M.RSLAM_FILE,'r');if not f then return end;local line=f:read('*l');f:close()
 if type(line)~='string'then return end
 local t,x,y,z,nx,ny,nz,r=line:match('^slam%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)')
 t=tonumber(t);if not t or t==S.rsLast then return end;S.rsLast=t
 if now-t>3 or now<t-1 then return end
 local at={X=tonumber(x),Y=tonumber(y),Z=tonumber(z)};local n={X=tonumber(nx)or 0,Y=tonumber(ny)or 0,Z=tonumber(nz)or 1};r=tonumber(r)or 1.5
 if not(finite(at.X)and finite(at.Y)and finite(at.Z))then return end
 local nn=(n.Z>.7)and{X=0,Y=0,Z=1}or n
 local ok,cuts=pcall(M.carveBowl,ctx,at,nn,r,'rival slam');local vox=ok and(tonumber(cuts)or 0)>0
 pcall(M.impactFx,ctx,{},at,nn,vox and r or 0,M.groundBare('rival slam'),{big=true,why='rival slam'}) -- job 1488
 log(string.format('PUNCH_TIERS RIVAL_SLAM impact r=%.1fm %s (crater + impact fx)',r,vox and'voxel'or'no voxel ground'))
end
-- Claude 2026-11-18 job 1534 STALE_HANDLE (crash 18.11 13:33 in a fight with 4 dying / respawning enemies): handles kept from before a
--  pause (photo mode, map load, a long hitch) are never read again. The kept lock and the flying / sliding targets are looked up again by
--  name (goku_travel_guard.refind); candidates, companions and the scan cache are dropped and come from fresh scans.
function M.afterGap(now)
 local T=require('goku_travel_guard')
 S.cands={};S.comps={};S.compAt=-1;S.candAt=-1;S.attackers={};S.scanCache=nil
 if S.lock then local o=T.refind(S.lock.name);if o then S.lock.a=o else S.lock=nil end end
 for _,f in ipairs(S.flights)do local o=T.refind(f.name);if o then f.a=o else f.done=true;f.a=nil end end
 for i=#S.slides,1,-1 do local s=S.slides[i];local o=s.name and T.refind(s.name);if o then s.a=o else table.remove(S.slides,i)end end
end
-- Claude 2026-11-19 job 1567 TRAVEL_RESET (scan 19.11): a map change (goku_travel_guard LoadMap pre-hook) drops every kept engine handle
--  of the old world WITHOUT touching it: impact / ground FX, debris rocks, slides, flights, the kept lock, candidates, the hit-stop /
--  post-process / sky / quake state and the master-silence SoundMix (its outer was the old PlayerController: the next silence() read the
--  freed object). Only a running silence is popped first, while its controller still exists. M.afterGap (pauses) is unchanged.
function M.travelReset()
 if S.sound and L and L.valid and L.valid(S.sound.pc)then pcall(soundTick,0,true)end
 S.sound=nil;S.mixObj=nil;S.time=nil;S.pp=nil;S.sky=nil;S.quake=nil
 S.fx={};S.ifx={};S.rocks={};S.slides={};S.flights={};S.lock=nil;S.launchedAt={}
 S.cands={};S.comps={};S.compAt=-1;S.candAt=-1;S.attackers={};S.scanCache=nil
 S.debrisCtx=nil;S.debrisOn=false;S.debrisGen=(S.debrisGen or 0)+1
 INC.launch=nil;INC.last=nil;M._last=nil -- job 1710
 -- Claude 2026-11-19 job 1581 SCHED_TRAVEL (scan 19.11f): the delayed actions (later(): dust / crater waves / sun / fade / flash, they
 --  capture the old world's ctx, pawn, controller and crater world) and the post-process effect step were kept; the first hub tick in
 --  the new world ran the due ones on old handles (stale-handle crash pattern). Dropped too (Lua only). No feature change.
 S.sched={};S.ppFx=nil
 M.travelResets=(M.travelResets or 0)+1
end
do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and type(T.listen)=='function'then T.listen(function()local ok,e=pcall(M.travelReset);if not ok then pcall(log,'PUNCH_TIERS travel reset '..tostring(e))end end)end end
function M.tick(ctx)
 local now=ctx.now
 do local g=S.hubAt and(now-S.hubAt>1 or now<S.hubAt);S.hubAt=now;if g then pcall(M.afterGap,now)end end -- job 1534
 schedTick(now);fxTick(now);timeTick(now);ppTick(now);skyTick(now);soundTick(now);quakeTick(now)
 if terrain then pcall(terrain.tick,.05)end
 pcall(M.rivalSlamTick,ctx,now) -- job 1436b RIVAL_SLAM
 do local ok,e=pcall(M.incomingTick,ctx,now);if not ok then once('inc'..tostring(e),'STUN_GUARD / NPC_PUNCH '..tostring(e))end end -- job 1444 (also with EFEKT KAPALI)
 do local ok,e=pcall(M.playerGuardTick,ctx,now);if not ok then once('pg'..tostring(e),'PLAYER_GUARD '..tostring(e))end end -- job 1454
 for k,t in pairs(S.supp)do if now>t then S.supp[k]=nil end end
 -- thresholds from the widget
 if not S.cdoDone and(now>=S.cdoAt or now<S.cdoAt-60)then S.cdoAt=now+15;S.cdoTry=S.cdoTry+1;local ok,r=pcall(readCDO);if ok and r then S.cdoDone=true end end
 -- rating / tier (1 s)
 if now-S.ratingAt>=1 or now<S.ratingAt then S.ratingAt=now
  local r=statSum(ctx.owner) -- job 1383: a 0 reading (map load / menu, log 14:52:39) keeps the last good tier
  if r and r>0 then S.rating=r;local t=M.tierOf(r);if t~=S.tier then log(string.format('PUNCH_TIERS tier %d %s (rating %.4g, %s)',t,M.tierName(t),r,M.source))end;S.tier=t
   if S.knownW~=t then S.knownW=t;wr(M.KNOWN_FILE,tostring(t))end end
  S.best=bestDamage(ctx.owner);S.formMult=tonumber(L.prop(ctx.owner,'TransformMultipler'))or 1
 end
 pcall(M.lockTick,ctx,now) -- job 1390 LOCK_KEEP (every hub tick, also with EFEKT KAPALI)
 local st=settings()
 if st.effect=='off'or ctx.menu or not S.rating then return end
 do local ok,R=pcall(require,'goku_rush');if ok and R.busy and R.busy()then return end end
 -- attackers: the player + friendly companions (2 s scan)
 if now-S.compAt>=2 or now<S.compAt then S.compAt=now;S.comps=scanCompanions(ctx,now)end
 local live={}
 local pk='player'
 local pr=S.attackers[pk]or{key=pk,player=true,fl={}};pr.actors={ctx.pawn,ctx.owner~=ctx.pawn and ctx.owner or nil};pr.tier=M.effective(st.choice,S.tier)
 live[pk]=pr
 for _,a in ipairs(S.comps)do if L.valid(a)then local k=fname(a);local r=S.attackers[k]or{key=k,fl={}};r.actors={a}
  local cr=M.companionRating(S.rating,tonumber(L.prop(a,'Damage')),S.best,S.formMult);local ct=M.tierOf(cr)
  r.tier=(type(st.choice)=='number')and math.min(ct,M.effective(st.choice,S.tier))or ct;live[k]=r end end
 S.attackers=live
 local busy=false
 for _,r in pairs(live)do pcall(pollAttacker,r,now);if r.lastAttack and now-r.lastAttack<.6 then busy=true end end
 for f,_ in pairs(S.flags)do once('flag'..f,'PUNCH_TIERS native heavy flag '..f..' present')end
 if not busy then S.cands={};return end
 -- candidates near attacking attackers (0.4 s scan)
 if now-S.candAt>=.4 or now<S.candAt then S.candAt=now
  local centers={};for _,r in pairs(live)do if r.lastAttack and now-r.lastAttack<.6 then for _,a in ipairs(r.actors)do local p=loc(a);if p then centers[#centers+1]={p=p,r=r};break end end end end
  local keep={};local count=0;local me='';pcall(function()me=L.prop(ctx.pawn,'PlayerReference'):GetFullName()end);local r2=M.SCAN_RANGE*M.SCAN_RANGE
  if #centers>0 then
   -- job 1534 PERF: FindAllOf walks every UObject. A new busy period scans the three classes (as before); while it lasts one class per
   --  0.4 s scan, the candidates of the other classes from the previous scans are kept while valid and still in range.
   local CL={'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'};local list
   if next(S.cands)==nil then list=CL else S.candCls=(S.candCls or 0)%#CL+1;list={CL[S.candCls]}end
   local scanSet={};for _,c in ipairs(list)do scanSet[c]=true end
   local function inRange(q)for _,c in ipairs(centers)do if(q.X-c.p.X)^2+(q.Y-c.p.Y)^2+(q.Z-c.p.Z)^2<=r2 then return true end end;return false end
   for n,old in pairs(S.cands)do if count<24 and not scanSet[old.cls or'']and L.valid(old.a)then local q=loc(old.a);if q and inRange(q)then keep[n]=old;count=count+1 end end end
   for _,cls in ipairs(list)do -- one pass for every attacking attacker
    local ok,all=pcall(FindAllOf,cls);if ok and type(all)=='table'then S.scanCache=S.scanCache or{};S.scanCache[cls]={t=now,list=all}end
    for _,a in ipairs(ok and all or{})do if count<24 and L.enemy(a,ctx.pawn,me)then local q=loc(a)
     if q and inRange(q)then local n=fname(a)
      if not keep[n]then local old=S.cands[n];keep[n]={a=a,cls=cls,hp=old and old.hp or(L.hp(a))};count=count+1 end end end end
   end
  end
  S.cands=keep
 end
 for n,c in pairs(S.cands)do
  if L.valid(c.a)then
   local hp=L.hp(c.a)
   if finite(hp)and finite(c.hp)and hp<c.hp and not S.supp[n]and not flying(c.a)then
    local drop=c.hp-hp;local q=loc(c.a);local best,bd
    if q then for _,r in pairs(live)do if r.lastAttack and now-r.lastAttack<=M.WINDOW then for _,a in ipairs(r.actors)do local p=loc(a)
     if p then local d=(p.X-q.X)^2+(p.Y-q.Y)^2+(p.Z-q.Z)^2;if d<=M.HIT_RANGE*M.HIT_RANGE and(not bd or d<bd)then best,bd=r,d end end end end end end
    if best then local kind=(best.armed or(best.lastHeavy and now-best.lastHeavy<=M.WINDOW))and'heavy'or'normal'
     if best.player then pcall(M.bridgeHit,now,c.a,kind)end -- job 1489 SESLER bridge
     local ok,why=pcall(M.apply,ctx,best,c.a,drop,kind);if not ok then once('apply'..tostring(why),'PUNCH_TIERS apply '..tostring(why))end end
   end
   c.hp=L.valid(c.a)and L.hp(c.a)or hp
  end
 end
end
-- ---------------------------------------------------------------- AYARLAR rows (goku_settings_panel)
M.INFO={
 punchEffect='Sok dalgasinin ne zaman cikacagi.\n\n   AGIR VURUS: sadece kombo bitirici / agir vurusta; normal yumrukta itis %30\n   DUZ VURUS: sadece normal yumruklarda\n   HER VURUS: her yumrukta; agir ekran efektleri yine 10 sn\'de bir\n   KAPALI: oyunun normal davranisi',
 punchTier='Tikla: kademe listesi acilir; kilitli kademeler secilemez.\n\n   OTOMATIK: oyunun guc kademesi, statlarin toplami\n   Elle secim: su anki kademeni gecemez\n\nEfekt ve itis secilen kademeden, hasar gercek gucunden gelir.',
 punchErase='Cok yuksek kademede vurulan rakibin silinmesi.\n\n   ACIK: 26-29. kademede vurulan rakip silinir; 29. kademede menzildeki tum rakipler\n   KAPALI: silmek yerine yorungeye firlatir\n\nBosslar ve hikaye karakterleri asla silinmez / firlatilmaz.',
 stPunch='Oyunun POWER SCALING kademesi: 7 statin toplami (CANLILIK, ENERGY, STRENGTH, SPIRIT, FURY, CEVIKLIK, ARCANE).',
 punchLight='EFEKT modunda efekt almayan vuruslarin itisi: AGIR VURUS\'ta normal yumruklar, DUZ VURUS\'ta agir vuruslar.\n\n   %30 ITIS: kademe itisinin %30\'u kadar duz itis; FAR / YORUNGE / alan hasari yok\n   TAM KADEME: kademenin tam itisi ve FAR / YORUNGE davranisi\n\nSok dalgasi, alan hasari ve ekran efektleri yine sadece EFEKT moduna gore.',
}
M.LIGHT_TEXT={['30']='HAFIF VURUS: %30 ITIS',full='HAFIF VURUS: TAM KADEME'}
local function note(s)if L then L.log(s)else print('[GokuKameMenu] '..s..'\n')end end
function M.tierText(choice,cur)
 if type(choice)~='number'then return'YUMRUK KADEMESI: OTOMATIK'end
 local t=M.effective(choice,cur);return'YUMRUK KADEMESI: '..t..'/'..cur..' '..M.tierName(t)..(math.floor(choice)>cur and('  '..M.TEMP_NOTE)or'') -- job 1384 (audit)
end
-- Claude 2026-11-07 job 1384 PUNCH_TIER_MENU (user: 'yumruk kademesi menu gibi olsun'): YUMRUK KADEMESI opens a list in AYARLAR
--  (goku_settings_panel popup): OTOMATIK + the 29 tiers '<n>. <NAME>  (>= threshold)'; tiers above the current one [KILITLI] (never
--  chosen), the current one '<< SENIN KADEMEN', the chosen one highlighted. A choice is written at once (punch_tier.txt) and logged.
local function langEN()local lg=rawget(_G,'GokuLang');local ok,v=pcall(function()return lg~=nil and lg.enabled()end);return ok and v==true end
M.TEMP_NOTE='(GECICI: GUNCEL KADEMEN KULLANILIYOR)'
M.SHORT_TR={{1e15,'Ka'},{1e12,'T'},{1e9,'Mr'},{1e6,'Mn'},{1e3,'B'}}
M.SHORT_EN={{1e15,'Qa'},{1e12,'T'},{1e9,'B'},{1e6,'M'},{1e3,'K'}}
function M.shortNum(x,en)
 x=tonumber(x);if not finite(x)then return'?'end
 local function num(v)local s=string.format('%.1f',v);s=s:gsub('%.0$','');if not en then s=s:gsub('%.',',')end;return s end
 if x>=1e18 then local e=math.floor(math.log(x,10)+1e-9);local m=x/10^e;return(m>=1.05 and(num(m)..'x')or'')..'10^'..e end
 for _,u in ipairs(en and M.SHORT_EN or M.SHORT_TR)do if x>=u[1]then return num(x/u[1])..' '..u[2]end end
 return num(x)
end
local function capTier(cur)return math.max(1,math.min(#M.T,math.floor(tonumber(cur)or tonumber(S.tier)or 1)))end
function M.menuTitle(cur)cur=capTier(cur);local ch=settings().choice
 return'YUMRUK KADEMESI SEC  |  SENIN KADEMEN: '..cur..'/'..#M.T..' '..M.tierName(cur)..((type(ch)=='number'and math.floor(ch)>cur)and('  '..M.TEMP_NOTE)or'')end
function M.tierOptions(cur)
 cur=capTier(cur)
 local en=langEN();local ch=settings().choice;local sel=type(ch)=='number'and M.effective(ch,cur)or nil
 local over=type(ch)=='number'and math.floor(ch)>cur and math.floor(ch)or nil -- job 1384 (audit): stored choice above the live tier
 local out={{value='auto',label=(sel==nil and'> 'or'')..'OTOMATIK - OYUNUN KADEMESI  ('..cur..'. '..M.tierName(cur)..')',selected=sel==nil,current=false,locked=false}}
 for i=1,#M.T do
  local lab=(sel==i and'> 'or'')..i..'. '..M.tierName(i)..'  (>= '..M.shortNum(M.thresholds[i]or M.FALLBACK[i],en)..')'
  if i>cur then lab=lab..'  [KILITLI]'..(over==i and'  << SECIMIN'or'')elseif i==cur then lab=lab..'  << SENIN KADEMEN'..(over and('  '..M.TEMP_NOTE)or'')end
  out[#out+1]={value=i,label=lab,selected=sel==i,current=i==cur,locked=i>cur}
 end
 return out
end
-- v: 'auto' or 1 .. current tier; a locked (higher) tier is refused and nothing is written
function M.chooseTier(v,cur)
 cur=capTier(cur)
 local n=(v=='auto')and'auto'or tonumber(v)
 if n~='auto'and(not n or n~=math.floor(n)or n<1 or n>cur)then note(string.format('PUNCH_TIERS choice %s refused (locked, current tier %d)',tostring(v),cur));return false end
 if n~='auto'then n=math.floor(n)end
 wr(M.TIER_FILE,tostring(n));M.invalidate()
 local back=settings().choice;local ok=tostring(back)==tostring(n)
 note(string.format('PUNCH_TIERS choice -> %s (current tier %d, menu, file %s)',tostring(n),cur,ok and'ok'or('YAZILAMADI '..M.TIER_FILE)))
 return ok
end
function M.rows()
 local function curTier()return math.max(1,math.min(#M.T,math.floor(tonumber(S.tier)or 1)))end
 return{
  punchLight={key='punchLight',text=function()return M.LIGHT_TEXT[settings().light]end,on=function()return settings().light=='30'end,
   colors={{R=.3,G=.6,B=.45,A=.95}},flip=function()local n=settings().light=='full'and'30'or'full';wr(M.LIGHT_FILE,n);M.invalidate()
    note('PUNCH_TIERS light hits -> '..n..(settings().light==n and''or' (YAZILAMADI '..M.LIGHT_FILE..')'))end,file=M.LIGHT_FILE},
  punchEffect={key='punchEffect',text=function()return M.EFFECT_TEXT[settings().effect]end,on=function()return settings().effect~='off'end,
   flip=function()local e=settings().effect;local n=M.EFFECTS[1];for i,v in ipairs(M.EFFECTS)do if v==e then n=M.EFFECTS[i%#M.EFFECTS+1]end end;wr(M.EFFECT_FILE,n);M.invalidate()end,file=M.EFFECT_FILE},
  punchTier={key='punchTier',text=function()return M.tierText(settings().choice,curTier())end,
   on=function()return type(settings().choice)~='number'end,colors={{R=.25,G=.55,B=.9,A=.95}},
   menu=true,options=function()return M.tierOptions(curTier())end,choose=function(v)return M.chooseTier(v,curTier())end, -- job 1384 list
   menuTitle=function()return M.menuTitle(curTier())end,
   flip=function()local cur=curTier();local n=M.nextChoice(settings().choice,cur);wr(M.TIER_FILE,tostring(n));M.invalidate() -- job 1383: logged + read back
    local back=settings().choice;note(string.format('PUNCH_TIERS choice -> %s (current tier %d, file %s)',tostring(n),cur,tostring(back)==tostring(n)and'ok'or('YAZILAMADI '..M.TIER_FILE)))end,file=M.TIER_FILE},
  punchErase={key='punchErase',text=function()return settings().erase and'SILME: ACIK'or'SILME: KAPALI'end,on=function()return settings().erase end,
   colors={{R=.85,G=.2,B=.5,A=.95}},flip=function()wr(M.ERASE_FILE,settings().erase and'off'or'on');M.invalidate()end,file=M.ERASE_FILE},
  stPunch={key='stPunch',readonly=true,text=function()local t=curTier();local r=S.rating
    return'GUNCEL KADEME: '..t..'/'..#M.T..' '..M.tierName(t)..(r and string.format(' (GUC %.3g)',r)or'')end,on=function()return true end,
   colors={{R=.22,G=.3,B=.45,A=.95}},flip=function()end},
 }
end
-- job 1384 (audit): EFEKT KAPALI -> plan nil / tick returns early, so HAFIF VURUS / YUMRUK KADEMESI / SILME do nothing: the panel greys
--  them (d.inactive() = reason, shown before the info text)
M.OFF_NOTE='EFEKT KAPALI iken etkisiz.'
do local raw=M.rows
 function M.rows()local t=raw();local function off()return settings().effect=='off'and M.OFF_NOTE or nil end
  for _,k in ipairs({'punchLight','punchTier','punchErase'})do if t[k]then t[k].inactive=off end end;return t end
end
-- job 1386: GUCLU / ESIT / ZAYIF RAKIBI IT rows (AYARLAR > OYNANIS > YUMRUK GUCU)
M.INFO.punchStrong='Senden guclu rakip itilsin mi: guc farki %10\'dan fazla, rakip lehine.\n\n   ACIK: itilir\n   KAPALI: sadece hasar ve oyunun normal vurusu; itis / FAR / YORUNGE / SILME yok\n\nSok dalgasi yine EFEKT moduna gore. Guc = hedef kartindaki guc, can x hasar.'
M.INFO.punchEqual='Gucu sana esit rakip itilsin mi: fark +-%10 icinde.\n\n   ACIK: itilir\n   KAPALI: sadece hasar ve oyunun normal vurusu; itis / FAR / YORUNGE / SILME yok\n\nSok dalgasi yine EFEKT moduna gore.'
M.INFO.punchWeak='Senden zayif rakip itilsin mi: senin gucun %10\'dan fazla ustun.\n\n   ACIK: itilir\n   KAPALI: sadece hasar ve oyunun normal vurusu; itis / FAR / YORUNGE / SILME yok\n\nSok dalgasi yine EFEKT moduna gore.'
M.PUSH_COL={strong={R=.85,G=.35,B=.25,A=.95},equal={R=.85,G=.7,B=.2,A=.95},weak={R=.3,G=.7,B=.35,A=.95}}
do local raw=M.rows
 function M.rows()local t=raw()
  for _,k in ipairs(M.PUSH_KINDS)do local key=M.PUSH_KEYS[k]
   t[key]={key=key,text=function()return M.PUSH_TEXT[k]..(settings().push[k]and'ACIK'or'KAPALI')end,on=function()return settings().push[k]==true end,
    colors={M.PUSH_COL[k]},file=M.PUSH_FILES[k],inactive=function()return settings().effect=='off'and M.OFF_NOTE or nil end,
    flip=function()local n=settings().push[k]and'off'or'on';wr(M.PUSH_FILES[k],n);M.invalidate()
     note('PUNCH_TIERS push '..k..' -> '..n..((settings().push[k]==(n=='on'))and''or(' (YAZILAMADI '..M.PUSH_FILES[k]..')')))end}
  end
  return t end
end
-- job 1402b PUNCH_HITFX row (AYARLAR > OYNANIS > YUMRUK GUCU, under EFEKT)
M.INFO.punchHitFx='Vurus anindaki gorsel efektler.\n\n   ACIK: efektler EFEKT moduna gore cikar\n   KAPALI: vurulan yerde sok dalgasi kuresi, halkalar, toz, patlama, flas, kamera sarsintisi ve agir ekran efektleri yok\n\nAgir ekran efektleri: yavas cekim, zaman durmasi, siyah-beyaz, glitch, hologram, sahte cokme, sessizlik, gokyuzu degisimi.\nYere carpma efektleri ayri: krater, toz, tas parcalari, duraklama ve carpma sesi YERE CARPMA EFEKTLERI satirina bagli.\nOynanis ayni: itis, FAR / YORUNGE / SILME, alan hasari, guce gore itis ve kilit korunur.' -- job 1488
M.INFO.punchGroundFx='Bir karakter yere / duvara carpinca cikan efektler.\n\n   ACIK: toz bulutu, halka, tas parcalari, vurus duraklamasi, kraterin taban tozu ve gum sesi (varsayilan)\n   KAPALI: bunlar cikmaz, yere carpan sadece kayar\n\nKimler: yumrukla firlattigin rakip ya da yoldas, NPC YUMRUK GUCU ile firlatilan sen, Numpad 3 rakibinin seni yere cakmasi.\nVURUS EFEKTLERI KAPALI olsa da cikar. Krater, yani zeminin oyulmasi, iki durumda da olusur.\nSESLER DRAGON BALL iken carpma sesi DBSZ inis sesidir, bu satirdan bagimsiz.' -- job 1488
do local raw=M.rows
 function M.rows()local t=raw()
  t.punchHitFx={key='punchHitFx',text=function()return settings().hitfx and'VURUS EFEKTLERI: ACIK'or'VURUS EFEKTLERI: KAPALI'end,on=function()return settings().hitfx==true end,
   colors={{R=.55,G=.45,B=.85,A=.95}},file=M.HITFX_FILE,inactive=function()return settings().effect=='off'and M.OFF_NOTE or nil end,
   flip=function()local n=settings().hitfx and'off'or'on';wr(M.HITFX_FILE,n);M.invalidate()
    note('PUNCH_TIERS hit fx -> '..n..((settings().hitfx==(n=='on'))and''or(' (YAZILAMADI '..M.HITFX_FILE..')')))end}
  t.punchGroundFx={key='punchGroundFx',text=function()return settings().groundfx and'YERE CARPMA EFEKTLERI: ACIK'or'YERE CARPMA EFEKTLERI: KAPALI'end,on=function()return settings().groundfx==true end, -- job 1488
   colors={{R=.6,G=.45,B=.3,A=.95}},file=M.GROUNDFX_FILE,
   flip=function()local n=settings().groundfx and'off'or'on';wr(M.GROUNDFX_FILE,n);M.invalidate()
    note('PUNCH_TIERS ground fx -> '..n..((settings().groundfx==(n=='on'))and''or(' (YAZILAMADI '..M.GROUNDFX_FILE..')')))end}
  return t end
end
-- job 1403b PUNCH_DIST rows (AYARLAR > OYNANIS > YUMRUK GUCU, under YUMRUK KADEMESI)
M.INFO.punchDist="Vurdugun rakip kamera yonunde yazdigin mesafeye firlar; en fazla 5000 m = 5 km.\n\n   KAPALI: kademenin kendi mesafesi\n   Mesafe yazilinca: bu vurusta kademenin firlatma mesafesi gecersiz, FAR / YORUNGE / SILME dahil\n\nYolda bir sey varsa orada durur. Krater, carpma efektleri ve alan hasari secili KADEMEYE bagli.\nKimlere: MESAFE SINIRI satiri. HAFIF VURUS %30 ITIS iken efektsiz vuruslar bu mesafenin %30'u.\nNPC seni vurunca (NPC YUMRUK GUCU) ayni mesafe gecerli; yon baktigin yonun tam tersi.\nTikla: liste; kutuya sayi yazip UYGULA, orn. 250 ya da 2 km." -- job 1710
M.INFO.punchDistRule="FIRLATMA MESAFESI kimlere uygulanir.\n\n   1/4 GUC: sadece gucu seninkinin en fazla 1/4'u olan rakiplere; daha gucluler ve gucu okunamayanlar kademe davranisinda kalir\n   BUTUN SEVIYELER: guc farki ne olursa olsun her rakibe\n\nGuc = can x hasar, hedef kartindaki gibi.\nAntrenman mankeni ve KAPALI olan GUCLU / ESIT / ZAYIF RAKIBI IT satirlari yine gecerli."
function M.distText(v)return v and('FIRLATMA MESAFESI: '..v..' m')or'FIRLATMA MESAFESI: KAPALI'end
M.DIST_RULE_TEXT={quarter='MESAFE SINIRI: 1/4 GUC',all='MESAFE SINIRI: BUTUN SEVIYELER'}
M.DIST_BAD='Gecersiz deger: 1 - 5000 m arasi bir sayi yaz (0 = KAPALI, 2 km de olur)'
-- v: 'off' | number (metres) -> writes punch_dist.txt, read back; returns ok
function M.setDist(v)
 local n=nil;if v~='off'then n=M.parseDist(tostring(v))end
 wr(M.DIST_FILE,n and tostring(n)or'off');M.invalidate()
 local back=settings().dist;local ok=back==n
 note(string.format('PUNCH_TIERS dist -> %s (file %s)',n and(n..' m')or'off',ok and'ok'or('YAZILAMADI '..M.DIST_FILE)))
 return ok
end
-- typed text (settings popup box) -> ok | false, message
function M.applyDistText(s)
 local n,why=M.parseDist(s)
 if not n and why=='bad'then note('PUNCH_TIERS dist input refused: '..tostring(s));return false,M.DIST_BAD end
 return M.setDist(n or'off')
end
function M.distOptions()
 local cur=settings().dist
 local out={{value='off',label=(cur==nil and'> 'or'')..'KAPALI - KADEME MESAFESI',selected=cur==nil,current=false,locked=false}}
 local known=false
 for _,n in ipairs(M.DIST_PRESETS)do if n==cur then known=true end;out[#out+1]={value=n,label=(n==cur and'> 'or'')..n..' m',selected=n==cur,current=false,locked=false}end
 if cur and not known then out[#out+1]={value=cur,label='> '..cur..' m',selected=true,current=false,locked=false}end
 return out
end
function M.distTitle()local v=settings().dist;return v and('FIRLATMA MESAFESI  |  SIMDI: '..v..' m  |  YAZ:')or'FIRLATMA MESAFESI  |  SIMDI: KAPALI  |  YAZ:'end
do local raw=M.rows
 function M.rows()local t=raw()
  local function off()return settings().effect=='off'and M.OFF_NOTE or nil end
  t.punchDist={key='punchDist',text=function()return M.distText(settings().dist)end,on=function()return settings().dist~=nil end,
   colors={{R=.2,G=.62,B=.72,A=.95}},file=M.DIST_FILE,inactive=off,
   menu=true,options=function()return M.distOptions()end,choose=function(v)return M.setDist(v)end,menuTitle=function()return M.distTitle()end,
   input={hint=function()return'1 - 5000 m'end,value=function()local v=settings().dist;return v and tostring(v)or''end,apply=function(s)return M.applyDistText(s)end},
   flip=function()local cur=settings().dist;local n='off' -- no list popup: cycle KAPALI -> presets -> KAPALI
    if cur==nil then n=M.DIST_PRESETS[1]else for _,p in ipairs(M.DIST_PRESETS)do if p>cur then n=p;break end end end
    M.setDist(n)end}
  t.punchDistRule={key='punchDistRule',text=function()return M.DIST_RULE_TEXT[settings().distRule]end,on=function()return settings().distRule=='quarter'end,
   colors={{R=.3,G=.55,B=.65,A=.95}},file=M.DIST_RULE_FILE,
   inactive=function()if settings().effect=='off'then return M.OFF_NOTE end;if settings().dist==nil then return M.DIST_OFF_NOTE end end,
   flip=function()local n=settings().distRule=='all'and'quarter'or'all';wr(M.DIST_RULE_FILE,n);M.invalidate()
    note('PUNCH_TIERS dist rule -> '..n..(settings().distRule==n and''or(' (YAZILAMADI '..M.DIST_RULE_FILE..')')))end}
  return t end
end
M.DIST_OFF_NOTE='FIRLATMA MESAFESI KAPALI iken etkisiz.'
-- job 1411b PUNCH_SPEED row (AYARLAR > OYNANIS > YUMRUK GUCU, under MESAFE SINIRI)
function M.speedMul()local v=tonumber(settings().speed)or 1;if not(v==v and v>=1)then v=1 end;return math.min(M.SPEED_MAX,v)end
M.INFO.punchSpeed="Vurdugun rakibin ucus hizi carpani.\n\nAralik: x1 - x100. x1 = simdiki hiz: 3 m yaklasik 1.1 sn, 50 m 2.1 sn, 300 m 2.8 sn, 800 m ve ustu en fazla 3.2 sn.\nxN: ayni mesafe N kat kisa surede alinir; orn. 5 km x10 = 0.32 sn, x100 = 0.032 sn.\nMesafe, krater, carpma efektleri, vurus duraklamasi, alan hasari, itis kurallari ve yere carptiktan sonraki kayma degismez.\nYuksek hizda da duvarin / zeminin icinden gecmez, yoldaki ilk yuzeyde durur.\nGecerli: senin yumruklarin ve seni vuran NPC yumruklari (NPC YUMRUK GUCU).\nTikla: liste; kutuya carpan yazip UYGULA, orn. 5, x5 ya da 2.5." -- job 1710
function M.speedText(v)return'FIRLATMA HIZI: x'..M.speedFmt(v)end
M.SPEED_BAD='Gecersiz deger: 1 - 100 arasi bir carpan yaz (orn. 5, x5, 2.5)'
-- v: number | text -> writes punch_speed.txt, read back; returns ok
function M.setSpeed(v)
 local n=M.parseSpeed(tostring(v))or 1
 wr(M.SPEED_FILE,M.speedFmt(n));M.invalidate()
 local back=settings().speed;local ok=back==n
 note(string.format('PUNCH_TIERS speed -> x%s (file %s)',M.speedFmt(n),ok and'ok'or('YAZILAMADI '..M.SPEED_FILE)))
 return ok
end
-- typed text (settings popup box) -> ok | false, message
function M.applySpeedText(s)
 local n,why=M.parseSpeed(s)
 if not n then note('PUNCH_TIERS speed input refused: '..tostring(s)..' ('..tostring(why)..')');return false,M.SPEED_BAD end
 return M.setSpeed(n)
end
function M.speedOptions()
 local cur=M.speedMul();local out={};local known=false
 for _,n in ipairs(M.SPEED_PRESETS)do local sel=math.abs(n-cur)<1e-9;if sel then known=true end
  out[#out+1]={value=n,label=(sel and'> 'or'')..'x'..M.speedFmt(n)..(n==1 and' - NORMAL HIZ'or''),selected=sel,current=false,locked=false}end
 if not known then out[#out+1]={value=cur,label='> x'..M.speedFmt(cur),selected=true,current=false,locked=false}end
 return out
end
function M.speedTitle()return'FIRLATMA HIZI  |  SIMDI: x'..M.speedFmt(M.speedMul())..'  |  YAZ:'end
do local raw=M.rows
 function M.rows()local t=raw()
  t.punchSpeed={key='punchSpeed',text=function()return M.speedText(M.speedMul())end,on=function()return M.speedMul()>1 end,
   colors={{R=.25,G=.5,B=.8,A=.95}},file=M.SPEED_FILE,inactive=function()return settings().effect=='off'and M.OFF_NOTE or nil end,
   menu=true,options=function()return M.speedOptions()end,choose=function(v)return M.setSpeed(v)end,menuTitle=function()return M.speedTitle()end,
   input={hint=function()return'x1 - x100'end,value=function()return M.speedFmt(M.speedMul())end,apply=function(s)return M.applySpeedText(s)end},
   flip=function()local cur=M.speedMul();local n=M.SPEED_PRESETS[1] -- no list popup: cycle the presets
    for _,p in ipairs(M.SPEED_PRESETS)do if p>cur+1e-9 then n=p;break end end
    M.setSpeed(n)end}
  return t end
end
return M
