-- NPC-only combat stat multiplier. One transaction per initialized actor, never per damage event.
-- Claude 2026-11-04 job 737 (user 21:00): DIFFICULTY - AYARLAR > OYNANIS > ZORLUK picks the multiplier for everyone except us
-- (player + our companions): LOW x1 (game original), MID x100, ELITE x1000, ROYAL x10000, DIVINE x100000, GODLY x1000000;
-- bosses x10 on top (not on LOW). File Mods/GokuMod/difficulty.txt (low|mid|elite|royal|divine|godly; no file = mid, the old fixed x100 / boss x1000). A change rescales every
-- live NPC from its recorded total (actor tag GokuNpcPowerTier_v2_<total>) to the new one, up or down.
local M={FACTOR=100,BOSS_FACTOR=1000,BATCH=8,MAX_PENDING=8192,SCAN_PERIOD=6} -- job 1534: 30 -> 6 s (the NotifyOnNewObject observers are gone, the scan finds streamed NPCs)
M.FILE='Mods/GokuMod/difficulty.txt'
-- Claude 2026-11-23 job 2480 BOSS_X10 (user 12:52 'bosslar 10x kurali opsiyonel olsun'; UE4SS.log 12:49:19 BlackSuit_C (Boss? flag) at
--  LOW-CLASS WARRIORS = NPC x10 / boss x100: native hit 297 x total 100 -> 29 700 > health 27 718, one hit): AYARLAR > OYNANIS > DOVUS >
--  BOSSLAR x10: ACIK / KAPALI right under ZORLUK. File Mods/GokuMod/boss_x10.txt (on | off; no file = ACIK = the old rule). KAPALI: a
--  boss gets the plain NPC multiplier of the level (M.LEVELS[v][1]). Read with the level every LEVEL_POLL; a change re-runs the level
--  change path (ledger cleared, burst scan): every live boss is rescaled from its tag total, up or down (job 2178 / 2189). MODU SIFIRLA
--  removes the file (= ACIK).
M.BOSS_FILE='Mods/GokuMod/boss_x10.txt';M.bossX10=true -- CLAUDE 2480 BOSS_X10
M.BOSS_MULT=2.5 -- CLAUDE 2550 BOSS_X2_5: the boss extra on top of the NPC multiplier (was x10 = M.LEVELS[v][2]); file name / on-off kept
-- Claude 2026-11-22 job 2189 NPC_FAST (user 22.11: 'zorluk ayari uyguluyor ama karakter spawn olduktan veya algilandiktan hemen sonra degil de
--  birkac saniye sonra guclendiriyor'; UE4SS.log 00:27-00:50: MinorStaff_Flying_C_2147457996 fought the player at 00:46:21.6, scaled at
--  00:46:27.0 = 5.4 s later; sub-level Golem / Dragon scaled 2.8 s after the ZORLUK change; hook pass 372 ms at 00:28:52). Causes: a found
--  NPC waited 0.5 s in the queue, the three family scans ran 1 s apart with a 6 s pause per round (a spawn the FinishSpawningActor hook
--  does not see waited up to ~8 s), a not-ready NPC retried only every 0.5 s. Now: one family per 0.2 s tick (full round 0.6 s; a scan
--  over SCAN_SLOW_MS backs off to 1 s), queued NPCs are tried at once and retried every 0.1 s (up to 1 s), refused ones rest
--  REFUSE_COOL s, a player health drop with an UNSCALED queued NPC nearest scales it on the spot so that first hit already gets the
--  difficulty extra, and the diagnostic native-hook pass (only logged the first 8 player HealthMinus calls; 353 / 372 ms of failed
--  StaticFindObject at the first hit check) is off (NATIVE_HOOKS). NotifyOnNewObject stays off for NPCs (job 1534: its callbacks fire
--  on the async loading thread while sub-levels stream in - the 14.-17.11 Lua VM crashes).
M.SCAN_STEP=.2;M.LEVEL_POLL=.5;M.burst=true;M.SCAN_SLOW_MS=8;M.RETRY=.1;M.TRIES=10;M.REFUSE_COOL=3;M.NATIVE_HOOKS=false;M.FIRST_HIT_LOGS=10
local cool={} -- job 2189 NPC_FAST: key -> time until a refused NPC is queued again
-- Claude 2026-11-21 job 2175 ZORLUK_12 (user 21.11, second revision; replaces the job 2174 table): WEAKLING x1 (game original, new first level),
--  LOW-CLASS WARRIORS x10, MID-CLASS WARRIORS x100, ELITE-CLASS WARRIORS x1.000, ROYAL BLOODLINE x10.000, DIVINE x100.000, GODLY x1.000.000,
--  GOD OF DESTRUCTION x10.000.000, ANGEL x100.000.000, GRAND PRIEST x1.000.000.000, ZENO THE OMNI-KING x10.000.000.000, TORIYAMA THE CREATOR
--  x100.000.000.000 (new top: NPC 1e11 / boss 1e12, x10 above the old ZENO; damage fields stay clamped to int32 and the 1472 / 1477 rest
--  paths below take any factor). Bosses x10 on top of every level except WEAKLING (LOW-CLASS now gets it). Saved by NAME (difficulty.txt):
--  ROYAL stays ROYAL (x10.000, as before 2174). No file = MID = x100 (the original default, by name and multiplier again).
--  Job 2174 had: LOW x1, MID x10 .. ZENO x1e9, TORIYAMA x1e10.
M.LEVELS={weakling={1,1,'WEAKLING'},low={10,100,'LOW-CLASS WARRIORS'},mid={100,1000,'MID-CLASS WARRIORS'},elite={1000,10000,'ELITE-CLASS WARRIORS'},
 royal={10000,100000,'ROYAL BLOODLINE'},divine={100000,1000000,'DIVINE'},godly={1000000,10000000,'GODLY'},
 destruction={10000000,100000000,'GOD OF DESTRUCTION'},angel={100000000,1000000000,'ANGEL'},priest={1000000000,10000000000,'GRAND PRIEST'},
 zeno={10000000000,100000000000,'ZENO THE OMNI-KING'},toriyama={100000000000,1000000000000,'TORIYAMA THE CREATOR'}} -- job 2175 ZORLUK_12
M.ORDER={'weakling','low','mid','elite','royal','divine','godly','destruction','angel','priest','zeno','toriyama'} -- job 2175 ZORLUK_12
-- job 2174 / 2175: the file normally holds the key (the AYARLAR row writes it); a hand-written display name ('WEAKLING', 'ELITE',
--  'ELITE-CLASS WARRIORS', 'GOD OF DESTRUCTION', 'GRAND PRIEST', 'ZENO THE OMNI-KING', 'TORIYAMA THE CREATOR') resolves by its first word.
M.ALIAS={god='destruction',grand='priest',creator='toriyama'}
M.level='mid'
local function readBoss()local f=io.open(M.BOSS_FILE,'r');if not f then return true end;local v=(f:read('*l')or''):lower();f:close();return not v:find('off',1,true)end -- CLAUDE 2480 BOSS_X10: no file / on = x10
M.readBoss=readBoss -- CLAUDE 2480 BOSS_X10
local function readLevel()
 local f=io.open(M.FILE,'r');if not f then return'mid'end;local v=(f:read('*l')or''):match('%a+');f:close()
 v=v and v:lower();v=M.ALIAS[v]or v;return M.LEVELS[v]and v or'mid' -- job 2174 ZORLUK_11: display-name first words map to the key
end
M.HEALTH={'Health','HealthMax','HealthMaximum','MaxHealth','HealthAI','HealthMaximumAI','Health64','HealthMax64','HealthPhaseOne','HealthPhaseTwo','CurrentHealthPhase','HealthPhaseOne64','HealthPhaseTwo64','CurrentHealthPhase64'}
M.DAMAGE={'Damage','AttackDamage','MeleeDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','BeamDamage','ExtinctionDamage','Original Melee Damage','OriginalBig Projectile Damage','OriginalMulti Projectile Damage','OriginalArrow Projectile Damage','OriginalBeamDamage'}
local Travel=require('goku_travel_guard')
local function valid(o)
 if type(o)~='userdata'and type(o)~='table'then return false end
 local ok,v=pcall(function()return o:IsValid()end);return ok and v==true
end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function name(o)return valid(o)and o:GetFullName()or''end
local function same(a,b)return valid(a)and valid(b)and name(a)==name(b)end
local LEGACY_MARKER='GokuNpcPowerTenfold_v1'
local MARKER='GokuNpcPowerTier_v2_'
local function tagged(a,tag)local ok,on=pcall(function()return a:ActorHasTag(FName(tag))end);return ok and on==true end
function M.isBoss(a)
 for _,field in ipairs({'Boss?','Subboss?','Boss Music?','bIsBoss','IsBoss','bBoss','bIsRaidBoss'})do if prop(a,field)==true then return true end end
 for _,tag in ipairs({'Boss','boss','BOSS','RaidBoss','MiniBoss','SubBoss'})do if tagged(a,tag)then return true end end
 local class=name(a):match('^(%S+)')or'';return class:lower():find('boss',1,true)~=nil
end
-- Claude 2026-11-21 job 2178 NPC_RESCALE: the actor tag of a scaled NPC holds its total; every power of ten 1 .. 1e12 is checked (2175's
--  TORIYAMA boss total 1e12 was missing: such a boss would have been scaled a second time after a level change / rescan).
local TIERS={};for e=12,0,-1 do TIERS[#TIERS+1]=math.tointeger(10^e)or math.floor(10^e+.5)end -- job 2178 NPC_RESCALE (was 1e11 .. 1)
for e=12,1,-1 do TIERS[#TIERS+1]=math.floor(2.5*10^e+.5)end -- CLAUDE 2550 BOSS_X2_5: boss totals 25 .. 2.5e12 are recognised too (else a rescale would scale a x25 boss again)
M.APPLY_LOGS=20 -- job 2178 NPC_RESCALE: NPC_POWER ... applied lines per level (was 8); a rescale names the old total
local function priorFactor(a)
 for _,n in ipairs(TIERS)do if tagged(a,MARKER..n)then return n end end
 if tagged(a,LEGACY_MARKER)then return 10 end
 return 1
end
local started=false;local helpers,log,gs,character
local world,players,known,pending=nil,{},{},{}
local pendingCount=0
local scanAt,scanIndex,changed,failures=0,1,0,{}
local oldWorlds={} -- job 2179 NPC_SUBLEVEL: UWorld names the player has left (see sameWorld)
local function reset()M.nearLog={};M.nearN=0;cool={};M.burst=true;world=nil;players={};known={};pending={};pendingCount=0;scanAt=0;scanIndex=1;changed=0;failures={}end
local function context()
 if Travel.blocked()then return end
 local pc=helpers.GetPlayerController();if not valid(pc)then return end
 local pawn=prop(pc,'AcknowledgedPawn');if not valid(pawn)then pawn=prop(pc,'Pawn')end
 if not valid(pawn)then local ok,a=pcall(function()return pc:K2_GetPawn()end);if ok then pawn=a end end
 if not valid(pawn)or pawn:IsActorBeingDestroyed()then return end
 local w=pawn:GetWorld();if not valid(w)then return end
 local key=name(w)
 if world~=key then if world then oldWorlds[world]=true end;oldWorlds[key]=nil;reset();world=key end -- job 2179 NPC_SUBLEVEL: remember the left world
 players[name(pawn)]=pawn
 local ref=prop(pawn,'PlayerReference');if valid(ref)then players[name(ref)]=ref end
 local controllerPawn=prop(pc,'AcknowledgedPawn');if valid(controllerPawn)then players[name(controllerPawn)]=controllerPawn end
 return pawn
end
-- Claude 2026-11-21 job 2179 NPC_SUBLEVEL (user 21.11 21:09 'hala calismiyor' + 'yeni seviyelerden once calisiyordu sanirim'; UE4SS.log 20:37-21:11):
--  ROOT CAUSE, not new: isNPC required name(a:GetWorld()) == the player's world. UE4SS GetWorld walks the outer chain, so an actor placed
--  in a streamed SUB-LEVEL returns that sub-level's UWorld (e.g. .../SublevelForest/Animals_01.Animals_01, VolleyVillage_Outside,
--  SKYISLAND_01 - the MagicMage / MinorStaff / MinorStaff_Flying of the log) instead of Forest_Planet: every such NPC was silently
--  'not-npc', in every version since job 737 (spawned NPCs live in the persistent level and were scaled - Wizard / Troll / Fodder).
--  Now an actor of another UWorld is accepted unless that UWorld is one the player has LEFT (oldWorlds, filled on world change);
--  dead / pending-kill actors are still refused by valid(). isNPC returns a reason (diagnostics below).
local function sameWorld(a)local ok,w=pcall(function()return a:GetWorld()end);if not ok or not valid(w)then return false end;local n=name(w);return n==world or not oldWorlds[n]end
M.sameWorld=sameWorld
local function isNPC(a)
 if not valid(a)or a:IsActorBeingDestroyed()then return false,'invalid'end
 if tagged(a,'GokuCompanion')or tagged(a,'GokuDummy')then return false,'companion'end -- DIFFICULTY: our heroes are 'us'
 local key=name(a);if key:find('Default__',1,true)or players[key]then return false,'player'end
 if not sameWorld(a)then return false,'old-world'end -- job 2179 NPC_SUBLEVEL (was: name(a:GetWorld())~=world)
 if not valid(character)or not a:IsA(character)then return false,'class'end
 if a:IsPlayerControlled()then return false,'player'end
 -- A real dead health channel takes precedence over inherited/default fields.
 for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then if v>0 then return true end;return false,'dead'end end
 return false,'no-health'
end
-- Claude 2026-11-14 job 1473 NPC_DAMAGE_FIELDS (user tested: ZORLUK raises NPC health, not their damage). UE4SS.log 14.11 10:30-10:31:
--  every scaled NPC (Wizard_Character_Child_C fields=2, Troll_CharacterRanged_C / Fodder_Character_Child_C fields=3) wrote only 2-3 of
--  the listed fields: their health channels (HealthAI / HealthMaximumAI ...) - the damage the 9 Days AI characters really use lives in
--  Blueprint properties that were not in M.DAMAGE (the list came from the Dajir / player classes). Now every NPC class is scanned once
--  (class + parents, reflection): every number property whose name contains 'damage' / 'dmg' / 'attack' (not a multiplier, chance,
--  radius, range, time, rate, speed, count ...) is scaled together with the old list; int32 fields are clamped to 2147483647 (the
--  job 1472 hit check applies the rest of a clipped melee hit). Logged once per class: NPC_POWER damage fields <class>: name=value ...
M.DMG_WORDS={'damage','dmg','attack'}
M.DMG_SKIP={'mult','scale','radius','range','chance','time','delay','type','cooldown','rate','percent','speed','distance','dist','count','index',
 'class','anim','montage','sound','fx','vfx','num','max ','duration','interval','angle','impulse','force','knock','stun','cd','timer','?'}
M.NUM_KINDS={FloatProperty='float',DoubleProperty='float',IntProperty='int',Int64Property='int64'}
local dmgCache={}
function M.isDamageName(n)
 local l=tostring(n or''):lower();local hit=false
 for _,w in ipairs(M.DMG_WORDS)do if l:find(w,1,true)then hit=true end end
 if not hit then return false end
 for _,w in ipairs(M.DMG_SKIP)do if l:find(w,1,true)then return false end end
 return true
end
function M.damageFields(a)
 local cls;pcall(function()cls=a:GetClass()end)
 local ck=valid(cls)and name(cls)or'?';local c=dmgCache[ck];if c then return c.list,c.kinds end
 local list,kinds,seen,found={},{},{},{}
 for _,f in ipairs(M.DAMAGE)do list[#list+1]=f;seen[f]=true end
 local st=cls
 for _=1,24 do
  if not valid(st)then break end
  local sn='';pcall(function()sn=st:GetFName():ToString()end);if sn=='Character'or sn=='Pawn'or sn=='Actor'or sn=='Object'then break end
  pcall(function()st:ForEachProperty(function(fp)
   local n=fp:GetFName():ToString();local k=M.NUM_KINDS[fp:GetClass():GetFName():ToString()]
   if k and not seen[n]and M.isDamageName(n)then seen[n]=true;list[#list+1]=n;kinds[n]=k;found[#found+1]=n end
  end)end)
  local sup;pcall(function()sup=st:GetSuperStruct()end);st=sup
 end
 dmgCache[ck]={list=list,kinds=kinds}
 local shown={};for _,n in ipairs(list)do local v=prop(a,n);if type(v)=='number'then shown[#shown+1]=n..'='..string.format('%.4g',v)end end
 log('NPC_POWER damage fields '..(ck:match('([%w_]+)$')or ck)..': '..(#shown>0 and table.concat(shown,' ')or'none found')..(#found>0 and(' (new: '..table.concat(found,',')..')')or''))
 return list,kinds
end
-- job 1473: the biggest scaled damage value of an NPC (job 1472 hit check: the clipped melee hit is completed with it)
function M.meleeDamageOf(a)
 local best=0;local list=M.damageFields(a)
 for _,n in ipairs(list)do local l=n:lower();if not(l:find('projectile',1,true)or l:find('beam',1,true)or l:find('extinction',1,true)or l:find('original',1,true))then
  local v=tonumber(prop(a,n));if finite(v)and v>best then best=v end end end
 return best
end
function M.apply(a)
 if not context()then return false,'not-npc'end
 local isN,why=isNPC(a);if not isN then M.stat('skip:'..tostring(why));return false,'not-npc'end -- job 2179 NPC_SUBLEVEL: reason counted
 local key=name(a);local isB=M.isBoss(a);local target=isB and M.BOSS_FACTOR or M.FACTOR;local prior=priorFactor(a) -- CLAUDE 2480 BOSS_X10: isB kept (with x10 off a boss total = the NPC total)
 if prior==target then if not(known[key]and valid(known[key].actor))then local bd=known[key]and known[key].baseDmg;if not bd then local d=tonumber(prop(a,'Damage'));if finite(d)and d>0 then bd=d/target end end;known[key]={actor=a,total=target,baseDmg=bd}end;return false,'already-scaled'end -- CLAUDE 2907: baseDmg kept -- job 1534: back in the ledger after a dropped handle (int32 hit fix / REKABET need it)
 local factor=target/prior
 local old=known[key]
 if old and valid(old.actor)and old.total==target then return false,'already-scaled'end
 local writes={}
 local dmgList,dmgKinds=M.damageFields(a) -- job 1473: the class's own damage properties too
 for _,fields in ipairs({M.HEALTH,dmgList})do for _,field in ipairs(fields)do
  local v=prop(a,field)
  if finite(v)and v>0 then
   local scaled
   if field:find('64',1,true)and math.type and math.type(v)=='integer'then
    if factor>=1 then local f=math.floor(factor);scaled=v<=math.maxinteger//f and v*f or math.maxinteger
    else scaled=math.max(1,v//math.floor(1/factor+.5))end
   elseif dmgKinds[field]=='int'and math.type and math.type(v)=='integer'then scaled=math.max(1,math.min(2147483647,math.floor(v*factor+.5))) -- job 1473 int32
   else scaled=v*factor end
   assert(finite(scaled),'NPC stat overflow: '..field)
   writes[#writes+1]={key=field,before=v,after=scaled}
  end
 end end
 if #writes==0 then return false,'no-stats'end
 local done=0;local ok,e=pcall(function()
  for i,row in ipairs(writes)do
   assert(prop(a,row.key)==row.before,'NPC stat changed during transaction')
   a:SetPropertyValue(row.key,row.after);done=i
   assert(prop(a,row.key)==row.after,'NPC stat readback mismatch: '..row.key)
  end
 end)
 if not ok then
  for i=done,1,-1 do local row=writes[i];if prop(a,row.key)==row.after then pcall(function()a:SetPropertyValue(row.key,row.before)end)end end
  return false,tostring(e)
 end
 -- Persistent runtime actor tag prevents repeat scaling across scans, streaming and module reloads.
 local tags={};local raw=prop(a,'Tags');local tagOK=pcall(function()
  local function add(v)local ok,item=pcall(function()return v:get()end);if ok then v=item end;tags[#tags+1]=FName(type(v)=='string'and v or v:ToString())end
  if type(raw)=='table'and type(raw.ForEach)~='function'then for _,v in ipairs(raw)do add(v)end
  elseif raw then raw:ForEach(function(_,v)add(v)end)end
  local kept={};for _,t in ipairs(tags)do local s=t:ToString();if not s:find('^'..MARKER)and s~=LEGACY_MARKER then kept[#kept+1]=t end end
  kept[#kept+1]=FName(MARKER..tostring(target));a:SetPropertyValue('Tags',kept)
 end)
 if not tagOK and not failures.tags then failures.tags=true;log('NPC_POWER actor marker unavailable; per-world ledger remains active')end
 do local bd;for _,row in ipairs(writes)do if row.key=='Damage'then bd=row.before/prior end end;if not bd and old then bd=old.baseDmg end -- CLAUDE 2907 STABLE_DAMAGE: unscaled Damage
  known[key]={actor=a,total=target,baseDmg=bd}end;changed=changed+1
 if changed<=M.APPLY_LOGS then local db,da;for _,row in ipairs(writes)do if row.key=='Damage'then db,da=row.before,row.after end end -- job 1472 sample: Damage before -> after
  log('NPC_POWER '..(isB and'BOSS 'or'NPC ')..'total x'..target..' applied x'..string.format('%.6g',factor)..(prior~=1 and(' (rescaled from x'..prior..')')or'')..' '..key..' fields='..#writes..(db and string.format(' sample Damage %.4g -> %.4g',db,da)or' (no Damage field)'))end
 return true
end
-- job 2179 NPC_SUBLEVEL diagnostics: per-scan line (class, FindAllOf result, found / newly queued, ms) and every 10 s a summary of what
--  the queue did (applied / already-scaled / skip:<reason> / drop), each budgeted (SCAN_LOGS / STAT_LOGS per world and after a level change).
M.SCAN_LOGS=9;M.STAT_LOGS=12;M.STAT_EVERY=10
local diag={scans=0,stats=0,counts={},at=0}
function M.stat(k)diag.counts[k]=(diag.counts[k]or 0)+1 end
function M.scanLog(cls,okList,found,queued,ms,err)
 if diag.scans>=M.SCAN_LOGS and ms<20 then return end;diag.scans=diag.scans+1
 log(string.format('NPC_POWER SCAN %s %s found=%d queued=%d pending=%d %.1fms',cls,okList and'ok'or('nil '..tostring(err or'')),found,queued,pendingCount,ms))
end
function M.statFlush(now)
 if now<diag.at then return end;diag.at=now+M.STAT_EVERY;if next(diag.counts)==nil or diag.stats>=M.STAT_LOGS then diag.counts={};return end
 local t={};for k,v in pairs(diag.counts)do t[#t+1]=k..'='..v end;table.sort(t);diag.counts={};diag.stats=diag.stats+1
 log('NPC_POWER QUEUE '..table.concat(t,' ')..' (x'..M.FACTOR..' / boss x'..M.BOSS_FACTOR..')')
end
function M.diagReset()diag.scans=0;diag.stats=0;diag.counts={};diag.at=0 end
local function enqueue(a)
 if not valid(a)or not valid(character)or not a:IsA(character)then return end;local key=name(a);if key:find('Default__',1,true)then return end
 if pending[key]or known[key]and valid(known[key].actor)then return end
 if pendingCount>=M.MAX_PENDING then return end;pendingCount=pendingCount+1
 if cool[key]and os.clock()<cool[key]and os.clock()>=cool[key]-M.REFUSE_COOL-1 then pendingCount=pendingCount-1;return end -- job 2189 NPC_FAST: refused recently
 pending[key]={actor=a,ready=os.clock(),tries=0};return true -- job 2179 NPC_SUBLEVEL: true = newly queued -- job 2189: tried at once (was +0.5 s)
end
local function drop(key)if pending[key]then pending[key]=nil;pendingCount=pendingCount-1 end end
local levelAt=0
local function setLevel(v,why)
 M.level=v;M.FACTOR=M.LEVELS[v][1];M.BOSS_FACTOR=M.bossX10 and M.LEVELS[v][2]>M.LEVELS[v][1] and math.floor(M.LEVELS[v][1]*M.BOSS_MULT+.5)or M.LEVELS[v][1] -- CLAUDE 2480 BOSS_X10 / CLAUDE 2550 BOSS_X2_5 (user 23.11 15:47: boss extra x10 -> x2.5; WEAKLING still x1)
 log(string.format('NPC_POWER DIFFICULTY %s (%s): NPC x%d / boss x%d (BOSSLAR x2.5 %s)',M.LEVELS[v][3],why,M.FACTOR,M.BOSS_FACTOR,M.bossX10 and'ON'or'OFF'))
end
-- CLAUDE 2908 NPC_STORY (user 26.11 12:49 'hepsini yap'; UE4SS.log 12:45-12:47: RazulRevenge_FullPower_C, the boss after the RazulTransform
--  cutscene in UniversalPrison, fought with its vanilla Damage 15 at ZENO - no 'applied' / 'skipped' line for it at all):
--  1) when the player pawn comes back after a cutscene / menu pawn, a full rescan at once (burst, refusal cool-downs cleared);
--  2) NEAR: every second every NPC within 100 m (the three families, every 3 s all Characters) that is not scaled yet is scaled at once
--     - so the lock-on / VS target is never left vanilla; 3) an NPC near the player that cannot be scaled is logged once with the reason
--     and its health fields ('NPC_POWER NEAR ... not scaled: <why>').
M.NEAR_R=10000;M.NEAR_EVERY=5;M.NEAR_ALL_EVERY=3; -- CLAUDE 2995 NEAR_LIGHT (user 26.11 14:08 'neden her saniye kontrol ediyor ki bu bir yuk'): 5 s, the all-Characters pass only on demand (pawn back after a cutscene / a hit with no scaled attacker near, max every 2 s)
M.NEAR_LOGS=20;M.nearAt=0;M.nearAllAt=0;M.nearLog={};M.nearN=0
local function hpInfo(a)local t={};for _,k in ipairs({'Health','HealthAI','Health64','HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HP','Damage'})do local v=prop(a,k);if type(v)=='number'then t[#t+1]=k..'='..string.format('%.4g',v)end end;return #t>0 and table.concat(t,' ')or'no health / damage field'end
function M.nearTick(now)
 if now<M.nearAt and now>=M.nearAt-M.NEAR_EVERY-1 then return end;M.nearAt=now+M.NEAR_EVERY
 local pawn=context();if not pawn then return end
 local P;pcall(function()P=pawn:K2_GetActorLocation()end);if not P then return end
 local fams={'ALS_BaseCharacter_C','Dajir_Character_C','Insect_Character_C'}
 if M.nearFull then M.nearFull=nil;fams[#fams+1]='Character'end -- CLAUDE 2995: on demand only (was every 3 s)
 local seen,cand={},{}
 for _,c in ipairs(fams)do local ok,list=pcall(FindAllOf,c);if ok and type(list)=='table'then for _,a in ipairs(list)do local k;pcall(function()k=name(a)end)
  if k and not seen[k]then seen[k]=true;local q;pcall(function()q=a:K2_GetActorLocation()end)
   if q then local d=math.sqrt((q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2);if d<=M.NEAR_R then cand[#cand+1]={a=a,k=k,d=d}end end end end end end
 for _,c in ipairs(cand)do local row=known[c.k]
  if not(row and valid(row.actor))then
   local okI,isN,why=pcall(isNPC,c.a)
   if okI and isN then local called,ok,reason=pcall(M.apply,c.a)
    if called and ok then drop(c.k);M.stat('applied-near');if M.nearN<M.NEAR_LOGS then M.nearN=M.nearN+1;log(string.format('NPC_POWER NEAR %s %.0f m was not scaled -> scaled now (x%s) (job 2908)',c.k:match('^(%S+)')or c.k,c.d/100,tostring(known[c.k]and known[c.k].total)))end
    elseif not M.nearLog[c.k]and M.nearN<M.NEAR_LOGS then M.nearLog[c.k]=true;M.nearN=M.nearN+1;log(string.format('NPC_POWER NEAR %s %.0f m not scaled: %s | %s (job 2908)',c.k:match('^(%S+)')or c.k,c.d/100,tostring(called and reason or ok),hpInfo(c.a)))end
   elseif okI and why~='player'and why~='companion'and why~='dead'and why~='invalid'and why~='class'and not M.nearLog[c.k]and M.nearN<M.NEAR_LOGS then
    M.nearLog[c.k]=true;M.nearN=M.nearN+1;log(string.format('NPC_POWER NEAR %s %.0f m not scaled: %s | %s (job 2908)',c.k:match('^(%S+)')or c.k,c.d/100,tostring(why),hpInfo(c.a)))
   end
  end
 end
end
local function tick()
 local now=os.clock()
 if now>=levelAt then levelAt=now+M.LEVEL_POLL -- job 2189 NPC_FAST (was 1.5 s)
  local v=readLevel();local b=readBoss() -- CLAUDE 2480 BOSS_X10
  if v~=M.level or b~=M.bossX10 then local why=v~=M.level and'changed'or('boss x10 '..(b and'on'or'off'));M.bossX10=b;M.burst=true;setLevel(v,why);known={};pending={};pendingCount=0;failures={};changed=0;scanAt=0;scanIndex=1;M.diagReset()end -- job 2179 NPC_SUBLEVEL: fresh log budget
 end
 -- Claude 2026-11-18 job 1534 STALE_HANDLE: 'known' kept the handle of every scaled NPC and only read them on a player hit
 --  (attackerNear / nearestScaled) - after the NPC died and the GC freed it that read could crash. Now every known handle is checked
 --  every 0.5 s and dropped at the first invalid answer; after a pause (> 1 s) the ledger is rebuilt by the scans (the actor tag still
 --  stops a second scaling; apply puts an already scaled NPC back in the ledger).
 do local gap=M.tickAt and(now-M.tickAt>1 or now<M.tickAt);M.tickAt=now
  if gap then known={};for k in pairs(pending)do drop(k)end;M.sweepAt=now+.5
  elseif now>=(M.sweepAt or 0)then M.sweepAt=now+.5;for k,row in pairs(known)do if not valid(row.actor)then known[k]=nil end end end end
 if not context()then M.noCtx=true;return end
 if M.noCtx then M.noCtx=nil;M.burst=true;scanAt=0;for k in pairs(cool)do cool[k]=nil end;M.nearAt=0;M.nearFull=true;log('NPC_POWER player pawn back (cutscene / menu pawn over) -> full rescan now (job 2908)')end
 pcall(M.nearTick,now) -- CLAUDE 2908 NPC_STORY
 pcall(M.statFlush,now) -- job 2179 NPC_SUBLEVEL
 -- One family scan at a time. Spawn notifications (FinishSpawningActor hook) handle deferred spawns immediately.
 if now>=scanAt then
  -- job 2178 NPC_RESCALE (user 21.11 20:49 'mid leveldan divineye cikardim ama bir tane npc den hala 100 kat guclu'ydum'; UE4SS.log 20:37-20:51):
  --  the family scan (ALS_BaseCharacter_C / Dajir_Character_C / Insect_Character_C) never found the 9 Days world NPCs (Wizard / Troll /
  --  Fodder, MagicMage, MinorStaff_character, MinorStaff_Flying ...): spawned ones were scaled only by the FinishSpawningActor hook, placed
  --  ones (sub-level NPCs, the flying staff mages) never, and after a ZORLUK change NOTHING was rescaled (the rescale needs the scan; no
  --  'applied' line after 20:48:03 / 20:49:42). Now one scan of every Character every SCAN_PERIOD (6 s; at once after a level change);
  --  isNPC still filters the player, companions, dummies, dead / other-world actors. Same budget: BATCH per 0.2 s tick, 2 ms.
  -- job 2179: back to the three families of job 1534 (the same lists TEMPO / punch use and that DO return the sub-level NPCs - the 2178
  --  premise was wrong, see isNPC); one FindAllOf per tick, 1 s apart, SCAN_PERIOD per round. Each scan is timed and (budgeted) logged.
  local classes={'ALS_BaseCharacter_C','Dajir_Character_C','Insect_Character_C'} -- job 2179 NPC_SUBLEVEL (2178: {'Character'})
  local t0=os.clock()
  for _=1,(M.burst and #classes or 1)do -- job 2189 NPC_FAST: burst = all three families in this tick (start of a world, level change)
  local ts=os.clock();local ok,list=pcall(FindAllOf,classes[scanIndex]);local found,queued=0,0
  if ok and type(list)=='table'then for _,a in ipairs(list)do found=found+1;if enqueue(a)then queued=queued+1 end end end
  M.scanLog(classes[scanIndex],ok and type(list)=='table',found,queued,(os.clock()-ts)*1000,ok and''or tostring(list))
  if M.burst then scanIndex=scanIndex%#classes+1 end
  end;M.burst=false
  scanIndex=scanIndex%#classes+1;scanAt=now+(((os.clock()-t0)*1000>M.SCAN_SLOW_MS)and 1 or M.SCAN_STEP) -- job 2189 NPC_FAST (was 1 s apart + SCAN_PERIOD per round)
 end
 local budget=M.BATCH;local began=os.clock();local processed=0
 for key,row in pairs(pending)do
  if budget<=0 or processed>0 and os.clock()-began>=.002 then break end
  if now>=row.ready then
   budget=budget-1;processed=processed+1
   if not valid(row.actor)or row.actor:IsActorBeingDestroyed()or players[key]or not sameWorld(row.actor)then drop(key);M.stat('drop:gone/player/old-world') -- job 2179 NPC_SUBLEVEL
   else
    local called,ok,reason=pcall(M.apply,row.actor)
    if called and(ok or reason=='already-scaled')then drop(key);M.stat(ok and'applied'or'already-scaled') -- job 2179 NPC_SUBLEVEL
    else
     row.tries=row.tries+1;row.ready=now+M.RETRY -- job 2189 NPC_FAST (was 0.5 s)
     if row.tries>=M.TRIES then drop(key);cool[key]=now+M.REFUSE_COOL
      if not called or reason~='not-npc'and reason~='no-stats'then if not failures[key]then failures[key]=true;log('NPC_POWER skipped '..key..': '..tostring(called and reason or ok))end end
     end
    end
   end
  end
 end
end
-- Claude 2026-11-14 job 1472 NPC_DAMAGE_FIX (user: 'zorluk ... hasarlari artmiyor, bir sey engel oluyor olabilir'). ROOT CAUSE: the native
--  NPC melee hit (Dajir_Character ubergraph -> player HealthMinus(FTrunc(Damage)) / HealthMinusFlying(FTrunc(Damage)), the same path the
--  job 1414b companion fix found) truncates the damage to int32: every hit of an NPC whose scaled Damage is above 2^31 (2.147e9) lands as
--  exactly 2^31. So from the level where 'NPC Damage x difficulty' passes 2.147e9 every higher ZORLUK (and the boss x10) hit the player for
--  the SAME 2.147e9 - the scaling itself (fields, readback, tags) works. Fix: the player's health is watched every 0.1 s; a drop that is an
--  exact multiple k of 2^31 next to (7 m) a scaled NPC whose Damage is above 2^31 gets the rest applied from Lua: k x Damage / prime
--  (ChargedDef? / Prime halving like native) - drop, never while Invincible (dodge / transformation), a lethal rest goes through one native
--  HealthMinus(1) (death, sounds). Projectile / beam damage is not truncated by that path and stays native.
--  Logs: NPC_POWER sample (Damage before -> after on scaling), NPC_POWER HIT (first 10 hits per world: player drop, nearest NPC, its
--  Damage, difficulty), NPC_POWER INT32_CLIP (each corrected hit, first 20).
M.INT=2147483648;M.HIT_RANGE=700;M.HIT_LOGS=10;M.CLIP_LOGS=20
local hit={hp=nil,owner=nil,world=nil,logs=0,clips=0}
M.hitState=hit
-- pure: number of int32-clipped native hits in one health drop (0 = not that pattern)
function M.clipHits(drop)
 drop=tonumber(drop);if not(finite(drop)and drop>=M.INT-2)then return 0 end
 local k=math.floor(drop/M.INT+.5);if k>=1 and math.abs(drop-k*M.INT)<=2*k then return k end;return 0
end
-- pure: damage still owed after k clipped hits of an NPC with this Damage (div = prime / charged defence)
function M.clipExtra(drop,k,damage,div)
 damage=tonumber(damage);div=tonumber(div)or 1;if not(finite(damage)and damage>0 and(k or 0)>=1 and finite(drop))then return 0 end
 if not(finite(div)and div>=1)then div=1 end
 return math.max(0,math.min(3e38,k*damage/div)-drop)
end
local function nearestScaled(P)
 local best,bd=nil,M.HIT_RANGE*M.HIT_RANGE
 for k,row in pairs(known)do local a=row.actor;if not valid(a)then known[k]=nil end -- job 1481 PERF: destroyed NPCs leave the list
  if valid(a)and prop(a,'dead?')~=true then local ok,q=pcall(function()return a:K2_GetActorLocation()end)
   if ok and q then local d=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2;if d<bd then best,bd=a,d end end end end
 return best,math.sqrt(bd)
end
-- Claude 2026-11-14 job 1475 NPC_HIT_SCALE (user test 11:46-11:54: still no more damage). UE4SS.log: the NPC damage properties ARE scaled
--  (Fodder / Troll 'sample Damage 2 -> 2000 -> 2e+05 -> 2e+10', Wizard has none) and the knockback reads the scaled power, but every NPC
--  hit on the player takes exactly 1 health at every ZORLUK (NPC_POWER HIT player -1 ... Damage 2e+05 / 2e+10; no INT32_CLIP). So the
--  9 Days NPC hit does not use the NPC's Damage property at all for the player's loss (the vanilla Fodder Damage 2 also took 1): the
--  amount comes from the attack itself (a per-hit value fixed in the Blueprint), not from anything we can scale on the NPC.
--  Fix: the difficulty is applied to the health the player really loses. A health drop with a scaled hostile NPC near (7 m, ranged
--  attackers 40 m) is held 0.25 s so the dodge (INSTINCT write-back), TAKE and the damage-reduction passives settle first; the final
--  loss is then multiplied: extra = loss x (that NPC's total multiplier - 1) (bosses carry their x10 total). Not while the player is
--  Invincible (dodge / transformation), never for Numpad 3 companions (not scaled here) or friendly NPCs (RealmAlly), finite only; a
--  lethal hit goes through one native HealthMinus(1) (the game's death). A loss that already matches the NPC's scaled Damage (an NPC
--  class whose hit does use it) gets nothing extra; an int32-clipped one (2^31) gets the job 1472 rest.
--  Diagnostics: the first 8 native HealthMinus / HealthMinusFlying calls on the player are logged with their arguments
--  ('NPC_POWER native HealthMinus(...)'), each scaled hit: 'NPC_POWER HIT player loss ... x<total> -> +<extra> (factor)'.
M.SETTLE=.25;M.NEAR=700;M.FAR=4000
local pend=nil
-- pure: extra damage for one settled loss; why = factor | clip | native | none
-- Claude 2026-11-14 job 1477 NPC_HIT_FIXED_ONLY: the multiplier only for classes whose native hit is a small fixed amount (<= FIXED_MAX
--  health, the Fodder / Troll / Wizard hits); any native hit > FIXED_MAX marks the class 'native' for the session (Ayazum: its hits
--  already follow its scaled Damage / the player's health) -> never extra. One log line per class and decision.
-- Claude 2026-11-14 job 1478 NPC_HIT_LEARN (replaces the job 1477 '> 10 = native' rule): a class is 'native' only when its native losses
--  demonstrably follow the difficulty: two samples at totals >= 10x apart whose losses differ by the same ratio (+-25 %). Until then
--  the multiplier applies (Ayazum 12:20: native -2e8 = its unscaled Damage while the scaled one was 2e14). One log line per decision.
M.FIXED_MAX=10;M.classMode={};M.classSamples={}
function M.classDecide(cls,drop,dmg,factor)
 local c=M.classMode[cls];drop=tonumber(drop)or 0;factor=tonumber(factor)or 1
 if c=='native'then return'native'end
 local S=M.classSamples[cls]or{};M.classSamples[cls]=S
 for _,s in ipairs(S)do
  local fr=factor/s.f;local far=fr>=10 or fr<=.1
  if far and s.d>0 and drop>0 then local got=drop/s.d
   if got>=fr*.75 and got<=fr*1.33 then M.classMode[cls]='native'
    log(string.format('NPC_POWER class %s: native hit follows the difficulty (%.6g at x%.6g, %.6g at x%.6g) -> no extra for this class',tostring(cls),s.d,s.f,drop,factor));return'native'end end
 end
 if #S<24 then S[#S+1]={f=factor,d=drop}end
 if c~='applied'then M.classMode[cls]='applied';log(string.format('NPC_POWER class %s: native hit %.6g does not follow the difficulty (x%.6g, Damage %.4g) -> multiplier applied (re-checked at other levels)',tostring(cls),drop,factor,tonumber(dmg)or 0))end
 return'applied'
end
function M.extraFor(loss,factor,dmg,div,cls,drop)
 loss=tonumber(loss);factor=tonumber(factor)
 if not(finite(loss)and loss>0 and finite(factor)and factor>1)then return 0,'none'end
 if cls~=nil and M.classDecide(cls,drop or loss,dmg,factor)=='native'then return 0,'native class'end -- job 1477 / 1478
 local d=tonumber(dmg)or 0;div=tonumber(div)or 1;if not(finite(div)and div>=1)then div=1 end
 local k=M.clipHits(loss);if k>0 and d>M.INT then return M.clipExtra(loss,k,d,div),'clip'end
 if finite(d)and d>0 then local per=d/div;if loss>=per*.9 and loss<=per*1.1*math.max(1,math.floor(loss/per+.5))then return 0,'native'end end
 return math.min(3e38,loss*(factor-1)),'factor'
end
function M.totalOf(a)local r=known[name(a)];return r and tonumber(r.total)or 1 end -- job 1493: the difficulty total of one NPC (REKABET guard applies its hits from Lua)
-- job 2189: queued (not yet scaled) NPCs near the player, same ranges as attackerNear
function M.unscaledNear(P)
 local best,bd,bestF,bf=nil,M.NEAR*M.NEAR,nil,M.FAR*M.FAR
 for _,row in pairs(pending)do local a=row.actor
  if valid(a)and sameWorld(a)and prop(a,'dead?')~=true and prop(a,'RealmAlly')~=true then local ok,q=pcall(function()return a:K2_GetActorLocation()end)
   if ok and q then local d=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2;if d<bd then best,bd=a,d end;if d<bf then bestF,bf=a,d end end end end
 if best then return best,math.sqrt(bd)end;if bestF then return bestF,math.sqrt(bf)end
end
local function attackerNear(P)
 local best,bd,bestF,bf=nil,M.NEAR*M.NEAR,nil,M.FAR*M.FAR
 for key,row in pairs(known)do local a=row.actor;if not valid(a)then known[key]=nil end -- job 1481 PERF
  if valid(a)and prop(a,'dead?')~=true and prop(a,'RealmAlly')~=true then local ok,q=pcall(function()return a:K2_GetActorLocation()end)
   if ok and q then local d=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2
    if d<bd then best,bd=a,d end;if d<bf then bestF,bf=a,d end end end end
 if best then return best,math.sqrt(bd)end
 if bestF then return bestF,math.sqrt(bf)end
end
local function hookNative(owner,pawn)
 if hit.hooked or type(RegisterHook)~='function'then return end;hit.hooked=true;hit.hm=0
 if not M.NATIVE_HOOKS then return end -- job 2189 NPC_FAST: diagnostic only, 353-372 ms of failed StaticFindObject -> off
 local done={};local h0=os.clock() -- job 2179 NPC_SUBLEVEL: timed (the 21:06:48 SLOW_LOOP 353 ms sat on this one-time hook pass)
 for _,o in ipairs({owner,pawn})do
  local cls;pcall(function()cls=o:GetClass()end)
  for _=1,12 do
   if not valid(cls)then break end
   local p=name(cls):match('^%S+%s+(.+)$')
   for _,fn in ipairs({'HealthMinus','HealthMinusFlying'})do
    if p and not done[fn]and valid(StaticFindObject(p..':'..fn))then done[fn]=true
     pcall(RegisterHook,p..':'..fn,function(ctx,...)
      if hit.hm>=8 then return end;hit.hm=hit.hm+1
      local args={};for _,v in ipairs({...})do local ok,x=pcall(function()return v:get()end);if not ok then x=v end
       args[#args+1]=(type(x)=='userdata'and(name(x):match('^(%S+)')or'?'))or tostring(x)end
      log('NPC_POWER native '..fn..'('..table.concat(args,', ')..')')
     end)
    end
   end
   local sup;pcall(function()sup=cls:GetSuperStruct()end);cls=sup
  end
 end
 log('NPC_POWER native hit hooks: '..(done.HealthMinus and'HealthMinus 'or'')..(done.HealthMinusFlying and'HealthMinusFlying'or'')..((done.HealthMinus or done.HealthMinusFlying)and''or'none found')..string.format(' (%.0f ms)',(os.clock()-h0)*1000))
end
-- CLAUDE 2905 DEATH_LOG (user 26.11 11:57 'oncelikle 3'u kur hizlica neyin sebep oldugunu bilelim'; 11:53 one-shot in MUI by a Razul 560x
--  weaker, the killing lines were hidden by the log throttle): every 20 ms the player's health is sampled; each change goes into a ring
--  buffer (last 60: health before -> after, % of max, Invincible, nearest scaled NPC + distance + its difficulty total) together with
--  this module's own writes (difficulty extra, lethal HealthMinus(1)). When the health reaches 0 the whole buffer is printed past the
--  throttle ('[GokuMod] DEATH_LOG ...'). Read-only for the game except what was already there.
M.DL={buf={},max=60}
local function dlRaw(s)local p=_G.GokuRawPrint or print;pcall(p,'[GokuMod] DEATH_LOG '..s..'\n')end
function M.dlPush(s)local b=M.DL.buf;b[#b+1]=string.format('%.3f %s',os.clock(),s);if #b>M.DL.max then table.remove(b,1)end end
function M.dlDump(why)local b=M.DL.buf;dlRaw('=== '..why..' | last '..#b..' events, oldest first (os.clock s) ===');for _,l in ipairs(b)do dlRaw(l)end;dlRaw('=== end ===');M.DL.buf={}end
function M.dlTick()
 local pawn=context();if not pawn then M.DL.hp=nil;return end
 local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
 local hp=tonumber(prop(owner,'HealthPlayer'));if not finite(hp)then return end
 local D=M.DL;local mx=tonumber(prop(owner,'HealthMaximumPlayer'))or 0;local was=D.hp;D.hp=hp
 if D.peak then D.peak=math.max(D.peak,hp)end -- CLAUDE 2906 DODGE_RACE: highest health seen since the last hit (20 ms samples)
 if was and hp~=was then
  local P;pcall(function()P=pawn:K2_GetActorLocation()end)
  local a,dist;if P then pcall(function()a,dist=attackerNear(P)end)end
  local row=a and known[name(a)]
  M.dlPush(string.format('health %.6g -> %.6g (%+.6g = %+.3g %% of max %.6g) Invincible=%s nearest=%s %.1f m total x%s',was,hp,hp-was,mx>0 and(hp-was)/mx*100 or 0,mx,tostring(prop(owner,'Invincible')),a and(name(a):match('^(%S+)')or'?')or'-',(tonumber(dist)or 0)/100,row and tostring(row.total)or'-'))
  if was>0 and hp<=0 then M.dlDump(string.format('PLAYER DIED: health %.6g -> %.6g (max %.6g)',was,hp,mx))end
 end
end
-- CLAUDE 2907 STABLE_DAMAGE + WEAK_DAMAGE (user 26.11 12:22 'olur ikisini de yap'; DEATH_LOG 12:17: the int32-clip rest used Razul's live
--  'NPC Damage 1.19e14' while its scaled Damage is 3 x 2.5e9 = 7.5e9 -> 24 clipped hits = +2.86e15 = 8 x the player's health):
--  1) STABLE: the per-hit damage of the difficulty rest is the NPC's unscaled Damage (recorded when it was scaled) x its difficulty
--     total - never a larger live value (a skill that raises Damage for a moment, a value stacked by rescaling).
--  2) WEAK: an attacker weaker than the player (power = sqrt(max health x best damage), the goku_cs_punch / STUN_GUARD measure, ratio
--     r = attacker / player) adds only extra x r, and one hit (native + extra) never takes more than r x 25 % of the max health (r = 0.0018
--     -> at most 0.045 %). r >= 1: unchanged. Off with Mods/GokuMod/weak_damage.txt = off.
M.WEAK_CAP=.25;M.WEAK_FILE='Mods/GokuMod/weak_damage.txt'
M.PDMG={'Damage','MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','ExtinctionDamage'}
function M.stableDamage(a,row,factor)
 local live=M.meleeDamageOf and M.meleeDamageOf(a)or(tonumber(prop(a,'Damage'))or 0)
 local b=row and tonumber(row.baseDmg);factor=tonumber(factor)
 if finite(b)and b>0 and finite(factor)and factor>0 then local s=b*factor;if finite(s)and(not(finite(live)and live>0)or live>s)then return s end end
 return live
end
function M.weakOn()local f=io.open(M.WEAK_FILE,'r');if not f then return true end;local t=(f:read('*l')or''):lower();f:close();return not t:find('off',1,true)end
function M.playerPower(g)
 local hp=tonumber(prop(g,'HealthMaximumPlayer'));if not(finite(hp)and hp>0)then return nil end
 if hp>=1.9e9 then local buf=prop(g,'SaveBuffer');local base=valid(buf)and tonumber(prop(buf,'HealthNumberStat'))or nil;local fm=tonumber(prop(g,'TransformMultipler'))
  if finite(base)and base>0 and finite(fm)and fm>0 then local v=math.max(6,math.min(1.9e9,base))*fm;if finite(v)and v>hp then hp=v end end end
 local fr=1;pcall(function()fr=tonumber(require('goku_power_fraction').fraction())or 1 end);if fr==0 then return 1e-150 end
 local d=0;for _,k in ipairs(M.PDMG)do local v=tonumber(prop(g,k));if finite(v)and v>d then d=v end end
 if d<=0 then return nil end;local pr=math.sqrt(hp*fr)*math.sqrt(d);if finite(pr)and pr>0 then return pr end
end
function M.actorPower(a)
 local hp;for _,k in ipairs({'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})do local v=tonumber(prop(a,k));if finite(v)and v>0 then hp=v;break end end
 if not hp then for _,k in ipairs({'Health','HealthAI','Health64'})do local v=tonumber(prop(a,k));if finite(v)and v>0 then hp=v;break end end end
 local d=0;for _,k in ipairs(M.PDMG)do local v=tonumber(prop(a,k));if finite(v)and v>d then d=v end end
 local row=known[name(a)];if row and tonumber(row.baseDmg)and tonumber(row.total)then local s=row.baseDmg*row.total;if finite(s)and s>0 and(d<=0 or d>s)then d=s end end
 if not(hp and d>0)then return nil end;local pr=math.sqrt(hp)*math.sqrt(d);if finite(pr)and pr>0 then return pr end
end
function M.hitRatio(owner,a)local pp,ap;pcall(function()pp=M.playerPower(owner)end);pcall(function()ap=M.actorPower(a)end);if pp and ap and pp>0 then return ap/pp end end
function M.hitTick()
 local pawn=context();if not pawn then hit.hp=nil;pend=nil;return end
 local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
 local hp=tonumber(prop(owner,'HealthPlayer'));if not finite(hp)then hit.hp=nil;pend=nil;return end
 do local mx=tonumber(prop(owner,'HealthMaximumPlayer'));if hit.mx and mx~=hit.mx then hit.maxAt=os.clock();if pend then pend=nil end end;hit.mx=mx end -- job 1478: a max-health change (form) is no hit
 local key=name(owner);if hit.owner~=key or hit.world~=world then hit.owner=key;hit.world=world;hit.hp=hp;hit.logs=0;hit.clips=0;pend=nil;pcall(hookNative,owner,pawn);return end
 local now=os.clock()
 if pend then
  if now-pend.at<M.SETTLE and now>=pend.at then return end
  local p=pend;pend=nil;hit.hp=hp
  local loss=p.before-hp
  if not(loss>0)then M.dlPush(string.format('native hit -%.6g by %s undone by dodge / passives -> no extra',p.drop,p.cls)) -- CLAUDE 2905
   if hit.logs<M.HIT_LOGS then hit.logs=hit.logs+1;log(string.format('NPC_POWER HIT %s: native -%.6g, after dodge / passives nothing lost -> no extra',p.cls,p.drop))end;return end
  -- CLAUDE 2906 DODGE_RACE (user 26.11 12:17, DEATH_LOG 12:17:32: MUI dodge undid every Razul hit within ~50 ms, but the 0.25 s settle read
  --  the health in the dip of the NEXT hit -> 'loss 5.15e10' (24 x 2^31) -> int32-clip rest x2.5e9 = +2.86e15 -> LETHAL HealthMinus(1)):
  --  when the health came back to its level before the hit at any 20 ms sample in between, the dodge / passives undid it -> no extra.
  do local pk=M.DL.peak;M.DL.peak=nil
   if pk and pk>=p.before-math.max(1,math.abs(p.before)*1e-9)then M.dlPush(string.format('hit -%.6g by %s: health came back to %.6g after it (dodge write-back) -> no extra (job 2906)',loss,p.cls,pk));return end end
  if prop(owner,'Invincible')==true then return end
  local extra,why=M.extraFor(loss,p.factor,p.dmg,p.div,p.cls,p.drop) -- job 1477: per class
  do local okA,AI=pcall(require,'goku_companion_ai');if okA and type(AI)=='table'and type(AI.rekLimitExtra)=='function'then local okX,x=pcall(AI.rekLimitExtra,loss,extra,owner);if okX and tonumber(x)then extra=tonumber(x)end end end -- job 1486 REKABET_CAP
  if extra>0 and finite(extra)and M.weakOn()then local r=M.hitRatio(owner,p.a) -- CLAUDE 2907 WEAK_DAMAGE
   if r and r<1 then local mx=tonumber(prop(owner,'HealthMaximumPlayer'))or 0;local e2=math.max(0,math.min(extra*r,mx*r*M.WEAK_CAP-loss))
    M.dlPush(string.format('WEAK ATTACKER %s power x%.3g of mine: extra %.6g -> %.6g (x r, one hit <= %.3g %% of max)',p.cls,r,extra,e2,r*M.WEAK_CAP*100))
    if(hit.weakLogs or 0)<10 then hit.weakLogs=(hit.weakLogs or 0)+1;log(string.format('NPC_POWER WEAK %s power x%.3g of mine: difficulty extra %.6g -> %.6g (one hit <= %.3g %% of max health)',p.cls,r,extra,e2,r*M.WEAK_CAP*100))end
    extra=e2 end end
  if extra>0 and finite(extra)then
   local left=hp-extra
   M.dlPush(string.format('LUA DIFFICULTY EXTRA: settled loss %.6g (native -%.6g) by %s %.1f m x%.6g -> +%.6g (%s), health %.6g -> %.6g%s',loss,p.drop,p.cls,p.dist/100,p.factor,extra,why,hp,left,left>=1 and''or' = LETHAL -> native HealthMinus(1)')) -- CLAUDE 2905 DEATH_LOG
   if left>=1 then owner:SetPropertyValue('HealthPlayer',left)else owner:SetPropertyValue('HealthPlayer',1);pcall(function()owner:SetPropertyValue('Blocking',false)end);pcall(function()owner:HealthMinus(1,false,0,0,p.a,false)end)end -- job 1478: not through the guard branch
   pcall(function()owner:WidgetHealth()end);hit.hp=tonumber(prop(owner,'HealthPlayer'))or left
  end
  if hit.logs<M.HIT_LOGS or(why=='clip'and hit.clips<M.CLIP_LOGS)then if why=='clip'then hit.clips=hit.clips+1 else hit.logs=hit.logs+1 end
   log(string.format('NPC_POWER HIT player loss %.6g (native -%.6g, health %.10g -> %.10g) by %s %.1f m, NPC Damage %.4g, total x%.6g -> +%.6g (%s), health now %.10g',
    loss,p.drop,p.before,hp,p.cls,p.dist/100,p.dmg,p.factor,extra,why,hit.hp))end
  return
 end
 local before=hit.hp;hit.hp=hp
 if before and hp<before and hit.maxAt and os.clock()-hit.maxAt<1 and os.clock()>=hit.maxAt then if(hit.mxLogs or 0)<5 then hit.mxLogs=(hit.mxLogs or 0)+1;log(string.format('NPC_POWER health drop %.6g during a max-health change (form / transformation) -> not a hit, ignored',before-hp))end;return end -- job 1478
 if not before or hp>=before then return end
 local P;pcall(function()P=pawn:K2_GetActorLocation()end);if not P then return end
 local a,dist=attackerNear(P)
 do local u,ud=M.unscaledNear(P) -- job 2189 NPC_FAST: the nearest queued, still unscaled NPC is scaled at its first hit
  if u and(not a or ud<dist)then local okA,applied=pcall(M.apply,u)
   if okA and applied then a,dist=u,ud;M.stat('applied-on-hit');if(hit.firstLogs or 0)<M.FIRST_HIT_LOGS then hit.firstLogs=(hit.firstLogs or 0)+1;log(string.format('NPC_POWER first hit by unscaled %s %.1f m -> scaled now (x%s), this hit gets the extra',name(u):match('^(%S+)')or'?',ud/100,tostring(M.totalOf(u))))end end end end
 if not a then local c=os.clock();if c-(M.fullAt or -9)>2 or c<(M.fullAt or 0)then M.fullAt=c;M.nearAt=0;M.nearFull=true end;return end -- CLAUDE 2995: hit, no scaled attacker near -> one full near check now
 do local okA,AI=pcall(require,'goku_companion_ai');if okA and type(AI)=='table'and AI.rivalHitAt and type(AI.balMode)=='function'and AI.balMode()=='rival'and os.clock()-AI.rivalHitAt<.6 and os.clock()>=AI.rivalHitAt then return end end -- job 1486: a Numpad 3 REKABET rival hit gets no difficulty extra
 local row=known[name(a)];local factor=row and tonumber(row.total)or 1
 if not(factor>1)then return end
 local div=1;pcall(function()local AI=require('goku_companion_ai');local pr=prop(owner,'CurrentPrime');local ps=type(pr)=='string'and pr or pr:ToString();div=AI.primeDiv(ps,prop(owner,'ChargedDef?'))end)
 M.DL.peak=hp -- CLAUDE 2906 DODGE_RACE
 pend={before=before,at=now,a=a,dist=dist,factor=factor,dmg=M.stableDamage(a,row,factor),div=div,drop=before-hp,cls=name(a):match('^(%S+)')or'?'}
end
local function unwrap(v)local ok,o=pcall(function()return v:get()end);return ok and o or v end
function M.start(h,logger)
 if started then return end;helpers=h;log=logger or function()end
 gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');character=StaticFindObject('/Script/Engine.Character');assert(valid(character),'NPC Character class unavailable')
 Travel.arm();Travel.listen(reset)
 local function seen(a)if Travel.blocked()then return end;Travel.queue(function()enqueue(a)end)end
 local count=0
 -- Claude 2026-11-18 job 1534 NOTIFY_THREAD: no NotifyOnNewObject observers any more. They also fired while the async loading thread
 --  built an NPC class (its default object), and the callback then ran Lua + ExecuteInGameThread off the game thread (the Lua-VM crashes
 --  of 14.-17.11 sit in that path). New NPCs come from the FinishSpawningActor hook below and the rotating family scan (SCAN_PERIOD).
 local hooked,why=pcall(RegisterHook,'/Script/Engine.GameplayStatics:FinishSpawningActor',function(_,actor)seen(unwrap(actor))end)
 Travel.loop(200,function()local ok,e=pcall(tick);if not ok and not failures.tick then failures.tick=true;log('NPC_POWER tick '..tostring(e))end end)
 Travel.loop(20,function()pcall(M.dlTick)end) -- CLAUDE 2905 DEATH_LOG
 Travel.loop(100,function()local ok,e=pcall(M.hitTick);if not ok and not failures.hit then failures.hit=true;log('NPC_POWER hit check '..tostring(e))end end) -- job 1472
 M.bossX10=readBoss();setLevel(readLevel(),'start') -- CLAUDE 2480 BOSS_X10
 started=true;log('NPC_POWER ready total NPC x'..M.FACTOR..' / boss x'..M.BOSS_FACTOR..'; player + companions excluded; observers='..count..' deferredSpawn='..tostring(hooked)..(hooked and''or' '..tostring(why)))
end
return M
