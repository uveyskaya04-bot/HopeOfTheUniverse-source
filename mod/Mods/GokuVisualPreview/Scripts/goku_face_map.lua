-- Claude 2026-10-23 v2: entry = copy path, or {copy path, {original material index for each copy slot}}. Original mesh -> copy with the DBSZ face morphs (GokuFace_P). face = face only, faceMuscle = muscular + face. Generated, do not edit.
local M={
 face={
  ["/Game/GokuForms/Base_Damaged/Mesh/Goku_Base_Damaged_ALS.Goku_Base_Damaged_ALS"]="/Game/GokuFace/GokuForms/Base_Damaged/Mesh/Goku_Base_Damaged_ALS.Goku_Base_Damaged_ALS",
  ["/Game/GokuForms/Base_Damaged/Mesh/Goku_Base_Damaged_Flight.Goku_Base_Damaged_Flight"]="/Game/GokuFace/GokuForms/Base_Damaged/Mesh/Goku_Base_Damaged_Flight.Goku_Base_Damaged_Flight",
  ["/Game/GokuForms/SSG_Damaged/Mesh/Goku_SSG_Damaged_ALS.Goku_SSG_Damaged_ALS"]="/Game/GokuFace/GokuForms/SSG_Damaged/Mesh/Goku_SSG_Damaged_ALS.Goku_SSG_Damaged_ALS",
  ["/Game/GokuForms/SSG_Damaged/Mesh/Goku_SSG_Damaged_Flight.Goku_SSG_Damaged_Flight"]="/Game/GokuFace/GokuForms/SSG_Damaged/Mesh/Goku_SSG_Damaged_Flight.Goku_SSG_Damaged_Flight",
  ["/Game/GokuBlack/BlackBase/Mesh/BlackBase_ALS.BlackBase_ALS"]="/Game/GokuFace/GokuBlack/BlackBase/Mesh/BlackBase_ALS.BlackBase_ALS",
  ["/Game/GokuBlack/BlackBase/Mesh/BlackBase_Flight.BlackBase_Flight"]="/Game/GokuFace/GokuBlack/BlackBase/Mesh/BlackBase_Flight.BlackBase_Flight",
  ["/Game/GokuBlack/BlackSSJ4/Mesh/BlackSSJ4_ALS.BlackSSJ4_ALS"]="/Game/GokuFace/GokuBlack/BlackSSJ4/Mesh/BlackSSJ4_ALS.BlackSSJ4_ALS",
  ["/Game/GokuBlack/BlackSSJ4/Mesh/BlackSSJ4_Flight.BlackSSJ4_Flight"]="/Game/GokuFace/GokuBlack/BlackSSJ4/Mesh/BlackSSJ4_Flight.BlackSSJ4_Flight",
  ["/Game/GokuBlack/BlackSSJ4LB/Mesh/BlackSSJ4LB_ALS.BlackSSJ4LB_ALS"]="/Game/GokuFace/GokuBlack/BlackSSJ4LB/Mesh/BlackSSJ4LB_ALS.BlackSSJ4LB_ALS",
  ["/Game/GokuBlack/BlackSSJ4LB/Mesh/BlackSSJ4LB_Flight.BlackSSJ4LB_Flight"]="/Game/GokuFace/GokuBlack/BlackSSJ4LB/Mesh/BlackSSJ4LB_Flight.BlackSSJ4LB_Flight",
  ["/Game/GokuBlack/Head_BlackBase/Mesh/Head_BlackBase_ALS.Head_BlackBase_ALS"]="/Game/GokuFace/GokuBlack/Head_BlackBase/Mesh/Head_BlackBase_ALS.Head_BlackBase_ALS",
  ["/Game/GokuBlack/Head_BlackBase/Mesh/Head_BlackBase_Flight.Head_BlackBase_Flight"]="/Game/GokuFace/GokuBlack/Head_BlackBase/Mesh/Head_BlackBase_Flight.Head_BlackBase_Flight",
  ["/Game/GokuBlack/Head_BlackMUI2/Mesh/Head_BlackMUI2_ALS.Head_BlackMUI2_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackMUI2/Mesh/Head_BlackMUI2_ALS.Head_BlackMUI2_ALS",{1,2,3,4,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackMUI2/Mesh/Head_BlackMUI2_Flight.Head_BlackMUI2_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackMUI2/Mesh/Head_BlackMUI2_Flight.Head_BlackMUI2_Flight",{1,2,3,4,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackMUI3/Mesh/Head_BlackMUI3_ALS.Head_BlackMUI3_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackMUI3/Mesh/Head_BlackMUI3_ALS.Head_BlackMUI3_ALS",{1,2,3,4,5,6,7,8,9}},
  ["/Game/GokuBlack/Head_BlackMUI3/Mesh/Head_BlackMUI3_Flight.Head_BlackMUI3_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackMUI3/Mesh/Head_BlackMUI3_Flight.Head_BlackMUI3_Flight",{1,2,3,4,5,6,7,8,9}},
  ["/Game/GokuBlack/Head_BlackRose/Mesh/Head_BlackRose_ALS.Head_BlackRose_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackRose/Mesh/Head_BlackRose_ALS.Head_BlackRose_ALS",{1,2,3,5,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackRose/Mesh/Head_BlackRose_Flight.Head_BlackRose_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackRose/Mesh/Head_BlackRose_Flight.Head_BlackRose_Flight",{1,2,3,5,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackRose2/Mesh/Head_BlackRose2_ALS.Head_BlackRose2_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackRose2/Mesh/Head_BlackRose2_ALS.Head_BlackRose2_ALS",{1,2,3,4,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackRose2/Mesh/Head_BlackRose2_Flight.Head_BlackRose2_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackRose2/Mesh/Head_BlackRose2_Flight.Head_BlackRose2_Flight",{1,2,3,4,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackRose3/Mesh/Head_BlackRose3_ALS.Head_BlackRose3_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackRose3/Mesh/Head_BlackRose3_ALS.Head_BlackRose3_ALS",{1,2,3,4,5,6,7,8,9}},
  ["/Game/GokuBlack/Head_BlackRose3/Mesh/Head_BlackRose3_Flight.Head_BlackRose3_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackRose3/Mesh/Head_BlackRose3_Flight.Head_BlackRose3_Flight",{1,2,3,4,5,6,7,8,9}},
  ["/Game/GokuBlack/Head_BlackSSJ/Mesh/Head_BlackSSJ_ALS.Head_BlackSSJ_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackSSJ/Mesh/Head_BlackSSJ_ALS.Head_BlackSSJ_ALS",{1,2,3,5,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackSSJ/Mesh/Head_BlackSSJ_Flight.Head_BlackSSJ_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackSSJ/Mesh/Head_BlackSSJ_Flight.Head_BlackSSJ_Flight",{1,2,3,5,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackSSJ2/Mesh/Head_BlackSSJ2_ALS.Head_BlackSSJ2_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackSSJ2/Mesh/Head_BlackSSJ2_ALS.Head_BlackSSJ2_ALS",{1,2,3,4,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackSSJ2/Mesh/Head_BlackSSJ2_Flight.Head_BlackSSJ2_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackSSJ2/Mesh/Head_BlackSSJ2_Flight.Head_BlackSSJ2_Flight",{1,2,3,4,6,7,8,9,10,11}},
  ["/Game/GokuBlack/Head_BlackSSJ3/Mesh/Head_BlackSSJ3_ALS.Head_BlackSSJ3_ALS"]={"/Game/GokuFace/GokuBlack/Head_BlackSSJ3/Mesh/Head_BlackSSJ3_ALS.Head_BlackSSJ3_ALS",{1,2,3,4,5,6,7,8,9}},
  ["/Game/GokuBlack/Head_BlackSSJ3/Mesh/Head_BlackSSJ3_Flight.Head_BlackSSJ3_Flight"]={"/Game/GokuFace/GokuBlack/Head_BlackSSJ3/Mesh/Head_BlackSSJ3_Flight.Head_BlackSSJ3_Flight",{1,2,3,4,5,6,7,8,9}},
  ["/Game/GokuBlack/Head_BlackSSJ4/Mesh/Head_BlackSSJ4_ALS.Head_BlackSSJ4_ALS"]="/Game/GokuFace/GokuBlack/Head_BlackSSJ4/Mesh/Head_BlackSSJ4_ALS.Head_BlackSSJ4_ALS",
  ["/Game/GokuBlack/Head_BlackSSJ4/Mesh/Head_BlackSSJ4_Flight.Head_BlackSSJ4_Flight"]="/Game/GokuFace/GokuBlack/Head_BlackSSJ4/Mesh/Head_BlackSSJ4_Flight.Head_BlackSSJ4_Flight",
  ["/Game/GokuBlack/Head_BlackSSJ4LB/Mesh/Head_BlackSSJ4LB_ALS.Head_BlackSSJ4LB_ALS"]="/Game/GokuFace/GokuBlack/Head_BlackSSJ4LB/Mesh/Head_BlackSSJ4LB_ALS.Head_BlackSSJ4LB_ALS",
  ["/Game/GokuBlack/Head_BlackSSJ4LB/Mesh/Head_BlackSSJ4LB_Flight.Head_BlackSSJ4LB_Flight"]="/Game/GokuFace/GokuBlack/Head_BlackSSJ4LB/Mesh/Head_BlackSSJ4LB_Flight.Head_BlackSSJ4LB_Flight",
  ["/Game/GokuBlack/Head_BlackSSJ5/Mesh/Head_BlackSSJ5_ALS.Head_BlackSSJ5_ALS"]="/Game/GokuFace/GokuBlack/Head_BlackSSJ5/Mesh/Head_BlackSSJ5_ALS.Head_BlackSSJ5_ALS",
  ["/Game/GokuBlack/Head_BlackSSJ5/Mesh/Head_BlackSSJ5_Flight.Head_BlackSSJ5_Flight"]="/Game/GokuFace/GokuBlack/Head_BlackSSJ5/Mesh/Head_BlackSSJ5_Flight.Head_BlackSSJ5_Flight",
  ["/Game/GokuWardrobe/Heads/Base/Head_Base_ALS.Head_Base_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/Base/Head_Base_ALS.Head_Base_ALS",
  ["/Game/GokuWardrobe/Heads/Base/Head_Base_Flight.Head_Base_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/Base/Head_Base_Flight.Head_Base_Flight",
  ["/Game/GokuWardrobe/Heads/MUI/Head_MUI_ALS.Head_MUI_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/MUI/Head_MUI_ALS.Head_MUI_ALS",
  ["/Game/GokuWardrobe/Heads/MUI/Head_MUI_Flight.Head_MUI_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/MUI/Head_MUI_Flight.Head_MUI_Flight",
  ["/Game/GokuWardrobe/Heads/MUI2/Head_MUI2_ALS.Head_MUI2_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/MUI2/Head_MUI2_ALS.Head_MUI2_ALS",
  ["/Game/GokuWardrobe/Heads/SSB2/Head_SSB2_ALS.Head_SSB2_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSB2/Head_SSB2_ALS.Head_SSB2_ALS",
  ["/Game/GokuWardrobe/Heads/SSJ2/Head_SSJ2_ALS.Head_SSJ2_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ2/Head_SSJ2_ALS.Head_SSJ2_ALS",
  ["/Game/GokuWardrobe/Heads/MUI2/Head_MUI2_Flight.Head_MUI2_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/MUI2/Head_MUI2_Flight.Head_MUI2_Flight",
  ["/Game/GokuWardrobe/Heads/SSB2/Head_SSB2_Flight.Head_SSB2_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSB2/Head_SSB2_Flight.Head_SSB2_Flight",
  ["/Game/GokuWardrobe/Heads/SSJ2/Head_SSJ2_Flight.Head_SSJ2_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ2/Head_SSJ2_Flight.Head_SSJ2_Flight",
  ["/Game/GokuWardrobe/Heads/MUI3/Head_MUI3_ALS.Head_MUI3_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/MUI3/Head_MUI3_ALS.Head_MUI3_ALS",
  ["/Game/GokuWardrobe/Heads/SSB3/Head_SSB3_ALS.Head_SSB3_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSB3/Head_SSB3_ALS.Head_SSB3_ALS",
  ["/Game/GokuWardrobe/Heads/SSJ3/Head_SSJ3_ALS.Head_SSJ3_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ3/Head_SSJ3_ALS.Head_SSJ3_ALS",
  ["/Game/GokuWardrobe/Heads/MUI3/Head_MUI3_Flight.Head_MUI3_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/MUI3/Head_MUI3_Flight.Head_MUI3_Flight",
  ["/Game/GokuWardrobe/Heads/SSB3/Head_SSB3_Flight.Head_SSB3_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSB3/Head_SSB3_Flight.Head_SSB3_Flight",
  ["/Game/GokuWardrobe/Heads/SSJ3/Head_SSJ3_Flight.Head_SSJ3_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ3/Head_SSJ3_Flight.Head_SSJ3_Flight",
  ["/Game/GokuWardrobe/Heads/SSB/Head_SSB_ALS.Head_SSB_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSB/Head_SSB_ALS.Head_SSB_ALS",
  ["/Game/GokuWardrobe/Heads/SSB/Head_SSB_Flight.Head_SSB_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSB/Head_SSB_Flight.Head_SSB_Flight",
  ["/Game/GokuWardrobe/Heads/SSB4/Head_SSB4_ALS.Head_SSB4_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSB4/Head_SSB4_ALS.Head_SSB4_ALS",
  ["/Game/GokuWardrobe/Heads/SSJ4/Head_SSJ4_ALS.Head_SSJ4_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ4/Head_SSJ4_ALS.Head_SSJ4_ALS",
  ["/Game/GokuWardrobe/Heads/SSB4/Head_SSB4_Flight.Head_SSB4_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSB4/Head_SSB4_Flight.Head_SSB4_Flight",
  ["/Game/GokuWardrobe/Heads/SSJ4/Head_SSJ4_Flight.Head_SSJ4_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ4/Head_SSJ4_Flight.Head_SSJ4_Flight",
  ["/Game/GokuWardrobe/Heads/SSG/Head_SSG_ALS.Head_SSG_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSG/Head_SSG_ALS.Head_SSG_ALS",
  ["/Game/GokuWardrobe/Heads/SSG/Head_SSG_Flight.Head_SSG_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSG/Head_SSG_Flight.Head_SSG_Flight",
  ["/Game/GokuWardrobe/Heads/SSJ/Head_SSJ_ALS.Head_SSJ_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ/Head_SSJ_ALS.Head_SSJ_ALS",
  ["/Game/GokuWardrobe/Heads/SSJ/Head_SSJ_Flight.Head_SSJ_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ/Head_SSJ_Flight.Head_SSJ_Flight",
  ["/Game/GokuWardrobe/Heads/SSJ5/Head_SSJ5_ALS.Head_SSJ5_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ5/Head_SSJ5_ALS.Head_SSJ5_ALS",
  ["/Game/GokuWardrobe/Heads/SSJ5/Head_SSJ5_Flight.Head_SSJ5_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ5/Head_SSJ5_Flight.Head_SSJ5_Flight",
  ["/Game/GokuWardrobe/Heads/SSJ7Hell/Head_SSJ7Hell_ALS.Head_SSJ7Hell_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ7Hell/Head_SSJ7Hell_ALS.Head_SSJ7Hell_ALS",
  ["/Game/GokuWardrobe/Heads/SSJ7Hell/Head_SSJ7Hell_Flight.Head_SSJ7Hell_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/SSJ7Hell/Head_SSJ7Hell_Flight.Head_SSJ7Hell_Flight",
  ["/Game/GokuWardrobe/Heads/UI/Head_UI_ALS.Head_UI_ALS"]="/Game/GokuFace/GokuWardrobe/Heads/UI/Head_UI_ALS.Head_UI_ALS",
  ["/Game/GokuWardrobe/Heads/UI/Head_UI_Flight.Head_UI_Flight"]="/Game/GokuFace/GokuWardrobe/Heads/UI/Head_UI_Flight.Head_UI_Flight",
 },
 faceMuscle={
  ["/Game/GokuBlack/BlackMUI2/Mesh/BlackMUI2_ALS.BlackMUI2_ALS"]={"/Game/GokuFace/GokuBlack/BlackMUI2/Mesh/BlackMUI2_ALS.BlackMUI2_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackMUI2/Mesh/BlackMUI2_Flight.BlackMUI2_Flight"]={"/Game/GokuFace/GokuBlack/BlackMUI2/Mesh/BlackMUI2_Flight.BlackMUI2_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackMUI3/Mesh/BlackMUI3_ALS.BlackMUI3_ALS"]={"/Game/GokuFace/GokuBlack/BlackMUI3/Mesh/BlackMUI3_ALS.BlackMUI3_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19}},
  ["/Game/GokuBlack/BlackMUI3/Mesh/BlackMUI3_Flight.BlackMUI3_Flight"]={"/Game/GokuFace/GokuBlack/BlackMUI3/Mesh/BlackMUI3_Flight.BlackMUI3_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19}},
  ["/Game/GokuBlack/BlackRose/Mesh/BlackRose_ALS.BlackRose_ALS"]={"/Game/GokuFace/GokuBlack/BlackRose/Mesh/BlackRose_ALS.BlackRose_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackRose/Mesh/BlackRose_Flight.BlackRose_Flight"]={"/Game/GokuFace/GokuBlack/BlackRose/Mesh/BlackRose_Flight.BlackRose_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackRose2/Mesh/BlackRose2_ALS.BlackRose2_ALS"]={"/Game/GokuFace/GokuBlack/BlackRose2/Mesh/BlackRose2_ALS.BlackRose2_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackRose2/Mesh/BlackRose2_Flight.BlackRose2_Flight"]={"/Game/GokuFace/GokuBlack/BlackRose2/Mesh/BlackRose2_Flight.BlackRose2_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackRose3/Mesh/BlackRose3_ALS.BlackRose3_ALS"]={"/Game/GokuFace/GokuBlack/BlackRose3/Mesh/BlackRose3_ALS.BlackRose3_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19}},
  ["/Game/GokuBlack/BlackRose3/Mesh/BlackRose3_Flight.BlackRose3_Flight"]={"/Game/GokuFace/GokuBlack/BlackRose3/Mesh/BlackRose3_Flight.BlackRose3_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19}},
  ["/Game/GokuBlack/BlackSSJ/Mesh/BlackSSJ_ALS.BlackSSJ_ALS"]={"/Game/GokuFace/GokuBlack/BlackSSJ/Mesh/BlackSSJ_ALS.BlackSSJ_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackSSJ/Mesh/BlackSSJ_Flight.BlackSSJ_Flight"]={"/Game/GokuFace/GokuBlack/BlackSSJ/Mesh/BlackSSJ_Flight.BlackSSJ_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackSSJ2/Mesh/BlackSSJ2_ALS.BlackSSJ2_ALS"]={"/Game/GokuFace/GokuBlack/BlackSSJ2/Mesh/BlackSSJ2_ALS.BlackSSJ2_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackSSJ2/Mesh/BlackSSJ2_Flight.BlackSSJ2_Flight"]={"/Game/GokuFace/GokuBlack/BlackSSJ2/Mesh/BlackSSJ2_Flight.BlackSSJ2_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19,20,21}},
  ["/Game/GokuBlack/BlackSSJ3/Mesh/BlackSSJ3_ALS.BlackSSJ3_ALS"]={"/Game/GokuFace/GokuBlack/BlackSSJ3/Mesh/BlackSSJ3_ALS.BlackSSJ3_ALS",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19}},
  ["/Game/GokuBlack/BlackSSJ3/Mesh/BlackSSJ3_Flight.BlackSSJ3_Flight"]={"/Game/GokuFace/GokuBlack/BlackSSJ3/Mesh/BlackSSJ3_Flight.BlackSSJ3_Flight",{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19}},
  ["/Game/GokuBlack/BlackSSJ5/Mesh/BlackSSJ5_ALS.BlackSSJ5_ALS"]="/Game/GokuFace/GokuBlack/BlackSSJ5/Mesh/BlackSSJ5_ALS.BlackSSJ5_ALS",
  ["/Game/GokuBlack/BlackSSJ5/Mesh/BlackSSJ5_Flight.BlackSSJ5_Flight"]="/Game/GokuFace/GokuBlack/BlackSSJ5/Mesh/BlackSSJ5_Flight.BlackSSJ5_Flight",
 },
}
-- Claude 2026-11-19 jobs 1661/1662 SSJ3_SSJFACE (user 19.11 'ssj3 goku yuzunu DBSZ da ki yuzle degistir', option 2): Goku SSJ3 (Original,
-- ALS + Flight) wears the DBSZ SSJ face (SK_0000_43_00_FCE_00 + its own DBSZ face morphs) WITHOUT eyebrows / brow outlines, on the SSJ3
-- muscular body + hair (/Game/GokuSSJ3Face, pak ZZ_GokuSSJ3Face_P). Route = faceMuscle entry read by main.lua's midBody wrapper; slot map
-- = index into formMaterialPaths.SSJ3; job 1663: the SSJ face / eye slots name their in-game SSJ materials explicitly. Old SSJ3 meshes / paks untouched.
-- Rollback: Mods/GokuVisualPreview/ssj3_face.txt containing 'old' (then restart the game), or remove ZZ_GokuSSJ3Face_P.
local SSJ3FACE={ALS={'/Game/GokuSSJ3Face/Mesh/Goku_SSJ3F_ALS.Goku_SSJ3F_ALS',{6,7,8,9,10,11,12,'/Game/GokuForms/SSJ/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001','/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE001.MI_0000_11_00_EYE001','/Game/GokuForms/SSJ/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000','/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE000.MI_0000_11_00_EYE000',2,5,13,14}},Flight={'/Game/GokuSSJ3Face/Mesh/Goku_SSJ3F_Flight.Goku_SSJ3F_Flight',{6,7,8,9,10,11,12,'/Game/GokuForms/SSJ/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001','/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE001.MI_0000_11_00_EYE001','/Game/GokuForms/SSJ/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000','/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE000.MI_0000_11_00_EYE000',2,5,13,14}}}
do
 local ok,why=pcall(function()
  local mode='new';local f=io.open('Mods/GokuVisualPreview/ssj3_face.txt','r')
  if f then mode=(f:read('*l') or ''):lower();f:close() end
  if mode:find('old',1,true) then print('[GokuVisualPreview] SSJ3FACE off (ssj3_face.txt=old)\n');return 0 end
  local D,N='/Game/GokuSSJ3Face/Runtime','GokuSSJ3FaceLibrary';local P=D..'/'..N..'.'..N
  local src=StaticFindObject(P)
  if not(src and src:IsValid())then
   local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if reg and reg:IsValid()then src=reg:GetAsset({ObjectPath=FName(P),PackageName=FName(D..'/'..N),PackagePath=FName(D),AssetName=FName(N),AssetClass=FName('ObjectLibrary')})end
  end
  assert(src and src:IsValid(),'library missing (ZZ_GokuSSJ3Face_P not installed?)')
  local keep=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuSSJ3FaceRetained'),0x80,0,false,false,src)
  assert(keep and keep:IsValid(),'retention failed')
  local n=0
  for rig,row in pairs(SSJ3FACE)do
   local o=StaticFindObject(row[1])
   if o and o:IsValid()then M.faceMuscle['/Game/GokuForms/SSJ3/Mesh/Goku_SSJ3_'..rig..'.Goku_SSJ3_'..rig]={row[1],row[2]};n=n+1 end
  end
  print('[GokuVisualPreview] SSJ3FACE ready: '..n..' SSJ3 meshes with the DBSZ SSJ face\n');return n
 end)
 if not ok then print('[GokuVisualPreview] SSJ3FACE off: '..tostring(why)..'\n') end
end
-- Claude 2026-11-19 jobs 1666/1668/1669 SSJ3_HAIR_TONE (user 19.11 'ssj3 sacinin tonunu yani rengini vs ssj ile ayni yap'): Goku SSJ3 / SSJ3F
-- (Original, ALS + Flight) hair slot -> /Game/GokuSSJ3HairTone M_SSJ3HairTone (pak ZZ_GokuSSJ3HairTone_P) = SSJ's toon-ramp hair material
-- with SSJ3's own line texture T_0000_23_00_00_HIR_00. Hair mesh / UVs / old material untouched (colour/tone only).
-- Rollback: Mods/GokuVisualPreview/ssj3_hair_tone.txt containing 'old' (then restart the game), or remove ZZ_GokuSSJ3HairTone_P.
do
 local ok,why=pcall(function()
  local mode='new';local f=io.open('Mods/GokuVisualPreview/ssj3_hair_tone.txt','r')
  if f then mode=(f:read('*l') or ''):lower();f:close() end
  if mode:find('old',1,true) then print('[GokuVisualPreview] SSJ3HAIRTONE off (ssj3_hair_tone.txt=old)\n');return 0 end
  local D,N='/Game/GokuSSJ3HairTone/Runtime','GokuSSJ3HairToneLibrary';local P=D..'/'..N..'.'..N
  local src=StaticFindObject(P)
  if not(src and src:IsValid())then
   local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if reg and reg:IsValid()then src=reg:GetAsset({ObjectPath=FName(P),PackageName=FName(D..'/'..N),PackagePath=FName(D),AssetName=FName(N),AssetClass=FName('ObjectLibrary')})end
  end
  assert(src and src:IsValid(),'library missing (ZZ_GokuSSJ3HairTone_P not installed?)')
  local keep=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuSSJ3HairToneRetained'),0x80,0,false,false,src)
  assert(keep and keep:IsValid(),'retention failed')
  local MAT='/Game/GokuSSJ3HairTone/Materials/M_SSJ3HairTone.M_SSJ3HairTone'
  local mat=StaticFindObject(MAT);assert(mat and mat:IsValid(),'tone material missing')
  local n=0
  for _,rig in ipairs({'ALS','Flight'})do
   local key='/Game/GokuForms/SSJ3/Mesh/Goku_SSJ3_'..rig..'.Goku_SSJ3_'..rig
   local e=M.faceMuscle[key]
   if type(e)=='table' and type(e[2])=='table' then
    for i,o in ipairs(e[2])do if o==14 then e[2][i]=MAT;n=n+1 end end
   else
    local mid='/Game/GokuMidBody/GokuForms/SSJ3/Mesh/Goku_SSJ3_'..rig..'.Goku_SSJ3_'..rig
    local o=StaticFindObject(mid)
    if o and o:IsValid()then M.faceMuscle[key]={mid,{1,2,3,4,5,6,7,8,9,10,11,12,13,MAT}};n=n+1 end
   end
  end
  -- CLAUDE 2530 SSJ3_HAIR_TONE_COSTUMES (user 23.11 15:35 'ssj3 sac rengini degistirmistik ya, o kostumlerde hala eskisi gibi'): every F2
  -- costume row except Original (and the damaged / torn costume rows) wears wardrobe_assets.heads.SSJ3 = /Game/GokuWardrobe/Heads/SSJ3/
  -- Head_SSJ3_<rig> (slot 6 = old MI_0000_23_00_HIR000), routed by M.face to its GokuFace copy WITHOUT a slot map, so the 1669 tone
  -- (Original body only) never reached it. The copy now gets slots {1,2,3,4,5,MAT}: slot 6 = the same M_SSJ3HairTone. COLOUR ONLY:
  -- head mesh / UVs / SSJ3 line texture unchanged. ssj3_hair_tone.txt = old skips this whole block (old hair everywhere).
  local hc=0
  for _,rig in ipairs({'ALS','Flight'})do
   local key='/Game/GokuWardrobe/Heads/SSJ3/Head_SSJ3_'..rig..'.Head_SSJ3_'..rig
   local e=M.face[key]
   if type(e)=='string' then M.face[key]={e,{1,2,3,4,5,MAT}};hc=hc+1
   elseif type(e)=='table' and type(e[2])=='table' then for i,o in ipairs(e[2])do if o==6 then e[2][i]=MAT;hc=hc+1 end end end
  end
  print('[GokuVisualPreview] SSJ3HAIRTONE costumes: '..hc..' F2 costume SSJ3 head hair slots use the SSJ tone\n') -- CLAUDE 2530
  print('[GokuVisualPreview] SSJ3HAIRTONE ready: '..n..' SSJ3 hair slots use the SSJ tone\n');return n
 end)
 if not ok then print('[GokuVisualPreview] SSJ3HAIRTONE off: '..tostring(why)..'\n') end
end
-- Claude 2026-11-21 jobs 1961-1963 SSJ3_DAMAGED_FACE (user 21.11 'yirtik kostum ssj3 te eski yuzu kullaniyor'): the F7 battle damaged SSJ3
-- (/Game/GokuForms/SSJ3_Damaged, was routed to its GokuMidBody copy with the OLD SSJ3 face) now wears the same SSJ3F face as the clean SSJ3
-- (DBSZ SSJ face without eyebrows, job 1661) and the SSJ3 hair tone of job 1666: mesh /Game/GokuSSJ3FaceD/Mesh/Goku_SSJ3FD_<rig> (pak
-- ZZ_GokuSSJ3FaceD_P), slots = explicit material paths of goku_ssj3fd_data.lua. Damaged body / hair geometry unchanged. ssj3_face.txt = old
-- turns this off too; ssj3_hair_tone.txt = old keeps the old hair material. Rollback: remove ZZ_GokuSSJ3FaceD_P or restore.json of job 1963.
do
 local ok,why=pcall(function()
  local function word(p)local f=io.open(p,'r');if not f then return ''end;local v=(f:read('*l')or''):lower();f:close();return v end
  if word('Mods/GokuVisualPreview/ssj3_face.txt'):find('old',1,true)then return 'off (ssj3_face.txt=old)' end
  local okD,D=pcall(require,'goku_ssj3fd_data');assert(okD and type(D)=='table','no goku_ssj3fd_data ('..tostring(D)..')')
  local P=D.LIB;local pkg,N=P:match('^(.*)%.([^%.]+)$');local dir=pkg:match('^(.*)/[^/]+$')
  local src=StaticFindObject(P)
  if not(src and src:IsValid())then
   local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if reg and reg:IsValid()then src=reg:GetAsset({ObjectPath=FName(P),PackageName=FName(pkg),PackagePath=FName(dir),AssetName=FName(N),AssetClass=FName('ObjectLibrary')})end
  end
  assert(src and src:IsValid(),'library missing (ZZ_GokuSSJ3FaceD_P not installed?)')
  local keep=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuSSJ3FaceDRetained'),0x80,0,false,false,src)
  assert(keep and keep:IsValid(),'retention failed')
  local old=word('Mods/GokuVisualPreview/ssj3_hair_tone.txt'):find('old',1,true)~=nil
  local n=0
  for rig,row in pairs(D.rigs)do
   local o=StaticFindObject(row.mesh)
   if o and o:IsValid()then
    local sl={};for i,p in ipairs(row.slots)do sl[i]=(old and p==D.HAIRTONE)and D.HAIR_OLD or p end
    M.faceMuscle[row.key]={row.mesh,sl};n=n+1
   end
  end
  return n..' damaged SSJ3 meshes with the SSJ3F face'
 end)
 print('[GokuVisualPreview] SSJ3DFACE '..(ok and('ready: '..tostring(why))or('off: '..tostring(why)))..'\n')
end
-- CLAUDE 2537 SSJ3_FACE_COSTUMES (user 23.11 17:11 'eski ssj3 yuzunu kullaniyolar onu da hallet', approved 17:25): every F2 costume row
-- except Original (damaged costume rows too) wears the wardrobe head /Game/GokuWardrobe/Heads/SSJ3/Head_SSJ3_<rig> = old DBSZ SSJ3 face
-- (nose triangle / brow crack / black mouth) + SSJ3 hair. It now uses /Game/GokuSSJ3FaceHead/Mesh/Head_SSJ3F_<rig> (pak ZZ_GokuSSJ3FaceHead_P,
-- job 2536): the same SSJ3F face as the Original SSJ3 (job 1661, DBSZ SSJ face without brows, SSJ face materials) + the UNCHANGED SSJ3 hair
-- object; slots = explicit material paths of goku_ssj3fh_data.lua, hair slot = M_SSJ3HairTone (2530). ssj3_face.txt = old skips this block
-- (old face, 2530 hair tone stays); ssj3_hair_tone.txt = old keeps the old hair material. Rollback: restore.json of job 2537.
do
 local ok,why=pcall(function()
  local function word(p)local f=io.open(p,'r');if not f then return ''end;local v=(f:read('*l')or''):lower();f:close();return v end
  if word('Mods/GokuVisualPreview/ssj3_face.txt'):find('old',1,true)then return 'off (ssj3_face.txt=old)' end
  local okD,D=pcall(require,'goku_ssj3fh_data');assert(okD and type(D)=='table','no goku_ssj3fh_data ('..tostring(D)..')')
  local P=D.LIB;local pkg,N=P:match('^(.*)%.([^%.]+)$');local dir=pkg:match('^(.*)/[^/]+$')
  local src=StaticFindObject(P)
  if not(src and src:IsValid())then
   local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if reg and reg:IsValid()then src=reg:GetAsset({ObjectPath=FName(P),PackageName=FName(pkg),PackagePath=FName(dir),AssetName=FName(N),AssetClass=FName('ObjectLibrary')})end
  end
  assert(src and src:IsValid(),'library missing (ZZ_GokuSSJ3FaceHead_P not installed?)')
  local keep=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuSSJ3FaceHeadRetained'),0x80,0,false,false,src)
  assert(keep and keep:IsValid(),'retention failed')
  local old=word('Mods/GokuVisualPreview/ssj3_hair_tone.txt'):find('old',1,true)~=nil
  local n=0
  for _,row in pairs(D.rigs)do
   local o=StaticFindObject(row.mesh)
   if o and o:IsValid()then
    local sl={};for i,p in ipairs(row.slots)do sl[i]=(old and p==D.HAIRTONE)and D.HAIR_OLD or p end
    M.face[row.key]={row.mesh,sl};n=n+1
   end
  end
  return n..' costume SSJ3 heads with the SSJ3F face'
 end)
 print('[GokuVisualPreview] SSJ3HFACE '..(ok and('ready: '..tostring(why))or('off: '..tostring(why)))..'\n')
end
return M
