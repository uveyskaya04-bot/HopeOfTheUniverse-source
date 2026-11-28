-- CLAUDE 2690 G_SKILL_GUARD (user 23.11 23:44 'G'ye basinca isinlaniyorum ya, bu Kamehameha vs. animasyonunu bozup sifirliyor, onu yapmasin').
-- Cause: the G combo escape (goku_companion_ai M.gTick) moves the player (K2_SetActorLocation) and then calls Montage_Stop(nil) on the
--  player's AnimInstance = EVERY montage stops, also the Kamehameha dynamic montage; kamehameha_engine b.interrupted then restarts the clip
--  at 0 (the 'animation interrupted (stun/hit), resumed' reset) and the beam stays where the player was.
-- Fix: while one of our beams or a native skill of the player runs, G does nothing (no teleport, no montage stop, no cooldown used);
--  one short toast. Read only when G is pressed (one small file + the player's active montage). GokuMod Lua state.
--  * our beams (Kamehameha, Galick Gun, Final Flash, Special Beam Cannon, Mouth Beam, Gigantic Cannon, Final Kamehameha, Big Bang ...):
--    GokuKameMenu kamehameha_engine writes Mods/GokuKameMenu/player_beam.txt '<phase> <os.clock> <mode>' on every phase (charge / fire /
--    end) and 'none' when it is over (job 1414b bridge). charge / fire count for FRESH s, up to MAX s while a montage still plays;
--    'end' (fire released, the end clip still plays) for END_HOLD s. A line from an older game session (clock far ahead) is ignored.
--  * native skills (Blast menu: Mana Wave, Colossal Blast / Spirit Bomb / Planet Crusher, other ki skills): the player's active native
--    montage name (pawn and its PlayerReference / owner) has a skill word and no melee / hit / dodge word; or colossalattack? is true.
--  Our dynamic montages (AnimMontage_*: stance loops, afterimage, rush clips) are NOT counted here; the beam family uses the bridge.
local M={VERSION=2690,BEAM_FILE='Mods/GokuKameMenu/player_beam.txt',FRESH=20,MAX=120,END_HOLD=4,OTHER=5,TOAST_GAP=1.5,LOGS=10}
M.TEXT='G: teknik suruyor - isinlanma yok'
-- strong words: a skill even if a weak 'skip' word is also in the name (e.g. ColossalThrow)
M.STRONG={'kame','beam','colossal','bomb','galick','spirit','cannon','laser','manawave','mana_wave','creation','extinction','blackhole'}
M.SKIP={'melee','hit','react','block','guard','parry','dodge','dash','teleport','vanish','stun','knock','death','dead','getup','get_up',
 'flinch','powerup','power_up','taunt','land','jump','roll','evade','punch','kick','grab','throw','combo','strike','fall','ragdoll'}
M.WEAK={'blast','wave','ray','shoot','projectile','cast','energy','charge','fire','orb','sphere','finger','ki_','_ki','kiblast'}
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end;return nil end
local function has(n,list)for _,w in ipairs(list)do if n:find(w,1,true)then return w end end;return nil end
-- pure: '<phase> <clock> <mode>' -> phase, age (nil = no usable line)
function M.parseBeam(line,now)
 if type(line)~='string'then return nil end
 local ph,t=line:match('^%s*(%a+)%s+([%d%.%-eE]+)');t=tonumber(t)
 if not ph or not finite(t)or not finite(now)then return nil end
 if now<t-M.OTHER then return nil end -- written by an older game session (os.clock started again)
 return ph:lower(),math.max(0,now-t)
end
-- pure: beam phase + age (+ is a montage playing) -> reason | nil
function M.beamReason(ph,age,playing)
 if not ph then return nil end
 if ph=='charge'or ph=='fire'then
  if age<=M.FRESH or(age<=M.MAX and playing)then return'beam '..ph end
 elseif ph=='end'then if age<=M.END_HOLD then return'beam end'end end
 return nil
end
-- pure: active montage name -> reason | nil (dynamic AnimMontage_* never)
function M.nativeReason(name)
 if type(name)~='string'or name==''then return nil end
 local n=name:lower()
 if n:find('^animmontage_')then return nil end
 if has(n,M.STRONG)then return'native '..name end
 if has(n,M.SKIP)then return nil end
 if has(n,M.WEAK)then return'native '..name end
 return nil
end
function M.readBeam()
 local line;pcall(function()local f=io.open(M.BEAM_FILE,'r');if f then line=f:read('*l');f:close()end end);return line
end
local function montageName(a)
 local mesh=prop(a,'Mesh');if not valid(mesh)then return nil end
 local ai;pcall(function()ai=mesh:GetAnimInstance()end);if not valid(ai)then return nil end
 local m;pcall(function()m=ai:GetCurrentActiveMontage()end);if not valid(m)then return nil end
 local n;pcall(function()n=m:GetFName():ToString()end);if type(n)~='string'then pcall(function()n=tostring(m:GetFullName()):match('([^%.%s]+)$')end)end
 return n or'?'
end
-- pawn = controlled pawn (BP_Player in flight), owner = the ALS character; reason string while a skill runs, else nil
function M.busy(pawn,owner,now)
 now=finite(now)and now or os.clock()
 local actors={}
 for _,a in ipairs({pawn,owner,prop(pawn,'PlayerReference')})do if valid(a)then local dup=false
  for _,b in ipairs(actors)do if rawequal(a,b)then dup=true end end;if not dup then actors[#actors+1]=a end end end
 local names={}
 for _,a in ipairs(actors)do local n=montageName(a);if n then names[#names+1]=n end end
 local ph,age=M.parseBeam(M.readBeam(),now)
 local r=M.beamReason(ph,age,#names>0);if r then return r end
 for _,n in ipairs(names)do r=M.nativeReason(n);if r then return r end end
 for _,a in ipairs(actors)do if prop(a,'colossalattack?')==true then return'native colossal'end end
 return nil
end
-- feedback: one toast per TOAST_GAP s, first LOGS reasons in UE4SS.log
M.toastAt=-1e9;local logs=0
function M.note(why,toast,log)
 local now=os.clock()
 if type(toast)=='function'and(now-M.toastAt>=M.TOAST_GAP or now<M.toastAt)then M.toastAt=now;pcall(toast,M.TEXT,'.8,.85,1',1.2)end
 if type(log)=='function'and logs<M.LOGS then logs=logs+1;pcall(log,'G_SKILL_GUARD G ignored: '..tostring(why)..' (job 2690)')end
end
return M
