-- Claude 2026-11-21 job 2214 MERHAMET_EXEMPT (user: the NPCs whose death the game needs are NOT protected by MERHAMET, so the story and the
--  quests never get stuck). The same file is installed in GokuKameMenu (goku_cs_mercy: damage) and GokuMod (goku_mercy_spare: bonus).
--  An exempt NPC takes normal damage and can die in ACIK and BOSSLAR HARIC, and it is never 'spared' for the bonus.
--  Signals (jobs 2210 / 2214 blueprint scans):
--   1 class: every story / quest blueprint whose own graph binds the death event (OnDeathEvent: Kod, Razul / RazulRevenge, Idris, Afran,
--     Amira, Atom, Icon, StrongestFifth, Sniper Gaurdian, BountyHunter, BombBoss, DecoyBoss, Brute, Helicopter, SpaceShip, Cynthia
--     Dragon, Muzaya, Gluto Mage, DimensionBeing ...), the wave enemy classes WAVES_ARMY1 / WAVEELITES / WAVES_GOBLIN, and goku_cs_punch's
--     story catalogue (same names). The base Dajir_Character binds it for every enemy (EXP) and is NOT on the list.
--   2 quest tags: QuestManagerForest / CheckDajirBoss / SpaceDaySystem find their quest actors with GetAllActorsWithTag
--     (Q1_..Q8_*, QUEST_*, FINALBOSS_*, BOMB_BOSS, DECOYBOSS, GUARDIAN, FORESTENEMIES, AI_01 ...): any NPC carrying such a tag; + 'Story' / 'Quest'.
--   3 the game's own marks: ALS NPC_main = true, Dajir AtomStory = true (a VALUE, false / missing = not story).
--  Claude 2026-11-22 job 2216 MERHAMET_FIX: the job 2214 'story fighter variables' signal is gone - BATTLE_FINISHED / StopBattleHealth / FirstEncounter exist on the base
--   classes of every enemy (log 22.11 12:05: Dajir_Character_C, Insect_Character_Child_C, Elephant, Zebra, Fodder ... were all exempt).
--  Result cached per actor (full name); 'MERCY exempt <class> (<reason>)' logged once per class.
local M={}
M.CLASSES={}
for _,n in ipairs({'StrongestFifth','CynthiaDragon','MuzayaPride_Character2','SpaceShip_Character1','AtomMerged_Character1','Kod_Character1','Kod_Character2',
 'Kod_Character3','Kod_Character4','Kod_Character5','Kod_CharacterMirror','Razul_Character','Razul_Character100Percent','Razul_Null','RazulRevenge_Character1',
 'RazulRevenge_Dimensional','RazulRevenge_FullPower','RazulRevenge_FullPowerNull','RazulRevenge_Mirror','Idris_Character','Idris_Character100Percent',
 'Idris_CharacterRealm','IdrisNull','DimensionBeingPrison','DimensionBeing','Amira_Character100Percent1','Amira_CharacterRealm1','Icon_Character','BruteCharacter',
 'Helicopter_Character','AfranBoss','Afran_Character','Afran_01_Character','Afran_01_CharacterMirror','Afran_01_CharacterRealm','Sniper_Gaurdian_Child',
 'Sniper_Gaurdian_Mirror','Sniper_Gaurdian_Realm','Atom_Character','EnergyAbsorb','EnergyDestroy','DecoyBoss_Character_Child','BombBoss_Character_Child',
 'BountyHunter_01','BountyHunter_02','BountyHunter_03','BountyHunter_04','GlutoMage_Child1','NormalNPC','NPC_Main_01',
 'WAVES_ARMY1','WAVEELITES','WAVES_GOBLIN',
 -- goku_cs_punch M.STORY (job 1377 story protection)
 'BabyfaceAssassin','BlackSuit','CyborgCharacterFlying','CyborgCharacter_Child','Cynthia_Character','DragonArctic_Character_Child1','Electron',
 'EscapedPrisoner_Character1','Ethereal_Character1','GATEKEEPERMIRROR_Child','GENERAL_AD_01','GeneralBoss_Character','GeneralBoss_CharacterFifth',
 'GeneralBoss_CitySaga','GiantApe_Character_Child','Grakzul_Character','Grakzul_Character100','Grakzul_CharacterP2','Grakzul_CharacterP2100','Grakzul_CharacterP3',
 'Grakzul_CharacterP3100','Haytham_Character','Haytham_CharacterFifth','Kod_CharacterMirror','Laith_Character','Laith_CharacterFifth','Mahir_Character2','Mod_1',
 'Mod_2','Mod_3','Mod_4','MuzayaPride2_Character3','MuzayaPride3_Character3','Muzaya_Character1','NobiWarriorOne','NobiWarriorOne100','Nuetron_Character',
 'Odin_Child','PlayerCheatAI_Character1','RAID_BOSS_ONE','RAID_BOSS_TWO','RAID_ELITE','Rep_Character2_Child','RogueDestroyer','Senzusim','SpiritGiantBoss',
 'SpunkDKelly','StaffCharacter_Child','UniversalPrince','UniversalPrincess','Vamp_Character','Vamp_CharacterFifth','Vamp_CharacterFifthFinalCycle'})do M.CLASSES[n..'_C']=true end
M.TAGS={'AI_01','AssassinLoc','BOMB_BOSS','DECOYBOSS','FINALBOSS_01','FINALBOSS_02','FINALBOSS_03','FINALBOSS_DOJO_01','FINALBOSS_DOJO_02','FORESTENEMIES','GUARDIAN',
 'Q1_CLEAR','Q1_P1_COAST','Q1_P1_NPC','Q1_P2_COAST','Q1_P2_NPC','Q1_P3_COAST','Q1_P3_NPC','Q1_P4_COAST','Q1_P4_NPC','Q2_P1','Q2_P2','Q2_P3','Q2_P4','Q2_P5','Q2_P6',
 'Q3_DRAGON','Q3_P1','Q3_P2','Q3_P3','Q3_P4','Q3_P5','Q3_P6','Q3_P7','Q4_P1','Q4_P2','Q4_P3','Q4_P4','Q4_P5','Q4_P6','Q5_MISSION','Q5_P1','Q5_P2','Q5_P3','Q5_P4',
 'Q6_P1','Q6_P2','Q6_P3','Q6_P4','Q7_DAJIR','Q7_P1','Q7_P2','Q7_P3','Q7_P4','Q8_BOSS','Q8_P1','Q8_P2','Q8_P3','Q8_P4','Q8_P5','QUEST_1_DAJIR','Story','Quest'}
-- tag names read from the actor's Tags array (when this UE4SS gives it): the same families by pattern
function M.tagPattern(t)
 t=tostring(t or'')
 return t:match('^Q%d+_')~=nil or t:match('^QUEST_')~=nil or t:match('^FINALBOSS')~=nil or t=='BOMB_BOSS'or t=='DECOYBOSS'or t=='GUARDIAN'or t=='FORESTENEMIES'
  or t=='AI_01'or t=='AssassinLoc'or t=='Story'or t=='Quest'
end
M.STORY_VARS={'BATTLE_FINISHED','StopBattleHealth','FirstEncounter'}
local function valid(o)if o==nil then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function fname(a)local ok,n=pcall(function()return a:GetFullName()end);return ok and n or''end
local function tagged(a,t)local ok,v=pcall(function()return a:ActorHasTag(FName(t))end);return ok and v==true end
-- pure: class name (with _C) -> reason | nil
function M.byClass(cls)if M.CLASSES[cls or'']then return'story class'end end
local cache,logged={},{}
M.cache=cache
function M.reason(a)
 if not valid(a)then return nil end
 local n=fname(a);local c=cache[n];if c~=nil then return c or nil end
 local cls=n:match('^(%S+)')or''
 local r=M.byClass(cls)
 -- job 2216: no variable-existence test (see the header)
 if not r and prop(a,'NPC_main')==true then r='NPC_main'end
 if not r and prop(a,'AtomStory')==true then r='AtomStory'end
 if not r then for _,t in ipairs(M.TAGS)do if tagged(a,t)then r='quest tag '..t;break end end end
 if not r then pcall(function()local tags=prop(a,'Tags');if tags and tags.ForEach then tags:ForEach(function(_,v)if r then return end;local s;pcall(function()s=v:get():ToString()end);if s and M.tagPattern(s)then r='quest tag '..s end end)end end)end
 cache[n]=r or false
 if r and not logged[cls]then logged[cls]=true;local f=M.log or rawget(_G,'GokuMercyLog');if f then pcall(f,'MERCY exempt '..cls..' ('..r..')')end end
 return r
end
function M.exempt(a)return M.reason(a)~=nil end
function M.reset()for k in pairs(cache)do cache[k]=nil end end
return M
