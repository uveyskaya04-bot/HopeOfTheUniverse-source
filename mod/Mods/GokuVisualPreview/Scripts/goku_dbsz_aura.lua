-- Source Cascade graphs, authored for UE5.0; no gameplay asset loading/scanning.
local data=require('goku_aura_profiles')
local shared=require('goku_shared_aura')
local size=require('goku_aura_size') -- CLAUDE 1280
local M={forms=data.forms,systems={},ready=false}
for name,donor in pairs(shared.donors)do if data.forms[donor]then M.forms[name]=data.forms[donor]end end
local gameplay
local function valid(o)return o and o:IsValid()end
local function kill(c)
 if not valid(c) then return end
 -- Only reflected UFunctions are callable through UE4SS. KillParticlesForced
 -- and DeactivateSystem are native-only: calling them aborted all cleanup.
 -- Isolate each operation so one failure never leaves a visible emitter.
 pcall(function()c:SetVisibility(false,true)end)
 pcall(function()c:Deactivate()end)
 pcall(function()c:K2_DestroyComponent(c:GetOwner())end)
end
function M.preload(library,log,assetFn)
 assert(valid(library),'Source aura library missing')
 M.library=library
 local function add(o)
  if valid(o) then local name=o:GetFName():ToString();if name:find('^PS_EF_Aur') or name:find('^PS_EF_Cge') then M.systems[name]=o end end
 end
 local objects=library:GetPropertyValue('Objects')
 if type(objects)=='table' and type(objects.ForEach)~='function' then for _,o in pairs(objects)do add(o)end
 else objects:ForEach(function(_,o)add(o:get())end) end
 gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics');assert(valid(gameplay),'Aura gameplay helper missing')
 local count=0;for _ in pairs(M.systems)do count=count+1 end;assert(count>=120,'Incomplete aura library: '..count)
 M.ready=true;if log then log('SOURCE_AURA ready='..count..'; gameplay asset loads=0')end
 -- CLAUDE 1528 SHELL_MAT: soft flowing shell materials (ZZ_GokuAuraShell1528_P). Missing pak -> old shells, nothing else changes.
 if log then M.log=log end;M.readFile() -- CLAUDE 1529: shellset= / shelloff= are needed before the library is chosen
 local ok,why=false,'no shell set'
 for _,key in ipairs(M.SHELL_ORDER)do local set=M.SHELL_SETS[key]
  ok,why=pcall(function()
   assert(type(assetFn)=='function','no asset loader')
   local src=assetFn(set.lib)
   local kept=StaticConstructObject(src:GetClass(),src:GetOuter(),FName('GokuAuraShell'..key..'Retained'),0x80,0,false,false,src);assert(valid(kept),'retain failed')
   local mats={};local n=0
   local objs=kept:GetPropertyValue('Objects')
   local function take(o)if valid(o)then local nm=o:GetFName():ToString();if nm:find('^'..set.prefix)then mats[nm]=o;n=n+1 end end end
   if type(objs)=='table'and type(objs.ForEach)~='function'then for _,o in pairs(objs)do take(o)end else objs:ForEach(function(_,o)take(o:get())end)end
   assert(n>0,'no shell instances in library');M.shellLib=kept;M.shellMats=mats;M.SHELL_LIB=set.lib;M.SHELL_PREFIX=set.prefix;return key..': '..n
  end)
  if ok then break end
 end
 if log then log('AURA_SHELL '..(ok and('ready '..tostring(why)..' soft shell materials')or('not loaded (old shells kept): '..tostring(why))))end
 do local okF,whyF=false,'flamegain=off' -- CLAUDE 1671 FLAME_GAIN (ZZ_GokuFlameGain1670_P); missing pak -> flames keep their look
  if M.FLAME_GAIN then okF,whyF=pcall(function()
   assert(type(assetFn)=='function','no asset loader')
   local src=assetFn(M.FLAME_LIB);assert(valid(src),'library missing')
   local kept=StaticConstructObject(src:GetClass(),src:GetOuter(),FName('GokuFlameGain1670Retained'),0x80,0,false,false,src);assert(valid(kept),'retain failed')
   local mats={};local n=0
   local objs=kept:GetPropertyValue('Objects')
   local function take(o)if valid(o)then local nm=o:GetFName():ToString();if nm:find('^'..M.FLAME_PREFIX)then mats[nm]=o;n=n+1 end end end
   if type(objs)=='table'and type(objs.ForEach)~='function'then for _,o in pairs(objs)do take(o)end else objs:ForEach(function(_,o)take(o:get())end)end
   assert(n>0,'no flame instances in library');M.flameLib=kept;M.flameMats=mats;return n
  end)end
  if log then log('AURA_FLAME_GAIN '..(okF and('ready: '..tostring(whyF)..' flame / spark materials')or('not loaded (flames keep their look): '..tostring(whyF))))end
 end
 do local okD,whyD=false,'flamedensity=off' -- CLAUDE 1686 FLAME_DENSITY (ZZ_GokuFlameDensity1685_P); missing pak -> G1670 / old look
  if M.FLAME_DENSITY then okD,whyD=pcall(function()
   assert(type(assetFn)=='function','no asset loader')
   local src=assetFn(M.DENSITY_LIB);assert(valid(src),'library missing')
   local kept=StaticConstructObject(src:GetClass(),src:GetOuter(),FName('GokuFlameDensity1685Retained'),0x80,0,false,false,src);assert(valid(kept),'retain failed')
   local mats={};local n=0
   local objs=kept:GetPropertyValue('Objects')
   local function take(o)if valid(o)then local nm=o:GetFName():ToString();if nm:find('^'..M.DENSITY_PREFIX)then mats[nm]=o;n=n+1 end end end
   if type(objs)=='table'and type(objs.ForEach)~='function'then for _,o in pairs(objs)do take(o)end else objs:ForEach(function(_,o)take(o:get())end)end
   assert(n>0,'no density instances in library');M.densityLib=kept;M.densityMats=mats;return n
  end)end
  if log then log('AURA_FLAME_DENSITY '..(okD and('ready: '..tostring(whyD)..' flame / spark / updraft materials')or('not loaded (G1670 / old look kept): '..tostring(whyD))))end
 end
end
function M.stop(active,quiet)
 local d=active.dbszAura;active.dbszAura=nil
 if d then for _,entry in ipairs(d.components)do kill(entry.object)end end
end
local function clock(active)return active.actor:GetGameTimeSinceCreation()end
-- CLAUDE 1527 AURA_FLOW (user 16.11 14:2x 'bizim auralar bundan daha canli-akici gozukmeliydi'):
-- The library systems are one-shot (EmitterLoops=1, 1.25 s) and the old renew loop spawned every copy of every layer in the
-- SAME frame every 1.2 s (charge: 12 copies x 5 layers = 60 systems at once). Each copy carries the egg-shaped AuraCore /
-- @PulseWave / ChargeCore shell (one particle per burst) and the point light, so 12 identical shells were stacked
-- in phase: an opaque pale egg that restarted together every 1.2 s, and the flame / VAT-sphere layers pulsed in lock-step.
-- Now: (1) copies are spread evenly over the renew window (rolling, one copy every RENEW/copies s) so every layer is always
-- at a different point of its animation; (2) the shell + light emitters stay on only for SHELL_COPIES copies per window
-- (the Sparking Zero graph has exactly one shell per loop); the flame, sphere, crack and spark emitters keep the full
-- SZ_VISIBLE4 copy count, so the density the user asked for on 01.11 is unchanged; (3) a short charge grace so a one-tick
-- PowerUp? flicker no longer restarts the whole aura (start + end bursts) - the 14:22:19/14:22:21 double start in UE4SS.log.
-- Put M.FLOW=false to get the exact old behaviour back without reinstalling anything else.
M.FLOW=true
M.RENEW=1.2
M.SHELL_COPIES=2
M.SHELL_EMITTERS={'AuraCore','@PulseWave','ChargeCore','AuraCover','PLight_Aura','PLight_Charge'}
M.MAX_PER_TICK=4 -- copies per sync call at most (a long hitch never spawns a burst of 60 systems)
-- 1750 CHARGE_END | M.CHARGE_GRACE=.6
M.CHARGE_GRACE=.15 -- CLAUDE 1750 CHARGE_END: the charge phase ends <= ~0.3 s after the real charge (one 120 ms tick of a PowerUp? flicker still held)
-- CLAUDE 1527 AURA_SQUARES (user video 16.11 14:29 'o kare gibi parcalar estetigi bozuyor'): VF_Sphere_* are Sparking Zero GPU
-- point emitters (350/s, 1-3 s) that only look right while the SnakeFireworks vector field swirls them into thin snakes. The
-- vector field could not be ported (disabled in the library build) and the rate/life were capped, so what is left are
-- velocity-stretched masked quads flying straight out: the white square / rhombus shards around the feet. Hidden on every copy.
M.HIDE_EMITTERS={'VF_Sphere_S','VF_Sphere_M','VF_Sphere_OL','VF_Sphere_OR','VF_Sphere_M_CrossLight'}
-- Optional Mods/GokuVisualPreview/aura_flow.txt (no reinstall needed), one setting per line:
--   flow=off            old renew loop (all copies at once, shell on every copy)
--   shell=3             shell copies per window
--   hide=VF_Sphere_S,AuraInnerUR   emitter names hidden on every copy (replaces the list above; hide= alone hides nothing)
M.FILE='Mods/GokuVisualPreview/aura_flow.txt'
local fileRead=false
local function readFile()
 if fileRead then return end;fileRead=true
 local ok,f=pcall(io.open,M.FILE,'r');if not ok or not f then return end
 for line in f:lines()do
  local k,v=line:match('^%s*([%a_]+)%s*=%s*(.-)%s*$')
  if k=='flow'then M.FLOW=not(v=='off'or v=='0'or v=='false')
  elseif k=='shell'and tonumber(v)then M.SHELL_COPIES=math.max(1,math.min(12,math.floor(tonumber(v))))
  elseif k=='hide'then local list={};for n in v:gmatch('[^,%s]+')do list[#list+1]=n end;M.HIDE_EMITTERS=list
  elseif k=='native'and(v=='show'or v=='always'or v=='charge')then M.NATIVE=v
  elseif k=='shellmat'then M.SHELLMAT=not(v=='off'or v=='0'or v=='false')
  elseif k=='shellset'and M.SHELL_SETS[v]then local o={v};for _,x in ipairs(M.SHELL_ORDER)do if x~=v then o[#o+1]=x end end;M.SHELL_ORDER=o
  elseif k=='shellwave'then M.SHELL_WAVE=(v=='on'or v=='1'or v=='true') -- CLAUDE 1530
  elseif k=='shelloff'then local t={};for n in v:gmatch('[^,%s]+')do t[n]=true end;M.SHELL_OFF=t
  elseif k=='wavefit'then M.WAVE_FIT_ON=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1587
  elseif k=='localspace'then M.LOCAL_SPACE=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1641
  elseif k=='smallfit'then M.SMALL_FIT_ON=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1644
  elseif k=='smallfit2'then M.SMALL_FIT2_ON=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1647
  elseif k=='flyfx'then M.FLY_FX=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1649
  elseif k=='flycharge'then M.FLY_CHARGE=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1649
  elseif k=='flamegain'then M.FLAME_GAIN=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1671
  elseif k=='probe'then M.PROBE=(v=='on'or v=='1'or v=='true') -- CLAUDE 1672 / 1680: opt-in
  elseif k=='probeworld'then M.PROBE_WORLD=(v=='on'or v=='1'or v=='true') -- CLAUDE 1680: opt-in
  elseif k=='brightfallback'then M.BRIGHT_FALLBACK=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1674
  elseif k=='wavefix2'then M.WAVE_FIX2=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1682
  elseif k=='brightcurve'then M.BRIGHT_CURVE=(v=='on'or v=='1'or v=='true') -- CLAUDE 1683: opt-in 1681 curve
  elseif k=='shellupright'then M.SHELL_UPRIGHT=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1684
  elseif k=='flamedensity'then M.FLAME_DENSITY=not(v=='off'or v=='0'or v=='false') -- CLAUDE 1686
  elseif k=='godtint'then M.GOD_TINT_ON=not(v=='off'or v=='0'or v=='false') end -- CLAUDE 2720 GOD_TINT
 end
 f:close()
 if M.log then M.log('AURA_FLOW file: flow='..tostring(M.FLOW)..' shell='..M.SHELL_COPIES..' native='..M.NATIVE..' wave='..tostring(M.SHELL_WAVE)..' hide='..table.concat(M.HIDE_EMITTERS,','))end
end
M.readFile=function()return readFile()end -- CLAUDE 1529 (used by preload, defined above it in the file)
-- CLAUDE 1528 NATIVE_AURA (user 16.11 15:09/15:12: the white jagged zigzag strips stayed after every SZ emitter in the hide list was off):
-- they are the game's own power-up aura components on the player actors (AuraBody/AuraBodyMain/... Niagara), which main.lua forces
-- visible every tick and tints with the family LightSmokeColor (White = pure white). While a Sparking Zero aura is running they are
-- now hidden: NATIVE='charge' (default) during the SZ charge aura, 'always' whenever an SZ aura runs, 'show' = old behaviour.
M.NATIVE='charge'
-- CLAUDE 1528 SHELL_MAT: emitter index -> source shell MI (AuraCore / @PulseWave / ChargeCore), from playable-auras/graphs
M.SHELL={PS_EF_Aur00_00_01={[1]="MI_EF_Res_Tra_AuraReVa_00_00_Default000"},
 PS_EF_Aur00_00_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur00_00_05={[1]="MI_EF_Res_Tra_AuraReVa_00_00_Default000"},
 PS_EF_Aur00_07_01={[1]="MI_EF_Res_Tra_AuraReVa_00_00_Default000"},
 PS_EF_Aur00_07_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur00_07_05={[1]="MI_EF_Res_Tra_AuraReVa_00_00_Default000"},
 PS_EF_Aur01_00_01={[1]="MI_EF_Res_Tra_AuraReVa_01_00_Default000"},
 PS_EF_Aur01_00_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur01_00_05={[1]="MI_EF_Res_Tra_AuraReVa_01_00_Default000"},
 PS_EF_Aur03_00_01={[1]="MI_EF_Res_Tra_AuraReVa_01_00_Default001"},
 PS_EF_Aur03_00_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur03_00_05={[1]="MI_EF_Res_Tra_AuraReVa_01_00_Default001"},
 PS_EF_Aur04_00_01={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_00_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur04_00_05={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_02_01={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_02_03={[8]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur04_02_05={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_03_01={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_03_03={[9]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur04_03_05={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_04_01={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_04_03={[9]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur04_04_05={[1]="MI_EF_Res_Tra_AuraReVa_04_00_Default000"},
 PS_EF_Aur04_05_01={[1]="MI_EF_Res_Tra_AuraCore_Vermilion000"},
 PS_EF_Aur04_05_03={[6]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur04_05_05={[1]="MI_EF_Res_Tra_AuraCore_Vermilion001"},
 PS_EF_Aur04_06_01={[1]="MI_EF_Res_Tra_AuraCore_Appetite000"},
 PS_EF_Aur04_06_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur04_06_05={[1]="MI_EF_Res_Tra_AuraCoreSub_Appetite000"},
 PS_EF_Aur06_00_01={[1]="MI_EF_Res_Tra_AuraCore_Opal000"},
 PS_EF_Aur06_00_03={[7]="MI_EF_Res_Tra_AuraTempWave002"},
 PS_EF_Aur06_00_05={[1]="MI_EF_Res_Tra_AuraCore_Opal001"},
 PS_EF_Aur06_01_01={[1]="MI_EF_Res_Tra_AuraCore_Opal100"},
 PS_EF_Aur06_01_03={[7]="MI_EF_Res_Tra_AuraTempWave002"},
 PS_EF_Aur06_01_05={[1]="MI_EF_Res_Tra_AuraCore_Opal101"},
 PS_EF_Aur13_00_01={[1]="MI_EF_Res_Tra_AuraReVa_13_00_Default000"},
 PS_EF_Aur13_00_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur13_00_05={[1]="MI_EF_Res_Tra_AuraReVa_13_00_Default000"},
 PS_EF_Aur13_01_01={[1]="MI_EF_Res_Tra_AuraCore_Tourmaline000"},
 PS_EF_Aur13_01_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur13_01_05={[1]="MI_EF_Res_Tra_AuraCore_TourmalineSub000"},
 PS_EF_Aur13_02_01={[1]="MI_EF_Res_Tra_AuraReVa_13_02_Default000"},
 PS_EF_Aur13_02_03={[7]="MI_EF_Res_Tra_AuraTempWave001"},
 PS_EF_Aur13_02_05={[1]="MI_EF_Res_Tra_AuraReVa_13_02_Default000"},
 PS_EF_Cge00_00_01={[3]="MI_EF_Res_Tra_ChargeReVa_00_00_Default000"},
 PS_EF_Cge00_07_01={[3]="MI_EF_Res_Tra_ChargeReVa_00_00_Default000"},
 PS_EF_Cge01_00_01={[7]="MI_EF_Res_Tra_ChargeReVa_01_00_Default000"},
 PS_EF_Cge03_00_01={[6]="MI_EF_Res_Tra_ChargeReVa_01_00_Default001"},
 PS_EF_Cge04_00_01={[5]="MI_EF_Res_Tra_ChargeReVa_04_00_Default000"},
 PS_EF_Cge04_02_01={[6]="MI_EF_Res_Tra_ChargeReVa_04_00_Default000"},
 PS_EF_Cge04_03_01={[7]="MI_EF_Res_Tra_ChargeReVa_04_00_Default000"},
 PS_EF_Cge04_04_01={[7]="MI_EF_Res_Tra_ChargeReVa_04_00_Default000"},
 PS_EF_Cge04_05_01={[5]="MI_EF_Res_Tra_AuraChargeCore_Vermilion000"},
 PS_EF_Cge04_06_01={[6]="MI_EF_Res_Tra_ChargeReVa_04_06_Default000"},
 PS_EF_Cge06_00_01={[3]="MI_EF_Res_Tra_AuraChargeCore_Opal000"},
 PS_EF_Cge06_01_01={[3]="MI_EF_Res_Tra_AuraChargeCore_Opal100"},
 PS_EF_Cge13_00_01={[4]="MI_EF_Res_Tra_ChargeReVa_13_00_Default000"},
 PS_EF_Cge13_01_01={[4]="MI_EF_Res_Tra_ChargeReVa_13_01_Default000"},
 PS_EF_Cge13_02_01={[4]="MI_EF_Res_Tra_ChargeReVa_13_02_Default000"}}
-- CLAUDE 1529 SHELL_SET (user 16.11 15:5x 'dragonball sparking zero videosuna uydur'): v3 painted shell (1529) first, 1528 soft shell as
-- fallback; aura_flow.txt 'shellset=1528' picks the older look. SHELL_OFF families draw no egg at all (DBSZ SSG has no egg, only body fire).
-- CLAUDE 1530 SHELL_V5 (user test 16.11 16:17: 'UI'da butun dunya kirmizi, SSB'de sari-yesil; auralar cok saydam; eski bloklu kabuk'):
--  * the full-screen tint was the @PulseWave (MI_..._AuraTempWave*) swap: that expanding wave sphere grows past the camera, and the
--    1529 shell material is TWO-SIDED additive with a fresnel cut that is fully open from inside, coloured by the wave's (unused,
--    arbitrary) particle colour -> the whole screen red (Opal) / yellow-green (Appetite). The wave keeps its original material now
--    (SHELL_WAVE=false, aura_flow.txt shellwave=on brings the swap back);
--  * set 1530 (ZZ_GokuAuraShell1530_P, job 1530b) = v5 material: one-sided + camera-near fade (nothing can fill the screen any more),
--    soft bands instead of hard cel steps, lighter fill (no dark-blue blocks), about 2.3x stronger, less alpha erosion; same tints.
--    Order 1530 > 1529 > 1528: a missing pak falls back to the next set;
--  * AURA_SHELL check lines: GetMaterial read-back of the first swapped emitters (proves which MI the component really holds).
M.SHELL_WAVE=false
M.SHELL_SETS={['1530']={lib='/Game/GokuAuraShell1530/Runtime/GokuAuraShell1530Library.GokuAuraShell1530Library',prefix='MI_Shell1530_'},
 ['1529']={lib='/Game/GokuAuraShell1529/Runtime/GokuAuraShell1529Library.GokuAuraShell1529Library',prefix='MI_Shell1529_'},
 ['1528']={lib='/Game/GokuAuraShell1528/Runtime/GokuAuraShell1528Library.GokuAuraShell1528Library',prefix='MI_Shell1528_'}}
M.SHELL_ORDER={'1530','1529','1528'}
M.SHELL_OFF={Vermilion=true}
M.SHELL_LIB=M.SHELL_SETS['1529'].lib;M.SHELL_PREFIX='MI_Shell1529_'
M.SHELLMAT=true -- aura_flow.txt: shellmat=off keeps the old GokuSourceAura shell materials
local shellLogged=false
local shellChecked={};local shellChecks=0
local function shellMaterials(c,name)
 if not M.SHELLMAT or not M.shellMats then return end
 local map=M.SHELL[name];if not map then return end
 for idx,src in pairs(map)do
  local mat=(M.SHELL_WAVE or not src:find('TempWave',1,true))and M.shellMats[M.SHELL_PREFIX..src] -- CLAUDE 1530: wave keeps its own material
  if mat then local ok=pcall(function()c:SetMaterial(idx,mat)end)
   if not shellLogged then shellLogged=true;if M.log then M.log('AURA_SHELL SetMaterial '..(ok and'ok'or'failed')..' '..name..'['..idx..'] -> '..M.SHELL_PREFIX..src)end end
   if ok and M.log and shellChecks<8 and not shellChecked[name]then shellChecked[name]=true;shellChecks=shellChecks+1 -- CLAUDE 1530 read-back
    local got='?';pcall(function()local m=c:GetMaterial(idx);got=valid(m)and m:GetFName():ToString()or'nil'end)
    M.log('AURA_SHELL check '..name..'['..idx..'] GetMaterial='..got)
   end
  end
 end
end
function M.nativeHidden(active)
 if M.flyHideAll and M.flyHideAll(active)then return true end -- CLAUDE 1649 UCUS AURASI 0
 if M.bodyFireHide and M.bodyFireHide()then return true end -- CLAUDE 1681 VUCUT ALEVI 0
 local d=active and active.dbszAura
 if not d or M.NATIVE=='show' then return false end
 return M.NATIVE=='always' or d.phase=='charge'
end
-- One-shot diagnostic per charge start: every particle / Niagara component on the player actors with its asset and visibility.
local dumpClasses
function M.dump(active)
 if not M.log then return end
 if not dumpClasses then dumpClasses={}
  for _,p in ipairs({'/Script/Niagara.NiagaraComponent','/Script/Engine.ParticleSystemComponent'})do local c=StaticFindObject(p);if valid(c)then dumpClasses[#dumpClasses+1]=c end end
 end
 local actors={active.actor}
 pcall(function()local r=active.actor:GetPropertyValue('PlayerReference');if valid(r)then actors[#actors+1]=r end end)
 local n=0
 for _,a in ipairs(actors)do for _,cls in ipairs(dumpClasses)do
  pcall(function()local arr=a:K2_GetComponentsByClass(cls) -- CLAUDE 1649: a Lua table or a TArray (the 1528 ForEach-only form logged 'no native components')
   local function each(fn)if type(arr)=='table'and type(arr.ForEach)~='function'then for _,x in pairs(arr)do fn(x)end elseif arr then arr:ForEach(function(_,e)local g,o=pcall(function()return e:get()end);fn(g and o or e)end)end end
   each(function(c)if not valid(c)or n>=40 then return end
   local asset='?'
   if not pcall(function()local x=c:GetAsset();if valid(x)then asset=x:GetFName():ToString()end end)or asset=='?'then pcall(function()local x=c:GetPropertyValue('Template');if valid(x)then asset=x:GetFName():ToString()end end)end
   if asset:find('^PS_EF_')then return end
   local vis,act='?','?';pcall(function()vis=tostring(c:IsVisible())end);pcall(function()act=tostring(c:IsActive())end)
   n=n+1;M.log(string.format('AURA_DUMP %s %s asset=%s visible=%s active=%s',a:GetFName():ToString(),c:GetFName():ToString(),asset,vis,act))
  end)end)
 end end
 if n==0 then M.log('AURA_DUMP no native particle/Niagara components on the player actors')end
end
-- CLAUDE 1587 AURA_WAVE_FIT (user 19.11 screenshot: 'bizim kucuk aura hala kucuk, onu diger aurayla ayni boyda yap'): the second, smaller
--  egg around the chest / head in Base / SSJ / SSJ2 / SSJ3 / SSJ4 is the @PulseWave emitter of layer 03 (PS_EF_Aur00_00_03 /
--  Aur04_0x_03; charge + transform phases). Source graphs (transformations/aura-source/*.json): it uses the SAME mesh as the body
--  shell AuraCore of layer 01 (SM_EF_Res_AuraBaseSphereRe000) but StartSize 1.25/1.25/1.5 instead of 1.75/1.75/2.0 (White) or
--  1.5/1.5/2.0 (Gold A-D), and a ParticleModuleLocation +20 Z (AuraCore: none) -> a ~30 % smaller egg sitting higher. With
--  aura_flow.txt shellwave=on it carries the same 1530 shell material, so it reads as a second, smaller copy of the main aura.
--  Every other emitter of layer 03 is in the hide list, so the whole layer-03 component is now spawned with the AuraCore / PulseWave
--  size ratio and lowered by the scaled +20: same size and same centre as the main shell. Only these 5 families; colours unchanged.
--  aura_flow.txt wavefit=off = old size.
M.WAVE_FIT_ON=true
M.WAVE_OFFSET=20
-- 1587 original (5 families) | M.WAVE_FIT={White={xy=1.75/1.25,z=2.0/1.5},Gold_A={xy=1.5/1.25,z=2.0/1.5},Gold_B={xy=1.5/1.25,z=2.0/1.5},Gold_C={xy=1.5/1.25,z=2.0/1.5},Gold_D={xy=1.5/1.25,z=2.0/1.5}}
-- Claude 2026-11-19 job 1642 AURA_WAVE_FIT_ALL (user: 'kucuk aura bazi formlarda hala gorunuyor'): every one of the 15 colour families has
--  the same layer-03 @PulseWave (SM_EF_Res_AuraBaseSphereRe000, StartSize 1.25 / 1.25 / 1.5, Location +20 Z; source graphs
--  transformations/aura-source/PS_EF_Aur*_03.json), but its main shell (layer 01 AuraCore) differs per family. The fit is now taken
--  from each family's own AuraCore StartSize (xy = core xy / 1.25, z = core z / 1.5; centre lowered by the scaled +20 as in 1587):
--   White / White_B_Stencil_Purple / Crimson / Pink / Onyx  core 1.75 / 2.0   (Base, SSJ5, SSJ7Hell + GokuAFSSJ10, BlackBase)
--   Gold_A-D                                               core 1.5 / 2.0    (SSJ-SSJ4, GokuAFSSJ8/9/12, BlackSSJ-SSJ4LB)  = 1587
--   Tourmaline_B                                           core 1.5 / 1.75   (SSJ6, SSJ6Primal)
--   Appetite / Tourmaline                                  core 1.0 / 1.25   (SSB-SSB4, CCGoku, GokuTBSSJ4 / BlackRose 1-3)
--   Opal / Opal_B                                          core .75 / 1.15   (UI, BlackUI / MUI-MUI3, UltraDivine, BlackMUI*)
--   Vermilion  core 1.5 / 1.5 (AuraBaseSphere010; SHELL_OFF quiets the egg anyway)   (SSG, BlackGod)
--  Broly / Vegeta donor forms use their donor's family. In Appetite / Tourmaline / Opal the wave was BIGGER than the shell (it stuck
--  out around it); it is now the shell's size there too. aura_flow.txt wavefit=off = source size everywhere.
M.WAVE_CORE={White={1.75,2.0},White_B_Stencil_Purple={1.75,2.0},Crimson={1.75,2.0},Pink={1.75,2.0},Onyx={1.75,2.0},
 Gold_A={1.5,2.0},Gold_B={1.5,2.0},Gold_C={1.5,2.0},Gold_D={1.5,2.0},Tourmaline_B={1.5,1.75},Appetite={1.0,1.25},Tourmaline={1.0,1.25},
 Opal={.75,1.15},Opal_B={.75,1.15},Vermilion={1.5,1.5}}
M.WAVE_SIZE={1.25,1.5} -- @PulseWave StartSize xy / z (identical in all 15 source systems)
M.WAVE_FIT={}
for fam,c in pairs(M.WAVE_CORE)do M.WAVE_FIT[fam]={xy=c[1]/M.WAVE_SIZE[1],z=c[2]/M.WAVE_SIZE[2]}end
M.WAVE_SYS={}
for fam,f in pairs(M.WAVE_FIT)do local p=data.profiles[fam];if p and p.particles and p.particles['3']then M.WAVE_SYS[p.particles['3']]=f end end
local waveLogged=nil -- job 1642: per system
-- CLAUDE 1590 AURA_SIZE (user 19.11 'aura boyutlari da buyuyebilir, sinir yok'): AYARLAR > GORSEL > AURA BOYUTU writes
--  Mods/GokuVisualPreview/aura_scale.txt (multiplier, x0.1 and up, no upper limit, no file = x1). Every layer this module spawns (body
--  shell, fitted @PulseWave, flames, start / end bursts, charge) is scaled uniformly from the feet: size AND attach height x the
--  multiplier, so the egg keeps standing on the ground. Re-read at most once per second; the rolling copies (<= 2.6 s life) pick it up.
M.SCALE_FILE='Mods/GokuVisualPreview/aura_scale.txt'
local userScaleV,userScaleAt,userScaleLogged=1,nil,nil
function M.userScale()
 local now=os.clock()
 if userScaleAt and now<userScaleAt and now>=userScaleAt-2 then return userScaleV end
 userScaleAt=now+1
 local v;local ok,f=pcall(io.open,M.SCALE_FILE,'r')
 if ok and f then local s=f:read('*l');f:close();v=tonumber(((s or''):match('^%s*(%S+)'))or'')end
 if not v or v~=v or v==math.huge or v<=0 then v=1 end
 userScaleV=math.max(.1,v)
 if userScaleLogged~=userScaleV and M.log then userScaleLogged=userScaleV;M.log(string.format('AURA_SIZE user x%.3g',userScaleV))end
 return userScaleV
end
-- CLAUDE 1644 AURA_BRIGHT (user 19.11 SSB screenshot: 'mavi aura kabugu cok saydam / soluk' -> a setting): AYARLAR > GORSEL > AURA PARLAKLIGI
--  writes Mods/GokuVisualPreview/aura_bright.txt (x0 - x10, no file = x1 = the current look, nothing changes at x1). The shell / wave are the
--  1530 material M_GokuAuraShellPaint1530 (transformations/aura-shell-1530/shell_1530v5b_author_ue.py): ADDITIVE + unlit, emissive =
--  colour(bands + Fill x noise) x Intensity x (ParticleAlpha x AlphaWeight + AlphaFloor) x depth / camera fade. Additive has no real
--  opacity - how 'solid' the egg reads is Fill (hollow interior), AlphaFloor (the particle alpha fade) and ErodeFade (edge erosion); how
--  bright it is, is Intensity. So one multiplier k drives both: Intensity x k (no limit), and above x1 Fill / AlphaFloor go to 1 and
--  ErodeFade to 0 over x1 -> x2 (capped, like an alpha). Per new copy (<= 2.6 s life) one dynamic material instance on the swapped slot
--  (outer = that component: it dies with it, no handle kept); base values read once per source MI (numbers only). Re-read every 1 s.
M.BRIGHT_FILE='Mods/GokuVisualPreview/aura_bright.txt'
M.BRIGHT_DEFAULT={Intensity=1.5,Fill=.3,AlphaFloor=.55,ErodeFade=.15,Band1=.35,BandWidth=.2,Tongue=.5,Whiten=.7,DeepLift=.55,RimWeight=.7,NoiseWeight=.75} -- parent material defaults (fallback when a value cannot be read); 1681: + the shape / colour params
local brightV,brightAt,brightLogged,brightFail=1,nil,nil,nil
local brightBase={} -- source MI name -> {Intensity=,Fill=,AlphaFloor=,ErodeFade=} (numbers)
function M.userBright()
 local now=os.clock()
 if brightAt and now<brightAt and now>=brightAt-2 then return brightV end
 brightAt=now+1
 local v;local ok,f=pcall(io.open,M.BRIGHT_FILE,'r')
 if ok and f then local s=f:read('*l');f:close();v=tonumber(((s or''):match('^%s*(%S+)'))or'')end
 if not v or v~=v or v<0 or v==math.huge then v=1 end
 brightV=math.min(100,v) -- job 1679 MAX 100 (1648: uncapped)
 if brightLogged~=brightV and M.log then brightLogged=brightV;M.log(string.format('AURA_BRIGHT user x%.3g',brightV))end
 return brightV
end
-- CLAUDE 1681 SHELL_CURVE (user 19.11 'aura parlakligini duzeltelim'; 18:28 log: x100 = Intensity 149.5 read back OK, no visible change): the
--  shell is ADDITIVE, so a linear Intensity only drives it into white (and the camera exposure), the egg never looks fuller. Above 1 the value
--  now follows a soft curve s = log(k) / log(100) (x3 = .24, x10 = .5, x100 = 1): Intensity x (1 + 1.2 s) (x100 = 2.2x instead of 100x), Fill /
--  AlphaFloor full and ErodeFade 0 by x2 (as 1644), and the 1530 shape / colour params: Band1 x (1 - .6 s) and BandWidth x (1 + .5 s) =
--  thicker body band, RimWeight x (1 + .5 s) / NoiseWeight x (1 + .3 s) = more of the egg covered, Tongue x (1 + .4 s) = longer, sharper flame
--  tongues, Whiten x (1 - .85 s) and DeepLift x (1 - .8 s) = the form colour stays saturated instead of white. x1 = exactly the base values,
--  below 1 only Intensity x k (as before), x0 = the shell emitter off.
-- CLAUDE 1683 LINEAR_AGAIN (user 19.11 on 1681: 'oncesi daha mantikli, simdiki ayarda aradaki farki anlayamiyoruz'): the shell and flame values are
--  linear again exactly as before 1681 (shell Intensity x k, Fill / AlphaFloor full at x2; GokuGain = k); the 1681 soft curve + shape / colour
--  params only with aura_flow.txt brightcurve=on (next game start).
M.BRIGHT_CURVE=false
function M.shellCurve(k)if k<=1 then return 0 end;return math.min(1,math.log(k)/math.log(100))end
function M.brightParams(base,k) -- pure: the shell scalars for multiplier k (k = 1 -> the base values)
 local t=math.max(0,math.min(1,k-1))
 local function up(v)return v+(math.max(v,1)-v)*t end
 if k<=1 or not M.BRIGHT_CURVE then return{Intensity=base.Intensity*k,Fill=up(base.Fill),AlphaFloor=up(base.AlphaFloor),ErodeFade=base.ErodeFade*(1-t)}end -- CLAUDE 1683: linear again (pre-1681) unless brightcurve=on
 local s=M.shellCurve(k);local d=M.BRIGHT_DEFAULT;local function b(p)return base[p]or d[p]end
 return{Intensity=b('Intensity')*(1+1.2*s),Fill=up(b('Fill')),AlphaFloor=up(b('AlphaFloor')),ErodeFade=b('ErodeFade')*(1-t),
  Band1=b('Band1')*(1-.6*s),BandWidth=b('BandWidth')*(1+.5*s),RimWeight=b('RimWeight')*(1+.5*s),NoiseWeight=b('NoiseWeight')*(1+.3*s),
  Tongue=b('Tongue')*(1+.4*s),Whiten=b('Whiten')*(1-.85*s),DeepLift=b('DeepLift')*(1-.8*s)}
end
-- CLAUDE 1674 AURA_BRIGHT_CHECK (user 19.11: 'parlaklik ayarlari calismiyor, sinirsizda bile kabuk ayni'; 17:45 log: AURA_PARTS + AURA_BRIGHT base read,
--  but no line proved that the shell slot really holds the MID with the new values): after every shell MID the values are READ BACK
--  (K2_GetScalarParameterValue) and the slot is read back (GetMaterial(slot) == that MID). If either does not match, a second path is tried:
--  a MID made by KismetMaterialLibrary.CreateDynamicMaterialInstance (found by path), the values set on it and SetMaterial(slot) explicitly,
--  then read back again. One line per system / slot / value (max M.BRIGHT_LOG_MAX):
--    AURA_BRIGHT applied <system> slot <n> x<k> Intensity=<want> read=<got> Fill=<want> read=<got> GetMaterial=<name> via <path> OK|FAIL
--  aura_flow.txt brightfallback=off = no second path (lines still logged).
M.BRIGHT_FALLBACK=true;M.BRIGHT_LOG_MAX=60
local brightLogN,brightSeen=0,{}
local function bread(m,p)local v;pcall(function()v=m:K2_GetScalarParameterValue(FName(p))end);return type(v)=='number'and v or nil end
local function bsame(a,b)return type(a)=='number'and math.abs(a-b)<=1e-3*math.max(1,math.abs(b))end
function M.brightCheck(c,name,idx,mid,mat,want,k)
 local function state(m)
  local cur;pcall(function()cur=c:GetMaterial(idx)end)
  local slot=false;pcall(function()slot=valid(cur)and cur:GetFullName()==m:GetFullName()end)
  local gi,gf=bread(m,'Intensity'),bread(m,'Fill')
  return slot and bsame(gi,want.Intensity)and bsame(gf,want.Fill),gi,gf,valid(cur)and cur:GetFName():ToString()or'nil'
 end
 local good,gi,gf,cur=state(mid);local path='component MID'
 if not good and M.BRIGHT_FALLBACK then
  local kml=StaticFindObject('/Script/Engine.Default__KismetMaterialLibrary')
  if valid(kml)then
   local ok2,m2=pcall(function()return kml:CreateDynamicMaterialInstance(c,mat,FName('None'),0)end)
   if not ok2 or not valid(m2)then ok2,m2=pcall(function()return kml:CreateDynamicMaterialInstance(c,mat,FName('None'))end)end
   if ok2 and valid(m2)then
    for p,v in pairs(want)do pcall(function()m2:SetScalarParameterValue(FName(p),v)end)end
    pcall(function()c:SetMaterial(idx,m2)end)
    local g2,gi2,gf2,cur2=state(m2);path='KismetMaterialLibrary MID'
    if g2 then good,gi,gf,cur=g2,gi2,gf2,cur2 else path=path..' (also failed)';gi,gf,cur=gi2 or gi,gf2 or gf,cur2 end
   else path='component MID; KismetMaterialLibrary MID unavailable' end
  else path='component MID; no KismetMaterialLibrary' end
 end
 local key=name..'#'..idx..'#'..string.format('%.4g',k)..(good and'1'or'0')
 if M.log and brightLogN<M.BRIGHT_LOG_MAX and not brightSeen[key]then brightSeen[key]=true;brightLogN=brightLogN+1
  M.log(string.format('AURA_BRIGHT applied %s slot %d x%.4g Intensity=%.4g read=%s Fill=%.3g read=%s GetMaterial=%s via %s %s',name,idx,k,want.Intensity,gi and string.format('%.4g',gi)or'nil',want.Fill,gf and string.format('%.3g',gf)or'nil',cur,path,good and'OK'or'FAIL'))end
 return good,path
end
local function brightShell(c,name,k) -- job 1646: k = the part's value (was the single 1644 value)
 if k==nil then k=M.userBright()end;if math.abs(k-1)<1e-6 or brightFail then return end
 if not M.SHELLMAT or not M.shellMats then return end
 local map=M.SHELL[name];if not map then return end
 for idx,src in pairs(map)do
  local mat=(M.SHELL_WAVE or not src:find('TempWave',1,true))and M.shellMats[M.SHELL_PREFIX..src]
  if mat then
   local ok,mid=pcall(function()return c:CreateDynamicMaterialInstance(idx,mat,FName('None'))end)
   if not ok or not valid(mid)then brightFail=true;if M.log then M.log('AURA_BRIGHT dynamic material unavailable (shell keeps its look): '..tostring(mid))end;return end
   local base=brightBase[src]
   if not base then base={}
    for p,dv in pairs(M.BRIGHT_DEFAULT)do local okv,v=pcall(function()return mid:K2_GetScalarParameterValue(FName(p))end);base[p]=(okv and type(v)=='number')and v or dv end
    brightBase[src]=base
    if M.log then M.log(string.format('AURA_BRIGHT base %s Intensity=%.3g Fill=%.3g AlphaFloor=%.3g ErodeFade=%.3g',src,base.Intensity,base.Fill,base.AlphaFloor,base.ErodeFade))end
   end
   local want=M.brightParams(base,k)
   for p,v in pairs(want)do pcall(function()mid:SetScalarParameterValue(FName(p),v)end)end
   pcall(M.brightCheck,c,name,idx,mid,mat,want,k) -- CLAUDE 1674 read-back + second path
  end
 end
end
local shellOk -- nil = not tried yet, true/false after the first SetEmitterEnable attempt
local function off(c,list)
 for _,n in ipairs(list)do
  local ok=pcall(function()c:SetEmitterEnable(FName(n),false)end)
  if shellOk==nil then shellOk=ok;if M.log then M.log('AURA_FLOW SetEmitterEnable '..(ok and 'ok' or 'unavailable (shell stays on every copy)'))end end
  if not ok then return end
 end
end
local function quiet(c)off(c,M.SHELL_EMITTERS)end
-- CLAUDE 1641 AURA_LOCAL_SPACE (user 19.11 'sarj alinca bazen aura yana kayabiliyor'): the source graphs mix local-space and WORLD-space
--  emitters in one system (PS_EF_Aur00_00_01: M_AuraSpheres-1 / -2 have no bUseLocalSpace = world space; AuraCore / Cover / Inner = local).
--  Every copy is attached to the body (SpawnEmitterAttached, KeepRelativeOffset), but a world-space emitter leaves the particles it has
--  already emitted at the WORLD spot where they were born: while Goku moves / is pushed / turns during a charge (rolling copies, 2.6 s
--  each) that part of the aura stays behind and reads as the aura sliding sideways. Before the first spawn of each source system, every
--  emitter LOD's RequiredModule gets bUseLocalSpace=true (asset in memory only, nothing on disk; done before any component of that system
--  exists, so no running particle changes space). aura_flow.txt localspace=off = old behaviour (next game start).
M.LOCAL_SPACE=true
M.localDone={}
local localLogged=0
local function eachObj(arr,fn)
 if type(arr)=='table' and type(arr.ForEach)~='function' then for _,x in pairs(arr)do fn(x)end
 elseif arr then arr:ForEach(function(_,x)local ok,o=pcall(function()return x:get()end);fn(ok and o or x)end)end
end
local function localSpace(template,name)
 if not M.LOCAL_SPACE or M.localDone[name]~=nil then return end
 M.localDone[name]=false
 local switched,seen=0,0
 local ok,why=pcall(function()
  eachObj(template:GetPropertyValue('Emitters'),function(e)
   if not valid(e)then return end
   eachObj(e:GetPropertyValue('LODLevels'),function(lod)
    if not valid(lod)then return end
    local req=lod:GetPropertyValue('RequiredModule');if not valid(req)then return end
    seen=seen+1
    if req:GetPropertyValue('bUseLocalSpace')~=true then req:SetPropertyValue('bUseLocalSpace',true);switched=switched+1 end
   end)
  end)
 end)
 M.localDone[name]=ok
 if M.log and localLogged<16 and(switched>0 or not ok)then localLogged=localLogged+1
  M.log(ok and string.format('AURA_LOCAL_SPACE %s: %d of %d emitters world -> local',name,switched,seen)or('AURA_LOCAL_SPACE '..name..' failed: '..tostring(why)))end
end
-- CLAUDE 1684 AURA_SHELL_UPRIGHT (user 19.11 'ikinci kabuk aura bazen yamuk cikiyor' - the SECOND shell, layer 05 AuraCore): the layer-05
--  AuraCore uses a different egg mesh, SM_EF_Res_AuraBaseSphereRe001, which is NOT symmetric: its long axis leans about 25 degrees off the
--  mesh X axis (principal axis -0.909 / 0 / 0.416, Z extent -76.5 .. +66.5; the main shell's Re000 is straight, -68 .. +68). Rotated upright
--  by the emitter (pitch -90) it stands tilted to one side, and the 1644 fit (z x1.33 only) stretches that lean further - from the side it
--  looks crooked, from the front it does not ('bazen'). Before the first spawn of every layer-05 system the AuraCore mesh emitter gets the
--  main shell's straight Re000 (taken from a layer-01 template already in memory, no load; asset in memory only, nothing on disk) - with
--  StartSize 1.5 and the 1644 z x1.33 it is then exactly the ANA egg shape (1.5 / 1.5 / 2), same bottom. ANA itself is untouched.
--  aura_flow.txt shellupright=off = old behaviour (next game start).
M.SHELL_UPRIGHT=true
M.uprightDone={}
local uprightMesh
local function meshOfCore(template)
 local mesh
 pcall(function()eachObj(template:GetPropertyValue('Emitters'),function(e)
  if mesh or not valid(e)then return end
  local en='';pcall(function()en=e:GetPropertyValue('EmitterName'):ToString()end);if en~='AuraCore'then return end
  eachObj(e:GetPropertyValue('LODLevels'),function(lod)if mesh or not valid(lod)then return end
   local td=lod:GetPropertyValue('TypeDataModule');if valid(td)then local m=td:GetPropertyValue('Mesh');if valid(m)then mesh=m end end end)
 end)end)
 return mesh
end
function M.shellUpright(template,name)
 if not M.SHELL_UPRIGHT or M.uprightDone[name]~=nil then return end
 M.uprightDone[name]=false
 if not valid(uprightMesh)then uprightMesh=nil
  for sys,t in pairs(M.systems)do if M.ROLE[sys]=='1'and valid(t)then local m=meshOfCore(t);if valid(m)and m:GetFName():ToString()=='SM_EF_Res_AuraBaseSphereRe000'then uprightMesh=m;break end end end
 end
 local swapped,old=0,'?'
 local ok,why=pcall(function()
  assert(valid(uprightMesh),'no straight Re000 egg in the layer-01 templates')
  eachObj(template:GetPropertyValue('Emitters'),function(e)
   if not valid(e)then return end
   local en='';pcall(function()en=e:GetPropertyValue('EmitterName'):ToString()end);if en~='AuraCore'then return end
   eachObj(e:GetPropertyValue('LODLevels'),function(lod)
    if not valid(lod)then return end
    local td=lod:GetPropertyValue('TypeDataModule');if not valid(td)then return end
    local m=td:GetPropertyValue('Mesh');if valid(m)then old=m:GetFName():ToString()end
    if old=='SM_EF_Res_AuraBaseSphereRe001'then td:SetPropertyValue('Mesh',uprightMesh);swapped=swapped+1 end
   end)
  end)
 end)
 M.uprightDone[name]=ok
 if M.log then M.log(ok and string.format('AURA_SHELL_UPRIGHT %s AuraCore mesh %s -> %s (%d LOD)',name,old,swapped>0 and'SM_EF_Res_AuraBaseSphereRe000 (straight, = ANA)'or'unchanged',swapped)or('AURA_SHELL_UPRIGHT '..name..' failed: '..tostring(why)))end
end
-- CLAUDE 1682 AURA_WAVE_FIX2 (user 19.11 screenshot: 'AURA PARLAKLIGI KUCUK AURA: 0x' removes it - the small aura that starts at the torso is
--  KUCUK AURA = layer 03 @PulseWave): why the 1587 / 1642 fit (StartSize ratio + centre) never moved it: in the source graphs the wave's
--  SSParticleModuleLocationBoneSocket is ENABLED (socket_WAIST_Aura_Offset), the shell AuraCore's is DISABLED (bEnabled false). So every
--  wave particle is born at the WAIST socket of the skeleton (+20 Z), whatever pivot / offset the copy gets - always at the torso, and the
--  fit only changed its size. Before the first spawn of every layer-03 system, the bone-socket location module(s) of the @PulseWave emitter
--  get bEnabled = false (asset in memory only, nothing on disk; like 1641 localspace) - the wave is then born at the copy's own pivot, which
--  1642 already sets to the shell's centre / bottom, with the shell's size. Measuring rendered bounds is not possible: these systems use a
--  fixed relative bounding box of +-1e6 cm. aura_flow.txt wavefix2=off = old behaviour (next game start).
M.WAVE_FIX2=true
M.waveFixDone={}
function M.waveFix2(template,name)
 if not M.WAVE_FIX2 or M.waveFixDone[name]~=nil then return end
 M.waveFixDone[name]=false
 local off,seen,mods=0,0,{}
 local ok,why=pcall(function()
  eachObj(template:GetPropertyValue('Emitters'),function(e)
   if not valid(e)then return end
   local en='';pcall(function()en=e:GetPropertyValue('EmitterName'):ToString()end)
   if en~='@PulseWave'then return end
   eachObj(e:GetPropertyValue('LODLevels'),function(lod)
    if not valid(lod)then return end
    eachObj(lod:GetPropertyValue('Modules'),function(m)
     if not valid(m)then return end
     local cls='';pcall(function()cls=m:GetClass():GetFName():ToString()end)
     if cls:find('BoneSocket',1,true)or cls:find('SkelVert',1,true)then seen=seen+1;mods[cls]=true
      if m:GetPropertyValue('bEnabled')~=false then m:SetPropertyValue('bEnabled',false);off=off+1 end end
    end)
   end)
  end)
 end)
 M.waveFixDone[name]=ok
 if M.log then local cl={};for k in pairs(mods)do cl[#cl+1]=k end
  M.log(ok and string.format('AURA_WAVE_FIX2 %s @PulseWave: %d of %d bone-socket location modules off (%s) -> the wave is born at the copy pivot (shell bottom / size)',name,off,seen,#cl>0 and table.concat(cl,',')or'none found')
   or('AURA_WAVE_FIX2 '..name..' failed: '..tostring(why)))end
end
-- CLAUDE 1644 AURA_SMALL_FIT (user 19.11 'o kucuk aura bacaklardan baslasin ve en az govde kadar buyuk olsun' + 'normal auramizin basladigi
--  yerden'): after 1642 the remaining small egg is the layer-05 AuraCore (SM_EF_Res_AuraBaseSphereRe001; charge after 2.5 s and every
--  transform): StartSize per family from transformations/aura-source/PS_EF_Aur*_05.json, smaller than the layer-01 shell in 11 of 15
--  families (White 1.5 vs 1.75 / 2.0, Gold 1.5 vs 1.5 / 2.0 ...). Its whole layer-05 component (egg + crack pulses + spheres + light,
--  so they stay consistent) is now spawned with the shell's size ratio (same convention as 1587 / 1642: xy = StartSize X / Y, z = Z;
--  never smaller than the shell). Same pivot + same mesh bottom (+X 51 on Re000 / Re001) -> its bottom is EXACTLY the shell's bottom
--  (slightly below the feet), also with AURA BOYUTU (aura_scale.txt multiplies both the same way, from the feet). The charge shell
--  (PS_EF_Cge*_01, no exported graph) is measured once per system at runtime (ChargeCore StartSize / Location from the loaded
--  template) and fitted the same way when it is smaller; unreadable = left as it is (one AURA_SMALL_PROBE line).
--  aura_flow.txt smallfit=off = source sizes.
M.SMALL_FIT_ON=true
M.CORE_SIZE={White={1.75,1.75,2},Gold_A={1.5,1.5,2},Gold_B={1.5,1.5,2},Gold_C={1.5,1.5,2},Gold_D={1.5,1.5,2},White_B_Stencil_Purple={1.75,1.75,2},Tourmaline_B={1.5,1.5,1.75},Crimson={1.75,1.75,2},Appetite={1,1,1.25},Opal={0.75,0.75,1.15},Opal_B={0.75,0.75,1.15},Pink={1.75,1.75,2},Vermilion={1.5,1.5,1.5},Tourmaline={1,1,1.25},Onyx={1.75,1.75,2}}
M.L5_SIZE={White={1.5,1.5,1.5},Gold_A={1.5,1.5,1.5},Gold_B={1.5,1.5,1.5},Gold_C={1.5,1.5,1.5},Gold_D={1.5,1.5,1.5},White_B_Stencil_Purple={1.5,1.5,1.5},Tourmaline_B={1.5,1.5,1.5},Crimson={1.5,1.5,1.5},Appetite={1,1,1.25},Opal={0.8,0.8,1},Opal_B={0.8,0.8,1},Pink={1.5,1.5,1.5},Vermilion={1.5,1.25,1.5},Tourmaline={1,1,1.25},Onyx={1.5,1.5,1.5}}
function M.sizeFit(core,small) -- pure: component factors that make 'small' at least the shell 'core' (StartSize vectors)
 local xy=math.max(1,core[1]/small[1],core[2]/small[2]);local z=math.max(1,core[3]/small[3])
 if xy<1.001 and z<1.001 then return nil end
 return{xy=xy,z=z,off=small.off or 0}
end
M.SMALL_SYS={};M.CHARGE_SYS={}
for fam,p in pairs(data.profiles)do
 local c,l=M.CORE_SIZE[fam],M.L5_SIZE[fam]
 if c and l and p.particles and p.particles['5']then M.SMALL_SYS[p.particles['5']]=M.sizeFit(c,l)or false end
 if c and p.charge and p.charge['1']then M.CHARGE_SYS[p.charge['1']]=fam end
end
local smallLogged={}
local function readVec(st) -- a cooked FRawDistributionVector (Table.Values) or a plain vector -> {x,y,z} | nil
 local out={}
 pcall(function()local t=st.Table or st:GetPropertyValue('Table');local v=t.Values or t:GetPropertyValue('Values')
  if type(v)=='table'and type(v.ForEach)~='function'then for i=1,3 do out[i]=tonumber(v[i])end
  else v:ForEach(function(i,e)if #out<3 then local ok,x=pcall(function()return e:get()end);out[#out+1]=tonumber(ok and x or e)end end)end end)
 if #out<3 then pcall(function()local c=st.Constant or st;out={tonumber(c.X),tonumber(c.Y),tonumber(c.Z)}end)end
 if out[1]and out[2]and out[3]then return out end
end
function M.probeCharge(template) -- runtime: the charge shell emitter's StartSize (+ Location Z) from the loaded template, or nil
 local found
 pcall(function()
  eachObj(template:GetPropertyValue('Emitters'),function(e)
   if found or not valid(e)then return end
   local nm='';pcall(function()nm=e:GetPropertyValue('EmitterName'):ToString()end)
   if not(nm:find('ChargeCore',1,true)or nm=='AuraCore')then return end
   eachObj(e:GetPropertyValue('LODLevels'),function(lod)
    if found or not valid(lod)then return end
    local size,off
    eachObj(lod:GetPropertyValue('Modules'),function(m)
     if not valid(m)then return end
     local cls='';pcall(function()cls=m:GetClass():GetFName():ToString()end)
     if cls=='ParticleModuleSize'and not size then size=readVec(m:GetPropertyValue('StartSize'))end
     if cls=='ParticleModuleLocation'and not off then local v=readVec(m:GetPropertyValue('StartLocation'));if v then off=v[3]end end
    end)
    if size then size.off=off or 0;found={name=nm,size=size}end
   end)
  end)
 end)
 return found
end
local function smallFit(template,name)
 if not M.SMALL_FIT_ON then return nil end
 local f=M.SMALL_SYS[name]
 if f==nil and M.CHARGE_SYS[name]then
  local fam=M.CHARGE_SYS[name];local pr=M.probeCharge(template)
  f=pr and M.sizeFit(M.CORE_SIZE[fam],pr.size)or false;M.SMALL_SYS[name]=f
  if M.log then M.log(pr and string.format('AURA_SMALL_PROBE %s %s size %.3g/%.3g/%.3g off %.3g -> %s',name,pr.name,pr.size[1],pr.size[2],pr.size[3],pr.size.off,f and string.format('fit xy x%.2f z x%.2f',f.xy,f.z)or'not smaller (unchanged)')or('AURA_SMALL_PROBE '..name..': no charge shell size readable (unchanged)'))end
 end
 return f or nil
end
-- Claude 2026-11-19 job 1646 AURA_PARTS (user: 'her aura icin ayri parlaklik ayari olsun ve bu ayarlar 0'a cekilebilsin, 0'da gorunmez olur'):
--  AYARLAR > OYNANIS > AURA: one brightness per aura element, x0 - x10 (default x1), file Mods/GokuVisualPreview/aura_bright_parts.txt
--  (lines key=value; no file yet = the 1644 single aura_bright.txt value for the four shell parts, the others x1). Parts (source graphs
--  transformations/aura-source/PS_EF_Aur*_0x.json; emitters already hidden by aura_flow.txt hide= stay hidden):
--   ana      layer 01 AuraCore (1530 shell)            dimmable (shell material: Intensity / Fill / AlphaFloor / ErodeFade)
--   kucuk    layer 03 @PulseWave (wave egg)            dimmable (1530 wave material while shellwave=on; else on / off)
--   ikinci   layer 05 AuraCore (second egg)            dimmable
--   sarj     PS_EF_Cge*_00 / _01 (ki charge aura)      its shell slot dimmable; 0 = not spawned
--   alev     M_AuraSpheres-1/-2, AuraCover, M_AuraCrack-1/-2, @AuraCoreArm, @AuraCoreLeg (layers 01 / 02 / 05)
--   kivilcim M_Sparks, M_BodySparks (layers 01 / 03 / 05)
--   patlama  layer 00 start burst + layer 04 end burst (whole systems)
--  alev / kivilcim use the Sparking Zero particle materials (no brightness parameter): 0 = off, 0 - 1 = carried by only that share of
--  the rolling copies (thinner / softer), 1 and up = natural look. patlama: 0 = off, above 0 = natural (on / off only).
--  0 on a shell part disables that emitter (SetEmitterEnable) - only that element disappears.
M.PARTS={'ana','kucuk','ikinci','sarj','alev','kivilcim','patlama','ucus','vucut'} -- ucus: CLAUDE 1649 native flight boost aura (see FLY_FX); vucut: CLAUDE 1681 BODY_FIRE
M.SHELL_PARTS={ana=true,kucuk=true,ikinci=true,sarj=true}
M.PARTS_FILE='Mods/GokuVisualPreview/aura_bright_parts.txt'
M.PART_EMITTERS={alev={'M_AuraSpheres-1','M_AuraSpheres-2','AuraCover','M_AuraCrack-1','M_AuraCrack-2','@AuraCoreArm','@AuraCoreLeg'},kivilcim={'M_Sparks','M_BodySparks'},
 vucut={'Updraft01','Updraft01-2','Updraft02','Updraft02-2'}} -- vucut: CLAUDE 1681 the charge-start foot flames
M.ROLE={} -- system name -> '0'..'5' (layer) | 'c0' / 'c1' (charge)
for _,p in pairs(data.profiles)do for k,n in pairs(p.particles or{})do M.ROLE[n]=k end;for k,n in pairs(p.charge or{})do M.ROLE[n]='c'..k end end
M.ROLE_PART={['1']='ana',['3']='kucuk',['5']='ikinci',c0='sarj',c1='sarj'}
M.SHELL_EMITTER={ana='AuraCore',kucuk='@PulseWave',ikinci='AuraCore'}
function M.parseParts(text,legacy) -- pure: file text (or nil) + the old single value -> {part = value 0 - 10}
 local t={};for _,k in ipairs(M.PARTS)do t[k]=1 end
 if text==nil then if legacy and legacy~=1 then for k in pairs(M.SHELL_PARTS)do t[k]=legacy end end;return t end
 for k,v in tostring(text):gmatch('([%a_]+)%s*=%s*([^\r\n]+)')do
  local n=tonumber((v:gsub('^%s+',''):match('^[x%%]*([%d%.]+)')))if t[k]~=nil and n and n==n and n<math.huge then t[k]=math.max(0,math.min(100,n))end end -- job 1679 MAX 100
 return t
end
local partsV,partsAt,partsLogged=nil,nil,nil
function M.parts()
 local now=os.clock()
 if partsV and partsAt and now<partsAt and now>=partsAt-2 then return partsV end
 partsAt=now+1
 local text;local ok,f=pcall(io.open,M.PARTS_FILE,'r');if ok and f then text=f:read('*a');f:close()end
 partsV=M.parseParts(text,text==nil and M.userBright()or nil)
 local sig={};for _,k in ipairs(M.PARTS)do sig[#sig+1]=k..'='..string.format('%.3g',partsV[k])end;sig=table.concat(sig,' ')
 if partsLogged~=sig and M.log then partsLogged=sig;M.log('AURA_PARTS '..sig)end
 return partsV
end
local partAcc={}
local function partsApply(c,name,noShell)
 local role=M.ROLE[name];local pv=M.parts()
 local sp=M.ROLE_PART[role or'']
 if sp and M.SHELL_PARTS[sp]and not(M.FLOW and shellOk~=false and noShell)then
  local k=pv[sp]
  if k<=0 and M.SHELL_EMITTER[sp]then off(c,{M.SHELL_EMITTER[sp]});if shellOk==false then pcall(brightShell,c,name,0)end -- no SetEmitterEnable: Intensity 0
  elseif k>0 then pcall(brightShell,c,name,k)end
 end
 for part,list in pairs(M.PART_EMITTERS)do
  local v=pv[part]
  if v<=0 then off(c,list)
  elseif v<1 then local ak=part..(role or'');partAcc[ak]=(partAcc[ak]or 0)+v;if partAcc[ak]>=1 then partAcc[ak]=partAcc[ak]-1 else off(c,list)end end -- per system role: an even share of every layer's copies
 end
 if M.flameGain then pcall(M.flameGain,c,name,pv)end -- CLAUDE 1671 FLAME_GAIN (above 1 only)
end
M.partsApply=partsApply
-- CLAUDE 1671 FLAME_GAIN (user: ALEV VE AKIS / KIVILCIM 'x10'da bile neredeyse gorunmuyor'; option c, preview 1 / 3 / 10 approved): the flame /
--  spark particle materials have no gain (October ScreenSafe / ThinV2 bound), so above 1 the emitters of ALEV VE AKIS (M_AuraSpheres-1/-2,
--  AuraCover, M_AuraCrack-1/-2, @AuraCoreArm/-Leg) and KIVILCIM (M_Sparks, M_BodySparks) get a MID of the job-1670 copy of their own MI
--  (ZZ_GokuFlameGain1670_P, /Game/GokuFlameGain1670, MI_G1670_<source MI>; same graph + GokuGain: emissive x g, opacity unchanged at 1,
--  capped at 1 above 2) with GokuGain = the typed value. At 1 and below nothing changes (old material; 0 - 1 = the share of copies as before).
--  Per copy component (CreateDynamicMaterialInstance, the same owner-held pattern as the 1644 shell brightness; no handle kept past the
--  copy). Emitter index -> source MI is read once per system from the template (EmitterName + LOD 0 RequiredModule Material), with the
--  graph map M.FLAME as fallback. MIs without a 1670 copy (e.g. Opal arm cores AuraInner008 / 012) keep their look. Missing pak = nothing
--  changes. aura_flow.txt flamegain=off = old behaviour.
M.FLAME_GAIN=true
M.FLAME_LIB='/Game/GokuFlameGain1670/Runtime/GokuFlameGain1670Library.GokuFlameGain1670Library'
M.FLAME_PREFIX='MI_G1670_'
M.FLAME_NAMES={}
for part,list in pairs(M.PART_EMITTERS)do for _,n in ipairs(list)do M.FLAME_NAMES[n]=part end end
M.flameMap={} -- system -> {[idx]={mi,part}} or false
local flameFail,flameLogged,flameChecks,flameMapLogged=false,false,0,0
local function flameMapOf(template,name)
 local m=M.flameMap[name];if m~=nil then return m end
 m={};local n,idx=0,-1
 local ok=pcall(function()
  eachObj(template:GetPropertyValue('Emitters'),function(e)
   idx=idx+1;local i=idx
   if not valid(e)then return end
   local en='';pcall(function()en=e:GetPropertyValue('EmitterName'):ToString()end)
   local part=M.FLAME_NAMES[en];if not part then return end
   local mat
   eachObj(e:GetPropertyValue('LODLevels'),function(lod)
    if mat~=nil or not valid(lod)then return end
    local req=lod:GetPropertyValue('RequiredModule');mat=false
    if valid(req)then local mm=req:GetPropertyValue('Material');if valid(mm)then mat=mm:GetFName():ToString()end end
   end)
   if mat then m[i]={mat,part};n=n+1 end
  end)
 end)
 if not ok or n==0 then m=M.FLAME[name]or false end
 M.flameMap[name]=m
 if M.log and flameMapLogged<12 then flameMapLogged=flameMapLogged+1
  local s={};if m then for i,v in pairs(m)do s[#s+1]=i..'='..v[1]..(M.flameMats and M.flameMats[M.FLAME_PREFIX..v[1]]and''or'(no copy)')end end;table.sort(s)
  M.log('AURA_FLAME_MAP '..name..(ok and n>0 and' (template) 'or' (graph map) ')..table.concat(s,' '))end
 return m
end
-- CLAUDE 1681 FLAME_CURVE: GokuGain follows a soft curve too, g = min(k, 1 + 9 log(k) / log(100)) (x2 = 2, x3 = 3, x10 = 5.5, x100 = 10);
--  the G1670 copies have no colour parameter, so above ~x10 the flame core still goes white - the curve keeps the colour up to there.
function M.flameCurve(k)if k<=1 or not M.BRIGHT_CURVE then return k end;return math.min(k,1+9*math.min(1,math.log(k)/math.log(100)))end -- 1683: linear unless brightcurve=on
-- CLAUDE 1686 FLAME_DENSITY (user approved 'density instead of light'; preview 0 / 2 / 5 / 10): AURA YOGUNLUGU ALEV VE AKIS / KIVILCIM (0 - 10,
--  Mods/GokuVisualPreview/aura_density_parts.txt) drives GokuDensity of the job-1685 copies MI_D1685_<source MI> (opacity only:
--  lerp(op, saturate(op x (1 + 3 d)), saturate(d)) - the flame's own colour painted over a light background instead of added light). An emitter
--  takes the D1685 copy when its brightness is above 1 or its density above 0 (GokuGain = brightness, GokuDensity = density); without the
--  1685 pak the G1670 copy (brightness only) as before; at brightness <= 1 and density 0 nothing changes. aura_flow.txt flamedensity=off.
M.FLAME_DENSITY=true
M.DENSITY_LIB='/Game/GokuFlameDensity1685/Runtime/GokuFlameDensity1685Library.GokuFlameDensity1685Library'
M.DENSITY_PREFIX='MI_D1685_'
M.DENSITY_FILE='Mods/GokuVisualPreview/aura_density_parts.txt'
M.DENSITY_PARTS={'alev','kivilcim'}
function M.parseDensity(text)
 local t={};for _,k in ipairs(M.DENSITY_PARTS)do t[k]=0 end
 for k,v in tostring(text or''):gmatch('([%a_]+)%s*=%s*([^\r\n]+)')do
  local n=tonumber((v:gsub('^%s+',''):match('^[x%%]*([%d%.]+)')))if t[k]~=nil and n and n==n and n<math.huge then t[k]=math.max(0,math.min(10,n))end end
 return t
end
local densV,densAt,densLogged
function M.densityParts()
 local now=os.clock();if densV and densAt and now<densAt and now>=densAt-2 then return densV end;densAt=now+1
 local text;local ok,f=pcall(io.open,M.DENSITY_FILE,'r');if ok and f then text=f:read('*a');f:close()end
 densV=M.parseDensity(text)
 local sig='alev='..densV.alev..' kivilcim='..densV.kivilcim
 if densLogged~=sig and M.log then densLogged=sig;M.log('AURA_DENSITY_PARTS '..sig)end
 return densV
end
function M.flameGain(c,name,pv,template)
 if not M.FLAME_GAIN or flameFail or not(M.flameMats or M.densityMats)then return 0 end
 local dp=M.FLAME_DENSITY and M.densityParts()or{}
 local any=false;for part in pairs(M.PART_EMITTERS)do if(pv[part]or 1)>1 or(dp[part]or 0)>0 then any=true end end
 if not any then return 0 end
 template=template or M.systems[name];if not valid(template)then return 0 end
 local map=flameMapOf(template,name);if not map then return 0 end
 local n=0
 for idx,e in pairs(map)do
  local k=pv[e[2]]or 1;local dn=dp[e[2]]or 0
  if M.godDensityCap and M.godDensityCap[name]then dn=0 end -- CLAUDE 2720 GOD_TINT fallback: a God flame that could not be recoloured is never painted opaque
  local g=k>1 and M.flameCurve(k)or 1 -- 1681 / 1683: linear unless brightcurve=on; 1686: 1 when only the density is raised
  local mat,pre
  if M.FLAME_DENSITY and(k>1 or dn>0)and M.densityMats and M.densityMats[M.DENSITY_PREFIX..e[1]]then mat,pre=M.densityMats[M.DENSITY_PREFIX..e[1]],M.DENSITY_PREFIX -- CLAUDE 1686
  elseif k>1 and M.flameMats and M.flameMats[M.FLAME_PREFIX..e[1]]then mat,pre=M.flameMats[M.FLAME_PREFIX..e[1]],M.FLAME_PREFIX end
  if mat then
   local ok,mid=pcall(function()return c:CreateDynamicMaterialInstance(idx,mat,FName('None'))end)
   if not ok or not valid(mid)then flameFail=true;if M.log then M.log('AURA_FLAME_GAIN dynamic material unavailable (flames keep their look): '..tostring(mid))end;return n end
   pcall(function()mid:SetScalarParameterValue(FName('GokuGain'),g)end);n=n+1
   if pre==M.DENSITY_PREFIX then pcall(function()mid:SetScalarParameterValue(FName('GokuDensity'),dn)end)end -- CLAUDE 1686
   if M.log and flameChecks<6 then flameChecks=flameChecks+1
    local got,g='?','?';pcall(function()local mm=c:GetMaterial(idx);got=valid(mm)and mm:GetFName():ToString()or'nil'end)
    pcall(function()g=tostring(mid:K2_GetScalarParameterValue(FName('GokuGain')))end)
    local rd='-';if pre==M.DENSITY_PREFIX then pcall(function()rd=tostring(mid:K2_GetScalarParameterValue(FName('GokuDensity')))end)end
    M.log(string.format('AURA_FLAME_GAIN %s[%d] %s -> %s%s x%.3g = GokuGain %.3g density %.3g (GetMaterial=%s read=%s / %s)',name,idx,e[2],pre,e[1],k,k>1 and M.flameCurve(k)or 1,dn,got,tostring(g),rd))end
  end
 end
 return n
end
M.FLAME={ -- system -> {[emitter index]={source MI, part}}: emitter order of the in-game graphs (playable-auras/graphs, else aura-source), 0-based like M.SHELL
 PS_EF_Aur00_00_01={[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[8]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur00_00_02={[2]={"MI_EF_Res_Tra_AuraInner000","alev"},[3]={"MI_EF_Res_Tra_AuraInner000","alev"}},
 PS_EF_Aur00_00_05={[2]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[4]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[5]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur00_07_01={[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[8]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur00_07_05={[2]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[4]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[5]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"}},
 PS_EF_Aur01_00_01={[6]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[8]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[9]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur01_00_05={[2]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[4]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[5]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[6]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur03_00_01={[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[8]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[9]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"},[10]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur03_00_05={[2]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[4]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[5]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur04_00_01={[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[8]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur04_00_02={[2]={"MI_EF_Res_Tra_AuraInner000","alev"},[3]={"MI_EF_Res_Tra_AuraInner000","alev"}},
 PS_EF_Aur04_00_05={[2]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[4]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[5]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur04_02_01={[6]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[8]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[9]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur04_02_03={[7]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"}},
 PS_EF_Aur04_02_05={[3]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[4]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[5]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[6]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[7]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur04_03_01={[6]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[7]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"},[8]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[9]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[10]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur04_03_03={[6]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[7]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"}},
 PS_EF_Aur04_03_05={[3]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[4]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"},[5]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[7]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[8]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur04_04_01={[6]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[7]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"},[8]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[9]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[10]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur04_04_03={[6]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[7]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"}},
 PS_EF_Aur04_04_05={[3]={"MI_EF_Res_Pt_TempAuraSparksVA000","kivilcim"},[4]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"},[5]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[7]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[8]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur04_05_01={[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[8]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur04_05_05={[2]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[4]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[5]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur04_06_01={[2]={"MI_EF_Res_Pt_TempGodSparksVA000","kivilcim"},[3]={"MI_EF_Res_Pt_TempGodSparksVA001","kivilcim"}},
 PS_EF_Aur04_06_02={[2]={"MI_EF_Res_Tra_AuraInner000","alev"},[3]={"MI_EF_Res_Tra_AuraInner000","alev"}},
 PS_EF_Aur04_06_05={[3]={"MI_EF_Res_Pt_TempGodSparksVA000","kivilcim"},[4]={"MI_EF_Res_Pt_TempGodSparksVA001","kivilcim"},[9]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[10]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[11]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[12]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur13_00_01={[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[8]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur13_00_05={[2]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[4]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[5]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur13_01_01={[2]={"MI_EF_Res_Pt_TempGodSparksVA000","kivilcim"},[3]={"MI_EF_Res_Pt_TempGodSparksVA001","kivilcim"}},
 PS_EF_Aur13_01_05={[3]={"MI_EF_Res_Pt_TempGodSparksVA000","kivilcim"},[4]={"MI_EF_Res_Pt_TempGodSparksVA001","kivilcim"},[9]={"MI_EF_Res_Pt_AuraPulse_TmpMS000","alev"},[10]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[11]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[12]={"MI_EF_Res_Pt_AuraPulse_TmpMS001","alev"}},
 PS_EF_Aur13_02_01={[6]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[7]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[8]={"MI_EF_Res_Pt_AuraInner014","alev"},[9]={"MI_EF_Res_Pt_AuraInner014","alev"},[10]={"MI_EF_Res_Tra_AuraEventSonicTmp001","alev"}},
 PS_EF_Aur13_02_05={[2]={"MI_EF_Res_Pt_AuraSpheres_TmpVA000","alev"},[3]={"MI_EF_Res_Pt_AuraSpheres_TmpVA001","alev"},[4]={"MI_EF_Res_Pt_AuraInner014","alev"},[5]={"MI_EF_Res_Pt_AuraInner014","alev"}},
 PS_EF_Cge01_00_01={[6]={"MI_EF_Res_Pt_TempAuraSparksVA002","kivilcim"}},
 PS_EF_Cge04_02_01={[5]={"MI_EF_Res_Pt_TempAuraSparksVA002","kivilcim"}},
 PS_EF_Cge04_03_01={[5]={"MI_EF_Res_Pt_TempAuraSparksVA002","kivilcim"},[6]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"}},
 PS_EF_Cge04_04_01={[5]={"MI_EF_Res_Pt_TempAuraSparksVA002","kivilcim"},[6]={"MI_EF_Res_Pt_TempAuraSparksVA001","kivilcim"}},
 PS_EF_Cge13_01_01={[7]={"MI_EF_Res_Pt_AuraInner014","alev"},[8]={"MI_EF_Res_Pt_AuraInner014","alev"}},
 PS_EF_Cge13_02_01={[7]={"MI_EF_Res_Pt_AuraInner014","alev"},[8]={"MI_EF_Res_Pt_AuraInner014","alev"}}}
-- CLAUDE 1672 AURA_PROBE (user 19.11: UCUS AURASI 199 / 1.99e5 changed nothing; 17:45 log: no AURA_FLY_FX seen line, every AURA_DUMP empty,
--  AURA_FLY_STATE only at speed 0): the boost / small torso aura is not a particle component ON the player actors. READ-ONLY diagnostic:
--  once when a boost starts (flight pawn, sprint flag or real speed > M.FLY_FAST) and once when a charge starts (max M.PROBE_MAX each), it
--  logs every primitive component (class, name, asset / mesh, materials, overlay material, attach parent + socket, visible) of the flight
--  pawn, its PlayerReference, their attached / child actors, and every particle / Niagara / mesh component within M.PROBE_RADIUS of the
--  player (or attached to a player actor) that is not ours (PS_EF_*). While flying it logs speed (GetVelocity AND position delta) and the
--  sprint flag once a second (max M.PROBE_SPEED_LINES). Nothing is changed and no handle is kept between calls.
--  The real speed also feeds the 1649 boost check (GetVelocity of BP_Player can read 0 while the flight component moves it).
--  aura_flow.txt probe=off silences it.
M.PROBE=true;M.PROBE_MAX=4;M.PROBE_RADIUS=300;M.PROBE_SPEED_LINES=60;M.PROBE_LINES=90
-- CLAUDE 1678 PROBE_LIGHT (user 19.11 18:28: 'sarj alip birakirken donma'; UE4SS.log 18:28:33 'AURA_PROBE charge#4 ... 5924 ms'): the world-wide
--  FindAllOf('StaticMeshComponent' / 'SkeletalMeshComponent') of the 1672/1675 probe froze the game for up to 6 s on the voxel planet, and the
--  charge-start scan fires again on every PowerUp? flicker (charge start / release). Now: no charge scans (M.PROBE_CHARGE=false; the boost
--  scans of 18:27:58 already answered the question: nothing but the tail is near the player), max 2 boost scans, the world part only looks at
--  Niagara / particle components and switches itself off for the session if one scan takes longer than M.PROBE_BUDGET_MS.
-- CLAUDE 1680 PROBE_OFF (user 22:14 'o takilma yine oldu'; UE4SS.log 22:14:03 'boost#1 world scan took 2850 ms'): the probe has done its job (boost
--  scans found nothing but the tail), so it is OFF by default and the world part is gone unless explicitly asked for:
--  aura_flow.txt probe=on = player-actor scans + speed lines, probeworld=on in addition = the world-wide particle list (can stall for seconds).
M.PROBE=false;M.PROBE_CHARGE=false;M.PROBE_MAX=2;M.PROBE_BUDGET_MS=40;M.PROBE_WORLD=false;M.PROBE_WORLD_CLASSES={'NiagaraComponent','ParticleSystemComponent'}
local probeN={boost=0,charge=0};local probeSpeedN=0;local probeWas={};local probeLast={};local probeSpeedAt=0
local function pn(o)local s='?';pcall(function()s=o:GetFName():ToString()end);return s end
local function pcls(o)local s='?';pcall(function()s=o:GetClass():GetFName():ToString()end);return s end
local function ploc(o)local v;pcall(function()v=o:K2_GetActorLocation()end);if not v then pcall(function()v=o:K2_GetComponentLocation()end)end;return v end
local function pdist(a,b)if not a or not b then return 1e9 end;local dx,dy,dz=a.X-b.X,a.Y-b.Y,a.Z-b.Z;return math.sqrt(dx*dx+dy*dy+dz*dz)end
function M.realSpeed(actor)
 -- horizontal position delta per second (GetVelocity of the flight pawn can stay 0)
 local key=pn(actor);local p=ploc(actor);local now=os.clock();local last=probeLast[key]
 if not p then return last and last.sp or 0 end
 if not last then probeLast[key]={x=p.X,y=p.Y,t=now,sp=0};return 0 end
 local dt=now-last.t
 if dt>=.1 then last.sp=math.sqrt((p.X-last.x)^2+(p.Y-last.y)^2)/dt;last.x=p.X;last.y=p.Y;last.t=now end
 return last.sp
end
local function compInfo(c)
 local cl=pcls(c);local asset=''
 pcall(function()local x=c:GetAsset();if valid(x)then asset=pn(x)end end)
 if asset==''then pcall(function()local x=c:GetPropertyValue('Template');if valid(x)then asset=pn(x)end end)end
 if asset==''then pcall(function()local x=c:GetPropertyValue('StaticMesh');if valid(x)then asset=pn(x)end end)end
 if asset==''then pcall(function()local x=c:GetPropertyValue('SkeletalMesh');if valid(x)then asset=pn(x)end end)end
 local mats={};pcall(function()local n=c:GetNumMaterials();for i=0,math.min(n,6)-1 do local m=c:GetMaterial(i);mats[#mats+1]=valid(m)and pn(m)or'nil'end end)
 local ov='';pcall(function()local m=c:GetPropertyValue('OverlayMaterial');if valid(m)then ov=' overlay='..pn(m)end end)
 local par,sock='',''
 pcall(function()local p=c:GetAttachParent();if valid(p)then par=pn(p)end end);pcall(function()sock=c:GetAttachSocketName():ToString()end)
 local vis='?';pcall(function()vis=tostring(c:IsVisible())end);local act='';pcall(function()local a=c:IsActive();if a~=nil then act=' active='..tostring(a)end end)
 return string.format('%s %s asset=%s mats=[%s]%s parent=%s socket=%s visible=%s%s',cl,pn(c),asset,table.concat(mats,','),ov,par,sock,vis,act)
end
local probeCls
local function pclasses()
 if not probeCls then probeCls={}
  for _,p in ipairs({'PrimitiveComponent','ChildActorComponent','NiagaraComponent','ParticleSystemComponent','StaticMeshComponent','SkeletalMeshComponent'})do
   local c=StaticFindObject((p:find('Niagara',1,true)and'/Script/Niagara.'or'/Script/Engine.')..p);if valid(c)then probeCls[p]=c end end
 end
 return probeCls
end
function M.probeScan(active,reason)
 if not M.PROBE or not M.log then return end
 local t0=os.clock();local lines=0
 local function L(s)if lines<M.PROBE_LINES then lines=lines+1;M.log('AURA_PROBE '..reason..' '..s)end end
 local C=pclasses()
 local pawn=active.actor;local ref;pcall(function()local r=pawn:GetPropertyValue('PlayerReference');if valid(r)then ref=r end end)
 local here=ploc(pawn)
 local actors,seenA={},{}
 local function addA(a,why)if valid(a)then local k=pn(a)..'@'..pcls(a);if not seenA[k]then seenA[k]=true;actors[#actors+1]={a=a,why=why}end end end
 addA(pawn,'pawn');addA(ref,'PlayerReference')
 pcall(function()local o=active.component:GetOwner();addA(o,'goku-mesh-owner')end)
 for i=1,#actors do local a=actors[i].a
  if C.ChildActorComponent then pcall(function()eachObj(a:K2_GetComponentsByClass(C.ChildActorComponent),function(cc)if valid(cc)then local ch=cc:GetPropertyValue('ChildActor');addA(ch,'child of '..pn(a))end end)end)end
  pcall(function()local out={};a:GetAttachedActors(out,true);for _,x in pairs(out)do local o=x;pcall(function()if x.get then o=x:get()end end);addA(o,'attached to '..pn(a))end end)
 end
 local ours=0
 for _,e in ipairs(actors)do
  L(string.format('actor %s class=%s (%s) dist=%.0f',pn(e.a),pcls(e.a),e.why,pdist(ploc(e.a),here)))
  if C.PrimitiveComponent then pcall(function()eachObj(e.a:K2_GetComponentsByClass(C.PrimitiveComponent),function(c)
   if not valid(c)then return end
   local info=compInfo(c);if info:find('asset=PS_EF_',1,true)then ours=ours+1;return end
   L('  comp '..info)end)end)end
 end
 -- near / attached anywhere in the world (particle, Niagara, meshes) that are not ours
 local near=0
 local tw=os.clock()
 for _,k in ipairs(M.PROBE_WORLD and M.PROBE_WORLD_CLASSES or{})do -- CLAUDE 1678: particles only, no world-wide mesh lists
  local list;pcall(function()list=FindAllOf(k)end)
  if list then for _,c in pairs(list)do
   if near>=40 then break end
   local okc,keep=pcall(function()
    if not c:IsValid()then return false end
    local o=c:GetOwner();if valid(o)and seenA[pn(o)..'@'..pcls(o)]then return false end
    local par;pcall(function()local p=o:GetAttachParentActor();if valid(p)then par=pn(p)end end)
    local d=pdist(ploc(c),here)
    if d<=M.PROBE_RADIUS or(par and(par==pn(pawn)or(ref and par==pn(ref))))then
     local vis=false;pcall(function()vis=c:IsVisible()==true end);if not vis then return false end
     local info=compInfo(c);if info:find('asset=PS_EF_',1,true)then return false end
     return string.format('near %.0f cm owner=%s (%s)%s: %s',d,valid(o)and pn(o)or'?',valid(o)and pcls(o)or'?',par and(' attached to '..par)or'',info)
    end
    return false end)
   if okc and keep then near=near+1;L(keep)end
  end end
 end
 if M.PROBE_WORLD and(os.clock()-tw)*1000>M.PROBE_BUDGET_MS then M.PROBE_WORLD=false;L(string.format('world scan took %.0f ms > %d: world scan off for this session',(os.clock()-tw)*1000,M.PROBE_BUDGET_MS))end -- CLAUDE 1678
 L(string.format('done: %d actors, %d near components, %d of our PS_EF components skipped, %.0f ms',#actors,near,ours,(os.clock()-t0)*1000))
end
function M.probe(active)
 if not M.PROBE or not M.log then return end
 local pawn=active.actor;if not valid(pawn)then return end
 local ref;pcall(function()local r=pawn:GetPropertyValue('PlayerReference');if valid(r)then ref=r end end)
 local function flag(o,k)local v;pcall(function()v=o:GetPropertyValue(k)end);return v==true end
 local charge=flag(pawn,'PowerUp?')or(ref~=nil and flag(ref,'PowerUp?'))
 local boost=false
 if ref then
  local fast,_,sprint=M.flyFast(active);local rs=M.realSpeed(pawn);boost=fast
  local vsp=0;pcall(function()local v=pawn:GetVelocity();vsp=math.sqrt(v.X*v.X+v.Y*v.Y)end)
  local now=os.clock()
  if(rs>300 or vsp>300 or sprint)and now>=probeSpeedAt and probeSpeedN<M.PROBE_SPEED_LINES then probeSpeedAt=now+1;probeSpeedN=probeSpeedN+1
   local cmv='?';pcall(function()local cm=pawn:GetPropertyValue('CharacterMovement');if valid(cm)then local v=cm:GetPropertyValue('Velocity');cmv=string.format('%.0f',math.sqrt(v.X*v.X+v.Y*v.Y))end end)
   M.log(string.format('AURA_PROBE flight speed velocity=%.0f moved=%.0f movement=%s sprint=%s pawn PowerUp?=%s ref PowerUp?=%s boost=%s',vsp,rs,cmv,tostring(sprint),tostring(flag(pawn,'PowerUp?')),tostring(flag(ref,'PowerUp?')),tostring(fast)))end
 end
 for _,k in ipairs({'boost','charge'})do
  local on=(k=='boost'and boost)or(k=='charge'and charge)
  if on and not probeWas[k]and probeN[k]<M.PROBE_MAX and(k~='charge'or M.PROBE_CHARGE)then probeN[k]=probeN[k]+1;pcall(M.probeScan,active,k..'#'..probeN[k])end
  probeWas[k]=on
 end
end
-- CLAUDE 1649 AURA_FLY_BOOST (user 19.11: 'ucarken hizlanirsam bir aura aciliyor, yavaslayinca yok oluyor (aradigimiz auraya benziyor)' + 'Base
--  formda o aura mavi'): our Base aura family is White, so a BLUE aura that follows the flight speed is not one of our copies but a native
--  9 Days effect on the flight pawn (BP_Player) or its PlayerReference. Two parts:
--  1. FLY_FX: every 0.25 s on the flight pawn, every particle / Niagara component of both actors that is not one of ours (PS_EF_*) and not
--     a skill / hit effect is checked. While OUR aura runs it is hidden (it would be a second, small aura on the torso), and with
--     AURA PARLAKLIGI UCUS AURASI = 0 it is always hidden. Otherwise it stays as the game shows it but takes the current form's aura colour
--     (LightSmokeColor, like the native aura tint in main.lua) x the UCUS AURASI value (Niagara User.Color / User.ColorEnergy). Every new
--     component is logged once (AURA_FLY_FX seen ...) so the exact asset is known from the next UE4SS.log. Only what this code hid is shown
--     again. Its shape / size is the game's own asset and is not changed.
--  2. FLY_CHARGE: the flight pawn's own PowerUp? can be true while boosting; on the flight pawn a PowerUp? that only the pawn reports
--     (PlayerReference = the real ki charge, as ki_charge_audio reads it) while sprinting / faster than M.FLY_FAST is not a ki charge any
--     more, so the charge aura (charge shell + small layers) no longer opens on a boost. AURA_FLY_STATE lines log every change.
--  aura_flow.txt flyfx=off / flycharge=off = old behaviour.
M.FLY_FX=true
M.FLY_CHARGE=true
M.FLY_FAST=1500 -- cm/s horizontal: above this the flight counts as a boost even without the sprint flag
M.FLY_SKIP={'beam','kame','blast','bomb','sword','staff','hammer','wing','hit','impact','explo','dodge','instinct','omen','kaioken','annihil','tail',
 'projectile','punch','crater','debris','arrow','bow','shield','barrier','teleport','warp','heal'}
local flyCls,flyAt,flySeen,flySeenN,flyHidden=nil,nil,{},0,{}
local function flyProp(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function flyRef(active)local a=active and active.actor;if not valid(a)then return end;local r=flyProp(a,'PlayerReference');if valid(r)then return r end end
function M.flyFast(active)
 local a=active.actor;if not valid(a)then return false,0,false end
 local sprint=flyProp(a,'IsSprintBtnPressed')==true
 local sp=0;pcall(function()local v=a:GetVelocity();sp=math.sqrt(v.X*v.X+v.Y*v.Y)end)
 if M.realSpeed then local ok,rs=pcall(M.realSpeed,a);if ok and type(rs)=='number'and rs>sp then sp=rs end end -- CLAUDE 1672: the real (moved) speed too
 return sprint or sp>M.FLY_FAST,sp,sprint
end
function M.flySkip(asset)
 local s=tostring(asset or''):lower()
 if s:find('^ps_ef_')then return true end
 for _,w in ipairs(M.FLY_SKIP)do if s:find(w,1,true)then return true end end
 return false
end
function M.flyColor(active,k)
 local form=active.form or''
 local rgb=shared.uniqueNative and shared.uniqueNative[form]
 if not rgb then local donor=(shared.donors and shared.donors[form])or form;local cfg=data.profiles[M.forms[donor]or M.forms[form]or'']
  rgb=cfg and cfg.colors and cfg.colors.LightSmokeColor end
 if not rgb then return end
 local peak=math.max(rgb[1],rgb[2],rgb[3],.001);local m=3*k/peak
 return {R=rgb[1]*m,G=rgb[2]*m,B=rgb[3]*m,A=1}
end
local function flyEach(actor,fn)
 if not flyCls then flyCls={}
  for _,p in ipairs({'/Script/Niagara.NiagaraComponent','/Script/Engine.ParticleSystemComponent'})do local c=StaticFindObject(p);if valid(c)then flyCls[#flyCls+1]={cls=c,niagara=p:find('Niagara',1,true)~=nil}end end
 end
 for _,k in ipairs(flyCls)do
  local ok,arr=pcall(function()return actor:K2_GetComponentsByClass(k.cls)end)
  if ok and arr then eachObj(arr,function(c)if valid(c)then fn(c,k.niagara)end end)end
 end
end
local function flyRestore()
 for key,c in pairs(flyHidden)do flyHidden[key]=nil;if valid(c)then pcall(function()c:SetVisibility(true,true)end)end end
end
function M.flyFx(active)
 if not M.FLY_FX then return end
 local now=os.clock()
 if flyAt and now<flyAt and now>=flyAt-2 then return end
 flyAt=now+.25
 local ref=flyRef(active)
 if not ref then flyRestore();return end -- walking pawn: nothing to do
 local k=(M.parts().ucus)or 1
 local hide=active.dbszAura~=nil or k<=0
 local col=not hide and M.flyColor(active,k)or nil
 local fast,sp,sprint=M.flyFast(active)
 for _,actor in ipairs({active.actor,ref})do
  flyEach(actor,function(c,niagara)
   local asset='?'
   if niagara then pcall(function()local x=c:GetAsset();if valid(x)then asset=x:GetFName():ToString()end end)
   else pcall(function()local x=c:GetPropertyValue('Template');if valid(x)then asset=x:GetFName():ToString()end end)end
   if M.flySkip(asset)then return end
   local key=c:GetFullName()
   local vis=false;pcall(function()vis=c:IsVisible()==true end)
   if not flySeen[key]then flySeen[key]=true
    if M.log and flySeenN<30 then flySeenN=flySeenN+1
     local act='?';pcall(function()act=tostring(c:IsActive())end)
     M.log(string.format('AURA_FLY_FX seen %s %s asset=%s visible=%s active=%s speed=%.0f sprint=%s -> %s',actor:GetFName():ToString(),c:GetFName():ToString(),asset,tostring(vis),act,sp,tostring(sprint),hide and'hidden'or'form colour'))end
   end
   if hide then
    if vis then pcall(function()c:SetVisibility(false,true)end);flyHidden[key]=c end
   else
    if flyHidden[key]then flyHidden[key]=nil;pcall(function()c:SetVisibility(true,true)end)end
    if col and niagara then pcall(function()c:SetVariableLinearColor(FName('User.Color'),col);c:SetVariableLinearColor(FName('User.ColorEnergy'),col)end)end
   end
  end)
 end
end
local flyState
function M.flyCharge(active,pawnOn,refOn)
 -- pure decision + log: true = keep the pawn's PowerUp? as a ki charge
 if not M.FLY_CHARGE then return true end
 local fast,sp,sprint=M.flyFast(active)
 local keep=not(pawnOn and not refOn and fast)
 local sig=tostring(pawnOn)..tostring(refOn)..tostring(fast)
 if sig~=flyState and M.log then flyState=sig
  M.log(string.format('AURA_FLY_STATE pawn PowerUp?=%s ref PowerUp?=%s speed=%.0f sprint=%s -> %s',tostring(pawnOn),tostring(refOn),sp,tostring(sprint),keep and'charge as before'or'boost, no charge aura'))end
 return keep
end
function M.flyHideAll(active)return M.FLY_FX and flyRef(active)~=nil and((M.parts().ucus)or 1)<=0 end
M.SMALL_FIT2_ON=true -- CLAUDE 1647 AURA_SMALL_FIT2 (see spawn)
M.MESH_BOTTOM=51 -- SM_EF_Res_AuraBaseSphereRe000 / Re001: +X extent (the egg bottom), as in 1644
M.CRACK_EMITTERS={'M_AuraCrack-1','M_AuraCrack-2'}
M.CRACK_OTHERS={'@AuraCoreArm','@AuraCoreLeg','AuraCore','AuraCover','Dmy','M_AuraSpheres-1','M_AuraSpheres-2','M_BodySparks','M_Sparks','PLight_Aura','PLight_Charge',
 'Sphere_ribbon','Sphere_ribbonSource','VF_Sphere_OL','VF_Sphere_OR','VF_Sphere_S','VF_Sphere_M','VF_Sphere_M_CrossLight','InjectionCoreSpillMod','M_AuraCracksPlane',
 'AuraCoreCracks01','AuraInnerUR','AuraInnerUL','AuraInnerTR','AuraInnerTL','@PulseWave','ChargeCore'}
M.CRACK_LIFT={} -- system -> the cracks' lowest ParticleModuleLocation Z (source graphs)
for _,p in pairs(data.profiles)do if p.particles and p.particles['5']then M.CRACK_LIFT[p.particles['5']]=30 end end
M.CRACK_LIFT.PS_EF_Aur03_00_01=20 -- Crimson layer 01 (+20..+40)
local crackLogged={}
local sizeLogged -- CLAUDE 1673
-- CLAUDE 2720 GOD_TINT (user 24.11 12:53 'SSJ God aurasi sanirim siyah cikiyor'): every visible SSG aura part is a Vermilion flame whose
--  particle colour is ONE channel only: M_AuraSpheres-1/-2 + M_AuraCrack-1/-2 StartColor 5/.2/0 x ColorScaleOverLife 10/0/0 = 50/0/0,
--  @AuraCoreArm/-Leg 100/.25/0, charge Updraft 100/2/1 (in-game library graphs playable-auras/graphs/PS_EF_Aur04_05_0x / Cge04_05_00;
--  the shell / cover / lights are off for Vermilion, SHELL_OFF). Gold is 50/15/2.5, Blue 0/7.5/250, White 15/17.5/20 - two or three
--  channels. Those flames use translucent materials, and AURA YOGUNLUGU ALEV 10 (job 1686, GokuDensity) paints them almost opaque:
--  a pure-red flame has ~1/5 of the brightness of an equally strong gold one and no light core, so over the bright scene it reads as a
--  dark / black-red silhouette. Fix: before the first spawn of each Vermilion system (SSG, BlackGod and the God donors - same family),
--  the single-channel red flame emitters get a God crimson-pink colour in the loaded template (memory only, nothing on disk, same idea as
--  1641 localSpace): StartColor = R x GOD_TINT, a constant ColorScaleOverLife = its R on all three channels -> final 50 / 6 / 7.5.
--  Brightness (R) is unchanged; only G / B are added. Other families never match (G or B > 5 % of R) and are not touched.
--  Read-back check; if a write does not stick, that system's flames keep their colour but get GokuDensity 0 (never painted opaque).
--  aura_flow.txt godtint=off = old colours (next game start). One GOD_TINT line per system.
M.GOD_TINT_ON=true
M.GOD_TINT={1,.12,.15} -- final flame colour ratio R:G:B (God crimson-pink: near the red frame 236/66/66, enough G / B for a light core like the hair .82/.34/.47)
M.GOD_TINT_PURE=.05 -- single-channel red = G and B both <= 5 % of R
M.GOD_TINT_FAMILIES={Vermilion=true}
M.GOD_TINT_EMITTERS={['M_AuraSpheres-1']=true,['M_AuraSpheres-2']=true,['M_AuraCrack-1']=true,['M_AuraCrack-2']=true,['@AuraCoreArm']=true,
 ['@AuraCoreLeg']=true,Updraft01=true,['Updraft01-2']=true,Updraft02=true,['Updraft02-2']=true}
M.GOD_SYS={}
for fam in pairs(M.GOD_TINT_FAMILIES)do local p=data.profiles[fam]
 if p then for _,n in pairs(p.particles or{})do M.GOD_SYS[n]=fam end;for _,n in pairs(p.charge or{})do M.GOD_SYS[n]=fam end end end
M.godTintDone={};M.godDensityCap={}
function M.godTintPlan(s,c,t,pure)
 -- pure: StartColor s {r,g,b}, constant ColorScaleOverLife c {r,g,b} (nil = curve / none), ratio t -> new s, new c (nil = keep) | nil = not single-channel red
 t=t or M.GOD_TINT;pure=pure or M.GOD_TINT_PURE
 if type(s)~='table'or type(s[1])~='number'or type(s[2])~='number'or type(s[3])~='number'then return nil end
 local p={s[1],s[2],s[3]}
 if c then if type(c[1])~='number'or type(c[2])~='number'or type(c[3])~='number'then return nil end;p={s[1]*c[1],s[2]*c[2],s[3]*c[3]}end
 if not(p[1]>0)or p[2]>p[1]*pure or p[3]>p[1]*pure then return nil end
 return{s[1]*t[1],s[1]*t[2],s[1]*t[3]},c and{c[1],c[1],c[1]}or nil
end
local function godTable(st) -- Values TArray, EntryCount, EntryStride of a cooked FRawDistribution (nil when unreadable)
 local t,v,n,w;pcall(function()t=st.Table or st:GetPropertyValue('Table')end);if not t then return end
 pcall(function()v=t.Values or t:GetPropertyValue('Values')end)
 pcall(function()n=tonumber(t.EntryCount)end);pcall(function()w=tonumber(t.EntryStride)end)
 return v,n,w
end
local function godWrite(arr,vals) -- documented RemoteUnrealParam:set per element, then direct index assignment
 if arr==nil then return false end
 local ok=pcall(function()
  if type(arr)=='table'and type(arr.ForEach)~='function'then error('plain table')end
  local i=0;arr:ForEach(function(_,e)i=i+1;local x=vals[i];if x~=nil then e:set(x)end end)
 end)
 if not ok then ok=pcall(function()for i=1,#vals do arr[i]=vals[i]end end)end
 return ok
end
local function godSame(a,b)return a and b and math.abs(a[1]-b[1])<1e-3 and math.abs(a[2]-b[2])<1e-3 and math.abs(a[3]-b[3])<1e-3 end
function M.godTint(template,name)
 if not M.GOD_TINT_ON or not M.GOD_SYS[name]or M.godTintDone[name]~=nil then return end
 M.godTintDone[name]=false
 local done,fail,seen,names=0,0,0,{}
 local ok,why=pcall(function()
  eachObj(template:GetPropertyValue('Emitters'),function(e)
   if not valid(e)then return end
   local en='';pcall(function()en=e:GetPropertyValue('EmitterName'):ToString()end)
   if not M.GOD_TINT_EMITTERS[en]then return end
   eachObj(e:GetPropertyValue('LODLevels'),function(lod)
    if not valid(lod)then return end
    local sm,cm
    eachObj(lod:GetPropertyValue('Modules'),function(m)
     if not valid(m)then return end
     local cls='';pcall(function()cls=m:GetClass():GetFName():ToString()end)
     if cls=='ParticleModuleColor'and not sm then sm=m elseif cls=='ParticleModuleColorScaleOverLife'and not cm then cm=m end
    end)
    if not sm then return end
    local sst;pcall(function()sst=sm:GetPropertyValue('StartColor')end);if not sst then return end
    local sv,sn,sw=godTable(sst);if(sn and sn~=1)or(sw and sw~=3)then return end
    local s=readVec(sst);if not s then return end
    local cst,cv,c
    if cm then pcall(function()cst=cm:GetPropertyValue('ColorScaleOverLife')end)
     if cst then local cn,cw;cv,cn,cw=godTable(cst);if(cn==nil or cn==1)and(cw==nil or cw==3)then c=readVec(cst)end end end
    local ns,nc=M.godTintPlan(s,c);if not ns then return end
    seen=seen+1
    local function fresh(m,k)local v;pcall(function()v=readVec(m:GetPropertyValue(k))end);return v end -- re-read from the module (a copied struct would fake success)
    local good=godWrite(sv,ns)and godSame(fresh(sm,'StartColor'),ns)
    if good and nc then good=godWrite(cv,nc)and godSame(fresh(cm,'ColorScaleOverLife'),nc)end
    if good then done=done+1;names[#names+1]=en else fail=fail+1 end
   end)
  end)
 end)
 if not ok or fail>0 then M.godDensityCap[name]=true end
 M.godTintDone[name]=ok and fail==0
 if M.log then
  if not ok then M.log('GOD_TINT '..name..' failed: '..tostring(why)..' -> flames keep their colour, density 0 for this system')
  elseif seen==0 then M.log('GOD_TINT '..name..': no single-channel red flame emitter (unchanged)')
  else M.log(string.format('GOD_TINT %s: %d flame emitter(s) recoloured to %.2f / %.2f / %.2f (%s)%s',name,done,M.GOD_TINT[1],M.GOD_TINT[2],M.GOD_TINT[3],table.concat(names,','),
   fail>0 and(' | '..fail..' write(s) did not stick -> density 0 for this system')or' (read-back ok)'))end
 end
end
local function spawn(active,d,name,colors,scale,now,noShell)
 do local role=M.ROLE[name] -- CLAUDE 1646 AURA_PARTS: a whole system switched off (bursts / charge aura at 0) is not spawned at all
  if role then local pv=M.parts();if((role=='0'or role=='4')and pv.patlama<=0)or((role=='c0'or role=='c1')and pv.sarj<=0)then return end end end
 local template=M.systems[name];if not valid(template) then return end
 -- Every component auto-expires: both emitter duration and particle life <=1.25s.
 -- Source resident systems are centered on the waist, not the foot root.
 -- CLAUDE 1280 AURA_SIZE: per-family body fit (Goku unchanged: xy=z=height scale, centre 90*height)
 local xy,z,center,fam=size.get(active,d.form)
 if fam and size.logged~=fam..tostring(d.form) and M.log then size.logged=fam..tostring(d.form);M.log(string.format('AURA_SIZE %s family=%s xy=%.2f z=%.2f center=%.1f',tostring(d.form),fam,xy,z,center))end
 local sx,sz,cz=scale*xy,scale*z,center -- CLAUDE 1587 AURA_WAVE_FIT
 local fit=M.WAVE_FIT_ON and M.WAVE_SYS[name]
 if fit then sx=sx*fit.xy;sz=sz*fit.z;cz=center-M.WAVE_OFFSET*sz
  waveLogged=waveLogged or{};if not waveLogged[name] and M.log then waveLogged[name]=true;M.log(string.format('AURA_WAVE_FIT %s xy x%.2f z x%.2f centre %.1f -> %.1f',name,fit.xy,fit.z,center,cz))end end -- job 1642: one line per system
 do local sf=smallFit(template,name) -- CLAUDE 1644 AURA_SMALL_FIT: layer-05 egg / charge shell = the shell's size, same bottom
  if sf then sx=sx*sf.xy;sz=sz*sf.z;cz=center-(sf.off or 0)*sz
   if not smallLogged[name]and M.log then smallLogged[name]=true;M.log(string.format('AURA_SMALL_FIT %s xy x%.2f z x%.2f centre %.1f -> %.1f',name,sf.xy,sf.z,center,cz))end end end
 do local us=M.userScale();if us~=1 then sx=sx*us;sz=sz*us;cz=cz*us end end -- CLAUDE 1590 AURA_SIZE
 local sx0,sz0,cz0=sx,sz,cz -- CLAUDE 1673 AURA_SIZE_PARTS: base (AURA BOYUTU x fits) before the part size
 local SP=M.sizeParts();local us0=M.userScale();if us0<=0 then us0=1 end
 local coreB=M.CORE_SIZE[M.forms[d.form]or'']
 local B=(center-M.MESH_BOTTOM*(coreB and coreB[3]or 2)*scale*z)*us0 -- main shell bottom (as 1647), x AURA BOYUTU from the feet
 do local part=M.SIZE_ROLE[M.ROLE[name]or'']
  if part and SP[part]~=1 then sx,sz,cz=M.partScale(B,sx,sz,cz,SP[part],part=='patlama')
   sizeLogged=sizeLogged or{};if not sizeLogged[name..part]and M.log then sizeLogged[name..part]=true;M.log(string.format('AURA_SIZE_PART %s %s x%.3g -> scale %.2f / %.2f, pivot %.1f (bottom %.1f%s)',name,part,SP[part],sx,sz,cz,B,part=='patlama'and', centred'or''))end end end
 localSpace(template,name) -- CLAUDE 1641 AURA_LOCAL_SPACE
 if M.GOD_SYS[name]then pcall(M.godTint,template,name)end -- CLAUDE 2720 GOD_TINT (Vermilion systems only, once each)
 if M.WAVE_SYS and M.WAVE_SYS[name]then M.waveFix2(template,name)end -- CLAUDE 1682 AURA_WAVE_FIX2
 if M.ROLE[name]=='5'then M.shellUpright(template,name)end -- CLAUDE 1684 AURA_SHELL_UPRIGHT
 local c=gameplay:SpawnEmitterAttached(template,active.component,FName('root'),{X=0,Y=0,Z=cz},{Pitch=0,Yaw=0,Roll=0},{X=sx,Y=sx,Z=sz},0,true,0,true)
 if not valid(c) then return end
 if M.FLOW and shellOk~=false then -- CLAUDE 1527 AURA_FLOW / AURA_SQUARES
  if noShell then quiet(c) end
  if #M.HIDE_EMITTERS>0 then off(c,M.HIDE_EMITTERS)end
 end
 shellMaterials(c,name) -- CLAUDE 1528 SHELL_MAT
 -- 1646 per part | if not(M.FLOW and shellOk~=false and noShell)then pcall(brightShell,c,name)end -- CLAUDE 1644 AURA_BRIGHT (copies that show the shell)
 pcall(partsApply,c,name,noShell) -- CLAUDE 1646 AURA_PARTS
 local split={} -- CLAUDE 1673: alev / kivilcim at their own size (role 02 = all alev: already sized above)
 if M.FLOW and shellOk==true and M.ROLE[name]~='2'then
  for _,part in ipairs({'alev','kivilcim','vucut'})do if SP[part]~=1 and M.parts()[part]>0 then -- vucut: CLAUDE 1681
   local mine={};for _,en in ipairs(M.PART_EMITTERS[part])do mine[en]=true end
   local has=false;for _,en in ipairs(M.namesOf(template,name))do if mine[en]then has=true end end
   if has then off(c,M.PART_EMITTERS[part]);split[#split+1]=part end end end
 end
 if M.FLOW and shellOk~=false and not noShell and M.SHELL_OFF[M.forms[d.form]or'']then quiet(c)end -- CLAUDE 1529 SHELL_OFF (noShell copies are already quiet)
 for k,v in pairs(colors)do
  -- SZ_VISIBLE4 (Claude 2026-11-02 audit: this comment had swallowed the 'local color' declaration, so every DBSZ aura sync errored)
  local boost=d.boost or .14
  local color={X=v[1]*boost,Y=v[2]*boost,Z=v[3]*boost}
  c:SetVectorParameter(FName(k),color)
  c:SetColorParameter(FName(k),{R=color.X,G=color.Y,B=color.Z,A=1})
 end
 d.components[#d.components+1]={object=c,expires=now+2.6}
 for _,part in ipairs(split)do -- CLAUDE 1673 AURA_SIZE_PARTS: flame / spark-only copy at its own size, same bottom
  local mine={};for _,en in ipairs(M.PART_EMITTERS[part])do mine[en]=true end
  local others={};for _,en in ipairs(M.namesOf(template,name))do if not mine[en]then others[#others+1]=en end end
  if part=='alev'and M.SMALL_FIT2_ON and M.CRACK_LIFT[name]then for _,en in ipairs(M.CRACK_EMITTERS)do others[#others+1]=en end end -- cracks: own 1647 copy
  local px,pz,pc=M.partScale(B,sx0,sz0,cz0,SP[part],false)
  local ok3,c3=pcall(function()return gameplay:SpawnEmitterAttached(template,active.component,FName('root'),{X=0,Y=0,Z=pc},{Pitch=0,Yaw=0,Roll=0},{X=px,Y=px,Z=pz},0,true,0,true)end)
  if ok3 and valid(c3)then
   off(c3,others);pcall(partsApply,c3,name,true)
   for k,v in pairs(colors)do local boost=d.boost or .14;local col={X=v[1]*boost,Y=v[2]*boost,Z=v[3]*boost}
    pcall(function()c3:SetVectorParameter(FName(k),col);c3:SetColorParameter(FName(k),{R=col.X,G=col.Y,B=col.Z,A=1})end)end
   d.components[#d.components+1]={object=c3,expires=now+2.6}
   sizeLogged=sizeLogged or{};if not sizeLogged[name..'#'..part]and M.log then sizeLogged[name..'#'..part]=true;M.log(string.format('AURA_SIZE_PART %s %s own copy x%.3g, pivot %.1f (bottom %.1f)',name,part,SP[part],pc,B))end
  end
 end
 -- CLAUDE 1647 AURA_SMALL_FIT2 (user 19.11 17:00 video: 'o kucuk aura (govdede baslayan) hala orada'; frames 0:30 - 0:31, SSJ charge):
 --  the orange-red flame tongues that start at the chest and shoot up over the head are M_AuraCrack-1 / -2 (SM_EF_Res_TempAuraPulseMS000 /
 --  001; StartColor 5/3/1 x ColorScale 10/5/2.5, life 0.3 s, ParticleModuleLocation Z +30..+60, velocity +50, acceleration +500 Z) of the
 --  layer-05 system (charge after 2.5 s + transforms; Crimson also in layer 01, +20..+40). Their emitter offset sits on top of the layer
 --  pivot (90 = waist), so they always begin at the torso. They cannot be moved inside the shared component, so: the main copy keeps every
 --  other emitter (egg fitted by 1644 unchanged) and switches the cracks off; one extra crack-only copy of the same system is spawned with
 --  its pivot lowered so the tongues start EXACTLY at the main shell's bottom (centre - 51 x core Z x shell scale, the 1644 bottom),
 --  same size as the fitted layer (>= the shell), on the same body root; AURA BOYUTU (x us, from the feet) and ALEV VE AKIS (0 = no
 --  tongues, < 1 = fewer) apply as before. Needs SetEmitterEnable (shellOk); without it nothing changes. aura_flow.txt smallfit2=off.
 if M.SMALL_FIT2_ON and M.CRACK_LIFT[name]and M.FLOW and shellOk~=false then
  off(c,M.CRACK_EMITTERS)
  if shellOk==true and M.parts().alev>0 then
   local us=M.userScale();if us<=0 then us=1 end
   local core=M.CORE_SIZE[M.forms[d.form]or'']
   local bottom=center-M.MESH_BOTTOM*(core and core[3]or 2)*scale*z -- main shell bottom before AURA BOYUTU
   local czC=(bottom-M.CRACK_LIFT[name]*(sz0/us))*us
   local csx,csz;csx,csz,czC=M.partScale(B,sx0,sz0,czC,SP.alev,false) -- CLAUDE 1673: base size x ALEV VE AKIS size (was the layer copy's size), same bottom
   local ok2,c2=pcall(function()return gameplay:SpawnEmitterAttached(template,active.component,FName('root'),{X=0,Y=0,Z=czC},{Pitch=0,Yaw=0,Roll=0},{X=csx,Y=csx,Z=csz},0,true,0,true)end)
   if ok2 and valid(c2)then
    off(c2,M.CRACK_OTHERS);pcall(partsApply,c2,name,true)
    for k,v in pairs(colors)do local boost=d.boost or .14;local col={X=v[1]*boost,Y=v[2]*boost,Z=v[3]*boost}
     pcall(function()c2:SetVectorParameter(FName(k),col);c2:SetColorParameter(FName(k),{R=col.X,G=col.Y,B=col.Z,A=1})end)end
    d.components[#d.components+1]={object=c2,expires=now+2.6}
    if not crackLogged[name]and M.log then crackLogged[name]=true;M.log(string.format('AURA_SMALL_FIT2 %s flame tongues: own copy, pivot %.1f -> %.1f (start = shell bottom %.1f)',name,cz,czC,bottom*us))end
   end
  end
 end
end
-- CLAUDE 1673 AURA_SIZE_PARTS (user 19.11: 'her parlaklik satirinin yaninda o parcanin BOYUT satiri olsun, ust sinir yok'): one size multiplier
--  per aura element in Mods/GokuVisualPreview/aura_size_parts.txt (lines part=value, default 1, min 0.1, no maximum), read live (1 s).
--  Final scale = AURA BOYUTU x part x the fits of 1587 / 1642 / 1644 / 1647. The whole copy of a system takes the size of its own part:
--    layer 01 = ana, 03 = kucuk, 05 = ikinci, charge = sarj, 02 (arm / leg cores) = alev, 00 / 04 (start / end bursts) = patlama.
--  Anchor: everything grows from the MAIN SHELL BOTTOM (the 1644 / 1647 bottom, x AURA BOYUTU from the feet), so a bigger part still starts
--  where it starts now; only the bursts (patlama) are centred - they grow around their own centre.
--  ALEV VE AKIS / KIVILCIM live inside the layer 01 / 03 / 05 systems: with their size at 1 nothing changes; otherwise they are switched
--  off in the main copy and drawn by one extra copy of the same system with only those emitters (same idea as the 1647 crack copy) at
--  their own size - costs one more component per copy, only while that size is not 1. The 1647 crack copy takes the ALEV size too.
M.SIZE_PARTS_FILE='Mods/GokuVisualPreview/aura_size_parts.txt'
M.SIZE_PARTS={'ana','kucuk','ikinci','sarj','alev','kivilcim','patlama','vucut'} -- vucut: CLAUDE 1681
M.SIZE_ROLE={['1']='ana',['3']='kucuk',['5']='ikinci',c0='sarj',c1='sarj',['2']='alev',['0']='patlama',['4']='patlama'}
function M.parseSizeParts(text)
 local t={};for _,k in ipairs(M.SIZE_PARTS)do t[k]=1 end
 for k,v in tostring(text or''):gmatch('([%a_]+)%s*=%s*([^\r\n]+)')do
  local n=tonumber((v:gsub('^%s+',''):match('^[x%%]*([%d%.]+)')))if t[k]~=nil and n and n==n and n<math.huge then t[k]=math.max(.1,n)end end
 return t
end
local sizePV,sizePAt,sizePLogged
function M.sizeParts()
 local now=os.clock()
 if sizePV and sizePAt and now<sizePAt and now>=sizePAt-2 then return sizePV end
 sizePAt=now+1
 local text;local ok,f=pcall(io.open,M.SIZE_PARTS_FILE,'r');if ok and f then text=f:read('*a');f:close()end
 sizePV=M.parseSizeParts(text)
 local sig={};for _,k in ipairs(M.SIZE_PARTS)do sig[#sig+1]=k..'='..string.format('%.3g',sizePV[k])end;sig=table.concat(sig,' ')
 if sizePLogged~=sig and M.log then sizePLogged=sig;M.log('AURA_SIZE_PARTS '..sig)end
 return sizePV
end
function M.partScale(B,sx,sz,cz,f,centred)
 -- pure: grow a copy by f around the main shell bottom B (or around its own centre)
 if f==1 then return sx,sz,cz end
 if centred then return sx*f,sz*f,cz end
 return sx*f,sz*f,B+(cz-B)*f
end
M.emitterNames={} -- system -> {names} (read once from the template)
function M.namesOf(template,name)
 local t=M.emitterNames[name];if t then return t end
 t={};pcall(function()eachObj(template:GetPropertyValue('Emitters'),function(e)if valid(e)then pcall(function()t[#t+1]=e:GetPropertyValue('EmitterName'):ToString()end)end end)end)
 M.emitterNames[name]=t;return t
end
-- CLAUDE 1681 BODY_FIRE (user 19.11 'aura parlakligini duzeltelim alevle birlikte'): VUCUT ALEVI = the flames at the feet / body that no row
--  reached: (a) the Updraft emitters of the charge-start systems PS_EF_Cge*_00 (Updraft01 / -2 / 02 / -2, rising from the feet) - part
--  'vucut' of aura_bright_parts.txt / aura_size_parts.txt (0 = off, 0 - 1 = fewer, size = own copy from the shell bottom like 1673);
--  (b) GokuMod's borrowed native fire NS_Body_Fire (Niagara, component AuraBody of the walking character / PlayerReference, main.lua
--  legacySSJFire): VUCUT ALEVI 0 = hidden (also through M.nativeHidden, so main.lua does not show it again), BOYUT = its relative scale
--  x size (the original scale is remembered by component name, no handle is kept), RENGI FORM = the form's aura colour x brightness on
--  User.Color / User.ColorEnergy (the names main.lua already uses; if the asset has no such parameter its colour cannot change at runtime
--  - logged once). RENGI ORIJINAL (default) leaves its colour alone. Every 0.5 s, no scans: only the AuraBody property of the two actors.
M.BODYFIRE_KEYS={'AuraBody'}
M.BODYFIRE_COLOR_FILE='Mods/GokuVisualPreview/aura_bodyfire_color.txt'
local bfAt,bfScale,bfTouched,bfLogged=nil,{},false,{}
local bfColorV,bfColorAt
function M.bodyFireColor()
 local now=os.clock();if bfColorAt and now<bfColorAt and now>=bfColorAt-2 then return bfColorV end;bfColorAt=now+1
 local v='orig';local ok,f=pcall(io.open,M.BODYFIRE_COLOR_FILE,'r');if ok and f then local s=(f:read('*l')or''):lower();f:close();if s:match('^%s*form')then v='form'end end
 bfColorV=v;return v
end
function M.bodyFireHide()return((M.parts().vucut)or 1)<=0 end
function M.bodyFire(active)
 local now=os.clock();if bfAt and now<bfAt and now>=bfAt-2 then return end;bfAt=now+.5
 local pv=M.parts();local k=pv.vucut or 1;local sz=(M.sizeParts and M.sizeParts().vucut)or 1;local form=M.bodyFireColor()=='form'
 if k==1 and sz==1 and not form and not bfTouched then return end
 local a=active and active.actor;if not valid(a)then return end
 local actors={a};pcall(function()local r=a:GetPropertyValue('PlayerReference');if valid(r)then actors[2]=r end end)
 for _,ac in ipairs(actors)do for _,key in ipairs(M.BODYFIRE_KEYS)do
  local c;pcall(function()c=ac:GetPropertyValue(key)end)
  if valid(c)then bfTouched=true
   local name='?';pcall(function()name=c:GetFullName()end)
   if k<=0 then pcall(function()c:SetVisibility(false,true)end)end
   local o=bfScale[name];if not o then pcall(function()local s=c:GetPropertyValue('RelativeScale3D');if s then o={X=s.X,Y=s.Y,Z=s.Z}end end);bfScale[name]=o end
   if o then pcall(function()c:SetRelativeScale3D({X=o.X*sz,Y=o.Y*sz,Z=o.Z*sz})end)end
   if form and k>0 then local col=M.flyColor and M.flyColor(active,k);if col then pcall(function()c:SetVariableLinearColor(FName('User.Color'),col);c:SetVariableLinearColor(FName('User.ColorEnergy'),col)end)end end
   if M.log and not bfLogged[name..k..sz..tostring(form)]then bfLogged[name..k..sz..tostring(form)]=true
    local asset='?';pcall(function()local x=c:GetAsset();if valid(x)then asset=x:GetFName():ToString()end end)
    M.log(string.format('AURA_BODYFIRE %s asset=%s brightness x%.3g size x%.3g colour %s%s',key,asset,k,sz,form and'FORM (User.Color / User.ColorEnergy)'or'ORIJINAL',k<=0 and' -> hidden'or''))end
  end
 end end
end
-- CLAUDE 1750 CHARGE_SIGNAL (coordinator, session 19:08 log: phase=charge 19:11:05 -> 19:13:27 while KI_CHARGE_REGEN measured real charges of
--  4.0 s and 1.7 s): the walking character's PowerUp? (= PlayerReference of the flight pawn) stays TRUE during flight after a charge ends, and the
--  old rule took that flag alone when the pawn's flag was off -> charge aura + ki charge audio stuck for minutes. Rule now (the GokuMod
--  KI_CHARGE_REGEN / job 1760 face signal): with a PlayerReference (flight pawn) the pawn's PowerUp? AND the reference's PowerUp? must both be
--  true (pawn only = boost, reference only = the stuck flag); without one (walking) the character's own PowerUp?. ki_charge_audio uses the same rule.
function M.chargeSignal(pawnOn,refOn,hasRef)if hasRef then return pawnOn==true and refOn==true end;return pawnOn==true end -- pure
-- 1750 old rule | local function charging(active) ... if ok and v==true then (flyCharge) return true end; if ref then return ref PowerUp? end
local function charging(active)
 local owner=active.actor
 local ok,v=pcall(function()return owner:GetPropertyValue('PowerUp?')end)
 local good,ref=pcall(function()return owner:GetPropertyValue('PlayerReference')end)
 local hasRef=good and valid(ref)and true or false;local refOn=false
 if hasRef then local f,on=pcall(function()return ref:GetPropertyValue('PowerUp?')end);refOn=f and on==true end
 local pawnOn=ok and v==true
 if hasRef and(pawnOn or refOn)then pcall(M.flyCharge,active,pawnOn,refOn)end -- CLAUDE 1649 AURA_FLY_STATE line only (the decision is chargeSignal)
 return M.chargeSignal(pawnOn,refOn,hasRef)
end
-- SZ_LAYERS (user 31.10 19:42 'elinden geldigince iyilestir'): every Sparking Zero aura part is used for the role read from the
-- source Cascade graphs (transformations/aura-source/PS_EF_Aur04_00_0x.json):
--   00 start burst (IN AuraEffect / BoostPiro, 0.5 s)   01 body aura (AuraCore / Cover / Inner x4 / Spheres / light)
--   02 arm + leg cores                                  03 strong level (PulseWave / cracks / inner)
--   04 end burst (AuraEnd / OutUpdraft)                 05 max level (core / cracks / spheres / light)
-- idle = 01+02, charge = 01+02+03 (+05 after MAX_AFTER s), transform = 01+03+05; 00 when an aura starts, 04 when it ends.
M.LAYERS={idle={'1','2'},charge={'1','2','3'},transform={'1','3','5'}}
M.MAX_AFTER=2.5
M.LIMIT=108 -- SZ_VISIBLE4 (user 01.11 09:59) was 54
M.CHARGE_COPIES=12 -- SZ_VISIBLE4 was 6; -- SZ_CHARGE_DENSITY (user 01.11 00:33): charge aura twice as dense as the other phases
M.CHARGE_LIMIT=216 -- SZ_VISIBLE4 was 108
M.COPIES=6 -- SZ_VISIBLE4 was 3; -- SZ_DENSITY2 (user 01.11 00:31 'hala biraz saydam') was 2; SZ_DENSITY (user 31.10 19:54 'auralar asiri saydam'): every loop layer twice
local function burst(active,cfg,name,scale,now)
 if not name then return end
 local tmp={components={},form=active.transition and active.transition.form or active.form};spawn(active,tmp,name,cfg.colors,scale,now) -- self-expiring source burst, not renewed
end
local function layersFor(d,cfg,phase,now,form)
 local layers={}
 for _,k in ipairs(M.LAYERS[phase])do layers[#layers+1]=cfg.particles[k]end
 if phase=='charge'then
  if cfg.charge['1']then layers[#layers+1]=cfg.charge['1']end
  if now-d.since>=M.MAX_AFTER then layers[#layers+1]=cfg.particles['5']end
 end
 local scale=phase=='idle' and 1.5 or 1.15
 -- Source Appetite geometry is smaller: normalize Blue-family dimensions.
 if M.forms[form]=='Appetite' then scale=scale*1.4 end
 return layers,scale
end
function M.sync(active,enabled,log)
 if log then M.log=log end -- CLAUDE 1280
 readFile() -- CLAUDE 1527
-- CLAUDE 1750 COMPANION_AURA: active.companion = a Numpad 3 hero (goku_companion_aura): the player-only parts (native flight boost aura,
--  probe, the borrowed native body fire on the player actors) are skipped; everything else - systems, rolling copies, AURA tab brightness /
--  size / density, AURA BOYUTU, aura_flow.txt - is this same code. Its ki charge comes from the companion AI (active.charging).
 if not active.companion then
 pcall(M.flyFx,active) -- CLAUDE 1649 FLY_FX
 pcall(M.probe,active) -- CLAUDE 1672 AURA_PROBE (read-only)
 pcall(M.bodyFire,active) -- CLAUDE 1681 BODY_FIRE
 end
 if not M.forms[active.form]then M.stop(active,true);return false end
 local prev=active.dbszAura
 local function ending()
  if prev and prev.phase~='idle' and prev.cfg then pcall(burst,active,prev.cfg,prev.cfg.particles['4'],1.15,clock(active))end
 end
 if not enabled or not M.ready then ending();M.stop(active,true);return true end
 local transition=active.transition;local form=transition and transition.form or active.form
 local fam=transition and transition.auraFamily or M.forms[form] or M.forms[active.form] -- CLAUDE 2922 SSB_CINE: the scene's colour family (fallback aura)
 local cfg=data.profiles[fam]
 local now=clock(active)
 local rawCharging;if active.companion then rawCharging=active.charging==true else rawCharging=charging(active)end;local isCharging=rawCharging -- CLAUDE 1750
 -- CLAUDE 1527 AURA_FLOW: charge grace (a single-tick PowerUp? drop keeps the running charge aura)
 if M.FLOW and not active.companion and not transition and not isCharging and prev and prev.phase=='charge' and prev.form==form and now-(prev.lastCharge or now)<M.CHARGE_GRACE then isCharging=true end -- 1750: companions (AI flag, no flicker) end at once
 if transition and transition.auraOff then M.stop(active,true);return true end -- CLAUDE 2750 SSJ4_CINE: no aura in the scene's Base part
 local phase=transition and(transition.auraPhase or'transform')or isCharging and 'charge' or 'idle' -- CLAUDE 2922 SSB_CINE: calm (idle) layers in the scene, no transform streaks
 if phase=='idle'and(form=='Base'or form=='BlackBase'or shared.donors[form]=='Base')then ending();M.stop(active,true);return true end
 local d=active.dbszAura
 if d and (d.form~=form or d.phase~=phase or d.component~=active.component or d.fam~=fam)then -- CLAUDE 2922: + family
  if d.phase~='idle' and phase=='idle' then ending() end
  M.stop(active,true);d=nil
 end
 if not d then
  d={form=form,fam=fam,phase=phase,cfg=cfg,component=active.component,components={},renew=0,samples=0,sampleAt=now+1,since=now,boost=phase=='charge'and .56 or .28,nextCopy=now,copy=0};active.dbszAura=d -- SZ_VISIBLE4 colour boost x4 charge / x2 other
  if phase~='idle' then
   spawn(active,d,cfg.particles['0'],cfg.colors,1.15,now)
   if phase=='charge' and cfg.charge['0'] then spawn(active,d,cfg.charge['0'],cfg.colors,.9,now)end
  end
  if log then log('SOURCE_AURA '..form..' phase='..phase..' family='..tostring(M.forms[form])..(M.FLOW and ' flow=rolling' or ''))end
  if phase=='charge' and not active.companion and (M.dumps or 0)<6 then M.dumps=(M.dumps or 0)+1;pcall(M.dump,active)end -- CLAUDE 1528 AURA_DUMP (1750: player only)
 end
 if phase=='charge' then d.lastCharge=rawCharging and now or (d.lastCharge or now) end
 for i=#d.components,1,-1 do
  local item=d.components[i]
  if now>=item.expires or not valid(item.object)then
   if valid(item.object)then kill(item.object)end
   table.remove(d.components,i)
  end
 end
 local copies=phase=='charge'and M.CHARGE_COPIES or M.COPIES
 local limit=phase=='charge'and M.CHARGE_LIMIT or M.LIMIT
 if M.FLOW then
  -- CLAUDE 1527 AURA_FLOW: rolling copies, one every RENEW/copies seconds, shell on SHELL_COPIES of them per window.
  local step=M.RENEW/copies
  local shellEvery=math.max(1,math.ceil(copies/math.max(1,M.SHELL_COPIES)))
  if now-d.nextCopy>M.RENEW then d.nextCopy=now end -- after a long hitch: resume, do not catch up
  local made=0
  while now>=d.nextCopy and made<M.MAX_PER_TICK do
   d.nextCopy=d.nextCopy+step;made=made+1
   local noShell=(d.copy%shellEvery)~=0;d.copy=d.copy+1
   local layers,scale=layersFor(d,cfg,phase,now,form)
   for _,name in ipairs(layers)do if name then spawn(active,d,name,cfg.colors,scale,now,noShell)end end
  end
 elseif now>=d.renew then
  d.renew=now+M.RENEW
  local layers,scale=layersFor(d,cfg,phase,now,form)
  for copy=1,copies do for _,name in ipairs(layers)do if name then spawn(active,d,name,cfg.colors,scale,now)end end end
 end
 -- This is an absolute upper bound even if the game delays auto-destruction.
 while #d.components>limit do kill(table.remove(d.components,1).object)end
 if log and d.samples<3 and now>=d.sampleAt then
  d.samples=d.samples+1;d.sampleAt=now+2
  local particles=0;local running=0
  for _,entry in ipairs(d.components)do
   if valid(entry.object)then
    pcall(function()particles=particles+entry.object:GetNumActiveParticles();if entry.object:IsActive()then running=running+1 end end)
   end
  end
  log(string.format('SOURCE_AURA_CHECK %s %s t=%.2f owned=%d running=%d particles=%d copies=%d shell=%s',form,phase,now,#d.components,running,particles,d.copy or 0,M.FLOW and(shellOk==false and 'all' or tostring(M.SHELL_COPIES))or'all'))
 end
 return true
end
return M
