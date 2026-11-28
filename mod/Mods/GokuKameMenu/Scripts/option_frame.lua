local M={};local held,texture
local function valid(o)return o and o:IsValid()end
function M.preload()
 if valid(texture)then return texture end
 local p='/Game/GokuSkillRepair/UI/T_OptionFrame';local n='T_OptionFrame';local r=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 texture=StaticFindObject(p..'.'..n)
 if not valid(texture)then texture=r:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuSkillRepair/UI'),AssetName=FName(n),AssetClass=FName('Texture2D')})end
 assert(valid(texture),'Option frame missing')
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary');held=StaticConstructObject(cls,cls:GetOuter(),FName('OptionFrameRetained'),0x80,0,false,false,nil);held:SetPropertyValue('Objects',{texture})
 return texture
end
function M.attach(button,label,outer,name)
 local tex=M.preload()
 local overlay=StaticConstructObject(StaticFindObject('/Script/UMG.Overlay'),outer,FName(name..'FrameOverlay'),0,0,false,false,nil)
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),outer,FName(name..'Frame'),0,0,false,false,nil)
 assert(valid(overlay)and valid(image))
 label:RemoveFromParent();button:SetContent(overlay);image:SetBrushFromTexture(tex,false);image:SetVisibility(3)
 local slot=overlay:AddChildToOverlay(image);slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)
 slot=overlay:AddChildToOverlay(label);slot:SetHorizontalAlignment(2);slot:SetVerticalAlignment(2)
 button:SetBackgroundColor({R=0,G=0,B=0,A=0})
 label:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0});label:SetShadowOffset({X=1,Y=1});label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})
 local font=label:GetPropertyValue('Font');font.Size=name=='GokuDestruction'and 12 or 14;label:SetFont(font)
 return image
end
return M
