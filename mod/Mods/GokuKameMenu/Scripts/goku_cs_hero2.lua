-- Claude 2026-11-07 job 1397 HERO_PASSIVES2, GokuKameMenu part (a goku_combat_skills feature, 50 ms hub tick, same Lua state as the beams):
--  * BEAM factor  _G.GokuHeroBeamX(target) -> kamehameha_mana.damage multiplies OUR beam hits (kamehameha_engine, special beams, Razul,
--                 Mana Wave, detonation, beam clash) by GokuMod's 'beam_x' (Kefla POTARA GUCU +25 %); rush / skills / punches stay x1
--  * COUNTER      Gogeta KUSURSUZ FUZYON: GokuVisualPreview goku_instinct writes Mods/GokuVisualPreview/hero_counter.txt '<seq> <fight>'
--                 when it dodged the first hit of a fight -> the Alt+4 counter strike (goku_cs_counter.instant) runs at once, no key
-- job 1398 (v2): M.beamHooks / M.chargeHooks: functions(src, target) / () of goku_cs_hero3..5 multiply the beam factor / the Kamehameha
--  charge speed (_G.GokuHeroKameCharge, kamehameha.lua); M.isBeam(src) for them.
-- The GokuMod bridge Mods/GokuMod/hero_passive_state.txt is read at most every 0.5 s; a stamp older than 10 s or 'on 0' = everything x1.
local M={STATE='Mods/GokuMod/hero_passive_state.txt',COUNTER='Mods/GokuVisualPreview/hero_counter.txt',
 BEAM_SRC={kamehameha_engine=true,special_beams=true,special_beam_runtime=true,kamehameha_razul=true,kamehameha_manawave=true,
  kamehameha_detonation=true,goku_beam_clash=true,beam_visual_choice=true,kamehameha_shock_sphere=true,kamehameha=true,kamehameha_runtime=true}}
local Hub,L
local st,stAt={},-10
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
function M.state()
 local now=os.clock();if now-stAt<.5 and now>=stAt then return st end;stAt=now
 local t={};pcall(function()local f=io.open(M.STATE,'r');if f then for l in f:lines()do local k,v=l:match('^(%S+)%s+(.-)%s*$');if k then t[k]=v end end;f:close()end end)
 local s=tonumber(t.stamp);if not(s and math.abs(os.time()-s)<=10 and t.on=='1')then t={}end
 st=t;return st
end
-- the first Lua file on the call stack that is not the damage plumbing
function M.source()
 for lvl=2,18 do
  local i=debug.getinfo(lvl,'S');if not i then break end
  if i.what~='C'then local n=tostring(i.short_src or''):match('([^/\\]+)%.lua$')
   if n and n~='kamehameha_mana'and n~='goku_cs_lib'and not n:find('^goku_cs_hero')then return n end end
 end
end
M.beamHooks={};M.chargeHooks={}
function M.isBeam(src)return src~=nil and M.BEAM_SRC[src]==true end
function M.beamX(target)
 local x=tonumber(M.state().beam_x);if not finite(x)or x<=0 then x=1 end
 local ok,src=pcall(M.source);src=ok and src or nil
 local d=M.isBeam(src)and x or 1
 for _,h in ipairs(M.beamHooks)do local ok2,y=pcall(h,src,target);if ok2 and finite(y)and y>0 then d=d*y end end
 return d
end
function M.chargeX()local d=1;for _,h in ipairs(M.chargeHooks)do local ok,y=pcall(h);if ok and finite(y)and y>0 then d=d*y end end;return d end
function M.init(h,l)Hub,L=h,l
 _G.GokuHeroBeamX=function(target)local x=M.beamX(target);return x end
 _G.GokuHeroKameCharge=function()local x=M.chargeX();return x end -- not a tail call: the caller frame names the source
end
local seq,seqAt=nil,-10
function M.reset()end
function M.tick(c)
 if c.now-seqAt<.2 and c.now>=seqAt then return end;seqAt=c.now
 local s;pcall(function()local f=io.open(M.COUNTER,'r');if f then s=f:read('*l');f:close()end end)
 local n=tonumber(s and s:match('^(%d+)'))
 if seq==nil then seq=n or 0;return end -- baseline at start: an old request is never replayed
 if not n or n==seq then return end;seq=n
 if M.state().on~='1'then return end
 local t=c.locked
 if not L.valid(t)then L.log('HERO_PASSIVE Gogeta KUSURSUZ FUZYON: kacis oldu, kilitli hedef yok -> karsi saldiri yok');return end
 local ok,C=pcall(require,'goku_cs_counter')
 if ok and type(C)=='table'and C.instant then local ok2,why=pcall(C.instant,c,t);if not ok2 then L.log('HERO_PASSIVE Gogeta counter: '..tostring(why))end
  L.toast('@hero2@KUSURSUZ FUZYON! KARSI SALDIRI','1,.6,.2',2)
 else L.log('HERO_PASSIVE Gogeta counter: goku_cs_counter yok')end
end
return M
