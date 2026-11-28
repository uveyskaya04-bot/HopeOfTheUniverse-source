-- Claude 2026-10-30 (user 19:44 / 20:51-20:53): native blast effects for every skill detonation. Ki menu PATLAMA opens a tick list
-- (blast_fx_picker.lua); every ticked effect plays together. Ticks kept in blast_fx_set.txt (default = the user's 20:51 picks).
-- kind: size = User.EffectSize, scale = User.Scale / User.scale, actor = component scale.
-- Every effect plays ONCE (user 20:53 'kendini tekrar etmeyecek'): spawning stops after `once` s, the component is removed after `life` s.
local M={FILE='Mods/GokuKameMenu/blast_fx_set.txt',LIST={
 {'/Game/ExplosionEffect/Niagara/NS_sUN_Explosion05','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion02','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion04','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion06','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion07','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion08','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion10','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion11','size'},
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion14','size'},
 {'/Game/SpatialCracks/Niagara/Transition/NS_Fx_Transition04','size'},
 {'/Game/SpatialCracks/Niagara/Transition/NS_Fx_Transition05','size'},
 {'/Game/SpatialCracks/Niagara/Transition/NS_Fx_Transition06','size'},
 {'/Game/SpatialCracks/Niagara/Transition/NS_Fx_Transition07','size'},
 {'/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04','size'},
 {'/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy05','size'},
 {'/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy07','size'},
 {'/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy08','size'},
 {'/Game/SpatialCracks/Niagara/Cracks/NS_SpatialCracks01','size'},
 {'/Game/SpatialCracks/Niagara/Cracks/NS_SpatialCracks02','size'},
 {'/Game/SpatialCracks/Niagara/Cracks/NS_SpatialCracks04','size'},
 {'/Game/SpatialCracks/Niagara/Cracks/NS_SpatialCracks_Merge01','size'},
 {'/Game/Shockwaves/FX/NS_ShockWave_01','actor'},
 {'/Game/wingchun_Animset/Demo/FX/NS_ShockWave02','scale'},
 {'/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Ground_ShockWave','actor'},
 {'/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Hit','actor'},
 {'/Game/NuclearExplosion/Effects/NS_NuclearExplosionBlue','scale'},
 {'/Game/NuclearExplosion/Effects/NS_NuclearExplosionPurple','scale'},
 {'/Game/BigExplosions/Niagara/NS_Air_1','actor'},
 {'/Game/BigExplosions/Niagara/NS_Air_2','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_Explosion3','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_Explosion4','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_Explosion5','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_Explosion6','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_Explosion8','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_Explosion11','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_ExplosionRazul','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_ExplosionAura','actor'},
 {'/Game/ExplosionVFX/Niagara/NS_ExplosionTransform','actor'},
 {'/Game/ImpactParticlesVol1/VFX/NS_BlueExplode','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_BlueBurst','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_DarkBurst','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_DarkBurst2','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_BoomImpact','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_BubbleExplosion','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_FireExplosion2','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_SparklesBurst','scale'},
 {'/Game/ImpactParticlesVol1/VFX/NS_MagicAttack','scale'},
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Atomic_Explosion/NS_Atomic_Bomb_Emitter_System','scale'},
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Atomic_Explosion/NS_BombwIND_Emitter_System1','scale'},
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Explosions/NS_General_L_Ex_01','scale'},
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Explosions/NS_General_L_Ex_02','scale'},
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Explosions/NS_General_M_Ex_03','scale'},
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Explosions/NS_General_Mas_Ex_01','scale'},
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Explosions/NS_General_Mas_Ex_03','scale'},
 {'/Game/Ultimate_VFX/AOE_Abilities/MagicAEO/Niagara/Holy/NS_HolyAEO','actor'},
 {'/Game/Ultimate_VFX/AOE_Abilities/MagicAEO/Niagara/ShadowIsle/NS_ShadowIsle_Purple','actor'},
 {'/Game/Ultimate_VFX/AOE_Abilities/MagicAEO_Optimal/Niagara/Lightning/NS_LightningAEO','actor'},
 {'/Game/Ultimate_VFX/AOE_Abilities/MagicAEO_Optimal/Niagara/Nature/NS_NatureAEO','actor'},
 {'/Game/BlinkAndDashVFX/VFX_Niagara/NS_Blink_DarkMagic','actor'},
 {'/Game/BlinkAndDashVFX/VFX_Niagara/NS_Blink_Psionic','actor'},
 {'/Game/Fantasy_Smoke_VFX/Effects/NS_Smoke_Sphere','actor'}},
 -- per-effect overrides (user 20:51)
 OPT={
  ['/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04']={blast=true,once=1.0,life=1.5}, -- as big as the blast, 1.5 s
  ['/Game/ExplosionVFX/Niagara/NS_ExplosionAura']={disable={'AbsorbWind','AbsorptionParticle','AroundEffect'}}, -- only the 2nd (sphere) stage
 },
 DEFAULT={'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion02','/Game/ExplosionEffect/Niagara/NS_Fx_Explosion06','/Game/ExplosionEffect/Niagara/NS_Fx_Explosion07',
  '/Game/ExplosionEffect/Niagara/NS_Fx_Explosion08','/Game/ExplosionEffect/Niagara/NS_Fx_Explosion10','/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04',
  '/Game/Shockwaves/FX/NS_ShockWave_01','/Game/ExplosionVFX/Niagara/NS_ExplosionAura','/Game/ExplosionVFX/Niagara/NS_Explosion6','/Game/ExplosionVFX/Niagara/NS_Explosion8'},
 -- Claude 2026-10-30 (user 19:47): CLEAN=true sets the white sphere, atomic cloud and Colossal explosion aside (damage, crater, push, sounds stay).
 CLEAN=true,
 SIZE_PER=1000,SIZE_MIN=3,SIZE_MAX=250,SCALE_PER=4500,SCALE_MIN=1,SCALE_MAX=200,ACTOR_PER=2000,ACTOR_MIN=1,ACTOR_MAX=100,
 -- user 21:13 'animasyon patlama bittikten sonra bile devam ediyordu': spawning stops at ONCE s, everything is removed at LIFE s.
 BLAST_PER=500,ONCE=1.5,LIFE=5,
 SEQ_FILE='Mods/GokuKameMenu/blast_fx_seq.txt'}
local on={}
local function save()local ok,f=pcall(io.open,M.FILE,'w');if ok and f then for _,r in ipairs(M.LIST)do if on[r[1]]then f:write(r[1]..'\n')end end;f:close()end end
do
 local ok,f=pcall(io.open,M.FILE,'r')
 if ok and f then for line in f:lines()do if line:find('^/Game/')then on[line]=true end end;f:close()
 else for _,p in ipairs(M.DEFAULT)do on[p]=true end end
end
-- SIRAYLA TEST (user 21:13 'hangisi oldugunu unuttum'): when on, each detonation plays ONE effect (next in the list) and its
-- number + name are shown on screen for a few seconds.
local seq={on=false,i=1}
do local ok,f=pcall(io.open,M.SEQ_FILE,'r');if ok and f then local a=f:read('*l');local b=tonumber(f:read('*l')or'');f:close();seq.on=a=='on';seq.i=(b and M.LIST[b])and b or 1 end end
local function saveSeq()local ok,f=pcall(io.open,M.SEQ_FILE,'w');if ok and f then f:write((seq.on and'on'or'off')..'\n'..seq.i..'\n');f:close()end end
function M.seqOn()return seq.on end
function M.seqToggle()seq.on=not seq.on;saveSeq()end
function M.seqNext()local i=seq.i;seq.i=seq.i%#M.LIST+1;saveSeq();return i end
function M.seqPeek()return seq.i end
-- BLAST_MODE (user 31.10 19:22 'eski patlamamiz ve temiz, ikisine de ek efektler'): TEMIZ = white sphere / atomic / Colossal aside,
-- ESKI = the old full blast; the ticked extra effects play in both.
M.MODE_FILE='Mods/GokuKameMenu/blast_fx_mode.txt'
do local ok,fh=pcall(io.open,M.MODE_FILE,'r');if ok and fh then local m=fh:read('*l');fh:close();if m=='eski'then M.CLEAN=false elseif m=='temiz'then M.CLEAN=true end end end
-- BLAST_MODE_SETS (user 31.10 20:10): each mode has its own tick list; ESKI starts empty = the original blast only.
M.FILE_TEMIZ=M.FILE;M.FILE_ESKI='Mods/GokuKameMenu/blast_fx_set_eski.txt'
local function reloadSet()
 M.FILE=M.CLEAN and M.FILE_TEMIZ or M.FILE_ESKI;for k in pairs(on)do on[k]=nil end
 local ok,fh=pcall(io.open,M.FILE,'r')
 if ok and fh then for line in fh:lines()do if line:find('^/Game/')then on[line]=true end end;fh:close()
 elseif M.CLEAN then for _,p in ipairs(M.DEFAULT)do on[p]=true end end
end
reloadSet()
function M.reloadMode()M.CLEAN=true;local ok,fh=pcall(io.open,M.MODE_FILE,'r');if ok and fh then local m=fh:read('*l');fh:close();if m=='eski'then M.CLEAN=false end end;reloadSet()end -- job 1434b SETTINGS_AUDIT: MODU SIFIRLA
function M.clean()return M.CLEAN==true end
function M.modeName()return M.CLEAN and'TEMIZ'or'ESKI'end
function M.modeToggle()M.CLEAN=not M.CLEAN;reloadSet();local ok,fh=pcall(io.open,M.MODE_FILE,'w');if ok and fh then fh:write(M.CLEAN and'temiz'or'eski');fh:close()end;return M.CLEAN end
function M.short(r)return r[1]:match('NS_(.+)$')end
function M.isOn(i)local r=M.LIST[i];return r and on[r[1]]==true end
function M.toggle(i)local r=M.LIST[i];if r then on[r[1]]=not on[r[1]]or nil;save()end end
function M.clear()on={};save()end
function M.count()local n=0;for _,r in ipairs(M.LIST)do if on[r[1]]then n=n+1 end end;return n end
function M.selected()local t={};for _,r in ipairs(M.LIST)do if on[r[1]]then t[#t+1]=r end end;return t end
function M.opt(r)return M.OPT[r[1]]or{}end
function M.label()return string.format('PATLAMA: %s + %d EFEKT',M.modeName(),M.count())end
function M.amount(kind,maxRadius,r,blast)
 local o=r and M.opt(r)or{}
 if o.blast and blast and blast>0 then return math.max(.1,blast/M.BLAST_PER)end
 if kind=='size'then return math.max(M.SIZE_MIN,math.min(M.SIZE_MAX,maxRadius/M.SIZE_PER))end
 if kind=='scale'then return math.max(M.SCALE_MIN,math.min(M.SCALE_MAX,maxRadius/M.SCALE_PER))end
 return math.max(M.ACTOR_MIN,math.min(M.ACTOR_MAX,maxRadius/M.ACTOR_PER))
end
return M
