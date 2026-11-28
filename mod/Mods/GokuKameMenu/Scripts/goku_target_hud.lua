-- Claude 2026-11-05 job 870 TARGET_HUD (user 16:38, ideas 5 + 6). DISPLAY ONLY: nothing here changes power, health or balance.
--  KILIT KARTI      small card above the locked / compared enemy (goku_tempo.comparison): name (+ DONUSMUS tag), health bar with %,
--                   power. Follows the enemy on screen; when it can't be projected it sits top-centre. Off: Mods/GokuKameMenu/target_card.txt = off
--  GUC KARSILASTIRMA job 1272 (user 09:10, 6 Nov): HORIZONTAL bar bottom-left, right above the native health bar (SizeBox_Health
--                   geometry, else its canvas slot, else a fixed bottom-left spot), log10 share (full = 10^SPAN times stronger),
--                   green = I'm ahead, red = enemy ahead, yellow = about equal (within 10 %). Texts show the powers in FULL with '.'
--                   thousand separators and the ratio as 'X2.500 - 2,5 bin kat daha guclusun'. Off: Mods/GokuKameMenu/power_bar.txt = off
-- Both live on the native Player_HUD_C canvas (like goku_radar), so photo mode (which hides Player_HUD_C) hides them too; they are
-- also hidden while WBP_GokuPhoto_C is on screen and whenever there is no target. Position 10x/s, texts + bar 5x/s, widgets reused.
local M={CARD_FILE='Mods/GokuKameMenu/target_card.txt',BAR_FILE='Mods/GokuKameMenu/power_bar.txt',SPAN=6,BAR_H=240,BAR_W=16,CARD_W=230,HB_H=8,HB_MINW=440,HB_MAXW=760,HB_GAP=6}
local Travel=require('goku_travel_guard')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local function readLine(path)local f=io.open(path,'r');if not f then return nil end;local s=f:read('*l');f:close();return s end
local log=function()end

-- ---------- pure helpers (tested) ----------
function M.short(n)
 if not finite(n)then return'?'end
 if n>=1e12 then return string.format('%.2e',n)elseif n>=1e9 then return string.format('%.1fB',n/1e9)elseif n>=1e6 then return string.format('%.1fM',n/1e6)elseif n>=1e3 then return string.format('%.1fK',n/1e3)end
 return tostring(math.floor(n))
end
-- my share of the bar (0..1): .5 = equal, 1 = I'm 10^SPAN times stronger or more
function M.share(me,enemy,span)
 span=span or M.SPAN
 if not(finite(me)and finite(enemy))or me<=0 or enemy<=0 then return .5 end
 local d=math.log(me,10)-math.log(enemy,10)
 local s=.5+d/(2*span)
 if s<0 then s=0 elseif s>1 then s=1 end
 return s
end
-- job 1272: full numbers + Turkish short-scale names (ASCII like the rest of the HUD texts)
M.NAMES={'bin','milyon','milyar','trilyon','katrilyon','kentilyon','seksilyon','septilyon','oktilyon','nonilyon','desilyon',
 'undesilyon','dodesilyon','tredesilyon','katordesilyon','kendesilyon','seksdesilyon','septendesilyon','oktodesilyon','novemdesilyon',
 'vigintilyon','unvigintilyon','dovigintilyon','trevigintilyon','katorvigintilyon','kenvigintilyon','seksvigintilyon','septenvigintilyon',
 'oktovigintilyon','novemvigintilyon','trigintilyon'}
local function group(digits)
 local out,n={},#digits
 for i=1,n do out[#out+1]=digits:sub(i,i);local left=n-i;if left>0 and left%3==0 then out[#out+1]='.'end end
 return table.concat(out)
end
-- integer digits of n (n>=0): exact below 1e15, else the leading 15 significant digits padded with zeros
function M.digits(n)
 if not finite(n)or n<0 then return nil end
 if n<1e15 then return string.format('%.0f',math.floor(n+.5))end
 local a,b,e=string.format('%.14e',n):match('^(%d)%.(%d+)e%+?(%d+)$')
 if not a then return string.format('%.0f',n)end
 return a..b..string.rep('0',tonumber(e)-14)
end
function M.full(n)local d=M.digits(n);if not d then return'?'end;return group(d)end
local function dec1(v)local s=string.format('%.1f',v);s=s:gsub('%.0$','');return(s:gsub('%.',','))end
-- 2.5e9 -> '2,5 milyar', 1234 -> '1,2 bin', 7 -> '7'
function M.words(n)
 if not finite(n)or n<0 then return'?'end
 if n<1000 then return dec1(n)end
 local k=math.floor(math.log(n,10)/3+1e-9)
 if k>#M.NAMES then k=#M.NAMES end
 local v=n/10^(3*k)
 if tonumber(string.format('%.1f',v))>=1000 and k<#M.NAMES then k=k+1;v=n/10^(3*k)end
 return dec1(v)..' '..M.NAMES[k]
end
-- 'X1.000.000.000 - 1 milyar kat daha guclusun' / '... daha zayifsin' / 'ESIT GUC'
function M.ratioText(me,enemy)
 if not(finite(me)and finite(enemy))or me<=0 or enemy<=0 then return'GUC: ?',{R=.8,G=.8,B=.8}end
 local r=me/enemy
 local function x(v)if v<1000 then return'X'..dec1(v)end;return'X'..M.full(v)end
 if r>=1.1 then return x(r)..' - '..M.words(r)..' kat daha guclusun',{R=.3,G=1,B=.4}end
 if r<=1/1.1 then local q=1/r;return x(q)..' - '..M.words(q)..' kat daha zayifsin',{R=1,G=.32,B=.25}end
 return'ESIT GUC',{R=1,G=.85,B=.25}
end
-- label + colour of who is ahead (kept for compatibility)
function M.lead(me,enemy)
 if not(finite(me)and finite(enemy))or me<=0 or enemy<=0 then return'?',{R=.8,G=.8,B=.8}end
 local r=me/enemy
 local function x(v)if v>=1e6 then return string.format('x%.1e',v)end;return'x'..string.format('%.3g',v)end
 if r>=1.1 then return'SEN '..x(r),{R=.3,G=1,B=.4}end
 if r<=1/1.1 then return'RAKIP '..x(1/r),{R=1,G=.32,B=.25}end
 return'ESIT',{R=1,G=.85,B=.25}
end
-- "/Game/.../BP_Enemy_Wolf_Big_C /Game/...:PersistentLevel.BP_Enemy_Wolf_Big_C_2147" -> "ENEMY WOLF BIG"
function M.niceName(full)
 local s=tostring(full or'')
 s=s:match('[%.:]([^%.:]+)$')or s:match('(%S+)$')or s
 s=s:gsub('_C_%d+$',''):gsub('_C$',''):gsub('^BP_',''):gsub('^B_',''):gsub('^Char_',''):gsub('_%d+$','')
 s=s:gsub('_',' '):gsub('%s+',' '):gsub('^%s+',''):gsub('%s+$','')
 if s==''then s='RAKIP'end
 if #s>22 then s=s:sub(1,22)end
 return s:upper()
end
function M.hpFrac(cur,max)
 if not finite(cur)then return nil end
 if not finite(max)or max<=0 or cur>max then max=math.max(cur,1)end
 local f=cur/max;if f<0 then f=0 elseif f>1 then f=1 end
 return f
end
function M.hpColor(f)
 if f>.5 then return{R=.3,G=.95,B=.35}elseif f>.2 then return{R=1,G=.8,B=.2}end
 return{R=1,G=.28,B=.22}
end

-- ---------- widgets ----------
local st=nil
local serial=0
local en={card=true,bar=true,at=-99}
local photo={on=false,at=-99}
local scaleCache={v=1,at=-99}
local textAt=-99
local barPlace={at=-99,logged=false} -- job 1272 power-bar placement cache
Travel.listen(function()st=nil;barPlace={at=-99,logged=false}end)
local function hud()
 local ok,list=pcall(FindAllOf,'Player_HUD_C');if not ok then return end
 for _,o in ipairs(list or{})do if valid(o)and o:IsInViewport()then return o end end
end
local function brush(w,c,a)pcall(function()w:SetBrushColor({R=c.R,G=c.G,B=c.B,A=a or 1})end)end
local function vis(w,on)pcall(function()w:SetVisibility(on and 3 or 1)end)end
local function build()
 local h=hud();if not h then return end
 local canvas=prop(h,'CanvasPanel_0');local outer=prop(h,'WidgetTree');if not(valid(canvas)and valid(outer))then return end
 serial=serial+1
 local function node(kind,nm)
  local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),outer,FName('GokuTarget_'..nm..'_'..serial),0,0,false,false,nil)
  assert(valid(o),'target hud '..kind);return o
 end
 local function place(s,ax,ay,al,x,y,w,hh,z)
  s:SetMinimum({X=ax,Y=ay});s:SetMaximum({X=ax,Y=ay});s:SetAlignment(al);s:SetPosition({X=x,Y=y});s:SetSize({X=w,Y=hh});s:SetZOrder(z or 0)
 end
 local function child(root,kind,nm,x,y,w,hh,z)
  local o=node(kind,nm);local s=root:AddChildToCanvas(o);place(s,0,0,{X=0,Y=0},x,y,w,hh,z);vis(o,true);return o,s
 end
 local function label(root,nm,x,y,w,hh,size,just)
  local t=child(root,'TextBlock',nm,x,y,w,hh,5)
  pcall(function()local f=t:GetPropertyValue('Font');f.Size=size;t:SetFont(f)end)
  pcall(function()t:SetJustification(just or 1)end)
  pcall(function()t:SetShadowOffset({X=1,Y=1});t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.95})end)
  pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})end)
  return t
 end
 local s={hud=h}
 -- card
 local CW=M.CARD_W
 local card=node('CanvasPanel','Card');local cs=canvas:AddChildToCanvas(card)
 place(cs,.5,0,{X=.5,Y=0},0,110,CW,66,56);vis(card,false)
 local bg=child(card,'Border','CardBg',0,0,CW,66,0);brush(bg,{R=.02,G=.03,B=.06},.72)
 local edge=child(card,'Border','CardEdge',0,0,CW,2,1);brush(edge,{R=1,G=.55,B=.15},.9)
 s.name=label(card,'CardName',6,4,CW-12,20,13,1)
 local hpBg=child(card,'Border','CardHpBg',8,28,CW-16,10,1);brush(hpBg,{R=.15,G=.15,B=.18},.9)
 local hpFill,hpS=child(card,'Border','CardHpFill',8,28,CW-16,10,2)
 s.hpPct=label(card,'CardHpPct',8,24,CW-16,18,10,1)
 s.power=label(card,'CardPower',6,42,CW-12,20,12,1)
 s.card,s.cardSlot,s.hpFill,s.hpSlot,s.cardAnchored=card,cs,hpFill,hpS,'top'
 -- job 1272: horizontal power bar, bottom-left above the health bar (placed by placeBar below)
 local W,BHh=M.HB_MINW,M.HB_H
 local bar=node('CanvasPanel','Bar');local bs=canvas:AddChildToCanvas(bar)
 place(bs,0,1,{X=0,Y=1},40,-150,W,BHh+58,56);vis(bar,false)
 local bbg=child(bar,'Border','BarBg',0,0,W,BHh+58,0);brush(bbg,{R=.02,G=.03,B=.06},.62)
 s.me=label(bar,'BarMe',6,2,W-12,16,10,0)
 s.en=label(bar,'BarEn',6,17,W-12,16,10,0)
 local trackY=36
 local tbg,tbgS=child(bar,'Border','BarTrack',6,trackY,W-12,BHh,1);brush(tbg,{R=.15,G=.15,B=.18},.9)
 local meFill,meS=child(bar,'Border','BarMeFill',6,trackY,(W-12)/2,BHh,2);brush(meFill,{R=.3,G=.75,B=1},.95)
 local enemyFill,enemyS=child(bar,'Border','BarEnemy',6+(W-12)/2,trackY,(W-12)/2,BHh,2);brush(enemyFill,{R=1,G=.32,B=.25},.9)
 local mid,midS=child(bar,'Border','BarMid',6+(W-12)/2-1,trackY-2,2,BHh+4,3);brush(mid,{R=1,G=1,B=1},.85)
 s.lead=label(bar,'BarLead',6,trackY+BHh+2,W-12,16,10,0)
 s.bar,s.barSlot,s.barBg,s.trackS,s.enemyS,s.meS,s.midS,s.meFill,s.barW,s.trackY=bar,bs,bbg,tbgS,enemyS,meS,midS,meFill,W,trackY
 st=s
 barPlace.key=nil;barPlace.at=-99
 log('TARGET_HUD ready')
end
local function clear()
 if st then for _,w in ipairs({st.card,st.bar})do if valid(w)then pcall(function()w:RemoveFromParent()end)end end end
 st=nil
end
local function hideAll()if st then vis(st.card,false);vis(st.bar,false)end end

-- ---------- screen projection of the card ----------
local WL=nil
local function viewportScale(pc,now)
 if now-scaleCache.at<2 then return scaleCache.v end
 scaleCache.at=now
 pcall(function()
  if not valid(WL)then WL=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary')end
  local v=WL:GetViewportScale(pc);if finite(v)and v>0 then scaleCache.v=v end
 end)
 return scaleCache.v
end
local function project(pc,a,now)
 local p;pcall(function()p=a:K2_GetActorLocation()end);if not p then return end
 local out={};local ok=false
 pcall(function()local r=pc:ProjectWorldLocationToScreen({X=p.X,Y=p.Y,Z=p.Z+170},out,false);ok=(r==true)or(type(r)=='table'and r.ReturnValue==true)end)
 local x,y=out.X,out.Y
 if not(ok and finite(x)and finite(y))then return end
 local sc=viewportScale(pc,now)
 return x/sc,y/sc
end
local function anchor(s,mode)
 if s.cardAnchored==mode then return end
 s.cardAnchored=mode
 pcall(function()
  if mode=='top'then s.cardSlot:SetMinimum({X=.5,Y=0});s.cardSlot:SetMaximum({X=.5,Y=0});s.cardSlot:SetAlignment({X=.5,Y=0});s.cardSlot:SetPosition({X=0,Y=110})
  else s.cardSlot:SetMinimum({X=0,Y=0});s.cardSlot:SetMaximum({X=0,Y=0});s.cardSlot:SetAlignment({X=.5,Y=1})end
 end)
end

-- ---------- job 1272: anchor the power bar right above the native health bar ----------
local SBL=nil
local function healthRect(h)
 local sb=prop(h,'SizeBox_Health');if not valid(sb)then sb=prop(h,'healthbar')end
 if not valid(sb)then return end
 -- 1) on-screen geometry (works whatever panel the bar sits in)
 local ok,x,y,w=pcall(function()
  if not valid(SBL)then SBL=StaticFindObject('/Script/UMG.Default__SlateBlueprintLibrary')end
  local geo=sb:GetCachedGeometry()
  local size=SBL:GetLocalSize(geo)
  local px,vp={},{}
  local r=SBL:LocalToViewport(h,geo,{X=0,Y=0},px,vp)
  if type(r)=='table'and r.ViewportPosition then vp=r.ViewportPosition end
  return vp.X,vp.Y,size and size.X
 end)
 if ok and finite(x)and finite(y)and finite(w)and w>20 and(x>0 or y>0)then return'geometry',x,y,w end
 -- 2) its canvas slot (anchors/alignment) if it is a direct child of a canvas
 local ok2,mode,a,px,py,ww=pcall(function()
  local sl=sb.Slot;if not valid(sl)then return end
  local an=sl:GetAnchors();local p=sl:GetPosition();local z=sl:GetSize();local al=sl:GetAlignment()
  local ax,ay=an.Minimum.X,an.Minimum.Y
  return'slot',{X=ax,Y=ay},p.X-al.X*z.X,p.Y-al.Y*z.Y,z.X
 end)
 if ok2 and mode and finite(px)and finite(py)and finite(ww)and ww>20 then return mode,px,py,ww,a end
end
local function placeBar(s,now)
 if now-barPlace.at<2 and barPlace.mode then return end
 barPlace.at=now
 local mode,x,y,w,a=healthRect(s.hud)
 local W=M.HB_MINW
 if w then W=math.max(M.HB_MINW,math.min(M.HB_MAXW,w))end
 local H=M.HB_H+58
 local key=(mode or'default')..':'..math.floor(x or 0)..':'..math.floor(y or 0)..':'..math.floor(W)
 if key==barPlace.key then return end
 barPlace.key=key;barPlace.mode=mode or'default'
 pcall(function()
  local sl=s.barSlot
  if mode=='geometry'then sl:SetMinimum({X=0,Y=0});sl:SetMaximum({X=0,Y=0});sl:SetAlignment({X=0,Y=1});sl:SetPosition({X=x,Y=y-M.HB_GAP})
  elseif mode=='slot'then sl:SetMinimum(a);sl:SetMaximum(a);sl:SetAlignment({X=0,Y=1});sl:SetPosition({X=x,Y=y-M.HB_GAP})
  else sl:SetMinimum({X=0,Y=1});sl:SetMaximum({X=0,Y=1});sl:SetAlignment({X=0,Y=1});sl:SetPosition({X=40,Y=-150})end
  sl:SetSize({X=W,Y=H})
 end)
 if W~=s.barW then
  s.barW=W
  pcall(function()s.barBg.Slot:SetSize({X=W,Y=H})end)
  for _,t in ipairs({s.me,s.en,s.lead})do pcall(function()t.Slot:SetSize({X=W-12,Y=16})end)end
  pcall(function()s.trackS:SetSize({X=W-12,Y=M.HB_H})end)
 end
 if not barPlace.logged or mode~=barPlace.lastMode then barPlace.logged=true;barPlace.lastMode=mode
  log(string.format('TARGET_HUD power bar anchor=%s x=%s y=%s w=%d',tostring(mode or'default'),tostring(x and math.floor(x)),tostring(y and math.floor(y)),math.floor(W)))end
end

-- ---------- tick ----------
local function onOff(path)return not((readLine(path)or''):lower():match('off'))end
local function hpOf(a)for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then return v end end end
local function tick()
 local now=os.clock()
 if now-en.at>=2 then en.at=now;en.card=((readLine(M.CARD_FILE)or''):lower():match('^%s*on'))~=nil; -- job 1120 (user 21:53): lock-on card shelved, opt-in
 en.bar=onOff(M.BAR_FILE)end
 if now-photo.at>=1 then photo.at=now
  local p=false;pcall(function()local w=FindFirstOf('WBP_GokuPhoto_C');p=valid(w)and w:IsInViewport()end);photo.on=p
 end
 local T=package.loaded['goku_tempo'];local c=T and T.comparison
 if photo.on or not(en.card or en.bar)or not c or not valid(c.actor)then hideAll();return end
 if st and(not valid(st.card)or not valid(st.hud)or not st.hud:IsInViewport())then clear()end
 if not st then local ok,why=pcall(build);if not ok then log('TARGET_HUD build failed: '..tostring(why))end;if not st then return end end
 vis(st.card,en.card);vis(st.bar,en.bar)
 -- card position (every tick = 10x/s)
 if en.card then
  local pc=FindFirstOf('PlayerController')
  local x,y;if valid(pc)then x,y=project(pc,c.actor,now)end
  if x then anchor(st,'free');pcall(function()st.cardSlot:SetPosition({X=x,Y=y-8})end)else anchor(st,'top')end
 end
 if now-textAt<.2 then return end
 textAt=now
 if en.card then
  local nm=M.niceName(c.target);pcall(function()if c.actor:ActorHasTag(FName('GokuEnemyTransformed'))then nm=nm..'  (DONUSMUS)'end end)
  pcall(function()st.name:SetText(FText(nm))end)
  local f=M.hpFrac(hpOf(c.actor),c.enemyStats and c.enemyStats.hp)
  if f then
   pcall(function()st.hpSlot:SetSize({X=math.max(1,(M.CARD_W-16)*f),Y=10})end);brush(st.hpFill,M.hpColor(f),.95)
   pcall(function()st.hpPct:SetText(FText(string.format('CAN %%%d',math.floor(f*100+.5))))end)
  else pcall(function()st.hpPct:SetText(FText('CAN ?'))end)end
  pcall(function()st.power:SetText(FText('GUC: '..M.short(c.enemy)))end)
 end
 if en.bar then
  placeBar(st,now)
  local sh=M.share(c.player,c.enemy);local TW=(st.barW or M.HB_MINW)-12
  local meW=math.max(1,TW*sh);local enW=math.max(1,TW-meW)
  pcall(function()st.meS:SetSize({X=meW,Y=M.HB_H});st.enemyS:SetPosition({X=6+meW,Y=st.trackY});st.enemyS:SetSize({X=enW,Y=M.HB_H});st.midS:SetPosition({X=6+TW/2-1,Y=st.trackY-2})end)
  brush(st.meFill,sh>=.5 and{R=.3,G=1,B=.4}or{R=.3,G=.75,B=1},.95)
  pcall(function()st.me:SetText(FText('SEN    '..M.full(c.player)))end)
  pcall(function()st.en:SetText(FText('RAKIP  '..M.full(c.enemy)))end)
  local txt,col=M.ratioText(c.player,c.enemy)
  pcall(function()st.lead:SetText(FText(txt));st.lead:SetColorAndOpacity({SpecifiedColor={R=col.R,G=col.G,B=col.B,A=1},ColorUseRule=0})end)
 end
end
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 Travel.loop(100,function()local ok,why=pcall(tick);if not ok then log('TARGET_HUD tick: '..tostring(why))end end)
end
M._tick=tick
return M
