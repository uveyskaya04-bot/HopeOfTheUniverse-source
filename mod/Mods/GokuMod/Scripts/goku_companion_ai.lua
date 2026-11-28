-- Claude 2026-11-12 job 1441 RIVAL_FOLLOW2 (user test 12.11 'takip ediyor ama sadece 1 donusumle sinirli'): the rival re-picks its
--  form every time the player changes form (up and down) by TIER (form multiplier / family base multiplier), 5 s between two
--  transformations, 1-2 s reaction, health refill per Mods/GokuMod/companion_rivalrefill.txt (default on), own COMPANION_FOLLOW log
--  budget (the 60-line AI budget had hidden every follow line). Vanish-behind spots +40 cm (no teleport into a slope). See the block.
-- Claude 2026-11-12 job 1436b RIVAL_AI3 (user 14:05 #2-#7, 14:07 A-D; only RAKIP AI: AKILLI; M.P3 per ZORLUK, block 'job 1436b AI3'):
--  #2 HP MOOD: own health < 35 % (off > 45 %) = cautious (+guard / dodge / vanish chances, half launch, shorter strings, longer pauses,
--     more zoning, retreat + ki charge at range, no rush, no long chase); player < 30 % (off > 38 %) = aggressive (press, short pauses,
--     longer strings, no zoning, +signature chance / shorter cooldown); both = desperate (aggressive + half the guard bonus).
--  #3 WHIFF PUNISH: the player's heavy swing (goku_companion_voice heavy montage, started within 6.5 m) with no health loss on this rival
--     and no guard until the swing ends (MeleeAttack? off) / 1 s, or a player beam (player_beam.txt fire) aimed at it that never hurt it
--     and was not guarded -> counter at once: melee in reach, else teleport behind + counter, else dash (chance KOLAY 25 .. EFSANE 85 %).
--  #4 CHARGE INTERRUPT (ZOR / EFSANE): player_beam.txt 'charge' -> after the reaction time 35 / 60 % (10 / 6 s cd): dash in + strike
--     (<= 12 m) or teleport behind + counter (<= 60 m). (Only this strike, when it lands, cancels the player's charge - job 1438b; other hits keep the 18.10 rule.)
--  #5 GUARD BREAK (ZOR / EFSANE): 4 / 3 blocked rival hits in 3 s -> the next swing in reach breaks the guard (the hit lands = normal
--     parity hit), launcher up, then the slam; 70 / 90 %, 12 / 8 s cd; landing health guard (no damage on top).
--  #6 FEINTS (ZOR / EFSANE, rare): fake beam charge (own beam clip, 0.55-0.85 s) -> dash in; delayed strike when the player starts
--     to block in reach (0.4-0.6 s hesitation, parry bait).
--  #7 SIGNATURE TIMING: own beam (skill set: Kamehameha / Final Flash / Galick / Big Bang / Final Kamehameha / Gigantic Cannon / SBC ..,
--     forced, 0.35-0.6 s charge, held) or its DBSZ rush at an OPENING: player knock-down (montage class 'down' / PlayerRagdoll?),
--     Stunned, hit stun (montage class 'hit' = HIT_* reactions), a whiff (1 s) or a guard break; one roll per opening, chance 25 .. 75 %,
--     cooldown 26 .. 11 s; a ready signature is saved 6 .. 12 s (no random beam / rush meanwhile). Never inside the pursuit
--     no-finisher time / health guard (1425c caps). Too close for a beam -> teleport away, then beam.
--  A DUO: 2+ rivals - when one launches the player (pursuit), another (<= 35 m, free) teleports to the opposite side and lands the 2nd
--     air hit; same pursuit budget / health guard for the whole sequence; 30 .. 75 %, 24 .. 10 s cd.
--  B G READ (ZOR / EFSANE): after a G escape (not PERFECT) the attacker turns and counters 0.24-0.34 s later; 25 / 40 %, 14 / 10 s cd.
--  C SLAM (Mods/GokuMod/companion_rivalslam.txt, default on = RAKIP YERE CAKMA: ACIK): pursuit end / guard break -> the player is
--     thrown into the ground below (airborne) or a wall within 9 m, crater + impact FX via GokuKameMenu goku_cs_punch (rival_slam.txt).
--  D STARE-DOWN: 5 s at the start of the fight (faces the player, power-up pose, one line, taunt, no attack); ends at once when the
--     player attacks (melee in 15 m, beam, ki blast, hit). Log: COMPANION_AI3 lines + 30 s summary.
-- Claude 2026-11-12 job 1425b RIVAL_FOLLOW (user 10:24 'beni gucume gore takip etsin ... ben SSJ Blue'ya atlarsam o da SSJ2 yerine
--  benim seviyeme gelmeye calissin (butun karakterlerde)') replaces the #9 ladder of job 1422b (RAKIP DONUSUMU, same file / row):
--  target = the rival's own family form whose power (the Forms multiplier power() uses; difficulty ignored) is the closest (log) to
--  the player's CURRENT form power (main.lua current form via hooks.currentForm, else the live TransformMultipler), re-evaluated every
--  0.25 s; a form clearly closer than the current one is needed (FOLLOW_MARGIN x1.25, Vegeta SSJ x75 = Goku SSJ x50 tier). At the
--  25 % health crossing it transforms straight to the target with FULL health (no transformation when it is already there); when the
--  player powers up mid-fight it catches up 2-4 s later (laugh line, waits for its own attack / hit stun / rush / beam / pursuit /
--  guard) WITHOUT a refill; it never goes down when the player does; >= 8 s between two transformations; companion power cap 3e38
--  (form above it -> the highest family form below it). No difficulty step cap any more. A rival that transformed eats no senzu.
--  Friends / sparring / a chosen fight form: unchanged (no follow).
-- job 1425b PURSUIT_PARITY (user 10:30 takip kombosu neredeyse tek atiyor; log 12.11 10:27:23-24: 3 combo hits + 5 'air' hits of
--  3.5-3.9e13 each in 1 s = 2.9e14 of max 3.85e14, two pairs in the same ms = the forced swing's native hit + the pursuit's own hit,
--  then a finisher rush): the native hit of a forced pursuit swing is consumed (no double), each air hit <= one normal parity hit and
--  the whole pursuit <= min(2 normal hits, 6 % of the player's max health) spread over its air hits; a health guard gives back any
--  other loss below that budget while it runs and 2 s after (slam / landing / native flight hit); no finisher 4 s after a pursuit.
--  COMPANION_PURSUIT lines log every air hit. (goku_companion_rush: rush blows on the player = normal parity hits, rush <= min(3 hits, 10 %).)
-- Claude 2026-11-12 job 1422b COMPANION_AI2 (Numpad 3 rival AI phase 2, user decisions 11.11; all of it only with RAKIP AI: AKILLI):
--  #2 VANISH: against the player's heavy hits (kick / smash / uppercut montages) and beams the rival sometimes teleports behind the
--     player + counter; chance and a shared vanish cooldown by ZORLUK (KOLAY 8 % / 8 s .. EFSANE 36 % / 3.5 s, + learning bonus).
--  #3 PURSUIT: a rival combo of 2+ landed hits may end in a launch (LaunchCharacter on the player); the rival (also after a native
--     knock-down right after its hit) teleports after the flying player and lands 1-3 air hits (same Lua hit as 1414b, guard / parry /
--     immunity respected), the last one smashes the player away; cooldown 14 .. 6 s.
--  #4 G ESCAPE (Mods/GokuMod/companion_gteleport.txt = on | off, default on): G (0x47; free in our 3 mods outside photo mode, where G
--     = grid and the camera guard blocks it) teleports the player behind the attacker while it combos / chases / beams the player;
--     pressed right as a rival starts a hit = PERFECT (rival dazed 1 s). Cost: 5 s cooldown, no ki. Rivals within 6 m hold 0.4 s.
--  #5 LEARNING: every rival counts the player's beam kinds, melee montages, heavy hits, ki blasts and tier-punch launches (half-life
--     40 s); repeated ones raise its guard / dodge chance up to +15 % (KOLAY) .. +38 % (EFSANE).
--  #7 TEAM: with 2+ rivals the melee token goes to max 1 (KOLAY / NORMAL) or 2 (ZOR / EFSANE) of them for 6-9 s, the others keep range
--     (9-15 m, beams one at a time, no rush / dash-in) and take over in turn. Friends focus the player's current target (lock-on, else
--     the rival the player hit last, else the threat in front) and chain into the player's combos (step in behind the target when the
--     player's string ends, follow a tier-punch launch).
--  #8 VOICE: the rival's own DBSZ set (goku_companion_voice, one line at a time, 10 s gap) on guard, big hit landed, vanish, pursuit,
--     low health; at most one AI line per rival every 8 s. The transform line comes from the transform pipeline.
--  #9 RIVAL TRANSFORM (Mods/GokuMod/companion_rivalform.txt = on | off, default on = ACIK): the rival climbs its family forms - each time
--     its health drops to 25 % it transforms (goku_companions api.transform: intro clip + line, power rebuilt with the 1410b difficulty
--     factor, 1408b passives / DR follow the form) with FULL health; invincible during the 1.8 s intro. Top = the family form whose power
--     is the closest (log) to the player's strongest unlocked form; 2 / 3 / 4 / 5 rungs by ZORLUK spread over that range; a rival spawned
--     at / above the cap never transforms (never down). While rungs exist the old 60 % auto form and the 25 % senzu are off (normal
--     finish at the top). A chosen fight form (DOVUSTE DONUS) or the sparring partner: no ladder. Zenkai is never touched.
-- Claude 2026-11-11 job 1414b COMPANION_AI (user 23:03 'num+3'te spawnladigimiz herolarda hasar az gibi geldi ... onlar vurunca
--  neredeyse hic hasar atmiyorlar (duz vuruslar) ve onlarin isin hasarlarini %90 azalt. Ha bir de onlarin AI'sini elinden gelirse
--  mukemmel olacak sekilde yap, sacma sapan buglar olmasin, mantikli saldirilar, bir isin atilinca bloklama vs. Canli bir VS'de
--  oldugumu hissetmek istiyorum'). Driven from goku_companions api.enemyTick (enemies and the sparring partner), one call per tick.
-- 1) MELEE_HIT (always on, both AI modes): ROOT CAUSE of the weak plain hits - the native Dajir melee hit (Dajir_Character ubergraph
--    170626 / 171920 / 172900) sends HealthMinus(FTrunc(Damage)) / HealthMinusFlying(FTrunc(Damage)) to the player: FTrunc is int32,
--    so every hit of a companion (Damage 3.85e11 at EFSANE) landed as 2^31 = 2.147e9 (log 10.11 20:33-20:34: BROLY_PASSIVE samples
--    2.14748e9 / 6.44245e9 / 8.58993e9 / 1.07374e10 = 1/3/4/5 x 2^31). Now the native hit is consumed by the BP's own interrupt gate
--    (AttackInterrupted? = true: the hit event checks it right after its range / block-free test, resets it and skips the hit; only the
--    player branches read it), the reset is seen here (a reset by a new Attack() start is told apart by the montage change / restart)
--    and the hit lands from Lua with the full amount: parry (ParrySucessful?: native HealthMinus(0) -> AIPArried + parry anim),
--    Invincible / Vanishing? (nothing), guard (Blocking / flight Blockin: BlockSuccessful(0) + push, no damage; ki <= 0.1 = guard
--    break like native), else HP pre-set + native HealthMinus(1) / HealthMinusFlying(1) (hurt sounds, camera shake, flight hit anim,
--    death, Broly / player passives see the loss), walking hit reaction HIT_05 / HIT_01, the Dajir PushBackPlayer(-400) +
--    SpawnImpactVFXPlayer. Amount = native Damage (h.stats.damage x passives, ZORLUK x0.5..x4) x PARITY k: k = median of the player's
--    own plain hits on companions per form unit (raw native drop / TransformMultipler) / the companion's x1 damage unit
--    (rawDmg x Zenkai x treasure x quest x extras) -> equal power, equal plain hit, both ways. Prime / ChargedDef? halving as native.
--    Self-test: 30 attacks in close reach without one hit event -> M.trickOff (native hits again, 2^31 cap), logged.
-- 2) RIVAL AI 'AKILLI' (Mods/GokuMod/companion_ai.txt = smart | classic; default smart, AYARLAR > OYNANIS > YOLDAS 'RAKIP AI'):
--    reaction time / chances by ZORLUK (KOLAY .. EFSANE): guard (Invincible + Block_AI) or instant transmission behind the player +
--    counter against the player's beam (GokuKameMenu player_beam.txt bridge, aimed at it = lock-on or 25 deg of the camera / body),
--    SBC only dodged (it pierces guards), side step against ki blasts, melee guard + counter, combo breaker (4 hits in 1.5 s ->
--    vanish + counter), interrupt a charge from close, strings of 2-6 attacks with pauses, zoning from range (beams only from >= 6 m,
--    never through an ally, not while the player is down), ki meter (beam 30, rush 30, vanish 10; charge PlayerAI_PowerUp when low,
--    retreat first when the player is close), finisher (player < 25 %: beam / rush, 20 s), flight follow (Flying mode at the player's
--    height while it flies, back to Falling on landing), gravity / flying leftovers repaired, stuck -> dash, anti-spin facing.
--    'ESKI' = the AI before this job (aggression x5); the melee damage fix and the beam -90 % stay in both modes.
local M={VERSION=1441,FILE='Mods/GokuMod/companion_ai.txt',BEAM_FILE='Mods/GokuKameMenu/player_beam.txt',CACHE=1,
 INT_SAFE=2147483000,KI_BEAM=30,KI_RUSH=30,KI_VANISH=10,LOG_MAX=60,SELFTEST=30,CAL_N=15,K_MIN=.25,K_MAX=8}
M.ANIM={block='/Game/AdvancedLocomotionV3/Animations/Fighting/InPlace/Block_AI.Block_AI',
 power='/Game/AdvancedLocomotionV3/Characters/Mannequin/TIM_ANIMS/PlayerAI_PowerUp.PlayerAI_PowerUp',
 tele='/Game/AdvancedLocomotionV3/Animations/Protector/InPlace/Teleport.Teleport',
 hit1='/Game/AdvancedLocomotionV3/Animations/Fighting/InPlace/HIT_05.HIT_05',hit2='/Game/AdvancedLocomotionV3/Animations/Fighting/Root/HIT_01.HIT_01'}
-- per ZORLUK: react = seconds before a reaction (min, max); beamDodge / beamGuard / meleeGuard / counter / breaker / interrupt /
-- escape = chances; string = attacks per string; pause = seconds between strings; dil = melee time dilation; guardMax = longest
-- beam guard; guardCD = seconds between guards; zone = chance to keep range; dashD / dashEvery / gap = dash-in distance (cm) /
-- interval / idle before the next attack of a string; kiRegen / chargeRate = ki per second.
M.P={
 KOLAY ={react={.45,.80},beamDodge=.10,beamGuard=.30,meleeGuard=.08,counter=.20,breaker=.05,interrupt=0,  escape=.20,string={2,3},pause={.9,1.6},dil=1.0, guardMax=1.5,guardCD=4.0,zone=.15,dashD=1500,dashEvery=2.5,gap=.45,kiRegen=4,chargeRate=30},
 NORMAL={react={.30,.55},beamDodge=.20,beamGuard=.45,meleeGuard=.18,counter=.35,breaker=.15,interrupt=.15,escape=.40,string={2,4},pause={.6,1.2},dil=1.15,guardMax=2.5,guardCD=3.0,zone=.25,dashD=1100,dashEvery=1.6,gap=.32,kiRegen=5,chargeRate=35},
 ZOR   ={react={.18,.38},beamDodge=.30,beamGuard=.55,meleeGuard=.28,counter=.50,breaker=.25,interrupt=.30,escape=.60,string={3,5},pause={.45,.9},dil=1.3, guardMax=3.5,guardCD=2.2,zone=.30,dashD=900, dashEvery=1.1,gap=.22,kiRegen=6,chargeRate=40},
 EFSANE={react={.10,.22},beamDodge=.33,beamGuard=.60,meleeGuard=.38,counter=.65,breaker=.35,interrupt=.45,escape=.80,string={3,6},pause={.3,.7},dil=1.5, guardMax=5.0,guardCD=1.6,zone=.30,dashD=700, dashEvery=.8, gap=.15,kiRegen=7,chargeRate=45},
}
-- job 1422b per ZORLUK: heavyVanish / vanishCD = vanish chance vs heavy hits / shared vanish cooldown (s); launch = launch chance at a
-- combo of 2+ landed hits; pHits / pursuitCD = air hits / cooldown of a pursuit; learn = max learning bonus; slots = rivals in melee at
-- once; steps = most transformations of the rival ladder
M.P2={
 KOLAY ={heavyVanish=.08,vanishCD=8.0,launch=.10,pHits={1,2},pursuitCD=14,learn=.15,slots=1,steps=2},
 NORMAL={heavyVanish=.16,vanishCD=6.0,launch=.18,pHits={2,2},pursuitCD=11,learn=.22,slots=1,steps=3},
 ZOR   ={heavyVanish=.26,vanishCD=4.5,launch=.26,pHits={2,3},pursuitCD=8, learn=.30,slots=2,steps=4},
 EFSANE={heavyVanish=.36,vanishCD=3.5,launch=.35,pHits={2,3},pursuitCD=6, learn=.38,slots=2,steps=5},
}
for k,v in pairs(M.P2)do if M.P[k]then for kk,vv in pairs(v)do M.P[k][kk]=vv end end end
M.FORM_FILE='Mods/GokuMod/companion_rivalform.txt';M.G_FILE='Mods/GokuMod/companion_gteleport.txt';M.TOAST='Mods/GokuKameMenu/toast.txt'
M.G_KEY=0x47;M.G_CD=5;M.G_INV=.4;M.G_COMBO=1.2;M.G_PERFECT=.45;M.LEARN_HALF=40;M.LADDER_AT=.25;M.SAY_GAP=8;M.TEAM_GAP=.5
M.FOLLOW_CD=5;M.FOLLOW_REACT={1,2};M.FOLLOW_EVAL=.25;M.FOLLOW_MARGIN=math.log(1.2);M.POWER_CAP=3e38 -- job 1425b rival follow -- job 1441: 5 s cd, 1-2 s reaction, x1.2 hysteresis
M.REFILL_FILE='Mods/GokuMod/companion_rivalrefill.txt' -- job 1441 RAKIP DONUSUM CANI (on | off, no file = TAM)
M.P_BUDGET_HITS=2;M.P_BUDGET_MAX=.06;M.P_GUARD=2;M.P_GUARD_MAX=6;M.P_NO_FIN=4 -- job 1425b pursuit damage budget / health guard
M.rnd=math.random
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end;return nil end
local function set(o,k,v)pcall(function()o:SetPropertyValue(k,v)end)end
local function fname(o)local ok,n=pcall(function()return o:GetFullName()end);if ok then return n end;return nil end
local function v3(o)if not o then return nil end;local ok,x,y,z=pcall(function()return tonumber(o.X),tonumber(o.Y),tonumber(o.Z)end)
 if ok and finite(x)and finite(y)and finite(z)then return{X=x,Y=y,Z=z}end;return nil end
local function loc(a)local ok,p=pcall(function()return a:K2_GetActorLocation()end);if ok then return v3(p)end;return nil end
local function rr(t)return t[1]+(t[2]-t[1])*M.rnd()end
local function ri(t)return math.floor(t[1]+(t[2]-t[1]+1)*M.rnd())end
local function title(e)return tostring(e and e.hero and e.hero.skin and e.hero.skin.title or e and e.hero and e.hero.id or'?')end
local logF=function()end;local logN=0
local function log(s)if logN<M.LOG_MAX then logN=logN+1;pcall(logF,s);if logN==M.LOG_MAX then pcall(logF,'COMPANION_AI: further lines not logged this session (30 s summaries go on)')end end end
-- ---------------------------------------------------------------------------------------------------------------- pure helpers (tested)
function M.parseMode(s)s=tostring(s or''):lower();if s:find('classic',1,true)or s:find('eski',1,true)or s:find('old',1,true)then return'classic'end;return'smart'end
function M.prof(name)return M.P[name or'']or M.P.NORMAL end
-- montage name -> 'beam' | 'rush' | 'hit' | 'down' | 'charge' | 'block' | 'attack' | nil
function M.classify(n)
 n=tostring(n or''):lower();if n==''then return nil end
 if n:find('_bst_',1,true)or n:find('kame',1,true)or n:find('beam',1,true)or n:find('_udm_',1,true)or n:find('2cg1',1,true)or n:find('3ht1',1,true)or n:find('4lp1',1,true)then return'beam'end
 if n:find('_spm',1,true)or n:find('_ult',1,true)or n:find('_dem_',1,true)or n:find('rush',1,true)then return'rush'end
 if n:find('getup',1,true)or n:find('get_up',1,true)or n:find('knock',1,true)or n:find('ragdoll',1,true)or n:find('down',1,true)then return'down'end
 if n:find('hit',1,true)or n:find('stun',1,true)or n:find('react',1,true)then return'hit'end
 if n:find('powerup',1,true)or n:find('charge',1,true)then return'charge'end
 if n:find('block',1,true)or n:find('guard',1,true)then return'block'end
 return'attack'
end
-- the reset of AttackInterrupted? came from a new Attack() (montage changed / restarted) or from a hit event
function M.flipKind(name,pos,lastName,lastPos)
 if name==nil or name~=lastName then return'start'end
 if finite(pos)and finite(lastPos)and pos+.02<lastPos then return'start'end
 return'hit'
end
function M.median(t)local c={};for _,v in ipairs(t)do c[#c+1]=v end;table.sort(c);local n=#c;if n==0 then return nil end
 if n%2==1 then return c[(n+1)//2]end;return(c[n//2]+c[n//2+1])/2 end
M.cal={}
function M.calAdd(r)if not(finite(r)and r>0)then return false end;local t=M.cal;t[#t+1]=r;while #t>M.CAL_N do table.remove(t,1)end;return true end
function M.calK()if #M.cal<3 then return 1 end;local k=M.median(M.cal)or 1;return math.max(M.K_MIN,math.min(M.K_MAX,k))end
-- player's plain hit d (native drop), its form multiplier fp, the companion's x1 damage unit -> sample (nil when not usable)
function M.calSample(d,fp,unit)
 d,fp,unit=tonumber(d),tonumber(fp),tonumber(unit);if not(finite(d)and d>0 and finite(unit)and unit>0)then return nil end
 if not(finite(fp)and fp>=1)then fp=1 end;local r=d/fp/unit;if r<.05 or r>50 then return nil end;return r
end
-- native melee divider of the player's HealthMinus (Clamp(HitAmount / 2 or 4) for these primes / Charged Defence)
M.PRIME2={InfusorThunderRed=true,InfusorRedSoul=true,InfusorRedSharp=true,InfusorMeleeRed=true,InfusorRedMuzaya=true,InfusorRedFury=true,Oblivionsteel=true,Infernaskin=true}
M.PRIME4={Assimilate=true,InfusorAssimilateOver=true}
function M.primeDiv(prime,chargedDef)prime=tostring(prime or'');if M.PRIME4[prime]then return 4 end;if M.PRIME2[prime]or chargedDef==true then return 2 end;return 1 end
function M.meleeAmount(native,k,div,rnd)
 native=tonumber(native);if not(finite(native)and native>0)then return 0 end
 k=tonumber(k)or 1;if not(finite(k)and k>0)then k=1 end;div=tonumber(div)or 1;if not(finite(div)and div>=1)then div=1 end
 local v=(rnd or M.rnd)();local x=native*k*(.9+.2*(finite(v)and v or .5))/div
 return math.min(1e300,math.max(0,x)) -- job 1491 VIRTUAL_STATS: a virtual hit on the player's double health (was capped at 3e38 = the companion game cap)
end
-- distance of p from the segment a -> b and the position t (0..1) along it
function M.segDist(a,b,p)
 local dx,dy,dz=b.X-a.X,b.Y-a.Y,b.Z-a.Z;local l2=dx*dx+dy*dy+dz*dz;if l2<1 then return math.huge,0 end
 local t=((p.X-a.X)*dx+(p.Y-a.Y)*dy+(p.Z-a.Z)*dz)/l2;local c=math.max(0,math.min(1,t))
 local qx,qy,qz=a.X+dx*c-p.X,a.Y+dy*c-p.Y,a.Z+dz*c-p.Z;return math.sqrt(qx*qx+qy*qy+qz*qz),t
end
-- cos of the angle between a direction and from -> to
function M.cosTo(dir,from,to)
 local x,y,z=to.X-from.X,to.Y-from.Y,to.Z-from.Z;local l=math.sqrt(x*x+y*y+z*z);local m=math.sqrt(dir.X*dir.X+dir.Y*dir.Y+dir.Z*dir.Z)
 if l<1 or m<1e-6 then return 1 end;return(dir.X*x+dir.Y*y+dir.Z*z)/(l*m)
end
function M.rotDir(r)if not r then return nil end;local p,y=math.rad(tonumber(r.Pitch)or 0),math.rad(tonumber(r.Yaw)or 0);return{X=math.cos(p)*math.cos(y),Y=math.cos(p)*math.sin(y),Z=math.sin(p)}end
-- spot behind the player (fwd = its facing), side jitter s (cm)
function M.behind(P,fwd,d,s)local l=math.sqrt(fwd.X*fwd.X+fwd.Y*fwd.Y);if l<1e-6 then fwd={X=1,Y=0};l=1 end
 local fx,fy=fwd.X/l,fwd.Y/l;return{X=P.X-fx*d-fy*(s or 0),Y=P.Y-fy*d+fx*(s or 0),Z=P.Z}end
-- bridge line '<phase> <os.clock> <mode>' -> {phase,t,mode} | nil (only charge / fire, not older than 40 s)
function M.parseBeam(line,now)
 if type(line)~='string'then return nil end;local ph,t,mode=line:match('^%s*(%a+)%s+([%d%.%-eE]+)%s*(%S*)')
 t=tonumber(t);if not ph or not t then return nil end;if ph~='charge'and ph~='fire'then return nil end
 if finite(now)and(now-t>40 or now<t-5)then return nil end;return{phase=ph,t=t,mode=mode~=''and mode or nil}
end
-- job 1422b pure helpers (tested)
function M.parseOn(s)s=tostring(s or''):lower();return not(s:find('off',1,true)or s:find('kapali',1,true))end
function M.decay(c,dt,half)c=tonumber(c)or 0;dt=tonumber(dt)or 0;if dt<=0 then return c end;return c*2^(-dt/(half or M.LEARN_HALF))end
-- learning table t = {key = {c = count, at = time}}
function M.learnAdd(t,key,vt)if type(t)~='table'or not key then return 0 end;local x=t[key]
 if not x then x={c=0,at=vt};t[key]=x end;x.c=M.decay(x.c,vt-x.at)+1;x.at=vt;return x.c end
function M.learnCount(t,key,vt)local x=type(t)=='table'and key and t[key];if not x then return 0 end;return M.decay(x.c,vt-x.at)end
-- the first use teaches nothing; each repeat +1/4 of the max bonus (decayed count)
function M.learnBonus(t,key,vt,max)local c=M.learnCount(t,key,vt);return math.max(0,math.min(max or 0,(max or 0)*(c-1)/4))end
function M.learnTop(t,vt)local bk,bc=nil,0;for k in pairs(type(t)=='table'and t or{})do local c=M.learnCount(t,k,vt);if c>bc then bk,bc=k,c end end;return bk,bc end
-- rival ladder: forms = {{id, mult}}, cur = current form power, pmax = the player's strongest unlocked form power, steps = most rungs
-- -> ids in climbing order (empty = no transformation), cap id
function M.ladderPlan(forms,cur,pmax,steps)
 cur=tonumber(cur)or 1;pmax=tonumber(pmax)or 1;steps=math.max(0,math.floor(tonumber(steps)or 0))
 if not(finite(cur)and cur>0)then cur=1 end;if not(finite(pmax)and pmax>0)then pmax=1 end
 local up,seen={},{}
 for _,f in ipairs(forms or{})do local m=tonumber(f.mult)
  if f.id and finite(m)and m>cur*1.000001 and not seen[m]then seen[m]=true;up[#up+1]={id=f.id,mult=m}end end
 table.sort(up,function(a,b)return a.mult<b.mult end)
 local lp=math.log(pmax);local bestI,bestD=0,math.abs(math.log(cur)-lp)
 for i,f in ipairs(up)do local d=math.abs(math.log(f.mult)-lp);if d<bestD-1e-9 then bestI,bestD=i,d end end
 if bestI==0 or steps==0 then return{},nil end
 local out={}
 if bestI<=steps then for i=1,bestI do out[#out+1]=up[i].id end
 else local last=0;for k=1,steps do local i=math.floor(k*bestI/steps+.5);if i<=last then i=last+1 end;last=i;out[#out+1]=up[i].id end end
 return out,up[bestI].id
end
-- job 1425b RIVAL FOLLOW: forms = {{id, mult}} of the rival family, cur = its form power, p = the player's CURRENT form power, capM =
-- highest form power the companion stats can hold (3e38 / unit) -> id, mult of the form to go to (nil = stay), best id (log). The best
-- form is the closest (log) to p (aimed at capM when p is beyond it); never down, and only when it is clearly closer than the current
-- form (FOLLOW_MARGIN: Vegeta SSJ x75 vs Goku SSJ x50 / SSJ2 x100 = same tier, no change); near ties go to the form not above the player
function M.followTarget(forms,cur,p,capM)
 cur=tonumber(cur)or 1;p=tonumber(p)or 1;capM=tonumber(capM)or math.huge
 if not(finite(cur)and cur>0)then cur=1 end;if not(finite(p)and p>0)then p=1 end;if not(capM==capM and capM>0)then capM=math.huge end
 local lp=math.log(math.min(p,capM))
 local bi,bm,bd=nil,nil,nil
 for _,f in ipairs(forms or{})do local m=tonumber(f.mult)
  if f.id and finite(m)and m>0 and m<=capM then local d=math.abs(math.log(m)-lp)
   if not bd or d<bd-1e-9 or(math.abs(d-bd)<=1e-9 and m<bm)then bi,bm,bd=f.id,m,d end end end
 if not bi then return nil,nil,nil end
 -- near tie (within FOLLOW_MARGIN of the best): prefer the strongest form not above the player (Vegeta Blue x7.5e7 vs Goku -> SSB x5e7,
 -- not SSB2 x1e8; Vegeta SSJ x75 -> Goku SSJ x50)
 local pc=math.min(p,capM);local ti,tm=nil,nil
 for _,f in ipairs(forms or{})do local m=tonumber(f.mult)
  if f.id and finite(m)and m>0 and m<=capM and m<=pc*1.000001 and math.abs(math.log(m)-lp)<=bd+M.FOLLOW_MARGIN+1e-9 and(not tm or m>tm)then ti,tm=f.id,m end end
 if ti then bi,bm,bd=ti,tm,math.abs(math.log(tm)-lp)end
 local dc=math.abs(math.log(cur)-lp)
 if bm<=cur*1.000001 or dc-bd<=M.FOLLOW_MARGIN then return nil,nil,bi end
 return bi,bm,bi
end
-- the highest form multiplier a companion's stats hold below the 3e38 power cap (health and damage unit, difficulty ignored)
function M.multCap(st)
 if type(st)~='table'then return math.huge end
 local G=type(st.G)=='table'and tonumber(st.G.factor)or 1;if not(finite(G)and G>0)then G=1 end
 local u=math.max(tonumber(st.raw)or 0,tonumber(st.rawDmg)or 0)*G*((tonumber(st.pct)or 100)/100)
 if not(finite(u)and u>0)then return math.huge end;return M.POWER_CAP/u
end
-- the player's current form power: goku_companions api.playerCurMult (main.lua current form x the same Forms multiplier table), else
-- the live TransformMultipler of the player
function M.playerPower(api,owner)
 if api and api.playerCurMult then local ok,m,n=pcall(api.playerCurMult);m=ok and tonumber(m)or nil;if m and finite(m)and m>0 then return m,n end end
 local m;pcall(function()m=tonumber(owner:GetPropertyValue('TransformMultipler'))end);if m and finite(m)and m>0 then return m,'TransformMultipler'end
 return 1,'?'
end
-- Claude 2026-11-14 job 1491 VIRTUAL_STATS: k health, k damage of a companion (virtual / game value, 1 below the 3e38 cap)
function M.vkOf(e)local st=e and e.hero and e.hero.stats;local k=tonumber(st and st.vk)or 1;local kd=tonumber(st and st.vdk)or 1
 if not(finite(k)and k>=1)then k=1 end;if not(finite(kd)and kd>=1)then kd=1 end;return k,kd end
-- one normal rival melee hit on the player (the parity amount without the +-10 %): native Damage x parity k / prime divider
function M.normalHit(e,a,owner)
 local native;pcall(function()native=tonumber(a:GetPropertyValue('Damage'))end)
 if not(finite(native)and native>0)then native=tonumber(e and e.hero and e.hero.stats and e.hero.stats.damage)or 0 end
 do local _,kd=M.vkOf(e);native=native*kd end -- job 1491 VIRTUAL_STATS: the companion's virtual damage
 local ps='';pcall(function()local pr=owner:GetPropertyValue('CurrentPrime');ps=type(pr)=='string'and pr or pr:ToString()end)
 local cd;pcall(function()cd=owner:GetPropertyValue('ChargedDef?')end)
 return math.max(0,native*M.calK()/M.primeDiv(ps,cd))
end
-- pursuit / rush damage budget on the player: min(hits x one normal hit, share x player max health)
function M.budget(hit,pmx,hits,share)
 hit=tonumber(hit)or 0;if not(finite(hit)and hit>0)then hit=0 end
 local b=hit*hits;pmx=tonumber(pmx);if finite(pmx)and pmx>0 then b=math.min(b,pmx*share)end;return b
end
-- job 1425b pursuit logging (own budget, not the 60-line AI log cap)
local function plog(s)if(M.pLogN or 0)<120 then M.pLogN=(M.pLogN or 0)+1;pcall(logF,s)end end
M.plog=plog
-- job 1425b pursuit health guard: while a pursuit runs and M.P_GUARD s after it, the player's health never drops below the floor
-- (health at the pursuit start - its budget): native flight-hit / slam / landing damage on top of the capped air hits is given back
-- Claude 2026-11-12 job 1434b PURSUIT_GUARD_OWN (user 13:48, fix of the job 1425b/c side effect): the pursuit health floor (pursuit +
--  2 s after, <= 6 s) gave back EVERY loss below the floor, so other enemies' hits were blocked too. Now each health loss seen by the
--  guard is split by attacker: hits our own code deals (other Numpad 3 rivals' melee in applyHit, companion beams / rush / duo through
--  goku_companion_skills hitPlayer -> _G.GokuPursuitForeign) are booked per attacker; the pursuer's own stay protected, any other
--  attacker's apply normally (the floor moves down by that amount). A native loss with no booking counts as the pursuer's only while
--  the pursuer is in contact (in its pursuit or within P_NEAR) and no other hostile is near (another rival within P_NEAR or a native
--  fighter after the player within P_OTHER_NEAR, scan every P_SCAN s only while a guard runs); otherwise it applies normally.
M.P_NEAR=900;M.P_OTHER_NEAR=3000;M.P_SCAN=1
function M.pForeign(attacker,amount)
 local g=M.pGuard;amount=tonumber(amount);if not g or not finite(amount)or amount<=0 then return end
 local n=attacker and fname(attacker)
 if n and g.names and g.names[n]then g.own=(g.own or 0)+amount;return end -- the pursuer's own hit: stays under the floor
 g.pend=(g.pend or 0)+amount
end
_G.GokuPursuitForeign=function(attacker,amount)local ok=pcall(M.pForeign,attacker,amount);return ok end
-- pure: one health loss -> foreign (applies normally), pursuer (protected); own / pend = booked pursuer / other damage
function M.splitLoss(loss,pend,own,pursuerNear,otherNear)
 loss=tonumber(loss)or 0;if not(loss>0)then return 0,0 end
 local o=math.min(loss,math.max(0,tonumber(own)or 0));local rem=loss-o
 local f=math.min(rem,math.max(0,tonumber(pend)or 0));local r=rem-f
 if r>0 and(otherNear or not pursuerNear)then f=f+r;r=0 end
 return f,o+r
end
function M.nativeHostiles(api,pawn,owner)
 local out,ours={},{}
 for _,o in ipairs(api and api.list and api.list()or{})do local n=valid(o.actor)and fname(o.actor);if n then ours[n]=true end end
 local me={};for _,x in ipairs({pawn,owner})do local n=valid(x)and fname(x);if n then me[n]=true end end
 local ok,list=pcall(FindAllOf,'Dajir_Character_C')
 if not ok or type(list)~='table'then return out end
 for _,t in ipairs(list)do
  if valid(t)then local n=fname(t)
   if n and not ours[n]and prop(t,'RealmAlly')~=true then
    local hp=tonumber(prop(t,'Health'));local s1,s2=prop(t,'SeenActorAI'),prop(t,'AttackerReferenceAI')
    local after=(valid(s1)and me[fname(s1)or''])or(valid(s2)and me[fname(s2)or''])
    if after and not(hp and hp<=0)then out[#out+1]=t end
   end
  end
 end
 return out
end
function M.pNear(g,api,pawn,owner,vt)
 local P=loc(pawn);if not P then return true,false end
 local function d2(A)return(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2 end
 local pn,on=false,false
 for _,o in ipairs(api and api.list and api.list()or{})do
  local A=valid(o.actor)and loc(o.actor)
  if g.ents and g.ents[o]then if(o.ai and o.ai.pursuit)or(A and d2(A)<=M.P_NEAR^2)then pn=true end
  elseif A and(not o.friend or o.spar)and d2(A)<=M.P_NEAR^2 then on=true end
 end
 if not on then
  if not g.scanAt or vt>=g.scanAt or vt<g.scanAt-5 then g.scanAt=vt+M.P_SCAN;local ok,l=pcall(M.nativeHostiles,api,pawn,owner);g.natives=ok and l or{}end
  for _,t in ipairs(g.natives or{})do if valid(t)then local A=loc(t);if A and d2(A)<=M.P_OTHER_NEAR^2 then on=true;break end end end
 end
 return pn,on
end
function M.pGuardTick(vt,owner,api,pawn)
 local g=M.pGuard;if not g then return end
 if vt<g.t0 or vt>=g.hardT or(g.untilT and vt>=g.untilT)then M.pGuard=nil
  if g.n>0 or(g.fn or 0)>0 then plog(string.format('COMPANION_PURSUIT guard off: gave back %.4g pursuer damage in %d ticks, let %.4g other damage through in %d hits (%s)',g.saved,g.n,g.fsum or 0,g.fn or 0,tostring(g.who)))end;return end
 local hp;pcall(function()hp=tonumber(owner:GetPropertyValue('HealthPlayer'))end)
 if not(finite(hp)and hp>0)then g.pend=0;g.own=0;return end
 local last=tonumber(g.last)or hp
 if hp<last then
  local pn,on=true,false;if(g.pend or 0)+(g.own or 0)<last-hp then local ok,a,b=pcall(M.pNear,g,api,pawn,owner,vt);if ok then pn,on=a,b end end
  local f,r=M.splitLoss(last-hp,g.pend,g.own,pn,on)
  if f>0 then g.floor=g.floor-f;g.fsum=(g.fsum or 0)+f;g.fn=(g.fn or 0)+1
   if g.fn<=6 then plog(string.format('COMPANION_PURSUIT guard: %.4g damage from another attacker (booked %.4g, rival near %s, other near %s) applies, floor -> %.4g',f,math.min(f,g.pend or 0),tostring(pn),tostring(on),g.floor))end end
 end
 g.pend=0;g.own=0
 if hp<g.floor then
  pcall(function()owner:SetPropertyValue('HealthPlayer',g.floor)end);pcall(function()owner:WidgetHealth()end)
  g.saved=g.saved+(g.floor-hp);g.n=g.n+1
  if g.n<=6 then plog(string.format('COMPANION_PURSUIT guard: player hp %.4g below the pursuit floor %.4g -> restored (+%.4g)',hp,g.floor,g.floor-hp))end
  hp=g.floor
 end
 g.last=hp
end
-- team roles: items = rival states {role, tokenUntil, waitSince, gap}; slots = melee places -> role 'melee' / 'ranged' / 'solo'
function M.assignRoles(items,vt,slots,rnd)
 rnd=rnd or M.rnd;slots=math.max(1,tonumber(slots)or 1)
 if #items<=1 then for _,it in ipairs(items)do it.role='solo';it.tokenUntil=nil;it.waitSince=nil end;return 0 end
 local hold,wait,swaps={},{},0
 for _,it in ipairs(items)do
  if it.role=='melee'and vt<(it.tokenUntil or -1e9)and(it.gap or 0)<1500 then hold[#hold+1]=it
  else if it.role=='melee'then it.waitSince=vt;swaps=swaps+1 end;wait[#wait+1]=it end
 end
 while #hold>slots do local it=table.remove(hold);it.role='ranged';it.waitSince=vt;wait[#wait+1]=it end
 table.sort(wait,function(a,b)local x,y=a.waitSince or vt,b.waitSince or vt;if x~=y then return x<y end;return(a.gap or 0)<(b.gap or 0)end)
 while #hold<slots and #wait>0 do local it=table.remove(wait,1);it.role='melee';it.tokenUntil=vt+6+3*rnd();it.waitSince=nil;hold[#hold+1]=it end
 for _,it in ipairs(wait)do it.role='ranged';it.waitSince=it.waitSince or vt end
 return swaps
end
-- ---------------------------------------------------------------------------------------------------------------- shared state
local modeAt,modeV=-1e9,'smart' 
function M.mode()local now=os.clock();if now-modeAt<M.CACHE and now>=modeAt then return modeV end;modeAt=now
 local v;pcall(function()local f=io.open(M.FILE,'r');if f then v=f:read('*l');f:close()end end);modeV=M.parseMode(v);return modeV end
function M.on()if _G.GokuCompanionAIOff==true then return false end;return M.mode()=='smart'end
function M.setMode(m)m=M.parseMode(m);pcall(function()local f=io.open(M.FILE,'w');if f then f:write(m);f:close()end end);modeV=m;modeAt=os.clock();return m end
local beamAt,beamV=-1e9,nil
function M.playerBeam()
 local now=os.clock();if now-beamAt<.1 and now>=beamAt then return beamV end;beamAt=now -- job 1490 PERF: 10 Hz file read (was 20 Hz)
 local line;pcall(function()local f=io.open(M.BEAM_FILE,'r');if f then line=f:read('*l');f:close()end end)
 beamV=M.parseBeam(line,now);return beamV
end
local okD,Diff=pcall(require,'goku_companion_difficulty')
function M.level()if okD and type(Diff)=='table'and Diff.get then local ok,_,n=pcall(Diff.get);if ok and n then return n end end;return'NORMAL'end
-- job 1422b switch files (1 s cache): RAKIP DONUSUMU / G ISINLANMA, default on
local swC={}
local function swOn(path)local now=os.clock();local c=swC[path];if c and now-c.at<1 and now>=c.at then return c.v end
 local v;pcall(function()local f=io.open(path,'r');if f then v=f:read('*l');f:close()end end);local on=M.parseOn(v);swC[path]={at=now,v=on};return on end
function M.formOn()return swOn(M.FORM_FILE)end
function M.gOn()return swOn(M.G_FILE)end
function M.toast(text,rgb,sec)pcall(function()local f=io.open(M.TOAST,'a');if f then f:write(tostring(text)..'|'..(rgb or'1,1,1')..'|'..tostring(sec or 2)..'\n');f:close()end end)end
local okVC,VoiceC=pcall(require,'goku_companion_voice')
function M.heavyName(n)if not n or not(okVC and type(VoiceC)=='table'and VoiceC.classify)then return false end;local ok,c=pcall(VoiceC.classify,n);return ok and c=='heavy'end
-- one AI voice line per rival every M.SAY_GAP s (the voice module itself keeps one line at a time + 10 s silence)
local function say(e,api,cat,vt,chance)
 local s=e.ai;if not s or not(api and api.voice and api.voice.event)then return end
 if vt<(s.sayAt or -1e9)and vt>=(s.sayAt or 0)-M.SAY_GAP-1 then return end
 if M.rnd()>=(chance or 1)then return end
 s.sayAt=vt+M.SAY_GAP;pcall(api.voice.event,e,cat,vt);M.sum.say=(M.sum.say or 0)+1
end
M.say=say
local objs={}
local function obj(path)local o=objs[path];if valid(o)then return o end;o=StaticFindObject(path);if not valid(o)then pcall(function()o=require('goku_skill_preload').get(path,'AnimSequence')end)end -- job 1492 SKILL_PRELOAD: no LoadAsset in the AI tick
 if valid(o)then objs[path]=o;return o end;return nil end
local function animInst(a)local ok,i=pcall(function()return prop(a,'Mesh'):GetAnimInstance()end);if ok and valid(i)then return i end;return nil end
local function montage(a)local inst=animInst(a);if not inst then return nil,nil end;local n,p
 pcall(function()local m=inst:GetCurrentActiveMontage();if valid(m)then n=m:GetFName():ToString();p=tonumber(inst:Montage_GetPosition(m))end end);return n,p end
-- Claude 2026-11-14 job 1497 NATIVE_VOICE (user: with ALTERNATIF AI the rival speaks with the 9 Days protagonist's voice): the game's own
--  voice sources on a companion (a Dajir_Character): the five *VoiceSFX cues (SpawnSoundVoiceHit / Death, native melee attack voice,
--  SpawnSoundTaunt, idle) and BossDialogue (PlayBattleVoiceLines) are cleared (muteNative: spawn + every ALTERNATIF AI turn), and the
--  vocal sound notifies of the native AI montages we play on companions (power = PlayerAI_PowerUp, block = Block_AI, tele = Teleport) are
--  muted once (muteMontage; impacts / whooshes / aura kept; every sound notify is logged once: COMPANION_NATIVE_VOICE). The hero's own
--  lines come from COMPANION_VOICE.
M.NATIVE_VOICE_PROPS={'HitVoiceSFX','DeathVoiceSFX','AttackVoiceSFX','TauntVoiceSFX','IdleVoiceSFX'}
M.VOCAL={'voice','vo_','_vo','vox','muz','shout','scream','yell','grunt','effort','kiai','taunt','laugh','pain','hurt','dialog','battleline','breath','cry','death','prince','razul','sincerus','talk','speech'}
M.MUTE_KEYS={power=true,block=true,tele=true};M.mutedM={};M.nvN=0
function M.isVocal(n)n=tostring(n or''):lower();for _,w in ipairs(M.VOCAL)do if n:find(w,1,true)then return true end end;return false end
local function nvlog(s)if M.nvN<30 then M.nvN=M.nvN+1;pcall(logF,s)end end
function M.muteNative(e,a)
 if not valid(a)then return end;local done={}
 for _,k in ipairs(M.NATIVE_VOICE_PROPS)do local v=prop(a,k)
  if valid(v)then local n=fname(v)or'?';pcall(function()a:SetPropertyValue(k,nil)end);local left=prop(a,k)
   done[#done+1]=k..'='..((n:match('([^%./]+)$'))or n)..(valid(left)and' (NOT cleared)'or'')end end
 pcall(function()local arr=a:GetPropertyValue('BossDialogue');local n=arr and arr:GetArrayNum()or 0;if n>0 then arr:Empty();done[#done+1]='BossDialogue x'..n end end)
 if #done>0 then nvlog('COMPANION_NATIVE_VOICE '..title(e)..' cleared: '..table.concat(done,', '))end
end
function M.muteMontage(m,key)
 if not M.MUTE_KEYS[key]or M.mutedM[key]~=nil then return end;M.mutedM[key]=false
 local found={}
 local ok,err=pcall(function()local list=m:GetPropertyValue('Notifies')
  list:ForEach(function(_,ev)local x=ev;pcall(function()x=ev:get()end);local nt;pcall(function()nt=x.Notify end)
   if valid(nt)then local snd;pcall(function()snd=nt:GetPropertyValue('Sound')end)
    if valid(snd)then local n=fname(snd)or'?';local voc=M.isVocal(n);if voc then local l=M.voc[key]or{};M.voc[key]=l;l[#l+1]={nt=nt,snd=snd}end -- job 1501: muted only while a companion plays it
     found[#found+1]=((n:match('([^%./]+)$'))or n)..(voc and' (vocal, muted while a companion plays it)'or' (kept)')end end end)end)
 M.mutedM[key]=ok;nvlog('COMPANION_NATIVE_VOICE montage '..key..' ('..tostring(M.ANIM[key]):match('([^%.]+)$')..'): '..(ok and(#found>0 and table.concat(found,', ')or'no sound notifies')or('unreadable: '..tostring(err))))
end
-- Claude 2026-11-14 job 1501: companion-only mute (job 1497 edited the shared montages for the whole session - the game's own protagonist-
--  clone NPCs lost those voices too). The vocal notifies are emptied right before a companion plays the clip and restored after it.
M.voc={};M.vocUntil={}
function M.muteRestore(now)now=now or os.clock()
 for key,t in pairs(M.vocUntil)do if now>=t or now<t-30 then M.vocUntil[key]=nil;for _,r in ipairs(M.voc[key]or{})do pcall(function()if valid(r.nt)and valid(r.snd)then r.nt:SetPropertyValue('Sound',r.snd)end end)end end end
end
local function play(a,key,rate)local m=obj(M.ANIM[key]);local inst=animInst(a);if not(m and inst)then return false end
 pcall(M.muteRestore)
 if M.MUTE_KEYS[key]then if M.mutedM[key]==nil then pcall(M.muteMontage,m,key)end -- job 1497 / 1501 (companion-only AI montages)
  local list=M.voc[key];if list and #list>0 then for _,r in ipairs(list)do pcall(function()r.nt:SetPropertyValue('Sound',nil)end)end
   local len=3;pcall(function()len=tonumber(m:GetPlayLength())or 3 end);M.vocUntil[key]=os.clock()+math.min(8,math.max(.5,len/math.max(.1,rate or 1)))+.3 end end
 return pcall(function()inst:Montage_Play(m,rate or 1,0,0,true)end)end
local function stopMontage(a,blend)local inst=animInst(a);if inst then pcall(function()inst:Montage_Stop(blend or .15,nil)end)end end
local function cmOf(a)local c=prop(a,'CharacterMovement');if valid(c)then return c end;return nil end
local function stopMove(a)local c=cmOf(a);if c then pcall(function()c:StopMovementImmediately()end)end end
local function faceTo(a,A,P)if not(A and P)then return end;local dx,dy=P.X-A.X,P.Y-A.Y;if dx*dx+dy*dy<3600 then return end
 pcall(function()a:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},false)end)end
local function pcOf()local ok,H=pcall(require,'UEHelpers');if not ok then return nil end;local ok2,pc=pcall(function()return H.GetPlayerController()end);if ok2 and valid(pc)then return pc end;return nil end
local function playerFwd(pawn)
 local pc=pcOf();local d
 if pc then pcall(function()d=M.rotDir(pc.PlayerCameraManager:GetCameraRotation())end)end
 local b;pcall(function()b=v3(pawn:GetActorForwardVector())end)
 return d,b
end
local function sum0()return{guardB=0,guardM=0,dodge=0,side=0,counter=0,breaker=0,charge=0,retreat=0,strings=0,interrupt=0,fin=0,stuck=0,fly=0,grav=0,hit=0,blocked=0,parried=0,immune=0,dmg=0}end
M.sum=sum0();M.sumAt=nil
-- ---------------------------------------------------------------------------------------------------------------- melee hit (fix)
local blockFxAt=-1e9
-- Claude 2026-11-27 job 3005 COMPANION_DODGE: the player's UI / MUI / flat dodge (goku_instinct bridge) now applies to companion melee hits.
M.DODGE_BRIDGE='Mods/GokuVisualPreview/dodge_bridge.txt';M.DODGE_FORCE='Mods/GokuVisualPreview/dodge_force.txt'
function M.readDodge()
 local now=os.clock();local c=M.dbC;if c and now-c.at<.2 and now>=c.at then return c.v end
 local v;pcall(function()local f=io.open(M.DODGE_BRIDGE,'r');if not f then return end;local l=f:read('*l')or'';f:close()
  local t,en,flat,step,pw,win,off,pen,take=l:match('^(%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+)')
  t=tonumber(t);if t and now-t<=2 and now>=t-1 then v={en=tonumber(en)==1,flat=tonumber(flat)or 0,step=tonumber(step)or 0,power=tonumber(pw)or 1,win=tonumber(win)or 0,off=off=='1',pen=tonumber(pen)or 0,take=tonumber(take)or 1}end end)
 M.dbC={at=now,v=v};return v
end
function M.ratioOf(e,a,owner)
 local rh=tonumber(e.hero and e.hero.stats and e.hero.stats.health);local rd=tonumber(prop(a,'Damage'))or tonumber(e.hero and e.hero.stats and e.hero.stats.damage)
 do local k,kd=M.vkOf(e);if rh then rh=rh*k end;if rd then rd=rd*kd end end
 local ph=tonumber(prop(owner,'HealthMaximumPlayer'));local pd=0;for _,k in ipairs({'MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','Damage'})do local v=tonumber(prop(owner,k));if finite(v)and v>pd then pd=v end end
 local fr=1;pcall(function()fr=tonumber(require('goku_power_fraction').fraction())or 1 end);if fr==0 then fr=1e-12 end
 return M.powerRatio(rh,rd,ph and ph*fr,pd)
end
-- pure: chance of the bridge b against ratio r at health hp / max mx (same formula as goku_instinct M.chance + hero wrapper)
function M.dodgeChance(b,r,hp,mx)
 if not b or not b.en or b.off then return 0 end
 local c=b.flat or 0
 if c<=0 and(b.step or 0)>0 then
  local cur=1;if finite(r)and r>10 then cur=math.max(0,math.min(1,1-(r-10)/5*b.step))end
  local low=0;hp,mx=tonumber(hp),tonumber(mx);if finite(hp)and finite(mx)and mx>0 then low=math.max(0,(.5-hp/mx)*100)*2/100 end
  c=math.max(0,math.min(1,(cur+low)*(b.power or 1)))
  if c>0 and(b.pen or 0)~=0 then c=math.max(0,math.min(1,c-b.pen))end
 end
 return c
end
function M.dodgeRoll(e,a,owner)
 local b=M.readDodge();if not b or not b.en or b.off then return false,1 end
 if b.win>os.clock()then return true,1,'window'end
 local r;if b.flat<=0 then r=M.ratioOf(e,a,owner)end
 local c=M.dodgeChance(b,r,prop(owner,'HealthPlayer'),prop(owner,'HealthMaximumPlayer'))
 if c>0 and M.rnd()<c then pcall(function()local f=io.open(M.DODGE_FORCE,'w');if f then f:write(string.format('%.3f',os.clock()));f:close()end end);return true,1,string.format('%.0f%%',c*100)end
 return false,b.take or 1,string.format('%.0f%%',c*100)
end
local function applyHit(e,a,vt,pawn,owner,s)
 local fly=fname(pawn)~=fname(owner)
 local S=M.sum
 if not M.rekInvOn and(prop(owner,'Invincible')==true or prop(owner,'bCanBeDamaged')==false or prop(pawn,'bCanBeDamaged')==false)then s.immune=s.immune+1;S.immune=S.immune+1;return'immune'end -- job 1486: our REKABET native guard lets the capped rival hit land
 local dodged,takeK,why=false,1,nil;do local ok,d,tk,w=pcall(M.dodgeRoll,e,a,owner);if ok then dodged,takeK,why=d,tk or 1,w end end -- CLAUDE 3005 COMPANION_DODGE
 if dodged then
  M.rekOwn=true;pcall(function()if fly then pawn:HealthMinusFlying(1,a)else owner:HealthMinus(1,false,0,0,a,false)end end);M.rekOwn=false -- 1 HP: goku_instinct plays the dodge (forced success) and gives it back
  s.dodged=(s.dodged or 0)+1;if(s.dodged or 0)<=8 or s.dodged%50==0 then log(string.format('COMPANION_MELEEHIT %s -> player DODGED (%s) [hit %d, dodged %d]',title(e),tostring(why),s.hit,s.dodged))end
  return'dodge'
 end
 s.takeK=takeK
 if fly then
  if prop(pawn,'ParrySucessful?')==true then pcall(function()pawn:HealthMinusFlying(0,a)end);s.parried=s.parried+1;S.parried=S.parried+1;return'parry'end
  if prop(pawn,'Vanishing?')==true then s.immune=s.immune+1;S.immune=S.immune+1;return'vanish'end
  if prop(pawn,'Blockin')==true and(M.curWeak or not M.p3GBs(e,vt))then pcall(M.p3Blocked,e,vt);pcall(function()a:PushBackPlayer(-400)end);s.blocked=s.blocked+1;S.blocked=S.blocked+1;return'block'end -- job 1436b guard break watch
 else
  if prop(owner,'ParrySucessful?')==true then pcall(function()owner:HealthMinus(0,false,0,0,a,false)end);s.parried=s.parried+1;S.parried=S.parried+1;return'parry'end
  if prop(owner,'Blocking')==true then
   local ki=tonumber(prop(owner,'KiMeter'))
   if(M.curWeak or not(ki and ki<=.1))and(M.curWeak or not M.p3GBs(e,vt))then -- job 1436b guard break (the hit lands) -- job 1444 STUN_GUARD: a weak rival never breaks the guard
    if vt-blockFxAt>=.25 or vt<blockFxAt then blockFxAt=vt;pcall(function()owner:BlockSuccessful(0)end)end
    pcall(M.p3Blocked,e,vt);pcall(function()a:PushBackPlayer(-400)end);s.blocked=s.blocked+1;S.blocked=S.blocked+1;return'block' -- job 1436b
   end
   set(owner,'Blocking',false);s.guardBreak=(s.guardBreak or 0)+1 -- native: ki <= 0.1 breaks the guard, the hit lands
  end
 end
 local pr=prop(owner,'CurrentPrime');local ps='';pcall(function()ps=type(pr)=='string'and pr or pr:ToString()end)
 local div=M.primeDiv(ps,prop(owner,'ChargedDef?'))
 local native=tonumber(prop(a,'Damage'))or(e.hero and e.hero.stats and tonumber(e.hero.stats.damage))or 0
 do local _,kd=M.vkOf(e);native=native*kd end -- job 1491 VIRTUAL_STATS: virtual damage on the player
 local k=M.calK();local amount=M.meleeAmount(native,k,div)
 if s.pCap then amount=math.min(amount,math.max(1,s.pCap))end -- job 1425b pursuit air hit cap
 do local ok,v=pcall(M.balHit,e,amount,owner);if ok and tonumber(v)then amount=tonumber(v)end end -- job 1455 GUC DENGESI
 if(s.takeK or 1)<1 then amount=amount*s.takeK end -- CLAUDE 3005: failed UI / MUI dodge = partial damage (UI 60 / MUI 40 / MUI2 25 / MUI3 10 %, like goku_instinct)
 if not(amount>0)then s.immune=s.immune+1;S.immune=S.immune+1;return'immune'end -- job 1455: break / floor
 local hp=tonumber(prop(owner,'HealthPlayer'));if not(finite(hp)and hp>0 and amount>0)then return'none'end
 local left=hp-amount
 if amount>=1 then set(owner,'HealthPlayer',left>0 and left+1 or 1)end
 M.rekOwn=true;local ok=pcall(function()if fly then pawn:HealthMinusFlying(1,a)else owner:HealthMinus(1,false,0,0,a,false)end end);M.rekOwn=false -- job 1493: our own call, not a native hit
 local after=tonumber(prop(owner,'HealthPlayer'))
 if not ok then set(owner,'HealthPlayer',math.max(0,left));pcall(function()owner:WidgetHealth()end);after=tonumber(prop(owner,'HealthPlayer'))end
 if not fly then
  local pn=montage(owner);local pk=M.classify(pn);local B=M.playerBeam()
  if pk~='beam'and pk~='rush'and not B and not M.curWeak then play(owner,(s.hit+1)%3==0 and'hit2'or'hit1',1)end
 end
 if not M.curWeak then pcall(function()a:PushBackPlayer(-400)end)end -- job 1444 STUN_GUARD
 pcall(function()local p=pawn:K2_GetActorLocation();a:SpawnImpactVFXPlayer(p)end)
 if M.rnd()<.2 then pcall(function()a:SpawnSoundTaunt()end)end
 s.hit=s.hit+1;S.hit=S.hit+1;S.dmg=S.dmg+math.max(0,hp-(after or hp))
 do local g=M.pGuard;local dl=math.max(0,hp-(tonumber(after)or hp));if g and dl>0 then if g.ents and g.ents[e]then g.own=(g.own or 0)+dl else g.pend=(g.pend or 0)+dl end end end -- job 1434b PURSUIT_GUARD_OWN: booked per attacker
 if e.ai then e.ai.landed=(e.ai.landed or 0)+1 end
 pcall(M.p3ChargeBreak,e,vt) -- job 1438b CHARGE_BREAK: the interrupt strike landed
 -- job 1422b: last attacker (G escape), combo counter (launch -> pursuit), big hit line
 M.lastHitBy=e;M.lastHitAt=os.clock()
 local ai=e.ai
 if ai then
  ai.comboN=(ai.lastHitAt and vt-ai.lastHitAt<1.2 and vt>=ai.lastHitAt)and(ai.comboN or 0)+1 or 1;ai.lastHitAt=vt
  local Pf=ai.Pf;local pmx=tonumber(prop(owner,'HealthMaximumPlayer'))
  if Pf and not ai.pursuit and not s.noLaunch and ai.role~='ranged'and ai.comboN>=2 and vt>=(ai.pursuitCD or 0)and M.active()and M.rnd()<Pf.launch then ai.launchReq=vt end
  if pmx and pmx>0 and amount>pmx*.08 then say(e,ai.api,'heavy',vt,.6)end
 end
 if s.hit<=8 or s.hit%50==0 then
  log(string.format('COMPANION_MELEEHIT %s -> player %.4g (Damage %.4g x parity k %.3g%s) hp %.4g -> %.4g [%s%s, hit %d]',title(e),amount,native,k,div>1 and(' / '..div)or'',hp,after or -1,fly and'fly'or'walk',ok and''or', direct',s.hit))end
 return'hit'
end
function M.meleeTick(e,a,vt,pawn,owner,api)
 local s=e.mh;if not s then s={armed=false,hit=0,starts=0,startsNear=0,close=0,blocked=0,parried=0,immune=0};e.mh=s end
 if M.trickOff then return end
 local name,pos=montage(a)
 local f=prop(a,'AttackInterrupted?')
 local gap;pcall(function()gap=api.edgeGap(e,pawn)end)
 if s.armed and f==false then
  local kind=M.flipKind(name,pos,s.lastName,s.lastPos)
  if kind=='hit'and e.ai and(e.ai.pursuit or(e.ai.pSkipUntil and vt<e.ai.pSkipUntil and vt>=e.ai.pSkipUntil-1))then M.sum.pSkip=(M.sum.pSkip or 0)+1 -- job 1425b: the forced pursuit swing's native hit is consumed (the pursuit lands its own capped hit)
  elseif kind=='hit'then local ok,r=pcall(applyHit,e,a,vt,pawn,owner,s);if not ok and(s.errN or 0)<5 then s.errN=(s.errN or 0)+1;log('COMPANION_MELEEHIT error '..tostring(r))end
  else s.starts=s.starts+1;if gap and gap<=300 then s.startsNear=s.startsNear+1 end;if gap and gap<=120 then s.close=s.close+1 end end
 elseif name~=nil and(name~=s.lastName or(finite(pos)and finite(s.lastPos)and pos+.02<s.lastPos))and M.classify(name)=='attack'then
  s.starts=s.starts+1;if gap and gap<=300 then s.startsNear=s.startsNear+1 end;if gap and gap<=120 then s.close=s.close+1 end
 end
 if f~=true then set(a,'AttackInterrupted?',true)end
 s.armed=prop(a,'AttackInterrupted?')==true
 s.lastName,s.lastPos=name,pos
 if not M.trickOff and s.close>=M.SELFTEST and s.hit+s.blocked+s.parried+s.immune==0 then
  M.trickOff=true;log(string.format('COMPANION_MELEEHIT self-test: %d attacks in close reach and no native hit event (%s) -> native melee damage again (int32 cap 2^31)',s.close,title(e)))
  for _,o in ipairs(api.list and api.list()or{})do if valid(o.actor)then set(o.actor,'AttackInterrupted?',false)end end
 end
end
-- the player's plain hits on this companion -> parity samples
function M.sampleTick(e,a,vt,pawn,owner)
 local hp=tonumber(prop(a,'Health'));local mx=tonumber(prop(a,'HealthMax'));local sc=tonumber(e.drS)or 1
 local m=e.mp;e.mp={hp=hp,mx=mx,s=sc}
 local pm=prop(pawn,'MeleeAttack?')==true or prop(owner,'MeleeAttack?')==true;if pm then M.pMeleeAt=vt end
 if not m or not(finite(hp)and finite(m.hp))or m.mx~=mx or m.s~=sc or not(hp<m.hp)then return end
 if not(pm or(M.pMeleeAt and vt-M.pMeleeAt<.4 and vt>=M.pMeleeAt))then return end
 local B=M.playerBeam();if B and B.phase=='fire'then return end
 local A,P=loc(a),loc(pawn);if not(A and P)or(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2>600*600 then return end
 local st=e.hero and e.hero.stats;if type(st)~='table'then return end
 local G=st.G;local unit=(tonumber(st.rawDmg)or 0)*((type(G)=='table'and tonumber(G.factor))or 1)
 local r=M.calSample((m.hp-hp)*(M.vkOf(e)),prop(owner,'TransformMultipler'),unit);if not r then return end -- job 1491: the drop on the virtual scale
 local k0=M.calK();M.calAdd(r);local k1=M.calK()
 M.calN=(M.calN or 0)+1
 if M.calN<=6 or math.abs(k1-k0)>k0*.1 then log(string.format('COMPANION_PARITY sample %s: player plain hit %.4g / form x%.4g / unit %.4g = %.3g -> k %.3g (%d samples)',title(e),m.hp-hp,tonumber(prop(owner,'TransformMultipler'))or 1,unit,r,k1,#M.cal))end
end
-- ---------------------------------------------------------------------------------------------------------------- smart AI
local function cleanup(e,a)
 local s=e.ai;if not s then return end
 if s.invSet then set(a,'Invincible',false);s.invSet=false end
 if s.cdSet then set(a,'Cooldown?',false);s.cdSet=false end
 if s.guard or s.charging then stopMontage(a,.2)end
 s.guard=nil;s.charging=nil;s.pauseUntil=nil;s.pursuit=nil;s.role=nil -- job 1422b
 if s.flying then local c=cmOf(a);if c then pcall(function()c:SetMovementMode(3,0)end)end;set(a,'Flying?',false);s.flying=false end
end
M.cleanup=cleanup
local function cool(a,s,on)if on then set(a,'Cooldown?',true);s.cdSet=true elseif s.cdSet then set(a,'Cooldown?',false);s.cdSet=false end end
local function inv(a,s,on)if on then set(a,'Invincible',true);s.invSet=true elseif s.invSet then set(a,'Invincible',false);s.invSet=false end end
local function startGuard(e,a,s,vt,kind,dur,P)
 if s.guard then return end;local Pf=s.Pf
 s.guard={kind=kind,untilT=vt+dur,at=vt};s.guardCD=vt+Pf.guardCD
 stopMontage(a,.08);stopMove(a);inv(a,s,true);cool(a,s,true);play(a,'block',1);faceTo(a,loc(a),P)
 M.sum[kind=='beam'and'guardB'or'guardM']=M.sum[kind=='beam'and'guardB'or'guardM']+1
 log(string.format('COMPANION_AI %s guard %s %.1f s (%s)',title(e),kind,dur,s.lvl))
 say(e,s.api,'block',vt,.45) -- job 1422b
end
local function endGuard(e,a,s,why)
 if not s.guard then return end;local g=s.guard;s.guard=nil
 inv(a,s,false);stopMontage(a,.15);cool(a,s,false)
 if why=='break'then log(string.format('COMPANION_AI %s guard break after %.1f s',title(e),(s.t or 0)-g.at))end
 return g
end
local function forceMelee(a,s)cool(a,s,false);set(a,'Cooldown?',false);pcall(function()a:MeleeCharacter()end)end
-- instant transmission: how = 'behind' | 'side' | 'away'
local function vanish(e,a,s,vt,pawn,api,how,counter)
 local A,P=loc(a),loc(pawn);if not(A and P)then return false end
 local cam,body=playerFwd(pawn);local f=body or cam or{X=A.X-P.X,Y=A.Y-P.Y,Z=0}
 local spot
 if how=='behind'then spot=M.behind(P,f,260,(M.rnd()*2-1)*80);spot.Z=spot.Z+40 -- job 1441: never into a slope (no sweep)
 elseif how=='side'then local dx,dy=A.X-P.X,A.Y-P.Y;local l=math.max(1,math.sqrt(dx*dx+dy*dy));local sg=M.rnd()<.5 and 1 or-1;spot={X=A.X-dy/l*500*sg,Y=A.Y+dx/l*500*sg,Z=A.Z}
 else local dx,dy=A.X-P.X,A.Y-P.Y;local l=math.max(1,math.sqrt(dx*dx+dy*dy));spot={X=P.X+dx/l*1300,Y=P.Y+dy/l*1300,Z=P.Z+60}end
 if api.saneSpot and not api.saneSpot(spot,P)then return false end
 stopMontage(a,.05);stopMove(a)
 local ok=pcall(function()a:K2_SetActorLocation(spot,how~='behind',{},true)end);if not ok then return false end
 local B=loc(a);faceTo(a,B,P);play(a,'tele',1.4)
 s.iUntil=vt+.3;inv(a,s,true);s.ki=math.max(0,s.ki-M.KI_VANISH)
 if counter then s.counterAt=vt+rr({.08,.2})end
 M.sum[how=='side'and'side'or'dodge']=M.sum[how=='side'and'side'or'dodge']+1
 log(string.format('COMPANION_AI %s vanish %s%s (ki %.0f)',title(e),how,counter and' + counter'or'',s.ki))
 return true
end
local function allyInLine(e,A,P,api)
 for _,o in ipairs(api.list and api.list()or{})do
  if o~=e and not(o.friend and not o.spar)and valid(o.actor)then local Q=loc(o.actor)
   if Q then local d,t=M.segDist(A,P,Q);if d<180 and t>.05 and t<.95 then return true end end
  end
 end
 return false
end
local function aimedAt(a,A,P,pawn,owner)
 local lock=prop(owner,'LockONActor');if not valid(lock)then lock=prop(pawn,'LockONActor')end
 if valid(lock)and fname(lock)==fname(a)then return true end
 local d2=(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2;if d2>15000*15000 then return false end
 local cam,body=playerFwd(pawn);local c=math.cos(math.rad(25))
 return(cam and M.cosTo(cam,P,A)>c)or(body and M.cosTo(body,P,A)>c)or false
end
local function playerBlast(pawn,owner)
 for _,who in ipairs({pawn,owner})do local inst=animInst(who)
  if inst then for _,k in ipairs({'BlastAttack','KiFireL','KiFireR','BeamFire','MachineGunFire','SprintEnergyBlast'})do if prop(inst,k)==true then return k end end end
 end
 return nil
end
local function levelL(L,s)
 local Pf=s.Pf;if s.Lout and s.Llvl==s.lvl then return s.Lout end
 local o={};for k,v in pairs(L or{})do o[k]=v end
 o.dashD=Pf.dashD;o.dashEvery=Pf.dashEvery;o.meleeGap=Pf.gap;o.aggro='AI'
 s.Lsrc,s.Lout,s.Llvl=L,o,s.lvl;return o
end
local function summary(vt)
 if not M.sumAt then M.sumAt=vt;return end
 if vt-M.sumAt<30 and vt>=M.sumAt then return end;M.sumAt=vt
 local S=M.sum;local any=false;for _,v in pairs(S)do if v~=0 then any=true;break end end
 if any then pcall(logF,string.format('COMPANION_AI 30 s: guard beam %d / melee %d, vanish %d, side %d, counter %d, breaker %d, interrupt %d, charge %d, retreat %d, strings %d, finisher %d, stuck %d, fly %d, gravity %d | melee hits %d (%.4g dmg), blocked %d, parried %d, immune %d | parity k %.3g (%d samples)%s',
  S.guardB,S.guardM,S.dodge,S.side,S.counter,S.breaker,S.interrupt,S.charge,S.retreat,S.strings,S.fin,S.stuck,S.fly,S.grav,S.hit,S.dmg,S.blocked,S.parried,S.immune,M.calK(),#M.cal,M.trickOff and' | MELEE FIX OFF (self-test)'or'')
  ..string.format(' | job 1422b: heavy vanish %d, launch %d, pursuit %d (air hits %d), G escape %d / perfect %d, ladder %d, team swaps %d, ally chains %d, lines %d',
  S.heavyV or 0,S.launch or 0,S.pursuit or 0,S.airHit or 0,S.gEsc or 0,S.gPerfect or 0,S.ladder or 0,S.team or 0,S.chain or 0,S.say or 0))end
 M.sum=sum0()
end
local function hold(L)return{hold=true,noDash=true,noRush=true,noBeam=true,noMelee=true,dil=1,L=L}end
-- ---------------------------------------------------------------------------------------------------------------- job 1422b
local function setMode(a,m)local c=cmOf(a);if c then pcall(function()c:SetMovementMode(m,0)end)end;set(a,'Flying?',m==5)end
-- the player is thrown away from the rival (up = launch, else smash down / away)
-- Claude 2026-11-13 job 1444 STUN_GUARD (user: 'benim gucumun %10'una denk gelen rakipler bana stun atamaz'; AYARLAR > OYNANIS > DOVUS
--  ZAYIF RAKIP SERSEMLETEMEZ = Mods/GokuKameMenu/stun_immune.txt, default on): a Numpad 3 rival whose power (sqrt(real health x Damage),
--  the goku_cs_punch / target HUD formula) is <= 10 % of the player's (sqrt(HealthMaximumPlayer x GUC % x best damage stat)) still deals
--  its damage but never staggers the player: no hit reaction clip, no push back, no launch / pursuit / slam, no guard break (the guard
--  holds). M.curWeak = this rival, set at the start of enemyTick (launchPlayer / startPursuit / p3Slam / applyHit read it).
M.STUN_FILE='Mods/GokuKameMenu/stun_immune.txt';M.WEAK_RATIO=.1;M.curWeak=false
function M.stunGuardOn()return swOn(M.STUN_FILE)end
-- pure: attacker / player power ratio (nil = unknown)
function M.powerRatio(aHp,aDmg,pHp,pDmg)
 aHp,aDmg,pHp,pDmg=tonumber(aHp),tonumber(aDmg),tonumber(pHp),tonumber(pDmg)
 if not(finite(aHp)and finite(aDmg)and finite(pHp)and finite(pDmg))or aHp<=0 or aDmg<=0 or pHp<=0 or pDmg<=0 then return nil end
 local r=math.sqrt(aHp/pHp)*math.sqrt(aDmg/pDmg);if finite(r)then return r end
end
local PDMG={'MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','Damage'}
function M.weakRival(e,a,owner)
 if not M.stunGuardOn()then return false end
 local now=os.clock();local c=e.weakC;if c and now-c.at<.5 and now>=c.at then return c.v end
 local rh=tonumber(e.hero and e.hero.stats and e.hero.stats.health);local rd=tonumber(prop(a,'Damage'))or tonumber(e.hero and e.hero.stats and e.hero.stats.damage)
 do local k,kd=M.vkOf(e);if rh then rh=rh*k end;if rd then rd=rd*kd end end -- job 1491 VIRTUAL_STATS: virtual power in the stun guard ratio
 local ph=tonumber(prop(owner,'HealthMaximumPlayer'));local pd=0;for _,k in ipairs(PDMG)do local v=tonumber(prop(owner,k));if finite(v)and v>pd then pd=v end end
 local fr=1;pcall(function()fr=tonumber(require('goku_power_fraction').fraction())or 1 end);if fr==0 then fr=1e-12 end
 local r=M.powerRatio(rh,rd,ph and ph*fr,pd);local v=r~=nil and r<=M.WEAK_RATIO
 if v~=(c and c.v)and(M.wN or 0)<40 then M.wN=(M.wN or 0)+1;pcall(logF,string.format('COMPANION_STUNGUARD %s %s (power ratio %.3g)',title(e),v and'weak: cannot stagger the player'or'not weak',r or -1))end
 e.weakC={at=now,v=v,r=r};return v
end
-- Claude 2026-11-13 job 1455 POWER_BALANCE (user: Numpad 3 'GUC DENGESI' / POWER BALANCE; Mods/GokuMod/companion_balance.txt,
--  AYARLAR > OYNANIS > YOLDAS, no file = ACIMASIZ = the old behaviour):
--  long  UZUN DOVUS (RAKIP): a stronger rival (power ratio r = rival / player, the punch / target HUD measure) hits for at most 2x the
--        hit of an equal-power rival: amount x min(1, 2 / r); r >= 1e5 -> normal (brutal) damage. A weaker rival: normal.
--  long2 UZUN DOVUS (IKI TARAF): + the player's hits on a weaker rival the same way: goku_companion_dr scales the rival's native health
--        pool by 1 / min(1, 2 r) (e.balKeep), unless the player is >= 1e5x stronger.
--  rival REKABET: neither side drops below 30 % health. The player at 30 % (a rival hit clamped there) -> 15 s break: this rival does
--        no damage, backs off and does not attack, the player's health refills to 100 % over the break; the rival at 30 % -> 15 s rest:
--        invincible, refills to 100 %, does not attack. Loops until the rival is deleted. Player hits are also limited like long2
--        (no 1e5 exception) so one hit cannot jump from above 30 % to dead. Countdown toast 'MOLA n' / 'RAKIP MOLADA n'.
--  Rival follow / transformations / refill are unchanged in every mode. All values stay finite (companion health <= 3e38).
M.BAL_FILE='Mods/GokuMod/companion_balance.txt';M.BAL_MODES={'brutal','long','long2','rival'};M.BAL_X=2;M.BAL_BRUTAL=1e5
M.BAL_FLOOR=.30;M.BAL_BREAK=15;M.balIdx={}
local balAt,balV=-10,'brutal'
function M.parseBalance(s)s=tostring(s or''):lower():match('^%s*(%S*)')or'';for _,m in ipairs(M.BAL_MODES)do if s==m then return m end end;return'brutal'end
function M.balMode()local now=os.clock();if now-balAt<1 and now>=balAt then return balV end;balAt=now
 local v;pcall(function()local f=io.open(M.BAL_FILE,'r');if f then v=f:read('*l');f:close()end end);balV=M.parseBalance(v);return balV end
-- pure: damage factor of the STRONGER side's hits, r = its power / the other's (>1): min(1, 2/r); >= 1e5 -> 1 unless noBrutal
function M.balFactor(r,noBrutal)
 r=tonumber(r);if not(r and r==r and r>1)then return 1 end
 if r>=M.BAL_BRUTAL and not noBrutal then return 1 end
 if r==math.huge then return 0 end
 return math.min(1,M.BAL_X/r)
end
-- pure: a rival hit on the player under REKABET -> amount kept, true when it reached the 30 % floor (break starts)
function M.balFloorHit(hp,mx,amount,floorK)
 hp,mx,amount=tonumber(hp),tonumber(mx),tonumber(amount)or 0
 if not(finite(hp)and finite(mx)and mx>0)then return amount,false end
 local floor=mx*(floorK or M.BAL_FLOOR)
 if hp<=floor then return 0,true end
 if hp-amount<floor then return math.max(0,hp-floor),true end
 return amount,false
end
local function balToast(t,rgb)M.toast(t,rgb or'1,.85,.3',1.1)end
-- rival -> player hit (melee applyHit here, beams / rush through goku_companion_skills hitPlayer via _G.GokuBalanceHit)
function M.balHit(e,amount,owner)
 amount=tonumber(amount)or 0;if amount<=0 or not e then return amount end
 if e.shenron then -- Claude 2026-11-15 job 1511 SHENRON_RIVAL: 10 % of the player's max per hit, never under the 1 % floor (-> lose)
  local now=os.clock();local hp,mx;pcall(function()hp=tonumber(owner:GetPropertyValue('HealthPlayer'));mx=tonumber(owner:GetPropertyValue('HealthMaximumPlayer'))end)
  amount=M.rekCapHit(amount,mx);M.rekHits=(M.rekHits or 0)+1;M.rivalHitAt=now
  local a2,hit=M.balFloorHit(hp,mx,amount,M.SHEN_FLOOR);amount=a2;if hit and not M.shenLose then M.shenLose='rival hit'end
  if not(amount==amount and amount>=0)then amount=0 end;return amount
 end
 local mode=M.balMode();if mode=='brutal'then return amount end
 local now=os.clock()
 if e.balBreak then return 0 end
 if e.balRest then return 0 end -- resting rival does not attack (no damage either)
 if mode=='long'or mode=='long2'then amount=amount*M.balFactor(e.balR)
 elseif mode=='rival'then
  local hp,mx;pcall(function()hp=tonumber(owner:GetPropertyValue('HealthPlayer'));mx=tonumber(owner:GetPropertyValue('HealthMaximumPlayer'))end)
  do local c=M.rekCapHit(amount,mx);if c<amount then M.rekCapN=(M.rekCapN or 0)+1;if M.rekCapN<=20 then pcall(logF,string.format('COMPANION_REKABET %s hit %.4g -> %.4g (cap %%%g of max %.4g)',title(e),amount,c,M.REK_CAP*100,mx or -1))end end;amount=c end;M.rekHits=(M.rekHits or 0)+1;M.rivalHitAt=now -- job 1486 REKABET_CAP
  local a2,hit=M.balFloorHit(hp,mx,amount);amount=a2
  if hit then e.balBreak={t0=now,untilT=now+M.BAL_BREAK,owner=owner,shown=-1};pcall(logF,string.format('COMPANION_BALANCE %s: player at 30 %% -> 15 s break (rival backs off, player refills)',title(e)))end
 end
 if not(amount==amount and amount>=0)then amount=0 end
 return amount
end
_G.GokuDodgeHit=function(attacker) -- CLAUDE 3005 COMPANION_DODGE: beams / rush (goku_companion_skills native-preset route)
 local ok,n=pcall(function()return attacker:GetFullName()end);local e=ok and n and M.balIdx[n]
 if not e or e.removed or not e.balOwner then return false,1 end
 return M.dodgeRoll(e,attacker,e.balOwner)
end
_G.GokuBalanceHit=function(attacker,amount)
 local ok,n=pcall(function()return attacker:GetFullName()end);local e=ok and n and M.balIdx[n]
 if not e or e.removed then return amount end -- job 1548 #12: a deleted rival
 local owner=e.balOwner;return M.balHit(e,amount,owner)
end
-- per rival tick (enemyTick): ratio, DR keep factor, breaks; true = hold this tick (no attack)
-- Claude 2026-11-14 job 1486 REKABET_CAP (user: 'rivalry de kimse tek yemicek (guc farki ne olursa olsun)'): in GUC DENGESI: REKABET no
--  single hit takes more than M.REK_CAP (10 %) of the target's max health, both ways, whatever the power gap.
-- Claude 2026-11-14 job 1493 REKABET_FLOOR (user: 'o %40 ayarina falan takili kalmasin, o ayarda can hicbir zaman belirlenenin altina
--  dusmicek'): while a REKABET rival lives (any distance; it ticks at least every 100 ms) the player's health NEVER goes below the 30 %
--  floor and the rival's never below its 30 % floor, at every health level:
--   player: both bodies (walking owner + flight pawn) are held Invincible=true / bCanBeDamaged=false at ALL health levels (the job 1486
--     <= 40 % / 60 m condition is gone), re-asserted every 100 ms (dodge / transformation flag owners keep working: they restore 'true').
--     All damage goes through Lua: the rival's hits (balHit: 10 % cap -> 30 % floor -> break), other native hits that call the player's
--     HealthMinus / HealthMinusFlying (world NPCs, environment): the hook takes the hit amount (+ the goku_npc_power difficulty extra of
--     that NPC), and the next 100 ms step applies it with the cap and the floor (pre-hook builds also get the native parameter clamped).
--     A health ledger catches anything else that still lands (a native path ignoring the flags): any drop above the cap is given back,
--     a drop under the floor is put back to the floor and the rival's break starts. Our own lethal branches never fire (floor first).
--   rival: every damage path is limited before the hit to min(10 % of max, health - 30 % floor) on the 1491 game / virtual scale
--     (GokuKameMenu api.damage bridge, companion skills, the Dajir HealthDecrease hook of goku_companions); a drop that still lands under
--     the floor is put back to it (goku_companion_passives); at the floor (<= 30 %) the 15 s rest starts.
--   REKABET off / last rival gone / map change: the guard is removed at once (100 ms loop; mode file read every 1 s, rival tick 0.3 s).
M.REK_CAP=.10;M.REK_FILE='Mods/GokuMod/companion_rekcap.txt';M.REK_STALE=.3;M.rekRows={};M.rekSaved={};M.rekHits=0;M.rekPend={}
M.DODGE_SIDE=220
M.REK_HM={walk='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C:HealthMinus',
 fly='/Game/SuperheroFlight/Blueprints/Characters/BP_Player.BP_Player_C:HealthMinusFlying'}
-- pure: one hit, capped at REK_CAP of the max health
function M.rekCapHit(amount,mx,k)
 amount=tonumber(amount)or 0;mx=tonumber(mx)
 if not(finite(mx)and mx>0)then return amount end
 local c=(tonumber(k)or M.REK_CAP)*mx;if not(amount==amount)then return c end
 return math.max(0,math.min(amount,c))
end
-- pure: health drop since the last sample -> health to write back (nil = fine); n = capped Lua hits counted in that time
function M.rekFix(before,hp,mx,n,k)
 before,hp,mx=tonumber(before),tonumber(hp),tonumber(mx)
 if not(finite(before)and finite(hp)and finite(mx)and mx>0)or hp>=before then return nil end
 local allowed=(tonumber(k)or M.REK_CAP)*mx*math.max(1,tonumber(n)or 0)
 if before-hp>allowed*1.0001 then return math.min(mx,before-allowed)end
end
-- pure (job 1493): one hit of `amount` on health hp (max mx) -> new health, true when the floor was reached / held (break)
function M.rekApply(hp,mx,amount,k,fl)
 hp,mx=tonumber(hp),tonumber(mx);amount=tonumber(amount)or 0
 if not(finite(hp)and finite(mx)and mx>0)then return hp,false end
 if amount~=amount then amount=math.huge end;if amount<0 then amount=0 end
 local floor=mx*(tonumber(fl)or M.BAL_FLOOR);local a=math.min(amount,(tonumber(k)or M.REK_CAP)*mx)
 if hp<=floor*1.000001 then return hp,amount>0 end
 local n=hp-a;if n<=floor then return floor,true end
 return n,false
end
-- pure (job 1493): ledger step: last ledger health -> health now (after anything native) -> health to keep, break flag
function M.rekLedger(last,hp,mx,n,k,fl)
 last,hp,mx=tonumber(last),tonumber(hp),tonumber(mx)
 if not(finite(last)and finite(hp)and finite(mx)and mx>0)or hp>=last then return hp,false end
 local floor=mx*(tonumber(fl)or M.BAL_FLOOR);local allowed=(tonumber(k)or M.REK_CAP)*mx*math.max(1,tonumber(n)or 0)
 local want=hp;if last-hp>allowed*1.0001 then want=last-allowed end
 if last<=floor*1.000001 then return last,true end
 if want<=floor then return floor,true end
 return want,false
end
-- pure (job 1493): the most a hit may take from a REKABET rival (native units): min(cap, health - floor), never below 0
function M.rekRoom(hpN,maxReal,scale,k,fl)
 hpN,maxReal,scale=tonumber(hpN),tonumber(maxReal),tonumber(scale)or 1
 if not(finite(hpN)and finite(maxReal)and maxReal>0 and finite(scale)and scale>0)then return nil end
 local cap=(tonumber(k)or M.REK_CAP)*maxReal*scale;local floor=(tonumber(fl)or M.BAL_FLOOR)*maxReal*scale
 return math.max(0,math.min(cap,hpN-floor))
end
local rekLogN=0
local function rlog(s)if rekLogN<80 then rekLogN=rekLogN+1;pcall(logF,s);if rekLogN==80 then pcall(logF,'COMPANION_REKABET: further lines not logged this session')end end end
local function rekActive()return M.balMode()=='rival'end
-- Claude 2026-11-15 job 1511 SHENRON_RIVAL: the player guard also runs while the Shenron rival lives (any GUC DENGESI mode), floor 1 %;
--  at the floor the fight is lost (M.shenLose, goku_shenron_rival) instead of the REKABET break. Its own hits: balHit above.
M.SHEN_FLOOR=.01
local function shenOn()local e=M.shenE;local now=os.clock();return e~=nil and not e.removed and M.shenAt~=nil and now-M.shenAt<=1 and now>=M.shenAt-5 end
M.shenOn=shenOn
function M.guardFloor()if shenOn()then return M.SHEN_FLOOR end;return M.BAL_FLOOR end
function M.rekRelease(why)
 if not M.rekInvOn then return end;M.rekInvOn=false;M.rekPend={};M.rekL=nil
 for _,r in pairs(M.rekSaved)do if valid(r.o)then
  if r.inv~=nil and prop(r.o,'Invincible')==true then set(r.o,'Invincible',r.inv)end
  if r.cbd~=nil and prop(r.o,'bCanBeDamaged')==false then set(r.o,'bCanBeDamaged',r.cbd)end end end
 M.rekSaved={};rlog('COMPANION_REKABET player guard off ('..tostring(why)..')')
end
_G.GokuRekInvOn=function()return M.rekInvOn==true end
_G.GokuRekOwn=function(on)M.rekOwn=on==true end
local function rekHold(o)
 if not valid(o)then return end;local n=fname(o);if not n then return end
 local r=M.rekSaved[n];if not r then r={o=o};M.rekSaved[n]=r end
 local iv,cb=prop(o,'Invincible'),prop(o,'bCanBeDamaged')
 if iv~=true then if r.inv==nil then r.inv=(iv==true)end;set(o,'Invincible',true)end
 if cb~=false then if r.cbd==nil then r.cbd=(cb~=false)end;set(o,'bCanBeDamaged',false)end
end
local startBreak
local function floorHit(e,owner,now,why) -- job 1511: the Shenron rival fight is lost at the floor, else the REKABET break
 if shenOn()then if not M.shenLose then M.shenLose=tostring(why);rlog('SHENRON_RIVAL player at the 1 % floor ('..tostring(why)..')')end;return end
 return startBreak(e,owner,now,why)
end
function startBreak(e,owner,now,why)
 e=e or M.rekLastE;if not e or e.balBreak then return end
 e.balBreak={t0=now,untilT=now+M.BAL_BREAK,owner=owner,shown=-1};rlog(string.format('COMPANION_REKABET player at the 30 %% floor (%s) -> break (%s)',tostring(why),title(e)))
end
-- the player's HealthMinus / HealthMinusFlying (not ours) while the guard is on -> pending Lua hit (+ pre-hook clamp of the parameter)
local function hmHit(kind,self,hit,args)
 if not M.rekInvOn or M.rekOwn then return end
 local o;pcall(function()o=self:get()end);local n=o and fname(o)
 if not n or(n~=fname(M.rekOwner)and n~=fname(M.rekPawn))then return end
 local amt;pcall(function()amt=tonumber(hit:get())end);if not(amt and amt>0)then return end
 local att;pcall(function()local p=args[kind=='fly'and 1 or 4];if p then att=p:get()end end)
 local owner=M.rekOwner;local php,pmx=tonumber(prop(owner,'HealthPlayer')),tonumber(prop(owner,'HealthMaximumPlayer'))
 if finite(php)and finite(pmx)and pmx>0 then local room=math.max(0,math.min(M.REK_CAP*pmx,php-pmx*M.guardFloor())) -- job 1511
  if amt>room then pcall(function()hit:set(room<2147483647 and math.floor(room)or room)end)end end -- a pre-hook build: the native hit itself stays above the floor
 if #M.rekPend<64 then M.rekPend[#M.rekPend+1]={amt=amt,att=att,kind=kind,at=os.clock()}end
end
M.rekHookOk={}
local function rekHooks()
 if type(RegisterHook)~='function'then return end
 M.rekHookTried=M.rekHookTried or{} -- Claude 2026-11-18 job 1534: one attempt per function and session (Blueprint functions: this UE4SS cannot hook them)
 for kind,path in pairs(M.REK_HM)do if not M.rekHookOk[kind]and not M.rekHookTried[path]then M.rekHookTried[path]=true
  local ok,err=pcall(RegisterHook,path,function(self,hit,...)local args={...};pcall(hmHit,kind,self,hit,args)end)
  if ok then M.rekHookOk[kind]=true end
  rlog('COMPANION_REKABET hook '..kind..' '..(ok and'on'or('unavailable (not retried this session): '..(tostring(err):match('^[^\n]*')or'?'))))
 end end
end
-- one 100 ms / rival-tick step of the player guard: pending native hits through Lua, then the ledger (cap, floor, break)
function M.rekStep(now,e)
 if not M.rekInvOn then return end
 local owner=M.rekOwner;if not valid(owner)then M.rekRelease('player gone');return end
 rekHold(owner);rekHold(M.rekPawn)
 local php,pmx=tonumber(prop(owner,'HealthPlayer')),tonumber(prop(owner,'HealthMaximumPlayer'))
 if not(finite(php)and finite(pmx)and pmx>0)then return end
 local L=M.rekL
 if not L or math.abs(L.mx-pmx)>pmx*1e-9 then M.rekL={hp=php,mx=pmx};M.rekHits=0;M.rekPend={};return end
 if php<=0 and(M.rekZeroN or 0)<5 then M.rekZeroN=(M.rekZeroN or 0)+1;rlog(string.format('COMPANION_REKABET player health %.4g from outside Lua -> put back by the ledger (was %.4g)',php,L.hp))end
 -- pending native hits: when the native hit did not land (guard), Lua applies it (+ the NPC difficulty extra), capped and floored
 if #M.rekPend>0 then local P=M.rekPend;M.rekPend={}
  if php>=L.hp*(1-1e-9)then
   for _,p in ipairs(P)do
    local amt=p.amt
    if valid(p.att)then local NP=package.loaded['goku_npc_power']
     if type(NP)=='table'and type(NP.totalOf)=='function'and type(NP.extraFor)=='function'then
      local okT,f=pcall(NP.totalOf,p.att);f=okT and tonumber(f)or 1
      if f>1 then local okX,x=pcall(NP.extraFor,amt,f,NP.meleeDamageOf and NP.meleeDamageOf(p.att)or(tonumber(prop(p.att,'Damage'))or 0),1,(fname(p.att)or'?'):match('^(%S+)'),amt);if okX and finite(x)and x>0 then amt=amt+x end end
     end end
    local nh,brk=M.rekApply(php,pmx,amt,nil,M.guardFloor()) -- job 1511
    if nh<php then set(owner,'HealthPlayer',nh);pcall(function()owner:WidgetHealth()end)end
    rlog(string.format('COMPANION_REKABET native %s hit %.4g by %s -> Lua %.4g (health %.4g -> %.4g)%s',p.kind,p.amt,valid(p.att)and((fname(p.att)or'?'):match('([^%.]+)$')or'?')or'?',php-nh,php,nh,brk and' FLOOR'or''))
    php=nh;if brk then floorHit(e,owner,now,'native hit')end
   end
   L.hp=php
  end
 end
 -- ledger: whatever still landed natively / from other code
 local want,brk=M.rekLedger(L.hp,php,pmx,M.rekHits,nil,M.guardFloor()) -- job 1511
 if want>php then set(owner,'HealthPlayer',want);pcall(function()owner:WidgetHealth()end)
  rlog(string.format('COMPANION_REKABET player drop %.4g -> kept at %.4g (cap %%%g x %d, floor %%%g)',L.hp-php,want,M.REK_CAP*100,math.max(1,M.rekHits),M.BAL_FLOOR*100));php=want end
 if brk and php<L.hp+1e-9 and php<=pmx*M.guardFloor()*1.000001 and L.hp>php*(1-1e-12)then floorHit(e,owner,now,'drop')end
 M.rekHits=0;M.rekL={hp=php,mx=pmx}
end
-- Claude 2026-11-19 job 1548 TRAVEL_RESET (scan 18.11 #1 / #2 / #12): on a map change the REKABET guard, the friends' focus, the pursuit
--  guard, the slam request and the balance index forget the old world at once (Lua values only); before, the 100 ms guard loop called
--  IsValid on the old world's player 3 s after the load (rekRelease) and allyFocus checked a freed rival first.
do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and type(T.listen)=='function'then pcall(T.listen,function()
 M.rekInvOn=false;M.rekSaved={};M.rekOwner=nil;M.rekPawn=nil;M.rekPend={};M.rekL=nil;M.rekRows={};M.rekLastE=nil;M.shenE=nil;M.shenAt=nil
 M.focus=nil;M.lastHitBy=nil;M.pGuard=nil;M.p3slam=nil;M.balIdx={}end)end end
local function rekLoop()
 if M.rekLooped then return end;M.rekLooped=true
 local ok,T=pcall(require,'goku_travel_guard')
 if ok and type(T)=='table'and type(T.loop)=='function'then pcall(T.loop,100,function()
  if not M.rekInvOn then return end;local now=os.clock()
  if not(rekActive()or shenOn())then M.rekRelease('REKABET off');return end -- job 1511
  if now-(M.rekInvAt or 0)>M.REK_STALE or now<(M.rekInvAt or 0)-5 then M.rekRelease('no REKABET rival');return end
  local okS,eS=pcall(M.rekStep,now,nil);if not okS and(M.rekStepErr or 0)<5 then M.rekStepErr=(M.rekStepErr or 0)+1;rlog('COMPANION_REKABET step '..tostring(eS))end
 end,'goku_companion_ai rekabet')end
end
local rekSig,rekAt=nil,-10
local function rekFlush(now,force)
 if not force and now-rekAt<.25 and now>=rekAt then return end
 local rows={};for n,r in pairs(M.rekRows)do if now-r.at>2 or now<r.at-5 then M.rekRows[n]=nil else rows[#rows+1]=n..'\t'..string.format('%.9g',r.cap)..'\t'..string.format('%.9g',r.floor)end end
 table.sort(rows);local sig=table.concat(rows,'\n')
 if sig==rekSig and now-rekAt<2 and now>=rekAt then return end;rekSig=sig;rekAt=now
 pcall(function()local f=io.open(M.REK_FILE,'w');if f then f:write('stamp\t'..os.time()..'\n'..sig..(sig~=''and'\n'or''));f:close()end end)
end
function M.rekOff()
 if M.rekInvOn and not shenOn()then M.rekRelease('mode')end -- job 1511: the Shenron rival keeps the guard
 if next(M.rekRows)then M.rekRows={};rekFlush(os.clock(),true)end
end
local function rivalOf(t)
 if not rekActive()then return nil end
 local ok,n=pcall(function()return t:GetFullName()end);local e=ok and n and M.balIdx[n];if not e or e.friend or e.removed or e.shenron then return nil end;return e -- job 1511: no cap / floor on the Shenron rival
end
-- native room of one hit on a REKABET rival (nil = no limit): goku_companion_skills damage
_G.GokuRekCap=function(t)
 local e=rivalOf(t);if not e then return nil end
 local mx=tonumber(e.hero and e.hero.stats and e.hero.stats.health);if not(finite(mx)and mx>0)then return nil end
 return M.rekRoom(tonumber(prop(t,'Health')),mx,tonumber(e.drS)or 1)
end
-- the same for an entry (goku_companions Dajir HealthDecrease hook, job 1493)
_G.GokuRekMaxIn=function(e)
 if not rekActive()or not e or e.friend or e.removed or e.shenron or not valid(e.actor)then return nil end -- job 1511
 local mx=tonumber(e.hero and e.hero.stats and e.hero.stats.health);if not(finite(mx)and mx>0)then return nil end
 return M.rekRoom(tonumber(prop(e.actor,'Health')),mx,tonumber(e.drS)or 1)
end
-- goku_npc_power: the difficulty extra on a player loss while the REKABET guard is on -> never above the cap / under the floor
function M.rekLimitExtra(loss,extra,owner)
 extra=tonumber(extra)or 0;loss=tonumber(loss)or 0
 if not M.rekInvOn and(not rekActive()or not M.rekSeenAt or os.clock()-M.rekSeenAt>2)then return extra end
 local mx,hp;pcall(function()mx=tonumber(owner:GetPropertyValue('HealthMaximumPlayer'));hp=tonumber(owner:GetPropertyValue('HealthPlayer'))end)
 if not(finite(mx)and mx>0)then return extra end
 local x=math.max(0,math.min(extra,M.REK_CAP*mx-loss));if finite(hp)then x=math.min(x,math.max(0,hp-mx*M.guardFloor()))end -- job 1511
 if x<extra then rlog(string.format('COMPANION_REKABET NPC_POWER extra %.4g -> %.4g (cap %%%g, floor %%%g)',extra,x,M.REK_CAP*100,M.BAL_FLOOR*100))end
 return x
end
-- one REKABET rival tick: bridge row, the player guard (all health levels, any distance) and one guard step
function M.rekTick(e,a,now,pawn,owner)
 M.rekSeenAt=now;M.rekLastE=e;rekLoop();rekHooks()
 do local n=fname(a);local mx=tonumber(e.hero and e.hero.stats and e.hero.stats.health);local sc=tonumber(e.drS)or 1
  if n and finite(mx)and mx>0 and not e.shenron then M.rekRows[n]={cap=math.min(3e38,M.REK_CAP*mx*sc),floor=math.min(3e38,M.BAL_FLOOR*mx*sc),at=now}end end
 rekFlush(now)
 M.rekOwner=owner;M.rekPawn=pawn;M.rekInvAt=now
 if not M.rekInvOn then M.rekInvOn=true;M.rekL=nil;M.rekPend={};rekHold(owner);rekHold(pawn)
  rlog('COMPANION_REKABET player guard on (all health levels): native damage held, every hit through Lua (cap %'..(M.REK_CAP*100)..', floor %'..(M.BAL_FLOOR*100)..')')end
 if M.rwAt==now then return end;M.rwAt=now
 M.rekStep(now,e)
end
-- a companion dodge (goku_companion_passives job 1486): hit reaction off, short side vanish away from the attacker, Teleport clip
function M.dodgeFx(e,a,from,api,noMove)
 local A=loc(a);if not A then return false end
 stopMontage(a,.05);set(a,'Stunned',false)
 local moved=false
 if not noMove and not(e.ai and e.ai.pursuit)then
  local F=from and loc(from);local dx,dy=1,0;if F then dx,dy=A.X-F.X,A.Y-F.Y end;local l=math.max(1,math.sqrt(dx*dx+dy*dy))
  local sg=M.rnd()<.5 and 1 or-1;local spot={X=A.X-dy/l*M.DODGE_SIDE*sg,Y=A.Y+dx/l*M.DODGE_SIDE*sg,Z=A.Z}
  if not(api and api.saneSpot and F and not api.saneSpot(spot,F))then moved=pcall(function()a:K2_SetActorLocation(spot,true,{},true)end)end
 end
 play(a,'tele',1.6)
 return moved
end
function M.balTick(e,a,vt,pawn,owner,api)
 local mode=M.balMode();local now=os.clock()
 if not M.balPruneAt or now-M.balPruneAt>=5 or now<M.balPruneAt then M.balPruneAt=now -- job 1548 #12: rivals that left the list leave the index
  local live={};for _,o in ipairs(api and api.list and api.list()or{})do live[o]=true end;for k,x in pairs(M.balIdx)do if not live[x]or x.removed then M.balIdx[k]=nil end end end
 local ok,n=pcall(function()return a:GetFullName()end);if ok and n then M.balIdx[n]=e end;e.balOwner=owner
 if e.shenron then -- job 1511 SHENRON_RIVAL: only the player guard (1 % floor), no GUC DENGESI ratio / break / rest for this rival
  M.shenE=e;M.shenAt=now;e.balKeep=nil;e.balBreak=nil;e.balRest=nil
  local okR,eR=pcall(M.rekTick,e,a,now,pawn,owner);if not okR and(M.rekErr or 0)<5 then M.rekErr=(M.rekErr or 0)+1;pcall(logF,'SHENRON_RIVAL guard '..tostring(eR))end
  return false
 end
 if not e.balRAt or now-e.balRAt>=.5 or now<e.balRAt then e.balRAt=now
  local rh=tonumber(e.hero and e.hero.stats and e.hero.stats.health);local rd=tonumber(prop(a,'Damage'))or tonumber(e.hero and e.hero.stats and e.hero.stats.damage)
  do local k,kd=M.vkOf(e);if rh then rh=rh*k end;if rd then rd=rd*kd end end -- job 1491 VIRTUAL_STATS: virtual power in the GUC DENGESI ratio
  local ph=tonumber(prop(owner,'HealthMaximumPlayer'));local pd=0;for _,k in ipairs(PDMG)do local v=tonumber(prop(owner,k));if finite(v)and v>pd then pd=v end end
  local fr=1;pcall(function()fr=tonumber(require('goku_power_fraction').fraction())or 1 end);if fr==0 then fr=1e-12 end
  e.balR=M.powerRatio(rh,rd,ph and ph*fr,pd)
 end
 local r=e.balR
 if mode=='long2'and r and r<1 then e.balKeep=M.balFactor(1/r)
 elseif mode=='rival'and r and r<1 then e.balKeep=M.balFactor(1/r,true)
 else e.balKeep=nil end
 if mode=='rival'then local okR,eR=pcall(M.rekTick,e,a,now,pawn,owner);if not okR and(M.rekErr or 0)<5 then M.rekErr=(M.rekErr or 0)+1;pcall(logF,'COMPANION_REKABET '..tostring(eR))end else pcall(M.rekOff)end -- job 1486
 if mode~='rival'then
  if e.balBreak or e.balRest then if e.balRest then set(a,'Invincible',false)end;e.balBreak=nil;e.balRest=nil;set(a,'Cooldown?',false)end
  return false
 end
 local hold=false
 -- player break: refill the player, rival backs off
 local B=e.balBreak
 if B then
  if now>=B.untilT or now<B.t0 then e.balBreak=nil;set(a,'Cooldown?',false);balToast('MOLA BITTI','.6,1,.6');pcall(logF,'COMPANION_BALANCE '..title(e)..' break over')
  else hold=true
   local php,pmx=tonumber(prop(owner,'HealthPlayer')),tonumber(prop(owner,'HealthMaximumPlayer'))
   if finite(php)and finite(pmx)and pmx>0 and php>0 and php<pmx then
    local dt=math.max(0,math.min(.25,now-(B.healAt or now)));local nh=math.min(pmx,php+pmx*(1-M.BAL_FLOOR)/M.BAL_BREAK*dt)
    if nh>php then set(owner,'HealthPlayer',nh);pcall(function()owner:WidgetHealth()end)end
   end;B.healAt=now
   local left=math.ceil(B.untilT-now);if left~=B.shown then B.shown=left;balToast('MOLA '..left..' - CANIN DOLUYOR')end
  end
 end
 -- rival rest: at 30 % real health
 local hp;pcall(function()hp=api.realHp(e)end);hp=tonumber(hp);local mx=tonumber(e.hero and e.hero.stats and e.hero.stats.health)
 if not e.balRest and hp and mx and mx>0 and hp>0 and hp<=mx*M.BAL_FLOOR*1.000001 and prop(a,'dead?')~=true then -- job 1493: AT the floor too (hits stop there)
  e.balRest={t0=now,untilT=now+M.BAL_BREAK,shown=-1};local s=tonumber(e.drS)or 1
  set(a,'Health',math.min(3e38,mx*M.BAL_FLOOR*s));e.vExp=math.min(3e38,mx*M.BAL_FLOOR*s); -- job 1500: our own write
  e.drHp=nil;e.lastHp=nil;hp=mx*M.BAL_FLOOR
  pcall(logF,string.format('COMPANION_BALANCE %s at 30 %% -> 15 s rest (invincible, refills, no attack)',title(e)))
 end
 local R=e.balRest
 if R then
  if now>=R.untilT or now<R.t0 then e.balRest=nil;if not(e.ai and e.ai.invSet)then set(a,'Invincible',false)end;set(a,'Cooldown?',false);balToast('RAKIP MOLASI BITTI','1,.6,.4')
  else hold=true;set(a,'Invincible',true)
   if hp and mx and mx>0 and hp<mx then local s=tonumber(e.drS)or 1;local dt=math.max(0,math.min(.25,now-(R.healAt or now)))
    local nh=math.min(mx,hp+mx*(1-M.BAL_FLOOR)/M.BAL_BREAK*dt);set(a,'Health',math.min(3e38,nh*s));e.drHp=nil;e.lastHp=nil end
   R.healAt=now
   local left=math.ceil(R.untilT-now);if left~=R.shown then R.shown=left;balToast('RAKIP MOLADA '..left,'1,.6,.4')end
  end
 end
 if hold then
  set(a,'Cooldown?',true)
  pcall(function()local A=a:K2_GetActorLocation();local P=pawn:K2_GetActorLocation();local dx,dy=A.X-P.X,A.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy)
   if l<1500 and l>1 then a:AddMovementInput({X=dx/l,Y=dy/l,Z=0},1,false)end
   a:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(-dy,-dx)),Roll=0},false)end)
  if(e.balTauntAt or 0)<now-4 or now<(e.balTauntAt or 0)-10 then e.balTauntAt=now;pcall(function()a:SpawnSoundTaunt()end)end
 end
 return hold
end
-- Claude 2026-11-14 job 1484 FLIGHT_GUARD: LaunchCharacter drops a FLYING pawn into Falling (the flight was cancelled for a few seconds by
--  a rival pursuit launch / slam); a flying player is pushed through its velocity instead and keeps flying.
local function launchKeep(pawn,vel)local cm=cmOf(pawn);if cm and prop(cm,'MovementMode')==5 then return pcall(function()cm:SetPropertyValue('Velocity',vel)end)end
 return pcall(function()pawn:LaunchCharacter(vel,true,true)end)end
M.launchKeep=launchKeep
local function launchPlayer(pawn,A,P,up)
 if M.curWeak then return false end -- job 1444 STUN_GUARD: a weak rival never launches the player
 local dx,dy=P.X-A.X,P.Y-A.Y;local l=math.max(1,math.sqrt(dx*dx+dy*dy))
 return launchKeep(pawn,{X=dx/l*1100,Y=dy/l*1100,Z=up and 750 or -500}) -- job 1484
end
local function pVel(pawn)local v;pcall(function()v=v3(pawn:GetVelocity())end);return v or{X=0,Y=0,Z=0}end
local function startPursuit(e,a,s,vt,why,api,owner) -- job 1425b owner: damage budget + health guard
 if M.curWeak then return end -- job 1444 STUN_GUARD
 local Pf=s.Pf;s.pursuit={t0=vt,next=vt+.28,hits=0,max=ri(Pf.pHits),why=why};s.launchReq=nil;s.pursuitCD=vt+Pf.pursuitCD
 do local p=s.pursuit;local hit=0;pcall(function()hit=M.normalHit(e,a,owner)end)
  local pmx=tonumber(prop(owner,'HealthMaximumPlayer'));local php=tonumber(prop(owner,'HealthPlayer'))
  p.hit=hit;p.budget=M.budget(hit,pmx,M.P_BUDGET_HITS,M.P_BUDGET_MAX);p.left=p.budget;p.per=math.min(hit,p.budget/math.max(1,p.max));p.dealt=0
  if owner and finite(php)and php>0 then local fl=php-p.budget;local g=M.pGuard
   if g and vt<g.hardT and vt>=g.t0 then g.floor=math.min(g.floor,fl);g.untilT=nil;g.hardT=vt+M.P_GUARD_MAX
   else M.pGuard={floor=fl,t0=vt,hardT=vt+M.P_GUARD_MAX,saved=0,n=0,who=title(e)}end
   do local g2=M.pGuard;g2.ents=g2.ents or{};g2.names=g2.names or{};g2.ents[e]=true;g2.names[fname(a)or'?']=true;g2.last=g2.last or php;g2.pend=g2.pend or 0;g2.own=g2.own or 0 end end -- job 1434b PURSUIT_GUARD_OWN: the pursuer(s) of this guard
  plog(string.format('COMPANION_PURSUIT %s start (%s): normal hit %.4g, budget %.4g (min %d hits, %.0f %% of max %.4g), per air hit %.4g, player hp %.4g',title(e),tostring(why),hit,p.budget,M.P_BUDGET_HITS,M.P_BUDGET_MAX*100,pmx or -1,p.per,php or -1))
 end
 endGuard(e,a,s,'pursuit');s.pauseUntil=nil;M.sum.pursuit=(M.sum.pursuit or 0)+1
 pcall(M.p3DuoStart,e,s,vt,api,M.p3pawn or owner) -- job 1436b duo
 say(e,api,'heavy',vt,.7);log(string.format('COMPANION_AI %s pursuit (%s, %d air hits)',title(e),why,s.pursuit.max))
end
local function endPursuit(e,a,s,why)
 local p=s.pursuit;if not p then return end;s.pursuit=nil;inv(a,s,false);cool(a,s,false)
 do local g=M.pGuard;if g and not g.untilT then g.untilT=(s.t or 0)+M.P_GUARD end -- job 1425b: health guard on for the slam / landing
  s.pSkipUntil=(s.t or 0)+.35;s.finCD=math.max(s.finCD or 0,(s.t or 0)+M.P_NO_FIN) -- last swing's native hit consumed, no finisher right after
  plog(string.format('COMPANION_PURSUIT %s end (%s): %d air hits, dealt %.4g of budget %.4g',title(e),tostring(why or'-'),p.hits,p.dealt or 0,p.budget or 0))end
 if not s.flying then setMode(a,3)end;if why then log('COMPANION_AI '..title(e)..' pursuit end ('..why..', '..p.hits..' hits)')end
end
M.endPursuit=endPursuit
-- one pursuit step; true = it owns this tick
local function pursuitTick(e,a,s,vt,pawn,owner,api)
 local p=s.pursuit;if not p then return false end
 local A,P=loc(a),loc(pawn)
 local php=tonumber(prop(owner,'HealthPlayer'))
 if not(A and P)or not(php and php>0)or vt-p.t0>3.5 or vt<p.t0 then endPursuit(e,a,s,'timeout');return false end
 local d2=(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2;if d2>3000*3000 then endPursuit(e,a,s,'far');return false end
 if p.hitAt and vt>=p.hitAt then p.hitAt=nil
  local mh=e.mh or{hit=0,blocked=0,parried=0,immune=0};e.mh=mh;mh.noLaunch=true
  local cap=math.min(p.per or 0,p.left or 0);mh.pCap=cap;local h0=tonumber(prop(owner,'HealthPlayer')) -- job 1425b capped air hit
  local he,ha=e,a;if p.duoHit and valid(p.duoHit.actor)then he,ha=p.duoHit,p.duoHit.actor end;p.duoHit=nil -- job 1436b duo hit (same cap / budget)
  local ok,r=pcall(applyHit,he,ha,vt,pawn,owner,mh);mh.noLaunch=nil;mh.pCap=nil;r=ok and r or'none'
  local h1=tonumber(prop(owner,'HealthPlayer'));local dl=(finite(h0)and finite(h1)and h0>h1)and h0-h1 or 0
  p.left=math.max(0,(p.left or 0)-dl);p.dealt=(p.dealt or 0)+dl
  p.hits=p.hits+1;M.sum.airHit=(M.sum.airHit or 0)+(r=='hit'and 1 or 0)
  plog(string.format('COMPANION_PURSUIT %s air hit %d/%d %s: %.4g (cap %.4g, normal hit %.4g) hp %.4g -> %.4g, budget left %.4g',title(e),p.hits,p.max,tostring(r),dl,cap,p.hit or 0,h0 or -1,h1 or -1,p.left))
  if r~='hit'then endPursuit(e,a,s,r);s.breakUntil=vt+.4;return true end
  if p.hits>=p.max then do local ok,r=pcall(M.p3Slam,e,s,vt,pawn,owner,A,P,'pursuit');if not(ok and r)then launchPlayer(pawn,A,P,false)end end; -- job 1436b slam
   say(e,api,'laugh',vt,.35);endPursuit(e,a,s,'smash');return true end
 end
 if vt>=p.next and not p.hitAt then -- next strike: appear next to the flying player (ahead of its flight), swing, the hit lands 0.12 s later
  local v=pVel(pawn);local vl=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
  local spot
  if vl>200 then spot={X=P.X+v.X/vl*130,Y=P.Y+v.Y/vl*130,Z=P.Z+v.Z/vl*60}else local dx,dy=A.X-P.X,A.Y-P.Y;local l=math.max(1,math.sqrt(dx*dx+dy*dy));spot={X=P.X+dx/l*140,Y=P.Y+dy/l*140,Z=P.Z}end
  if api.saneSpot and not api.saneSpot(spot,P)then endPursuit(e,a,s,'spot');return false end
  setMode(a,5);stopMontage(a,.05);stopMove(a);pcall(function()a:K2_SetActorLocation(spot,false,{},true)end);faceTo(a,loc(a),P)
  local dk=false;do local ok,r=pcall(M.p3DuoStrike,e,a,s,p,vt,pawn,P,api);dk=ok and r==true end -- job 1436b duo: the partner strikes
  if not dk then inv(a,s,true);forceMelee(a,s)end;p.hitAt=vt+.12;p.next=vt+.34
 else -- between strikes: stay with the player
  local c=cmOf(a);if c then local mx,my,mz=P.X-A.X,P.Y-A.Y,P.Z-A.Z;local ml=math.max(1,math.sqrt(mx*mx+my*my+mz*mz))
   if ml>160 then local sp=math.min(4000,ml*6);pcall(function()c:SetPropertyValue('Velocity',{X=mx/ml*sp,Y=my/ml*sp,Z=mz/ml*sp})end)end end
 end
 return true
end
-- G escape (player): the key callback only stamps M.gReq; the first rival tick after it does the work (game thread)
local function enemies(api)local out={};for _,o in ipairs(api.list and api.list()or{})do if(not o.friend or o.spar)and o.ai and valid(o.actor)then out[#out+1]=o end end;return out end
function M.gTick(vt,pawn,owner,api)
 local now=os.clock()
 local req=M.gReq;if not req then return false end;M.gReq=nil
 if now-req>.6 or now<req-1 then return false end
 if not M.gOn()then return false end
 do local okS,S=pcall(require,'goku_skill_busy');if okS and type(S)=='table'and S.busy then local okB,why=pcall(S.busy,pawn,owner,now) -- CLAUDE 2690 G_SKILL_GUARD
  if okB and why then pcall(S.note,why,M.toast,log);return false end end end -- a running beam / skill: no teleport, no montage stop, no cooldown
 if M.gCD and now<M.gCD and now>=M.gCD-M.G_CD-1 then M.toast(string.format('G ISINLANMA bekliyor: %.1f s',M.gCD-now),'.7,.8,1',1.2);return false end
 local P=loc(pawn);if not P then return false end
 local best,kind,bd=nil,nil,1e18
 for _,o in ipairs(enemies(api))do local s=o.ai;local A=loc(o.actor)
  if A then local d2=(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2
   local k=nil
   if s.pursuit then k='combo'
   elseif M.lastHitBy==o and M.lastHitAt and now-M.lastHitAt<M.G_COMBO and now>=M.lastHitAt then k='combo'
   elseif s.atkAt and vt-s.atkAt<M.G_PERFECT and vt>=s.atkAt and d2<450*450 then k='perfect'
   elseif o.skills and o.skills.state and o.skills.state~='idle'and d2<6000*6000 then k='beam'end
   local rank=k=='perfect'and 0 or k=='combo'and 1 or 2
   if k and(rank*1e17+d2)<bd then best,kind,bd=o,k,rank*1e17+d2 end
  end
 end
 if not best then M.toast('G: kacilacak kombo yok','.8,.8,.8',1.2);return false end
 local a=best.actor;local A=loc(a);local f;pcall(function()f=v3(a:GetActorForwardVector())end);f=f or{X=P.X-A.X,Y=P.Y-A.Y,Z=0}
 local spot=M.behind(A,f,260,0)
 if api.saneSpot and not api.saneSpot(spot,P)then return false end
 local ok=pcall(function()pawn:K2_SetActorLocation(spot,false,{},true)end);if not ok then return false end
 local yaw=math.deg(math.atan(A.Y-spot.Y,A.X-spot.X))
 pcall(function()pawn:K2_SetActorRotation({Pitch=0,Yaw=yaw,Roll=0},false)end)
 pcall(function()local pc=pcOf();if pc then pc:SetControlRotation({Pitch=0,Yaw=yaw,Roll=0})end end)
 if fname(pawn)==fname(owner)then stopMontage(owner,.1)end
 -- no player Invincible flag (it could outlive the rivals); instead every rival within 6 m holds still for M.G_INV s
 for _,o in ipairs(enemies(api))do local Q=loc(o.actor);if Q and(Q.X-spot.X)^2+(Q.Y-spot.Y)^2+(Q.Z-spot.Z)^2<600*600 then o.ai.breakUntil=math.max(o.ai.breakUntil or 0,vt+M.G_INV)end end
 M.gCD=now+M.G_CD;M.lastHitBy=nil
 local s=best.ai;endPursuit(best,a,s,'G escape');endGuard(best,a,s,'G');s.counterAt=nil;s.react=nil;s.pauseUntil=nil;s.strBase=nil
 stopMontage(a,.05);stopMove(a)
 if kind=='perfect'then s.breakUntil=vt+1.0;play(a,'hit1',1);M.sum.gPerfect=(M.sum.gPerfect or 0)+1;M.toast('KUSURSUZ ISINLANMA! rakip sersemledi','.5,1,.6',2)
 else s.breakUntil=vt+.55;M.sum.gEsc=(M.sum.gEsc or 0)+1;M.toast('ISINLANMA!','.6,.9,1',1.2)end
 pcall(M.p3GRead,best,s,vt,kind) -- job 1436b G read
 log(string.format('COMPANION_AI G escape (%s) -> behind %s, next in %d s',kind,title(best),M.G_CD))
 return true
end
-- rival transform (#9, job 1425b RIVAL FOLLOW): the rival follows the player's CURRENT form power; true while a transformation runs
-- not free = own attack / hit stun / knock-down / beam / rush / pursuit / guard / daze / tier-punch flight: the catch-up waits
local function followFree(e,a,s,vt,CM)
 if e.pendingForm or e.rushS or s.pursuit or s.guard then return false end
 if e.skills and e.skills.state and e.skills.state~='idle'then return false end
 if s.breakUntil and vt<s.breakUntil and vt>=s.breakUntil-10 then return false end
 if CM and CM.punchFlight then local ok,r=pcall(CM.punchFlight,a);if ok and r then return false end end
 if prop(a,'Stunned')==true then return false end
 local k=M.classify((montage(a)));if k and k~='charge'then return false end
 if s.atkAt and vt-s.atkAt<.5 and vt>=s.atkAt then return false end
 return true
end
M.followFree=followFree
-- Claude 2026-11-12 job 1441 RIVAL_FOLLOW2 (user test 12.11 'takip ediyor ama sadece 1 donusumle sinirli'; log 17:26-17:32: Vegeta SSJ
--  x75 stayed SSJ when the player went SSJ -> SSJ2 x100 because x75 was the closer raw power, and the follow never went down; the
--  AI line budget (60 lines) had also run out, so nothing of it was logged). Now the rival re-picks its form every time the player
--  changes form, up AND down: target = the rival family form whose TIER (its multiplier / its family base form multiplier) is the
--  closest (log) to the player's current form tier (player multiplier / the player's family base multiplier: Base, VegetaBase,
--  VegetaGohanBase, BrolyBase ...), so Vegeta SSJ2 x150 (/1.5) = Goku SSJ2 x100, Gohan / Gogeta / Vegito / Kefla follow their own
--  ladders, Broly's huge SSJ multipliers still read as power. Hysteresis FOLLOW_MARGIN (x1.2), near ties go to the form not above the
--  player, forms above the 3e38 companion power cap are skipped (multipliers stay as they are in Lua, health / damage are clamped
--  where they are written). Reaction 1-2 s (waits for its own attack / hit stun / beam / rush / pursuit / guard, max ~4 s, then it
--  cancels them), >= M.FOLLOW_CD (5 s) between two transformations. Every follow transformation refills the health when
--  Mods/GokuMod/companion_rivalrefill.txt is on (default, AYARLAR > OYNANIS > YOLDAS 'RAKIP DONUSUM CANI: TAM'), else the health %
--  is kept. The 25 % trigger stays (transforms at once when a target exists). Own log budget (COMPANION_FOLLOW, 400 lines).
local fN=0
local function flog(s)if fN<400 then fN=fN+1;pcall(logF,s)end end
M.flog=flog
function M.refillOn()return swOn(M.REFILL_FILE)end
-- the family base form name of a player form name (main.lua Forms names)
function M.baseNameOf(n)
 if type(n)~='string'then return nil end
 if n:find('^VegetaMini')then return'VegetaMini'end
 for _,f in ipairs({'Trunks','Gohan','Gogeta','Vegito','Kale','Caulifla','Kefla'})do if n:find('^Vegeta'..f)then return'Vegeta'..f..'Base'end end
 if n:find('^Vegeta')then return'VegetaBase'end;if n:find('^Broly')then return'BrolyBase'end;if n:find('^Black')then return'BlackBase'end
 return'Base'
end
-- forms = {{id, mult}} of the rival family; curId / cur = its form and multiplier; p / pBase = the player's form multiplier and its
-- family base multiplier; rBase = the rival family base multiplier; capM = highest multiplier the companion stats hold
-- -> id, mult of the form to go to (nil = stay), best id
function M.followTarget2(forms,curId,cur,p,pBase,rBase,capM)
 local function pos(v,d)v=tonumber(v);if not(finite(v)and v>0)then return d end;return v end
 cur=pos(cur,1);p=pos(p,1);pBase=pos(pBase,1);rBase=pos(rBase,1);capM=tonumber(capM);if not(capM and capM==capM and capM>0)then capM=math.huge end
 local lp=math.log(p/pBase)
 local bi,bm,bd
 for _,f in ipairs(forms or{})do local m=tonumber(f.mult)
  if f.id and finite(m)and m>0 and m<=capM*(1+1e-9)then local d=math.abs(math.log(m/rBase)-lp)
   if not bd or d<bd-1e-9 or(math.abs(d-bd)<=1e-9 and m<bm)then bi,bm,bd=f.id,m,d end end end
 if not bi then return nil,nil,nil end
 local ti,tm
 for _,f in ipairs(forms or{})do local m=tonumber(f.mult)
  if f.id and finite(m)and m>0 and m<=capM*(1+1e-9)and math.log(m/rBase)<=lp+1e-9 and math.abs(math.log(m/rBase)-lp)<=bd+M.FOLLOW_MARGIN+1e-9 and(not tm or m>tm)then ti,tm=f.id,m end end
 if ti then bi,bm,bd=ti,tm,math.abs(math.log(tm/rBase)-lp)end
 if bi==curId or math.abs(bm-cur)<=cur*1e-6 then return nil,nil,bi end
 local dc=math.abs(math.log(cur/rBase)-lp);if cur>capM*(1+1e-9)then dc=math.huge end
 if dc-bd<=M.FOLLOW_MARGIN then return nil,nil,bi end
 return bi,bm,bi
end
-- Claude 2026-11-14 job 1482 RIVAL_POWER (user: 'formdan ziyade esit gucte olmaya calissin'; log: player Gohan ULTIMATE x5e7 -> the Black
--  rival took SSJ4 x1.2e4 because 1441 matched the TIER (form multiplier / family base: Gohan 5e7 / 5e3 = 1e4 ~ Black SSJ4 1.2e4 / 1),
--  while Black ROSE x5e7 has the same power). Now the EFFECTIVE power decides: target = the player's current form power x the player's
--  POWER % (goku_power_fraction, the stun / knockback measure); a rival form counts with its own power (the multiplier the companion
--  really uses, family base included: Vegeta x1.5, Gohan, fusions ...) x the rival's POWER %. The rival takes its family's LOWEST form
--  whose power >= target, or the highest when none reaches it (forms above x3e38 skipped, shelved forms are not in the list). Hysteresis:
--  a current form that already reaches the target and is within x1.2 of that pick stays. ESITLE / SADECE YUKSEL unchanged (now on power).
-- -> id, mult of the form to go to (nil = stay), best id
function M.followTarget3(forms,curId,cur,target,rPct,capM)
 local function pos(v,d)v=tonumber(v);if not(finite(v)and v>0)then return d end;return v end
 cur=pos(cur,1);target=pos(target,1);rPct=pos(rPct,1);capM=tonumber(capM);if not(capM and capM==capM and capM>0)then capM=math.huge end
 local lo,lm,hi,hm
 for _,f in ipairs(forms or{})do local m=tonumber(f.mult)
  if f.id and finite(m)and m>0 and m<=capM*(1+1e-9)then local eff=m*rPct
   if eff>=target*(1-1e-9)and(not lm or m<lm)then lo,lm=f.id,m end
   if not hm or m>hm then hi,hm=f.id,m end end end
 local bi,bm=lo,lm;if not bi then bi,bm=hi,hm end
 if not bi then return nil,nil,nil end
 if bi==curId or math.abs(bm-cur)<=cur*1e-6 then return nil,nil,bi end
 local curOk=cur<=capM*(1+1e-9)
 if curOk and lo and cur*rPct>=target*(1-1e-9)and math.log(cur/bm)<=M.FOLLOW_MARGIN+1e-9 then return nil,nil,bi end -- hysteresis
 if curOk and not lo and cur>=bm*(1-1e-9)then return nil,nil,bi end
 return bi,bm,bi
end
function M.playerFraction()local fr=1;pcall(function()fr=tonumber(require('goku_power_fraction').fraction())or 1 end);if not(finite(fr)and fr>0)then fr=1 end;return fr end
-- Claude 2026-11-14 job 1456c RAKIP TAKIBI (Numpad 3 panel; Mods/GokuMod/companion_rivalfollow.txt: match = ESITLE (default, up and
--  down), up = SADECE YUKSEL: a target below the rival's current form is dropped, so it only ever transforms up; the spawn form counts)
M.FOLLOW_DIR_FILE='Mods/GokuMod/companion_rivalfollow.txt'
local fdAt,fdV=-10,'match'
function M.parseFollowDir(s)s=tostring(s or''):lower();if s:find('up',1,true)or s:find('yuksel',1,true)then return'up'end;return'match'end
function M.followDir()local now=os.clock();if now-fdAt<1 and now>=fdAt then return fdV end;fdAt=now
 local v;pcall(function()local f=io.open(M.FOLLOW_DIR_FILE,'r');if f then v=f:read('*l');f:close()end end);fdV=M.parseFollowDir(v);return fdV end
-- pure: mode 'up' keeps only targets stronger than the current form
function M.followDirFilter(tid,tm,cur,mode)if mode=='up'and tid and not(tonumber(tm)and tonumber(cur)and tm>cur*(1+1e-6))then return nil,nil end;return tid,tm end
local function followTick(e,a,s,vt,api,owner,CM)
 local L=e.ladder
 if not L then
  if not M.formOn()then return false end
  if e.shenron then e.ladder={off=true,why='shenron'};e.autoFormDone=true;return false end -- job 1511: fixed power, no follow / refill
  if e.spar or e.friend then e.ladder={off=true,why='spar'};return false end
  if e.hero and e.hero.trans then e.ladder={off=true,why='fight form'};flog('COMPANION_FOLLOW '..title(e)..' off (fight form chosen)');return false end
  L={n=0,lastAt=-1e9,armed=true,waits=0};e.ladder=L
  e.autoFormDone=true -- the old 60 % auto form is replaced by the follow
  flog(string.format('COMPANION_FOLLOW %s on (x%.4g, %s, refill %s)',title(e),tonumber(e.hero and e.hero.stats and e.hero.stats.mult)or 1,s.lvl,M.refillOn()and'on'or'off'))
 end
 if L.off then return false end
 if prop(a,'dead?')==true then return false end
 if L.busy then
  if e.pendingForm and vt-L.busyAt<8 and vt>=L.busyAt then inv(a,s,true);cool(a,s,true);return true end
  local ok=e.hero.id==L.busy;L.busy=nil;inv(a,s,false);cool(a,s,false);s.lowSaid=nil;s.hp=nil;s.taken={};L.evalAt=nil
  if ok then M.sum.ladder=(M.sum.ladder or 0)+1;flog(string.format('COMPANION_FOLLOW %s transform %d done (%s)',title(e),L.n,L.full and'full health'or'health % kept'))
  else flog(string.format('COMPANION_FOLLOW %s transform %d did not apply (now %s)',title(e),L.n,tostring(e.hero.id)))end
  return false
 end
 if not M.formOn()then L.catchAt=nil;L.due=nil;return false end
 if not L.evalAt or vt>=L.evalAt or vt<L.evalAt-5 then L.evalAt=vt+M.FOLLOW_EVAL
  local forms,rBase={},nil
  for _,r in ipairs(api.familyForms and api.familyForms(e)or{})do local m=api.formMult and api.formMult(r.id)
   if m then forms[#forms+1]={id=r.id,mult=m,title=r.title};if not rBase or m<rBase then rBase=m end end end
  local p,pn=M.playerPower(api,owner)
  local pBase=1;do local bn=pn~='TransformMultipler'and M.baseNameOf(pn);local m=bn and api.formMult and api.formMult('OWN_'..bn);if finite(m)and m>0 then pBase=m end end
  local cur=tonumber(e.hero and e.hero.stats and e.hero.stats.mult)or 1
  local pf=M.playerFraction();local rf=(tonumber(e.hero and e.hero.powerPct)or 100)/100;local target=p*pf -- job 1482 RIVAL_POWER: effective power
  local tid,tm,best=M.followTarget3(forms,e.hero and e.hero.id,cur,target,rf,M.POWER_CAP);pBase=p/math.max(1e-300,target) -- (logs: p / pBase = the target power) -- Claude 2026-11-12 job 1443 POWER_RESCALE: forms up to x3e38 (SSJ12 / CC / Omni God); stats stay clamped where written
  do local dir=M.followDir();local t2,m2=M.followDirFilter(tid,tm,cur,dir) -- job 1456c RAKIP TAKIBI: SADECE YUKSEL
   if tid and not t2 and L.upHeld~=tid then L.upHeld=tid;flog(string.format('COMPANION_FOLLOW %s stays %s x%.4g (RAKIP TAKIBI: SADECE YUKSEL, player tier lower: %s)',title(e),tostring(e.hero and e.hero.id),cur,tostring(tid)))end
   if t2 then L.upHeld=nil end;tid,tm=t2,m2 end
  L.tid,L.tm,L.cur,L.p,L.pn,L.pBase=tid,tm,cur,p,pn,pBase
  L.tTitle=nil;for _,f in ipairs(forms)do if f.id==tid then L.tTitle=f.title end end
  if L.lastP and math.abs(p-L.lastP)>L.lastP*1e-6 then
   flog(string.format('COMPANION_FOLLOW %s sees the player %s: %s x%.4g -> x%.4g (target power x%.4g; target %s, rival %s x%.4g)',title(e),p>L.lastP and'power up'or'power down',tostring(pn),L.lastP,p,p/pBase,tostring(tid or'stay'),tostring(e.hero and e.hero.id),cur))
   if tid and p>L.lastP then s.sayAt=nil;say(e,api,'laugh',vt,1)end
  end
  L.lastP=p
  if tid and tid~=L.planned then L.planned=tid;if not L.catchAt then L.catchAt=vt+rr(M.FOLLOW_REACT);L.waits=0 end;if api.prewarmForm then pcall(api.prewarmForm,e,tid)end -- job 1548 E: mesh to the idle preload queue
  elseif not tid then if L.catchAt then flog('COMPANION_FOLLOW '..title(e)..' target dropped (back on the player tier)')end;L.catchAt=nil;L.planned=nil end
 end
 local hp;pcall(function()hp=api.realHp(e)end);hp=tonumber(hp);local mx=tonumber(e.hero and e.hero.stats and e.hero.stats.health)
 if hp and mx and mx>0 then
  if hp>mx*M.LADDER_AT then L.armed=true;L.due=nil
  elseif L.armed and hp>0 then L.armed=false
   if L.tid then L.due=true else flog(string.format('COMPANION_FOLLOW %s at 25 %%: already on the player tier (x%.4g vs player x%.4g) - no transformation',title(e),L.cur or 1,L.p or 1))end
  end
 end
 local function go(why,cancel)
  local id=L.tid;local full=M.refillOn()
  if cancel then
   if e.rushS and api.rush and api.rush.cancel then pcall(api.rush.cancel,e)end
   if e.skills and e.skills.state and e.skills.state~='idle'and api.skills and api.skills.cancel then pcall(api.skills.cancel,e)end
  end
  endGuard(e,a,s,'follow');endPursuit(e,a,s,nil);if s.charging then s.charging=nil;stopMontage(a,.1)end;s.counterAt=nil
  local ok,whyNot=api.transform(e,id,vt,full)
  L.catchAt=nil;L.due=nil;L.planned=nil
  if not ok then L.fails=(L.fails or 0)+1;L.lastAt=vt;flog('COMPANION_FOLLOW '..title(e)..' transform failed: '..tostring(whyNot));if L.fails>=3 then L.off=true;flog('COMPANION_FOLLOW '..title(e)..' off after 3 failed transformations')end;return false end
  L.fails=0;L.n=L.n+1;L.busy=id;L.busyAt=vt;L.lastAt=vt;L.full=full;e.senzuUsed=true -- a rival that transformed eats no senzu
  inv(a,s,true);cool(a,s,true);stopMove(a)
  local name=tostring(L.tTitle or id)
  M.toast((full and'RAKIP DONUSUMU: 'or'RAKIP YETISIYOR: ')..name..(full and' (tam can)'or''),'1,.6,.25',2.5)
  flog(string.format('COMPANION_FOLLOW %s transform %d -> %s x%.4g (%s; player %s x%.4g target power x%.4g, %.0f %% health, %s)',title(e),L.n,tostring(id),L.tm or 0,why,tostring(L.pn),L.p or 1,(L.p or 1)/(L.pBase or 1),(hp and mx and mx>0)and hp/mx*100 or -1,full and'full health'or'health % kept'))
  return true
 end
 if L.due then
  if not(hp and hp>0 and mx and hp<=mx*M.LADDER_AT)or not L.tid then L.due=nil
  elseif vt>=L.lastAt+M.FOLLOW_CD and not e.pendingForm then return go('25 % trigger',true)end
 end
 if L.catchAt and vt>=L.catchAt then
  if not L.tid then L.catchAt=nil
  elseif vt<L.lastAt+M.FOLLOW_CD then L.catchAt=L.lastAt+M.FOLLOW_CD
  elseif e.pendingForm then L.catchAt=vt+.3
  elseif followFree(e,a,s,vt,CM)then return go('follow',false)
  elseif(L.waits or 0)>=12 then return go('follow after waiting',true)
  else L.catchAt=vt+.3;L.waits=(L.waits or 0)+1 end
 end
 return false
end
local ladderTick=followTick
M.ladderTick=ladderTick
M.followTick=followTick
-- team (#7): melee token among the rivals near the player, every M.TEAM_GAP s
function M.teamTick(vt,pawn,api)
 if M.teamAt and vt<M.teamAt and vt>=M.teamAt-M.TEAM_GAP-1 then return end;M.teamAt=vt+M.TEAM_GAP
 local items={};local P=loc(pawn)
 for _,o in ipairs(enemies(api))do local A=loc(o.actor)
  if A and P and(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2<8000*8000 then local g;pcall(function()g=api.edgeGap(o,pawn)end);o.ai.gap=tonumber(g)or 0;items[#items+1]=o.ai
  else o.ai.role='solo'end
 end
 local sw=M.assignRoles(items,vt,M.prof(M.level()).slots)
 if sw>0 then M.sum.team=(M.sum.team or 0)+sw end
end
-- ---------------------------------------------------------------------------------------------------------------- job 1436b AI3
-- Claude 2026-11-12 job 1436b RIVAL_AI3 (user 14:05 + 14:07): Numpad 3 rival AI phase 3, only with RAKIP AI: AKILLI. Per ZORLUK below;
-- 0 = off at that difficulty (charge interrupt / guard break / feints / G read: only ZOR + EFSANE). All new strikes are the native
-- melee swing (forceMelee -> MeleeCharacter -> the native hit event -> applyHit = parity damage); signatures are the companion's own
-- beam (goku_companion_skills, x0.10 beam damage) or its DBSZ rush (goku_companion_rush, rush budget <= min(3 hits, 10 %)).
-- whiff = punish chance after a missed heavy / beam; sig / sigCD / save = signature chance per opening / cooldown / seconds a ready
-- signature is saved for an opening (random neutral beams / rushes held back); duo / duoCD = 2-rival launch + intercept; ci / ciCD =
-- charge interrupt; gb / gbN / gbCD = guard break chance after gbN blocked hits in 3 s / cooldown; feint / feintCD = fake beam charge
-- + dash in; delay / delayCD = delayed strike on the player's block start (parry bait); gRead / gReadCD = counter right after a G escape
M.P3={
 KOLAY ={whiff=.25,sig=.25,sigCD=26,save=6, duo=.30,duoCD=24,ci=0,  ciCD=0, gb=0, gbN=99,gbCD=0, feint=0,  feintCD=0, delay=0,  delayCD=0,gRead=0,  gReadCD=0},
 NORMAL={whiff=.45,sig=.40,sigCD=19,save=8, duo=.45,duoCD=18,ci=0,  ciCD=0, gb=0, gbN=99,gbCD=0, feint=0,  feintCD=0, delay=0,  delayCD=0,gRead=0,  gReadCD=0},
 ZOR   ={whiff=.70,sig=.60,sigCD=14,save=10,duo=.60,duoCD=13,ci=.35,ciCD=10,gb=.70,gbN=4, gbCD=12,feint=.22,feintCD=16,delay=.25,delayCD=9,gRead=.25,gReadCD=14},
 EFSANE={whiff=.85,sig=.75,sigCD=11,save=12,duo=.75,duoCD=10,ci=.60,ciCD=6, gb=.90,gbN=3, gbCD=8, feint=.32,feintCD=11,delay=.35,delayCD=6,gRead=.40,gReadCD=10},
}
M.MOOD={lowSelf=.35,lowSelfOff=.45,lowP=.30,lowPOff=.38};M.STARE=5;M.GB_WIN=3;M.SIG_KI=40;M.SLAM_R=1.6
M.SLAM_SW='Mods/GokuMod/companion_rivalslam.txt';M.SLAM_FILE='Mods/GokuKameMenu/rival_slam.txt'
function M.slamOn()return swOn(M.SLAM_SW)end
function M.prof3(name)return M.P3[name or'']or M.P3.NORMAL end
-- pure (tested): mood from the rival's / the player's health share with hysteresis -> 'normal' | 'cautious' | 'aggressive' | 'desperate'
function M.moodOf(rf,pf,prev)
 local Mo=M.MOOD;rf=tonumber(rf);pf=tonumber(pf)
 local selfLow=rf and(rf<Mo.lowSelf or((prev=='cautious'or prev=='desperate')and rf<Mo.lowSelfOff))or false
 local pLow=pf and pf>0 and(pf<Mo.lowP or((prev=='aggressive'or prev=='desperate')and pf<Mo.lowPOff))or false
 if pLow and selfLow then return'desperate'end;if pLow then return'aggressive'end;if selfLow then return'cautious'end;return'normal'
end
-- pure (tested): profile copy for a mood (base = M.P row incl. P2 fields)
function M.moodProf(base,mood)
 local o={};for k,v in pairs(base or{})do o[k]=v end
 if mood=='normal'or not base then return o end
 local function cap(x,m)return math.min(m or .95,x)end
 if mood=='cautious'or mood=='desperate'then local g=mood=='cautious'and 1 or .5
  o.meleeGuard=cap(o.meleeGuard+.15*g,.9);o.beamDodge=cap(o.beamDodge+.08*g,.8);o.beamGuard=cap(o.beamGuard+.10*g,.9);o.heavyVanish=cap((o.heavyVanish or 0)+.10*g,.8)end
 if mood=='cautious'then
  o.launch=(o.launch or 0)*.5;o.string={math.max(1,o.string[1]-1),math.max(1,o.string[2]-1)};o.pause={o.pause[1]*1.4,o.pause[2]*1.4}
  o.zone=cap(o.zone+.25,.8);o.dashEvery=o.dashEvery*1.5
 else -- aggressive / desperate: press, short pauses, longer strings, no zoning
  o.pause={o.pause[1]*.6,o.pause[2]*.6};o.string={o.string[1]+1,o.string[2]+1};o.zone=0;o.dashEvery=o.dashEvery*.7
  o.launch=cap((o.launch or 0)*1.3,.8);o.counter=cap(o.counter+.10)
 end
 return o
end
function M.mood3(P3,mood)
 local o={};for k,v in pairs(P3 or{})do o[k]=v end
 if mood=='aggressive'or mood=='desperate'then o.sig=math.min(.95,(o.sig or 0)+.2);o.sigCD=(o.sigCD or 20)*.7;o.whiff=math.min(.95,(o.whiff or 0)+.1)end
 return o
end
-- pure (tested): the opening a signature waits for. c = player state of this tick (think), s = rival state -> reason | nil
function M.opening(c,s,vt)
 if not(c and c.php and c.php>0)then return nil end
 if c.ragdoll then return'knockdown'end
 if c.pKind=='down'then return'knockdown'end
 if c.stunned then return'stun'end
 if c.pKind=='hit'then return'hitstun'end
 if s and s.p3open and vt<s.p3open.untilT and vt>=s.p3open.untilT-5 then return s.p3open.why end
 return nil
end
-- pure (tested): signature move for an opening -> 'beam' | 'away' (vanish away, then beam) | 'rush' | nil
function M.sigPick(gap,dist,ki,beamOk,rushOk,line)
 gap=tonumber(gap)or 0;dist=tonumber(dist)or gap;ki=tonumber(ki)or 0
 if beamOk and gap>=600 and dist<5000 and not line and ki>=M.SIG_KI then return'beam'end
 if rushOk and gap<=800 and ki>=M.KI_RUSH then return'rush'end
 if beamOk and gap<600 and ki>=M.SIG_KI+M.KI_VANISH then return'away'end
 return nil
end
-- pure (tested): guard break watch: list of blocked-hit times -> pruned list, true when n hits in the window
function M.gbCount(list,vt,n,win)local o={};for _,t in ipairs(list or{})do if vt-t<(win or M.GB_WIN)and t<=vt then o[#o+1]=t end end;return o,#o>=(n or 99)end
-- pure (tested): slam plan from the player point P, ground hit g (or nil), wall hit w (or nil), push dir d -> kind, launch vel, eta, point
function M.slamPlan(P,g,w,d)
 if g and P.Z-g.Z>230 then local h=P.Z-g.Z;return'ground',{X=d.X*300,Y=d.Y*300,Z=-2600},math.max(.08,math.min(1,h/2600)),g end
 if w then local dd=math.sqrt((w.X-P.X)^2+(w.Y-P.Y)^2);return'wall',{X=d.X*2600,Y=d.Y*2600,Z=150},math.max(.08,math.min(.6,dd/2600)),w end
 if g then return'ground',{X=d.X*400,Y=d.Y*400,Z=-600},.08,g end
 return nil
end
local p3N=0
local function p3log(s)if p3N<150 then p3N=p3N+1;pcall(logF,s)end end
M.p3log=p3log
local function s3()local t=M.p3sum;if not t then t={};M.p3sum=t end;return t end
local function add3(k)local t=s3();t[k]=(t[k]or 0)+1 end
M.add3=add3
local function trace(ctxA,from,to,ign)
 local lib=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');if not valid(lib)then return nil end
 local list={};for _,x in ipairs(ign or{})do if valid(x)then list[#list+1]=x end end
 local hit={};local col={R=0,G=0,B=0,A=0}
 local ok,yes=pcall(function()return lib:LineTraceSingle(ctxA,from,to,0,false,list,0,hit,true,col,col,0)end)
 if not(ok and yes)then return nil end
 local p=v3(hit.ImpactPoint);if not p then return nil end;return p,v3(hit.ImpactNormal)
end
M.trace=trace
-- slam the player into the ground / a wall (pursuit end, guard break); the impact (crater + impact FX of goku_cs_punch) is asked
-- through Mods/GokuKameMenu/rival_slam.txt when the player arrives; no damage of its own (pursuit budget / health guard)
function M.p3Slam(e,s,vt,pawn,owner,A,P,why)
 if M.curWeak then return false end -- job 1444 STUN_GUARD
 if not M.slamOn()then return false end
 local ign={pawn,owner};for _,o in ipairs(M.p3api and M.p3api.list and M.p3api.list()or{})do ign[#ign+1]=o.actor end
 local dx,dy=P.X-A.X,P.Y-A.Y;local l=math.sqrt(dx*dx+dy*dy);local d=l>1 and{X=dx/l,Y=dy/l}or{X=1,Y=0}
 local g=trace(pawn,{X=P.X,Y=P.Y,Z=P.Z},{X=P.X,Y=P.Y,Z=P.Z-4000},ign)
 local w,wn=nil,nil;if not(g and P.Z-g.Z>230)then w,wn=trace(pawn,{X=P.X,Y=P.Y,Z=P.Z},{X=P.X+d.X*900,Y=P.Y+d.Y*900,Z=P.Z},ign)end
 local kind,vel,eta,pt=M.slamPlan(P,g,w,d);if not kind then return false end
 local ok=launchKeep(pawn,vel);if not ok then return false end -- job 1484
 local n=kind=='wall'and(wn or{X=-d.X,Y=-d.Y,Z=0})or{X=0,Y=0,Z=1}
 M.p3slam={eta=vt+eta,pt=pt,n=n,r=M.SLAM_R*((s and s.lvl=='EFSANE')and 1.25 or 1),who=title(e),why=why,kind=kind}
 say(e,s and s.api,'heavy',vt,.8);add3('slam')
 p3log(string.format('COMPANION_AI3 %s slam (%s): player into the %s, impact in %.2f s at %.0f/%.0f/%.0f',title(e),tostring(why),kind,eta,pt.X,pt.Y,pt.Z))
 return true
end
-- applyHit hooks: a blocked hit (guard break watch) / the armed guard-breaking swing (true = the guard breaks, the hit lands)
-- Claude 2026-11-12 job 1438b CHARGE_BREAK (user 14:52): only the charge interrupt strike (#4 above, ZOR / EFSANE) of THIS rival that
--  really lands (applyHit 'hit' = not blocked / parried / vanished / immune) inside its window (dash in 2.5 s, teleport behind 2.0 s)
--  while the player still charges (player_beam.txt 'charge') breaks the charge: Mods/GokuKameMenu/beam_cancel.txt
--  'break <os.time> <os.clock> <who>', read by GokuKameMenu kamehameha_runtime. Every other hit keeps the 18.10 rule (no cancel).
M.BREAK_FILE='Mods/GokuKameMenu/beam_cancel.txt'
function M.p3ChargeBreak(e,vt)
 local s=e and e.ai;local w=s and s.p3ciHit;if not w then return false end
 s.p3ciHit=nil
 if not(type(vt)=='number'and vt<=w.untilT and vt>=w.untilT-10)then return false end
 local B=M.playerBeam();if not(B and B.phase=='charge')then return false end
 local ok=pcall(function()local f=io.open(M.BREAK_FILE,'w');if f then f:write(string.format('break %d %.3f %s',os.time(),os.clock(),title(e)));f:close()end end)
 add3('ciBreak');p3log(string.format('COMPANION_AI3 %s charge interrupt landed -> the player charge is broken (beam_cancel.txt)',title(e)))
 return ok
end
function M.p3Blocked(e,vt)
 local s=e and e.ai;if not(s and s.P3 and(s.P3.gb or 0)>0 and M.on())then return end
 local l,full=M.gbCount(s.p3blk,vt,s.P3.gbN);l[#l+1]=vt;s.p3blk=l;full=#l>=s.P3.gbN
 if full and not s.p3gb and vt>=(s.p3gbCD or 0)then s.p3gbCD=vt+s.P3.gbCD;s.p3blk={}
  if M.rnd()<s.P3.gb then s.p3gb={armUntil=vt+1.8};add3('gbArm');p3log(string.format('COMPANION_AI3 %s guard break armed (%d blocked hits in %.0f s, %s)',title(e),s.P3.gbN,M.GB_WIN,s.lvl))end
 end
end
function M.p3GBs(e,vt)local ok,r=pcall(M.p3GB,e,vt);return ok and r==true end
function M.p3GB(e,vt)
 local s=e and e.ai;local g=s and s.p3gb
 if g and g.swung and vt<g.armUntil and vt>=g.swung then s.p3gb=nil;s.p3gbHit=vt;add3('gb');return true end
 return false
end
-- G escape hook (gTick): on ZOR / EFSANE the attacker sometimes reads the G vanish and counters right after the player reappears
function M.p3GRead(o,s,vt,kind)
 local P3=s and(s.P3 or M.prof3(s.lvl));if not P3 or(P3.gRead or 0)<=0 or kind=='perfect'then return end
 if M.p3gCD and vt<M.p3gCD and vt>=M.p3gCD-60 then return end
 if M.rnd()>=P3.gRead then return end
 M.p3gCD=vt+P3.gReadCD;s.breakUntil=vt+.22;s.p3gc=vt+rr({.24,.34});add3('gRead')
 p3log(string.format('COMPANION_AI3 %s reads the G escape (%s) -> counter in %.2f s',title(o),s.lvl,s.p3gc-vt))
end
-- duo (2+ rivals): the launcher's pursuit gets a partner that teleports to the opposite side and lands one of the air hits; the
-- whole sequence stays inside the launcher's pursuit budget (same p.budget / health guard, p.per = budget / air hits)
function M.p3DuoStart(e,s,vt,api,pawn)
 local p=s.pursuit;local P3=s.P3;if not(p and P3 and(P3.duo or 0)>0)then return end
 if M.p3duoCD and vt<M.p3duoCD and vt>=M.p3duoCD-60 then return end
 local P=loc(pawn);if not P then return end
 local best,bd=nil,3500*3500
 for _,o in ipairs(enemies(api))do local x=o.ai
  if o~=e and x and not x.pursuit and not o.rushS and not o.pendingForm and(not o.skills or not o.skills.state or o.skills.state=='idle')and not x.guard
   and not(e.p3stare and not e.p3stare.done)and not(o.p3stare and not o.p3stare.done)and not(x.breakUntil and vt<x.breakUntil)then
   local Q=loc(o.actor);if Q then local d2=(Q.X-P.X)^2+(Q.Y-P.Y)^2+(Q.Z-P.Z)^2;if d2<bd then best,bd=o,d2 end end end
 end
 if not best then return end
 M.p3duoCD=vt+P3.duoCD
 if M.rnd()>=P3.duo then return end
 p.duo=best;p.max=math.min(4,p.max+1);p.per=math.min(p.hit or 0,(p.budget or 0)/math.max(1,p.max))
 best.ai.breakUntil=vt+3.6;best.ai.p3duoOf=e;add3('duo')
 do local g=M.pGuard;if g then g.ents=g.ents or{};g.names=g.names or{};g.ents[best]=true;g.names[fname(best.actor)or'?']=true end end -- 1434b guard: the partner's hits count as the pursuer's (one budget)
 p3log(string.format('COMPANION_AI3 duo: %s launches, %s intercepts (%d air hits share budget %.4g)',title(e),title(best),p.max,p.budget or 0))
end
function M.p3DuoStrike(e,a,s,p,vt,pawn,P,api)
 local o=p.duo;if not o then return false end
 if p.duoDone or p.hits~=1 then return false end
 if not(valid(o.actor)and o.ai)then p.duo=nil;return false end
 local ao=o.actor;local A=loc(a)or P;local dx,dy=P.X-A.X,P.Y-A.Y;local l=math.max(1,math.sqrt(dx*dx+dy*dy))
 local spot={X=P.X+dx/l*150,Y=P.Y+dy/l*150,Z=P.Z}
 if api.saneSpot and not api.saneSpot(spot,P)then p.duo=nil;return false end
 setMode(ao,5);stopMontage(ao,.05);stopMove(ao);pcall(function()ao:K2_SetActorLocation(spot,false,{},true)end);faceTo(ao,loc(ao),P);play(ao,'tele',1.4)
 local x=o.ai;x.iUntil=vt+.5;inv(ao,x,true);forceMelee(ao,x);x.pSkipUntil=vt+.6;x.breakUntil=vt+.45;x.p3duoOf=nil
 p.duoHit=o;p.duoDone=true;say(o,api,'heavy',vt,.6)
 p3log(string.format('COMPANION_AI3 duo: %s intercepts from the other side (air hit %d/%d)',title(o),p.hits+1,p.max))
 return true
end
-- per tick, once (any rival tick): signature beam charge shortened / held, duo partner release, slam impact request, 30 s summary
function M.p3World(vt,pawn,owner,api)
 if M.p3wVt==vt then return end;M.p3wVt=vt;M.p3api=api;M.p3pawn=pawn
 if not M.on()then return end
 local sk=package.loaded['goku_companion_skills'];local CH=(type(sk)=='table'and tonumber(sk.CHARGE))or 1.3
 for _,o in ipairs(enemies(api))do local x=o.ai;local g=x.p3sig
  if g and g.kind=='beam'and o.skills then local st=o.skills.state
   if st=='charge'and not g.short and vt-g.at<2 then g.short=true;o.skills.t=vt-math.max(0,CH-(g.lead or .35))
   elseif st=='fire'and not g.held then g.held=true;o.skills.burst=false -- a signature is a full held beam, not a 0.6 s burst
   elseif vt-g.at>8 then x.p3sig=nil end
  elseif g and vt-g.at>8 then x.p3sig=nil end
  if x.p3duoOf and not(x.p3duoOf.ai and x.p3duoOf.ai.pursuit)then x.p3duoOf=nil;if x.breakUntil and x.breakUntil>vt+.2 then x.breakUntil=vt+.2 end end
 end
 local q=M.p3slam
 if q then local P=loc(pawn);local near=P and(P.X-q.pt.X)^2+(P.Y-q.pt.Y)^2+(P.Z-q.pt.Z)^2<260*260
  if vt>=q.eta or near or vt<q.eta-5 then M.p3slam=nil
   pcall(function()local f=io.open(M.SLAM_FILE,'w');if f then f:write(string.format('slam %.3f %.1f %.1f %.1f %.3f %.3f %.3f %.2f',os.clock(),q.pt.X,q.pt.Y,q.pt.Z,q.n.X,q.n.Y,q.n.Z,q.r));f:close()end end)
   p3log(string.format('COMPANION_AI3 slam impact (%s, %s) -> crater request r=%.1f m',q.who,q.kind,q.r))
  end
 end
 if not M.p3sumAt then M.p3sumAt=vt elseif vt-M.p3sumAt>=30 or vt<M.p3sumAt then M.p3sumAt=vt;local t=M.p3sum;M.p3sum={}
  if t and next(t)then local function n(k)return t[k]or 0 end
   pcall(logF,string.format('COMPANION_AI3 30 s: stare %d (cut short %d), whiff seen %d / punished %d, signature %d (beam %d, away+beam %d, rush %d), interrupt %d, guard break %d (armed %d), feint beam %d / delay %d, duo %d, G read %d, slam %d, mood cautious %d / aggressive %d / desperate %d',
    n('stare'),n('stareCut'),n('whiffSeen'),n('whiff'),n('sig'),n('sigbeam'),n('sigaway'),n('sigrush'),n('ci'),n('gb'),n('gbArm'),n('feintB'),n('feintD'),n('duo'),n('gRead'),n('slam'),n('cautious'),n('aggressive'),n('desperate')))end
 end
end
-- start of think (after the ladder): mood -> s.Pf (mood copy of the ZORLUK profile), s.P3
function M.p3Mood(e,s,vt,owner,api)
 local hp;pcall(function()hp=api.realHp(e)end);hp=tonumber(hp);local mx=tonumber(e.hero and e.hero.stats and e.hero.stats.health)
 local php=tonumber(prop(owner,'HealthPlayer'));local pmx=tonumber(prop(owner,'HealthMaximumPlayer'))
 local rf=(hp and mx and mx>0)and hp/mx or nil;local pf=(php and pmx and pmx>0)and php/pmx or nil
 local m=M.moodOf(rf,pf,s.mood)
 if m~=s.mood then if s.mood~=nil or m~='normal'then add3(m);p3log(string.format('COMPANION_AI3 %s mood %s -> %s (own %.0f %%, player %.0f %%)',title(e),tostring(s.mood or'normal'),m,(rf or -.01)*100,(pf or -.01)*100))end
  s.mood=m;s.Lout=nil end
 local key=s.lvl..'/'..m;M.p3PC=M.p3PC or{}
 local c=M.p3PC[key];if not c then c={Pf=M.moodProf(M.prof(s.lvl),m),P3=M.mood3(M.prof3(s.lvl),m)};M.p3PC[key]=c end
 s.Pf=c.Pf;s.P3=c.P3
end
-- the beam charge clip of the companion's first beam kind (feint), else the power-up pose
local FAKE={Kamehameha='/Game/GokuForms/Animations/Kamehameha/ALS/A_0000_40_S_BST_a001_ry1_2CG1',FinalFlash='/Game/GokuBeamSpecials/Animations/ALS/A_0020_31_S_BST_a001_ry1_2CG1',
 GalickGun='/Game/GokuBeamSpecials/Animations/ALS/A_0020_60_S_BST_a001_ry1_2CG1',GiganticCannon='/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_2CG1',
 MouthBeam='/Game/GokuBeamSpecials/Animations/ALS/A_0555_S_BST_a002_ry2_2CG1',GogetaKamehameha='/Game/GokuFusionSkills/Animations/ALS/A_0110_S_BST_a001_ry1_2CG1',
 BigBang='/Game/GokuFusionSkills/Animations/ALS/A_0110_00_T_UDM_a001_ry1_ChargeHold',FinalKamehameha='/Game/GokuFusionSkills/Animations/ALS/A_0100_00_T_UDM_a001_ry1_ChargeHold',
 SpecialBeamCannon='/Game/GokuEnergySupers/Animations/ALS/A_0032_31_S_BST_a002_ry2_2CG1'}
local function fakeCharge(e,a,api)
 local k=e.skills and e.skills.kinds and e.skills.kinds[1];local p=k and FAKE[k];local inst=animInst(a)
 if p and inst then local o=StaticFindObject(p..'.'..p:match('[^/]+$'))
  if valid(o)then local slot='DefaultSlot';pcall(function()local n=api.skills.slot();if n then slot=n end end)
   if pcall(function()inst:PlaySlotAnimationAsDynamicMontage(o,FName(slot),.12,.15,1,1,-1,0)end)then return k end end end
 play(a,'power',1);return'power'
end
-- main phase 3 step (think, after the player state of this tick): nil = go on, 'hold' = hold this tick, table = this tick's plan
function M.p3Tick(e,a,s,vt,pawn,owner,api,CM,c)
 local P3=s.P3 or M.prof3(s.lvl);local Pf=s.Pf;local A,P,gap=c.A,c.P,c.gap
 -- D) stare-down: 5 s at the start of the fight (faces the player, aura burst / power-up pose, one line, taunt); the player's attack ends it
 local SD=e.p3stare
 if not SD then
  SD={t0=vt,untilT=vt+M.STARE,hp0=c.hp};e.p3stare=SD
  if not(c.php and c.php>0)or c.down then SD.done=true else
   stopMontage(a,.1);stopMove(a);faceTo(a,A,P);play(a,'power',1);cool(a,s,true);s.sayAt=nil;say(e,api,'laugh',vt,1);add3('stare')
   p3log(string.format('COMPANION_AI3 %s stare-down %.0f s (%s)',title(e),M.STARE,s.lvl))
   return'hold'
  end
 end
 if not SD.done then
  local hit=(c.hp and SD.hp0 and c.hp<SD.hp0)or #(s.taken or{})>0
  local atk=(c.pMelee and gap<1500)or c.B~=nil or c.blast~=nil or hit
  if atk or vt>=SD.untilT or vt<SD.t0 then SD.done=true;cool(a,s,false);s.tacticUntil=vt;stopMontage(a,.15)
   if atk then add3('stareCut');p3log(string.format('COMPANION_AI3 %s stare-down cut short after %.1f s: the player attacked first',title(e),vt-SD.t0))end
  else
   faceTo(a,A,P);stopMove(a);cool(a,s,true)
   if not SD.posed and vt-SD.t0>=1.8 then SD.posed=true;stopMontage(a,.3)end
   if not SD.taunt and vt-SD.t0>=2.6 then SD.taunt=true;pcall(function()a:SpawnSoundTaunt()end)end
   return'hold'
  end
 end
 -- 3) whiff watch (always): the player's heavy swing / beam that did not hit this rival
 if c.meleeStart and c.heavy and gap<650 then s.p3w={at=vt,hp0=c.hp,name=c.pName}end
 local w=s.p3w
 if w then
  if(c.hp and w.hp0 and c.hp<w.hp0)or s.guard then s.p3w=nil
  elseif(not c.pMelee and vt-w.at>.25)or vt-w.at>1.0 or vt<w.at then s.p3w=nil;add3('whiffSeen')
   s.p3open={why='whiff heavy',untilT=vt+.9}
   if M.rnd()<P3.whiff then s.p3punish={at=vt+rr({.05,.15}),why='heavy'}end
   p3log(string.format('COMPANION_AI3 %s: the player heavy %s missed%s',title(e),tostring(w.name),s.p3punish and' -> punish'or''))
  end
 end
 if c.B and c.B.phase=='fire'then local b=s.p3b
  if not b or b.key~=c.B.t then b={key=c.B.t,hp0=c.hp};s.p3b=b end
  if c.aimed then b.aimed=true end;if c.hp and b.hp0 and c.hp<b.hp0 then b.dmg=true end;if s.guard and s.guard.kind=='beam'then b.guard=true end
 elseif s.p3b then local b=s.p3b;s.p3b=nil
  if b.aimed and not b.dmg and not b.guard then add3('whiffSeen');s.p3open={why='whiff beam',untilT=vt+1.2}
   if M.rnd()<P3.whiff then s.p3punish={at=vt+rr({.1,.25}),why='beam'}end
   p3log(string.format('COMPANION_AI3 %s: the player beam missed%s',title(e),s.p3punish and' -> punish'or''))
  end
 end
 local pBlk=prop(owner,'Blocking')==true or prop(pawn,'Blockin')==true;local blkEdge=pBlk and not s.p3pBlk;s.p3pBlk=pBlk
 if s.guard or s.charging or s.pursuit then return nil end
 -- B) G read counter
 if s.p3gc and vt>=s.p3gc then s.p3gc=nil;s.breakUntil=nil;faceTo(a,A,P)
  if gap<=350 then forceMelee(a,s)else vanish(e,a,s,vt,pawn,api,'behind',true)end
  M.toast('RAKIP OKUDU!','1,.45,.35',1.4);say(e,api,'laugh',vt,.6);p3log('COMPANION_AI3 '..title(e)..' G read counter');return'hold'
 end
 if s.breakUntil and vt<s.breakUntil then return nil end
 if s.launchReq then return nil end -- the 1422b combo launch / pursuit goes first
 -- 5) guard break: the armed swing landed -> launcher (+ slam), health guard for the landing
 if s.p3gbHit and vt-s.p3gbHit<.5 and vt>=s.p3gbHit then local t=s.p3gbHit;s.p3gbHit=nil
  launchPlayer(pawn,A,P,true);M.toast('GARD KIRILDI!','1,.5,.2',1.6);say(e,api,'heavy',vt,1)
  local sl=M.slamOn();local php=tonumber(prop(owner,'HealthPlayer'))
  if php and php>0 and not M.pGuard then M.pGuard={floor=php,t0=vt,hardT=vt+(sl and 2.5 or 1.2),untilT=vt+(sl and 2.2 or 1.0),saved=0,n=0,who=title(e),ents={[e]=true},names={[fname(a)or'?']=true},last=php,pend=0,own=0}end -- landing: no damage on top of the parity hit (1434b: booked as this rival's)
  s.p3open={why='guard break',untilT=vt+2.0};if sl then s.p3slamAt=vt+.45 end
  p3log(string.format('COMPANION_AI3 %s GUARD BREAK -> launcher%s',title(e),s.p3slamAt and' + slam'or''));return'hold'
 end
 if s.p3slamAt and vt>=s.p3slamAt then s.p3slamAt=nil;pcall(M.p3Slam,e,s,vt,pawn,owner,A,P,'guard break');return'hold'end
 -- 3) whiff punish
 if s.p3punish and vt>=s.p3punish.at then local x=s.p3punish;s.p3punish=nil
  if not c.down and c.php and c.php>0 then faceTo(a,A,P);add3('whiff')
   if gap<=320 then forceMelee(a,s)elseif gap<=2500 and s.ki>=M.KI_VANISH then vanish(e,a,s,vt,pawn,api,'behind',true)else pcall(api.dashTo,e,pawn,vt,{dashD=200,dashEvery=0})end
   p3log(string.format('COMPANION_AI3 %s whiff punish (%s, gap %.1f m)',title(e),x.why,gap/100));s.strBase=nil;s.pauseUntil=nil;return'hold'
  end
 end
 -- 7) signature at an opening (knock-down / stun / hit stun / whiff / guard break), not in a pursuit's no-finisher time, not while the
 --  pursuit health guard runs (1425c caps); one roll per opening
 local why=M.opening({php=c.php,pKind=c.pKind,ragdoll=prop(owner,'PlayerRagdoll?')==true,stunned=prop(owner,'Stunned')==true},s,vt)
 if not why then s.p3lastOpen=nil
 elseif why~=s.p3lastOpen then -- gates closed = wait (no roll used); one roll per opening
  local noFin=s.pSkipUntil and vt<s.pSkipUntil-.35+M.P_NO_FIN and vt>=s.pSkipUntil-2
  local pur=s.launchReq or(c.pKind=='down'and s.lastHitAt and vt-s.lastHitAt<.5 and vt>=s.lastHitAt and vt>=(s.pursuitCD or 0)) -- the combo launch / pursuit goes first
  if not pur and vt>=(s.sigCD or 0)and not M.pGuard and not noFin and not e.rushS and not(s.p3sig and vt-s.p3sig.at<3)then
   local beamOk=e.skills and(e.skills.state or'idle')=='idle'and api.skills and api.skills.force and true or false
   local other=false;if s.role=='ranged'then for _,o in ipairs(api.list and api.list()or{})do if o~=e and(not o.friend or o.spar)and o.skills and o.skills.state and o.skills.state~='idle'then other=true end end end
   local own=why=='hitstun'and s.lastHitAt and vt-s.lastHitAt<.8 and vt>=s.lastHitAt -- hit stun from its own string: the string / pursuit goes on
   local kind=not own and M.sigPick(gap,c.dist,s.ki,beamOk and not other,s.role~='ranged'and api.rush~=nil,allyInLine(e,A,P,api))or nil
   if kind=='away'and why=='hitstun'then kind=nil end
   if kind then s.p3lastOpen=why end
   if kind and M.rnd()<P3.sig then s.sigCD=vt+P3.sigCD;add3('sig');add3('sig'..kind)
    p3log(string.format('COMPANION_AI3 %s signature %s on %s (gap %.1f m, ki %.0f, player %.0f %%)',title(e),kind,why,gap/100,s.ki,(c.pmx and c.pmx>0)and c.php/c.pmx*100 or -1))
    if kind=='away'then if not vanish(e,a,s,vt,pawn,api,'away',false)then return nil end;kind='beam'end
    if kind=='beam'then pcall(api.skills.force,e,vt);s.p3sig={at=vt,kind='beam',lead=(why=='knockdown'or why=='stun')and .6 or .35}
     say(e,api,'beamCharge',vt,.5);return{L=c.Lp,dil=Pf.dil,noMelee=true,noDash=true,noRush=true,noBeam=false}end
    e.rushNext=vt;s.p3sig={at=vt,kind='rush'};return{L=c.Lp,dil=Pf.dil,noMelee=true,noDash=true,noRush=false,noBeam=true}
   end
  end
 end
 if c.down then return nil end
 -- 4) charge interrupt (ZOR / EFSANE): the player charges a beam -> dash in (close) or teleport behind (far) + strike
 if(P3.ci or 0)>0 and c.B and c.B.phase=='charge'and s.role~='ranged'then
  if s.p3ciKey~=c.B.t then s.p3ciKey=c.B.t;s.p3ciAt=vt+rr(Pf.react);s.p3ciRolled=false end
  if not s.p3ciRolled and vt>=s.p3ciAt then s.p3ciRolled=true
   if vt>=(s.p3ciCD or 0)and s.ki>=M.KI_VANISH and M.rnd()<P3.ci then s.p3ciCD=vt+P3.ciCD;add3('ci')
    if gap<=1200 then pcall(api.dashTo,e,pawn,vt,{dashD=150,dashEvery=0});s.interruptUntil=vt+1.5;s.p3ciRun={untilT=vt+1.5};s.p3ciHit={untilT=vt+2.5} -- job 1438b CHARGE_BREAK window
     p3log(string.format('COMPANION_AI3 %s charge interrupt: dash in (%.1f m)',title(e),gap/100))
    elseif gap<=6000 and vanish(e,a,s,vt,pawn,api,'behind',true)then s.p3ciHit={untilT=vt+2.0};p3log(string.format('COMPANION_AI3 %s charge interrupt: behind the player (%.1f m)',title(e),gap/100));return'hold'end -- job 1438b window
   end
  end
 end
 if s.p3ciRun then if vt>=s.p3ciRun.untilT then s.p3ciRun=nil elseif gap<=320 then s.p3ciRun=nil;faceTo(a,A,P);forceMelee(a,s);return'hold'end end
 -- 5) guard break swing (armed by M.p3Blocked)
 local g=s.p3gb
 if g then
  if vt>=g.armUntil or vt<g.armUntil-10 then s.p3gb=nil
  elseif not g.swung then
   if gap<=300 then g.swung=vt;g.armUntil=vt+.9;faceTo(a,A,P);stopMontage(a,.05);forceMelee(a,s);say(e,api,'heavy',vt,.8);return'hold'
   else pcall(api.dashTo,e,pawn,vt,{dashD=150,dashEvery=0})end
  end
 end
 -- 6) feints (ZOR / EFSANE, rare): fake beam charge -> dash in, delayed strike on the player's block start
 local f=s.p3f
 if f then
  if vt<f.goAt and vt>=f.goAt-5 then faceTo(a,A,P);stopMove(a);cool(a,s,true)
   if f.kind=='delay'and gap<350 then local l=math.max(1,math.sqrt(c.dx*c.dx+c.dy*c.dy));pcall(function()a:AddMovementInput({X=-c.dx/l,Y=-c.dy/l,Z=0},.4,false)end)end
   return'hold'end
  s.p3f=nil;cool(a,s,false)
  if f.kind=='beam'then stopMontage(a,.05);pcall(api.dashTo,e,pawn,vt,{dashD=150,dashEvery=0});s.interruptUntil=vt+1.2;s.p3ciRun={untilT=vt+1.2}
   p3log('COMPANION_AI3 '..title(e)..' feint: fake beam -> dash in')
  else faceTo(a,A,P);forceMelee(a,s);p3log('COMPANION_AI3 '..title(e)..' feint: delayed strike');return'hold'end
 elseif(P3.feint or 0)>0 and s.role~='ranged'and not c.B then
  if blkEdge and gap<=350 and vt>=(s.p3dCD or 0)and M.rnd()<P3.delay then s.p3dCD=vt+P3.delayCD;s.p3f={kind='delay',goAt=vt+rr({.4,.6})};stopMontage(a,.05);cool(a,s,true);add3('feintD');return'hold'end
  if gap>=700 and gap<=2200 and s.ki>=20 and vt>=(s.p3fCD or 0)and vt>=(s.p3fRoll or 0)and s.tactic~='charge'then s.p3fRoll=vt+1
   if M.rnd()<P3.feint then s.p3fCD=vt+P3.feintCD;stopMove(a);local k=fakeCharge(e,a,api);s.p3f={kind='beam',goAt=vt+rr({.55,.85})};cool(a,s,true);say(e,api,'beamCharge',vt,.7);add3('feintB')
    p3log(string.format('COMPANION_AI3 %s feint: fake %s charge (%.1f m)',title(e),tostring(k),gap/100));return'hold'end
  end
 end
 -- 2) HP strategy: cautious = retreat + ki charge at a safe distance; aggressive = press
 if vt>=(s.tacticUntil or 0)then
  if s.mood=='cautious'and s.ki<60 then s.tactic=gap>700 and'charge'or'retreat';s.tacticUntil=vt+2.5+M.rnd()*1.5
  elseif s.mood=='aggressive'or s.mood=='desperate'then s.tactic='press';s.tacticUntil=vt+2+M.rnd()end
 end
 return nil
end
-- end of think: mood commits + signature saving (a ready signature waits up to P3.save s for an opening: neutral beams / rushes held)
function M.p3Plan(e,s,vt,plan,gap)
 if type(plan)~='table'then return end
 local P3=s.P3 or M.prof3(s.lvl)
 if s.mood=='cautious'then plan.noRush=true;if gap>1800 then plan.noDash=true end end
 local ready=s.role~='ranged'and not plan.finisher and e.skills and(e.skills.state or'idle')=='idle'and not e.rushS and s.ki>=M.SIG_KI and vt>=(s.sigCD or 0)
 if ready then s.p3saveAt=s.p3saveAt or vt;if vt-s.p3saveAt<(P3.save or 0)and vt>=s.p3saveAt then plan.noBeam=true;if s.mood~='aggressive'and s.mood~='desperate'then plan.noRush=true end end
 else s.p3saveAt=nil end
end
-- ---------------------------------------------------------------------------------------------------------------- job 1480 ALTAI
-- Claude 2026-11-14 job 1480 ALTAI (user: Numpad 3 panel YAPAY ZEKA: STANDART / ALTERNATIF AI, Mods/GokuMod/companion_altai.txt =
--  standard (default, no file) | alt). ALTERNATIF AI = Ayazum's (Mirror World War, Dajir_Character PlayerAI()) combat mechanics rebuilt in
--  our own Lua (the game's Dajir AI is not used, EnemyType stays 'melee', no game-native form ever - only our hero forms through the
--  rival follow / ladder, RAKIP DONUSUMU / RAKIP TAKIBI unchanged): every turn ONE move is drawn from a weighted pool and sets its own
--  cooldown before the next decision (light ~2.3 s ... heavy beam ~8.5 s, x the ZORLUK tempo): teleport chain melee (warp out, slide in
--  behind the player, combo, warp out), teleport strike, plain melee string, ki volley (3-4 short bursts of the hero's own ki beam),
--  energy bomb (power-up pose + one burst of the signature beam), homing ki (side warp + burst), full signature beam, ultimate, power up
--  (ki charge) and rush. Block + instant counter as ONE action (~30 % x ZORLUK while the player swings in reach: no damage while blocking,
--  a hit on the block pushes the player back, the counter comes at once), evasive flight dodge (Ayazum DodgeChance, +-10 m / +5 m up),
--  and every turn starts with a reset of a stuck Invincible / Cooldown? / movement mode / gravity. RAKIP ISIN / RAKIP RUSH (off = those
--  moves leave the pool), GUC DENGESI, STUN / knockback rules, damage reduction, ZORLUK (AI only), friendly fire, team roles and every
--  safety net stay (they run before / around this code). Own log budget: COMPANION_ALTAI.
M.ALT_FILE='Mods/GokuMod/companion_altai.txt';M.ALT_LOG=200;M.ALT_BLOCK=.30;M.ALT_GUARD=.7;M.ALT_GUARD_CD=3;M.ALT_DODGE_CD=3
M.ALT_MOVES={ -- weight, cooldown s from the move start (Ayazum BlendTime), gates
 {id='chain',w=3,cd=3.5,melee=true},{id='strike',w=2,cd=2.3,melee=true},{id='press',w=2,cd=3.0,melee=true},
 {id='volley',w=1.5,cd=8.5,beam=true,ki=20},{id='bomb',w=1,cd=2.3,beam=true,ki=20},{id='homing',w=1,cd=4.0,beam=true,ki=20},
 {id='beam',w=1,cd=4.1,beam=true,ki=30},{id='ult',w=.8,cd=6.0,beam=true,ki=40},{id='powerup',w=1,cd=6.5},
 {id='rush',w=.8,cd=4.0,rush=true,melee=true,ki=25}}
function M.parseAlt(v)v=tostring(v or''):lower();return(v:find('alt',1,true)or v:find('alternatif',1,true))~=nil end
local altAt,altV=-1e9,false
function M.altOn()if _G.GokuCompanionAIOff==true then return false end;local now=os.clock();if now-altAt<1 and now>=altAt then return altV end;altAt=now
 local v;pcall(function()local f=io.open(M.ALT_FILE,'r');if f then v=f:read('*l');f:close()end end);altV=M.parseAlt(v);return altV end
function M.active()return M.on()or M.altOn()end
local altN=0
local function alog(s)if altN<M.ALT_LOG then altN=altN+1;pcall(logF,s);if altN==M.ALT_LOG then pcall(logF,'COMPANION_ALTAI: further lines not logged this session')end end end
M.alog=alog
-- pure helpers (mock tested)
function M.altCdK(Pf)return math.max(.6,math.min(1.5,(tonumber(Pf and Pf.dashEvery)or 1.6)/1.6))end
function M.altBlockP(Pf)return math.max(.12,math.min(.35,M.ALT_BLOCK*(tonumber(Pf and Pf.meleeGuard)or .18)/.18))end
function M.altDodgeP(Pf)return math.max(.10,math.min(.45,(tonumber(Pf and Pf.beamDodge)or .2)+.05))end
-- c: beamOk, rushOk, meleeOk, ki, hasSkills, line (ally in the beam line)
function M.altPool(c)local out={}
 for _,m in ipairs(M.ALT_MOVES)do local okM=true
  if m.beam and not(c.beamOk and c.hasSkills and not c.line)then okM=false end
  if m.rush and not c.rushOk then okM=false end
  if m.melee and not c.meleeOk then okM=false end
  if m.ki and(tonumber(c.ki)or 0)<m.ki then okM=false end
  if m.id=='powerup'and(tonumber(c.ki)or 0)>=95 then okM=false end
  if okM then local w=m.w;if m.id=='powerup'and(tonumber(c.ki)or 0)<40 then w=w*3 end;out[#out+1]={id=m.id,w=w,cd=m.cd}end
 end
 return out end
function M.altPick(pool,r)local tot=0;for _,m in ipairs(pool)do tot=tot+m.w end;if tot<=0 then return nil end
 local x=(r or M.rnd())*tot;for _,m in ipairs(pool)do x=x-m.w;if x<0 then return m end end;return pool[#pool]end
-- the hero's own signature / ki kinds (goku_companion_skills kinds = the player's equipped slots mapped to this family):
-- ult = the STRONG one (Final Flash / Big Bang / Final Kamehameha) else the first; ki = the other one (Galick Gun / Mouth Beam / Gogeta
-- Kamehameha), never Special Beam Cannon (it pierces every reduction), else the ult kind
M.ALT_STRONG={FinalFlash=true,BigBang=true,FinalKamehameha=true}
function M.altKinds(kinds)kinds=type(kinds)=='table'and kinds or{};local ult,ki
 for _,k in ipairs(kinds)do if M.ALT_STRONG[k]then ult=k;break end end;ult=ult or kinds[1]
 for _,k in ipairs(kinds)do if k~=ult and k~='SpecialBeamCannon'then ki=k;break end end
 if not ki and ult~='SpecialBeamCannon'then ki=ult end;if not ki then for _,k in ipairs(kinds)do if k~='SpecialBeamCannon'then ki=k;break end end end
 return ult,ki or ult end
local function altBeamOk()if okD and type(Diff)=='table'and Diff.enemyBeam then local ok,on=pcall(Diff.enemyBeam);if ok and on==false then return false end end;return true end
local function altRushOk()if okD and type(Diff)=='table'and Diff.enemyRush then local ok,on=pcall(Diff.enemyRush);if ok and on==false then return false end end;return true end
function M.altReset(e,a,s,why)local t=s and s.alt;if not t then return end
 if t.guard or t.power or t.dodge then stopMontage(a,.15)end
 if t.dodge and s.flying and not t.keepFly then local c=cmOf(a);if c then pcall(function()c:SetMovementMode(3,0)end)end;set(a,'Flying?',false);s.flying=false end
 inv(a,s,false);cool(a,s,false);if e.skills then e.skills.wantBurst=nil;e.skills.wantKind=nil end
 s.alt=nil;if why then alog(string.format('COMPANION_ALTAI %s off (%s)',title(e),why))end end
-- every turn: nothing stays stuck (Ayazum: Invincible=false, SetBossNormal, StopMovement at each PlayerAI() call)
local function altClean(e,a,s,CM)local fixed={}
 if not s.iUntil and not e.friend and prop(a,'Invincible')==true then set(a,'Invincible',false);s.invSet=false;fixed[#fixed+1]='invincible'end
 if prop(a,'Cooldown?')==true and not s.cdSet then set(a,'Cooldown?',false);fixed[#fixed+1]='cooldown'end -- job 1481: our own pause is no stuck state
 local c=cmOf(a);if c then local m=tonumber(prop(c,'MovementMode'))
  if m==0 then pcall(function()c:SetMovementMode(s.flying and 5 or 3,0)end);fixed[#fixed+1]='movement none'end
  local g=tonumber(prop(c,'GravityScale'));if g and g<=0 and not s.flying then set(c,'GravityScale',1);fixed[#fixed+1]='gravity'end end
 local d=tonumber(prop(a,'CustomTimeDilation'));if d and d<.05 then set(a,'CustomTimeDilation',1);fixed[#fixed+1]='time'end
 if CM and CM.meleeOnly then pcall(CM.meleeOnly,a)end -- the native attack set stays 'melee' (no Dajir PlayerAI() / native forms)
 if #fixed>0 then alog(string.format('COMPANION_ALTAI %s turn reset: %s',title(e),table.concat(fixed,', ')))end end
-- flight / ground positioning while a move runs (want = distance kept to the player)
local function altPos(e,a,s,vt,c,want,api)
 local cm=cmOf(a);if not cm then return end;local mode=prop(cm,'MovementMode')
 if api.lastPFly==true then
  if mode~=5 then pcall(function()cm:SetMovementMode(5,0)end);set(a,'Flying?',true);s.flying=true end
  local A,P=c.A,c.P;local l=math.max(1,c.dist);local T={X=P.X-c.dx/l*want,Y=P.Y-c.dy/l*want,Z=P.Z}
  local mx,my,mz=T.X-A.X,T.Y-A.Y,T.Z-A.Z;local ml=math.sqrt(mx*mx+my*my+mz*mz)
  if ml>60 then local sp=math.min(3500,ml*3);pcall(function()cm:SetPropertyValue('Velocity',{X=mx/ml*sp,Y=my/ml*sp,Z=mz/ml*sp})end)end
 elseif s.flying or(mode==5 and not e.fbOn)then pcall(function()cm:SetMovementMode(3,0)end);set(a,'Flying?',false);s.flying=false end
end
local function shot(e,s,t,vt,api,burst,kind)
 local k=e.skills;if not(k and api.skills and api.skills.force)then return false end
 if k.state~='idle'then return false end
 k.wantBurst=burst;k.wantKind=kind;t.fAt=vt;t.lastUse0=k.lastUse;pcall(api.skills.force,e,vt);return true end
local function shotStarted(e,t)local k=e.skills;return k and k.lastUse~=nil and k.lastUse~=t.lastUse0 and t.fAt~=nil and k.lastUse>=t.fAt end
function M.altTick(e,a,s,vt,pawn,owner,api,CM,c)
 if s.guard then endGuard(e,a,s,'alt')end;if s.charging then s.charging=nil;stopMontage(a,.2);cool(a,s,false)end -- classic states never run under ALTERNATIF AI
 local Pf=s.Pf;local t=s.alt;if not t then t={next=vt+.4,guardCD=0,dodgeCD=0};s.alt=t;alog(string.format('COMPANION_ALTAI %s on (Ayazum style, %s)',title(e),tostring(s.lvl)))end
 local A,P,gap,Lp=c.A,c.P,c.gap,c.Lp;local dt=math.max(0,math.min(.25,vt-(t.tAt or vt)));t.tAt=vt
 -- pursuit after our combo launch (the existing pursuit move, its damage budget / health guard)
 if s.launchReq then local q=s.launchReq;s.launchReq=nil
  if vt-q<.5 and vt>=q and not s.pursuit and s.role~='ranged'and t.melee then launchPlayer(pawn,A,P,true);M.sum.launch=(M.sum.launch or 0)+1;startPursuit(e,a,s,vt,'launch',api,owner)
   alog(string.format('COMPANION_ALTAI %s combo launch -> pursuit',title(e)));return'hold'end end
 -- the player is down / stunned: never pressed (classic rule)
 if c.down then if t.guard then t.guard=nil;inv(a,s,false);stopMontage(a,.15)end;t.act=nil;cool(a,s,true)
  if gap<350 then pcall(function()a:AddMovementInput({X=-c.dx/math.max(1,c.dist),Y=-c.dy/math.max(1,c.dist),Z=0},.6,false)end)end
  return{noBeam=true,noRush=true,noDash=true,noMelee=true,dil=1,L=Lp}end
 -- 1) block + instant counter (one action)
 if t.guard then local g=t.guard;inv(a,s,true);cool(a,s,true);faceTo(a,A,P);if not montage(a)then play(a,'block',1)end
  local hitOn=c.pMelee and gap<350 and vt-g.at>.15
  if hitOn or vt>=g.untilT then t.guard=nil;stopMontage(a,.05);cool(a,s,false)
   if hitOn then pcall(function()a:PushBackPlayer(-400)end);g.blocked=true;M.sum.blocked=(M.sum.blocked or 0)+1 end
   s.iUntil=vt+.25;faceTo(a,A,P);forceMelee(a,s);M.sum.counter=M.sum.counter+1;t.melee=true;t.act={id='counter',t0=vt,untilT=vt+1.0}
   alog(string.format('COMPANION_ALTAI %s block -> counter (%s, gap %.0f)',title(e),hitOn and'hit on the block: 0 damage, player pushed back'or'no hit',gap))
  end;return'hold'end
 local busyAct=t.act and(t.act.id=='volley'or t.act.id=='beam'or t.act.id=='ult')and t.fAt and not shotStarted(e,t)
 if c.meleeStart and gap<450 and vt>=t.guardCD and not t.dodge and not busyAct and M.rnd()<M.altBlockP(Pf)then
  t.guardCD=vt+M.ALT_GUARD_CD;t.guard={at=vt,untilT=vt+M.ALT_GUARD};t.act=nil;t.power=nil;stopMontage(a,.05);stopMove(a);inv(a,s,true);cool(a,s,true);play(a,'block',1);faceTo(a,A,P)
  M.sum.guardM=M.sum.guardM+1;say(e,s.api,'block',vt,.45);alog(string.format('COMPANION_ALTAI %s blocks (player melee, %.0f %%)',title(e),M.altBlockP(Pf)*100));return'hold'end
 -- 2) evasive flight dodge (Ayazum DodgeChance)
 if t.dodge then local d=t.dodge;local cm=cmOf(a);local mx,my,mz=d.T.X-A.X,d.T.Y-A.Y,d.T.Z-A.Z;local ml=math.sqrt(mx*mx+my*my+mz*mz)
  if ml<150 or vt>=d.untilT then t.dodge=nil;if cm then pcall(function()cm:StopMovementImmediately()end)end
   if api.lastPFly~=true and cm then pcall(function()cm:SetMovementMode(3,0)end);set(a,'Flying?',false);s.flying=false end;faceTo(a,loc(a),P)
  elseif cm then local sp=math.min(4000,ml*5);pcall(function()cm:SetPropertyValue('Velocity',{X=mx/ml*sp,Y=my/ml*sp,Z=mz/ml*sp})end)end
  return'hold'end
 local threat=(c.B and c.aimed and c.B.phase=='fire')or c.blast or(c.meleeStart and gap<600)
 if threat and vt>=t.dodgeCD and not busyAct and M.rnd()<M.altDodgeP(Pf)then t.dodgeCD=vt+M.ALT_DODGE_CD
  local sx,sy=M.rnd()<.5 and 1 or-1,M.rnd()<.5 and 1 or-1;local T={X=P.X+1000*sx,Y=P.Y+1000*sy,Z=P.Z+500}
  if not api.saneSpot or api.saneSpot(T,P)then local cm=cmOf(a)
   if cm then t.act=nil;t.power=nil;stopMontage(a,.05);pcall(function()cm:SetMovementMode(5,0)end);set(a,'Flying?',true);s.flying=true;s.iUntil=vt+.3;inv(a,s,true)
    t.dodge={T=T,untilT=vt+.9};M.sum.dodge=M.sum.dodge+1;say(e,api,'dodge',vt,.4)
    alog(string.format('COMPANION_ALTAI %s flight dodge (%s)',title(e),c.blast and'ki blast'or(c.B and'beam'or'melee')));return'hold'end end end
 -- 3) the running move
 local ac=t.act;local plan={L=Lp,dil=Pf.dil,noBeam=true,noRush=true}
 if ac then local id=ac.id
  if id=='chain'then
   if ac.step==1 and vt>=ac.t0+.2 then ac.step=2;if vanish(e,a,s,vt,pawn,api,'behind',true)then ac.inAt=vt else ac.inAt=vt;ac.dash=true end;ac.untilT=vt+1.6 end
   if ac.step==2 and vt>=ac.untilT then ac.step=3;vanish(e,a,s,vt,pawn,api,'away',false);t.act=nil;t.melee=nil;return'hold'end
   if ac.step==1 then return'hold'end;t.melee=true;cool(a,s,false);altPos(e,a,s,vt,c,230,api);return plan
  elseif id=='strike'or id=='press'or id=='counter'then
   if vt>=ac.untilT then t.act=nil;t.melee=nil else t.melee=true;cool(a,s,false);altPos(e,a,s,vt,c,230,api);return plan end
  elseif id=='rush'then
   if e.rushS then ac.started=true end
   if ac.started or vt>=ac.untilT then t.act=nil;t.melee=nil else plan.noRush=false;e.rushNext=math.min(e.rushNext or vt,vt);return plan end
  elseif id=='powerup'then
   s.ki=math.min(100,s.ki+(Pf.chargeRate or 35)*dt);faceTo(a,A,P);cool(a,s,true)
   if gap<400 or #s.taken>0 or s.ki>=100 or vt>=ac.untilT then t.act=nil;t.power=nil;stopMontage(a,.2);cool(a,s,false);alog(string.format('COMPANION_ALTAI %s power up end (ki %.0f)',title(e),s.ki))
   else if not montage(a)then play(a,'power',1)end;return'hold'end
  elseif id=='bomb'and ac.step==1 then
   faceTo(a,A,P);cool(a,s,true);if not montage(a)then play(a,'power',1.3)end
   if vt>=ac.t0+.6 then ac.step=2;t.power=nil;stopMontage(a,.1);cool(a,s,false);shot(e,s,t,vt,api,true,ac.ult)end;return'hold'
  elseif id=='homing'and ac.step==1 then
   ac.step=2;vanish(e,a,s,vt,pawn,api,'side',false);shot(e,s,t,vt,api,true,ac.ki);return'hold'
  else -- volley / bomb / homing / beam / ult: shots through goku_companion_skills (RAKIP ISIN gate, damage route, DR, friendly fire)
   if not altBeamOk()then t.act=nil;alog(string.format('COMPANION_ALTAI %s %s dropped (RAKIP ISIN: KAPALI)',title(e),id))
   elseif t.fAt and shotStarted(e,t)then ac.n=(ac.n or 0)+1;t.fAt=nil
    if id=='volley'and ac.n<ac.max then ac.gapUntil=vt+.15 else t.act=nil end
   elseif t.fAt and vt-t.fAt>1.5 then alog(string.format('COMPANION_ALTAI %s %s: the skill did not start (range / busy) - next turn',title(e),id));t.fAt=nil;t.act=nil
   elseif not t.fAt and(not ac.gapUntil or vt>=ac.gapUntil)then
    if id=='volley'then shot(e,s,t,vt,api,true,ac.ki)elseif id=='beam'then shot(e,s,t,vt,api,false,nil)elseif id=='ult'then shot(e,s,t,vt,api,false,ac.ult)else t.act=nil end end
   if t.act then plan.noBeam=false;plan.noMelee=true;plan.noDash=true;cool(a,s,true);altPos(e,a,s,vt,c,1200,api);faceTo(a,A,P);return plan end
  end
 end
 -- 4) decision
 if t.act==nil and vt>=t.next then
  cool(a,s,false);altClean(e,a,s,CM);pcall(M.muteNative,e,a) -- job 1497 NATIVE_VOICE
  local kinds=e.skills and e.skills.kinds;local ult,ki=M.altKinds(kinds)
  local pool=M.altPool({beamOk=altBeamOk(),rushOk=altRushOk(),meleeOk=s.role~='ranged',ki=s.ki,hasSkills=api.skills~=nil and e.skills~=nil and ult~=nil,line=allyInLine(e,A,P,api)})
  local m=M.altPick(pool);if not m then t.next=vt+1;return plan end
  local k=M.altCdK(Pf);local id=m.id;t.next=vt+m.cd*k;t.melee=nil
  local ac2={id=id,t0=vt,step=1,ult=ult,ki=ki}
  if id=='chain'then if vanish(e,a,s,vt,pawn,api,'away',false)then ac2.step=1 else ac2.step=2;ac2.inAt=vt;vanish(e,a,s,vt,pawn,api,'behind',true);ac2.untilT=vt+1.6 end
  elseif id=='strike'then if not vanish(e,a,s,vt,pawn,api,'behind',true)then ac2.dash=true end;ac2.untilT=vt+1.0
  elseif id=='press'then ac2.untilT=vt+2.3
  elseif id=='rush'then ac2.untilT=vt+1.5;e.rushNext=vt
  elseif id=='powerup'then ac2.untilT=vt+rr({1.2,2.2});t.power=true;stopMove(a);stopMontage(a,.1);play(a,'power',1);M.sum.charge=M.sum.charge+1;say(e,api,'ki',vt,.8) -- job 1497: the hero's own line
  elseif id=='bomb'then t.power=true;stopMove(a);stopMontage(a,.1);play(a,'power',1.3);say(e,api,'ki',vt,.8)
  elseif id=='volley'then ac2.max=ri({3,4})end
  t.act=ac2;M.sum.alt=(M.sum.alt or 0)+1
  alog(string.format('COMPANION_ALTAI %s turn %s (next decision in %.1f s, ki %.0f, gap %.1f m, %d moves in the pool%s)',title(e),id,m.cd*k,s.ki,gap/100,#pool,
   (id=='volley'or id=='homing')and(', ki '..tostring(ki))or(id=='ult'or id=='bomb')and(', signature '..tostring(ult))or''))
  return'hold'
 end
 -- between moves (Ayazum BlendTime) the rival does not attack: the player's opening. job 1481 (user 'duz vurus atamiyorum'): melee went
 --  on in reach between the moves too (+ a block on ~55 % of the swings at EFSANE), so the player's plain attacks were always hit / blocked
 altPos(e,a,s,vt,c,s.role=='ranged'and 1200 or 300,api)
 plan.noMelee=true;cool(a,s,true);if s.role=='ranged'or gap<400 then plan.noDash=true end
 return plan
end
local function think(e,a,vt,pawn,owner,managing,api,CM,L)
 local s=e.ai;if not s then s={ki=100,t=vt,tactic='press',tacticUntil=vt+1+M.rnd(),landed=0,taken={},moved={},learn={}};e.ai=s end;s.learn=s.learn or{};s.api=api
 s.lvl=M.level();s.Pf=M.prof(s.lvl);do local ok,r=pcall(M.p3Mood,e,s,vt,owner,api);if not ok then s.Pf=M.prof(s.lvl);s.P3=M.prof3(s.lvl);if(M.p3Err or 0)<8 then M.p3Err=(M.p3Err or 0)+1;log('COMPANION_AI3 mood '..tostring(r))end end end;local Pf=s.Pf -- job 1436b mood
 local dt=math.max(0,math.min(.25,vt-(s.t or vt)));s.t=vt
 local Lp=levelL(L,s)
 -- job 1422b RIVAL TRANSFORM ladder (owns the body while the transformation runs)
 do local ok,r=pcall(ladderTick,e,a,s,vt,api,owner,CM);if not ok and(M.lErr or 0)<5 then M.lErr=(M.lErr or 0)+1;log('COMPANION_AI ladder '..tostring(r))elseif ok and r then return hold(Lp)end end
 do local myN=montage(a);if myN and myN~=s.myN and M.classify(myN)=='attack'then s.atkAt=vt end;s.myN=myN end -- job 1422b: own attack start (G perfect timing)
 local A,P=loc(a),loc(pawn);if not(A and P)then return{L=Lp,dil=Pf.dil}end
 local dx,dy,dz=P.X-A.X,P.Y-A.Y,P.Z-A.Z;local dist=math.sqrt(dx*dx+dy*dy+dz*dz)
 local gap=dist-80;pcall(function()gap=api.edgeGap(e,pawn)end)
 if CM and tonumber(CM.ENEMY_LEASH)and dist>CM.ENEMY_LEASH then -- out of the fight range: the old idle rules, nothing of ours runs
  endGuard(e,a,s,'far');if s.charging then s.charging=nil;stopMontage(a,.2)end;cool(a,s,false)
  if s.flying then local c=cmOf(a);if c then pcall(function()c:SetMovementMode(3,0)end)end;set(a,'Flying?',false);s.flying=false end
  return{L=Lp,dil=Pf.dil}
 end
 s.ki=math.min(100,s.ki+Pf.kiRegen*dt)
 -- skill bookkeeping (ki costs)
 local st=(e.skills and e.skills.state)or'idle';if(s.lastSkill or'idle')=='idle'and st~='idle'then s.ki=math.max(0,s.ki-M.KI_BEAM)end;s.lastSkill=st
 local rushing=e.rushS~=nil;if rushing and not s.wasRush then s.ki=math.max(0,s.ki-M.KI_RUSH)end;s.wasRush=rushing
 -- i-frames of a vanish
 if s.iUntil and vt>=s.iUntil then s.iUntil=nil;if not s.guard then inv(a,s,false)end end
 if s.counterAt and vt>=s.counterAt then s.counterAt=nil;faceTo(a,loc(a),P);forceMelee(a,s);M.sum.counter=M.sum.counter+1;s.strBase=nil;s.pauseUntil=nil end
 local punched=CM and CM.punchFlight and CM.punchFlight(a)
 if punched and not s.wasPunched then M.learnAdd(s.learn,'launch',vt)end;s.wasPunched=punched -- job 1422b learning: tier-punch launches
 if s.pursuit and(punched or managing or rushing)then endPursuit(e,a,s,'busy')end
 if s.pursuit then local ok,r=pcall(pursuitTick,e,a,s,vt,pawn,owner,api);if not ok then endPursuit(e,a,s,'error');if(M.pErr or 0)<5 then M.pErr=(M.pErr or 0)+1;log('COMPANION_AI pursuit '..tostring(r))end elseif r then return hold(Lp)end end
 if punched or managing or rushing or st~='idle'then endGuard(e,a,s,'busy');if s.charging then s.charging=nil;stopMontage(a,.2);cool(a,s,false)end;return{L=Lp,dil=Pf.dil}end
 -- player state
 local php=tonumber(prop(owner,'HealthPlayer'));local pmx=tonumber(prop(owner,'HealthMaximumPlayer'))
 local down=not(php and php>0)or prop(owner,'PlayerRagdoll?')==true or prop(owner,'Stunned')==true
 local pName=montage(owner);if not pName and fname(pawn)~=fname(owner)then pName=montage(pawn)end
 local pKind=M.classify(pName)
 if pKind=='down'then down=true end
 local B=M.playerBeam();local aimed=B and aimedAt(a,A,P,pawn,owner)or false
 local blast=playerBlast(pawn,owner)
 local pMelee=prop(pawn,'MeleeAttack?')==true or prop(owner,'MeleeAttack?')==true
 local meleeStart=pMelee and not s.pMelee;s.pMelee=pMelee
 local heavy=false -- job 1422b learning + heavy-hit vanish
 if meleeStart and gap<600 then M.learnAdd(s.learn,'melee:'..tostring(pName),vt);heavy=M.heavyName(pName);if heavy then M.learnAdd(s.learn,'heavy',vt)end end
 -- hits taken (combo breaker)
 local hp;pcall(function()hp=api.realHp(e)end);hp=tonumber(hp)
 if hp and s.hp and hp<s.hp and(pMelee or(s.pMeleeAt and vt-s.pMeleeAt<.5))then s.taken[#s.taken+1]=vt end;if hp and s.hp and hp<s.hp then M.focus={a=a,at=vt}end;s.hp=hp -- job 1422b: the rival the player hits = the friends' focus
 if pMelee then s.pMeleeAt=vt end
 do local mxh=tonumber(e.hero and e.hero.stats and e.hero.stats.health);if hp and mxh and mxh>0 and hp<mxh*.3 and not s.lowSaid then s.lowSaid=true;say(e,api,'hurtHeavy',vt,1)end end -- job 1422b low health line
 do local k={};for _,t in ipairs(s.taken)do if vt-t<1.5 and t<=vt then k[#k+1]=t end end;s.taken=k end
 if M.altOn()then local ok,r=pcall(M.altTick,e,a,s,vt,pawn,owner,api,CM,{A=A,P=P,dx=dx,dy=dy,dist=dist,gap=gap,php=php,pmx=pmx,down=down,pName=pName,pKind=pKind,B=B,aimed=aimed,blast=blast,pMelee=pMelee,meleeStart=meleeStart,heavy=heavy,hp=hp,Lp=Lp}) -- job 1480 ALTAI (ALTERNATIF AI owns the fight; errors -> STANDART this tick)
  if not ok then if(M.altErr or 0)<8 then M.altErr=(M.altErr or 0)+1;alog('COMPANION_ALTAI error '..tostring(r))end;pcall(M.altReset,e,a,s,'error')elseif r=='hold'then return hold(Lp)elseif type(r)=='table'then return r end
 elseif s.alt then pcall(M.altReset,e,a,s,'STANDART')end
 do local ok,r=pcall(M.p3Tick,e,a,s,vt,pawn,owner,api,CM,{A=A,P=P,dx=dx,dy=dy,dist=dist,gap=gap,php=php,pmx=pmx,down=down,pName=pName,pKind=pKind,B=B,aimed=aimed,blast=blast,pMelee=pMelee,meleeStart=meleeStart,heavy=heavy,hp=hp,Lp=Lp}) -- job 1436b AI3
  if not ok then if(M.p3Err or 0)<8 then M.p3Err=(M.p3Err or 0)+1;log('COMPANION_AI3 '..tostring(r))end elseif r=='hold'then return hold(Lp)elseif type(r)=='table'then return r end end
 -- 1) running actions
 if s.guard then
  local g=s.guard;inv(a,s,true);cool(a,s,true);faceTo(a,A,P)
  local stop=vt>=g.untilT
  if g.kind=='beam'then
   local still=B and B.phase=='fire'and aimed
   if not still then g.goneAt=g.goneAt or vt;if vt-g.goneAt>.25 then stop=true end else g.goneAt=nil end
   if vt>=g.untilT and still then endGuard(e,a,s,'limit')
    if s.ki>=M.KI_VANISH and M.rnd()<Pf.escape then vanish(e,a,s,vt,pawn,api,'behind',true)else endGuard(e,a,s,'break');s.breakUntil=vt+.8;log(string.format('COMPANION_AI %s guard break (beam held > %.1f s)',title(e),Pf.guardMax))end
    return hold(Lp)
   end
  else
   local anim=montage(a);if not anim and vt-g.at>.15 then play(a,'block',1)end
  end
  if stop then local was=endGuard(e,a,s,'end');if was and was.kind=='melee'and M.rnd()<Pf.counter and gap<500 then
    if Pf.counter>.4 and M.rnd()<.5 and s.ki>=M.KI_VANISH then vanish(e,a,s,vt,pawn,api,'behind',true)else forceMelee(a,s);M.sum.counter=M.sum.counter+1 end end
  end
  return hold(Lp)
 end
 if s.charging then
  local c=s.charging;s.ki=math.min(100,s.ki+Pf.chargeRate*dt);faceTo(a,A,P);cool(a,s,true)
  if(B and aimed)or blast or gap<700 or #s.taken>0 or s.ki>=95 or vt>=c.untilT then s.charging=nil;stopMontage(a,.2);cool(a,s,false);s.tacticUntil=vt
  else if not montage(a)then play(a,'power',1)end;return hold(Lp)end
 end
 if s.breakUntil and vt<s.breakUntil then return hold(Lp)end
 -- job 1422b PURSUIT: our combo launch, or a native knock-down right after our hit
 if s.launchReq then local q=s.launchReq;s.launchReq=nil
  if vt-q<.5 and vt>=q and not s.pursuit and s.role~='ranged'then launchPlayer(pawn,A,P,true);M.sum.launch=(M.sum.launch or 0)+1;startPursuit(e,a,s,vt,'launch',api,owner);return hold(Lp)end
 elseif pKind=='down'and php and php>0 and s.lastHitAt and vt-s.lastHitAt<.5 and vt>=s.lastHitAt and not s.pursuit and s.role~='ranged'and vt>=(s.pursuitCD or 0)then
  if M.rnd()<Pf.launch*1.5 then startPursuit(e,a,s,vt,'knock',api,owner);return hold(Lp)else s.pursuitCD=vt+2 end
 end
 if down then -- no pressing a downed / stunned player: step back, no beams / rush
  s.react=nil;cool(a,s,true);if gap<350 then pcall(function()a:AddMovementInput({X=-dx/math.max(1,dist),Y=-dy/math.max(1,dist),Z=0},.6,false)end)end
  return{noBeam=true,noRush=true,noDash=true,noMelee=true,dil=1,L=Lp}
 elseif s.cdSet and not s.pauseUntil and s.role~='ranged'then cool(a,s,false)end
 if pKind=='rush'then s.react=nil;return{L=Lp,dil=Pf.dil}end -- the player's rush owns this fight moment
 -- 2) new threats (reaction time)
 if B and aimed then local key=B.phase..tostring(B.t);if s.beamKey~=key then s.beamKey=key;s.react={kind=B.phase,at=vt+rr(Pf.react),mode=B.mode};if B.phase=='fire'then M.learnAdd(s.learn,'beam:'..tostring(B.mode),vt)end end end
 if blast and not s.blastOn then M.learnAdd(s.learn,'blast',vt)end -- job 1422b
 if blast and not s.blastOn and not s.react then s.react={kind='blast',at=vt+rr(Pf.react)}end;s.blastOn=blast~=nil
 if heavy and gap<500 and vt>=(s.vanishCD or 0)and s.ki>=M.KI_VANISH and M.rnd()<Pf.heavyVanish+M.learnBonus(s.learn,'heavy',vt,Pf.learn)then -- job 1422b #2
  if vanish(e,a,s,vt,pawn,api,'behind',true)then s.vanishCD=vt+Pf.vanishCD;M.sum.heavyV=(M.sum.heavyV or 0)+1;say(e,api,'dodge',vt,.5);return hold(Lp)end
 end
 if meleeStart and gap<450 and vt>=(s.guardCD or 0)and M.rnd()<Pf.meleeGuard+M.learnBonus(s.learn,'melee:'..tostring(pName),vt,Pf.learn)+.5*M.learnBonus(s.learn,'launch',vt,Pf.learn)then startGuard(e,a,s,vt,'melee',rr({.45,.85}),P);return hold(Lp)end
 if #s.taken>=4 and vt>=(s.breakCD or 0)and s.ki>=15 then s.breakCD=vt+6
  if M.rnd()<Pf.breaker and vanish(e,a,s,vt,pawn,api,'behind',true)then s.taken={};M.sum.breaker=M.sum.breaker+1;return hold(Lp)end
 end
 if s.react and vt>=s.react.at then local r=s.react;s.react=nil
  if r.kind=='charge'then
   if B and B.phase=='charge'and gap<1400 and s.ki>=10 and M.rnd()<Pf.interrupt then s.interruptUntil=vt+2.5;M.sum.interrupt=M.sum.interrupt+1;log('COMPANION_AI '..title(e)..' interrupts the charge')end
  elseif r.kind=='fire'then
   if B and B.phase=='fire'and aimed then
    local x=M.rnd();local guardOk=r.mode~='SpecialBeamCannon'
    local lb=M.learnBonus(s.learn,'beam:'..tostring(r.mode),vt,Pf.learn);local pD,pG=Pf.beamDodge+lb*.5,Pf.beamGuard+lb*.5 -- job 1422b learning
    if x<pD and s.ki>=M.KI_VANISH and vt>=(s.vanishCD or 0)then if vanish(e,a,s,vt,pawn,api,'behind',true)then s.vanishCD=vt+Pf.vanishCD;say(e,api,'dodge',vt,.5);return hold(Lp)end
    elseif guardOk and x<pD+pG then startGuard(e,a,s,vt,'beam',Pf.guardMax,P);return hold(Lp)
    elseif not guardOk and x<pD+pG*.5 and s.ki>=M.KI_VANISH then if vanish(e,a,s,vt,pawn,api,'side',false)then return hold(Lp)end end
   end
  elseif r.kind=='blast'then
   if M.rnd()<Pf.beamDodge+.15+M.learnBonus(s.learn,'blast',vt,Pf.learn)and s.ki>=M.KI_VANISH and vanish(e,a,s,vt,pawn,api,'side',false)then return hold(Lp)end
  end
 end
 -- 3) tactics
 if vt>=(s.tacticUntil or 0)then
  if s.ki<25 then s.tactic=gap>700 and'charge'or(M.rnd()<.5 and'retreat'or'press')
  elseif M.rnd()<Pf.zone then s.tactic='zone'else s.tactic='press'end
  s.tacticUntil=vt+2.5+M.rnd()*2
 end
 if s.interruptUntil and vt<s.interruptUntil then s.tactic='press'end
 if s.tactic=='retreat'then s.tactic='charge';if vanish(e,a,s,vt,pawn,api,'away',false)then M.sum.retreat=M.sum.retreat+1;return hold(Lp)end end
 if s.tactic=='charge'then
  if gap>600 and not(B and aimed)then s.charging={untilT=vt+rr({1.5,3})};stopMove(a);stopMontage(a,.1);play(a,'power',1);cool(a,s,true);M.sum.charge=M.sum.charge+1
   log(string.format('COMPANION_AI %s charges ki (%.0f)',title(e),s.ki));return hold(Lp)end
  s.tactic='press'
 end
 local plan={L=Lp,dil=Pf.dil}
 -- finisher
 if pmx and pmx>0 and php/pmx<.25 and s.ki>=40 and vt>=(s.finCD or 0)then s.finCD=vt+20;M.sum.fin=M.sum.fin+1
  if gap>500 and dist<5000 and api.skills and api.skills.force then pcall(api.skills.force,e,vt);plan.finisher='beam'else e.rushNext=vt;plan.finisher='rush'end
  log(string.format('COMPANION_AI %s finisher %s (player %.0f %%)',title(e),plan.finisher,php/pmx*100))
 end
 -- gates
 plan.noBeam=s.ki<20 or gap<600 or(s.tactic=='press'and gap<1500)or allyInLine(e,A,P,api)
 if plan.finisher=='beam'then plan.noBeam=allyInLine(e,A,P,api)end
 plan.noRush=s.ki<25 or gap>800
 plan.noDash=s.tactic=='zone'and gap<2500
 if s.interruptUntil and vt<s.interruptUntil then plan.noBeam=true;local o={};for k,v in pairs(Lp)do o[k]=v end;o.dashD=300;o.dashEvery=.25;plan.L=o end
 -- melee pacing (strings + pauses)
 local mh=e.mh
 if gap<=300 and s.tactic~='zone'then
  if s.pauseUntil and vt<s.pauseUntil then
   plan.noMelee=true;plan.noRush=true;cool(a,s,true)
   local l=math.max(1,math.sqrt(dx*dx+dy*dy));pcall(function()a:AddMovementInput({X=-dx/l*.6-dy/l*.5*(s.strafe or 1),Y=-dy/l*.6+dx/l*.5*(s.strafe or 1),Z=0},.7,false)end)
  else
   if s.pauseUntil then s.pauseUntil=nil;cool(a,s,false);s.strBase=nil end
   local n=mh and mh.startsNear or 0
   if not s.strBase then s.strBase=n;s.strMax=ri(Pf.string);s.strAt=vt end
   if n-s.strBase>=s.strMax or vt-s.strAt>2.8 then s.pauseUntil=vt+rr(Pf.pause);s.strafe=M.rnd()<.5 and 1 or-1;M.sum.strings=M.sum.strings+1;plan.noMelee=true;cool(a,s,true)end
  end
 elseif s.tactic=='zone'and gap<900 then
  plan.noMelee=true;local l=math.max(1,math.sqrt(dx*dx+dy*dy));pcall(function()a:AddMovementInput({X=-dx/l,Y=-dy/l,Z=0},1,false)end)
 else s.strBase=nil;if s.pauseUntil then s.pauseUntil=nil;cool(a,s,false)end end
 -- job 1422b TEAM: a rival without the melee token keeps range (9-15 m), beams one rival at a time, no rush / dash-in
 if s.role=='ranged'then
  plan.noMelee=true;plan.noRush=true;plan.noDash=true;cool(a,s,true);s.pauseUntil=nil;s.strBase=nil
  local other=false;for _,o in ipairs(api.list and api.list()or{})do if o~=e and(not o.friend or o.spar)and o.skills and o.skills.state and o.skills.state~='idle'then other=true;break end end
  plan.noBeam=s.ki<20 or gap<600 or other or allyInLine(e,A,P,api)
  local l=math.max(1,math.sqrt(dx*dx+dy*dy))
  if gap<900 then pcall(function()a:AddMovementInput({X=-dx/l,Y=-dy/l,Z=0},1,false)end)
  elseif gap>1500 then pcall(function()a:AddMovementInput({X=dx/l,Y=dy/l,Z=0},.7,false)end)end
 end
 -- positioning: flight follow / ground / gravity / stuck / facing
 local cm=cmOf(a);local mode=cm and prop(cm,'MovementMode')
 if api.lastPFly==true then
  if cm and mode~=5 then pcall(function()cm:SetMovementMode(5,0)end);set(a,'Flying?',true);if not s.flying then M.sum.fly=M.sum.fly+1 end;s.flying=true end
  local want=(s.tactic=='zone'or s.role=='ranged')and 1400 or 230;local l=math.max(1,dist)
  local T={X=P.X-dx/l*want,Y=P.Y-dy/l*want,Z=P.Z};local mx,my,mz=T.X-A.X,T.Y-A.Y,T.Z-A.Z;local ml=math.sqrt(mx*mx+my*my+mz*mz)
  if cm and ml>60 and not(plan.noMelee and s.tactic~='zone'and gap<=300)then local sp=math.min(3500,ml*3)
   pcall(function()cm:SetPropertyValue('Velocity',{X=mx/ml*sp,Y=my/ml*sp,Z=mz/ml*sp})end)
  elseif cm then pcall(function()local v=prop(cm,'Velocity');cm:SetPropertyValue('Velocity',{X=(tonumber(v.X)or 0)*.5,Y=(tonumber(v.Y)or 0)*.5,Z=0})end)end
 elseif s.flying or(mode==5 and not e.fbOn)then
  if cm then pcall(function()cm:SetMovementMode(3,0)end)end;set(a,'Flying?',false);s.flying=false
 end
 if cm then local g=tonumber(prop(cm,'GravityScale'));if g and g<=0 and not s.flying then set(cm,'GravityScale',1);M.sum.grav=M.sum.grav+1 end end
 -- stuck: wants to close in, did not move 30 cm in 2.5 s
 if s.tactic=='press'and gap>500 and not plan.noDash then
  if not s.stuckP or(A.X-s.stuckP.X)^2+(A.Y-s.stuckP.Y)^2+(A.Z-s.stuckP.Z)^2>900 then s.stuckP=A;s.stuckAt=vt
  elseif vt-s.stuckAt>2.5 then s.stuckP=nil;M.sum.stuck=M.sum.stuck+1;pcall(api.dashTo,e,pawn,vt,{dashD=300,dashEvery=.5});log('COMPANION_AI '..title(e)..' stuck 2.5 s -> dash')end
 else s.stuckP=nil end
 -- anti-spin: only a back-facing body in reach is turned to the player (the native focus does the rest)
 if gap<=400 then local r;pcall(function()r=a:K2_GetActorRotation()end);local yaw=r and tonumber(r.Yaw)
  if yaw and dx*dx+dy*dy>3600 then local want=math.deg(math.atan(dy,dx));local diff=((want-yaw+540)%360)-180;if math.abs(diff)>100 then faceTo(a,A,P)end end
 end
 pcall(M.p3Plan,e,s,vt,plan,gap) -- job 1436b signature saving / cautious commits
 return plan
end
-- ---------------------------------------------------------------------------------------------------------------- entry
-- goku_companions api.enemyTick, every tick of an enemy / the sparring partner -> plan | nil (nil = classic AI)
function M.enemyTick(e,vt,pawn,owner,managing,api,CM,L,logFn)
 pcall(M.muteRestore) -- job 1501
 if logFn then logF=logFn end
 local a=e.actor;if not valid(a)or not valid(pawn)or not valid(owner)then return nil end
 M.curWeak=false;do local ok,w=pcall(M.weakRival,e,a,owner);M.curWeak=ok and w==true end -- job 1444 STUN_GUARD
 do local ok,h=pcall(M.balTick,e,a,vt,pawn,owner,api);if ok and h then if M.active()and e.ai then local ok2,r2=pcall(ladderTick,e,a,e.ai,vt,api,owner,CM);if not ok2 and(M.lErr or 0)<5 then M.lErr=(M.lErr or 0)+1;log('COMPANION_AI ladder '..tostring(r2))end end -- rival follow / transforms go on during breaks
   return{hold=true,noDash=true,noRush=true,noBeam=true,noMelee=true,dil=1,L=L}end
  if not ok and(M.balErr or 0)<5 then M.balErr=(M.balErr or 0)+1;pcall(logF,'COMPANION_BALANCE '..tostring(h))end end -- job 1455 GUC DENGESI (break / rest: no attack)
 do local ok,r=pcall(M.meleeTick,e,a,vt,pawn,owner,api);if not ok and(M.mErr or 0)<5 then M.mErr=(M.mErr or 0)+1;log('COMPANION_MELEEHIT '..tostring(r))end end
 do local ok,r=pcall(M.sampleTick,e,a,vt,pawn,owner);if not ok and(M.sErr or 0)<5 then M.sErr=(M.sErr or 0)+1;log('COMPANION_PARITY '..tostring(r))end end
 pcall(summary,vt)
 do local ok,r=pcall(M.p3World,vt,pawn,owner,api);if not ok and(M.p3wErr or 0)<5 then M.p3wErr=(M.p3wErr or 0)+1;log('COMPANION_AI3 world '..tostring(r))end end -- job 1436b
 do local ok,r=pcall(M.pGuardTick,vt,owner,api,pawn);if not ok and(M.pgErr or 0)<5 then M.pgErr=(M.pgErr or 0)+1;log('COMPANION_PURSUIT guard '..tostring(r))end end -- job 1425b
 if not M.active()then if e.ai then pcall(cleanup,e,a);e.ai=nil end;return nil end -- job 1480: ALTERNATIF AI runs in both RAKIP AI modes
 do local ok,r=pcall(M.gTick,vt,pawn,owner,api);if not ok and(M.gErr or 0)<5 then M.gErr=(M.gErr or 0)+1;log('COMPANION_AI G '..tostring(r))end end -- job 1422b
 do local ok,r=pcall(M.teamTick,vt,pawn,api);if not ok and(M.tmErr or 0)<5 then M.tmErr=(M.tmErr or 0)+1;log('COMPANION_AI team '..tostring(r))end end
 if not M.gNoted then M.gNoted=true;log('COMPANION_AI G teleport key '..tostring(M.gBound or'not bound')..', G '..(M.gOn()and'on'or'off')..', rival transform '..(M.formOn()and'on'or'off'))end
 local ok,plan=pcall(think,e,a,vt,pawn,owner,managing,api,CM,L)
 if not ok then if(M.tErr or 0)<8 then M.tErr=(M.tErr or 0)+1;log('COMPANION_AI think '..tostring(plan))end;pcall(cleanup,e,a);return nil end
 return plan
end
-- ---------------------------------------------------------------------------------------------------------------- job 1422b friends
-- the player's current target for a friend without a lock-on: the rival the player hit in the last 6 s, else the threat in front of
-- the player within 15 m; nil = the old auto target
function M.allyFocus(e,vt,pawn,owner,api)
 if not M.on()then return nil end
 local f=M.focus
 if f and vt-f.at<6 and vt>=f.at and valid(f.a)and prop(f.a,'dead?')~=true and(tonumber(prop(f.a,'Health'))or 1)>0 then return f.a end -- job 1548: the time window first (no IsValid on an old focus)
 if f and not(vt-f.at<6 and vt>=f.at)then M.focus=nil end
 local P=loc(pawn);if not P then return nil end;local _,body=playerFwd(pawn)
 local best,bd=nil,1500*1500
 for _,t in ipairs(api.threats or{})do if valid(t)then local q=loc(t)
  if q then local d2=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2;if d2<bd and(not body or M.cosTo(body,P,q)>.5)then best,bd=t,d2 end end end end
 return best
end
-- chain with the player: when the player's melee string on the target ends (or the player launched it with a tier punch) the friend
-- appears behind the target (other side from the player) and attacks at once; 2.5 s (string) / 4 s (launch) apart
function M.allyChain(e,vt,pawn,owner,api,t,CM)
 if not M.on()or not valid(t)then return false end
 local s=e.ally;if not s then s={cd=-1e9};e.ally=s end
 local pm=prop(pawn,'MeleeAttack?')==true or prop(owner,'MeleeAttack?')==true
 if pm then s.pAt=vt;s.str=true end
 local launched=CM and CM.punchFlight and CM.punchFlight(t)or false
 local newLaunch=launched and not s.launched;s.launched=launched
 local why
 if newLaunch then s.launchAt=vt end
 if s.launchAt and vt-s.launchAt>=.3 and vt-s.launchAt<1.5 then why='launch';s.launchAt=nil
 elseif s.str and not pm and s.pAt and vt-s.pAt>.35 then s.str=false;if vt-s.pAt<1.2 then why='string'end end
 if not why or vt<s.cd then return false end
 local a=e.actor;local T,P=loc(t),loc(pawn);if not(T and P)then return false end
 local d2=(T.X-P.X)^2+(T.Y-P.Y)^2+(T.Z-P.Z)^2;if d2>(why=='launch'and 2500 or 600)^2 then return false end
 local dx,dy=T.X-P.X,T.Y-P.Y;local l=math.max(1,math.sqrt(dx*dx+dy*dy))
 local spot={X=T.X+dx/l*170,Y=T.Y+dy/l*170,Z=T.Z}
 if api.saneSpot and not api.saneSpot(spot,P)then return false end
 s.cd=vt+(why=='launch'and 4 or 2.5)
 stopMontage(a,.05);pcall(function()a:K2_SetActorLocation(spot,false,{},true)end);faceTo(a,loc(a),T)
 if why=='launch'then local c=cmOf(a);if c and math.abs(T.Z-P.Z)>150 then pcall(function()c:SetMovementMode(5,0)end)end end
 set(a,'Cooldown?',false);pcall(function()a:MeleeCharacter()end)
 M.sum.chain=(M.sum.chain or 0)+1
 if(M.chainLogs or 0)<10 then M.chainLogs=(M.chainLogs or 0)+1;log(string.format('COMPANION_AI ally %s chains the player %s on %s',title(e),why,tostring(fname(t)):match('[^%.]+$')or'?'))end
 return true
end
-- ---------------------------------------------------------------------------------------------------------------- job 1422b G key
-- G = 0x47: free in GokuMod / GokuKameMenu / GokuVisualPreview (only the photo mode binds G = grid, and the camera guard skips it here)
function M.bindG()
 if M.gBound or type(RegisterKeyBind)~='function'then return false end
 local ok,err=pcall(function()require('goku_keybinds').reg('comboEscape',function() -- CLAUDE 2650 KEYBINDS (no file = G)
  local cam=false;pcall(function()cam=require('goku_travel_guard').cameraActive()==true end);if cam then return end
  M.gReq=os.clock()end)end)
 M.gBound=ok and'G (0x47)'or('failed '..tostring(err));return ok
end
pcall(M.bindG)
return M
