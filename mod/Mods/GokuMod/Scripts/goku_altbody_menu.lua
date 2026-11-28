-- Claude 2026-11-20 job 1899 GOKU_ALTBODY_F2 (user: 'benim demek istedigim bu alternatif vucut seciliyken F2'deki kostum menusunde bizim bu
--  modele uyarladigimiz o 3 kostumu secelim demek istemistim, ayarlar menusunden degil'). GokuMod state (F2 = WBP_GokuCostumes4 wheel).
--  AYARLAR > OYNANIS > GORSEL 'Goku vucut' is only NORMAL / ALTERNATIF now. While ALTERNATIF is on and Goku is in SSJ, the F2 costume menu
--  shows exactly the 3 costumes of the alternative body (runtime cards Form_AltBodyGi / Form_AltBodyYarim / Form_AltBodyCiplak with the
--  Mods/GokuMod/Icons/altbody_*.png pictures); every other card is collapsed. Picking one writes Mods/GokuMod/goku_body.txt (alt_gi | alt |
--  alt_ciplak, read live by GokuVisualPreview goku_altbody.lua) + Mods/GokuMod/goku_altbody_costume.txt (the last alt costume, used when the
--  setting is switched back to ALTERNATIF); the wardrobe goes to Original (the alt body is worn with the Original costume slot).
--  Other forms (or NORMAL): the menu is exactly as before; in another form with ALTERNATIF on, one hint line names the forms with the alt body (job 1962).
-- Claude 2026-11-20 job 1905 (user: 'gorseller kucuk ya'): the card picture was drawn at the 32 x 32 default brush size. Cards now take the size of
--  the LARGEST costume card of the menu (not the first one), the picture brush is the largest square that fits the card (centred, no padding,
--  no stretching), and the pictures are the tighter job 1904 renders (altbody2_*.png: head to mid-thigh, like the other costume portraits).
-- Claude 2026-11-21 job 1962 GOKU_ALTBODY20 (user: 'bu alternatif vucudu god ve ui haric canon formlara ekle'): the 3 cards are shown in every Goku
--  form that has the alt body: Base, SSJ, SSJ2, SSJ3, SSB, MUI (list written by GokuVisualPreview goku_altbody.lua into
--  Mods/GokuMod/goku_altbody_forms.txt from the meshes it really has; default = that list). SSG, UI, SSJ4: normal list + one hint line.
local M={FILE='Mods/GokuMod/goku_body.txt',MEM='Mods/GokuMod/goku_altbody_costume.txt',FORMS={SSJ=true,Base=true,SSJ2=true,SSJ3=true,SSB=true,MUI=true},
 FORMS_FILE='Mods/GokuMod/goku_altbody_forms.txt',ORDER={'Base','SSJ','SSJ2','SSJ3','SSB','MUI'},
 HINT_SSJ='ALTERNATIF vucut kostumleri (tum kostumler icin Ayarlar > Goku vucut: NORMAL)',
 HINT_OTHER='ALTERNATIF vucut bu formda yok (sadece BASE, SSJ, SSJ2, SSJ3, SSB, MUI) - bu formda normal vucut ve normal kostumler'}
M.LABEL={Base='BASE'}
M.ROWS={
 {name='AltBodyGi',value='alt_gi',title='ORIJINAL GI',icon='Mods/GokuMod/Icons/altbody2_gi.png'},
 {name='AltBodyYarim',value='alt',title='YARISI YIRTIK',icon='Mods/GokuMod/Icons/altbody2_yarim.png'},
 {name='AltBodyCiplak',value='alt_ciplak',title='TAMAMEN YIRTIK',icon='Mods/GokuMod/Icons/altbody2_ciplak.png'}}
M.BY={};M.BYVALUE={};for _,r in ipairs(M.ROWS)do M.BY[r.name]=r;M.BYVALUE[r.value]=r end
M.BYVALUE.alt_yarim=M.BY.AltBodyYarim
local function word(p)local f=io.open(p,'r');if not f then return nil end;local v=f:read('*l');f:close();return type(v)=='string'and v:lower():match('^%s*([%w_]+)')or nil end
local function put(p,v)local ok=pcall(function()local f=io.open(p,'w');if f then f:write(v);f:close()end end);return ok end
-- the alt row of the setting, or nil = NORMAL
function M.row()return M.BYVALUE[word(M.FILE)or'normal']end
function M.on()return M.row()~=nil end
-- job 1962: forms with the alt body = goku_altbody_forms.txt (written by GokuVisualPreview), else M.FORMS
function M.forms()
 local f=io.open(M.FORMS_FILE,'r');local v=f and f:read('*l');if f then f:close()end
 if type(v)~='string'or not v:find('%w')then return M.FORMS end
 local t={};for w in v:gmatch('[%w_]+')do t[w]=true end;return t
end
function M.hint()
 local t=M.forms();local names={}
 for _,f in ipairs(M.ORDER)do if t[f]then names[#names+1]=M.LABEL[f]or f end end
 local s='ALTERNATIF vucut bu formda yok (sadece '..table.concat(names,', ')..') - bu formda normal vucut ve normal kostumler'
 return s
end
function M.active(family,form)return M.on()and family=='Goku'and M.forms()[form]==true end
-- wheel rows: the wardrobe rows (same tables, live 'disabled') + the 3 alt rows at the end
function M.rows(base)local out={};for i,r in ipairs(base)do out[i]=r end;for _,r in ipairs(M.ROWS)do out[#out+1]=r end;return out end
function M.isAlt(name)return M.BY[name]~=nil end
function M.choose(name)
 local r=M.BY[name];if not r then return false end
 put(M.FILE,r.value);put(M.MEM,r.value);return true
end
function M.current()local r=M.row();return r and r.name or nil end
-- Claude 2026-11-21 job 2050 ALTBODY_KEY (user: 'vucut modlari arasinda gecis yapmak icin onu B tusuna tasi'): B = Goku vucut NORMAL <-> ALTERNATIF.
--  Same write as the AYARLAR > OYNANIS > GORSEL 'Goku vucut' row (goku_settings_panel NEW.gokuBody.flip): ALTERNATIF -> 'normal'; NORMAL -> the last F2
--  alt costume (goku_altbody_costume.txt; alt_gi when missing / unknown). GokuVisualPreview goku_altbody.lua re-reads goku_body.txt within 2 s and
--  its main.lua tick swaps the body live (same path as the settings row). Toast 'Goku vucut: NORMAL' / 'Goku vucut: ALTERNATIF', + ' (bu formda yok)'
--  when ALTERNATIF is chosen in a form without the alt body (SSG, UI, SSJ4, the other Goku forms, other characters).
--  GokuMod state on purpose: photo mode (this state) already binds B (face -1 while photo mode is open) and two Lua states on one key crashed
--  UE4SS before. The key callback only queues (job 1534 KEY_THREAD); on the game thread B does nothing with the photo / debug camera, during
--  travel, with Ctrl / Shift / Alt held, while a cursor is shown (F1 settings, F2 / T wheels, Ki menu, any text box, pause menu), while a
--  transformation (GokuRuntimeLibraryV22 flag) or a fusion dance runs, and within 0.35 s of the last switch.
M.KEY=0x42;M.DEBOUNCE=.35;M.TOAST='Mods/GokuKameMenu/toast.txt';M.SLOT='gokubody'
M.ALT_VALUES={alt_gi=true,alt=true,alt_yarim=true,alt_ciplak=true}
M.MODS={'LeftControl','RightControl','LeftShift','RightShift','LeftAlt','RightAlt'}
-- flips goku_body.txt exactly like the settings row; returns true = ALTERNATIF now
function M.flip()
 if M.on()then put(M.FILE,'normal');return false end
 local m=word(M.MEM);put(M.FILE,M.ALT_VALUES[m or'']and m or'alt_gi');return true
end
function M.hasAlt(family,form)return family=='Goku'and M.forms()[form or'Base']==true end
function M.keyText(alt,family,form)
 if not alt then return'Goku vucut: NORMAL'end
 return M.hasAlt(family,form)and'Goku vucut: ALTERNATIF'or'Goku vucut: ALTERNATIF (bu formda yok)'
end
local function keyToast(t)pcall(function()local f=io.open(M.TOAST,'a');if f then f:write('@'..M.SLOT..'@'..t..'|.6,.9,1|3\n');f:close()end end)end
local keyNames={}
local function kvalid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function kdown(pc,n)local k=keyNames[n];if not k then k={KeyName=FName(n)};keyNames[n]=k end;local d=false;pcall(function()d=pc:IsInputKeyDown(k)==true end);return d end
-- game thread; api = {travel, helpers, family(), form(), transforming(), busy()}; returns the toast text or the reason B was ignored
function M.press(api,now)
 local T=api.travel
 if T and T.cameraActive and T.cameraActive()then return nil,'camera'end
 if T and T.blocked and T.blocked()then return nil,'travel'end
 now=now or os.clock()
 if M.lastPress and now>=M.lastPress and now-M.lastPress<M.DEBOUNCE then return nil,'debounce'end
 local pc=api.helpers and api.helpers.GetPlayerController()
 if not kvalid(pc)then return nil,'no player'end
 local cur=false;pcall(function()cur=pc:GetPropertyValue('bShowMouseCursor')==true end);if cur then return nil,'cursor'end
 local kbm=false;pcall(function()kbm=package.loaded.goku_keybinds~=nil and package.loaded.goku_keybinds.hasMods('altBody')==true end) -- CLAUDE 2650 KEYBINDS -- CLAUDE 2652 KEYBINDS_LIVE
 if not kbm then for _,m in ipairs(M.MODS)do if kdown(pc,m)then return nil,'modifier'end end end
 for _,k in ipairs({'transforming','busy'})do local f=api[k];if f then local ok,v=pcall(f);if ok and v==true then return nil,k end end end
 M.lastPress=now
 local alt=M.flip()
 pcall(function()require('goku_cloth_cue').cue('b')end) -- Claude 2026-11-21 job 2131 DB_CLOTH: B body NORMAL <-> ALTERNATIF = one clothing sound (SESLER DRAGON BALL only)
 local fam,form;if api.family then pcall(function()fam=api.family()end)end;if api.form then pcall(function()form=api.form()end)end
 local t=M.keyText(alt,fam,form);keyToast(t);return t
end
function M.initKey(api)
 if M.keyBound then return true end
 local log=api.log or function()end;local T=api.travel
 local ok,e=pcall(function()require('goku_keybinds').reg('altBody',function() -- CLAUDE 2650 KEYBINDS (no file = B)
  if T and T.cameraActive and T.cameraActive()then return end -- cached flag, pure Lua (job 1534)
  T.queue(function()local ok2,t,why=pcall(M.press,api);if not ok2 then log('ALTBODY_KEY '..tostring(t))elseif t then log('ALTBODY_KEY B -> '..t)else log('ALTBODY_KEY B yok sayildi: '..tostring(why))end end,'goku_altbody_key')
 end)end)
 M.keyBound=ok
 log('ALTBODY_KEY B '..(ok and'hazir: Goku vucut NORMAL / ALTERNATIF'or('baglanamadi '..tostring(e))))
 return ok
end
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function L(s)local f=rawget(_G,'GokuL');if type(f)=='function'then local ok,t=pcall(f,s);if ok and type(t)=='string'then return t end end;return s end
-- F2 open (inside the costume_scroll wrap, before its layout): env = {family=, form=, fileTexture=fn(rel)->tex, log=}
function M.prepare(w,env)
 local mode=M.active(env.family,env.form)and'alt'or((M.on()and env.family=='Goku')and'hint'or'normal')
 if mode=='normal'then return mode end
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent()
 local font,size,y0=nil,nil,nil;local have={}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if valid(c)then
   local n=c:GetFName():ToString();have[n]=c
   if not font and c:GetClass():GetFName():ToString()=='TextBlock'then pcall(function()font=c:GetPropertyValue('Font')end)end
   local card=n:match('^Form_(%w+)$')
   if card and not M.BY[card]then
    pcall(function()local s=c:GetPropertyValue('Slot');local z,p=s:GetSize(),s:GetPosition();if z.X>0 and z.Y>0 and(not size or z.X*z.Y>size.X*size.Y)then size={X=z.X,Y=z.Y}end;if not y0 or p.Y<y0 then y0=p.Y end end) -- job 1905: largest card
    if mode=='alt'then pcall(function()c:SetVisibility(1)end)end
   elseif mode=='alt'and(n:match('^Caption_(%w+)$')and not M.BY[n:match('^Caption_(%w+)$')])then pcall(function()c:SetVisibility(1)end)end
  end
 end
 size=size or{X=200,Y=228};y0=y0 or 150
 local function text(name,s,x,y,wd,rgb,just)
  local t=have[name]
  if not valid(t)then
   t=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName(name),0,0,false,false,nil);if not valid(t)then return end
   if font then pcall(function()local fo=t:GetPropertyValue('Font');fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName;fo.Size=math.min(22,font.Size or 20);t:SetFont(fo)end)end
   local sl=canvas:AddChildToCanvas(t);pcall(function()sl:SetSize({X=wd,Y=34});sl:SetPosition({X=x,Y=y});sl:SetZOrder(6)end)
   have[name]=t
  end
  pcall(function()t:SetText(FText(s));if just then t:SetJustification(just)end;t:SetColorAndOpacity({SpecifiedColor={R=rgb[1],G=rgb[2],B=rgb[3],A=1},ColorUseRule=0});t:SetVisibility(3)end)
  return t
 end
 if mode=='hint'then text('AltBodyHint',M.hint(),60,math.max(20,y0-56),1800,{1,.8,.35},0);return mode end -- job 1962: lists the alt-body forms
 text('AltBodyHint',M.HINT_SSJ,60,math.max(20,y0-56),1800,{.55,.85,1},0)
 local made=0
 for i,r in ipairs(M.ROWS)do
  if not valid(have['Form_'..r.name])then
   local x,y=60+(i-1)*(size.X+40),y0
   local b=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_'..r.name),0,0,false,false,nil)
   if valid(b)then
    pcall(function()b:SetPropertyValue('IsFocusable',false)end);pcall(function()b:SetBackgroundColor({R=0,G=0,B=0,A=0})end)
    local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName(r.name..'Portrait'),0,0,false,false,nil)
    if valid(img)then b:SetContent(img);local tex=env.fileTexture and env.fileTexture(r.icon);if valid(tex)then pcall(function()img:SetBrushFromTexture(tex,true)end)end
     local side=math.min(size.X,size.Y);pcall(function()img:SetBrushSize({X=side,Y=side})end) -- job 1905: square picture as big as the card allows (default brush = 32 x 32), no stretching
     pcall(function()local bs=img.Slot or img:GetPropertyValue('Slot');bs:SetHorizontalAlignment(2);bs:SetVerticalAlignment(2);bs:SetPadding({Left=0,Top=0,Right=0,Bottom=0})end) end
    local s=canvas:AddChildToCanvas(b);pcall(function()s:SetSize(size);s:SetPosition({X=x,Y=y});s:SetZOrder(5)end)
    text('Caption_'..r.name,r.title,x-20,y+size.Y+4,size.X+40,(M.current()==r.name)and{1,.85,.25}or{1,1,1},1)
    made=made+1
   end
  end
 end
 if env.log and not M.logged then M.logged=true;env.log('ALTBODY_F2 '..mode..' cards='..made..' size='..math.floor(size.X)..'x'..math.floor(size.Y))end
 return mode
end
return M
