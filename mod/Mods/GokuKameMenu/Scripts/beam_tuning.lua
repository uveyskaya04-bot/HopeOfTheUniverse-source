-- Source words split at measured intra-phrase pauses; no voice gain change.
local M={voices={["US"]={["V002060"]={["FinalFlash"]={["charge"]="BST_US_V002060_FinalFlash_charge",["fire"]="BST_US_V002060_FinalFlash_fire"},["GalickGun"]={["charge"]="BST_US_V002060_GalickGun_charge",["fire"]="BST_US_V002060_GalickGun_fire"}},["V002032"]={["FinalFlash"]={["charge"]="BST_US_V002032_FinalFlash_charge",["fire"]="BST_US_V002032_FinalFlash_fire"}},["V002050"]={["FinalFlash"]={["charge"]="BST_US_V002050_FinalFlash_charge",["fire"]="BST_US_V002050_FinalFlash_fire"}},["V002262"]={["FinalFlash"]={["charge"]="BST_US_V002262_FinalFlash_charge",["fire"]="BST_US_V002262_FinalFlash_fire"}},["V002063"]={["FinalFlash"]={["charge"]="BST_US_V002063_FinalFlash_charge",["fire"]="BST_US_V002063_FinalFlash_fire"},["GalickGun"]={["charge"]="BST_US_V002063_GalickGun_charge",["fire"]="BST_US_V002063_GalickGun_fire"}},["V002061"]={["GalickGun"]={["charge"]="BST_US_V002061_GalickGun_charge",["fire"]="BST_US_V002061_GalickGun_fire"}}},["JP"]={["V002060"]={["FinalFlash"]={["charge"]="BST_JP_V002060_FinalFlash_charge",["fire"]="BST_JP_V002060_FinalFlash_fire"},["GalickGun"]={["charge"]="BST_JP_V002060_GalickGun_charge",["fire"]="BST_JP_V002060_GalickGun_fire"}},["V002032"]={["FinalFlash"]={["charge"]="BST_JP_V002032_FinalFlash_charge",["fire"]="BST_JP_V002032_FinalFlash_fire"}},["V002050"]={["FinalFlash"]={["charge"]="BST_JP_V002050_FinalFlash_charge",["fire"]="BST_JP_V002050_FinalFlash_fire"}},["V002262"]={["FinalFlash"]={["charge"]="BST_JP_V002262_FinalFlash_charge",["fire"]="BST_JP_V002262_FinalFlash_fire"}},["V002063"]={["FinalFlash"]={["charge"]="BST_JP_V002063_FinalFlash_charge",["fire"]="BST_JP_V002063_FinalFlash_fire"},["GalickGun"]={["charge"]="BST_JP_V002063_GalickGun_charge",["fire"]="BST_JP_V002063_GalickGun_fire"}},["V002061"]={["GalickGun"]={["charge"]="BST_JP_V002061_GalickGun_charge",["fire"]="BST_JP_V002061_GalickGun_fire"}}}}}
local retained,nativeFX
local function valid(o)return o and o:IsValid()end
function M.preload()
 if valid(retained)then return true end
 local p='/Game/GokuBeamTuning/Runtime/BeamTuningLibrary';local path=p..'.BeamTuningLibrary';local source=StaticFindObject(path)
 if not valid(source)then source=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path),PackageName=FName(p),PackagePath=FName('/Game/GokuBeamTuning/Runtime'),AssetName=FName('BeamTuningLibrary'),AssetClass=FName('ObjectLibrary')})end
 assert(valid(source),'Split beam voice library unavailable')
 local objects={}
 for _,path in ipairs({'/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Energy','/Game/ImpactParticlesVol1/VFX/NS_ElectricitySpark'})do
  local n=path:match('[^/]+$');local o=StaticFindObject(path..'.'..n)
  if not valid(o)then o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path..'.'..n),PackageName=FName(path),PackagePath=FName(path:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName('NiagaraSystem')})end
  assert(valid(o),'Beam native FX unavailable: '..path);objects[#objects+1]=o
 end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary');nativeFX=StaticConstructObject(cls,cls:GetOuter(),FName('BeamTuningNativeFX'),0x80,0,false,false,nil);nativeFX:SetPropertyValue('Objects',objects)
 retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('BeamTuningRetained'),0x80,0,false,false,source);assert(valid(retained));return true
end
return M
