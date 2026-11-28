-- Claude 2026-11-22 job 2310 BLAST_HEX (user 17:28, annotated BLAST SELECT screenshot: '1 yazdigim yere kamehameha vs orada ne varsa o
--  kisma yerlestir, galick gun'i da ... onun altindaki 2 numarali yere yerlestir. Diyelim ki mouth beam de galick gun'in yerini
--  kullaniyor vs, onu da oraya yerlestir'):
--  * the hero's main beam card (WBP_Primary: KAMEHAMEHA / FINAL FLASH / MASENKO / ...) goes INTO the free honeycomb cell of the native
--    grid directly ABOVE the top hex of the grid's right-most column (the circled empty cell '1');
--  * the second beam card(s) (WBP_GalickGun / WBP_MouthBeam / Gohan SPECIAL BEAM CANNON - the ones that used the Galick spot) go into the
--    free cell directly BELOW the bottom hex of that column ('2');
--  * AYARLAR + RUSH ATTACK: stacked to the right of that column, vertically centred on it (between cell 1 and cell 2, no overlap).
--  Everything is computed from the native grid's own canvas slots (anchor point, position, size, column / row pitch), so it follows the
--  native layout at every resolution / aspect / DPI; the cards get exactly the size of a native hex and their button + picture fill it.
--  Click (KameSelected), hover dimming, titles, pictures and the selected state are the cards' own (unchanged). No grid found / a target
--  cell taken by a visible native -> nothing moves (old layout) and one BLAST_HEX log line says why.
-- Claude 2026-11-22 job 2311 BLAST_HEX_FRAME (user 18:17 test of 2310: 'Galick Gun da Final Flash gibi altigen olsun ve cercevesi de mor
--  olsun; ayni renk ayar mantigini diger o slota bagli yetenekler icin de yap'). Root cause of the GALICK GUN 'pill': UE4SS.log 18:14
--  'BLAST_HEX fill GalickGun: ' was EMPTY = KameButton is the card's ROOT widget (no slot to stretch); the picture overlay sits in the
--  button's ButtonSlot, which SetContent() creates centred, and Image:SetBrushSize() is not available here (pcall), so the overlay was only
--  as big as the GALICK GUN text and the hex picture was squeezed into that strip. Fix: the button's content slot fills the button (padding
--  0, H/V fill) -> the picture fills the whole hex cell like the native hexes (same for the main card, which was drawn smaller).
--  Frame: a tinted copy of the card's own hex picture behind it, the picture inset by FRAME_X/FRAME_Y -> a hex ring in the beam colour
--  (special_beams.color: Galick purple, Mouth Beam / Gigantic green, SBC gold, Final Flash yellow, Kamehameha / fusion blue). Cell-2 cards
--  only (FRAME_SLOT1=false: the main card keeps its look, as asked); tint() follows the hero / card each refresh (cached).
local M={VERSION=2311,FRAME_X=8,FRAME_Y=7,FRAME_GAIN=1.45,FRAME_SLOT1=false,MINW=120,MAXW=420,MINH=100,MAXH=380,TOG_W=230,TOG_H=46,TOG_GAP=8,TOG_MARGIN=18,MIN_HEX=6}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function fin(v)return type(v)=='number'and v==v and v>-1e7 and v<1e7 end
local function nameOf(w)local ok,n=pcall(function()return w:GetFName():ToString()end);return ok and n or'?'end
local function classOf(w)local ok,n=pcall(function()return w:GetClass():GetFName():ToString()end);return ok and n or'?'end

-- ---------- pure part (mock-tested) ----------
-- natives = {{x,y,w,h,name=,vis=}} top-left boxes in ONE anchor frame. Returns plan {slot1,slot2,settings,rush,dx,dy,...} or nil,why.
function M.compute(natives)
 local hex,all={},{} -- hex = visible hex-sized natives (the lattice), all = + hidden ones (only reported)
 for _,n in ipairs(natives)do
  if fin(n[1])and fin(n[2])and fin(n[3])and fin(n[4])and n[3]>=M.MINW and n[3]<=M.MAXW and n[4]>=M.MINH and n[4]<=M.MAXH then
   all[#all+1]=n;if n.vis~=false then hex[#hex+1]=n end
  end
 end
 if #hex<M.MIN_HEX then return nil,'grid not found ('..#hex..' hex-sized natives)'end
 -- columns: centres within 20 % of a hex width
 local cols={}
 for _,n in ipairs(hex)do
  local cx=n[1]+n[3]/2;local c
  for _,k in ipairs(cols)do if math.abs(k.x-cx)<=n[3]*.2 then c=k;break end end
  if not c then c={x=cx,list={}};cols[#cols+1]=c end
  c.list[#c.list+1]=n
 end
 table.sort(cols,function(a,b)return a.x<b.x end)
 for _,c in ipairs(cols)do table.sort(c.list,function(a,b)return a[2]<b[2]end)end
 -- row pitch: the smallest centre gap inside a column (duplicates at the same spot, e.g. picture + button, are skipped)
 local dy
 for _,c in ipairs(cols)do for i=2,#c.list do local g=c.list[i][2]-c.list[i-1][2];if g>c.list[i][4]*.5 and(not dy or g<dy)then dy=g end end end
 if not dy then return nil,'no row pitch (no column with two hexes)'end
 local dx;for i=2,#cols do local g=cols[i].x-cols[i-1].x;if not dx or g<dx then dx=g end end
 local last=cols[#cols];local T,B=last.list[1],last.list[#last.list]
 local w,h=T[3],T[4]
 local s1={T[1],T[2]-dy,w,h};local s2={B[1],B[2]+dy,w,h}
 -- target cells must be free (visible natives only; a hidden native there is only reported)
 local hidden={}
 for _,s in ipairs({s1,s2})do
  local sx,sy=s[1]+w/2,s[2]+h/2
  for _,n in ipairs(all)do
   if math.abs(n[1]+n[3]/2-sx)<w*.5 and math.abs(n[2]+n[4]/2-sy)<h*.5 then
    if n.vis~=false then return nil,'target cell taken by '..tostring(n.name)end
    hidden[#hidden+1]=tostring(n.name)
   end
  end
 end
 local midY=(T[2]+B[2]+h)/2
 local tx=math.max(T[1],B[1])+w+M.TOG_MARGIN
 return{slot1=s1,slot2=s2,settings={tx,midY-M.TOG_GAP/2-M.TOG_H,M.TOG_W,M.TOG_H},rush={tx,midY+M.TOG_GAP/2,M.TOG_W,M.TOG_H},
  dx=dx,dy=dy,cols=#cols,hex=#hex,column=#last.list,hidden=hidden}
end

-- ---------- runtime ----------
local function slotOf(w)local s;pcall(function()s=w.Slot end);if not valid(s)then pcall(function()s=w:GetPropertyValue('Slot')end)end;return valid(s)and s or nil end
-- top-left box of a canvas child + its anchor point (point anchors only)
function M.box(w)
 local s=slotOf(w);if not s then return end
 local ok,r=pcall(function()
  local an=s:GetAnchors();local p=s:GetPosition();local z=s:GetSize();local al=s:GetAlignment()
  if an.Minimum.X~=an.Maximum.X or an.Minimum.Y~=an.Maximum.Y then return nil end
  return{p.X-al.X*z.X,p.Y-al.Y*z.Y,z.X,z.Y,ax=an.Minimum.X,ay=an.Minimum.Y}
 end)
 if ok and r and fin(r[1])and fin(r[2])and fin(r[3])and fin(r[4])and r[3]>0 and r[4]>0 then return r end
end
local function ours(w)
 local n=nameOf(w);if n:find('^Goku')then return true end
 local ok,p=pcall(function()return w:GetClass():GetFullName()end)
 return ok and type(p)=='string'and(p:find('GokuBeamSpecials',1,true)~=nil or p:find('GokuSkill',1,true)~=nil)
end
-- native hex boxes of the canvas, all in the anchor frame most of them use
function M.natives(canvas)
 local groups,order={},{}
 local n=0;pcall(function()n=canvas:GetChildrenCount()end)
 for i=0,n-1 do
  local c;pcall(function()c=canvas:GetChildAt(i)end)
  if valid(c)and not ours(c)then
   local b=M.box(c)
   if b and b[3]>=M.MINW and b[3]<=M.MAXW and b[4]>=M.MINH and b[4]<=M.MAXH then
    local vis=true;pcall(function()vis=c:IsVisible()==true end)
    b.name=nameOf(c);b.vis=vis
    local k=string.format('%.3f,%.3f',b.ax,b.ay)
    if not groups[k]then groups[k]={ax=b.ax,ay=b.ay};order[#order+1]=k end
    local g=groups[k];g[#g+1]=b
   end
  end
 end
 local best;for _,k in ipairs(order)do if not best or #groups[k]>#best then best=groups[k]end end
 return best or{}
end
local function place(w,r,ax,ay)
 local s=slotOf(w);if not s then return false end
 return pcall(function()
  s:SetMinimum({X=ax,Y=ay});s:SetMaximum({X=ax,Y=ay});s:SetAlignment({X=0,Y=0})
  s:SetPosition({X=r[1],Y=r[2]});s:SetSize({X=r[3],Y=r[4]})
 end)
end
-- the card's button (and every panel between it and the card root) fills the card: the Galick card's button sat in a 46 high strip
-- (the squashed 'pill' of the screenshot); a CanvasPanelSlot is stretched to the full box, box / overlay / button slots fill, a SizeBox
-- loses its overrides. The chain is logged once per card class.
local chainLogged={}
function M.fill(button,tag,log)
 local chain={};local w=button
 -- job 2311: the content (picture overlay) fills the button: KameButton is the card root, its ButtonSlot is the only slot that matters
 local okc,content=pcall(function()return button:GetContent()end)
 if okc and valid(content)then
  local cs=slotOf(content)
  if cs then
   pcall(function()cs:SetHorizontalAlignment(0)end);pcall(function()cs:SetVerticalAlignment(0)end)
   pcall(function()cs:SetPadding({Left=0,Top=0,Right=0,Bottom=0})end)
   chain[#chain+1]='content '..nameOf(content)..'@'..classOf(cs)..'(fill)'
  else chain[#chain+1]='content '..nameOf(content)..'@noslot'end
 else chain[#chain+1]='no content'end
 pcall(function()button:SetBackgroundColor({R=1,G=1,B=1,A=0})end)
 for _=1,8 do
  if not valid(w)then break end
  local s=slotOf(w);if not s then break end
  local cls=classOf(s);chain[#chain+1]=nameOf(w)..'@'..cls
  if cls=='CanvasPanelSlot'then
   pcall(function()s:SetMinimum({X=0,Y=0});s:SetMaximum({X=1,Y=1});s:SetAlignment({X=0,Y=0});s:SetPosition({X=0,Y=0});s:SetSize({X=0,Y=0})end)
  else
   pcall(function()s:SetHorizontalAlignment(0)end);pcall(function()s:SetVerticalAlignment(0)end)
   if cls=='VerticalBoxSlot'or cls=='HorizontalBoxSlot'then pcall(function()s:SetSize({SizeRule=1,Value=1})end)end
   if cls~='ButtonSlot'then pcall(function()s:SetPadding({Left=0,Top=0,Right=0,Bottom=0})end)end
  end
  local p;pcall(function()p=w:GetParent()end)
  if not valid(p)then break end
  local pc=classOf(p)
  if pc=='SizeBox'then pcall(function()p:ClearWidthOverride()end);pcall(function()p:ClearHeightOverride()end);chain[#chain+1]='SizeBox(cleared)'end
  if pc=='ScaleBox'then pcall(function()p:SetStretch(1)end)end
  w=p
 end
 local line='BLAST_HEX fill '..tag..': '..table.concat(chain,' < ')
 if log and not chainLogged[line]then chainLogged[line]=true;log(line)end
 return chain
end
-- ---------- job 2311 frame ring in the beam colour ----------
M.DEFAULT={GalickGun={R=.6,G=.025,B=1},MouthBeam={R=.22,G=1,B=.08},SpecialBeamCannon={R=1,G=.82,B=.15},FinalFlash={R=1,G=.78,B=.025},
 GiganticCannon={R=.22,G=1,B=.08},Kamehameha={R=.15,G=.45,B=1}}
function M.colorOf(mode)
 local sp;pcall(function()sp=require('special_beams')end)
 local c,kind
 if sp then pcall(function()c=sp.color(mode)end);pcall(function()kind=sp.kind(mode)end)end
 if type(c)~='table'or not fin(c.R)then c=M.DEFAULT[kind or'']or M.DEFAULT[mode]or M.DEFAULT.Kamehameha end
 local g=M.FRAME_GAIN
 return{R=c.R*g,G=c.G*g,B=c.B*g,A=1}
end
local function newImage(owner,name)
 local tree;pcall(function()tree=owner:GetPropertyValue('WidgetTree')end)
 local outer=valid(tree)and tree or owner
 return StaticConstructObject(StaticFindObject('/Script/UMG.Image'),outer,FName(name),0,0,false,false,nil)
end
-- row = special_beam_menu extras row {widget, button, image (hex picture inside the card's overlay), label, hex}
function M.frame(row,mode,log)
 if row.frame and valid(row.frame)then return true end
 if not valid(row.image)then return false end
 local ov;pcall(function()ov=row.image:GetParent()end);if not valid(ov)then return false end
 local sp;pcall(function()sp=require('special_beams')end)
 local hexName=row.hex or('T_Hex_'..(mode=='SpecialBeamCannon'and'FinalFlash'or mode))
 local tex;pcall(function()tex=sp.texture(hexName)end)
 local back=newImage(row.widget,'Goku'..mode..'HexFrame');if not valid(back)then return false end
 if tex then pcall(function()back:SetBrushFromTexture(tex,false)end)end
 pcall(function()back:SetVisibility(3)end)
 -- order inside the overlay: frame (back) -> picture (inset) -> label / the rest (bottom centre like before)
 local kids={};local n=0;pcall(function()n=ov:GetChildrenCount()end)
 for i=0,n-1 do local c;pcall(function()c=ov:GetChildAt(i)end);if valid(c)then kids[#kids+1]=c end end
 -- the frame is added first (nothing removed if that fails), then the old children are moved behind it in their order
 local okb,s=pcall(function()return ov:AddChildToOverlay(back)end)
 if not okb or not valid(s)then if log then log('BLAST_HEX frame '..mode..' skipped: '..tostring(s))end;return false end
 pcall(function()s:SetHorizontalAlignment(0);s:SetVerticalAlignment(0)end)
 local imgName=nameOf(row.image)
 for _,c in ipairs(kids)do
  pcall(function()c:RemoveFromParent()end)
  local okc,cs=pcall(function()return ov:AddChildToOverlay(c)end)
  if nameOf(c)==imgName then
   pcall(function()cs:SetHorizontalAlignment(0);cs:SetVerticalAlignment(0);cs:SetPadding({Left=M.FRAME_X,Top=M.FRAME_Y,Right=M.FRAME_X,Bottom=M.FRAME_Y})end)
  else pcall(function()cs:SetHorizontalAlignment(2);cs:SetVerticalAlignment(3)end)end
 end
 row.frame=back;row.frameHex=tex and hexName or nil;row.frameKey=nil
 M.tint({[mode]=row})
 if log then log('BLAST_HEX frame '..mode..' ('..#kids..' overlay children re-ordered, texture '..tostring(row.frameHex)..') (job 2311)')end
 return true
end
-- every refresh (special_beam_menu.refresh): colour by the card's current beam, texture = the card's current hex picture
function M.tint(extras)
 for mode,row in pairs(extras or{})do
  if row.frame and valid(row.frame)then
   local c=M.colorOf(mode);local key=string.format('%.3f,%.3f,%.3f',c.R,c.G,c.B)
   if key~=row.frameKey then pcall(function()row.frame:SetColorAndOpacity(c)end);row.frameKey=key end
   if row.hex and row.hex~=row.frameHex then
    local tex;pcall(function()tex=require('special_beams').texture(row.hex)end)
    if tex and pcall(function()row.frame:SetBrushFromTexture(tex,false)end)then row.frameHex=row.hex end
   end
  end
 end
end
local function fmt(r)return string.format('%.0f,%.0f %.0fx%.0f',r[1],r[2],r[3],r[4])end
M.last=nil
-- canvas: the native grid's canvas (parent of Beam_Ki); primary: our WBP_Primary card; extras: special_beam_menu.widgets()
-- {mode={widget,button,...}}; toggles: main.lua toggle rows (key 'settings' / 'rushMenu' with .button)
function M.apply(canvas,primary,extras,toggles,log)
 log=log or function(s)print('[GokuKameMenu] '..s..'\n')end
 if not valid(canvas)then return false end
 local list=M.natives(canvas) -- our cards / buttons are skipped by name (Goku*) and class path (/Game/GokuBeamSpecials, /Game/GokuSkill*)
 local plan,why=M.compute(list)
 if not plan then M.last={ok=false,why=why};log('BLAST_HEX kept the old layout: '..tostring(why)..' (job 2310)');return false end
 local ax,ay=list.ax,list.ay
 local done={}
 if valid(primary)and place(primary,plan.slot1,ax,ay)then done[#done+1]='primary'
  pcall(function()M.fill(primary:GetPropertyValue('KameButton'),'primary',log)end)
 end
 for mode,row in pairs(extras or{})do
  if valid(row.widget)and place(row.widget,plan.slot2,ax,ay)then done[#done+1]=mode
   pcall(function()M.fill(row.button or row.widget:GetPropertyValue('KameButton'),mode,log)end)
   pcall(function()if row.image then row.image:SetBrushSize({X=plan.slot2[3],Y=plan.slot2[4]})end end)
   pcall(M.frame,row,mode,log) -- job 2311
  end
 end
 for _,t in ipairs(toggles or{})do
  if(t.key=='settings'or t.key=='rushMenu')and valid(t.button)then
   if place(t.button,t.key=='settings'and plan.settings or plan.rush,ax,ay)then done[#done+1]=t.key end
  end
 end
 M.last={ok=true,plan=plan,ax=ax,ay=ay,done=done}
 log(string.format('BLAST_HEX placed (job 2311) anchor=%.2f,%.2f grid=%d hex/%d cols pitch=%.1fx%.1f cell1=%s cell2=%s ayarlar=%s rush=%s moved=%s%s',
  ax,ay,plan.hex,plan.cols,plan.dx or 0,plan.dy,fmt(plan.slot1),fmt(plan.slot2),fmt(plan.settings),fmt(plan.rush),table.concat(done,','),
  #plan.hidden>0 and(' hidden natives under a cell: '..table.concat(plan.hidden,','))or''))
 return true
end
return M
