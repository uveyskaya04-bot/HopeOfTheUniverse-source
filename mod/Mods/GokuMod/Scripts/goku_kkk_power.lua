-- Claude 2026-11-06 job 1332: Kale / Caulifla / Kefla power multipliers - PROVISIONAL (user table, handoff 13:05). Edit the numbers
-- in `tiers` (or move a form to another tier in `forms`); the game reads this file at start. MUI = UI x50 (same ratio as Goku MUI / UI).
-- Passives and form ranks follow these multipliers (equal values keep the data order).
-- user 17:54: Kefla is a fusion like Gogeta / Vegito (their data rows carry the x5e7 directly, Gogeta Base = 5e7): every Kefla form =
-- fusion.Kefla x its tier. Change that one number to rescale all Kefla forms.
return {
 fusion={Kefla=4e7}, -- Claude 2026-11-18 job 1538 FUSION_BASE (user 21:24): 5e7 -> 4e7 = base after SSJ God; before SSJ God the base is x200 (goku_vegeta_assets FUSION_PRE)
 tiers={Base=1,SSJ=50,SSJ2=100,Berserk=200,LSSJ3=200,SSJ3=400,BerserkSSJ3=1600,SSJ4=12000,God=1e+06,Blue=5e+07,Rose=5e+07,Blue2=1e+08,Rose2=1e+08,Blue3=4e+08,Rose3=4e+08,UI=2.5e+11,MUI=1.25e+13,KeflaMUI=2.5e+11,KeflaMUI2=5e+11,KeflaMUI3=2e+12,KaleUI=5e+09,KaleMUI=2.5e+11,KaleMUI2=5e+11,KaleMUI3=2e+12,CauliflaUI=5e+09,CauliflaMUI=2.5e+11,CauliflaMUI2=5e+11,CauliflaMUI3=2e+12},
 forms={
  VegetaKaleBase='Base',
  VegetaKaleSSJ='SSJ',
  VegetaKaleBerserk='Berserk',
  VegetaKaleBerserkSSJ3='BerserkSSJ3',
  VegetaKaleSSJ3='SSJ3',
  VegetaKaleGod='God',
  VegetaKaleBlue='Blue',
  VegetaKaleSSJBlue2='Blue2',
  VegetaKaleSSJBlue3='Blue3',
  VegetaKaleUI='KaleUI',
  VegetaKaleMUI='KaleMUI',
  VegetaKaleMUI2='KaleMUI2',
  VegetaKaleMUI3='KaleMUI3',
  VegetaCauliflaBase='Base',
  VegetaCauliflaSSJ='SSJ',
  VegetaCauliflaSSJ2='SSJ2',
  VegetaCauliflaSSJ3='SSJ3',
  VegetaCauliflaGod='God',
  VegetaCauliflaBlue='Blue',
  VegetaCauliflaSSJBlue2='Blue2',
  VegetaCauliflaSSJBlue3='Blue3',
  VegetaCauliflaUI='CauliflaUI',
  VegetaCauliflaMUI='CauliflaMUI',
  VegetaCauliflaMUI2='CauliflaMUI2',
  VegetaCauliflaMUI3='CauliflaMUI3',
  VegetaKeflaBase='Base',
  VegetaKeflaSSJ='SSJ',
  VegetaKeflaSSJ2='SSJ2',
  VegetaKeflaSSJ3='SSJ3',
  VegetaKeflaLSSJ3='SSJ3',
  VegetaKeflaSSJ4='SSJ4',
  VegetaKeflaGod='God',
  VegetaKeflaBlue='Blue',
  VegetaKeflaSSJBlue2='Blue2',
  VegetaKeflaSSJBlue3='Blue3',
  VegetaKeflaRose='Rose',
  VegetaKeflaRose2='Rose2',
  VegetaKeflaRose3='Rose3',
  VegetaKeflaMUI='KeflaMUI',
  VegetaKeflaMUI2='KeflaMUI2',
  VegetaKeflaMUI3='KeflaMUI3',
 }
}
