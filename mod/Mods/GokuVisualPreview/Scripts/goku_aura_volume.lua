-- Claude 2026-11-19 job 1588 AURA_VOLUME (user 19.11: 'ayarlara aura sesi secenegi ekle en fazla 10 kat olsun ve oranini yazabilelim'):
--  AYARLAR > MUZIK VE SES > AURA SESI (GokuKameMenu goku_settings_panel writes Mods/GokuVisualPreview/aura_volume.txt, percent 0-1000;
--  no file = 100 = x1, MODU SIFIRLA moves the file away). M.mul() = x0 - x10, re-read at most once per second. Used by main.lua
--  (form aura loop / start burst) and ki_charge_audio (charge aura start / loop); playing sounds follow a change live.
--  x0 is sent as 0.0001 (the sound components stay valid, nothing is audible).
local M={FILE='Mods/GokuVisualPreview/aura_volume.txt',v=1,at=nil,MIN=.0001}
function M.mul()
 local now=os.clock()
 if M.at and now<M.at and now>=M.at-1.5 then return M.v end
 M.at=now+1
 local v
 local ok,f=pcall(io.open,M.FILE,'r')
 if ok and f then local s=f:read('*l');f:close();v=tonumber(((s or''):match('[%d%.]+'))or'')end
 M.v=math.max(0,math.min(10,(v or 100)/100))
 return M.v
end
function M.vol(base)return math.max(M.MIN,(tonumber(base)or 1)*M.mul())end
return M
