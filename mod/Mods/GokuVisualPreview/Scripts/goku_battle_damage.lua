-- Claude 2026-11-23 job 2472 ORIGINAL_TEAR (user 13:06 'aynisini bizim orijinal kostume de yap: %75 ve alti canda bizim F7'ye basip yirtilan
--  kismi ciksin', 13:17 option 1; the 3-state blue undershirt version is postponed - no such original-body mesh exists): the SAME ratchet level
--  also tears the ORIGINAL costume of the normal body (GokuVisualPreview main.lua damagedFor): level >= .5 (HP <= 75 %) -> the F7 torn mesh
--  of the form (<form>_Damaged: bare torso, torn pants). Ratchet only up, reset only by an F2 costume pick, per save (same file).
--  F7 torn meshes exist for Goku BASE, SSJ, SSJ2, SSJ3, SSG, SSB, UI, MUI and Goku Black GOD, UI, MUI (other forms / heroes: nothing changes).
--  M.tick(actor) (main.lua changeForm, not during a transformation) reads HP at most every M.DT s while the setting row is ACIK
--  (Mods/GokuVisualPreview/altbody_hp.txt, row renamed 'KOSTUM CANA GORE': ALTERNATIF body + original costume; off = KAPALI for both).
--  Manual F7 keeps working: F7 while the HP tear shows = clean until HP falls through 75 % / 50 % again (M.forceClean / M.falls) or an F2
--  pick; F7 on a clean costume = torn (the old toggle). Mode live (battle_damage_mode.txt): the original costume follows HP with the old
--  2 % hysteresis (M.liveStep), like the ALTERNATIF one. Meshes are not touched here.
-- Claude 2026-11-23 job 2471 COSTUME_DAMAGE (user 12:49 'bizim cana bagli olarak kostum yirtilmasi: can yenilendiginde kostum yenilenmeyecek',
--  12:50 'kostum sadece ben istedigimde yenilenecek (F2'de degistirince)', 13:01 'yaralar belli can parametrelerinde kalmaya devam edecek, onlar
--  yenilenecek; sadece kostum icindi o'; replaces the never installed job 2470): the HP based TEARING of the ALTERNATIF costume (goku_altbody
--  job 2120, AYARLAR 'ALTERNATIF KOSTUM CANA GORE') is a RATCHET now. Level 0 = the F2 choice, .5 = YARISI YIRTIK, 1 = TAMAMEN YIRTIK:
--   - it only goes UP: HP falling through 75 % -> half torn, through 50 % -> fully torn;
--   - getting HP back (senzu, charge / passive / native regen, respawn after death, loading a save) never mends it;
--   - form changes / transformations keep it (battle damage, like the anime); B (body NORMAL <-> ALTERNATIF) and F7 keep it too;
--   - ONLY an F2 costume pick resets it (any F2 costume menu incl. the 3 ALTERNATIF costumes; the same costume again counts too).
--     GokuMod goku_cloth_cue.cue('f2') writes a new token to Mods/GokuVisualPreview/battle_damage_reset.txt; this module sees the change
--     (poll every M.CHECK s) and resets to 0. After a reset only a NEW fall counts: a threshold tears again only when HP was above it after
--     the reset (picking a costume at 30 % HP gives a clean costume until HP has been above 50 % and drops back).
--  YARALAR (goku_wounds / goku_companion_wounds) is NOT part of this: wounds keep following the current HP and heal (user 13:01).
--  Per save: the level is written to Mods/GokuMod/saves/<slot>/battle_damage.txt (goku_save_slot folder of the save in play, written only on a
--  change); loading that save brings its tearing back. Menu / a slot without a folder (_unknown) = this session only, in memory.
--  Easy to change: M.LOW / M.HIGH (thresholds, same as goku_altbody). Old behaviour (HP back = costume back, 2 % hysteresis):
--  Mods/GokuVisualPreview/battle_damage_mode.txt = live (no file = ratchet).
--  Rollback: restore.json of job 2471 (this file is new; goku_altbody falls back to the old rule when it is missing).
local M={VERSION=2472,RESET='Mods/GokuVisualPreview/battle_damage_reset.txt',MODE='Mods/GokuVisualPreview/battle_damage_mode.txt',
 NAME='battle_damage.txt',LOW=.5,HIGH=.75,HALF=.5,HYST=.02,CHECK=.5,DT=.1,HPFILE='Mods/GokuVisualPreview/altbody_hp.txt'}
local st={level=0,peak=1,token=nil,tokenRead=false,checkAt=-1e9,ratchet=true,slot=nil,folder={},resets=0,writes=0,
 on=true,falls=0,last=nil,cleanFalls=nil,live=0,hpAt=-1e9,ratio=nil,reads=0}
M.st=st
local log=function(s)print('[GokuCostumeDamage] '..tostring(s)..'\n')end
function M.setLog(f)if type(f)=='function'then log=f end end
local function finite(n)return type(n)=='number'and n==n and n>-math.huge and n<math.huge end
-- ---------- pure parts (tests) ----------
function M.parseMode(v)
 v=type(v)=='string'and v:lower()or''
 if v:match('^%s*live')or v:match('^%s*canli')or v:match('^%s*off')or v:match('^%s*eski')then return false end
 return true
end
function M.parseLevel(t)
 local v=tonumber(tostring(t or''):match('level%s*=%s*([%d%.]+)'))
 if v==nil then return 0 end;if v>=1 then return 1 elseif v>0 then return M.HALF end;return 0
end
-- one HP sample: level only rises; peak = highest HP since the last reset (nil = none seen yet). Unknown HP: nothing changes.
function M.step(level,peak,ratio)
 level=tonumber(level)or 0
 if not finite(ratio)then return level,peak end
 if ratio<0 then ratio=0 elseif ratio>1 then ratio=1 end
 peak=finite(peak)and math.max(peak,ratio)or ratio
 local raw=0
 if ratio<=M.LOW and peak>M.LOW then raw=1 elseif ratio<=M.HIGH and peak>M.HIGH then raw=M.HALF end
 if raw>level then level=raw end
 return level,peak
end
-- job 2472: true when HP falls through 75 % or 50 % between two samples (a NEW drop; ends a manual F7 clean)
function M.crossed(prev,ratio)
 if not finite(prev)or not finite(ratio)then return false end
 return(prev>M.HIGH and ratio<=M.HIGH)or(prev>M.LOW and ratio<=M.LOW)
end
-- job 2472: the old live rule (goku_altbody M.hpLevel: worse at once, better only 2 % above the threshold) for mode live
function M.liveStep(cur,ratio)
 cur=tonumber(cur)or 0
 if not finite(ratio)then return cur end
 local L,H,d=M.LOW,M.HIGH,M.HYST
 if cur>=1 then if ratio>H+d then return 0 elseif ratio>L+d then return M.HALF end;return 1 end
 if cur>0 then if ratio<=L then return 1 elseif ratio>H+d then return 0 end;return M.HALF end
 if ratio<=L then return 1 elseif ratio<=H then return M.HALF end;return 0
end
function M.parseOn(v)return not(type(v)=='string'and v:lower():match('^%s*off'))end
-- ---------- files ----------
local function readFile(p)local t;pcall(function()local f=io.open(p,'r');if f then t=f:read('*a');f:close()end end);return t end
local function SS()local m=package.loaded['goku_save_slot'];if type(m)=='table'and type(m.current)=='function'then return m end end
local function slotPath(slot)
 local S=SS();if not S or type(slot)~='string'or slot==''then return nil end
 local f=st.folder[slot]
 if f==nil then local ok,v=pcall(S.hasFolder,slot);f=ok and v==true;st.folder[slot]=f end
 if f then return(S.ROOT or'Mods/GokuMod/saves/')..slot..'/'..M.NAME end
end
M.slotPath=slotPath
local function save()
 local p=slotPath(st.slot);if not p then return false end
 local ok=false
 pcall(function()local f=io.open(p,'w');if f then f:write(string.format('level=%s\n',tostring(st.level)));f:close();ok=true;st.writes=st.writes+1 end end)
 return ok
end
local function loadSlot(slot)
 st.slot=slot;local p=slotPath(slot)
 st.level=p and M.parseLevel(readFile(p))or 0;st.peak=1
 log(string.format('KOSTUM HASARI kayit %s: seviye %.1f%s',tostring(slot),st.level,p and''or' (bu oturum)'))
end
function M.reset(why)
 st.level=0;st.peak=nil;st.cleanFalls=nil;st.resets=st.resets+1;save()
 log('KOSTUM HASARI sifirlandi ('..tostring(why)..'): kostum yenilendi')
end
-- mode file, save slot and the F2 reset token; at most every M.CHECK s (os.clock)
function M.poll(now)
 now=now or os.clock()
 if now<st.checkAt and now>=st.checkAt-5 then return end
 st.checkAt=now+M.CHECK
 st.on=M.parseOn(readFile(M.HPFILE)) -- job 2472: AYARLAR 'KOSTUM CANA GORE'
 local r=M.parseMode(readFile(M.MODE))
 if r~=st.ratchet then st.ratchet=r;log('KOSTUM HASARI modu: '..(r and'KALICI (sadece F2 kostum secimi yeniler)'or'CANLI (can dolunca geri doner)'))end
 local S=SS()
 if S then local ok,s=pcall(S.current);if ok and type(s)=='string'and s~=st.slot then loadSlot(s)end end
 local t=readFile(M.RESET)or''
 if not st.tokenRead then st.tokenRead=true;st.token=t -- the token already there at start = no reset
 elseif t~=st.token then st.token=t;M.reset('F2 kostum secimi')end
end
function M.on()return st.ratchet end
function M.level()return st.level end
-- ratio = HP 0..1 (nil = unknown) -> the ratchet level (0 / .5 / 1), or nil when the ratchet is off (the caller keeps its old rule)
function M.update(ratio,now)
 M.poll(now)
 if not st.ratchet then st.live=M.liveStep(st.live,ratio);if finite(ratio)then st.last=ratio end;return nil end -- job 2472: live level for the original costume
 if M.crossed(st.last,ratio)then st.falls=st.falls+1 end;if finite(ratio)then st.last=ratio end -- job 2472
 local lv,pk=M.step(st.level,st.peak,ratio);st.peak=pk
 if lv~=st.level then
  st.level=lv;save()
  log(string.format('KOSTUM HASARI seviye %.1f (can %%%.0f): can dolsa da kalir, F2 kostum secimi yeniler',lv,(ratio or 0)*100))
 end
 return st.level
end
-- ---------- job 2472: the ORIGINAL costume of the normal body ----------
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function live(o)if o==nil then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
-- HealthPlayer / HealthMaximumPlayer (flying pawn: its PlayerReference), same read as goku_altbody / goku_wounds
function M.hpRatio(actor)
 for _,a in ipairs({actor,prop(actor,'PlayerReference')})do
  if live(a)then
   local hp,mx=tonumber(prop(a,'HealthPlayer')),tonumber(prop(a,'HealthMaximumPlayer'))
   if finite(hp)and finite(mx)and mx>0 then return math.max(0,math.min(1,hp/mx))end
  end
 end
end
-- main.lua changeForm (game thread): one HP read at most every M.DT s while the row is ACIK
function M.tick(actor,now)
 now=now or os.clock()
 M.poll(now)
 if not st.on then return end
 if now-st.hpAt<M.DT and now>=st.hpAt then return end
 st.hpAt=now;st.reads=st.reads+1
 st.ratio=M.hpRatio(actor)
 M.update(st.ratio,now)
end
-- 0 / .5 / 1 for the original costume (0 when the row is KAPALI or after a manual F7 clean until the next drop)
function M.originalLevel()
 if not st.on then return 0 end
 if st.cleanFalls~=nil and st.cleanFalls==st.falls then return 0 end
 if not st.ratchet then return st.live end
 return st.level
end
function M.originalTorn()return M.originalLevel()>=M.HALF end
-- manual F7 while the HP tear shows: clean until HP falls through 75 % / 50 % again (or an F2 pick)
function M.forceClean()st.cleanFalls=st.falls;log('KOSTUM HASARI: F7 ile elle temizlendi (can yeniden dusunce geri gelir)')end
return M
