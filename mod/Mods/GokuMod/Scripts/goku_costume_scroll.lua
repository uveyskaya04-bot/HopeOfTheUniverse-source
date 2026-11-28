-- Claude 2026-11-12 job 1424d COSTUME_SCROLL (user 13:36 / 13:37): every F2 costume menu (Goku / Black wardrobe, Broly, the Vegeta-data
-- heroes Vegeta / Gohan / Trunks / Gogeta / Vegito / Kale / Caulifla / Kefla) shows at most 15 cards at once (5 x 3, Original always
-- first); the mouse wheel scrolls one row, '.' / ',' one page (3 rows); a small "1-15 / 42" line under the grid.
-- Two modes:
--  layout (Goku, Broly): the menu's own prepare binds every card as before; this pass then re-positions the visible cards in reading
--   order (row order of the menu) into the 5 x 3 window and collapses the others. Clicks keep working: cards keep their names.
--  rebind (Vegeta grid, 28 card widgets, more costumes than cards with the XF outfits): goku_xf_menu.view maps card 1..15 onto the
--   window of the form's full costume list (offset = M.offset(key)); cards 16..28 stay hidden; the layout pass then places cards 1..15.
-- Wheel: UE4SS v3.0.1 cannot hook BP functions -> a per-frame Travel.loop (only while a wrapped menu is open) polls
-- PlayerController:WasInputKeyJustPressed(MouseScrollUp / Down), as goku_tempo_wheel.lua does; the time-slow wheel already ignores the
-- wheel while the mouse cursor is shown (every menu shows it). Widgets are created fresh on every open -> a new widget starts at row 0.
-- job 1424e (user 13:42): (1) locked costumes stay in the list with a lock tag + the shop price (goku_costume_lock COST); picking one
-- works as before (shop / locked message). (2) series order: costumes of one series stay together (XENO, SDBH, CRIMSON, TIME BREAKER,
-- PRIDE, VILTRUMITE, GT, DAIMA ... else the first word of the label), groups in order of first appearance, Original always first,
-- inside a group the menu's own order. (3) F2 opens on the row of the worn costume (per hero); last one also in
-- Mods/GokuMod/costume_scroll.txt (<hero>=<costume>, safe if missing).
local M={COLS=5,ROWS=3,GAP=18}
local KEYS={'XENO','SDBH','CRIMSON','TIME BREAKER','PRIDE','VILTRUMITE','DAIMA','SUPERMAN','GOKU2'}
function M.series(label)
 local s=' '..string.upper(tostring(label or''))..' '
 for _,k in ipairs(KEYS)do if s:find(' '..k,1,true)then return k end end
 if s:find(' GT ',1,true)or s:find(' GT$')then return'GT'end
 local w=s:match('^%s*([%w]+)');return w
end
-- order: list of items, label(item) -> string, isOriginal(item) -> bool; returns a new list (stable, grouped by series)
function M.group(items,label,isOriginal)
 local first,rank,out={},{},{}
 for i,it in ipairs(items)do local g=M.series(label(it))or('#'..i);if not first[g]then first[g]=i end;rank[i]=first[g]end
 local idx={};for i=1,#items do idx[i]=i end
 table.sort(idx,function(a,b)
  local oa,ob=isOriginal(items[a]),isOriginal(items[b]);if oa~=ob then return oa end
  if rank[a]~=rank[b]then return rank[a]<rank[b]end;return a<b end)
 for i,k in ipairs(idx)do out[i]=items[k]end;return out
end
local MEMF='Mods/GokuMod/costume_scroll.txt';local mem
local function memLoad()if mem then return mem end;mem={};local f=io.open(MEMF,'r');if f then for l in f:lines()do local k,v=l:match('^(%w+)=(%S+)');if k then mem[k]=v end end;f:close()end;return mem end
local function memSave(k,v)
 if not k or not v then return end;local m=memLoad();if m[k]==v then return end;m[k]=v
 pcall(function()local f=io.open(MEMF,'w');if f then for a,b in pairs(m)do f:write(a..'='..b..'\n')end;f:close()end end)
end
function M.remembered(fam)return memLoad()[tostring(fam)]end
local Travel=require('goku_travel_guard')
local S={} -- key -> {w=,fn=,opts=,off=,total=,orig={},hid={}}
local cur -- the state of the menu that is open now
-- Claude 2026-11-19 job 1570 SCROLL_TRAVEL (scan 19.11d): a map change while an F2 menu is open drops the old world's widget / controller /
--  card handles without reading them (the per-frame wheel poll and the . / , keys used to call valid() on them = stale-handle crash pattern).
Travel.listen(function()cur=nil;for _,s in pairs(S)do s.w=nil;s.pc=nil;s.info=nil;s.tags={};s.hid={};s.orig={}end end)
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function log(s)print('[GokuMod] COSTUME_SCROLL '..tostring(s)..'\n')end
local function canvasOf(w)local ok,c=pcall(function()return w:GetPropertyValue('KameButton'):GetContent()end);if ok and valid(c)then return c end end
local function xy(v)if type(v)=='table'or type(v)=='userdata'then local ok,x,y=pcall(function()return v.X,v.Y end);if ok and type(x)=='number'and type(y)=='number'then return x,y end end end
local function slotPos(c)local ok,x,y=pcall(function()return xy(c.Slot:GetPosition())end);if ok then return x,y end end
local function slotSize(c)local ok,x,y=pcall(function()return xy(c.Slot:GetSize())end);if ok then return x,y end end
local function setPos(c,x,y)return pcall(function()c.Slot:SetPosition({X=x,Y=y})end)end
local function setSize(c,x,y)return pcall(function()c.Slot:SetSize({X=x,Y=y})end)end
local function vis(c)local ok,v=pcall(function()return c:GetVisibility()end);return ok and v or 0 end
local function shown(v)return v~=1 and v~=2 end -- Collapsed / Hidden
function M.offset(key)local s=S[key];return s and(s.off or 0)*M.COLS or 0 end
function M.window()return M.COLS*M.ROWS end
-- cards of the canvas: {name=, card=, caption=}
local function cards(w)
 local c=canvasOf(w);if not c then return{},nil end
 local by,caps={},{}
 for i=0,c:GetChildrenCount()-1 do local ch=c:GetChildAt(i)
  if valid(ch)then local n=ch:GetFName():ToString();local a=n:match('^Form_(%w+)$');local b=n:match('^Caption_(%w+)$')
   if a then by[#by+1]={name=a,card=ch}elseif b then caps[b]=ch end end
 end
 for _,e in ipairs(by)do e.caption=caps[e.name]end
 return by,c
end
-- before the menu's own prepare (and on a wheel step in layout mode): cards this pass collapsed get their visibility back
local function restore(s)
 for name,e in pairs(s.hid or{})do pcall(function()e.card:SetVisibility(e.v)end);if e.caption and valid(e.caption)then pcall(function()e.caption:SetVisibility(e.cv)end)end end
 s.hid={}
end
local function indicator(s,c,x,y,first,last,total)
 if not valid(s.info)then
  s.info=nil
  pcall(function()
   local tb=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),c,FName('CostumeScrollInfo'),0,0,false,false,nil)
   local sl=c:AddChildToCanvas(tb);pcall(function()sl:SetAutoSize(true)end);s.info=tb
  end)
 end
 if not valid(s.info)then return end
 pcall(function()
  if total<=M.window()then s.info:SetVisibility(1);return end
  s.info:SetVisibility(4);setPos(s.info,x,y)
  local rows=math.ceil(total/M.COLS);local r0=(s.off or 0)+1
  s.info:SetText(FText(string.format('%d-%d / %d | tekerlek: kaydir | . , : sayfa',first,last,total)))
 end)
end
-- job 1424e: a locked card (goku_costume_lock.decorate dims it to opacity .35) gets a lock tag on its top edge
-- Claude 2026-11-21 job 2200 COSTUME_PRICES (user screenshot: the 24 pt '[KILITLI] 500 Kristal' tags ran over the next cards): the tag is a
--  small pill 'KILITLI' (Border, 11 pt bold, no price) inside the card's top-left corner; the price + passive are in the hover panel.
M.TAG_TEXT='KILITLI';M.TAG_FONT=11;M.TAG_PAD=4
function M.tagWidth(text)return #tostring(text)*math.ceil(M.TAG_FONT*.72)+2*M.TAG_PAD end -- estimate (bold caps), tests
local function lockTag(s,c,e,x,y,show)
 s.tags=s.tags or{};local tg=s.tags[e.name]
 local op=1;pcall(function()op=e.card:GetRenderOpacity()end)
 local locked=show and type(op)=='number'and op<.5
 if not locked then if tg and valid(tg)then pcall(function()tg:SetVisibility(1)end)end;return end
 if not(tg and valid(tg))then
  pcall(function()
   local bd=StaticConstructObject(StaticFindObject('/Script/UMG.Border'),c,FName('LockTag'..e.name),0,0,false,false,nil)
   pcall(function()bd:SetBrushColor({R=.55,G=.04,B=.03,A=.88});bd:SetPadding({Left=M.TAG_PAD,Top=1,Right=M.TAG_PAD,Bottom=1})end)
   local tb=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),c,FName('LockTagText'..e.name),0,0,false,false,nil)
   pcall(function()local f=tb:GetPropertyValue('Font');f.Size=M.TAG_FONT;f.TypefaceFontName=FName('Bold');tb:SetFont(f)end)
   pcall(function()tb:SetColorAndOpacity({SpecifiedColor={R=1,G=.92,B=.9,A=1},ColorUseRule=0})end)
   pcall(function()tb:SetText(FText(M.TAG_TEXT))end);bd:SetContent(tb)
   local sl=c:AddChildToCanvas(bd);pcall(function()sl:SetAutoSize(true)end);pcall(function()sl:SetZOrder(40)end);tg=bd
  end)
  if not(tg and valid(tg))then return end;s.tags[e.name]=tg
 end
 pcall(function()tg:SetVisibility(3);setPos(tg,x+4,y+4)end)
end
-- job 2200: the caption (costume name) sits centred under its card in a box one column wide (card + gap - 4), wrapping to 2 lines,
--  so long names ('SUPERMAN BLACK PELERINSIZ') no longer run into the neighbour column.
M.CAP_H=40
local function fitCaption(cap,x,y,cw,capW)
 pcall(function()local sl=cap.Slot;pcall(function()sl:SetAutoSize(false)end);sl:SetAlignment({X=.5,Y=0});sl:SetSize({X=capW,Y=M.CAP_H});sl:SetPosition({X=x+cw/2,Y=y})end)
 pcall(function()cap:SetAutoWrapText(true)end);pcall(function()cap:SetJustification(1)end)
end
-- pure grid math (tests): card size W x H, caption gap below the card (design px, <0 = none), top y0 -> placement numbers
function M.grid(W,H,capGap,y0,hasCap)
 local dy=hasCap and math.max(2,capGap or 0)or 0
 local capAllow=hasCap and(dy+M.CAP_H)or 0
 local avail=1080-y0-70+M.GAP
 local k=math.min(1,(1880-(M.COLS-1)*M.GAP)/(M.COLS*W),(avail/M.ROWS-M.GAP-capAllow)/H)
 local cw,ch=math.floor(W*k),math.floor(H*k)
 local rowH=ch+M.GAP+capAllow
 local x0=math.floor((1920-(M.COLS*cw+(M.COLS-1)*M.GAP))/2)
 return{k=k,cw=cw,ch=ch,rowH=rowH,x0=x0,dy=dy,capW=cw+M.GAP-4,capH=M.CAP_H}
end
local function layout(s)
 local w=s.w;local list,c=cards(w);if not c then return end
 s.orig=s.orig or{}
 for _,e in ipairs(list)do if not s.orig[e.name]then
  local x,y=slotPos(e.card);local W,H=slotSize(e.card);local o={x=x,y=y,W=W,H=H}
  if e.caption then local cx,cy=slotPos(e.caption);o.cx,o.cy=cx,cy end
  s.orig[e.name]=o end end
 local order={};local rows=s.opts.order;if type(rows)=='function'then rows=rows()end
 for i,r in ipairs(rows or{})do if type(r)=='table'and r.name then order[r.name]=i end end
 local cand={}
 for _,e in ipairs(list)do if shown(vis(e.card))then cand[#cand+1]=e end end
 table.sort(cand,function(a,b)
  local ia,ib=order[a.name],order[b.name]
  if ia and ib and ia~=ib then return ia<ib end
  if ia~=ib then return ia~=nil end
  local oa,ob=s.orig[a.name]or{},s.orig[b.name]or{}
  if(oa.y or 0)~=(ob.y or 0)then return(oa.y or 0)<(ob.y or 0)end
  return(oa.x or 0)<(ob.x or 0)
 end)
 if not s.opts.rebind then -- job 1424e: series groups (the rebind list is grouped by goku_xf_menu itself)
  local lab=s.opts.label or function(n)return n end
  cand=M.group(cand,function(e)return lab(e.name)end,function(e)return e.name=='Original'end)
 end
 if s.fresh and not s.opts.rebind then s.fresh=false -- job 1424e: open on the row of the worn costume
  local want=s.want;if want then for i,e in ipairs(cand)do if e.name==want then s.off=math.max(0,(i-1)//M.COLS-1);break end end end
 end
 local N=M.window();local total=s.opts.rebind and(s.total or #cand)or #cand
 local maxOff=math.max(0,math.ceil(total/M.COLS)-M.ROWS);if(s.off or 0)>maxOff then s.off=maxOff end;if(s.off or 0)<0 then s.off=0 end
 local skip=s.opts.rebind and 0 or s.off*M.COLS
 -- card size: the menu's own (largest visible), shrunk only if 5 x 3 would leave the 1920 x 1080 canvas
 local W,H,y0=0,0,nil
 for _,e in ipairs(cand)do local o=s.orig[e.name]or{};local w2,h2=slotSize(e.card);w2=w2 or o.W or 200;h2=h2 or o.H or 228;if w2>W then W=w2 end;if h2>H then H=h2 end;if o.y and(not y0 or o.y<y0)then y0=o.y end end
 if W<=0 then W,H=200,228 end;y0=math.max(90,math.min(y0 or 150,200))
 local capGap,hasCap=0,false;for _,e in ipairs(cand)do local o=s.orig[e.name]or{};if e.caption then hasCap=true end;if e.caption and o.cy and o.y and o.H then capGap=math.max(capGap,o.cy-(o.y+o.H))+0 end end
 local G=M.grid(W,H,capGap,y0,hasCap);local k,cw,ch,rowH,x0=G.k,G.cw,G.ch,G.rowH,G.x0 -- job 2200: caption room counted, no overlap
 s.hid={}
 for i,e in ipairs(cand)do
  local j=i-skip
  if j>=1 and j<=N then
   local col,row=(j-1)%M.COLS,(j-1)//M.COLS;local x,y=x0+col*(cw+M.GAP),y0+row*rowH
   setPos(e.card,x,y);if k<1 or s.opts.resize then setSize(e.card,cw,ch)end
   lockTag(s,c,e,x,y,true)
   if e.caption then fitCaption(e.caption,x,y+ch+G.dy,cw,G.capW)end -- job 2200: centred, one column wide, wraps
  else
   s.hid[e.name]={card=e.card,v=vis(e.card),caption=e.caption,cv=e.caption and vis(e.caption)or 0}
   pcall(function()e.card:SetVisibility(1)end);if e.caption then pcall(function()e.caption:SetVisibility(1)end)end
   lockTag(s,c,e,0,0,false)
  end
 end
 local first=s.off*M.COLS+1;local last=math.min(total,s.off*M.COLS+N)
 indicator(s,c,x0,y0+M.ROWS*rowH+2,first,last,total)
 if not s.logged then s.logged=true;log(string.format('%s cards=%d total=%d card=%dx%d k=%.2f',s.key,#cand,total,cw,ch,k))end
end
-- per-frame wheel poll while the open menu's widget lives
local KU,KD
local function poll()
 local s=cur;if not s or not valid(s.w)then cur=nil;return true end
 local inv=false;pcall(function()inv=s.w:IsInViewport()==true end)
 if inv then s.seen=true elseif s.seen then cur=nil;return true end
 if not inv then return false end
 local pc=s.pc;if not valid(pc)then pcall(function()pc=require('UEHelpers').GetPlayerController()end);s.pc=pc end
 if not valid(pc)then return false end
 if not KU then KU={KeyName=FName('MouseScrollUp')};KD={KeyName=FName('MouseScrollDown')}end
 local up,dn=false,false
 local ok=pcall(function()up=pc:WasInputKeyJustPressed(KU)==true;dn=pc:WasInputKeyJustPressed(KD)==true end)
 if not ok then if not M.wheelFailed then M.wheelFailed=true;log('WasInputKeyJustPressed failed - wheel off, . / , still page')end;return true end
 if up~=dn then M.scroll(up and-1 or 1)end
 return false
end
local polling=false
local function startPoll()
 if polling or M.wheelFailed then return end;polling=true
 Travel.loop(1,function()local ok,stop=pcall(poll);if not ok or stop then polling=false;return true end;return false end,'costume_scroll')
end
local function refresh(s)
 if s.opts.rebind then s.refreshing=true;local ok,e=pcall(s.run,s.w,s.pc);s.refreshing=false;if not ok then log('refresh '..tostring(e))end
 else restore(s);local ok,e=pcall(layout,s);if not ok then log('layout '..tostring(e))end end
end
-- rows: +1 down, -1 up
function M.scroll(d)
 local s=cur;if not s or not valid(s.w)then return false end
 local inv=false;pcall(function()inv=s.w:IsInViewport()==true end);if not inv then return false end
 if s.opts.skip and s.opts.skip()then return false end
 local before=s.off or 0;s.off=before+d
 local total=s.opts.rebind and(s.total or 0)or nil
 if total then local maxOff=math.max(0,math.ceil(total/M.COLS)-M.ROWS);if s.off>maxOff then s.off=maxOff end end
 if s.off<0 then s.off=0 end
 if s.off==before and total then return false end
 refresh(s);return true
end
function M.page(d)return M.scroll(d*M.ROWS)end
-- the rebind menu tells the pass how long its list is (called from its prepare, before the layout)
function M.setTotal(key,n)local s=S[key];if s then s.total=n end end
function M.isRefresh(key)local s=S[key];return s and s.refreshing==true end
-- wrap a form_radial prepare(w,pc): opts {order=rows | function, rebind=bool, skip=function()->bool, resize=bool}
function M.wrap(key,fn,opts)
 local s=S[key]or{key=key,off=0};S[key]=s;s.opts=opts or{}
 local function run(w,pc)
  if s.w~=w then s.w=w;s.off=0;s.orig={};s.hid={};s.info=nil;s.tags={};s.seen=false;s.total=nil
   -- job 1424e: the worn costume (else the last remembered one) decides the first row
   local fam;pcall(function()fam=s.opts.family and s.opts.family()end);fam=fam or key
   local want;pcall(function()want=s.opts.current and s.opts.current()end)
   if want and want~='Original'then memSave(fam,want)elseif not want then want=M.remembered(fam)end
   s.want=want;s.fresh=true
   if s.opts.rebind and want and s.opts.locate then local ok,i=pcall(s.opts.locate,want);if ok and tonumber(i)then s.off=math.max(0,(i-1)//M.COLS-1)end;s.fresh=false end
  end
  if pc then s.pc=pc end
  restore(s)
  local used=s.off
  fn(w,pc)
  if s.opts.skip and s.opts.skip()then return end
  local ok,e=pcall(layout,s);if not ok then log(key..' layout '..tostring(e))end
  if s.opts.rebind and s.off~=used then restore(s);fn(w,pc);ok,e=pcall(layout,s);if not ok then log(key..' layout2 '..tostring(e))end end -- the list was shorter than the wanted row
  cur=s;startPoll()
 end
 s.run=run
 return run
end
local bound=false
function M.bindKeys()
 if bound or type(RegisterKeyBind)~='function'or type(Key)~='table'then return end;bound=true
 local function q(f)if Travel.queue then Travel.queue(f,'costume_scroll_key')else f()end end
 pcall(RegisterKeyBind,Key.OEM_PERIOD,function()q(function()pcall(M.page,1)end)end)
 pcall(RegisterKeyBind,Key.OEM_COMMA,function()q(function()pcall(M.page,-1)end)end)
end
M.bindKeys()
return M
