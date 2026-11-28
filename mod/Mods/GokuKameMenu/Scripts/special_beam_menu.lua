-- Claude 2026-10-29: extra card sits directly ABOVE the main card (main Y=-238..-39, toggles -32..164); top edge -447 stays inside the 1080-high reference.
local M={};local special=require('special_beams');local root,extras,label,lastTitle=nil,{},nil,nil
local function valid(o)return o and o:IsValid()end
local function titleWidget(button)
 local seen={}
 local function walk(w)
  if not valid(w)then return end
  local n=w:GetFullName();if seen[n]then return end;seen[n]=true
  if w:GetFName():ToString()=='TextBlock_3'then return w end
  local ok,count=pcall(function()return w:GetChildrenCount()end)
  if ok and type(count)=='number'then for i=0,count-1 do local result=walk(w:GetChildAt(i));if result then return result end end
  else local ok,c=pcall(function()return w:GetContent()end);if ok then return walk(c)end end
 end
 return walk(button)
end
-- Claude 2026-10-29 (user 10:09 'eklediğimiz skillerin etrafi oyundaki normal skiller gibi altigen olsun'): owned cards show
-- hexagon pictures (ZZ_GokuSkills30_P /Game/GokuSkills30/UI/T_Hex_*) like the native 230x199 skill icons; the button's
-- grey box is made transparent, hover dims the picture like the native Hovered tint (0.83). Missing textures keep the old look.
local primaryImage,lastHex,crusher
local HOVER=.833333
local function hexCard(w,button,textureName,name)
 local texture=special.texture(textureName);if not texture then return end
 local tree=w:GetPropertyValue('WidgetTree');local outer=valid(tree)and tree or w
 local overlay=StaticConstructObject(StaticFindObject('/Script/UMG.Overlay'),outer,FName(name..'Overlay'),0,0,false,false,nil)
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),outer,FName(name..'Hex'),0,0,false,false,nil)
 assert(valid(overlay)and valid(image),'hex widgets unavailable')
 image:SetBrushFromTexture(texture,false);pcall(function()image:SetBrushSize({X=230,Y=199})end);pcall(function()image:SetVisibility(3)end)
 local label=button:GetContent();if valid(label)then label:RemoveFromParent()end
 button:SetContent(overlay);local slot=overlay:AddChildToOverlay(image);if valid(slot)then slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)end
 if valid(label)then local top=overlay:AddChildToOverlay(label);if valid(top)then top:SetHorizontalAlignment(2);top:SetVerticalAlignment(3)end
  pcall(function()label:SetShadowOffset({X=2,Y=2})end);pcall(function()label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})end)end
 pcall(function()button:SetBackgroundColor({R=1,G=1,B=1,A=0})end)
 return image
end
local function primaryHex(button)
 -- main.lua attachIcon put Overlay{Image GokuKameIcon, label} into the primary button; swap that image to a hexagon.
 local overlay=button:GetContent();if not valid(overlay)then return end
 local ok,img=pcall(function()return overlay:GetChildAt(0)end)
 if ok and valid(img)and img:GetClass():GetFName():ToString()=='Image'then
  pcall(function()button:SetBackgroundColor({R=1,G=1,B=1,A=0})end);pcall(function()img:SetBrushSize({X=230,Y=199})end)
  return img
 end
end
local function setHex(image,textureName)
 local t=textureName and special.texture(textureName);if not(t and valid(image))then return false end
 image:SetBrushFromTexture(t,false);pcall(function()image:SetBrushSize({X=230,Y=199})end);return true
end
local function hover(image,button)
 if not(valid(image)and valid(button))then return end
 local ok,h=pcall(function()return button:IsHovered()end);local k=(ok and h)and HOVER or 1
 pcall(function()image:SetColorAndOpacity({R=k,G=k,B=k,A=1})end)
end
local function crusherCard(pc,canvas,menu)
 -- Broly: PLANET CRUSHER picture on top of the native Colossal Blast hexagon (hit-test invisible).
 local col=menu and menu:GetPropertyValue('Colossal_ki');local texture=special.texture('T_Hex_PlanetCrusher')
 if not(valid(col)and texture)then return end
 -- CRUSHER_HUD: remember the native Colossal picture so the in-game slot can be recognised
 pcall(function()local st=col:GetPropertyValue('WidgetStyle');require('goku_crusher_hud').menuTexture=st.Normal.ResourceObject:GetFName():ToString()end)
 local s=col:GetPropertyValue('Slot');if not valid(s)then return end
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),canvas,FName('GokuPlanetCrusherHex'),0,0,false,false,nil);assert(valid(image))
 image:SetBrushFromTexture(texture,false);pcall(function()image:SetBrushSize({X=230,Y=199})end);image:SetVisibility(1)
 local slot=canvas:AddChildToCanvas(image);assert(valid(slot))
 slot:SetMinimum({X=.5,Y=.5});slot:SetMaximum({X=.5,Y=.5});slot:SetPosition(s:GetPosition());slot:SetSize(s:GetSize());slot:SetZOrder(s:GetZOrder())
 crusher={image=image,button=col,shown=false}
end
-- CLAUDE 2410 SPIRIT_BOMB: Goku -> SPIRIT BOMB hexagon (own PNG via goku_spirit_bomb) over the native Colossal Blast hexagon, like Broly's PLANET CRUSHER
local spirit
local function spiritCard(pc,canvas,menu)
 local col=menu and menu:GetPropertyValue('Colossal_ki');if not valid(col)then return end
 pcall(function()local st=col:GetPropertyValue('WidgetStyle');require('goku_crusher_hud').menuTexture=st.Normal.ResourceObject:GetFName():ToString()end)
 local s=col:GetPropertyValue('Slot');if not valid(s)then return end
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),canvas,FName('GokuSpiritBombHex'),0,0,false,false,nil);assert(valid(image))
 pcall(function()image:SetBrushSize({X=230,Y=199})end);image:SetVisibility(1)
 local slot=canvas:AddChildToCanvas(image);assert(valid(slot))
 slot:SetMinimum({X=.5,Y=.5});slot:SetMaximum({X=.5,Y=.5});slot:SetPosition(s:GetPosition());slot:SetSize(s:GetSize());slot:SetZOrder(s:GetZOrder())
 spirit={image=image,button=col,shown=false,tex=false}
end
function M.widgets()return extras end -- CLAUDE 2310 BLAST_HEX: the second beam cards (Galick / Mouth Beam / SBC) for goku_blast_hex
function M.reset()root=nil;extras={};label=nil;lastTitle=nil;primaryImage=nil;lastHex=nil;if crusher and valid(crusher.image)then pcall(function()crusher.image:RemoveFromParent()end)end;crusher=nil
 if spirit and valid(spirit.image)then pcall(function()spirit.image:RemoveFromParent()end)end;spirit=nil end -- CLAUDE 2410 SPIRIT_BOMB
function M.attach(pc,canvas,primary,menu)
 if root==primary then return end
 for _,row in pairs(extras)do if valid(row.widget)then pcall(function()row.widget:RemoveFromParent()end)end end
 M.reset();root=primary;label=titleWidget(primary:GetPropertyValue('KameButton'))
 local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary');assert(valid(ui))
 for _,mode in ipairs({'GalickGun','MouthBeam','SpecialBeamCannon'})do -- job 1401b: + Gohan SPECIAL BEAM CANNON (Galick card widget, own title / hexagon)
  local wbp=mode=='SpecialBeamCannon'and'GalickGun'or mode;local path='/Game/GokuBeamSpecials/UI/WBP_'..wbp..'.WBP_'..wbp..'_C';local cls=StaticFindObject(path);assert(valid(cls),path)
  local w=ui:Create(pc,cls,pc);assert(valid(w));local slot=canvas:AddChildToCanvas(w);assert(valid(slot))
  slot:SetMinimum({X=.5,Y=.5});slot:SetMaximum({X=.5,Y=.5});slot:SetPosition({X=450,Y=-447});slot:SetSize({X=230,Y=199});slot:SetZOrder(2)
  w:SetVisibility(1);w:SetPropertyValue('KameSelected',false);extras[mode]={widget=w,shown=false}
  pcall(function()local c=w:GetPropertyValue('KameButton'):GetContent();if valid(c)and c:GetClass():GetFName():ToString()=='TextBlock'then extras[mode].label=c end end)
  local ok,img=pcall(hexCard,w,w:GetPropertyValue('KameButton'),'T_Hex_'..(mode=='SpecialBeamCannon'and'FinalFlash'or mode),'Goku'..mode);if ok then extras[mode].image=img;extras[mode].button=w:GetPropertyValue('KameButton')end
 end
 local ok,img=pcall(primaryHex,primary:GetPropertyValue('KameButton'));if ok then primaryImage=img end
 pcall(crusherCard,pc,canvas,menu)
 pcall(spiritCard,pc,canvas,menu) -- CLAUDE 2410 SPIRIT_BOMB
end
-- Claude 2026-10-29 (user 10:09): with Broly the native Colossal Blast entry is shown as PLANET CRUSHER. The native hover
-- event writes TITLE ("COLOSSAL BLAST"); while the entry is hovered the owned text is re-applied (SetText only, never GetText).
local function planetCrusher(menu)
 local col=menu:GetPropertyValue('Colossal_ki');if not valid(col)then return end
 local SB=require('goku_spirit_bomb');local name -- CLAUDE 2410 SPIRIT_BOMB: Goku hover title SPIRIT BOMB
 if special.family(special.form())=='Broly'then name='PLANET CRUSHER'elseif SB.active()then name=SB.TITLE else return end
 local ok,h=pcall(function()return col:IsHovered()end)
 if ok and h then local t=menu:GetPropertyValue('TITLE');if valid(t)then t:SetText(FText(name))end end
end
function M.refresh(menu,choose)
 pcall(planetCrusher,menu)
 if not valid(root)then return end
 local title=special.title()
 if title~=lastTitle and valid(label)then label:SetText(FText(title));lastTitle=title end
 local hex=special.hex()
 if hex~=lastHex and valid(primaryImage)then if setHex(primaryImage,hex)then lastHex=hex end end
 if valid(primaryImage)then hover(primaryImage,root:GetPropertyValue('KameButton'))end
 if crusher and valid(crusher.image)then
  local on=special.family(special.form())=='Broly';local ok,en=pcall(function()return crusher.button:GetIsEnabled()end);on=on and(not ok or en~=false)
  if on~=crusher.shown then crusher.image:SetVisibility(on and 3 or 1);crusher.shown=on end
  if on then hover(crusher.image,crusher.button)end
 end
 if spirit and valid(spirit.image)then -- CLAUDE 2410 SPIRIT_BOMB
  local SB=require('goku_spirit_bomb');local on=SB.active();local ok,en=pcall(function()return spirit.button:GetIsEnabled()end);on=on and(not ok or en~=false)
  if on and not spirit.tex then local t=SB.texture();if t then spirit.image:SetBrushFromTexture(t,false);pcall(function()spirit.image:SetBrushSize({X=230,Y=199})end);spirit.tex=true end end
  on=on and spirit.tex
  if on~=spirit.shown then spirit.image:SetVisibility(on and 3 or 1);spirit.shown=on end
  if on then hover(spirit.image,spirit.button)end
 end
 for _,row in pairs(extras)do if row.image then hover(row.image,row.button)end end
 for mode,row in pairs(extras)do
  local shown=special.allowed(mode)
  if shown then
   -- Claude 2026-11-03: Gogeta's second slot reads BIG BANG KAMEHAMEHA with the Kamehameha hexagon (SetText only)
   local t=special.title(mode);if t~=row.title and valid(row.label)then row.label:SetText(FText(t));row.title=t end
   local hx=special.hex(mode);if hx~=row.hex and row.image and setHex(row.image,hx)then row.hex=hx end
  end
  if valid(row.widget)then
   if row.shown~=shown then row.widget:SetVisibility(shown and 0 or 1);row.shown=shown end
   if shown and row.widget:GetPropertyValue('KameSelected')==true then row.widget:SetPropertyValue('KameSelected',false);choose(menu,mode)end
  end
 end
 pcall(function()require('goku_blast_hex').tint(extras)end) -- CLAUDE 2311 BLAST_HEX_FRAME: cell-2 hex ring in the beam colour
end
return M
