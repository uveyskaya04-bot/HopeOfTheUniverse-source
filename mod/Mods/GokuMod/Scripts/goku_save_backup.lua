-- Claude 2026-11-05 job 810 SAVE_BACKUP (user 11:39 suggestion 7): once per game start copy the save files
-- (%LOCALAPPDATA%\FifteenDays\Saved\SaveGames\*.sav) to V:\9DaysGokuBuildCache\save-backups\<yyyymmdd-hhmmss>_<name>.sav with plain Lua
-- binary io. Nothing is ever deleted: only the newest 5 backup sets stay in save-backups\, older sets are moved (os.rename) to
-- save-backups\old\. Lua cannot list folders, so the file names come from save-backups\names.txt (written by the installer job, one
-- name per line) plus a fixed guess list. Everything is pcall'd: a missing V: drive or a locked file only logs a line.
local M={DEST='V:\\9DaysGokuBuildCache\\save-backups',KEEP=5}
local GUESS={'GameSettings_SaveSlot.sav'}
for i=0,9 do GUESS[#GUESS+1]='GameSave'..i..'.sav';GUESS[#GUESS+1]='SaveSlot'..i..'.sav';GUESS[#GUESS+1]='SaveGame'..i..'.sav'end
function M.source()
 local la=os.getenv('LOCALAPPDATA')or'C:\\Users\\Traveysi.com\\AppData\\Local'
 return la..'\\FifteenDays\\Saved\\SaveGames'
end
local function copy(src,dst)
 local i=io.open(src,'rb');if not i then return nil end
 local data=i:read('*a');i:close()
 if not data then return nil end
 local o=io.open(dst,'wb');if not o then return false end
 o:write(data);o:close()
 return #data
end
local function readLines(path)local t={};local f=io.open(path,'r');if f then for ln in f:lines()do local l=ln:gsub('%s+$','');if l~=''then t[#t+1]=l end end;f:close()end;return t end
function M.names()
 local seen,list={},{}
 for _,n in ipairs(readLines(M.DEST..'\\names.txt'))do if n:lower():match('%.sav$')and not seen[n:lower()]then seen[n:lower()]=true;list[#list+1]=n end end
 for _,n in ipairs(GUESS)do if not seen[n:lower()]then seen[n:lower()]=true;list[#list+1]=n end end
 return list
end
-- index.txt: one line per backup set "<stamp> <file1> <file2> ..."; returns the sets that must move to old\ (pure, testable)
function M.prune(sets,keep)
 local out={};for i=1,#sets-keep do out[#out+1]=sets[i]end;return out
end
function M.run(log)
 log=log or function()end
 local ok,why=pcall(function()
  local idx=M.DEST..'\\index.txt'
  local sets,used={},{}
  for _,l in ipairs(readLines(idx))do local st,rest=l:match('^(%S+)%s*(.*)$');if st then sets[#sets+1]={stamp=st,files=rest};used[st]=true end end
  local stamp=os.date('%Y%m%d-%H%M%S');local base,k=stamp,1
  while used[stamp]do k=k+1;stamp=base..'-'..k end
  local src=M.source();local got,bytes={},0
  for _,n in ipairs(M.names())do
   local r=copy(src..'\\'..n,M.DEST..'\\'..stamp..'_'..n)
   if r==false then log('SAVE_BACKUP cannot write to '..M.DEST..' (V: missing?) - skipped');return end
   if r then got[#got+1]=n;bytes=bytes+r end
  end
  if #got==0 then log('SAVE_BACKUP no save files found in '..src);return end
  sets[#sets+1]={stamp=stamp,files=table.concat(got,' ')}
  local moved=0
  for _,s in ipairs(M.prune(sets,M.KEEP))do
   for f in s.files:gmatch('%S+')do
    local a,b=M.DEST..'\\'..s.stamp..'_'..f,M.DEST..'\\old\\'..s.stamp..'_'..f
    if os.rename(a,b)then moved=moved+1 end
   end
  end
  local keepSets={};for i=math.max(1,#sets-M.KEEP+1),#sets do keepSets[#keepSets+1]=sets[i].stamp..' '..sets[i].files end
  local f=io.open(idx,'w');if f then f:write(table.concat(keepSets,'\n')..'\n');f:close()end
  log(string.format('SAVE_BACKUP %s: %d files, %d bytes -> %s (moved %d older files to old\\)',stamp,#got,bytes,M.DEST,moved))
 end)
 if not ok then log('SAVE_BACKUP failed: '..tostring(why))end
end
return M
