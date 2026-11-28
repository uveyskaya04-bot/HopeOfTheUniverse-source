local Travel=require('goku_travel_guard')
-- Claude 2026-11-07 job 1378 ERRFIX (log 06.11 23:52:52 '[GokuTravel] HATA form_radial: attempt to call a boolean value'): the message
--  has no file:line, so the boolean was called from C (pcall / tostring of an error value / the travel guard), not on a Lua line of this
--  file. The wheels' game-thread callbacks now: only functions go to Travel.queue / Travel.loop, error values become text without
--  calling their own __tostring outside pcall, the option callbacks (enabled / prepare / unlocks / choose / log) are normalised in
--  M.new, and the InGameMenuWidget scan checks each (possibly stale, job 1359) widget in pcall.
local function callable(f)if type(f)=='function'then return true end;local mt=(type(f)=='table'or type(f)=='userdata')and getmetatable(f);return type(mt)=='table'and type(rawget(mt,'__call'))=='function'end
local function str(v)if type(v)=='string'then return v end;local ok,s=pcall(tostring,v);if ok and type(s)=='string'then return s end;return'<'..type(v)..' error value>'end
local function ExecuteInGameThread(cb)if not callable(cb)then error('form_radial queue: callback is '..type(cb),2)end;return Travel.queue(cb)end
local function LoopAsync(ms,cb)if not callable(cb)then error('form_radial loop: callback is '..type(cb),2)end;return Travel.loop(ms,cb)end
-- Owned portrait wheel. F1 opens; click a portrait (or F1 again) to choose.
local M={}
local focused,routerBound
local keyRoutes={}
local function valid(o) return o and o:IsValid() end
-- Costume portraits are (re)bound at runtime: the design-time Image brushes
-- cooked into WBP_GokuCostumesClean render empty in game, so each open finds
-- the Form_<name> button and puts the cooked portrait texture on it directly.
local costumePortraits={
    -- Viltrumite and ViltrumiteUISign pictures swapped on user request (2026-10-17).
    OmniMan='T_Costume_OmniMan',Suit='T_Costume_Suit',Viltrumite='T_Costume_ViltrumiteUI',
    GrandPriest='T_Costume_GrandPriest',ViltrumiteUI='T_Costume_ViltrumiteUI',ViltrumiteUISign='T_Costume_Viltrumite'}
local portraitFolder='/Game/GokuWardrobe/UI/Portraits/'
local portraitBox={X=150,Y=170}
-- Claude 2026-11-18 job 1534b RING_RESPACE (SSB4 removal): a wheel opened with respaceRemoved=true and no static goku_form_gaps entry
--  re-spaces the ring of a removed card at open time: ring = cards at the removed card's distance from the card centroid; only if that
--  ring is evenly spaced (else nothing moves, one log line). The remaining cards keep their order, the top card stays, captions follow.
local respaceLogged={}
local function respace(canvas,removed,log,key,ignore) -- job 1539: ignore = cards already handled by goku_form_gaps_1519 (hidden + placed)
    local cards,caps={},{}
    for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i)
        if c and c:IsValid()then local short=c:GetFullName():match('%.([%w_]+)$');local s=c:GetPropertyValue('Slot')
            if short and s and s:IsValid()and not(ignore and ignore[short])then local p=s:GetPosition()
                local fn=short:match('^Form_(.+)$');if fn then cards[fn]={slot=s,x=p.X,y=p.Y}end
                local cn=short:match('^Caption_(.+)$');if cn then caps[cn]={slot=s,x=p.X,y=p.Y}end end end end
    local n,cx,cy=0,0,0;for _,c in pairs(cards)do n=n+1;cx=cx+c.x;cy=cy+c.y end;if n<4 then return'no cards'end;cx,cy=cx/n,cy/n
    local done={}
    for rname in pairs(removed)do local R=cards[rname]
        if R then local rr=math.sqrt((R.x-cx)^2+(R.y-cy)^2);local ring={}
            for name,c in pairs(cards)do local d=math.sqrt((c.x-cx)^2+(c.y-cy)^2);if math.abs(d-rr)<=math.max(25,rr*.08)then ring[#ring+1]={name=name,c=c,a=math.atan(c.y-cy,c.x-cx),r=d}end end
            table.sort(ring,function(a,b)return a.a<b.a end)
            local m=#ring;local even=m>=4 and rr>50
            if even then local step=2*math.pi/m;for i=1,m do local nx=ring[i%m+1];local g=(nx.a-ring[i].a)%(2*math.pi);if math.abs(g-step)>step*.35 then even=false end end end
            if not even then done[#done+1]=rname..': ring not even ('..m..' cards), unchanged'
            else
                local keep={};for _,e in ipairs(ring)do if not removed[e.name]then keep[#keep+1]=e end end
                local top,ti=nil,1;for i,e in ipairs(keep)do local da=math.abs(((e.a+math.pi/2)+math.pi)%(2*math.pi)-math.pi);if not top or da<top then top,ti=da,i end end
                local k=#keep;local a0=keep[ti].a
                for j=0,k-1 do local e=keep[(ti-1+j)%k+1];local a=a0+j*2*math.pi/k
                    local x,y=cx+math.cos(a)*e.r,cy+math.sin(a)*e.r;local dx,dy=x-e.c.x,y-e.c.y
                    e.c.slot:SetPosition({X=x,Y=y});local cp=caps[e.name];if cp then cp.slot:SetPosition({X=cp.x+dx,Y=cp.y+dy})end
                end
                done[#done+1]=rname..': ring of '..m..' -> '..k..' cards re-spaced'
            end
        end
    end
    local msg=table.concat(done,'; ');if not respaceLogged[key..msg]then respaceLogged[key..msg]=true;log('RADIAL_RESPACE '..key..' '..(msg~=''and msg or'no removed card on this wheel'))end
    return msg
end
-- Claude 2026-11-18 job 1544 SORT_BY_POWER (options.sortByPower, Broly wheel): the visible cards are put on the card places in power
--  order (smallest multiplier on the place of the first visible card in data order, ...); captions move with their card. Pure on slots.
local function sortCards(canvas,forms,names,log,key)
    local cards,caps={},{}
    for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i)
        if c and c:IsValid()then local short=c:GetFullName():match('%.([%w_]+)$');local s=c:GetPropertyValue('Slot')
            local vis=1;pcall(function()vis=c:GetVisibility()end)
            if short and s and s:IsValid()and vis~=1 then local p=s:GetPosition()
                local fn=short:match('^Form_(.+)$');if fn and names[fn]then cards[#cards+1]={name=fn,i=names[fn],slot=s,x=p.X,y=p.Y}end
                local cn=short:match('^Caption_(.+)$');if cn then caps[cn]={slot=s,x=p.X,y=p.Y}end end end end
    if #cards<2 then return'few cards'end
    local places={};for k,c in ipairs(cards)do places[k]=c end
    table.sort(places,function(a,b)return a.i<b.i end)
    local order={};for k,c in ipairs(cards)do order[k]=c end
    table.sort(order,function(a,b)local ma,mb=tonumber(forms[a.i].multiplier)or 0,tonumber(forms[b.i].multiplier)or 0;if ma~=mb then return ma<mb end;return a.i<b.i end)
    local moved=0
    for k,c in ipairs(order)do local p=places[k]
        if p.name~=c.name then moved=moved+1;local dx,dy=p.x-c.x,p.y-c.y;c.slot:SetPosition({X=p.x,Y=p.y});local cp=caps[c.name];if cp then cp.slot:SetPosition({X=cp.x+dx,Y=cp.y+dy})end end
    end
    if moved>0 then log('RADIAL_SORT '..tostring(key)..': '..moved..' cards moved to power order')end
    return moved
end
M._sortCards=sortCards -- job 1544 tests
-- Claude 2026-11-19 job 1610 CANON_WHEEL (user: 'non cannon secenegine gore tekerlegi yenilemek yerine secenege gore menu olsun'): two
--  layouts per hero wheel instead of hiding cards in place. NON CANON FORMS ACIK = the full wheel exactly as before (job 1519 / 1534b /
--  1539 / 1544 code path untouched). KAPALI = a separate compact CANON-ONLY wheel: the shown cards are the wheel rows that are in a
--  goku_canon_forms.canon list, not disabled / removed / hidden (locked canon forms stay, with their lock like before); every other card and
--  its own labels (Caption_<name>, Below_Forms_<name>, FormFrame<name>) are collapsed; the shown cards are put in POWER ORDER (load-time
--  multiplier) on one evenly spaced ring (first card on top, clockwise) whose centre / radii come from the cooked cards, scaled down for few
--  cards (min x0.6). Each card is the same Button that was cooked (picture, lock overlay, 'UST' note and hover / click target all live inside
--  it) and its labels move by the same offset, so card -> form selection is unchanged. A wheel is canon-managed when >= 2 of its rows are
--  canon forms (costume / character wheels never are). The layout is chosen on every open (switch read at once, job 1544).
local canonSet
local function canonNames()
    if canonSet==nil then canonSet=false
        local ok,d=pcall(require,'goku_canon_forms')
        if ok and type(d)=='table'and type(d.canon)=='table'then local s={}
            for _,list in pairs(d.canon)do if type(list)=='table'then for _,n in ipairs(list)do if type(n)=='string'then s[n]=true end end end end
            canonSet=s end
    end
    return canonSet or nil
end
local function nonCanonOn()
    local FM=package.loaded['goku_form_mastery']
    if type(FM)=='table'and type(FM.S)=='table'and FM.S.nc~=nil then return FM.S.nc==true end
    local f=io.open('Mods/GokuMod/noncanon_forms.txt','r');if not f then return false end
    local v=f:read('*l')or'';f:close();return v:lower():match('^%s*on')~=nil
end
local function formPower(forms,i) -- load-time power (mastery levels must not reorder the wheel)
    local r=forms[i];if type(r)~='table'then return 0 end
    local FM=package.loaded['goku_form_mastery'];local g=type(FM)=='table'and type(FM.byName)=='table'and FM.byName[r.name]or nil
    return tonumber(type(g)=='table'and g.masteryOrig)or tonumber(r.masteryOrig)or tonumber(r.multiplier)or 0
end
local canonLogged={}
M.HUB_X,M.HUB_Y,M.RING_MIN,M.RING_MAX=960,500,270,340 -- job 1650 CANON_HUB (design canvas units)
local function canonLayout(canvas,forms,names,show,log,key)
    local cards,labels,byName={},{},{}
    for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i)
        if c and c:IsValid()then local short=c:GetFullName():match('%.([%w_]+)$');local s=c:GetPropertyValue('Slot')
            if short and s and s:IsValid()then
                local fn=short:match('^Form_(%w+)$')
                if fn then local p=s:GetPosition();local sx,sy=0,0
                    pcall(function()local g=s:GetSize();if g then sx,sy=tonumber(g.X)or 0,tonumber(g.Y)or 0 end end)
                    local e={name=fn,w=c,slot=s,x=p.X,y=p.Y,sx=sx,sy=sy};cards[#cards+1]=e;byName[fn]=e
                else local ln=short:match('^FormFrame(%w+)$')or short:match('_(%w+)$');if ln then labels[#labels+1]={name=ln,w=c,slot=s,text=short:match('^FormFrame')==nil}end end
            end
        end
    end
    if #cards==0 then return 0,'no cards'end
    local vis,missing={},{}
    for n in pairs(show)do if byName[n]then vis[#vis+1]=byName[n]else missing[#missing+1]=n end end
    table.sort(missing)
    table.sort(vis,function(a,b)local ia,ib=names[a.name]or 0,names[b.name]or 0;local pa,pb=formPower(forms,ia),formPower(forms,ib);if pa~=pb then return pa<pb end;return ia<ib end)
    local shown={};for _,e in ipairs(vis)do shown[e.name]=true end
    local hidden=0
    for _,e in ipairs(cards)do if not shown[e.name]then pcall(function()e.w:SetVisibility(1)end);hidden=hidden+1 end end
    local labelsOf={}
    for _,l in ipairs(labels)do if byName[l.name]then
        if shown[l.name]then local t=labelsOf[l.name]or{};labelsOf[l.name]=t;t[#t+1]=l else pcall(function()l.w:SetVisibility(1)end)end end end
    -- Claude 2026-11-19 job 1650 CANON_HUB (user screenshot 19.11, Goku wheel before 1610: BASE GOKU is cooked in the CENTRE and the ring
    --  cards sit on several rings of different radius - SSJ / SSJ2 / SSJ3 / SSJ4 on one, UI / MUI / BLUE / GOD on others): the job 1610 ring
    --  (box of every cooked card centre, Base put on the ring) is replaced by a fixed layout on the 1920 x 1080 design canvas: the hero's Base
    --  card (weakest canon card, name ending in Base) stays in the middle (HUB_X / HUB_Y) and the other canon cards go on ONE circle around it,
    --  power order clockwise from the top, equal angles, radius from the card size (no overlap) within RING_MIN .. RING_MAX. No Base card = all
    --  cards on the circle. Labels move with their card.
    local n=#vis
    local hub=(n>=2 and vis[1].name:match('Base$'))and vis[1]or nil
    local ring={};for j=(hub and 2 or 1),n do ring[#ring+1]=vis[j]end
    local m=#ring;local s=0;for _,e in ipairs(vis)do s=math.max(s,e.sx,e.sy)end;if s<=0 then s=150 end
    local R=0
    if m>=2 or(hub and m==1)then R=math.max(M.RING_MIN,s+120);if m>=2 then R=math.max(R,(s+70)/(2*math.sin(math.pi/m)))end;R=math.min(R,M.RING_MAX)end
    local order={}
    local function put(e,nx,ny)
        local px,py=nx-e.sx/2,ny-e.sy/2;local dx,dy=px-e.x,py-e.y
        e.slot:SetPosition({X=px,Y=py})
        for _,l in ipairs(labelsOf[e.name]or{})do local p=l.slot:GetPosition();local ny=p.Y+dy
            -- CLAUDE 3024 CAPTION_BELOW (user 27.11 18:12: Gogeta / Vegito form names inside the icons): a caption whose top lands inside its card
            --  (cooked offset too small) is put just under the card; frames and captions already below are unchanged
            if l.text and e.sy>0 and ny>py and ny<py+e.sy-2 then ny=py+e.sy+2 end
            l.slot:SetPosition({X=p.X+dx,Y=ny})end
        order[#order+1]=e.name
    end
    if hub then put(hub,M.HUB_X,M.HUB_Y)end
    for j,e in ipairs(ring)do local a=-math.pi/2+(j-1)*2*math.pi/m;put(e,M.HUB_X+math.cos(a)*R,M.HUB_Y+math.sin(a)*R)end
    local msg=n..' kanon kart ('..table.concat(order,', ')..') gizli='..hidden..(hub and(' merkez='..hub.name)or' merkez=yok')..string.format(' R=%d',math.floor(R+.5))..(#missing>0 and(' KARTI YOK: '..table.concat(missing,', '))or'')
    if not canonLogged[key..msg]then canonLogged[key..msg]=true;log('RADIAL_CANON '..key..': '..msg)end
    return n,order
end
-- after options.prepare: cards / frames / labels a prepare added (Vegeta BLUE 2 / 3, FormFrame<name>) stay off the canon-only wheel
local function canonSweep(canvas,show)
    local here,late={},0
    for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i)
        if c and c:IsValid()then local fn=c:GetFullName():match('%.Form_(%w+)$')
            if fn then here[fn]=true;if not show[fn]then local v=1;pcall(function()v=c:GetVisibility()end);if v~=1 then c:SetVisibility(1);late=late+1 end end end end
    end
    for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i)
        if c and c:IsValid()then local short=c:GetFullName():match('%.([%w_]+)$')
            if short and not short:match('^Form_')then local ln=short:match('^FormFrame(%w+)$')or short:match('_(%w+)$')
                if ln and here[ln]and not show[ln]then local v=1;pcall(function()v=c:GetVisibility()end);if v~=1 then c:SetVisibility(1);late=late+1 end end end
        end
    end
    return late
end
M._canonLayout=canonLayout;M._canonSweep=canonSweep;M._canonReset=function()canonSet=nil;canonLogged={}end -- job 1610 tests
-- Claude 2026-11-19 job 1650 HOVER_INFO (user 19.11: 'fareyi o formun uzerine getirince bir sey olmuyor'; earlier: info for the hovered form
--  on the card's side of the screen): a form wheel with an unlock gate gets one small info panel (SizeBox 'GokuHoverInfo' > Border >
--  VerticalBox > 3 TextBlocks: title / body / alert) built at open on the wheel canvas, hit-test invisible. The wheel's own 25 ms game-thread
--  tick already finds the hovered card (Button IsHovered on shown cards); when it changes, the panel is filled (goku_form_mastery.hoverInfo:
--  power = level multiplier x hero base, mastery Lx/N + time to the next level / mastered wait, ki drain, LOCKED + requirement, UI / MUI
--  dodge note; texts ASCII Turkish through FText = goku_lang EN), put right of a card on the right half / left of a card on the left half,
--  kept on screen, and faded in (GokuKameMenu goku_fx_present timing when it loads, else at once); the hovered card + its frame scale to 1.08.
--  Every widget is looked up again by name on the canvas when needed (no handle kept across ticks; the wheel widget itself as before).
local FX;do local ok,P=pcall(function()local f=loadfile('Mods/GokuKameMenu/Scripts/goku_fx_present.lua');return f and f()end);if ok and type(P)=='table'and type(P.new)=='function'and type(P.alpha)=='function'then FX=P end end
M.INFO_W=340;M.HOVER_SCALE=1.08
M.TITLE_GOLD={SpecifiedColor={R=1,G=.84,B=.3,A=1},ColorUseRule=0} -- CLAUDE 2611 TIP_TITLE: the panel's own title gold (cards without a frame colour, costume menus)
local function infoLines(forms,names,name,allowedFn,pc)
    local yes,needed=true,nil;if allowedFn then local ok,a,b=pcall(allowedFn,name,pc);if ok then yes,needed=a,b end end
    local FM=package.loaded['goku_form_mastery']
    if type(FM)=='table'and type(FM.hoverInfo)=='function'then local ok,t=pcall(FM.hoverInfo,name,yes,needed);if ok and type(t)=='table'then return t end end
    local r=forms[names[name]or 0];local t={title=tostring(r and(r.title or r.name)or name):upper(),body={},alert={}}
    if r and tonumber(r.multiplier)then t.body[1]='GUC: x'..string.format('%.3g',r.multiplier)end
    if yes==false then t.alert[1]='KILITLI';if tonumber(needed)and tonumber(needed)>0 then t.alert[2]='Gerekli: '..math.floor(tonumber(needed))..' lvl (orb kapasitesi)'end end
    return t
end
M._infoLines=infoLines
local function wrapCount(list)local n=0;for _,l in ipairs(list or{})do n=n+math.max(1,math.ceil(#tostring(l)/44))end;return n end
-- pure geometry: card slot position / size + text line count -> panel x, y, estimated height, side ('R' / 'L')
local function infoPlace(px,py,sx,sy,lines)
    local h=44+19*(lines or 1)
    local right=(px+sx/2)>=960
    local x=right and(px+sx+14)or(px-14-M.INFO_W)
    x=math.max(16,math.min(1920-16-M.INFO_W,x))
    local y=py+sy/2-h/2;y=math.max(16,math.min(1080-16-h,y))
    return x,y,h,right and'R'or'L'
end
M._infoPlace=infoPlace;M._wrapCount=wrapCount
local function buildInfo(w,canvas,width) -- CLAUDE 3012: width = options.infoW (F3 passive panel) or INFO_W
    local tree=w:GetPropertyValue('WidgetTree')
    local function mk(kind,nm)local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),valid(tree)and tree or w,FName(nm),0,0,false,false,nil);assert(valid(o),kind..' create failed');return o end
    local box=mk('SizeBox','GokuHoverInfo');box:SetWidthOverride(tonumber(width)or M.INFO_W);box:SetVisibility(1)
    local bg=mk('Border','GokuHoverInfoBg');bg:SetBrushColor({R=.02,G=.03,B=.06,A=.88});bg:SetPadding({Left=12,Top=8,Right=12,Bottom=10});bg:SetVisibility(3);box:SetContent(bg)
    local vb=mk('VerticalBox','GokuHoverInfoList');vb:SetVisibility(3);bg:SetContent(vb)
    for _,sp in ipairs({{'GokuHoverInfoTitle',16,{R=1,G=.84,B=.3,A=1},true},{'GokuHoverInfoBody',12,{R=.9,G=.92,B=.97,A=1}},{'GokuHoverInfoAlert',12,{R=1,G=.42,B=.34,A=1},true}})do
        local t=mk('TextBlock',sp[1]);pcall(function()local f=t:GetPropertyValue('Font');f.Size=sp[2];if sp[4]then f.TypefaceFontName=FName('Bold')end;t:SetFont(f)end)
        t:SetColorAndOpacity({SpecifiedColor=sp[3],ColorUseRule=0});pcall(function()t:SetAutoWrapText(true)end);t:SetVisibility(3);vb:AddChildToVerticalBox(t)
    end
    local slot=canvas:AddChildToCanvas(box);pcall(function()slot:SetAutoSize(true)end);pcall(function()slot:SetZOrder(60)end);slot:SetPosition({X=-2000,Y=-2000})
end
-- Claude 2026-11-19 job 1658 HINT_OFF (user screenshot: 'F1: form secimi | F6: kostumler | ESC: iptal' at the bottom of the T wheel, keys
--  outdated; 'onlari oradan kaldir, gerek yok'): every key hint TextBlock of a wheel (form / costume / character wheels all open through here)
--  is collapsed on each open (game thread, found by name / place on the canvas each time, its text is never read): the known hint names,
--  any TextBlock whose name says hint / instruction / help / footer / legend, and a wide TextBlock in the bottom band of the 1920 x 1080 design
--  canvas (y >= 900, width >= 500) that is not a card caption / title / label. Key behaviour unchanged.
M.HINT_Y,M.HINT_W=900,500
local hintLogged={}
local function isHintText(child,full,short)
    short=short or''
    if short=='BrolyHint'or short=='VegetaHint'or short=='GokuHint'or short=='Hint'or short=='Instructions'or short=='RadialHint'then return true end
    if not tostring(full or''):match('^TextBlock ')then return false end
    local l=short:lower()
    if l:find('hint',1,true)or l:find('instruction',1,true)or l:find('help',1,true)or l:find('footer',1,true)or l:find('legend',1,true)then return true end
    if l:match('^caption_')or l:match('^title_')or l:match('^below_')or l:match('^label_')or l:find('heading',1,true)then return false end
    local ok,yes=pcall(function()local s=child:GetPropertyValue('Slot');if not(s and s:IsValid())then return false end
        local p=s:GetPosition();local z=s:GetSize();return p and z and tonumber(p.Y)and tonumber(p.Y)>=M.HINT_Y and tonumber(z.X)and tonumber(z.X)>=M.HINT_W end)
    return ok and yes==true
end
M._isHintText=isHintText
local function className(o)
    local ok,name=pcall(function()return o:GetClass():GetFName():ToString()end)
    return ok and name or '?'
end
function M.new(helpers,forms,choose,log,options)
    options=options or {}
    -- job 1378 ERRFIX: a non-function option / log is never called
    local userLog=log;log=function(s)if callable(userLog)then pcall(userLog,str(s))end end
    assert(callable(choose),'form_radial: choose is '..type(choose))
    if options.enabled~=nil and not callable(options.enabled)then local v=options.enabled;options.enabled=function()return v and true or false end end
    if options.prepare~=nil and not callable(options.prepare)then options.prepare=nil end
    if options.unlocks~=nil and not(type(options.unlocks)=='table'and callable(options.unlocks.allowed)and callable(options.unlocks.decorate))then options.unlocks=nil end
    local portraitFolder=options.portraitFolder or portraitFolder
    local key=options.key or Key.F1
    -- CLAUDE 2610 MOVE_FREE (user 23.11 19:17: 'form menusu acikken hareket vs edebileyim, sadece sol tik secim yapacagim icin istisna olabilir'):
    --  form wheels (T key; options.allowMove=false keeps the old lock, true forces it on another wheel) no longer SetIgnoreMoveInput: WASD /
    --  jump / sprint / flight keep working. Kept: look input ignored (camera still, so the cursor can aim), cursor shown, GameAndUI with the game
    --  viewport focused. Left click: the wheel root KameButton (full 1920x1080, NoDraw) is made hit-testable so every click lands on the wheel,
    --  not the game (no punch / attack / Kamehameha); mod combat skills already stand down while the cursor is shown. Buttons not focusable
    --  (a focused Button would eat Space = jump). Close restores look / cursor / GameOnly exactly as before (move was never touched).
    local moveFree=options.allowMove==true or(options.allowMove~=false and not options.keys and key==Key.F1)
    local libraryPath=options.library or '/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary'
    local widgetPath=options.widget or '/Game/GokuWardrobe/UI/WBP_GokuForms'
    local GAPS=(function()local ok,t=pcall(require,'goku_form_gaps_1519');return ok and type(t)=='table'and t[widgetPath]or nil end)() -- Claude 2026-11-15 job 1519 FORM_GAPS
    local owner={}
    local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
    local active,library,widgetClass,queued,lastError
    Travel.listen(function()active=nil;queued=false;focused=nil end)
    local names,removed={},{};for i,row in ipairs(forms) do if row.disabled then removed[row.name]=row.title or row.name else names[row.name]=i end end
    -- Claude 2026-11-18 job 1539 NON_CANON: names / removed are rebuilt on every open from the live row.disabled and _G.GokuFormHidden
    --  (NON CANON FORMS switch, goku_form_mastery); extra = the cards hidden by that switch on this open (re-spaced like job 1534b)
    local extra={}
    local function refreshNames()
        do local pf=rawget(_G,'GokuFormModesPoll');if type(pf)=='function'then pcall(pf)end end -- job 1544: switch files read now (no 2 s wait)
        local hf=rawget(_G,'GokuFormHidden');local n,r,x={},{},{}
        for i,row in ipairs(forms)do local h=false;if hf and type(row.name)=='string'then local okH,v=pcall(hf,row.name);h=okH and v==true end
            if row.disabled or h then r[row.name]=row.title or row.name;if h or row.ncHid then x[row.name]=true end else n[row.name]=i end end
        names,removed,extra=n,r,x
    end
    local canonRows=0;do local cs=canonNames();if cs then for _,row in ipairs(forms)do if type(row)=='table'and cs[row.name]then canonRows=canonRows+1 end end end end
    local canonManaged=options.canonWheel~=false and canonRows>=2 -- job 1610
    local portraits=options.portraits
    if portraits==nil and widgetPath:find('WBP_GokuCostumesClean',1,true) then portraits=costumePortraits end
    local portraitTextures,portraitDiagnosed={},false
    local function portraitTexture(name)
        local cached=portraitTextures[name];if valid(cached) then return cached end
        local path=portraitFolder..name..'.'..name
        local texture=StaticFindObject(path)
        if not valid(texture) and type(LoadAsset)=='function' then pcall(function()texture=LoadAsset(path)end) end
        if valid(texture) then portraitTextures[name]=texture;return texture end
        return nil
    end
    local function bindPortraits(w)
        if not portraits then return end
        local root=w:GetPropertyValue('KameButton');local canvas=valid(root) and root:GetContent() or nil
        if not valid(canvas) then log('PORTRAIT canvas missing');return end
        local tree=w:GetPropertyValue('WidgetTree')
        local imageClass=StaticFindObject('/Script/UMG.Image')
        local bound,missing=0,0
        for i=0,canvas:GetChildrenCount()-1 do
            local item=canvas:GetChildAt(i)
            local name=valid(item) and item:GetFullName():match('%.Form_([%w]+)$') or nil
            local textureName=name and portraits[name]
            if textureName then
                local ok,why=pcall(function()
                    local content=item:GetContent()
                    if not portraitDiagnosed then
                        pcall(function()
                            local inner;pcall(function()inner=content:GetContent()end)
                            local resource='?'
                            if valid(inner) then pcall(function()local brush=inner:GetPropertyValue('Brush');local r=brush and brush.ResourceObject;resource=valid(r) and r:GetFullName() or 'nil' end) end
                            log('PORTRAIT before '..name..' content='..(valid(content) and className(content) or 'nil')..' inner='..(valid(inner) and className(inner) or 'nil')..' brush='..resource)
                        end)
                    end
                    local texture=portraitTexture(textureName)
                    if not valid(texture) then missing=missing+1;log('PORTRAIT texture missing '..textureName);return end
                    local image=StaticConstructObject(imageClass,valid(tree) and tree or w,FName('RuntimePortrait_'..name),0,0,false,false,nil)
                    assert(valid(image),'Image create failed')
                    -- Match the texture size, then explicitly size the brush to fit the card
                    -- (a bare brush defaults to 32x32, which rendered tiny portraits).
                    image:SetBrushFromTexture(texture,true)
                    local sx,sy=texture:Blueprint_GetSizeX(),texture:Blueprint_GetSizeY()
                    local scale=(sx>0 and sy>0) and math.min(portraitBox.X/sx,portraitBox.Y/sy) or 1
                    local size={X=sx*scale,Y=sy*scale}
                    local sized=pcall(function()image:SetBrushSize(size)end)
                    pcall(function()image:SetDesiredSizeOverride(size)end)
                    -- Reuse the cooked ScaleBox when present so ScaleToFit also enforces the fit.
                    local box;pcall(function()local c=item:GetContent();if valid(c) and className(c)=='ScaleBox' then box=c end end)
                    local slot
                    if box then box:SetContent(image);slot=box:GetContentSlot() or nil
                    else slot=item:SetContent(image) end
                    if valid(slot) then
                        pcall(function()slot:SetHorizontalAlignment(2);slot:SetVerticalAlignment(2)end)
                        pcall(function()slot:SetPadding({Left=0,Top=0,Right=0,Bottom=0})end)
                    end
                    if not portraitDiagnosed then log('PORTRAIT size '..name..' '..math.floor(size.X)..'x'..math.floor(size.Y)..' brushsize='..tostring(sized)..' scalebox='..tostring(box~=nil)) end
                    bound=bound+1
                end)
                if not ok then missing=missing+1;log('PORTRAIT '..tostring(name)..': '..tostring(why)) end
            end
        end
        if not portraitDiagnosed then log('PORTRAIT bound='..bound..' missing='..missing) end
        portraitDiagnosed=true
    end
    local function close(commit)
        local old=active;active=nil;if focused==owner then focused=nil end;if not old then return end
        local function cleanup(fn)local ok,why=pcall(fn);if not ok then log('Radial cleanup: '..tostring(why)) end end
        if valid(old.widget) then cleanup(function()old.widget:RemoveFromParent()end) end
        if valid(old.pc) then
            if old.lookOwned then cleanup(function()old.pc:SetIgnoreLookInput(false)end) end
            if old.moveOwned then cleanup(function()old.pc:SetIgnoreMoveInput(false)end) end
            cleanup(function()old.pc:SetPropertyValue('bShowMouseCursor',old.cursor)end)
            if valid(ui) then cleanup(function()ui:SetInputMode_GameOnly(old.pc)end) end
        end
        if commit and old.hovered then
            local row=forms[old.hovered];local yes,needed=true,nil;if options.unlocks then yes,needed=options.unlocks.allowed(row.name,old.pc)end
            if yes then choose(old.hovered)else log('Kilitli form: '..tostring(needed)..' lvl (maks orb kapasitesi)')end
        end
    end
    local function load()
        if valid(widgetClass) then return end
        log('RADIAL_STAGE load '..widgetPath)
        local path=libraryPath;local name=path:match('([^/]+)$')
        local source=StaticFindObject(path..'.'..name)
        if not valid(source) then
            local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
            source=registry:GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName(path:match('(.+)/[^/]+$')),AssetName=FName(name),AssetClass=FName('ObjectLibrary')})
        end
        assert(valid(source),'Radial library missing')
        log('RADIAL_STAGE source_ready '..widgetPath)
        library=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName(options.retained or 'GokuRadialRetained'),0x80,0,false,false,source)
        assert(valid(library),'Radial retention failed')
        log('RADIAL_STAGE retained '..widgetPath)
        widgetClass=StaticFindObject(widgetPath..'.'..widgetPath:match('([^/]+)$')..'_C')
        assert(valid(widgetClass),'Radial widget missing')
        log('RADIAL_STAGE class_ready '..widgetPath)
    end
    -- RADIAL_REFUSED (user 31.10 20:00 'bazen menu acilmiyor'): say why a wheel did not open instead of returning silently.
    local function refuse(why)
        local name=(widgetPath:match('([^/]+)$')or'?')
        if M.lastRefuse~=why or os.clock()-(M.lastRefuseAt or 0)>3 then M.lastRefuse=why;M.lastRefuseAt=os.clock();log('RADIAL_REFUSED '..name..': '..why)end
    end
    local function open(pc)
        if active then return end
        if focused and focused~=owner then focused.close(false) end
        local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
        if valid(gameplay) and gameplay:IsGamePaused(pc) then refuse('oyun duraklatilmis');return end
        local menus=FindAllOf('UserWidget');if type(menus)~='table'then menus={}end
        for _,menu in pairs(menus) do
            -- job 1378 ERRFIX: each candidate in pcall (a stale widget's method can resolve to a property value); failure = not the game menu
            local okM,blocking=pcall(function()
                if not(valid(menu) and menu:GetFullName():match('^InGameMenuWidget_C ') and menu:IsInViewport()==true and menu:IsVisible()==true)then return false end
                local owner=menu:GetOwningPlayer()
                if valid(owner) then return owner:GetFullName()==pc:GetFullName() end
                return menu:GetWorld():GetFullName()==pc:GetWorld():GetFullName()
            end)
            if okM and blocking==true then refuse('oyunun kendi menusu acik gorunuyor');return end
        end
        local pawn=pc:K2_GetPawn();if not valid(pawn) or pawn:GetFullName():find('DefaultPawn',1,true) then refuse('oyuncu karakteri yok');return end;Travel.arm()
        do local okN,whyN=pcall(refreshNames);if not okN then log('RADIAL names: '..str(whyN))end end -- job 1539
        local compact -- job 1610 CANON_WHEEL: NON CANON FORMS KAPALI -> the set of cards on the canon-only wheel (nil = full wheel)
        if canonManaged then local okC,on=pcall(nonCanonOn)
            if okC and on==false then local cs=canonNames()or{};compact={};for nm in pairs(names)do if cs[nm]then compact[nm]=true end end
                if next(compact)==nil then compact=nil;log('RADIAL_CANON '..(widgetPath:match('([^/]+)$')or'?')..': kanon form yok, tam tekerlek')end end end
        load();assert(valid(ui),'Widget API unavailable')
        log('RADIAL_STAGE create_begin '..widgetPath)
        local w=ui:Create(pc,widgetClass,pc);assert(valid(w),'Radial creation failed')
        log('RADIAL_STAGE created '..widgetPath)
        active={pc=pc,pawn=pawn,widget=w,cursor=pc:GetPropertyValue('bShowMouseCursor')}
        focused=owner
        local bindOK,bindWhy=pcall(bindPortraits,w)
        if not bindOK then log('PORTRAIT bind: '..tostring(bindWhy)) end
        local shell=w:GetPropertyValue('KameButton');local canvas=valid(shell)and shell:GetContent()
        if moveFree and valid(shell)then local v0='?';pcall(function()v0=shell:GetVisibility()end);pcall(function()if v0~=0 then shell:SetVisibility(0)end end);pcall(function()shell:SetPropertyValue('IsFocusable',false)end) -- CLAUDE 2610 MOVE_FREE: clicks stay on the wheel
            if not M.inputLogged then M.inputLogged=true;log('RADIAL_INPUT hareket serbest; kok '..className(shell)..' vis '..tostring(v0)..'->0, sol tik tekerlekte')end end
        local hintsOff={} -- job 1658
        if valid(canvas)then
            for i=0,canvas:GetChildrenCount()-1 do
                local child=canvas:GetChildAt(i);if valid(child)then
                    local full=child:GetFullName();local hide=false
                    -- UE4SS crashes while marshalling a returned FText (GetText) AND when a plain Lua string is passed
                    -- to an FText parameter (Claude 2026-10-28 22:22 crash 74C7BC1A): always wrap with FText().
                    -- Identify owned hint widgets by object name; never read their text.
                    local hint=full:match('%.([%w_]+)$')
                    if moveFree and hint and hint:match('^Form_')then pcall(function()child:SetPropertyValue('IsFocusable',false)end)end -- CLAUDE 2610 MOVE_FREE
                    if isHintText(child,full,hint)then -- job 1658 HINT_OFF (user: 'onlari oradan kaldir, gerek yok'): the outdated key hint line is collapsed
                        pcall(function()child:SetVisibility(1)end);hintsOff[#hintsOff+1]=hint
                    end
                    if not compact then -- job 1610: the canon-only wheel hides / places its cards itself (canonLayout)
                    for name,title in pairs(removed)do
                        if extra[name]then if full:sub(-#name-1)=='_'..name then hide=true end -- job 1539: exact name end (VegetaVegitoUltra must not hide VegetaVegitoUltraEgo)
                        elseif full:find('_'..name,1,true)then hide=true end
                    end
                    end
                    if hide then child:SetVisibility(1)end
                    if GAPS and not compact then local short=full:match('%.([%w_]+)$') -- job 1519 FORM_GAPS: removed cards collapsed, their ring re-spaced (goku_form_gaps_1519)
                        if short and GAPS.hide and GAPS.hide[short]then child:SetVisibility(1)end
                        local p=short and GAPS.pos and GAPS.pos[short]
                        if p then pcall(function()local s=child:GetPropertyValue('Slot');if valid(s)then s:SetPosition({X=p[1],Y=p[2]})end end)end
                    end
                end
            end
            if #hintsOff>0 and not hintLogged[widgetPath]then hintLogged[widgetPath]=true;log('RADIAL_HINT '..(widgetPath:match('([^/]+)$')or'?')..' gizlendi: '..table.concat(hintsOff,', '))end -- job 1658
            if compact then local okL,whyL=pcall(canonLayout,canvas,forms,names,compact,log,widgetPath:match('([^/]+)$')or'?') -- job 1610
                if not okL then log('RADIAL_CANON failed: '..str(whyL))end
            elseif options.respaceRemoved and not GAPS and next(removed)then local okR,why=pcall(respace,canvas,removed,log,widgetPath:match('([^/]+)$')or'?') -- job 1534b
                if not okR then log('RADIAL_RESPACE failed (layout unchanged): '..str(why))end
            elseif next(extra)then local ign;if GAPS and GAPS.hide then ign=GAPS.hide end -- job 1539: non-canon cards hidden by the switch
                local okR,why=pcall(respace,canvas,extra,log,widgetPath:match('([^/]+)$')or'?',ign)
                if not okR then log('RADIAL_RESPACE failed (layout unchanged): '..str(why))end end
        end
        active.only=compact -- job 1610: hover / click only on the canon-only wheel's cards
        if options.sortByPower and valid(canvas)and not compact then local okS,whyS=pcall(sortCards,canvas,forms,names,log,widgetPath:match('([^/]+)$')or'?');if not okS then log('RADIAL_SORT failed (layout unchanged): '..str(whyS))end end -- job 1544
        if options.prepare then options.prepare(w,pc)end
        if compact and valid(canvas)then local okW,whyW=pcall(canonSweep,canvas,compact);if not okW then log('RADIAL_CANON sweep: '..str(whyW))end end -- job 1610
        if options.unlocks then options.unlocks.decorate(w,pc)end
        if(options.unlocks or type(options.hoverInfo)=='function')and options.hoverInfo~=false and valid(canvas)then local okI,whyI=pcall(buildInfo,w,canvas,options.infoW); -- job 2200: + costume menus (hoverInfo function)
           active.info=okI;if not okI then log('RADIAL_HOVER panel: '..str(whyI))end end -- job 1650
        w:AddToViewport(100)
        -- A fixed design canvas scales uniformly to fit smaller viewports.
        w:SetDesiredSizeInViewport({X=1920,Y=1080});w:SetAlignmentInViewport({X=0,Y=0})
        local viewport=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary')
        local size=viewport:GetViewportSize(pc)
        local dpi=viewport:GetViewportScale(pc);if not dpi or dpi<=0 then dpi=1 end
        local scale=math.min(1,size.X/(1920*dpi),size.Y/(1080*dpi))
        w:SetRenderTransformPivot({X=0,Y=0});w:SetRenderScale({X=scale,Y=scale})
        w:SetPositionInViewport({X=(size.X/dpi-1920*scale)/2,Y=(size.Y/dpi-1080*scale)/2},false)
        pc:SetIgnoreLookInput(true);active.lookOwned=true
        if not moveFree then pc:SetIgnoreMoveInput(true);active.moveOwned=true end -- CLAUDE 2610 MOVE_FREE: form wheels leave movement on
        pc:SetPropertyValue('bShowMouseCursor',true)
        ui:SetInputMode_GameAndUIEx(pc,nil,0,false)
        if moveFree then pcall(function()ui:SetFocusToGameViewport()end)end -- CLAUDE 2610 MOVE_FREE: keys go to the game
        log(options.hint or 'Form menusu: fotografa tikla; T secim, Escape iptal.')
    end
    -- job 1650 HOVER_INFO: st = active.hover = {name=<hovered card name or nil>, fx=<fade record>} (Lua values only)
    -- job 1656 LIVE_COUNTDOWN: fillPanel = the panel texts + place for one card (st.text = last texts, SetText only when they changed)
    local function panel_due(st,now)return st.at==nil or now-st.at>=1 or now<st.at end
    local function fillPanel(panel,card,name,pc,st,now)
        st.at=now
        local t;if type(options.hoverInfo)=='function'then local okC,r=pcall(options.hoverInfo,name,pc);if okC and type(r)=='table'then t=r end end -- Claude 2026-11-21 job 2200: costume menus fill the panel themselves
        t=t or infoLines(forms,names,name,options.unlocks and options.unlocks.allowed,pc)
        local tt,bt,at=tostring(t.title or name),table.concat(t.body or{},'\n'),table.concat(t.alert or{},'\n')
        local sig=tt..'\1'..bt..'\1'..at..'\1'..name;if st.text==sig then return end;st.text=sig
        local list=panel:GetContent():GetContent()
        local tb,bd,al=list:GetChildAt(0),list:GetChildAt(1),list:GetChildAt(2)
        tb:SetText(FText(tt))
        do local NC=package.loaded['goku_name_colour'];local c;if type(NC)=='table'and type(NC.forName)=='function'then local okT,v=pcall(NC.forName,name);if okT then c=v end end -- CLAUDE 2611 TIP_TITLE: title = card name colour
            local want=c or M.TITLE_GOLD;if st.titleCol~=want then st.titleCol=want;pcall(function()tb:SetColorAndOpacity(want)end)end end
        bd:SetText(FText(bt));bd:SetVisibility((#(t.body or{})>0)and 3 or 1)
        al:SetText(FText(at));al:SetVisibility((#(t.alert or{})>0)and 3 or 1)
        local s=card:GetPropertyValue('Slot');local p,z=s:GetPosition(),{X=150,Y=170};pcall(function()local g=s:GetSize();if g then z={X=g.X,Y=g.Y}end end)
        local x,y=infoPlace(p.X,p.Y,z.X,z.Y,1+wrapCount(t.body)+wrapCount(t.alert))
        if type(options.infoAt)=='table'then x,y=tonumber(options.infoAt.x)or x,tonumber(options.infoAt.y)or y end -- CLAUDE 3012 F3_HOVER_PASSIVES: fixed place (centered under the cards)
        panel:GetPropertyValue('Slot'):SetPosition({X=x,Y=y})
    end
    -- job 1656 LIVE_COUNTDOWN: card notes ('UST A2/4 03:47' / 'USTA: 04:12') refreshed once per second while the wheel is open; the
    --  text widget is re-found by name under the card (Form_<n> > FormLock_<n>_Mastery > ..._MasteryTextPill > text), SetText only on change
    local function refreshNotes(canvas)
        local FM=package.loaded['goku_form_mastery'];if not(options.unlocks and type(FM)=='table'and type(FM.cardNote)=='function')then return end
        local now=os.clock();if active.noteAt and now-active.noteAt<1 and now>=active.noteAt then return end;active.noteAt=now
        local cache=active.notes;if not cache then cache={};active.notes=cache end
        for i=0,canvas:GetChildrenCount()-1 do local item=canvas:GetChildAt(i)
            local name=valid(item)and item:GetFullName():match('%.Form_([%w]+)$')or nil
            if name and names[name]and(not active.only or active.only[name])then
                local okN,note=pcall(FM.cardNote,name)
                if okN and type(note)=='string'and note~=cache[name]then
                    local ov=item:GetContent()
                    if valid(ov)and ov:GetFName():ToString()=='FormLock_'..name..'_Mastery'then
                        for j=0,ov:GetChildrenCount()-1 do local k=ov:GetChildAt(j)
                            if valid(k)and k:GetFName():ToString()=='FormLock_'..name..'_MasteryTextPill'then local tb=k:GetContent();if valid(tb)then tb:SetText(FText(note));cache[name]=note end;break end
                        end
                    end
                end
            end
        end
    end
    local function hoverUpdate(canvas,name,pc)
        local st=active.hover;if not st then st={};active.hover=st end
        local now=os.clock()
        local live=name~=nil and name==st.name and panel_due(st,now) -- job 1656 LIVE_COUNTDOWN: the shown panel is refilled once per second
        if name==st.name and not st.fx and not live then return end
        local want={GokuHoverInfo=true};if name then want['Form_'..name]=true;want['FormFrame'..name]=true end;if st.name then want['Form_'..st.name]=true;want['FormFrame'..st.name]=true end
        local got={}
        for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i);if valid(c)then local short=c:GetFName():ToString();if want[short]then got[short]=c end end end
        local panel=got.GokuHoverInfo
        if name~=st.name then
            if st.name then for _,k in ipairs({'Form_'..st.name,'FormFrame'..st.name})do local c=got[k];if c then pcall(function()c:SetRenderScale({X=1,Y=1})end)end end end
            if name then
                for _,k in ipairs({'Form_'..name,'FormFrame'..name})do local c=got[k];if c then pcall(function()c:SetRenderTransformPivot({X=.5,Y=.5});c:SetRenderScale({X=M.HOVER_SCALE,Y=M.HOVER_SCALE})end)end end
                local card=got['Form_'..name]
                if panel and card then
                    fillPanel(panel,card,name,pc,st,now)
                    panel:SetVisibility(3)
                    if FX then st.fx=FX.new(now,{fadeIn=.14,fadeOut=.12,slide=0});pcall(function()panel:SetRenderOpacity(0)end)else st.fx=nil;pcall(function()panel:SetRenderOpacity(1)end)end
                end
            elseif panel then
                if FX and st.fx then FX.hide(st.fx,now)else panel:SetVisibility(1);st.fx=nil end
            end
            st.name=name
        elseif live and panel and got['Form_'..name]then fillPanel(panel,got['Form_'..name],name,pc,st,now) -- job 1656: same card, text only (+ place)
        end
        if panel and st.fx and FX then
            local al=FX.alpha(st.fx,now);pcall(function()panel:SetRenderOpacity(al)end)
            if FX.gone(st.fx)then panel:SetVisibility(1);st.fx=nil elseif not FX.busy(st.fx)then st.fx=nil end
        elseif not panel then st.fx=nil end
    end
    local function tick()
        local pc=helpers.GetPlayerController()
        if active then
            if not valid(pc) or not valid(active.pc) or pc:GetFullName()~=active.pc:GetFullName() or not valid(active.pawn) or not valid(active.widget) then close(false);return end
            local pawn=pc:K2_GetPawn()
            if not valid(pawn) or pawn:GetFullName()~=active.pawn:GetFullName() then close(false);return end
            local root=active.widget:GetPropertyValue('KameButton');local canvas=valid(root) and root:GetContent() or nil
            if valid(canvas) then
                active.hovered=nil;local hov
                for i=0,canvas:GetChildrenCount()-1 do
                    local item=canvas:GetChildAt(i)
                    local name=valid(item) and item:GetFullName():match('%.Form_([%w]+)$') or nil
                    if name and names[name] and(not active.only or active.only[name]) and item:IsHovered() then hov=name;local yes=not options.unlocks or options.unlocks.allowed(name,pc);if yes then active.hovered=names[name]end;break end
                end
                if active.info then local okH,whyH=pcall(hoverUpdate,canvas,hov,pc);if not okH then active.info=false;log('RADIAL_HOVER kapandi: '..str(whyH))end end -- job 1650
                if active.notesOn~=false then local okN,whyN=pcall(refreshNotes,canvas);if not okN then active.notesOn=false;log('RADIAL_NOTES kapandi: '..str(whyN))end end -- job 1656
            end
        end
    end
    LoopAsync(25,function()
        -- Claude 2026-10-18 (perf/stability): poll only while this wheel is open. Four closed wheels used to
        -- enter the game thread 160x per second; fewer async->game-thread Lua entries = fewer UE4SS races.
        if queued or not active then return false end;queued=true
        local scheduled,why=pcall(function()ExecuteInGameThread(function()
            local ok,err=xpcall(tick,str);queued=false -- job 1378 ERRFIX: str = tostring in pcall
            if not ok then pcall(function()close(false)end);if lastError~=err then lastError=err;log('Radial: '..err) end end
        end)end)
        if not scheduled then queued=false;why=str(why);if lastError~=why then lastError=why;log('Radial scheduler: '..why) end end
        return false
    end)
    local function dispatch(action)
        if Travel.cameraActive()then refuse('foto / kamera / debug modu aktif');return end
        if Travel.blocked()then refuse('harita yuklemesi sonrasi bekleme');return end
        ExecuteInGameThread(function()
            local ok,err=pcall(action)
            if not ok then pcall(function()close(false)end);log('Radial input: '..str(err)) end -- job 1378 ERRFIX
        end)
    end
    owner.close=close
    owner.click=function()dispatch(function()tick();if active and active.hovered then close(true) end end)end
    owner.cancel=function()dispatch(function()close(false)end)end
    -- Claude 2026-10-22: options.keys = several keys for one wheel (enemy skills: Page Up + Mouse 5)
    -- job 1210 (user 22:46): every F1 form wheel also opens / closes on T (ignored with Ctrl / Shift / Alt held and in photo mode)
    local keyList=options.keys or {key}
    if not options.keys and key==Key.F1 and Key.T then keyList={Key.T} end -- job 1240 (user 08:57): form wheels on T only; F1 = back to Goku (main.lua)
    for _,k in ipairs(keyList) do
    local act=({[Key.T or -1]='formWheel',[Key.F2 or -2]='costume',[Key.F3 or -3]='charSelect'})[k] -- CLAUDE 2650 KEYBINDS: T / F2 / F3 from keybinds.txt (no file = same keys)
    if act and not pcall(require,'goku_keybinds')then act=nil end
    local route=act and('kb:'..act)or k
    local group=keyRoutes[route]
    if not group then
        group={};keyRoutes[route]=group
        local isT=(k==Key.T) -- CLAUDE 2652 KEYBINDS_LIVE: modifiers checked at the press (live key)
        ;(act and function(f)return require('goku_keybinds').reg(act,f)end or function(f)return RegisterKeyBind(k,f)end)(function()Travel.queue(function() -- Claude 2026-11-18 job 1534 KEY_THREAD: the key callback only queues; the checks (player controller, modifier keys, route.enabled) run on the game thread
            if Travel.cameraActive()then return end
            if isT and not(act and require('goku_keybinds').hasMods(act))then local mod=false;pcall(function()local pc=helpers.GetPlayerController();if valid(pc)then for _,m in ipairs({'LeftControl','RightControl','LeftShift','RightShift','LeftAlt','RightAlt'})do if pc:IsInputKeyDown({KeyName=FName(m)})then mod=true;break end end end end);if mod then return end end
            for _,route in ipairs(group)do
                if not route.enabled or route.enabled()then route.invoke();return end
            end
        end,'form_radial')end)
    end
    group[#group+1]={enabled=options.enabled,invoke=function()dispatch(function()
        if options.enabled and not options.enabled()then return end
        if active then tick();close(true)
        else local pc=helpers.GetPlayerController();if valid(pc) then open(pc) end end
    end)end}
    end
    -- UE4SS uses Windows virtual-key codes: 0x01 = left mouse, 0x1B = Escape.
    if not routerBound then
        routerBound=true
        RegisterKeyBind(0x01,function()if focused then focused.click() end end)
        RegisterKeyBind(0x1B,function()if focused then focused.cancel() end end)
    end
    -- Claude 2026-11-04 (DBSZ outfit pages): open / isOpen for a key that re-opens the wheel on another page
    return {close=function()close(false)end,tick=tick,preload=function()load()end,open=function()local pc=helpers.GetPlayerController();if valid(pc)then dispatch(function()open(pc)end)end end,isOpen=function()return active~=nil end}
end
return M
