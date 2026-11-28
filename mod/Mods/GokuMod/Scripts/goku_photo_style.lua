-- Claude 2026-10-31 (user 21:58): PHOTO_STYLE v2 - the opened combo list keeps its dark rows (row tint writes do not stick),
-- so list text is bright and bold; the selected/hovered (light blue) row gets dark text. Text boxes: dark bold text.
local M={}
local dark={SpecifiedColor={R=.02,G=.03,B=.05,A=1},ColorUseRule=0}
local bright={SpecifiedColor={R=.96,G=.97,B=1,A=1},ColorUseRule=0}
local function bold(f)pcall(function()f.TypefaceFontName=FName('Bold')end);pcall(function()f.Size=math.max(f.Size or 14,16)end);return f end
function M.combo(c)
 pcall(function()local f=c:GetPropertyValue('Font');c:SetPropertyValue('Font',bold(f))end)
 pcall(function()local s=c:GetPropertyValue('ItemStyle')
  pcall(function()s.TextColor=bright end);pcall(function()s.SelectedTextColor=dark end)
  c:SetPropertyValue('ItemStyle',s)end)
end
function M.input(c)
 pcall(function()local s=c:GetPropertyValue('WidgetStyle');pcall(function()s.ForegroundColor=dark end);pcall(function()s.Font=bold(s.Font)end);c:SetPropertyValue('WidgetStyle',s)end)
end
return M
