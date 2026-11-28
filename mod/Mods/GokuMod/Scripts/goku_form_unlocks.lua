-- Threshold calculation is independent of menu order; equal power shares a tier.
local M={}
M.thresholds={50,88,153,267,465,812,1418,2476,4323,7548,13181,22991,40147,70105,122418,213767,373283,651832,1138240}
-- Claude 2026-10-29 (user 18:10): the Vegeta AF forms (VegetaAF*) do not create tiers of their own. A form whose power equals an
-- existing tier uses it (AF SSJ5/SSJ6/SSJ6 Primal/SSJ7 = Goku SSJ5/SSJ6/SSJ6 Primal/SSJ7 Hell); a higher AF power uses the
-- highest existing tier at or below it. All other forms keep exactly their previous thresholds.
local function extra(row)return type(row.name)=='string'and (row.name:find('^VegetaAF')~=nil or row.name:find('^GokuAF')~=nil) end
-- Claude 2026-11-07 job 1395 POWER_REBALANCE: a row may carry tierMultiplier (its pre-1395 power: CC Goku 1.92e32, Vegeta / Gohan own
-- form multipliers); tiers and thresholds are built from it, so the new effective multipliers create no tier and shift no threshold.
local function tierPower(row)return tonumber(row.tierMultiplier)or row.multiplier end
M.tierPower=tierPower
function M.build(forms)
 local powers,seen={},{}
 for _,row in ipairs(forms)do assert(type(row.multiplier)=='number'and row.multiplier>=1);local p=tierPower(row);if not extra(row)and not seen[p]then powers[#powers+1]=p;seen[p]=true end end
 table.sort(powers);assert(#powers==#M.thresholds+1,'Form power tier count changed; update unlock thresholds');local tier={};for i,p in ipairs(powers)do tier[p]=i==1 and 0 or M.thresholds[i-1]end
 local levels={};for _,r in ipairs(forms)do
  local rp=tierPower(r);local t=tier[rp]
  if t==nil then t=0;for _,p in ipairs(powers)do if p<=rp then t=tier[p]end end end
  levels[r.name]=t
 end
 return levels
end
function M.allowed(required,name,lvl)
 local needed=assert(required[name],'Unknown form');return tonumber(lvl)~=nil and tonumber(lvl)>=needed,needed
end
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.new(forms,helpers,log)
 local levels=M.build(forms);local disabled={};for _,r in ipairs(forms)do if r.disabled then disabled[r.name]=true end end;local gate={required=levels};local library,material,retention
 function gate.capacity(pc)
  pc=pc or helpers.GetPlayerController();if not valid(pc)then return nil end
  local pawn=pc:K2_GetPawn();if not valid(pawn)then return nil end
  local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
  local b=prop(owner,'SaveBuffer');if not valid(b)then return nil end
  local cap=tonumber(prop(b,'EnergyCapacity'));if cap and cap==cap and cap>=0 then return math.floor(cap)end
 end
 function gate.allowed(name,pc)
  local needed=assert(levels[name],'Unknown form');if disabled[name]then return false,needed end;if needed==0 then return true,0 end
  return M.allowed(levels,name,gate.capacity(pc))
 end
 local function load()
  if valid(material)and valid(retention)then return end
  local path='/Game/GokuFormLocks/Runtime/GokuFormLocksLibrary'
  library=StaticFindObject(path..'.GokuFormLocksLibrary')
  if not valid(library)then library=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path..'.GokuFormLocksLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuFormLocks/Runtime'),AssetName=FName('GokuFormLocksLibrary'),AssetClass=FName('ObjectLibrary')})end
  assert(valid(library),'Kilit ikon kutuphanesi yuklenemedi')
  material=StaticFindObject('/Game/GokuFormLocks/UI/M_FormLock.M_FormLock');assert(valid(material),'Kilit ikonu bulunamadi')
  local cls=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(cls));local outer=cls:GetOuter();assert(valid(outer))
  retention=StaticConstructObject(cls,outer,FName('GokuFormLockRetention'),0x80,0,false,false,nil);assert(valid(retention));retention:SetPropertyValue('Objects',{library,material})
 end
 -- Claude 2026-11-01 (user 13:03 'bazi iconlar acilmadigi icin gorunmez, ssj10 gibi saydam olsunlar'): LOCK_PICTURE - the picture moved into the
 -- lock overlay is stretched to the card (Fill) so cooked pictures without their own size stay visible (dimmed) like the bound ones.
 function gate.decorate(w,pc)
  load();local tree=w:GetPropertyValue('WidgetTree');local root=w:GetPropertyValue('KameButton');local canvas=valid(root)and root:GetContent();assert(valid(canvas))
  local function make(kind,name)local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),tree,FName('FormLock_'..name),0,0,false,false,nil);assert(valid(o));return o end
  local buttons,seen={},{}
  local function collect(widget)
   if not valid(widget)then return end
   local key=widget:GetFullName();if seen[key]then return end;seen[key]=true
   local name=widget:GetFName():ToString():match('^Form_([%w]+)$')
   if name and levels[name]then buttons[#buttons+1]={widget=widget,name=name};return end
   local ok,count=pcall(function()return widget:GetChildrenCount()end)
   if ok and type(count)=='number'then for i=0,count-1 do collect(widget:GetChildAt(i))end
   else local good,child=pcall(function()return widget:GetContent()end);if good then collect(child)end end
  end
  collect(canvas);local count=0;local notes,noteErr=0,nil
  -- job 1650 CARD_FIT helpers: the cooked content's ButtonSlot padding (read before the content moves), the new slot = Fill / Fill + that
  --  padding, and a small text pill (Border + TextBlock, font 9) centred at the bottom of the card overlay
  local function slotPad(old)local p;pcall(function()local s=old:GetPropertyValue('Slot');if valid(s)then local q=s:GetPropertyValue('Padding');if q then p={Left=q.Left,Top=q.Top,Right=q.Right,Bottom=q.Bottom}end end end);return p end
  local function fill(slot,pad)if slot then pcall(function()slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)end);pcall(function()slot:SetPadding(pad or{Left=0,Top=0,Right=0,Bottom=0})end)end end
  local function pill(id,txt,fg,bgc,overlay)
   local text=make('TextBlock',id);local font=text:GetPropertyValue('Font');font.Size=9;font.TypefaceFontName=FName('Bold');text:SetFont(font);text:SetText(FText(txt))
   text:SetColorAndOpacity({SpecifiedColor=fg,ColorUseRule=0});text:SetJustification(1);text:SetVisibility(3)
   local b=make('Border',id..'Pill');b:SetBrushColor(bgc);b:SetPadding({Left=5,Top=1,Right=5,Bottom=1});b:SetVisibility(3);b:SetContent(text)
   local slot=overlay:AddChildToOverlay(b);if slot then pcall(function()slot:SetHorizontalAlignment(2);slot:SetVerticalAlignment(3);slot:SetPadding({Left=6,Top=0,Right=6,Bottom=7})end)end
   return b
  end
  for _,entry in ipairs(buttons)do
   local button,name=entry.widget,entry.name
   if name and levels[name]and not disabled[name]then
    local allowed,needed=gate.allowed(name,pc)
    if not allowed then
     count=count+1
     -- Claude 2026-11-19 job 1650 CARD_FIT (user screenshot 19.11: card pictures squashed into a flat ellipse, text over them and cut off):
     --  button:SetContent() makes a NEW ButtonSlot with the UMG defaults (centre / centre, padding 4,2), so the overlay got only its desired
     --  size = the width of the long text x the height of the text / lock image, and the picture (Fill in the overlay, RoundedBox corners of
     --  job 'CARD_CORNERS') was stretched into that strip. Now the new slot gets Fill / Fill and the cooked slot's padding, so the picture
     --  keeps the card's square like an undecorated card (BASE); the overlay clips to the card; the lock is a small corner icon + a compact
     --  KILITLI badge (the full requirement is in the hover panel), the picture is only dimmed.
     local old=button:GetContent();local pad=slotPad(old);local overlay=make('Overlay',name..'_Overlay');overlay:SetVisibility(3);pcall(function()overlay:SetClipping(1)end)
     if valid(old)then button:SetContent(nil);old:SetRenderOpacity(.5);local os=overlay:AddChildToOverlay(old);if os then pcall(function()os:SetHorizontalAlignment(0);os:SetVerticalAlignment(0)end)end end
     local bg=make('Border',name..'_Back');bg:SetBrushColor({R=.005,G=.009,B=.018,A=.3});bg:SetVisibility(3);overlay:AddChildToOverlay(bg)
     pcall(function()
      local box=make('SizeBox',name..'_LockBox');box:SetWidthOverride(26);box:SetHeightOverride(26);box:SetVisibility(3)
      local image=make('Image',name..'_Image');image:SetBrushFromMaterial(material);image:SetColorAndOpacity({R=1,G=1,B=1,A=1});box:SetContent(image)
      local slot=overlay:AddChildToOverlay(box);slot:SetHorizontalAlignment(3);slot:SetVerticalAlignment(1);slot:SetPadding({Left=0,Top=5,Right=5,Bottom=0})
     end)
     pill(name..'_Level','KILITLI',{R=1,G=.92,B=.9,A=1},{R=.55,G=.04,B=.03,A=.88},overlay)
     fill(button:SetContent(overlay),pad)
    elseif gate.cardNote then -- Claude 2026-11-18 job 1539 FORM_MASTERY: 'UST L2/4 7 dk' / 'UST TAMAM' at the bottom of an open card (own pcall)
     local okN,why=pcall(function()
      local note=gate.cardNote(name);if type(note)~='string'then return end
      local overlay=make('Overlay',name..'_Mastery');overlay:SetVisibility(3);pcall(function()overlay:SetClipping(1)end);local old=button:GetContent();local pad=slotPad(old)
      if valid(old)then button:SetContent(nil);local os=overlay:AddChildToOverlay(old);if os then pcall(function()os:SetHorizontalAlignment(0);os:SetVerticalAlignment(0)end)end end
      pill(name..'_MasteryText',note,{R=1,G=.85,B=.2,A=1},{R=.02,G=.03,B=.06,A=.78},overlay) -- job 1650 CARD_FIT: small pill at the bottom, inside the card
      fill(button:SetContent(overlay),pad);notes=notes+1
     end)
     if not okN and not noteErr then noteErr=tostring(why)end
    end
   end
  end
  log('FORM_LOCKS capacity='..tostring(gate.capacity(pc))..' buttons='..#buttons..' locked='..count..(gate.cardNote and(' mastery_notes='..notes..(noteErr and(' err='..noteErr)or''))or'')) -- job 1539
 end
 return gate
end
return M
