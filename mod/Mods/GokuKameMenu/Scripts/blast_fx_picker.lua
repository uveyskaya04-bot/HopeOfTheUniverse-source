-- Claude 2026-10-30 (user 20:14 / 20:52): Ki menu PATLAMA opens a tick list of every native blast effect over the skill hexagons.
-- A click ticks / unticks ([X] / [ ]) and the list stays open; KAPAT closes it, HEPSINI KALDIR clears every tick. Every ticked effect
-- plays together on detonation. SIRAYLA TEST plays one effect per detonation, in list order, with its name on screen. Owned UMG widgets only, text through FText, clicks by IsPressed polling (no keybinds, no GetText).
local M={};local C=require('blast_fx_choice')
local panel={shown=false,cards={},extra={}}
local COLS,W,H,GAP_X,GAP_Y,X0,Y0=5,236,40,8,6,-830,-300
local function valid(o)return o and o:IsValid()end
local function text(i)return(C.isOn(i)and'[X] 'or'[  ] ')..i..' '..C.short(C.LIST[i])end
local function paint(card,on)pcall(function()card.button:SetBackgroundColor(on and{R=.95,G=.62,B=.12,A=.95}or{R=.12,G=.10,B=.22,A=.92})end)end
local function refresh()
 for i,card in ipairs(panel.cards)do pcall(function()card.text:SetText(FText(text(i)))end);paint(card,C.isOn(i))end
 if valid(panel.title)then pcall(function()panel.title:SetText(FText(C.seqOn()and('SIRAYLA TEST ACIK - siradaki: '..C.seqPeek()..'/'..#C.LIST..' '..C.short(C.LIST[C.seqPeek()]))or('PATLAMA EFEKTLERI  -  '..C.count()..' secili (tiklayinca ekle / cikar)')))end)end
 local md=panel.extra.mode;if md and valid(md.button)then pcall(function()md.text:SetText(FText('PATLAMA: '..C.modeName()))end);pcall(function()md.button:SetBackgroundColor(C.clean()and{R=.15,G=.55,B=.75,A=.95}or{R=.85,G=.35,B=.1,A=.95})end)end -- BLAST_MODE paint
 local s=panel.extra.seq;if s and valid(s.button)then pcall(function()s.text:SetText(FText(C.seqOn()and'SIRAYLA TEST: ACIK'or'SIRAYLA TEST: KAPALI'))end);pcall(function()s.button:SetBackgroundColor(C.seqOn()and{R=.2,G=.45,B=.95,A=.95}or{R=.25,G=.25,B=.32,A=.95})end)end
end
local function make(outer,canvas,name,label,x,y,w,h,z)
 local b=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),outer,FName(name),0,0,false,false,nil)
 local t=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),outer,FName(name..'Text'),0,0,false,false,nil)
 assert(valid(b)and valid(t),'picker widget unavailable '..name)
 b:SetContent(t)
 pcall(function()local f=t:GetPropertyValue('Font');f.Size=13;t:SetFont(f)end)
 pcall(function()t:SetJustification(1)end)
 pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})end)
 t:SetText(FText(label))
 local s=canvas:AddChildToCanvas(b);s:SetMinimum({X=.5,Y=.5});s:SetMaximum({X=.5,Y=.5});s:SetPosition({X=x,Y=y});s:SetSize({X=w,Y=h});s:SetZOrder(z)
 b:SetVisibility(1)
 return{button=b,text=t,was=false}
end
function M.attach(outer,canvas)
 M.destroy()
 local rows=math.ceil(#C.LIST/COLS)
 local bg=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),outer,FName('GokuBlastPickerBg'),0,0,false,false,nil);assert(valid(bg))
 local s=canvas:AddChildToCanvas(bg);s:SetMinimum({X=.5,Y=.5});s:SetMaximum({X=.5,Y=.5})
 s:SetPosition({X=X0-20,Y=Y0-110});s:SetSize({X=COLS*(W+GAP_X)+32,Y=rows*(H+GAP_Y)+130});s:SetZOrder(20)
 pcall(function()bg:SetColorAndOpacity({R=.02,G=.02,B=.06,A=.93})end);bg:SetVisibility(1)
 local title=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),outer,FName('GokuBlastPickerTitle'),0,0,false,false,nil)
 local ts=canvas:AddChildToCanvas(title);ts:SetMinimum({X=.5,Y=.5});ts:SetMaximum({X=.5,Y=.5});ts:SetPosition({X=X0,Y=Y0-100});ts:SetSize({X=760,Y=40});ts:SetZOrder(21)
 pcall(function()local f=title:GetPropertyValue('Font');f.Size=20;title:SetFont(f)end);title:SetVisibility(1)
 panel.bg,panel.title=bg,title
 panel.extra.mode=make(outer,canvas,'GokuBlastPickMode','PATLAMA: TEMIZ',X0+1*(W+GAP_X),Y0-56,W,H,22) -- BLAST_MODE button
 panel.extra.seq=make(outer,canvas,'GokuBlastPickSeq','SIRAYLA TEST: KAPALI',X0+2*(W+GAP_X),Y0-56,W,H,22)
 panel.extra.close=make(outer,canvas,'GokuBlastPickClose','KAPAT',X0+3*(W+GAP_X),Y0-56,W,H,22)
 panel.extra.clear=make(outer,canvas,'GokuBlastPickClear','HEPSINI KALDIR',X0+4*(W+GAP_X),Y0-56,W,H,22)
 pcall(function()panel.extra.close.button:SetBackgroundColor({R=.25,G=.55,B=.3,A=.95})end)
 pcall(function()panel.extra.clear.button:SetBackgroundColor({R=.6,G=.15,B=.15,A=.95})end)
 for i=1,#C.LIST do
  local c,r=(i-1)%COLS,math.floor((i-1)/COLS)
  panel.cards[i]=make(outer,canvas,'GokuBlastPick'..i,text(i),X0+c*(W+GAP_X),Y0+r*(H+GAP_Y),W,H,22)
 end
 panel.shown=false
end
local function each(fn)for _,card in ipairs(panel.cards)do fn(card)end;for _,card in pairs(panel.extra)do fn(card)end end
local function show(on)
 panel.shown=on
 if valid(panel.bg)then panel.bg:SetVisibility(on and 0 or 1)end -- visible: blocks clicks to the hexagons behind
 if valid(panel.title)then panel.title:SetVisibility(on and 3 or 1)end
 each(function(card)if valid(card.button)then card.button:SetVisibility(on and 0 or 1);card.button:SetIsEnabled(on);card.was=true end end)
 if on then refresh()end
end
function M.toggle()show(not panel.shown)end
function M.shown()return panel.shown end
local function edge(card)
 local pressed=valid(card.button)and card.button:IsPressed()==true
 local hit=pressed and not card.was;card.was=pressed;return hit
end
function M.tick(log)
 if panel.stale then panel.stale=nil;pcall(show,false);return end -- job 1434b SETTINGS_AUDIT
 if not panel.shown then return end
 if panel.extra.close and edge(panel.extra.close)then show(false);return true end
 if panel.extra.mode and edge(panel.extra.mode)then C.modeToggle();refresh();if log then log('BLAST_MODE '..C.modeName())end;return true end -- BLAST_MODE click
 if panel.extra.seq and edge(panel.extra.seq)then C.seqToggle();refresh();if log then log('BLAST_FX sequential test '..tostring(C.seqOn()))end;return true end
 if panel.extra.clear and edge(panel.extra.clear)then C.clear();refresh();if log then log('BLAST_FX cleared')end;return true end
 for i,card in ipairs(panel.cards)do
  if edge(card)then
   C.toggle(i);pcall(function()card.text:SetText(FText(text(i)))end);paint(card,C.isOn(i));refresh()
   if log then log('BLAST_FX '..(C.isOn(i)and'on 'or'off ')..C.short(C.LIST[i])..' ('..C.count()..' selected)')end
   return true
  end
 end
end
function M.closed()if panel.shown then panel.stale=true end;panel.shown=false; -- job 1434b SETTINGS_AUDIT: hidden on the next open tick
each(function(card)card.was=false end)end
function M.destroy()
 each(function(card)if valid(card.button)then pcall(function()card.button:RemoveFromParent()end)end end)
 if valid(panel.bg)then pcall(function()panel.bg:RemoveFromParent()end)end
 if valid(panel.title)then pcall(function()panel.title:RemoveFromParent()end)end
 panel={shown=false,cards={},extra={}}
end
-- Claude 2026-11-19 job 1579 PANEL_TRAVEL (scan 19.11f): the panel's widgets belong to the old world's Ki / F1 menu. After a map change
--  the next attach called M.destroy() = valid() + RemoveFromParent on them (stale-handle crash pattern). They are forgotten on a map
--  change (Lua only; the old menu takes them with it); the next attach builds the panel new as before. No feature change.
pcall(function()require('goku_travel_guard').listen(function()panel={shown=false,cards={},extra={}} end)end)
return M
