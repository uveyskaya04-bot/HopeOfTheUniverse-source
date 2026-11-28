-- Claude 2026-11-14 job 1490 KAME_PRELOAD (user video: a short freeze when the Kamehameha starts; UE4SS.log 15:51:53: the charge start
--  loaded the colossal explosion + the atomic cloud FX synchronously - 'Asset loaded' ~360 ms inside the charge).
-- job 1492 SKILL_PRELOAD (user: the same freeze with the other skills): the queue / idle loader / keeper moved to goku_skill_preload (one
--  for every skill module of this Lua state); this file keeps its API (want / ready / start) for kamehameha_detonation / razul / manawave
--  and adds the GokuKameMenu startup list: Kamehameha / detonation / RAZUL / Mana Wave FX (job 1490), the charge spark, the detonation /
--  nuclear audio libraries, the shock sphere, the clean beam, the planet explosion class, the punch tier / Genkidama / finisher FX, the
--  colossal ki pose, the selected PATLAMA (blast) effects and the picked RUSH ATTACK of every hero (clips + SE + voice).
local P=require('goku_skill_preload')
local M={LIST={
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Atomic_Explosion/NS_Atomic_Bomb_Emitter_System.NS_Atomic_Bomb_Emitter_System','NiagaraSystem'},
 {'/Game/NuclearExplosion/Effects/NS_NuclearExplosion.NS_NuclearExplosion','NiagaraSystem'},
 {'/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Energy.NS_Energy','NiagaraSystem'},
 {'/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Beam.NS_Beam','NiagaraSystem'},
 {'/Game/Beam_VFX_Pack/VFX/Infinite_Beam_Group/Infinite_Beam_1/NS_Infinite_Impact_1.NS_Infinite_Impact_1','NiagaraSystem'},
 {'/Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Energy_1.NS_Energy_1','NiagaraSystem'},
 {'/Game/sA_Rayvfx/Fx/NiagaraSystems/NS_Ray_5.NS_Ray_5','NiagaraSystem'},
 {'/Game/ExplosionEffect/Niagara/NS_sUN_Explosion05.NS_sUN_Explosion05','NiagaraSystem'},
 -- job 1492
 {'/Game/ImpactParticlesVol1/VFX/NS_ElectricitySpark.NS_ElectricitySpark','NiagaraSystem'},           -- kamehameha_charge_fx (charge sparks)
 -- job 1501 PRELOAD_SPLIT: the detonation / nuclear sounds one by one (the whole GokuDetonationAudioLibrary was ONE 4278 ms step)
 {'/Game/GokuDetonationAudio/Explosion_Space.Explosion_Space','SoundWave'},{'/Game/GokuDetonationAudio/Explosion_Planet.Explosion_Planet','SoundWave'},
 {'/Game/GokuDetonationAudio/Explosion_Shockwave.Explosion_Shockwave','SoundWave'},
 {'/Game/AdvancedLocomotionV3/Blueprints/Misc/CameraShakeExplosion.CameraShakeExplosion_C','BlueprintGeneratedClass'},
 {'/Game/GokuShockSphere/SM_ShockSphere.SM_ShockSphere','StaticMesh'},{'/Game/GokuShockSphere/M_ShockSphere.M_ShockSphere','Material'}, -- kamehameha_shock_sphere (job 1501: no library)
 {'/Game/GokuShockAudio/ShockImpact.ShockImpact','SoundWave'},{'/Game/GokuShockAudio/ShockApproach.ShockApproach','SoundWave'},
 {'/Game/GokuCleanBeam/M_CleanCore.M_CleanCore','Material'},{'/Game/GokuCleanBeam/M_CleanShell.M_CleanShell','Material'}, -- kamehameha_clean_beam (job 1501: no library)
 {'/Game/Star_Creator/Star_Creator/StarCreator_Update_1/Blueprints/BP_PLANETEXPLOSION.BP_PLANETEXPLOSION_C','BlueprintGeneratedClass'}, -- kamehameha_terrain
 {'/Game/ExplosionEffect/Niagara/NS_Fx_Explosion08.NS_Fx_Explosion08','NiagaraSystem'},               -- punch tiers / Genkidama
 {'/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04.NS_Fx_Galaxy04','NiagaraSystem'},             -- punch tiers
 {'/Game/Fantasy_Smoke_VFX/Effects/NS_Smoke_Sphere.NS_Smoke_Sphere','NiagaraSystem'},                 -- punch ground dust
 {'/Game/AdvancedLocomotionV3/Characters/Mannequin/kiChargeOneHandTest_Montage.kiChargeOneHandTest_Montage','AnimMontage'}}} -- colossal / Genkidama pose
-- Claude 2026-11-20 job 1810 PRELOAD_PIN (UE4SS.log 20.11 21:05:06: first detonation without atomic cloud / shock sphere, see
--  goku_skill_preload): what the >=75 % detonation shows / plays in its first second is pinned - never deferred, loaded first at the
--  session start, and loaded at once (urgent) when the charge asks for it and it is still missing.
M.PIN={
 {'/Game/Ultimate_VFX/PyroVFX/Niagara_FX/Atomic_Explosion/NS_Atomic_Bomb_Emitter_System.NS_Atomic_Bomb_Emitter_System','NiagaraSystem'},
 {'/Game/NuclearExplosion/Effects/NS_NuclearExplosion.NS_NuclearExplosion','NiagaraSystem'},
 {'/Game/GokuShockSphere/SM_ShockSphere.SM_ShockSphere','StaticMesh'},{'/Game/GokuShockSphere/M_ShockSphere.M_ShockSphere','Material'},
 {'/Game/GokuDetonationAudio/Explosion_Space.Explosion_Space','SoundWave'},{'/Game/GokuDetonationAudio/Explosion_Planet.Explosion_Planet','SoundWave'},
 {'/Game/GokuDetonationAudio/Explosion_Shockwave.Explosion_Shockwave','SoundWave'},
 {'/Game/GokuShockAudio/ShockImpact.ShockImpact','SoundWave'},{'/Game/GokuShockAudio/ShockApproach.ShockApproach','SoundWave'},
 {'/Game/AdvancedLocomotionV3/Blueprints/Misc/CameraShakeExplosion.CameraShakeExplosion_C','BlueprintGeneratedClass'}}
function M.want(path)P.want(path,nil,true)end
function M.ready(path)return P.get(path)end
function M.start(helpers,logger)
 pcall(P.pin,M.PIN) -- job 1810: first in the queue, never deferred
 P.add(M.LIST)
 for _,n in ipairs({'Explosion_Variant_01','Explosion_Variant_02','Explosion_Variant_03','Explosion_Variant_04','Explosion_Variant_05','Explosion_Variant_06','Explosion_Variant_07','Explosion_Variant_08','Explosion_Variant_09','Explosion_NukeLayer'})do P.want('/Game/GokuNuclearVariants/'..n..'.'..n,'SoundWave')end -- job 1501: nuclear variants one by one
 pcall(function()for _,r in ipairs(require('blast_fx_choice').selected())do P.want(r[1],'NiagaraSystem')end end) -- the PATLAMA effects that are on
 -- CLAUDE 2440 SHELF_CLEAN: RUSH ATTACK is shelved - no more 'picked rush of every hero' (clips + SE + voice, ~140 assets, 7 of them
 --  in skill_preload_defer.txt for > 300 ms loads). Only what a live feature plays is queued: the HT strike clip of Gogeta's rush, used by
 --  the Gogeta passive KUSURSUZ FUZYON (goku_cs_counter.instant -> strikeClip), for both bodies.
 pcall(function()local R=require('goku_rush');local id=R.selected('Gogeta');local d=id and R.data.skills[id];if d and d.HT and d.HT.a then for _,k in ipairs({'ALS','Flight'})do P.want(R.ROOT..'/Animations/'..k..'/'..d.HT.a..'.'..d.HT.a,'AnimSequence')end end end)
 pcall(function()require('goku_db_sfx').start(logger)end) -- Claude 2026-11-21 job 2130 DB_SFX: DB explosion / jump clips pinned before the queue starts (SESLER DRAGON BALL), player jump watch
 P.start(helpers,logger,'GokuKameMenu')
end
return M
