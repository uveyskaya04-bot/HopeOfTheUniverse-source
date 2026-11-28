-- Claude 2026-11-15 job 1516 OOZARU_REMOVE (coordinator, user-approved): the Great Ape (Oozaru) code is gone for good; only the
-- Ctrl+Shift+2 tail key of the old goku_oozaru.lua stays. It writes Mods/GokuMod/tail.txt (on / off); the tail itself is drawn by
-- GokuVisualPreview/goku_tail_phys.lua (job 1502: the pilot tail on every body without a tail of its own). Mods/GokuMod/fun_oozaru.txt
-- = off still means "tail switched off" (settings panel), same as before. No mesh is loaded here (the old SK_SaiyanTail was never shipped).
local M={}
local TAIL_FILE,OFF_FILE='Mods/GokuMod/tail.txt','Mods/GokuMod/fun_oozaru.txt'
local log=function(m)print('[GokuMod] '..tostring(m)..'\n')end
local Travel
local function readLine(p)local f=io.open(p,'r');if not f then return nil end;local v=f:read('*l');f:close();return v end
local function writeLine(p,v)local f=io.open(p,'w');if f then f:write(v);f:close()end end
local function toast(t,sec)pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(t..'|1,.45,.2|'..(sec or 4)..'\n');f:close()end end)end
local st={tail=readLine(TAIL_FILE)=='on'}
local function toggleTail()
 if readLine(OFF_FILE)=='off'then toast('KUYRUK KAPALI (fun_oozaru.txt)');return end
 st.tail=not st.tail;writeLine(TAIL_FILE,st.tail and'on'or'off')
 toast(st.tail and'KUYRUK TAKILDI'or'KUYRUK CIKARILDI',3);log('KUYRUK '..(st.tail and'on'or'off')..' (Ctrl+Shift+2, job 1516)')
end
M.st=st;M.toggleTail=toggleTail
function M.init(api)
 log=api.log or log;Travel=api.travel
 local ok,e=pcall(function()require('goku_keybinds').reg('tail',function() -- CLAUDE 2650 KEYBINDS (no file = Ctrl+Shift+2)
  if Travel and Travel.cameraActive and Travel.cameraActive()then return end
  ExecuteInGameThread(function()local ok2,e2=pcall(toggleTail);if not ok2 then log('KUYRUK tus: '..tostring(e2))end end)
 end)end)
 if not ok then log('KUYRUK tus: '..tostring(e))end
 log('Kuyruk: CTRL+SHIFT+2 tak / cikar (job 1516: Oozaru kaldirildi)')
end
return M
