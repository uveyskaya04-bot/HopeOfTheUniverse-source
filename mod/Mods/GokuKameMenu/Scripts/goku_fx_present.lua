-- Claude 2026-11-19 job 1600 FX_PRESENT (user: 'ayar menusu haric diger metinler biraz daha estetik olsun; direk acilmak yerine saydam
--  bir sekilde acilip ardindan ayni sekilde kapansin'). One small presentation helper for the mod's own HUD texts (toasts, panels, quest
--  board). Pure Lua timing (fade in 0 -> 1 in FADE_IN s with a small slide, hold, fade out 1 -> 0 in FADE_OUT s) plus a few pcall-wrapped
--  setters for UMG widgets the caller already owns (SetRenderOpacity / SetRenderTranslation / SetRenderScale are native UWidget
--  functions). This module keeps NO UObject handles: the caller owns its widgets and drops them in its own Travel.listen reset, so a
--  widget that is mid-fade during a map change is simply forgotten (never touched again). Game-thread only (callers run it from
--  goku_travel_guard loops). Texts stay ASCII (the HUD font has no Turkish letters); message content is never changed here.
local P={FADE_IN=.25,FADE_OUT=.3,SLIDE=10}

-- ---------- pure timing (tested) ----------
local function ease(k)if k<=0 then return 0 end;if k>=1 then return 1 end;return 1-(1-k)*(1-k)end -- ease-out quad
P.ease=ease
function P.new(now,o)
 o=o or{}
 return{state='in',t0=now,fin=o.fadeIn or P.FADE_IN,fout=o.fadeOut or P.FADE_OUT,slide=o.slide or P.SLIDE,scale=o.scale}
end
function P.alpha(a,now)
 if not a then return 0 end
 if a.state=='in'then
  local k=(now-a.t0)/math.max(a.fin,1e-3);if k<0 then k=0 end -- clock went back: restart the fade
  if k>=1 then a.state='hold';return 1 end;return ease(k)
 elseif a.state=='hold'then return 1
 elseif a.state=='out'then
  local k=(now-a.t1)/math.max(a.fout,1e-3);if k<0 then k=0 end
  if k>=1 then a.state='gone';return 0 end;return 1-ease(k)
 end
 return 0
end
-- start the fade out from the CURRENT opacity (a half faded-in toast fades out from there, no jump)
function P.hide(a,now)
 if not a or a.state=='out'or a.state=='gone'then return end
 local al=P.alpha(a,now);a.state='out'
 -- solve 1-ease(k)=al for k: ease(k)=1-(1-k)^2 -> k=1-sqrt(al)
 a.t1=now-(1-math.sqrt(math.max(0,math.min(1,al))))*a.fout
end
-- a line that comes back while fading out (same text pushed again / slot updated) fades in again from its current opacity
function P.show(a,now)
 if not a then return end
 if a.state=='out'or a.state=='gone'then
  local al=(a.state=='gone')and 0 or P.alpha(a,now);a.state='in'
  -- ease(k)=al -> k=1-sqrt(1-al)
  a.t0=now-(1-math.sqrt(math.max(0,1-al)))*a.fin
 end
end
function P.gone(a)return a==nil or a.state=='gone'end
function P.busy(a)return a~=nil and(a.state=='in'or a.state=='out')end
function P.visible(a)return a~=nil and a.state~='gone'end
-- slide offset in pixels for an opacity: 0 when fully shown
function P.offset(a,al)return(1-(al or 1))*((a and a.slide)or P.SLIDE)end
-- scale for an opacity when the animation asked for a scale pop (a.scale = start scale, e.g. .92)
function P.scaleOf(a,al)if not(a and a.scale)then return 1 end;return a.scale+(1-a.scale)*(al or 1)end

-- ---------- message colours: one palette, nearest entry (tested) ----------
P.PALETTE={
 {R=1,G=.36,B=.3},   -- error / warning (red)
 {R=1,G=.62,B=.2},   -- dragon balls / radar (orange)
 {R=1,G=.84,B=.3},   -- rewards / wishes / mastery (gold)
 {R=.45,G=1,B=.45},  -- senzu / victory (green)
 {R=.55,G=.82,B=1},  -- info / companion / settings (blue)
 {R=.8,G=.52,B=1},   -- costume pieces / tempo (purple)
 {R=.93,G=.93,B=.96},-- neutral (white / grey)
}
function P.palette(c)
 if type(c)~='table'then return P.PALETTE[#P.PALETTE]end
 local r,g,b=tonumber(c.R)or 1,tonumber(c.G)or 1,tonumber(c.B)or 1
 -- greys (no clear hue) -> neutral
 local mx,mn=math.max(r,g,b),math.min(r,g,b)
 if mx-mn<.18 then return P.PALETTE[#P.PALETTE]end
 local best,bd=nil,math.huge
 for i=1,#P.PALETTE-1 do local p=P.PALETTE[i];local d=(p.R-r)^2+(p.G-g)^2+(p.B-b)^2;if d<bd then best,bd=p,d end end
 return best
end

-- ---------- widget setters (pcall, caller-owned widgets only) ----------
-- rec = {w=widget, ...}: last applied values are cached in the Lua record, so unchanged values cost nothing
function P.apply(rec,al,dx,dy,sc)
 if not rec or rec.w==nil then return end
 al=math.max(0,math.min(1,al or 1));dx=dx or 0;dy=dy or 0
 local w=rec.w
 if al<=.001 then
  if rec.vis~=1 then pcall(function()w:SetVisibility(1)end);rec.vis=1 end
  rec.al=0;return
 end
 -- the final values (opacity 1, no offset, scale 1) are always written exactly
 if rec.al==nil or math.abs(rec.al-al)>.004 or(al==1 and rec.al~=1)then pcall(function()w:SetRenderOpacity(al)end);rec.al=al end
 if rec.dx==nil or math.abs(rec.dx-dx)>.2 or math.abs(rec.dy-dy)>.2 or(dx==0 and dy==0 and(rec.dx~=0 or rec.dy~=0))then pcall(function()w:SetRenderTranslation({X=dx,Y=dy})end);rec.dx,rec.dy=dx,dy end
 if sc and(rec.sc==nil or math.abs(rec.sc-sc)>.002 or(sc==1 and rec.sc~=1))then pcall(function()w:SetRenderScale({X=sc,Y=sc})end);rec.sc=sc end
 if rec.vis~=3 then pcall(function()w:SetVisibility(3)end);rec.vis=3 end -- HitTestInvisible: never takes the mouse
end
-- readable text: size, soft shadow and a thin dark outline (outline only where the font struct has OutlineSettings)
function P.styleText(t,size,bold)
 pcall(function()local f=t:GetPropertyValue('Font');f.Size=size
  if bold then pcall(function()f.TypefaceFontName=FName('Bold')end)end
  pcall(function()f.OutlineSettings.OutlineSize=1;f.OutlineSettings.OutlineColor={R=0,G=0,B=0,A=.85}end)
  t:SetFont(f)end)
 pcall(function()t:SetShadowOffset({X=1.5,Y=1.5});t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.8})end)
end
function P.textColor(t,c)
 if not c then return end
 pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=c.R,G=c.G,B=c.B,A=1},ColorUseRule=0})end)
end
-- semi-transparent dark rounded box; accent = thin outline in the message colour (rounded brush: UE 4.27+/5, like goku_radar's face)
function P.styleBox(b,accent,radius,pad)
 pad=pad or{14,6,14,7}
 pcall(function()b:SetBrushColor({R=.015,G=.02,B=.045,A=.62})end)
 pcall(function()b:SetPadding({Left=pad[1],Top=pad[2],Right=pad[3],Bottom=pad[4]})end)
 P.boxAccent(b,accent,radius)
end
function P.boxAccent(b,accent,radius)
 local r=radius or 8
 pcall(function()local br=b:GetPropertyValue('Background');br.DrawAs=4
  br.OutlineSettings.CornerRadii={X=r,Y=r,Z=r,W=r};br.OutlineSettings.RoundingType=0
  if accent then pcall(function()br.OutlineSettings.Color={SpecifiedColor={R=accent.R,G=accent.G,B=accent.B,A=.55},ColorUseRule=0};br.OutlineSettings.Width=1 end)end
  b:SetBrush(br)end)
 pcall(function()b:SetBrushColor({R=.015,G=.02,B=.045,A=.62})end) -- SetBrush can reset the tint
end
return P
