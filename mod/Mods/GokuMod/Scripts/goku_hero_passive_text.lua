-- Claude 2026-11-07 job 1396 HERO_PASSIVE_TEXT (user 22:02 'her karakter icin estetigi bozmayacak sekilde karakter menusune o karakterin
-- pasifini yaz'): the F3 character menu (WBP_DBCharacters2, main.lua characterMenu) gets one small, muted text block under every shown
-- hero card (under the name caption): that hero's passive in 1-3 short lines. Runtime TextBlocks in the same canvas (no pak change),
-- not hit-testable (hover / click on the cards unchanged), font = the caption font at a smaller size, width = the card spacing.
-- Every number comes from the live data at menu open, nothing is copied here:
--   Goku      goku_form_passives GOKU_DODGE (flat UI dodge, not the UI forms) + GOKU_STEP (speed per form step)
--   Vegeta    hero base (goku_hero_base_power via the VegetaBase row's heroBase) + Ultra Ego UE_PER_PCT
--   Gohan     hero base (VegetaGohanBase row) + goku_power_extras Beast attack speed (beastRate at 0 health)
--   Trunks    goku_power_extras critChance over the enabled Trunks forms (Base .. strongest)
--   Broly     goku_form_passives Broly ladder (STEP, strongest reduction) + goku_broly_growth (max factor, time to reach it)
--   Kale      goku_form_passives orders.Kale;  Caulifla: speed ladder;  Kefla: fusion base (VegetaKeflaBase row) + orders.Kefla
--   Gogeta / Vegito  fusion base (their Base rows) + goku_power_extras fusionFactor (per minute, cap)
-- A hero without a passive gets no text. Costume passives (per costume) are not listed here. Text is Turkish ASCII like the rest of the
-- mod; with DIL = ENGLISH the global FText wrapper of goku_lang.lua translates each line (templates added by job 1396 in all 3 copies).
local M={VERSION=1396,FONT=10,GAP=38,LINE=14,MAXW=196,MINW=120,PAD=6,
 COLOR={R=.80,G=.84,B=.92,A=.86},SHADOW={R=0,G=0,B=0,A=.9},
 CRIT_X=2} -- goku_power_extras doubles the hit (health loss x2) on a Trunks crit
local function valid(o)if type(o)~='userdata'and type(o)~='table'then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function mod(name)local m=package.loaded[name];if type(m)=='table'then return m end;local ok,r=pcall(require,name);if ok and type(r)=='table'then return r end end
local function pct(v)return string.format('%d',math.floor(v*100+.5))end
local function int(v)return string.format('%.0f',v)end
-- multiplier text: 1.5 -> '1.5', 5000 -> '5000', 5e7 -> '50 milyon', 2e9 -> '2 milyar'
function M.num(v)
 if not finite(v)then return'?'end
 if v>=1e9 and v<1e15 and v%1e9==0 then return int(v/1e9)..' milyar'end
 if v>=1e6 and v<1e12 and v%1e6==0 then return int(v/1e6)..' milyon'end
 if v==math.floor(v)and v<1e15 then return int(v)end
 local s=string.format('%.3f',v):gsub('0+$',''):gsub('%.$','');return s
end
local function rowOf(forms,name)for _,r in ipairs(forms or{})do if r.name==name then return r end end end
local function on(r)return r~=nil and not r.disabled end
local function anyOn(forms,set)for _,r in ipairs(forms or{})do if set[r.name]and not r.disabled then return true end end;return false end
local function heroBase(forms,name,hero)
 local r=rowOf(forms,name);if not on(r)then return nil end
 local b=tonumber(r.heroBase)
 if not b then local ok,P=pcall(dofile,'Mods/GokuMod/Scripts/goku_hero_base_power.lua');if ok and type(P)=='table'and type(P.base)=='table'then b=tonumber(P.base[hero])end end
 if finite(b)and b>0 and b~=1 then return b end
end
local function fusionBase(forms,name)local r=rowOf(forms,name);if on(r)and finite(r.multiplier)and r.multiplier>1 then return r.multiplier end end
local function ladder(order,key)
 if type(order)~='table'or #order==0 then return nil end
 local mx=0;for _,e in ipairs(order)do local v=tonumber(e[key]);if v and v>mx then mx=v end end
 return mx
end
local function drLines(FP,order,out)
 local mx=ladder(order,'reduction');if not(mx and mx>0 and finite(FP.STEP))then return end
 out[#out+1]='Hasar azaltma (max %'..pct(mx)..')'
 out[#out+1]='Form basina +%'..pct(FP.STEP)
end
-- pure: hero -> list of short Turkish lines (nil = no passive). forms = main.lua Forms (effective multipliers), familyOf = main.lua's.
function M.lines(forms,familyOf)
 local FP,PE,BG=mod('goku_form_passives'),mod('goku_power_extras'),mod('goku_broly_growth')
 local L={}
 local function add(hero,t)if #t>0 then L[hero]=t end end
 -- Goku
 do local t={}
  if FP and FP.GOKU_FORMS then
   local dodge=0;for _,r in ipairs(forms or{})do if FP.GOKU_FORMS[r.name]and not r.disabled and FP.gokuDodge then local d=FP.gokuDodge(r.name);if d>dodge then dodge=d end end end
   if dodge>0 then t[#t+1]='%'..pct(dodge)..' UI kacisi'end
   if finite(FP.GOKU_STEP)and FP.GOKU_STEP>0 and type(FP.gokuOrder)=='table'and #FP.gokuOrder>1 then t[#t+1]='Hiz: form basina +%'..pct(FP.GOKU_STEP)end
  end
  add('Goku',t)
 end
 -- Vegeta
 do local t={}
  local b=heroBase(forms,'VegetaBase','Vegeta');if b then t[#t+1]='Taban guc x'..M.num(b)end
  if FP and type(FP.ULTRA_EGO)=='table'and finite(FP.UE_PER_PCT)and FP.UE_PER_PCT>0 and anyOn(forms,FP.ULTRA_EGO)then t[#t+1]='Ultra Ego: +%'..pct(FP.UE_PER_PCT)..' hasar';t[#t+1]='(her %1 eksik can icin)'end
  add('Vegeta',t)
 end
 -- Gohan
 do local t={}
  local b=heroBase(forms,'VegetaGohanBase','Gohan');if b then t[#t+1]='Taban guc x'..M.num(b)end
  if PE and type(PE.BEAST)=='table'and PE.beastRate and anyOn(forms,PE.BEAST)then local mx=PE.beastRate(0,1)-1;if finite(mx)and mx>0 then t[#t+1]='Beast: saldiri hizi';t[#t+1]='(dusuk canda max +%'..pct(mx)..')'end end
  add('Gohan',t)
 end
 -- Trunks
 do local t={}
  if PE and PE.critChance and familyOf then
   local lo,hi
   for _,r in ipairs(forms or{})do
    local ok,f=pcall(familyOf,r.name)
    if ok and f=='Trunks'and not r.disabled then local c=PE.critChance(r.name);if finite(c)then lo=math.min(lo or c,c);hi=math.max(hi or c,c)end end
   end
   if hi and hi>0 then
    t[#t+1]=(pct(lo)==pct(hi))and('Kritik sans %'..pct(hi))or('Kritik sans %'..pct(lo)..'-%'..pct(hi))
    t[#t+1]='Yakin dovus, x'..M.CRIT_X..' hasar'
   end
  end
  add('Trunks',t)
 end
 -- Broly
 do local t={}
  if FP then drLines(FP,FP.order,t)end
  if BG and BG.new then
   local best=1
   for _,r in ipairs(forms or{})do
    if type(r.name)=='string'and r.name:find('^Broly')and r.name~='BrolyIkari'and not r.disabled then
     local ok,f=pcall(function()local s=BG.new();s:select(r.name);s.elapsed=1e9;return s:factor()end)
     if ok and finite(f)and f>best then best=f end
    end
   end
   if best>1 then
    -- time to reach the cap (factor depends only on elapsed): binary search on a fresh state
    local probe;for _,r in ipairs(forms or{})do if type(r.name)=='string'and r.name:find('^Broly')and r.name~='BrolyIkari'and not r.disabled then local ok,f=pcall(function()local s=BG.new();s:select(r.name);s.elapsed=1e9;return s:factor()end);if ok and f==best then probe=r.name;break end end end
    local lo,hi=0,1e7
    for _=1,60 do local mid=(lo+hi)/2;local ok,f=pcall(function()local s=BG.new();s:select(probe);s.elapsed=mid;return s:factor()end);if ok and f>=best-1e-9 then hi=mid else lo=mid end end
    local minutes=math.max(1,math.floor(hi/60+.5))
    t[#t+1]='Zamanla x'..M.num(best)..' guc ('..int(minutes)..' dk)'
   end
  end
  add('Broly',t)
 end
 -- Kale / Kefla (damage reduction ladders), Kefla fusion base
 do local t={};if FP and type(FP.orders)=='table'then drLines(FP,FP.orders.Kale,t)end;add('Kale',t)end
 do local t={}
  local b=fusionBase(forms,'VegetaKeflaBase');if b then t[#t+1]='Taban guc x'..M.num(b)end -- fusion base
  if FP and type(FP.orders)=='table'then drLines(FP,FP.orders.Kefla,t)end
  add('Kefla',t)
 end
 -- Caulifla (speed ladder)
 do local t={}
  if FP and type(FP.speedOrder)=='table'and finite(FP.STEP)then
   local mx=0;for _,e in ipairs(FP.speedOrder)do if type(e.name)=='string'and e.name:find('^VegetaCaulifla')and tonumber(e.speed)and e.speed>mx then mx=e.speed end end
   if mx>0 then t[#t+1]='Hiz bonusu (max %'..pct(mx)..')';t[#t+1]='Form basina +%'..pct(FP.STEP)end
  end
  add('Caulifla',t)
 end
 -- Gogeta / Vegito (fusion base + power per minute fused)
 for _,h in ipairs({{'Gogeta','VegetaGogetaBase'},{'Vegito','VegetaVegitoBase'}})do
  local t={}
  local b=fusionBase(forms,h[2]);if b then t[#t+1]='Taban guc x'..M.num(b)end -- fusion base (data row)
  if PE and PE.fusionFactor then local per,cap=PE.fusionFactor(1)-1,PE.fusionFactor(1e9)-1;if finite(per)and per>0 and finite(cap)then t[#t+1]='Guc: dakikada +%'..pct(per);t[#t+1]='(max +%'..pct(cap)..')'end end
  add(h[1],t)
 end
 -- job 1397 HERO_PASSIVES2 (+1398/1399): the new hero passives with their own titles (goku_hero_core.cardLines, switched-off ones hidden)
 do local HC=mod('goku_hero_core');if HC and HC.cardLines then local ok,x=pcall(HC.cardLines);if ok and type(x)=='table'then for hero,ls in pairs(x)do L[hero]=L[hero]or{};for _,s in ipairs(ls)do table.insert(L[hero],s)end end end end end
 return L
end
-- CLAUDE 3009 F3_TWO_ROWS: at most M.MAXL lines under a card, the rest as '+N pasif' (the full list stays on GAMEPLAY > PASSIVES)
M.MAXL=3
function M.text(lines)if type(lines)~='table'or #lines==0 then return nil end
 if #lines<=M.MAXL then return table.concat(lines,'\n')end
 local t={};for i=1,M.MAXL do t[i]=lines[i]end;t[#t+1]='+'..(#lines-M.MAXL)..' pasif';return table.concat(t,'\n')end

-- layout (pure, unit tested): cards = {{name=,x=,y=,w=,h=}}; returns {name -> {x,y,w,h}}
function M.layout(cards,lines)
 local xs={};for _,c in ipairs(cards)do xs[#xs+1]=c.x end;table.sort(xs)
 local step -- CLAUDE 3009: spacing measured inside a row only (two F3 rows sit at different Y)
 for _,a in ipairs(cards)do for _,b in ipairs(cards)do if a~=b and math.abs(a.y-b.y)<1 then local d=math.abs(a.x-b.x);if d>1 and(not step or d<step)then step=d end end end end
 local w=M.MAXW;if step then w=math.min(w,step-M.PAD)end;w=math.max(M.MINW,w)
 local out={}
 for _,c in ipairs(cards)do local n=lines[c.name]and #lines[c.name]or 0
  if n>M.MAXL then n=M.MAXL+1 end -- CLAUDE 3009
  if n>0 then out[c.name]={x=c.x+c.w/2-w/2,y=c.y+c.h+M.GAP,w=w,h=M.LINE*(n+2)}end
 end
 return out,step,w
end

-- CLAUDE 3012: F3 hover panel texts for hero card `name` (nil = no cache yet: the default panel)
M.TITLES={Black='GOKU BLACK'}
function M.hover(name)local c=M.cache;if type(c)~='table'then return nil end
 local b={};for _,s in ipairs(c[name]or{})do b[#b+1]='- '..s end;if #b==0 then b[1]='Pasif yok'end
 return{title=(M.TITLES[name]or tostring(name):upper())..' - PASIFLER',body=b,alert={}}end
local logged=false
-- called from the F3 character wheel's prepare (main.lua, job 1396), after the cards are built and laid out
function M.decorate(w,forms,familyOf,log)
 log=type(log)=='function'and log or function()end
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local tree=w:GetPropertyValue('WidgetTree')
 assert(valid(canvas),'character canvas missing')
 local cards,font,have={},nil,{}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if valid(c)then
   local n=c:GetFName():ToString();have[n]=true
   local who=n:match('^Form_(%w+)$')
   if who then
    local vis=0;pcall(function()vis=c:GetVisibility()end)
    if vis~=1 and vis~=2 then
     local ok,p,z=pcall(function()local s=c:GetPropertyValue('Slot');return s:GetPosition(),s:GetSize()end)
     if ok and p and z then cards[#cards+1]={name=who,x=p.X,y=p.Y,w=z.X,h=z.Y}end
    end
   end
   if not font and(n:find('^Caption_')or n:find('Label$'))then pcall(function()if c:GetClass():GetFName():ToString()=='TextBlock'then font=c:GetPropertyValue('Font')end end)end
  end
 end
 local lines=M.lines(forms,familyOf)
 -- CLAUDE 3012 F3_HOVER_PASSIVES (user 27.11 16:26: 'pasifleri ucuncu gorseldeki gibi yapalim'): no text under the cards any more; the
 --  lines are kept for M.hover = the F3 hover panel (form_radial hoverInfo: '<HERO> - PASIFLER', every passive as '- line', centered under the cards)
 M.cache=lines;if not logged then logged=true;local n=0;for _ in pairs(lines)do n=n+1 end;log('HERO_PASSIVE_TEXT hover panel: '..n..' heroes')end
 do return{}end
 local rects,step,width=M.layout(cards,lines)
 local cls=StaticFindObject('/Script/UMG.TextBlock');assert(valid(cls),'TextBlock class missing')
 local made={}
 for _,c in ipairs(cards)do
  local r=rects[c.name];local text=M.text(lines[c.name])
  if r and text and not have['HeroPassive_'..c.name]then
   local ok,why=pcall(function()
    local tb=StaticConstructObject(cls,tree,FName('HeroPassive_'..c.name),0,0,false,false,nil);assert(valid(tb),'TextBlock create failed')
    local fo=tb:GetPropertyValue('Font')
    if font then fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName end
    fo.Size=M.FONT;tb:SetFont(fo)
    tb:SetText(FText(text)) -- goku_lang wraps FText: EN lines when DIL = ENGLISH
    tb:SetJustification(1)
    tb:SetColorAndOpacity({SpecifiedColor=M.COLOR,ColorUseRule=0})
    pcall(function()tb:SetShadowOffset({X=1,Y=1});tb:SetShadowColorAndOpacity(M.SHADOW)end)
    if not pcall(function()tb:SetAutoWrapText(true)end)then pcall(function()tb:SetPropertyValue('AutoWrapText',true)end)end
    tb:SetVisibility(3) -- HitTestInvisible: the card buttons keep hover / click
    local s=canvas:AddChildToCanvas(tb);s:SetPosition({X=r.x,Y=r.y});s:SetSize({X=r.w,Y=r.h});pcall(function()s:SetZOrder(6)end)
   end)
   if ok then made[#made+1]=c.name else log('HERO_PASSIVE_TEXT '..c.name..': '..tostring(why))end
  end
 end
 if not logged then logged=true;log('HERO_PASSIVE_TEXT '..#made..' cards ('..table.concat(made,',')..') width='..tostring(width)..' step='..tostring(step)..' font='..M.FONT..(font and''or' (default font)'))end
 return made
end
return M
