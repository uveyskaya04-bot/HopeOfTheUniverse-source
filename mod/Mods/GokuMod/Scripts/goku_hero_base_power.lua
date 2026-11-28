-- Claude 2026-11-07 job 1395 HERO_BASE_POWER (user 21:31 / 21:49): Vegeta and Gohan work like a fusion (Broly Ikari = base).
-- Every form row in goku_vegeta_data.lua carries its OWN (Goku-equivalent) multiplier; at game start goku_vegeta_assets.lua makes the
-- effective multiplier = base[hero] x form multiplier (companions, unlock checks, passive order and the form menus all read that value).
-- Change ONE number in `base` to rescale every form of that hero. Rows in `exempt` keep their own value (Omni God = 1.92e32, no base).
-- `tier` = the unlock power of rows whose own multiplier changed in job 1395 (Ultra Ego 50e9/3, Mastered UE 500e9/3, Ultimate 10000),
-- so the unlock levels stay exactly as before; every other row uses its own multiplier for the tier (= its pre-1395 power).
-- Scope: Vegeta = VegetaBase / SSJ.. / Blue.. / Ultra Ego / Beast / AF / Ultra Divine (+ the removed Super / Majin / Scouter / Z End /
-- GT rows); Gohan = VegetaGohan*. Not touched: Trunks, Gogeta, Vegito, Kale, Caulifla, Kefla (goku_kkk_power.lua), Mini Vegeta.
return {
 base={Vegeta=1.5,Gohan=5000},
 exempt={VegetaOmniGod=true},
 tier={VegetaUltraEgo2=2.5e11,VegetaMasteredUltraEgo=2e12,VegetaGohanUltimate=5e7,VegetaOmniGod=1.92e32}, -- Claude 2026-11-12 job 1443 POWER_RESCALE: Omni God power 3e38, unlock tier = its old 1.92e32
}
