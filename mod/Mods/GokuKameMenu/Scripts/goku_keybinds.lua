-- Claude 2026-11-23 job 2650 KEYBINDS (user 23.11 21:34 'ayarlara kisa yol menusu de ekle, F1 (ayarlar menusu) haric butun kisa yollari
--  degistirebilecegimiz menu olsun'): one key table for every global mod hotkey. The same file is copied into GokuMod/Scripts,
--  GokuKameMenu/Scripts and GokuVisualPreview/Scripts (three Lua states); all three read Mods/GokuMod/keybinds.txt.
-- File: one 'action=KEY' line per changed key, KEY = [Ctrl+][Shift+][Alt+]<key> (e.g. senzu=J, potara=Ctrl+Shift+1). No file / no line =
--  the default key of M.ACTIONS (the keys of before this job, unchanged). Written by AYARLAR > KISAYOLLAR (goku_settings_panel).
-- Job 2652 LIVE (user 24.11 12:03 'kisayollari oyunu bastan baslatmadan guncellemenin bir yolu yok mu'): every change applies live, no
--  restart. M.reg keeps the RegisterKeyBind of the action's DEFAULT key exactly as before (registered once at load, never at runtime);
--  its callback only runs while the action is still on its default key (M.firesDefault: the cached table, pure Lua on the input
--  thread). An action moved to another key is polled by its own Lua state: IsInputKeyDown(new key) + exact Ctrl / Shift / Alt, rising
--  edge, ~30 Hz, the same callback. The 30 ms poll loop exists only while this state has a moved action (a 500 ms shared watcher starts
--  it and it stops itself) = no polling at all with default keys. Z / N / J / Alt+4 were polled before and stay as they are.
-- Rules: F1 (AYARLAR) can never be assigned; Escape / mouse buttons 1-2 are not offered. Two actions on the same key + modifiers =
--  CAKISMA: the panel warns, and every changed key in a clash falls back to its default until the clash is gone (defaults never clash).
local M={FILE='Mods/GokuMod/keybinds.txt',REFRESH=1,VERSION=2652,POLL_MS=30,WATCH_MS=500}
-- token, virtual key (RegisterKeyBind), UE FKey name (IsInputKeyDown), shown text
local K={}
local function key(tok,vk,ue,show)K[#K+1]={tok=tok,vk=vk,ue=ue,show=show or tok}end
for c=65,90 do local l=string.char(c);key(l,c,l)end
local DIG={'Zero','One','Two','Three','Four','Five','Six','Seven','Eight','Nine'}
for d=0,9 do key(tostring(d),48+d,DIG[d+1])end
for f=1,12 do key('F'..f,111+f,'F'..f)end
for d=0,9 do key('Num'..d,96+d,'NumPad'..DIG[d+1],'Numpad '..d)end
key('NumMul',0x6A,'Multiply','Numpad *');key('NumAdd',0x6B,'Add','Numpad +');key('NumSub',0x6D,'Subtract','Numpad -')
key('NumDec',0x6E,'Decimal','Numpad .');key('NumDiv',0x6F,'Divide','Numpad /')
key('Space',0x20,'SpaceBar');key('Tab',0x09,'Tab');key('Enter',0x0D,'Enter');key('Backspace',0x08,'BackSpace')
key('Insert',0x2D,'Insert');key('Delete',0x2E,'Delete');key('Home',0x24,'Home');key('End',0x23,'End')
key('PageUp',0x21,'PageUp');key('PageDown',0x22,'PageDown')
key('Left',0x25,'Left');key('Up',0x26,'Up');key('Right',0x27,'Right');key('Down',0x28,'Down');key('CapsLock',0x14,'CapsLock')
key('Tilde',0xC0,'Tilde','`');key('Minus',0xBD,'Hyphen','-');key('Equals',0xBB,'Equals','=');key('LBracket',0xDB,'LeftBracket','[')
key('RBracket',0xDD,'RightBracket',']');key('Backslash',0xDC,'Backslash','\\');key('Semicolon',0xBA,'Semicolon',';')
key('Apostrophe',0xDE,'Apostrophe',"'");key('Comma',0xBC,'Comma',',');key('Period',0xBE,'Period','.');key('Slash',0xBF,'Slash','/')
key('Mouse3',0x04,'MiddleMouseButton','Mouse 3');key('Mouse4',0x05,'ThumbMouseButton','Mouse 4');key('Mouse5',0x06,'ThumbMouseButton2','Mouse 5')
M.KEYS=K
local BY={}
for _,k in ipairs(K)do BY[k.tok:lower()]=k;BY[k.ue:lower()]=BY[k.ue:lower()]or k end
BY.spacebar=BY.space;BY.esc=nil;BY.numpad0=BY.num0
for d=0,9 do BY['numpad'..d]=BY['num'..d]end
M.MODS={'ctrl','shift','alt'}
M.MOD_SHOW={ctrl='Ctrl',shift='Shift',alt='Alt'}
M.MOD_UE={ctrl={'LeftControl','RightControl'},shift={'LeftShift','RightShift'},alt={'LeftAlt','RightAlt'}}
M.MOD_KEY={ctrl='CONTROL',shift='SHIFT',alt='ALT'} -- UE4SS ModifierKey names
M.GROUPS={'MENULER','KARAKTER','DOVUS','YOLDAS'}
-- id, Lua state, default, group, row label, live, info. The defaults are the keys of the live code before job 2650.
M.ACTIONS={
 {id='costume',st='GokuMod',def='F2',g=1,label='KOSTUM MENUSU',info='Kostum menusunu acar / kapatir.'},
 {id='charSelect',st='GokuMod',def='F3',g=1,label='KARAKTER SECIMI',info='Karakter secim menusunu acar / kapatir.'},
 {id='formWheel',st='GokuMod',def='T',g=1,label='FORM MENUSU',info='Form menusunu acar / kapatir.'},
 {id='photo',st='GokuMod',def='Delete',g=1,label='FOTOGRAF MODU',info='Fotograf modunu acar. Tus Ctrl olmadan atanmissa Ctrl ile birlikte: canli kamera.'},
 {id='faceMenu',st='GokuMod',def='PageDown',g=1,label='BEKLEME YUZU MENUSU',info='Bekleme yuzu menusunu acar.'},
 {id='customization',st='GokuVisualPreview',def='PageUp',g=1,label='KARAKTER OZELLESTIRME',info='Karakter ozellestirme listesini acar / kapatir.'},
 {id='spawnMenu',st='GokuMod',def='Num0',g=1,label='CAGIRMA MENUSU',info='Yoldas / dusman cagirma menusunu acar.'},
 {id='companionMenu',st='GokuMod',def='Num3',g=1,label='YOLDAS MENUSU',info='Yoldas menusunu acar.'},
 {id='keyGuide',st='GokuKameMenu',def='Ctrl+F1',g=1,label='TUS REHBERI',info='Tus rehberini acar; tekrar basinca sonraki sayfa.'},
 {id='paint',st='GokuMod',def='Ctrl+F2',g=1,label='KOSTUM BOYAMA',info='Kostum boyama panelini acar / kapatir.'},
 {id='formNext',st='GokuMod',def='F8',g=2,label='SONRAKI FORM',info='Bir sonraki forma gecer.'},
 {id='formPrev',st='GokuMod',def='F9',g=2,label='ONCEKI FORM',info='Bir onceki forma gecer.'},
 {id='quickForm',st='GokuMod',def='Z',g=2,label='HIZLI FORM GECISI',live=true,info='Son iki form arasinda gecer.'},
 {id='vanilla',st='GokuMod',def='P',g=2,label='9 DAYS KARAKTERI',info='9 Days karakterine gecer / geri doner.'},
 {id='potara',st='GokuMod',def='Ctrl+Shift+1',g=2,label='POTARA FUZYONU',info='Anlik Vegito fuzyonu / ayrilma.'},
 {id='aura',st='GokuVisualPreview',def='F4',g=2,label='AURA AC / KAPA',info='Aurayi ve aura sesini acar / kapatir.'},
 {id='hud',st='GokuVisualPreview',def='F5',g=2,label='HUD GIZLE / GOSTER',info='Oyun arayuzunu gizler / gosterir.'},
 {id='quickTransform',st='GokuVisualPreview',def='F6',g=2,label='HIZLI DONUSUM',info='Donusum: DOGRUDAN / SINEMATIK.'},
 {id='battleDamage',st='GokuVisualPreview',def='F7',g=2,label='SAVAS HASARLI KIYAFET',info='Orijinal kostumun savas hasarli (DBSZ) halini acar / kapatir.'},
 {id='altBody',st='GokuMod',def='B',g=2,label='GOKU VUCUT',info='Goku vucut: NORMAL / ALTERNATIF.'},
 {id='tail',st='GokuMod',def='Ctrl+Shift+2',g=2,label='KUYRUK TAK / CIKAR',info='Saiyan kuyrugunu takar / cikarir.'},
 {id='senzu',st='GokuMod',def='H',g=3,label='SENZU YE',info='Senzu fasulyesi yer: can ve ki tamamen dolar.'},
 {id='radar',st='GokuKameMenu',def='M',g=3,label='EJDER RADARI',info='Ejder radarini acar / kapatir.'},
 {id='board',st='GokuKameMenu',def='N',g=3,label='RAKIP PANOSU',live=true,info='Rakip panosunu acar / kapatir.'},
 {id='comboEscape',st='GokuMod',def='G',g=3,label='KOMBODAN KACIS',info='Kombodan kacis: saldiranin arkasina isinlanir.'},
 {id='counter',st='GokuKameMenu',def='Alt+4',g=3,label='KARSI SALDIRI',live=true,info='Kacistan sonra karsi saldiri (Gogeta pasifi).'},
 {id='fastFlight',st='GokuKameMenu',def='Space',g=3,label='HIZLI UCUS (CIFT BAS)',info='Iki kez hizlica bas: hizli ucus.'},
 {id='warp',st='GokuMod',def='Ctrl+1',g=3,label='ANLIK ISINLANMA',info='Kilitli dusmana anlik isinlanma.'},
 {id='duo',st='GokuMod',def='J',g=3,label='CIFT SALDIRI',live=true,info='Yoldas yakindayken ikili saldiri.'},
 {id='compChosen',st='GokuMod',def='Num4',g=4,label='YOLDASLAR SECILI FORMA',info='Butun yoldaslar menude secili formlarina donusur.'},
 {id='compNext',st='GokuMod',def='Num5',g=4,label='YOLDASLAR SONRAKI FORMA',info='Butun yoldaslar bir sonraki forma gecer.'},
 {id='compBase',st='GokuMod',def='Num6',g=4,label='YOLDASLAR BASE FORMA',info='Butun yoldaslar base forma doner.'},
 {id='companionCmd',st='GokuMod',def='Num7',g=4,label='YOLDAS KOMUTU',info='Yoldas komutu: TAKIP / BEKLE / SALDIR / KORU.'},
 {id='dummy',st='GokuMod',def='Num8',g=4,label='ANTRENMAN MANKENI',info='Antrenman mankeni cagirir.'},
 {id='loyaltyPick',st='GokuMod',def='Alt+Num1',g=4,label='SADAKAT KOMUTU SEC',info='Sadakat komutunu secer.'},
 {id='loyaltyApply',st='GokuMod',def='Alt+Num2',g=4,label='SADAKAT KOMUTU UYGULA',info='Secili sadakat komutunu uygular.'},
 {id='weighted',st='GokuMod',def='Shift+F10',g=4,label='AGIRLIKLI KIYAFET',info='Agirlikli kiyafeti giyer / cikarir.'},
 {id='chamber',st='GokuMod',def='Shift+F11',g=4,label='ZAMAN ODASI',info='Hiperbolik Zaman Odasi (dovus disi).'},
}
M.BY_ID={};for i,a in ipairs(M.ACTIONS)do a.n=i;a.live=true;M.BY_ID[a.id]=a end -- job 2652: every action is live
-- parse 'Ctrl+Shift+2' -> {key=<K row>, ctrl=, shift=, alt=} | nil, why
function M.parse(s)
 if type(s)~='string'then return nil,'bos'end
 s=s:gsub('^%s+',''):gsub('%s+$','')
 if s==''then return nil,'bos'end
 local b={ctrl=false,shift=false,alt=false};local base
 local parts={};for p in(s..'+'):gmatch('(.-)%+')do parts[#parts+1]=p end
 for i,p in ipairs(parts)do
  local l=p:lower():gsub('%s','')
  if i<#parts and(l=='ctrl'or l=='control')then b.ctrl=true
  elseif i<#parts and l=='shift'then b.shift=true
  elseif i<#parts and l=='alt'then b.alt=true
  elseif i==#parts then base=BY[l]
  else return nil,'bilinmeyen: '..p end
 end
 if not base then return nil,'bilinmeyen tus'end
 b.key=base;return b
end
function M.format(b)
 if not b then return'-'end
 local t={};for _,m in ipairs(M.MODS)do if b[m]then t[#t+1]=M.MOD_SHOW[m]end end
 t[#t+1]=b.key.tok;return table.concat(t,'+')
end
function M.show(b)
 if not b then return'-'end
 local t={};for _,m in ipairs(M.MODS)do if b[m]then t[#t+1]=M.MOD_SHOW[m]end end
 t[#t+1]=b.key.show;return table.concat(t,'+')
end
function M.sig(b)if not b then return''end;return(b.ctrl and'c'or'')..(b.shift and's'or'')..(b.alt and'a'or'')..'|'..b.key.vk end
function M.same(a,b)return a~=nil and b~=nil and M.sig(a)==M.sig(b)end
function M.hasModsB(b)return b~=nil and(b.ctrl or b.shift or b.alt)==true end
-- F1 is AYARLAR: never assignable (any modifier), except the key guide's own default Ctrl+F1
function M.refused(b,id)
 if not b then return'bos'end
 if b.key.tok=='F1'then
  local a=id and M.BY_ID[id];if a and M.same(b,M.parse(a.def))then return nil end
  return'F1 AYARLAR menusune ayrildi'
 end
 return nil
end
for _,a in ipairs(M.ACTIONS)do a.defB=assert(M.parse(a.def),a.id)end
-- file -> overrides {id = binding} (unknown ids, bad keys and F1 are skipped), bad = list of skipped lines
function M.decode(text)
 local over,bad={},{}
 for line in(tostring(text or'')..'\n'):gmatch('(.-)\r?\n')do
  local l=line:gsub('%-%-.*$',''):gsub('#.*$','')
  local id,v=l:match('^%s*([%w_]+)%s*=%s*(.-)%s*$')
  if id then
   local a=M.BY_ID[id];local b=a and M.parse(v)
   if a and b and not M.refused(b,id)then if not M.same(b,a.defB)then over[id]=b end
   elseif v~=''then bad[#bad+1]=line end
  end
 end
 return over,bad
end
function M.encode(over)
 local out={'# Goku mod kisayollari (AYARLAR > KISAYOLLAR). Satir yoksa varsayilan tus.'}
 for _,a in ipairs(M.ACTIONS)do local b=over[a.id];if b and not M.same(b,a.defB)then out[#out+1]=a.id..'='..M.format(b)end end
 return table.concat(out,'\n')..'\n'
end
function M.readFile()
 local f=io.open(M.FILE,'r');if not f then return{},{}end
 local s=f:read('*a')or'';f:close();return M.decode(s)
end
function M.writeFile(over)
 local f=io.open(M.FILE,'w');if not f then return false end
 f:write(M.encode(over));f:close();M.cacheAt=nil;return true
end
-- stored = default + override per action; clash = ids sharing a stored key; effective = stored, but every override inside a clash falls
--  back to its default (repeated until no clash is left; defaults never clash, so this always ends)
function M.resolve(over)
 over=over or{}
 local stored,eff,from={},{},{}
 for _,a in ipairs(M.ACTIONS)do stored[a.id]=over[a.id]or a.defB;eff[a.id]=stored[a.id];from[a.id]=over[a.id]and'user'or'def'end
 -- clash: the same key + modifiers, or (job 2652) the same key where one side is a DEFAULT key without modifiers (its RegisterKeyBind
 --  also fires with Ctrl / Shift / Alt held) and the other side is a changed key with modifiers. Two defaults never clash.
 local function groups(map,user)
  local clash={};local A=M.ACTIONS
  local function add(x,y)clash[x]=clash[x]or{};table.insert(clash[x],y)end
  for i=1,#A do local a=A[i];local x=map[a.id]
   for j=i+1,#A do local b=A[j];local y=map[b.id]
    if x.key.vk==y.key.vk then
     local hit=M.sig(x)==M.sig(y)
     if not hit then
      hit=(not M.hasModsB(x)and not user(a.id)and M.hasModsB(y)and user(b.id))or(not M.hasModsB(y)and not user(b.id)and M.hasModsB(x)and user(a.id))
     end
     if hit then add(a.id,b.id);add(b.id,a.id)end
    end
   end
  end
  return clash
 end
 local clash=groups(stored,function(id)return over[id]~=nil end)
 for _=1,#M.ACTIONS+1 do
  local c=groups(eff,function(id)return from[id]=='user'end);local changed=false
  for id in pairs(c)do if from[id]=='user'then eff[id]=M.BY_ID[id].defB;from[id]='fallback';changed=true end end
  if not changed then break end
 end
 return{stored=stored,eff=eff,clash=clash,from=from,over=over}
end
-- cached state of this Lua state (file re-read at most every REFRESH s); M.BOOT = what this state saw when it started (= registered keys)
function M.state()
 local now=os.clock()
 if not M.cache or not M.cacheAt or now-M.cacheAt>=M.REFRESH or now<M.cacheAt then
  local ok,over=pcall(M.readFile);M.cache=M.resolve(ok and over or{});M.cacheAt=now
 end
 return M.cache
end
M.BOOT=M.state()
function M.get(id)local s=M.state();return s.eff[id]end
function M.boot(id)return M.BOOT.eff[id]end
function M.overridden(id)local s=M.state();return s.over[id]~=nil end
function M.hasMods(id)return M.hasModsB(M.get(id))end
function M.bootMods(id)return M.hasModsB(M.boot(id))end
-- UE FKey name for a polled key; fallback = the site's own name (its old key file) when the action is not changed in keybinds.txt
function M.ue(id,fallback)
 local s=M.state();local b=s.eff[id]
 if fallback and(not s.over[id]or s.from[id]~='user')then return fallback end
 return b and b.key.ue or fallback
end
-- polled keys: the modifiers held must be exactly the binding's (Ctrl / Shift / Alt, left or right); down(pc, ueName) optional
function M.modsHeld(pc,id,down)
 local b=M.get(id);if not b then return true end
 down=down or function(p,n)local ok,v=pcall(function()return p:IsInputKeyDown({KeyName=FName(n)})end);return ok and v==true end
 for _,m in ipairs(M.MODS)do
  local held=false;for _,n in ipairs(M.MOD_UE[m])do if down(pc,n)then held=true;break end end
  if held~=(b[m]==true)then return false end
 end
 return true
end
function M.modKeys(b)
 local t={};if not b then return t end
 for _,m in ipairs(M.MODS)do if b[m]then local v=type(ModifierKey)=='table'and ModifierKey[M.MOD_KEY[m]];if v~=nil then t[#t+1]=v end end end
 return t
end
-- job 2652: RegisterKeyBind of the DEFAULT key (as before this job when nothing is changed); the callback runs only while the action
--  is on its default key. M.cache is read without touching the file (input thread); the watcher / panel refresh it on the game thread.
M.registered={};M.fns={}
function M.firesDefault(id)
 local s=M.cache;local a=M.BY_ID[id];if not s or not a then return true end
 local e=s.eff[id];return e==nil or M.same(e,a.defB)
end
function M.reg(id,fn,fallbackVk)
 local a=id and M.BY_ID[id]
 if not a then return RegisterKeyBind(fallbackVk,fn)end
 M.fns[id]=fn;M.registered[id]=M.format(a.defB)
 local function gate(...)if M.firesDefault(id)then return fn(...)end end
 pcall(M.startWatch)
 if M.hasModsB(a.defB)then return RegisterKeyBind(a.defB.key.vk,M.modKeys(a.defB),gate)end
 return RegisterKeyBind(a.defB.key.vk,gate)
end
-- moved actions of THIS Lua state (it registered them): {id, b = new key, fn}; rebuilt only when M.cache changes
local pollCache,pollFor
function M.pollList()
 local s=M.state()
 if pollFor==s and pollCache then return pollCache end
 local out={}
 for id,fn in pairs(M.fns)do local e=s.eff[id];if e and not M.same(e,M.BY_ID[id].defB)then out[#out+1]={id=id,b=e,fn=fn}end end
 table.sort(out,function(x,y)return x.id<y.id end)
 pollCache,pollFor=out,s;return out
end
local downKeys={}
function M.down(pc,n)local k=downKeys[n];if not k then k={KeyName=FName(n)};downKeys[n]=k end;local ok,v=pcall(function()return pc:IsInputKeyDown(k)end);return ok and v==true end
local pollWas={}
M.stats={ticks=0,calls=0,fired=0}
-- one poll round: rising edge of key + exact modifiers; a new / changed key must be released once before it fires
function M.pollTick(pc,down)
 down=down or M.down
 local list=M.pollList()
 if #list==0 then pollWas={};return 0 end
 local nw,calls={},0
 for _,p in ipairs(list)do
  local key=p.id..'|'..M.sig(p.b)
  local d=down(pc,p.b.key.ue);calls=calls+1
  if d then for _,m in ipairs(M.MODS)do local h=false;for _,nm in ipairs(M.MOD_UE[m])do calls=calls+1;if down(pc,nm)then h=true;break end end;if h~=(p.b[m]==true)then d=false;break end end end
  local was=pollWas[key];if was==nil then was=true end
  nw[key]=d
  if d and not was then M.stats.fired=M.stats.fired+1;local ok,e=pcall(p.fn);if not ok then print('[GokuKeybinds] '..p.id..': '..tostring(e)..'\n')end end
 end
 pollWas=nw;M.stats.ticks=M.stats.ticks+1;M.stats.calls=M.stats.calls+calls
 return calls
end
function M.resetPoll()pollWas={};pollCache=nil;pollFor=nil end
-- player controller of this state, kept between rounds and dropped on a map change (no FindAllOf every 30 ms)
local pcKeep
local function player()
 if pcKeep then local ok,v=pcall(function()return pcKeep:IsValid()end);if ok and v==true then return pcKeep end;pcKeep=nil end
 local ok,pc=pcall(function()return require('UEHelpers').GetPlayerController()end)
 if ok and pc then local okV,v=pcall(function()return pc:IsValid()end);if okV and v==true then pcKeep=pc;return pc end end
end
M.player=player
function M.startWatch()
 if M.watching then return end
 local okT,T=pcall(require,'goku_travel_guard');if not okT or type(T)~='table'or type(T.loop)~='function'then return end
 M.watching=true
 pcall(T.listen,function()pcKeep=nil;pollWas={}end)
 T.loop(M.WATCH_MS,function()
  if M.polling then return false end
  if #M.pollList()==0 then return false end
  M.polling=true;M.resetPoll()
  local okL=pcall(T.loop,M.POLL_MS,function()
   if #M.pollList()==0 then M.polling=false;M.resetPoll();return true end -- back on the default keys: the loop ends
   local pc=player();if pc then M.pollTick(pc)end
   return false
  end,'goku_keybinds_poll')
  if not okL then M.polling=false end
  return false
 end,'goku_keybinds')
end
-- panel helpers (GokuKameMenu state) ---------------------------------------------------------------------------------------------
function M.set(id,b)
 local a=M.BY_ID[id];if not a then return false,'bilinmeyen aksiyon'end
 if b~=nil then local why=M.refused(b,id);if why then return false,why end end
 local over=M.readFile()
 if b==nil or M.same(b,a.defB)then over[id]=nil else over[id]=b end
 if not M.writeFile(over)then return false,'yazilamadi'end
 M.cacheAt=nil;M.state();return true -- job 2652: this state's gates see it at once
end
function M.reset(id)return M.set(id,nil)end
-- 'restart' when a RegisterKeyBind key differs from the one this game session started with
function M.pending(id)return false end -- job 2652: nothing waits for a restart any more
-- capture: candidate keys polled while the panel waits for a key (no Escape, no mouse 1 / 2, no modifiers as the key)
M.CAPTURE={};for _,k in ipairs(K)do M.CAPTURE[#M.CAPTURE+1]=k end
function M.capture(pc,down)
 for _,k in ipairs(M.CAPTURE)do
  if down(pc,k.ue)then
   local b={key=k,ctrl=false,shift=false,alt=false}
   for _,m in ipairs(M.MODS)do for _,n in ipairs(M.MOD_UE[m])do if down(pc,n)then b[m]=true end end end
   return b
  end
 end
end
function M.anyDown(pc,down)
 if down(pc,'Escape')then return true end
 for _,k in ipairs(M.CAPTURE)do if down(pc,k.ue)then return true end end
 return false
end
return M
