-- Claude 2026-11-05 job 760: achievements (Mods/GokuKameMenu/achievements.txt, one id per line, earned once).
local M={FILE='Mods/GokuKameMenu/achievements.txt'}
local cache
local function load()
 if cache then return cache end;cache={}
 local f=io.open(M.FILE,'r');if f then for l in f:lines()do local id=l:match('^(%S+)');if id then cache[id]=true end end;f:close()end
 return cache
end
function M.has(id)return load()[id]==true end
function M.earn(id,title)
 if M.has(id)then return false end
 cache[id]=true;local f=io.open(M.FILE,'a');if f then f:write(id..' '..os.date('%Y-%m-%d %H:%M')..'\n');f:close()end
 pcall(function()require('goku_toast').push('BASARIM: '..(title or id),{R=1,G=.82,B=.2},6)end)
 M.recent=title or id;M.recentAt=os.clock()
 return true
end
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then cache=nil end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
return M
