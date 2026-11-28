-- Claude 2026-11-21 job 2138 MANA_SPHERE_SIZE (user, screenshot of the MANA WAVE look: 'o top icin ayri bir boyut degistirme secenegi gelsin'): the size
--  factor of the white NS_Energy_1 sphere at the hands (kamehameha_manawave, jobs 1740 / 1741 / 2133). AYARLAR > ISIN VE PATLAMA 'MANA WAVE KURESI'
--  x0 - x5 in steps of 0.25, default x1 = the current sphere bit for bit; x0 = KAPALI (no sphere spawned). It multiplies only the final sphere size
--  (the 2133 rule x the 2170 beam size); the ray, the muzzle orb and the impact keep their sizes. File Mods/GokuKameMenu/manawave_sphere.txt (one
--  number; no file / bad value = x1). Read once at load; the AYARLAR row (same Lua state) calls M.set, MODU SIFIRLA calls M.reload. No per-tick file access.
local M={FILE='Mods/GokuKameMenu/manawave_sphere.txt',MIN=0,MAX=5,STEP=.25,DEFAULT=1}
local state={mult=1}
function M.snap(x)
 x=tonumber(x);if not x or x~=x or x==math.huge or x==-math.huge then return nil end
 x=math.max(M.MIN,math.min(M.MAX,x))
 local s=math.floor(x/M.STEP+.5)*M.STEP
 return math.max(M.MIN,math.min(M.MAX,s))
end
function M.parse(a)return M.snap(((a or''):gsub(',','.')):match('^%s*x?%s*([%d%.]+)'))or M.DEFAULT end
function M.reload()
 local a;local ok,f=pcall(io.open,M.FILE,'r')
 if ok and f then pcall(function()a=f:read('*l')end);pcall(function()f:close()end)end
 state.mult=M.parse(a);return state.mult
end
function M.mul()return state.mult end
function M.on()return state.mult>0 end
function M.label()if state.mult<=0 then return'KAPALI'end;local s=string.format('%.2f',state.mult):gsub('0+$',''):gsub('%.$','');return'x'..s end
function M.set(x)
 local v=M.snap(x);if v==nil then return state.mult end;state.mult=v
 local s=string.format('%.2f',v):gsub('0+$',''):gsub('%.$','')
 pcall(function()local f=io.open(M.FILE,'w');if f then f:write(s);f:close()end end)
 return state.mult
end
M.reload()
return M
