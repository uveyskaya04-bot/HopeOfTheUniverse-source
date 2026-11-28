-- Claude 2026-11-21 job 2131 DB_CLOTH: a MANUAL costume change of the player (F2 costume pick, F7 torn costume, B body) -> one line in
--  Mods/GokuVisualPreview/sfx_cloth.txt ('<os.clock> <f2|f7|b>'); GokuKameMenu goku_db_sfx plays one clothing sound for it. Written only while
--  AYARLAR > MUZIK VE SES > SESLER is DRAGON BALL (SADECE BEN / HERKES); VANILLA writes nothing. Same file in GokuMod and GokuVisualPreview.
--  cue(kind, key, before): key / before = the costume after / before the pick; the same costume again (key == before, or == the last key of
--  this kind when before is unknown) is no change = no sound. The HP based costume (job 2120) and YARALAR never call this.
local M={FILE='Mods/GokuVisualPreview/sfx_cloth.txt',MODE='Mods/GokuVisualPreview/sfx_mode.txt',GAP=.15,last={}}
-- Claude 2026-11-23 job 2471 COSTUME_DAMAGE (user 12:50 'kostum sadece ben istedigimde yenilenecek (F2'de degistirince)'): every F2 costume pick
--  (cue 'f2', also the same costume again, whatever the SESLER setting) writes a new token to Mods/GokuVisualPreview/battle_damage_reset.txt;
--  GokuVisualPreview goku_battle_damage resets the HP torn ALTERNATIF costume (YARALAR not). F7 / B never reset.
M.RESET='Mods/GokuVisualPreview/battle_damage_reset.txt';M.n=0
function M.resetDamage(key)
 M.n=M.n+1;local ok=false
 pcall(function()local f=io.open(M.RESET,'w');if f then f:write(string.format('%d %d %.3f %s',os.time(),M.n,os.clock(),tostring(key or'')));f:close();ok=true end end)
 return ok
end
function M.dbOn()local v;pcall(function()local f=io.open(M.MODE,'r');if f then v=f:read('*l');f:close()end end)
 v=tostring(v or''):lower():match('^%s*(%S*)')or'';return v=='me'or v=='all'end
function M.cue(kind,key,before)
 if kind=='f2'then pcall(M.resetDamage,key)end -- job 2471
 if key~=nil then
  if before~=nil then if before==key then return false end
  elseif M.last[kind]==key then return false end
  M.last[kind]=key
 end
 if not M.dbOn()then return false end
 local now=os.clock();if M.at and now>=M.at and now-M.at<M.GAP then return false end;M.at=now
 local ok=false;pcall(function()local f=io.open(M.FILE,'w');if f then f:write(string.format('%.3f %s',now,kind));f:close();ok=true end end)
 return ok
end
return M
