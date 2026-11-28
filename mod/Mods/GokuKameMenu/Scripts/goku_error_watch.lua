-- Claude 2026-11-05 job 760 ERROR_WATCH (user 23:53 '9 yap'): reads the new part of UE4SS.log every 2 s; a Lua error line shows a red
-- toast "MOD HATASI: ..." (max 1 per 10 s, same text once) and is appended to Mods/GokuKameMenu/error_notes.txt with the time.
-- job 1001: also the shared scheduler's "[GokuTravel] HATA <modul>: ..." lines, shown with the module name first.
local M={LOG='UE4SS.log',NOTES='Mods/GokuKameMenu/error_notes.txt',NOTES_OLD='Mods/GokuKameMenu/error_notes.old.txt'}
local PAT={'%.lua:%d+:','stack traceback','attempt to ','%[GokuTravel%] HATA ','%[GokuTravel%] MODUL KAPATILDI'} -- job 1001: module errors from the shared scheduler
local SKIP={'bekliyor','bekleniyor','Desteklenmeyen oyuncu pawn','ERROR_WATCH','LogThrottle','MOD HATASI',
 'SFX hit hook unavailable','native socket(s) added from BodyAssassin FAILED','FLASH_TUNE hook'} -- CLAUDE 2981: the 2980 hook attempt (removed) may still be in an old log -- CLAUDE 2559 KNOWN_NOISE (24.11): both are logged once per start and are expected (UE4SS cannot hook it / AddSocket not callable; skills use the SKILL_HAND fallback, job 2436)
local pos,lastToast,seen=nil,-99,{}
local function match(line)
 for _,s in ipairs(SKIP)do if line:find(s,1,true)then return false end end
 for _,p in ipairs(PAT)do if line:find(p)then return true end end
 return false
end
function M.short(line)
 local tag=line:match('%[GokuTravel%] HATA ([%w_]+):')or line:match('%[Lua%]%s*%[([^%]]+)%]')or line:match('%[([%w_]+)%]%s*[^%[]*$')or'Lua' -- job 1001: module name first
 local file,ln,msg=line:match('([%w_]+)%.lua:(%d+):%s*(.*)$')
 local text=file and(file..':'..ln..' '..(msg or''))or line:gsub('^%[[^%]]*%]%s*','')
 if line:find('MODUL KAPATILDI',1,true)then text='kapatildi (cok hata)'end
 if #text>90 then text=text:sub(1,90)..'...'end
 return tag..' '..text
end
-- CLAUDE 2160 WATCH_HANDLE (UE4SS.log 21.11 PERF 'goku_error_watch 279.0ms/31' = ~9 ms per 2 s scan, mostly opening UE4SS.log): the log stays
--  open between scans (read-only; UE4SS keeps writing through its own handle); a failed seek closes it and the next scan opens it again.
local fh
function M.scan()
 local f=fh
 if not f then f=io.open(M.LOG,'rb');if not f then return end;fh=f end
 local okS,size=pcall(f.seek,f,'end')
 if not okS or type(size)~='number'then pcall(f.close,f);fh=nil;return end
 if pos==nil or size<pos then pos=size end
 if size==pos then return end
 local okR,data=pcall(function()f:seek('set',pos);return f:read(math.min(size-pos,2*1024*1024))end)
 if not okR then pcall(f.close,f);fh=nil;return end
 data=data or'';pos=size
 local found={}
 for line in data:gmatch('[^\r\n]+')do if match(line)then found[#found+1]=line end end
 if #found==0 then return end
 do local cf=io.open(M.NOTES,'rb');local sz=cf and cf:seek('end')or 0;if cf then cf:close()end -- Claude 2026-11-19 job 1551 NOTES_ROTATE (night scan: 531 KB and growing)
  if sz>524288 then os.remove(M.NOTES_OLD);os.rename(M.NOTES,M.NOTES_OLD)end end -- over 512 KB: kept as error_notes.old.txt, a new file starts
 local nf=io.open(M.NOTES,'a')
 for _,line in ipairs(found)do if nf then nf:write(os.date('%Y-%m-%d %H:%M:%S')..' '..line..'\n')end end
 if nf then nf:close()end
 local now=os.clock()
 for _,line in ipairs(found)do
  local s=M.short(line)
  if not seen[s]and now-lastToast>=10 then
   seen[s]=true;lastToast=now
   pcall(function()require('goku_toast').push('MOD HATASI: '..s..' (not edildi)',{R=1,G=.25,B=.2},8)end)
  end
 end
end
local started=false
function M.start(log)
 if started then return end;started=true
 pcall(M.scan) -- sets the start position to the current end of the log
 require('goku_travel_guard').loop(2000,function()local ok,why=pcall(M.scan);if not ok and log then log('ERROR_WATCH scan: '..tostring(why))end end)
end
return M
