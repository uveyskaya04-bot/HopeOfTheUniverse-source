-- Shared by the power and skill VMs. Decimal text is never stored in an int map.
local M={percent=100,enabled=false}
local path='Mods/GokuKameMenu/power_percent.txt'
local last=-math.huge
function M.parse(text)
    if type(text)~='string' then return nil end
    local s=text:match('^%s*(.-)%s*$'):gsub('%%',''):gsub(',','.')
    if not s:match('^%d*%.?%d+$') and not s:match('^%d*%.?%d+[eE][+-]?%d+$') then return nil end
    local n=tonumber(s)
    if not n or n~=n or n==math.huge or n<0 then return nil end
    return math.min(100,n)
end
function M.format(n)
    if n==0 then return '0' end
    -- Keep the requested 0.00000001% readable without integer rounding.
    if n>=.000000000001 then return (string.format('%.12f',n):gsub('0+$',''):gsub('%.$','')) end
    return string.format('%.17g',n)
end
function M.refresh()
    if os.time()==last then return end
    last=os.time()
    local f=io.open(path,'r')
    if f then
        local n=M.parse(f:read('*l') or '');f:close()
        if n then M.percent=n;M.enabled=true end
    else M.percent=100;M.enabled=false -- job 1434b SETTINGS_AUDIT: no file (MODU SIFIRLA) = default 100 %
    end
end
function M.refreshNow()last=-math.huge;M.refresh()end
function M.set(text)
    local n=M.parse(text)
    if not n then return nil,'0 ile 100 arasinda bir sayi yaz' end
    local f,why=io.open(path,'w')
    if not f then return nil,tostring(why) end
    f:write(string.format('%.17g',n));f:close()
    M.percent=n;M.enabled=true;last=os.time()
    return n
end
function M.fraction() M.refresh();return M.percent/100 end
M.refresh()
return M
