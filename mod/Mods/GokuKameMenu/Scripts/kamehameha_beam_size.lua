-- Claude 2026-11-21 job 2170 BEAM_SIZE (user 21.11: 'skilin hangi yuzdeler arasi boyutunu ayarlayabilecegimiz ayarda gelsin secenekler:
--  ARASINDA: %100 oranindaki boyut maks boyut secilir ve ona gore altindaki %'likler olceklendirilir / Sabit: bir kat belirlenir ve isin
--  %'desi ne olursa olsun o boyutta cikar'). One size rule for the beams of the shared beam engine (Kamehameha family incl. the Gogeta /
--  Vegito variants, Final Flash, Galick Gun, Gigantic Cannon, mouth beam; MANA WAVE and RAZUL looks; Special Beam Cannon not affected):
--   ARASINDA (range, default): the size at 100 % charge = MULT x the old 100 % size; every lower charge keeps the old charge -> size curve
--     scaled by the same MULT (x1 = exactly the old sizes).
--   SABIT (fixed): the beam has MULT x the old 100 % size at any charge.
--  'Size' = the visible thickness (Razul NS_Beam Scale_E, Mana Wave NS_Ray_5 Y/Z + muzzle / impact / sphere that follow it, the old mesh
--  beam). job 2171 BEAM_SIZE_VISUAL (user 21.11 14:2x 'bizim animasyon boyutuna gore toprak delme vs hitboxu degismesin, ben boyutu oyunda degistirsem bile bizim belirledigimiz ayarlarda kalsin'): VISUAL ONLY - the hit width and the terrain pierce radius stay on the charge (as before 2170).
--  Length, damage, Ki cost, crater, explosion and the charge orb are unchanged. MULT x0.25 - x5 in steps of 0.25, default x1.
--  File Mods/GokuKameMenu/beam_size.txt: line 1 'range' | 'fixed', line 2 the multiplier (no file / bad values = ARASINDA x1).
--  Read once at load; the AYARLAR rows (same Lua state) call M.set, MODU SIFIRLA calls M.reload. No per-tick file access.
local M={FILE='Mods/GokuKameMenu/beam_size.txt',MIN=.25,MAX=5,STEP=.25,DEFAULT_MODE='range',DEFAULT_MULT=1}
-- job 2172 BEAM_SIZE_MIN (user 21.11 'bizim isinlari 0.25'ten kucuk yapamiyoruz, onu duzelt'): x0.05 - x5 in 0.05 steps (PER = steps per 1, so a
--  snapped value is n / 20 = the nearest double, x1 exactly 1). SAFE_MIN: the size fraction handed to the renderers never goes below it (the
--  smallest real one is Galick's own Mana Wave .25 x .05 = .0125 before its x.5 visual scale), so no Niagara / ray / sphere scale can be 0 or
--  negative. CYCLE_SMALL / CYCLE_BIG: Ki-menu press step below / from x1 (M.nextStep), x5 wraps to x0.05.
M.MIN=.05;M.STEP=.05;M.PER=20;M.SAFE_MIN=.001;M.CYCLE_SMALL=.05;M.CYCLE_BIG=.25
local state={mode='range',mult=1}
local function clamp01(v)v=tonumber(v)or 0;if v~=v then return 0 end;return math.max(0,math.min(1,v))end
function M.snap(x)
 x=tonumber(x);if not x or x~=x or x==math.huge or x==-math.huge then return nil end
 x=math.max(M.MIN,math.min(M.MAX,x))
 local s=math.floor(x*M.PER+.5)/M.PER -- job 2172 BEAM_SIZE_MIN (was floor(x/STEP+.5)*STEP: .05 multiples drift)
 return math.max(M.MIN,math.min(M.MAX,s))
end
function M.parse(a,b)
 local mode=((a or''):lower():match('^%s*(%a+)'))
 if mode~='range'and mode~='fixed'then mode=M.DEFAULT_MODE end
 local mult=M.snap(((b or''):gsub(',','.')):match('^%s*x?%s*([%d%.]+)'))or M.DEFAULT_MULT
 return mode,mult
end
function M.reload()
 local a,b
 local ok,f=pcall(io.open,M.FILE,'r')
 if ok and f then pcall(function()a=f:read('*l');b=f:read('*l')end);pcall(function()f:close()end)end
 state.mode,state.mult=M.parse(a,b)
 return state.mode,state.mult
end
function M.mode()return state.mode end
function M.mul()return state.mult end
function M.isDefault()return state.mode=='range'and state.mult==1 end
function M.modeName()return state.mode=='fixed'and'SABIT'or'ARASINDA'end
function M.label()local s=string.format('%.2f',state.mult):gsub('0+$',''):gsub('%.$','');return'x'..s end
function M.set(mode,mult)
 if mode~='range'and mode~='fixed'then mode=state.mode end
 state.mode=mode;state.mult=M.snap(mult)or state.mult
 local s=string.format('%.2f',state.mult):gsub('0+$',''):gsub('%.$','')
 pcall(function()local f=io.open(M.FILE,'w');if f then f:write(state.mode..'\n'..s);f:close()end end)
 return state.mode,state.mult
end
-- Visible size: the renderers pass their own charge -> size fraction function (fraction(ratio), = 1 at 100 %). Default = that very
-- call (bit-identical to the old sizes); ARASINDA = fraction(ratio) x MULT; SABIT = fraction(1) x MULT.
function M.fraction(ratio,fraction)
 if state.mode=='range'and state.mult==1 then return fraction(ratio)end
 if state.mode=='fixed'then return math.max(M.SAFE_MIN,fraction(1)*state.mult)end -- job 2172 BEAM_SIZE_MIN: never 0 / negative
 return math.max(M.SAFE_MIN,fraction(ratio)*state.mult)
end
-- job 2172: Ki-menu press (AYARLAR row flip): +CYCLE_SMALL below x1, +CYCLE_BIG from x1, x5 -> x0.05
function M.nextStep(g)g=tonumber(g)or 1;if g>=M.MAX-1e-6 then return M.MIN end;return M.snap(g+(g<1-1e-6 and M.CYCLE_SMALL or M.CYCLE_BIG))end
-- Old mesh beam width (engine meshRadius, linear in the charge); SABIT = as at 100 % charge. Not used for the hit / pierce width (job 2171).
function M.charge(ratio)if state.mode=='fixed'then return 1 end;return clamp01(ratio)end
M.reload()
return M
