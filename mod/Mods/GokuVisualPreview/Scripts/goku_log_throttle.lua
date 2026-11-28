-- Claude 2026-11-05 LOG_THROTTLE (user 00:01 'log temizligi'): wraps this Lua state's print. Lines are grouped by their tag (the first
-- word after "[Mod] "); each tag may print LIMIT lines per WINDOW seconds, the rest are counted and summed up in one line per window.
-- Lines that look like errors always pass. install() is idempotent.
local M={LIMIT=8,WINDOW=30}
local ERR={'%.lua:%d+:','stack traceback','attempt to ','bad argument','error','Error','ERROR','FAILED','failed'}
local function isError(s)for _,p in ipairs(ERR)do if s:find(p)then return true end end;return false end
function M.install()
 if _G.GokuLogThrottleInstalled then return end
 local raw=print;_G.GokuLogThrottleInstalled=true;_G.GokuRawPrint=raw
 local seen={}
 _G.print=function(...)
  local n=select('#',...);local s;if n==1 then s=tostring((...))else local t={};for i=1,n do t[i]=tostring((select(i,...)))end;s=table.concat(t,'\t')end
  if isError(s)then return raw(s)end
  local tag=s:match('^%[[^%]]+%]%s*([%w_:%-]+)')or s:match('^([%w_:%-]+)')or'?'
  local now=os.clock();local e=seen[tag]
  if not e or now-e.start>=M.WINDOW then
   if e and e.dropped>0 then raw('[LogThrottle] '..tag..': '..e.dropped..' satir gizlendi (son '..M.WINDOW..' sn)\n')end
   e={start=now,count=0,dropped=0};seen[tag]=e
  end
  e.count=e.count+1
  if e.count<=M.LIMIT then return raw(s)end
  e.dropped=e.dropped+1
 end
end
return M
