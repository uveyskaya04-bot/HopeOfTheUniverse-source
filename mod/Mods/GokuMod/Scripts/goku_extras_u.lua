-- Claude 2026-11-05 job 940 (user 14:11 'not et dediklerimin hepsini kur', fork U): EXTRAS_U starter for the companion / costume /
-- training / replay features. Each feature is its own module (goku_u_*.lua, loaded with pcall: a missing or broken module never stops
-- the others) and can be switched off with Mods/GokuMod/u_<feature>.txt = off.
-- POWER: every module may set one factor (M.setFactor); main.lua multiplies the form growth factor by _G.GokuExtraPower = product.
-- Keys of this pack (fork U pool, checked free 14:20): Shift+F10 weighted clothing, Shift+F11 time chamber, Shift+F12 replay
-- (photo mode), Alt+Numpad1 / Alt+Numpad2 companion loyalty command select / run.
local M={}
local Travel=require('goku_travel_guard')
M.MODULES={'goku_u_loyalty','goku_u_sets','goku_u_weighted','goku_u_chamber','goku_paint'} -- CLAUDE 2441 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): fight replay (shelved, job 1150) removed - no 100 ms recorder loop, no Shift+F12 bind
 -- job 990 (fork X): goku_paint = costume paint, Ctrl+F2
M.KEY={SHIFT_F10=0x79,SHIFT_F11=0x7A,SHIFT_F12=0x7B,ALT_NUM1=0x61,ALT_NUM2=0x62}
function M.valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
function M.prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.set(o,k,v)return pcall(function()o:SetPropertyValue(k,v)end)end
function M.num(v)v=tonumber(v);if v and v==v and math.abs(v)<math.huge then return v end end
function M.readLine(path)local f=io.open(path,'r');if not f then return nil end;local v=f:read('*l');f:close();return v end
function M.readAll(path)local f=io.open(path,'r');if not f then return nil end;local v=f:read('*a');f:close();return v end
function M.writeAll(path,s)local f=io.open(path,'w');if not f then return false end;f:write(s);f:close();return true end
function M.on(feature)local v=M.readLine('Mods/GokuMod/u_'..feature..'.txt');return not(v and v:match('^%s*off'))end
function M.toast(text,rgb,sec)
 local f=io.open('Mods/GokuKameMenu/toast.txt','a');if not f then return end
 f:write(text..'|'..(rgb or'1,1,1')..'|'..tostring(sec or 3)..'\n');f:close()
end
function M.fight()
 local s=M.readLine('Mods/GokuKameMenu/fight_state.txt');if not s then return false end
 return s:match('^1')~=nil
end
function M.player()
 local UEHelpers=require('UEHelpers')
 local pc=UEHelpers.GetPlayerController();if not M.valid(pc)then return end
 local pawn=pc:K2_GetPawn();if not M.valid(pawn)then return end
 local owner=M.prop(pawn,'PlayerReference');if not M.valid(owner)then owner=pawn end
 return pc,pawn,owner
end
function M.friends()
 local core=rawget(_G,'GokuDebugCore');local comp=core and core.companions;local out={}
 if comp and comp.list then local ok,l=pcall(comp.list);if ok and type(l)=='table'then for _,e in ipairs(l)do if e.friend and M.valid(e.actor)then out[#out+1]=e end end end end
 return out,comp
end
local factors={}
function M.setFactor(key,f)
 if type(f)~='number'or f~=f or f<=0 or f>1e6 or f==1 then f=nil end
 factors[key]=f
 local m=1;for _,v in pairs(factors)do m=m*v end
 if m>1e9 then m=1e9 end
 _G.GokuExtraPower=m
 return m
end
function M.factor(key)return factors[key]or 1 end
-- keys: Travel.queue (game thread, never into a loading world); gameplay keys are ignored while photo mode / debug menus own input
M.KB_ACT={[0x79]={SHIFT='weighted'},[0x7A]={SHIFT='chamber'},[0x61]={ALT='loyaltyPick'},[0x62]={ALT='loyaltyApply'},[0x71]={CONTROL='paint'}} -- CLAUDE 2650 KEYBINDS: Shift+F10 / Shift+F11 / Alt+Num1 / Alt+Num2 / Ctrl+F2
function M.bind(code,modifier,fn,photoToo)
 local mods={}
 if type(ModifierKey)=='table'and ModifierKey[modifier]then mods={ModifierKey[modifier]}end
 local act=M.KB_ACT[code]and M.KB_ACT[code][modifier]
 if act then local okKB,KB=pcall(require,'goku_keybinds');local b=okKB and KB.boot(act);if b then code=b.key.vk;mods=KB.modKeys(b);if #mods==0 then mods=nil end end end -- CLAUDE 2650 KEYBINDS: key + modifiers of keybinds.txt
 local function run()Travel.queue(function()
  if not photoToo and Travel.cameraActive()then return end
  local ok,e=pcall(fn);if not ok and M.log then M.log('KEY '..tostring(e))end
 end)end
 if act then local okKB,KB=pcall(require,'goku_keybinds');if okKB and type(KB)=='table'and KB.BY_ID and KB.BY_ID[act]then return pcall(KB.reg,act,run)end end -- CLAUDE 2652 KEYBINDS_LIVE: default key + live moved key
 if mods==nil then return pcall(RegisterKeyBind,code,run)end -- CLAUDE 2650 KEYBINDS: a changed key without modifiers
 if #mods>0 then return pcall(RegisterKeyBind,code,mods,run)end
 return false,'ModifierKey yok'
end
-- job 1001: the error goes on to the shared error watch (counted under the calling goku_u_* module, which stops after 20 errors / 60 s)
function M.loop(ms,fn,name)name=name or(Travel.caller and Travel.caller(3))
 return Travel.loop(ms,function()local ok,e=pcall(fn);if not ok then if M.log then M.log('LOOP '..tostring(e))end;error(e,0)end end,name)end
M.loaded={}
function M.start(api)
 M.api=api;M.log=function(s)api.log('EXTRAS_U '..s)end
 _G.GokuExtraPower=1
 for _,name in ipairs(M.MODULES)do
  local ok,mod=pcall(require,name)
  if ok and type(mod)=='table'and type(mod.start)=='function'then
   local ok2,e=pcall(mod.start,api,M);M.loaded[name]=ok2
   M.log(name..(ok2 and' hazir'or(' baslatilamadi '..tostring(e))))
  elseif ok then M.log(name..' start yok')
  elseif not tostring(mod):find('not found')then M.log(name..' yuklenemedi '..tostring(mod))end
 end
end
return M
