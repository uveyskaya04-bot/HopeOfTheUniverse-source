local function GokuLangL(s)local f=rawget(_G,'GokuL');if f and type(s)=='string'then return f(s)end;return s end -- Claude 2026-11-07 job 1366 MOD_ENGLISH: combo options follow the AYARLAR language (TR = unchanged)
-- Claude 2026-11-01 (user 09:54 / 09:59): COMPANION_MENU - Numpad 3 = everything about our DB characters: spawn (form, costume, side,
-- follow / height / power, fight form), the list of spawned ones with per-character form (job 1359: every form, no level lock) and power,
-- transform one / all (Numpad 4 = everyone to his chosen form, Numpad 5 = everyone one form up, Numpad 6 = everyone back to base;
-- DBSZ transformation clips + transform line), sparring 1v1 against one of them (ends when its health is gone, it never dies), delete,
-- and the friendly-fire switch (player can / cannot lock on and hurt friends).
local Travel=require('goku_travel_guard')
local okDiff,Diff=pcall(require,'goku_companion_difficulty') -- job 1350 COMPANION_DIFFICULTY
local okDR,DR=pcall(require,'goku_companion_dr') -- job 1355 COMPANION_DR
local M={};local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function str(v)if type(v)=='string'then return v end;return v and v:ToString()or''end
function M.new(helpers,core,log)
 local comp=core.companions
 local last={hero=0,costume=1,team=0,follow='4',height='0',power='100'}
 local active,cls,marker;local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');local api={}
 local function ready()
  if not valid(cls)then cls=StaticFindObject('/Game/GokuPhoto/UI/WBP_GokuPhoto.WBP_GokuPhoto_C')end
  if not valid(marker)then marker=StaticFindObject('/Script/Engine.GokuDebugMenuActive')end
  return valid(cls)and valid(marker)
 end
 function api.close(travel)
  local o=active;active=nil;if valid(marker)then marker:SetPropertyValue('bIsFullyLoaded',false)end;if not o then return end
  local function safe(fn)local ok,e=pcall(fn);if not ok then log('COMPANION_MENU cleanup '..tostring(e))end end
  if valid(o.widget)then safe(function()o.widget:RemoveFromParent()end)end
  if valid(o.pc)then
   if o.move then safe(function()o.pc:SetIgnoreMoveInput(false)end)end
   if o.look then safe(function()o.pc:SetIgnoreLookInput(false)end)end
   if o.input then safe(function()o.pc:EnableInput(o.pc)end)end
   safe(function()o.pc:SetPropertyValue('bShowMouseCursor',o.cursor);ui:DismissAllMenus();ui:SetInputMode_GameOnly(o.pc);ui:SetFocusToGameViewport()end)
   local current=o.pc:K2_GetPawn()
   if not travel and o.pawnInput and valid(o.pawn)and valid(current)and current:GetFullName()==o.pawn:GetFullName()then safe(function()o.pawn:EnableInput(o.pc)end)end
  end
 end
 local function open()
  if active then api.close(false);return end
  if Travel.blocked()or Travel.cameraActive()then return end
  local pc=helpers.GetPlayerController();if not valid(pc)then return end
  local pawn=pc:K2_GetPawn();local world=pc:GetWorld()
  if not valid(pawn)or not valid(world)or pawn:IsActorBeingDestroyed()then return end
  local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
  if not valid(prop(owner,'SaveBuffer'))then log('DEBUG_MENU oyun dunyasinin hazir olmasini bekle');return end
  if gs:IsGamePaused(pc)or prop(pc,'bShowMouseCursor')==true or prop(pc,'bCinematicMode')==true or pc:IsMoveInputIgnored()or pc:IsLookInputIgnored()then log('DEBUG_MENU once diger menuyu/sahneyi kapat');return end
  if not ready()then log('COMPANION_MENU acilis hazirligini bekle');return end
  Travel.arm();local o={pc=pc,pawn=pawn,world=world:GetFullName(),cursor=prop(pc,'bShowMouseCursor'),buttons={},controls={}};active=o
  local w=ui:Create(pc,cls,pc);assert(valid(w),'Menu olusturulamadi');o.widget=w
  local root=w:GetPropertyValue('PhotoPanel'):GetParent();local tree=w:GetPropertyValue('WidgetTree')
  w:SetVisibility(4);root:SetVisibility(4)
  for i=0,root:GetChildrenCount()-1 do root:GetChildAt(i):SetVisibility(1)end
  local originalFont=w:GetPropertyValue('PhotoValues'):GetPropertyValue('Font');local serial=0
  local function make(kind,name)
   serial=serial+1;local c=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),tree,FName('Debug_'..name..serial),0,0,false,false,nil);assert(valid(c));return c
  end
  local panel=make('CanvasPanel','Panel');local slot=root:AddChildToCanvas(panel);slot:SetPosition({X=26,Y=44});slot:SetSize({X=620,Y=1226});slot:SetZOrder(60)
  local layout=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary');local viewport=layout:GetViewportSize(pc);local dpi=layout:GetViewportScale(pc)
  local scale=math.max(.3,math.min(1,(viewport.Y/math.max(.1,dpi)-70)/1178));panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=scale,Y=scale})
  local function put(c,x,y,width,height)local s=panel:AddChildToCanvas(c);s:SetPosition({X=x,Y=y});s:SetSize({X=width,Y=height});s:SetZOrder(2);return c end
  local function label(name,value,x,y,width,size)
   local c=make('TextBlock',name);local font=c:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.TypefaceFontName=originalFont.TypefaceFontName;font.Size=size or 14;c:SetFont(font);c:SetText(FText(value));c:SetColorAndOpacity({SpecifiedColor={R=.88,G=.97,B=1,A=1},ColorUseRule=0});return put(c,x,y,width,38)
  end
  local bg=make('Border','Background');bg:SetBrushColor({R=.012,G=.024,B=.042,A=.97});put(bg,0,0,620,1178):GetPropertyValue('Slot'):SetZOrder(0)
  local line=make('Border','Accent');line:SetBrushColor({R=.15,G=.8,B=1,A=1});put(line,0,0,620,4)
  label('Title','DB KARAKTERLERI',18,16,580,24);label('Hint','NUMPAD 3: ac/kapat | ESC | NUMPAD 4: secili formlara | 5: sonraki form | 6: base',18,52,584,12)
  local white={SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0}
  local function tint(brush,r,g,b)
   brush.TintColor={SpecifiedColor={R=r,G=g,B=b,A=1},ColorUseRule=0}
  end
  local function fontFor(c,size)
   local font=c:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.TypefaceFontName=originalFont.TypefaceFontName;font.Size=size;return font
  end
  local function input(name,value,x,y,width)
   local c=make('EditableTextBox',name);local style=c:GetPropertyValue('WidgetStyle');local font=style.Font;font.FontObject=originalFont.FontObject;font.TypefaceFontName=originalFont.TypefaceFontName;font.Size=16;style.Font=font;style.ForegroundColor=white;style.FocusedForegroundColor=white;style.BackgroundColor={SpecifiedColor={R=.035,G=.065,B=.095,A=1},ColorUseRule=0};c:SetPropertyValue('WidgetStyle',style);c:SetText(FText(value));put(c,x,y,width,34);o.controls[name]=c;return c
  end
  local function combo(name,options,x,y,width)
   local c=make('ComboBoxString',name)
   -- Set before the underlying Slate widget is built, including popup row text.
   c:SetPropertyValue('Font',fontFor(c,16));c:SetPropertyValue('ForegroundColor',white)
   local rows=c:GetPropertyValue('ItemStyle');rows.TextColor=white;rows.SelectedTextColor=white
   for _,key in ipairs({'EvenRowBackgroundBrush','OddRowBackgroundBrush'})do local brush=rows[key];tint(brush,.025,.045,.07);brush.DrawAs=3 end
   for _,key in ipairs({'ActiveBrush','ActiveHoveredBrush','InactiveBrush','InactiveHoveredBrush','EvenRowBackgroundHoveredBrush','OddRowBackgroundHoveredBrush'})do local brush=rows[key];tint(brush,.06,.25,.35);brush.DrawAs=3 end
   c:SetPropertyValue('ItemStyle',rows)
   local style=c:GetPropertyValue('WidgetStyle');for _,key in ipairs({'Normal','Hovered','Pressed'})do tint(style.ComboButtonStyle.ButtonStyle[key],.045,.12,.18)end
   c:SetPropertyValue('WidgetStyle',style);c:SetPropertyValue('MaxListHeight',440)
   for _,s in ipairs(options)do c:AddOption(GokuLangL(s))end;c:SetSelectedIndex(0);put(c,x,y,width,36);o.controls[name]=c;return c
  end
  local function button(name,title,x,y,width,action)
   local b=make('Button',name);b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=.05,G=.2,B=.29,A=1})
   local t=make('TextBlock',name..'Text');local font=t:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.Size=13;t:SetFont(font);t:SetText(FText(title));t:SetColorAndOpacity(white);t:SetJustification(1);b:SetContent(t);put(b,x,y,width,40);o.buttons[#o.buttons+1]={button=b,action=action};return t
  end
  -- NEW CHARACTER
  local heroes=comp.heroes();local heroTitles={};for _,h in ipairs(heroes)do heroTitles[#heroTitles+1]=h.title end
  label('NewLabel','YENI DB KARAKTERI',18,80,300,15)
  label('HeroLabel','KAHRAMAN (FORM)',18,104,380,13);label('HCostumeLabel','KOSTUM',410,104,192,13)
  combo('Hero',heroTitles,18,128,380):SetSelectedIndex(math.max(0,math.min(last.hero,#heroes-1)));combo('HCostume',{'ORIJINAL'},410,128,192)
  label('TeamLabel','TARAF',18,170,132,13);label('FollowLabel','TAKIP (m)',166,170,132,13);label('HeightLabel','YUKSEKLIK (m)',314,170,132,13);label('PowerLabel','GUC %',462,170,140,13)
  combo('Team',{'DOST','DUSMAN'},18,194,132):SetSelectedIndex(last.team);input('Follow',last.follow,166,194,132);input('Height',last.height,314,194,132);input('Power',last.power,462,194,140)
  -- job 1357 (user 22:04 'dusman yapmama ragmen saldirmadi': both spawns were logged 'friend'): TARAF from the option TEXT first
  -- (index only as fallback), every change confirmed in the status line + log, SPAWNLA logs and shows the side it used
  local teamSel=o.controls.Team:GetSelectedIndex()
  o.teamRead=function()
   local c=o.controls.Team;local i=c:GetSelectedIndex();local t='';pcall(function()t=str(c:GetSelectedOption())end);t=tostring(t or''):upper()
   local enemy;if t:find('DUSMAN',1,true)or t:find('ENEMY',1,true)then enemy=true elseif t:find('DOST',1,true)or t:find('FRIEND',1,true)then enemy=false else enemy=(i==1)end
   return enemy and'enemy'or'friend',i,t
  end
  o.teamPoll=function()
   local c=o.controls.Team;if c:IsOpen()then return end;local i=c:GetSelectedIndex();if i==teamSel then return end;teamSel=i
   local t,_,txt=o.teamRead();last.team=t=='enemy'and 1 or 0
   log('COMPANION_MENU team -> '..t..' idx='..tostring(i)..' opt='..tostring(txt));o.message='Taraf: '..(t=='enemy'and'DUSMAN (sana saldirir)'or'DOST')..' - sonraki spawn'
  end
  label('HTransLabel','DOVUSTE DONUS',18,236,380,13);combo('HTrans',{'YOK'},18,260,380)
  local transList={};local heroSel=-1
  o.heroPoll=function()
   local i=o.controls.Hero:GetSelectedIndex();if i==heroSel then return end;heroSel=i
   local c=o.controls.HCostume;c:ClearOptions();local h=heroes[i+1];local list=h and comp.costumes(h.id)or{}
   if #list==0 then c:AddOption(GokuLangL('ORIJINAL'))else for _,e in ipairs(list)do c:AddOption(GokuLangL(e.title))end end
   local k=(h and i==last.hero and last.costume)or(h and comp.remembered(h.id,list))or 1
   c:SetSelectedIndex(math.max(0,math.min(#list,k)-1))
   local tc=o.controls.HTrans;tc:ClearOptions();tc:AddOption(GokuLangL('YOK'));transList=h and comp.forms(h.id)or{};for _,r in ipairs(transList)do tc:AddOption(GokuLangL(r.title))end;tc:SetSelectedIndex(0)
  end
  o.heroPoll()
  button('Spawn','SPAWNLA',410,258,192,function()
   local h=assert(heroes[o.controls.Hero:GetSelectedIndex()+1],'Kahraman sec')
   last.hero=o.controls.Hero:GetSelectedIndex();last.costume=o.controls.HCostume:GetSelectedIndex()+1;local team,ti,topt=o.teamRead();last.team=team=='enemy'and 1 or 0 -- job 1357
   for _,k in ipairs({'Follow','Height','Power'})do last[k:lower()]=str(o.controls[k]:GetText())end
   local dn,dx;if o.drRead then dn,dx=o.drRead()end -- job 1355 COMPANION_DR
   core.configure({id=h.id,hero=h.id,trans=(transList[o.controls.HTrans:GetSelectedIndex()]or{}).id,costume=last.costume,follow=last.follow,height=last.height,power=last.power,count='1',interval='5',distance='5',limit='200',dr=dn,cap=dx})
   core.setTeam(team);log('COMPANION_MENU spawn team='..team..' idx='..tostring(ti)..' opt='..tostring(topt)..' '..tostring(h.title));assert(core.state().team==team,'Taraf uygulanamadi')
   core.once();o.message='Spawnlaniyor: '..h.title..' ('..(team=='enemy'and'DUSMAN'or'DOST')..')'..(dn and(' | hasar azaltma +%'..DR.fmt(dn)..', sinir %'..DR.fmt(dx))or'')
  end)
  -- MY CHARACTERS
  label('MineLabel','SPAWNLADIKLARIM',18,314,300,15)
  combo('Mine',{'(yok)'},18,338,584)
  label('FormLabel','FORM',18,380,380,13);label('CPowerLabel','GUC %',410,380,192,13)
  combo('Form',{'-'},18,404,380);input('CPower','100',410,404,90)
  -- COMPANION_COSTUME (user 10:51): costume of the selected spawned character, worn at once with GIY
  label('MCostumeLabel','KOSTUM (secili karakter, su anki formu)',18,446,580,13);combo('MCostume',{'-'},18,470,380)
  local mineCostumes={}
  -- COMPANION_OWNFLIGHT (user 01.11 13:39): own flight style of the selected character, applied as soon as it is picked
  label('MFlightLabel','UCUS STILI (secili karakter, senden bagimsiz)',18,516,580,13);combo('MFlight',comp.flightStyleNames or{'-'},18,540,380)
  local flightSel=-1
  button('MCostumeApply','KOSTUMU GIY',410,468,192,function()
   local e=assert(o.sel(),'Karakter sec');local i=o.controls.MCostume:GetSelectedIndex()+1
   local ok,why=comp.setCostume(e,i);assert(ok,'Kostum giyilemedi: '..tostring(why));o.message='Kostum: '..tostring((mineCostumes[i]or{}).title or i)
  end)
  button('CPowerApply','UYGULA',508,402,94,function()local e=assert(o.sel(),'Karakter sec');comp.setPower(e,str(o.controls.CPower:GetText()));o.message='Guc uygulandi'end)
  local mine,forms,sig={},{},nil
  local mineSel,formSel=-1,-1
  o.sel=function()return mine[o.controls.Mine:GetSelectedIndex()+1]end
  local function formsFor(e)
   local c=o.controls.Form;c:ClearOptions();forms=comp.familyForms(e);local pick=0
   for i,r in ipairs(forms)do c:AddOption(GokuLangL(tostring(r.title)));if r.id==(e.menuForm or e.hero.id)then pick=i-1 end end
   c:SetSelectedIndex(pick);formSel=pick;o.controls.CPower:SetText(FText(tostring(e.hero.powerPct or 100)))
   local cc=o.controls.MCostume;cc:ClearOptions();local _,list,k=comp.costumeOf(e);mineCostumes=list
   if #list==0 then cc:AddOption(GokuLangL('ORIJINAL'))else for _,x in ipairs(list)do cc:AddOption(GokuLangL(x.title))end end
   cc:SetSelectedIndex(math.max(0,math.min(#list,k)-1))
   if comp.flightStyleOf then local v=tonumber(comp.flightStyleOf(e))or 0;o.controls.MFlight:SetSelectedIndex(v);flightSel=v end
  end
  o.minePoll=function()
   local c=o.controls.Mine;if c:IsOpen()or o.controls.Form:IsOpen()or o.controls.MCostume:IsOpen()or o.controls.MFlight:IsOpen()then return end
   local list=comp.list();local s={};for _,e in ipairs(list)do s[#s+1]=e.actor:GetFullName()..e.hero.id..tostring(e.hero.form)..tostring(e.hero.costumeSource)..tostring(e.friend)..tostring(e.spar~=nil)end;s=table.concat(s,'|')
   if s~=sig then sig=s
    local keep=o.sel();c:ClearOptions();mine=list;local pick=0
    if #list==0 then c:AddOption(GokuLangL('(yok)'))end
    for i,e in ipairs(list)do c:AddOption(GokuLangL(i..'. '..e.hero.skin.title..(e.spar and'  [IDMAN]'or e.friend and'  (dost)'or'  (dusman)')));if e==keep then pick=i-1 end end
    c:SetSelectedIndex(pick);mineSel=-1
   end
   local i=c:GetSelectedIndex();if i~=mineSel then mineSel=i;local e=o.sel();if e then formsFor(e)end end
   local fl=o.controls.MFlight:GetSelectedIndex()
   if fl~=flightSel then flightSel=fl;local e=o.sel();if e and comp.setFlightStyle and comp.setFlightStyle(e,fl)then o.message='Ucus stili: '..tostring((comp.flightStyleNames or{})[fl+1]or fl)end end
   local f=o.controls.Form:GetSelectedIndex()
   if f~=formSel then formSel=f;local e=o.sel();local r=forms[f+1]
    if e and r then e.menuForm=r.id;o.message='Secili form: '..r.title..' (NUMPAD 4 veya DONUSTUR)'end end -- job 1359: no level lock
  end
  button('One','BU FORMA DONUSTUR',18,590,280,function()local e=assert(o.sel(),'Karakter sec');local ok,why=comp.transform(e,assert(e.menuForm,'Once bir form sec'));assert(ok,'Donusulemedi: '..tostring(why));o.message='Donusuyor...'end)
  button('Spar','IDMAN BASLAT / BITIR',314,590,288,function()
   local e=assert(o.sel(),'Karakter sec');if e.spar then comp.spar(e,false);o.message='Idman bitti'else local ok,why=comp.spar(e,true);assert(ok,tostring(why));o.message='Idman basladi';api.close(false)end
  end)
  button('All','HEPSI SECILI FORMA (N4)',18,638,280,function()o.message=api.allChosen()end)
  button('Next','HEPSI SONRAKI FORM (N5)',314,638,288,function()o.message=api.allNext()end)
  button('Base','HEPSI BASE FORMA (N6)',18,686,280,function()o.message=api.allBase()end)
  button('Delete','SECILIYI SIL',314,686,288,function()local e=assert(o.sel(),'Karakter sec');comp.remove(e);sig=nil;o.message='Silindi'end)
  local ffText;ffText=button('Friendly','DOSTLARA SALDIRI: '..(comp.friendlyFire and'ACIK'or'KAPALI'),18,734,280,function()comp.friendlyFire=not comp.friendlyFire;ffText:SetText(FText('DOSTLARA SALDIRI: '..(comp.friendlyFire and'ACIK'or'KAPALI')))end)
  -- job 1350 COMPANION_DIFFICULTY: one level for every DB character (friend and enemy); F1 vanilla mode plays NORMAL
  if okDiff then
   combo('Diff',Diff.labels(),314,736,288):SetSelectedIndex(Diff.index()-1);local diffSel=Diff.index()-1
   o.diffPoll=function()
    local c=o.controls.Diff;if c:IsOpen()then return end;local i=c:GetSelectedIndex()
    if i~=diffSel and i>=0 then diffSel=i;local n=Diff.set(i+1);local pf=1;if Diff.enemyPower then local okP,v=pcall(Diff.enemyPower);if okP and tonumber(v)then pf=tonumber(v)end end -- job 1410b
     log('COMPANION_DIFFICULTY '..n..' enemy power x'..string.format('%g',pf));o.message='Zorluk: '..n..' - sadece rakibin yapay zekasi (can / hasar degismez)'.. -- job 1471
     (_G.GokuVanilla and' (F1 vanilla modunda NORMAL oynanir)'or'')end
   end
  end
  -- job 1355 COMPANION_DR: damage reduction for the NEXT spawn (friend or enemy): preset list or free input (comma or dot);
  -- effective = min(form passive + N, X), F1 / P vanilla mode min(N, X); last values in Mods/GokuMod/companion_dr.txt
  if okDR then
   local n0,x0=DR.load();local nOpt,xOpt={},{}
   for _,v in ipairs(DR.STEPS_N)do nOpt[#nOpt+1]='HASAR AZALTMA: %'..DR.fmt(v)end
   for _,v in ipairs(DR.CAPS)do xOpt[#xOpt+1]='SINIR: %'..DR.fmt(v)end
   local function near(list,v)local k=0;for i,x in ipairs(list)do if x<=v+1e-9 then k=i-1 end end;return k end
   combo('DRN',nOpt,18,784,190):SetSelectedIndex(near(DR.STEPS_N,n0));input('DRNText',DR.fmt(n0),214,785,92)
   combo('DRCap',xOpt,314,784,190):SetSelectedIndex(near(DR.CAPS,x0));input('DRCapText',DR.fmt(x0),510,785,92)
   local nSel,xSel=o.controls.DRN:GetSelectedIndex(),o.controls.DRCap:GetSelectedIndex()
   o.drPoll=function()
    local cn,cx=o.controls.DRN,o.controls.DRCap;if cn:IsOpen()or cx:IsOpen()then return end
    local i=cn:GetSelectedIndex();if i~=nSel and i>=0 then nSel=i;local v=DR.fmt(DR.STEPS_N[i+1]);o.controls.DRNText:SetText(FText(v));o.message='Hasar azaltma: %'..v..' (sonraki spawn)'end
    local j=cx:GetSelectedIndex();if j~=xSel and j>=0 then xSel=j;local v=DR.fmt(DR.CAPS[j+1]);o.controls.DRCapText:SetText(FText(v));o.message='Sinir: %'..v..' (sonraki spawn)'end
   end
   o.drRead=function()
    local x=DR.clampX(str(o.controls.DRCapText:GetText()));assert(x,'SINIR % sayi olmali (or. 99 veya 99.999999)')
    local n=DR.clampN(str(o.controls.DRNText:GetText()),x);assert(n,'HASAR AZALTMA % sayi olmali (0 - sinir)')
    n,x=DR.save(n,x);o.controls.DRNText:SetText(FText(DR.fmt(n)));o.controls.DRCapText:SetText(FText(DR.fmt(x)));return n,x
   end
  end
  -- job 1365 ENEMY_BEAM: enemies / sparring partner beams on or off (Mods/GokuMod/companion_enemy_beam.txt), applies at once
  if okDiff and Diff.enemyBeam then
   local ebText;local function ebLabel()return'RAKIP ISIN: '..(Diff.enemyBeam()and'ACIK'or'KAPALI')end
   ebText=button('EnemyBeam',ebLabel(),18,832,280,function()local on=Diff.setEnemyBeam(not Diff.enemyBeam());ebText:SetText(FText(ebLabel()))
    log('COMPANION_MENU enemy beam '..(on and'on'or'off'));o.message=on and'Rakip isin saldirisi ACIK'or'Rakip isin saldirisi KAPALI (sadece yakin dovus)'end)
  end
  -- job 1374 ENEMY_RUSH: enemies / sparring partner Sparking Zero rush on or off (Mods/GokuMod/companion_enemy_rush.txt), applies at once
  if okDiff and Diff.enemyRush then
   local erText;local function erLabel()return'RAKIP RUSH: '..(Diff.enemyRush()and'ACIK'or'KAPALI')end
   erText=button('EnemyRush',erLabel(),314,832,288,function()local on=Diff.setEnemyRush(not Diff.enemyRush());erText:SetText(FText(erLabel()))
    log('COMPANION_MENU enemy rush '..(on and'on'or'off'));o.message=on and'Rakip rush saldirisi ACIK'or'Rakip rush saldirisi KAPALI (sadece yakin dovus)'end)
  end
  -- Claude 2026-11-14 job 1456 GUC DENGESI + RAKIP DONUSUM CANI here (moved from AYARLAR > YOLDAS): same files, goku_companion_ai reads them every 1 s
  do local BF,RF='Mods/GokuMod/companion_balance.txt','Mods/GokuMod/companion_rivalrefill.txt'
   local function rd(p)local v;pcall(function()local f=io.open(p,'r');if f then v=f:read('*l');f:close()end end);return v end
   local function wr(p,s)local okW=pcall(function()local f=assert(io.open(p,'w'));f:write(s);f:close()end);return okW end
   local MODES={'brutal','long','long2','rival'};local BAL={'GUC DENGESI: ACIMASIZ','GUC DENGESI: UZUN DOVUS (RAKIP)','GUC DENGESI: UZUN DOVUS (IKI TARAF)','GUC DENGESI: REKABET'}
   local function balIdx()local v=((rd(BF))or''):lower():match('^%s*(%S*)')or'';for i,m in ipairs(MODES)do if m==v then return i-1 end end;return 0 end
   combo('Balance',BAL,18,880,584):SetSelectedIndex(balIdx());local balSel=balIdx()
   o.balPoll=function()local c=o.controls.Balance;if c:IsOpen()then return end;local i=c:GetSelectedIndex()
    if i~=balSel and i>=0 then balSel=i;wr(BF,MODES[i+1]);log('COMPANION_MENU power balance '..MODES[i+1]);o.message=BAL[i+1]end end
   local function rrOn()return not(((rd(RF))or''):lower():match('off'))end
   local function rrLabel()return rrOn()and'RAKIP DONUSUM CANI: TAM'or'RAKIP DONUSUM CANI: KORUNUR'end
   local FF='Mods/GokuMod/companion_rivalform.txt' -- job 1456b RAKIP DONUSUMU here too (rival follows the player's form; no file = ACIK)
   local function rfOn()local v=(rd(FF)or''):lower();return not(v:find('off',1,true)or v:find('kapali',1,true))end
   local function rfLabel()return rfOn()and'RAKIP DONUSUMU: ACIK'or'RAKIP DONUSUMU: KAPALI'end
   local rfText;rfText=button('RivalForm',rfLabel(),314,928,288,function()wr(FF,rfOn()and'off'or'on');rfText:SetText(FText(rfLabel()));log('COMPANION_MENU rival form follow '..(rfOn()and'on'or'off'));o.message=rfLabel()end)
   local DF='Mods/GokuMod/companion_rivalfollow.txt' -- job 1456c RAKIP TAKIBI: ESITLE (match, default) | SADECE YUKSEL (up)
   local function dfUp()local v=(rd(DF)or''):lower();return v:find('up',1,true)~=nil end
   local function dfLabel()return dfUp()and'RAKIP TAKIBI: SADECE YUKSEL'or'RAKIP TAKIBI: ESITLE'end
   local dfText;dfText=button('RivalFollow',dfLabel(),18,976,584,function()wr(DF,dfUp()and'match'or'up');dfText:SetText(FText(dfLabel()));log('COMPANION_MENU rival follow '..(dfUp()and'up'or'match'));o.message=dfLabel()end)
   local rrText;rrText=button('RivalRefill',rrLabel(),18,928,280,function()wr(RF,rrOn()and'off'or'on');rrText:SetText(FText(rrLabel()));log('COMPANION_MENU rival refill '..(rrOn()and'on'or'off'));o.message=rrLabel()end)
  end
  -- Claude 2026-11-14 job 1480 YAPAY ZEKA: STANDART (default, no file) | ALTERNATIF AI (Mods/GokuMod/companion_altai.txt = alt): the rivals
  --  fight with Ayazum's mechanics in our own AI (goku_companion_ai reads the file every 1 s, applies at once, global for every rival)
  do local AF='Mods/GokuMod/companion_altai.txt'
   local function afOn()local v;pcall(function()local f=io.open(AF,'r');if f then v=f:read('*l');f:close()end end);return tostring(v or''):lower():find('alt',1,true)~=nil end
   local function afLabel()return afOn()and'YAPAY ZEKA: ALTERNATIF AI'or'YAPAY ZEKA: STANDART'end
   local afText;afText=button('AltAI',afLabel(),18,1024,280,function()local on=not afOn();local okW=pcall(function()local f=assert(io.open(AF,'w'));f:write(on and'alt'or'standard');f:close()end);assert(okW,'Ayar dosyasi yazilamadi')
    afText:SetText(FText(afLabel()));log('COMPANION_MENU rival AI '..(on and'alternative (Ayazum style)'or'standard'));o.message=on and'Rakip yapay zekasi: ALTERNATIF AI (Ayazum dovus tarzi, kendi imza saldirilari)'or'Rakip yapay zekasi: STANDART'end)
  end
  -- Claude 2026-11-14 job 1486 RAKIP PASIFLERI: ACIK (default, no file) | KAPALI (Mods/GokuMod/companion_passives.txt = off): every Numpad 3
  --  companion (rivals AND friends) uses its own hero passives + the passives of its current form (UI / MUI dodge, Goku 20 % dodge, ...);
  --  KAPALI = all companion passives off (goku_companion_passives reads the file every 1 s). MODU SIFIRLA removes the file.
  do local PF='Mods/GokuMod/companion_passives.txt'
   local function pfOn()local v;pcall(function()local f=io.open(PF,'r');if f then v=f:read('*l');f:close()end end);v=tostring(v or''):lower();return not(v:find('off',1,true)or v:find('kapali',1,true))end
   local function pfLabel()return pfOn()and'RAKIP PASIFLERI: ACIK'or'RAKIP PASIFLERI: KAPALI'end
   local pfText;pfText=button('RivalPassives',pfLabel(),314,1024,288,function()local on=not pfOn();local okW=pcall(function()local f=assert(io.open(PF,'w'));f:write(on and'on'or'off');f:close()end);assert(okW,'Ayar dosyasi yazilamadi')
    pfText:SetText(FText(pfLabel()));log('COMPANION_MENU rival passives '..(on and'on'or'off'));o.message=on and'RAKIP PASIFLERI: ACIK - yoldaslar kendi kahraman ve form pasiflerini kullanir'or'RAKIP PASIFLERI: KAPALI - yoldaslar sadece kendi statlariyla dovusur'end)
  end
  -- Claude 2026-11-14 job 1498 RAKIP DONUSUM ANIMASYONU: ACIK (default, no file) | KAPALI (Mods/GokuMod/companion_transform_anim.txt = off):
  --  a companion's transformation plays the player's clips of that form (goku_companions reads the file every 1 s). MODU SIFIRLA removes it.
  do local TF='Mods/GokuMod/companion_transform_anim.txt'
   local function tfOn()local v;pcall(function()local f=io.open(TF,'r');if f then v=f:read('*l');f:close()end end);v=tostring(v or''):lower();return not(v:find('off',1,true)or v:find('kapali',1,true))end
   local function tfLabel()return tfOn()and'RAKIP DONUSUM ANIMASYONU: ACIK'or'RAKIP DONUSUM ANIMASYONU: KAPALI'end
   local tfText;tfText=button('RivalTransAnim',tfLabel(),18,1072,584,function()local on=not tfOn();local okW=pcall(function()local f=assert(io.open(TF,'w'));f:write(on and'on'or'off');f:close()end);assert(okW,'Ayar dosyasi yazilamadi')
    tfText:SetText(FText(tfLabel()));log('COMPANION_MENU rival transform animation '..(on and'on'or'off'));o.message=tfLabel()end)
  end
  o.status=label('Status','Hazir',18,1120,584,13);button('Close','KAPAT',18,1166,584,function()api.close(false)end) -- job 1456: 96 px lower, job 1456c: 48 more, job 1480: 48 more
  o.minePoll()
  pc:SetIgnoreMoveInput(true);o.move=true;pc:SetIgnoreLookInput(true);o.look=true;pc:DisableInput(pc);o.input=true
  if valid(prop(pawn,'InputComponent'))then pawn:DisableInput(pc);o.pawnInput=true end
  marker:SetPropertyValue('bIsFullyLoaded',true);pc:SetPropertyValue('bShowMouseCursor',true);w:AddToViewport(2000);ui:SetInputMode_GameAndUIEx(pc,nil,0,false);ui:SetFocusToGameViewport()
 end
 local function each(fn)local n=0;for _,e in ipairs(comp.list())do if not e.spar then local ok,r=pcall(fn,e);if ok and r then n=n+1 end end end;return n end
 local function now()local pc=helpers.GetPlayerController();local ok,t=pcall(function()return gs:GetTimeSeconds(pc)end);return ok and t or 0 end
 function api.allChosen()local t=now();return each(function(e)return e.menuForm and comp.transform(e,e.menuForm,t)end)..' karakter secili formuna donusuyor'end
 function api.allNext()local t=now();return each(function(e)local id=comp.nextForm(e);return id and comp.transform(e,id,t)end)..' karakter bir sonraki forma geciyor'end
 function api.allBase()local t=now();return each(function(e)local id=comp.baseForm(e);return id and comp.transform(e,id,t)end)..' karakter base forma donuyor'end
 local function dispatch(fn)Travel.queue(function()local ok,e=pcall(fn);if not ok then api.close(false);log('COMPANION_MENU '..tostring(e))end end)end
 local function typing()
  if not active then return false end
  for _,name in ipairs({'Follow','Height','Power','CPower','DRNText','DRCapText'})do local c=active.controls[name];if c and(c:HasKeyboardFocus()or c:HasFocusedDescendants())then return true end end
  for _,name in ipairs({'Hero','HCostume','Team','HTrans','Mine','Form','MCostume','MFlight','Diff','DRN','DRCap','Balance'})do local c=active.controls[name];if c and c:IsOpen()then return true end end
  return false
 end
 local function hotkey(fn,label)dispatch(function()log('COMPANION_MENU '..label..': '..tostring(fn()))end)end
 function api.start()
  local KB=require('goku_keybinds') -- CLAUDE 2650 KEYBINDS: Numpad 3 / 4 / 5 / 6 from keybinds.txt (no file = same keys)
  KB.reg('companionMenu',function()if not typing()then dispatch(open)end end)
  KB.reg('compChosen',function()if not typing()then hotkey(api.allChosen,'N4')end end)
  KB.reg('compNext',function()if not typing()then hotkey(api.allNext,'N5')end end)
  KB.reg('compBase',function()if not typing()then hotkey(api.allBase,'N6')end end)
  RegisterKeyBind(0x1B,function()if active then dispatch(function()api.close(false)end)end end)
  Travel.listen(function()api.close(true)end)
  Travel.loop(50,function()
   local o=active;if not o then return end
   local ok,e=pcall(function()
    if not valid(o.pc)or not valid(o.widget)or not valid(o.pawn)then api.close(false);return end
    if o.pc:GetWorld():GetFullName()~=o.world then api.close(true);return end
    local current=o.pc:K2_GetPawn();if not valid(current)or current:GetFullName()~=o.pawn:GetFullName()then api.close(false);return end
    o.heroPoll();o.minePoll();if o.diffPoll then o.diffPoll()end;if o.drPoll then o.drPoll()end;if o.teamPoll then o.teamPoll()end;if o.balPoll then o.balPoll()end -- job 1350 / 1355 / 1357 / 1456
    for _,row in ipairs(o.buttons)do
     local down=row.button:IsPressed()
     if row.pressed and not down and row.button:IsHovered()then
      local good,why=pcall(row.action);if not good then o.error=tostring(why):match(':%d+: (.+)$')or tostring(why)else o.error=nil end
      if active~=o then return end
      ui:DismissAllMenus();ui:SetInputMode_GameAndUIEx(o.pc,nil,0,false);ui:SetFocusToGameViewport()
     end;row.pressed=down
    end
    local e=o.sel and o.sel();local sp=e and comp.sparState(e)
    o.status:SetText(FText(o.error or((sp and('IDMAN: kalan can %'..sp..' | ')or'')..(o.message or('Karakter sayisi: '..#comp.list())))))
   end)
   if not ok then api.close(false);log('COMPANION_MENU '..tostring(e))end
  end)
 end
 return api
end
return M
