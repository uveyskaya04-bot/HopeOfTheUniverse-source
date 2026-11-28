-- Claude 2026-11-04 job 742 (user 21:38 'sarki menusunu patlama menusu gibi yap, tik atip birden fazla muzik secip kendi listemizi'):
-- VS music list. A click ticks / unticks a song; ticked songs are the only battle themes (GokuVisualPreview goku_music reads
-- combat_tracks.txt every 1 s); SIRA: RASTGELE / SIRAYLA; HEPSINI KALDIR = no list (old random pick). Same widget pattern as blast_fx_picker.
local M={};local C=require('goku_music_list')
local panel={shown=false,cards={},extra={}}
local COLS,W,H,GAP_X,GAP_Y,X0,Y0=5,300,40,8,6,-790,-300 -- job 1388: 63 songs -> 5 columns (13 rows)
local function valid(o)return o and o:IsValid()end
local function text(i)return(C.isOn(i)and'[X] 'or'[  ] ')..C.TRACKS[i][2]end
local function paint(card,on)pcall(function()card.button:SetBackgroundColor(on and{R=.95,G=.62,B=.12,A=.95}or{R=.12,G=.10,B=.22,A=.92})end)end
local function refresh()
 for i,card in ipairs(panel.cards)do pcall(function()card.text:SetText(FText(text(i)))end);paint(card,C.isOn(i))end
 if valid(panel.title)then pcall(function()panel.title:SetText(FText('VS MUZIK LISTESI  -  '..C.count()..' secili (tik yoksa: hepsi rastgele)'))end)end
 local s=panel.extra.seq;if s and valid(s.button)then pcall(function()s.text:SetText(FText(C.order()and'SIRA: SIRAYLA'or'SIRA: RASTGELE'))end);pcall(function()s.button:SetBackgroundColor(C.order()and{R=.2,G=.45,B=.95,A=.95}or{R=.25,G=.25,B=.32,A=.95})end)end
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
 local rows=math.ceil(#C.TRACKS/COLS)
 local bg=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),outer,FName('GokuMusicPickerBg'),0,0,false,false,nil);assert(valid(bg))
 local s=canvas:AddChildToCanvas(bg);s:SetMinimum({X=.5,Y=.5});s:SetMaximum({X=.5,Y=.5})
 s:SetPosition({X=X0-20,Y=Y0-110});s:SetSize({X=COLS*(W+GAP_X)+32,Y=rows*(H+GAP_Y)+130});s:SetZOrder(20)
 pcall(function()bg:SetColorAndOpacity({R=.02,G=.02,B=.06,A=.93})end);bg:SetVisibility(1)
 local title=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),outer,FName('GokuMusicPickerTitle'),0,0,false,false,nil)
 local ts=canvas:AddChildToCanvas(title);ts:SetMinimum({X=.5,Y=.5});ts:SetMaximum({X=.5,Y=.5});ts:SetPosition({X=X0,Y=Y0-100});ts:SetSize({X=760,Y=40});ts:SetZOrder(21)
 pcall(function()local f=title:GetPropertyValue('Font');f.Size=20;title:SetFont(f)end);title:SetVisibility(1)
 panel.bg,panel.title=bg,title
 panel.extra.seq=make(outer,canvas,'GokuMusicPickSeq','SIRA: RASTGELE',X0+1*(W+GAP_X),Y0-56,W,H,22)
 panel.extra.close=make(outer,canvas,'GokuMusicPickClose','KAPAT',X0+2*(W+GAP_X),Y0-56,W,H,22)
 panel.extra.clear=make(outer,canvas,'GokuMusicPickClear','HEPSINI KALDIR',X0+3*(W+GAP_X),Y0-56,W,H,22)
 pcall(function()panel.extra.close.button:SetBackgroundColor({R=.25,G=.55,B=.3,A=.95})end)
 pcall(function()panel.extra.clear.button:SetBackgroundColor({R=.6,G=.15,B=.15,A=.95})end)
 for i=1,#C.TRACKS do
  local c,r=(i-1)%COLS,math.floor((i-1)/COLS)
  panel.cards[i]=make(outer,canvas,'GokuMusicPick'..i,text(i),X0+c*(W+GAP_X),Y0+r*(H+GAP_Y),W,H,22)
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
 if panel.extra.seq and edge(panel.extra.seq)then C.orderToggle();refresh();if log then log('MUSIC_LIST order '..tostring(C.order()))end;return true end
 if panel.extra.clear and edge(panel.extra.clear)then C.clear();refresh();if log then log('MUSIC_LIST cleared')end;return true end
 for i,card in ipairs(panel.cards)do
  if edge(card)then
   C.toggle(i);pcall(function()card.text:SetText(FText(text(i)))end);paint(card,C.isOn(i));refresh()
   if log then log('MUSIC_LIST '..(C.isOn(i)and'on 'or'off ')..C.TRACKS[i][1]..' ('..C.count()..' selected)')end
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
