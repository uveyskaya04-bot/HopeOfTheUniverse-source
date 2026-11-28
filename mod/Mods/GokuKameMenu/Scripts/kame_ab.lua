-- Claude 2026-11-20 job 1860 KAME_AB (user 20.11 22:21 'biz bu sorunu kamehameha degisikligi yaptiktan sonra aldik'): one small text file
--  Mods/GokuKameMenu/kame_ab.txt switches every suspect of the Kamehameha posture twist on / off on its own, so each one can be tested alone.
--  Lines 'key=value' (spaces allowed, '--' starts a comment); a missing file / key = the default. Read again at most every M.EVERY s,
--  so a change works without restarting the game (next charge). Keys:
--   sphere  = on | off   job 1740/1741 MANA WAVE sphere (off = the charge / fire code path is exactly the pre-1740 one)
--   relay   = on | off   job 1790 MANA WAVE ray relay (fresh NS_Ray_5 every 4 s while a >=75 % shot fires)
--   upright = on | off   job 1770/1790 BODY_UPRIGHT (body yaw = control yaw, pawn rotation flags written / restored)
--   aimfix  = auto | abp | pawn | off   job 1860 AIM_NEUTRAL (the flight ABP's aim offset - IsAiming / AimPitch - kept out of the
--            Kamehameha montage; auto = ABP first, the aim source too when the ABP recomputes it every frame; off = native aim offset)
--   posture = on | off   job 1933 KAME_POSTURE: Current_Ki_Selection = the slot's custom id (no native black hole / LookAimingAlpha on the
--            right mouse button) + ABP BodyLookAlpha held 0 during our beam (the ABP LookAt_2 on spine_01 = the real twist). off = old.
--  job 1933 defaults: upright off, aimfix off (1770/1790/1861 did not touch LookAt_2; kept switchable), posture on.
--  Plain values only; no UObject, no hook. The file is read with io.open / closed at once.
local M={FILE='Mods/GokuKameMenu/kame_ab.txt',EVERY=2}
M.DEFAULT={sphere='on',relay='on',upright='off',aimfix='off',posture='on'} -- job 1933 (was upright on, aimfix auto)
M.ALLOWED={sphere={on=true,off=true},relay={on=true,off=true},upright={on=true,off=true},aimfix={auto=true,abp=true,pawn=true,off=true},posture={on=true,off=true}}
local values,nextRead,lastText=nil,-1e9,nil
M.log=function(s)print('[GokuKameMenu] '..s..'\n')end
function M.parse(text)
 local v={};for k,d in pairs(M.DEFAULT)do v[k]=d end
 for line in tostring(text or''):gmatch('[^\r\n]+')do
  local l=line:gsub('%-%-.*$','') -- job 1861: no write to the loop variable (const in Lua 5.5)
  local k,x=l:match('^%s*([%a_]+)%s*=%s*([%a_]+)%s*$')
  if k then k=k:lower();x=x:lower();if M.ALLOWED[k]and M.ALLOWED[k][x]then v[k]=x end end
 end
 return v
end
local function text(v)local t={};for _,k in ipairs({'sphere','relay','upright','aimfix','posture'})do t[#t+1]=k..'='..tostring(v[k])end;return table.concat(t,' ')end
function M.refresh(force)
 local now=os.clock()
 if values and not force and now<nextRead then return values end
 nextRead=now+M.EVERY
 local body
 local ok,f=pcall(io.open,M.FILE,'r')
 if ok and f then local okR,b=pcall(function()return f:read('*a')end);pcall(function()f:close()end);if okR then body=b end end
 values=M.parse(body)
 local t=text(values)
 if t~=lastText then lastText=t;pcall(M.log,'KAME_AB '..t..(body and'' or' (no kame_ab.txt: defaults)'))end
 return values
end
function M.get(k)return M.refresh()[k]end
function M.on(k)return M.get(k)~='off'end
function M.reset()values=nil;nextRead=-1e9;lastText=nil end -- tests
return M
