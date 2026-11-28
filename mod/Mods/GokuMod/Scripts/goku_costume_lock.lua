-- Claude 2026-11-05 job 1170 COSTUME_LOCK (user 22:13 '3-b', 22:15 'karakterin orijinal kostumu haric butun kostumler kilitli olsun,
-- nadir/epik sistemi olmasin'). Every costume except the character's ORIGINAL one starts locked; Shenron's 4th wish unlocks one random
-- locked costume (uniform, no rarity). Unlocks are progress: Mods/GokuMod/costume_unlocks.txt, one id per line, never auto-deleted.
-- Ids: Goku:<name> (Goku / Black shared wardrobe), Broly:<name>, <Family>:<form>:<slot> (Vegeta family per-form costumes),
-- <Family>:outfit:<id> (DBSZ outfit catalogue). Switch removed (job 2997): the lock is always on, costume_lock.txt is ignored.
local M={FILE='Mods/GokuMod/costume_unlocks.txt',SWITCH='Mods/GokuMod/costume_lock.txt',TOAST='Mods/GokuKameMenu/toast.txt'}
local set,loaded={},false
local swOn,swAt=true,-10
local universe -- function() -> list of {id=,hero=,title=,original=bool}
local function readAll()
 set={};local f=io.open(M.FILE,'r')
 if f then for ln in f:lines()do local l=ln:gsub('%s+$','');if l~=''then set[l]=true end end;f:close()end
 loaded=true
end
function M.reload()readAll()end
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then readAll()end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
function M.enabled()return true end -- CLAUDE 2997 COSTUME_TEST_OFF (user 26.11 21:33): the test switch (costume_lock.txt = off -> all open) is gone, the lock is always on
function M.id(fam,form,name)if form then return tostring(fam)..':'..tostring(form)..':'..tostring(name)end return tostring(fam)..':'..tostring(name)end
local function outfitOriginal(o)for _,u in ipairs(o and o.uses or{})do if u[2]=='Original'then return true end end return false end
function M.outfitId(fam,o)return tostring(fam)..':outfit:'..tostring(o and o.id)end
M.outfitOriginal=outfitOriginal
-- original = the character's own costume: name 'Original' (wardrobe / Broly / per-form slot) or an outfit worn as some form's Original
local function isOriginalId(id)return id:match(':Original$')~=nil end
local originals={} -- outfit ids that count as original (filled from the universe)
-- job 1400 (user 10:28): MAXLEVEL = the line '*MAXLEVEL' in the unlock file; written once when the hero reaches the CC Goku level,
-- it opens every costume of every hero (also ones added later).
M.MAX='*MAXLEVEL'
function M.unlocked(id)
 if not id or not M.enabled()then return true end
 if isOriginalId(id)or originals[id]then return true end
 if not loaded then readAll()end
 if set[M.MAX]then return true end
 return set[id]==true
end
local function toast(text,rgb,sec)pcall(function()local t=io.open(M.TOAST,'a');if t then t:write(text..'|'..(rgb or'1,.85,.2')..'|'..tostring(sec or 3)..'\n');t:close()end end)end
M.toast=toast
-- job 1400 COSTUME_SHOP: denied(id) = buy flow. 1st pick of a locked costume shows the price, picking the SAME costume again within
-- 20 s spends 500 of the game's crystals (goku_crystals) and unlocks it -> returns true so the caller wears it right away.
-- Not enough / unreadable -> toast, nothing changes, returns false. denied() without id keeps the old message.
-- Claude 2026-11-21 job 2200 COSTUME_PRICES (user 21.11: per-costume prices; 'pasifi olmayan her kostum 50 kristal'): price(id) = the
-- table below (Goku / Black shared wardrobe costumes WITH a passive, goku_costume_passives.PASSIVES) else DEFAULT_PRICE 50 (every other
-- costume of every hero: Goku without a passive, Broly, the Vegeta family, the DBSZ outfits). Original = always open (no price).
-- MAXLEVEL / Shenron's wish 4 unchanged (free). COST stays for old readers (= the default).
M.DEFAULT_PRICE=50
M.PRICES={
 ['Goku:OmniMan']=50,['Goku:Suit']=20,['Goku:Viltrumite']=100,['Goku:ViltrumiteUI']=100,['Goku:ViltrumiteUISign']=100,
 ['Goku:GrandPriest']=250,['Goku:JJK']=100,
 ['Goku:GPOutfit']=50,['Goku:GalacticPatrol']=50,['Goku:GPOutfitDamaged']=50,['Goku:GPOutfitDamaged2']=50,
 ['Goku:BattleArmor']=200,['Goku:Akatsuki']=75,['Goku:PM']=100,['Goku:BardockArmor']=50,['Goku:FnF']=50,['Goku:Whis']=125,
 ['Goku:WrathDragon']=50,['Goku:Yardrat']=50,['Goku:YardratGlasses']=75,['Goku:EOZ']=250,['Goku:GT']=125,['Goku:GTNew']=125,['Goku:Mid']=125,
 ['Goku:SupermanBlue']=1000,['Goku:SupermanBlueNoCape']=1000,['Goku:SupermanBlack']=1000,['Goku:SupermanBlackNoCape']=1000,
 ['Goku:DripGoku']=500,['Goku:WorldCupGoku']=125,
 ['Goku:GokuBlackGi']=50,['Goku:BlackSuit']=50,['Goku:BlackSuitDamaged']=50,['Goku:BlackOutfit']=50,['Goku:BlackRippedGi']=50,
 ['Goku:BlackGiGV']=50,['Goku:BlackGiRingless']=50,['Goku:BlackGiRing']=50,
 ['Goku:CrimsonMasked']=50,['Goku:CrimsonFullPower']=50,['Goku:CrimsonFullPowerAlt']=50,['Goku:CrimsonLegendary']=50,
 ['Goku:CrimsonMasked2']=50,['Goku:CrimsonMaskedRose']=50,
}
-- Claude 2026-11-22 job 2290 COSTUME_IDENTITY: another hero's costume that is the same outfit as a Goku passive costume (goku_costume_passives
--  keyOf: SHARED_LABELS / SHARED_BROLY) costs that Goku costume's price; unlock ids stay per hero costume.
local function sharedKey(id)
 if id==nil or M.famOf(id)=='Goku'then return nil end
 local P=package.loaded['goku_costume_passives'];if type(P)~='table'then local ok,m=pcall(require,'goku_costume_passives');P=ok and type(m)=='table'and m or nil end
 if P and P.keyOf then local ok,k=pcall(P.keyOf,id);if ok and type(k)=='string'then return k end end
end
M.sharedKey=sharedKey
function M.price(id)local p=id and M.PRICES[tostring(id)];if p==nil then local k=sharedKey(id);if k then p=M.PRICES['Goku:'..k]end end;return tonumber(p)or M.DEFAULT_PRICE end
M.COST=M.DEFAULT_PRICE;M.CONFIRM=20
local Crystals;local function crystals()if Crystals==nil then local ok,c=pcall(require,'goku_crystals');Crystals=ok and c or false end;return Crystals or nil end
function M.initShop(helpers,log)local c=crystals();if c then c.init(helpers,log)end end
local deniedAt=-10;local pending={id=nil,at=-100}
function M.denied(id)
 local t=os.time()
 if not id then if t-deniedAt>=1 then deniedAt=t;toast("Bu kostum kilitli - Kristal veya Shenron'dan dile",'1,.45,.3',3)end;return false end
 local cost=M.price(id) -- job 2200: the costume's own price
 local c=crystals();local have,why;if c then local ok,h,w=pcall(c.read);if ok then have,why=h,w else why=h end end
 if have==nil then toast('Kristal okunamadi - kostum kilitli kaldi','1,.45,.3',3);return false end
 if pending.id~=id or t-pending.at>M.CONFIRM then
  if have<cost then pending.id=nil;toast('Yetersiz kristal: '..have..' / '..cost..' - kostum kilitli kaldi','1,.35,.3',4)
  else pending.id,pending.at=id,t;toast('KILITLI: '..cost..' Kristal (sende '..have..') - satin almak icin tekrar sec','1,.85,.2',4)end
  return false
 end
 pending.id=nil
 local ok,done,a=pcall(c.spend,cost)
 if not ok or not done then
  toast((ok and a=='yetersiz')and('Yetersiz kristal: '..tostring(have)..' / '..cost..' - kostum kilitli kaldi')or'Kristal harcanamadi - kostum kilitli kaldi','1,.35,.3',4);return false
 end
 M.unlock(id);toast('Kostum acildi! -'..cost..' Kristal (kalan '..tostring(a)..')','.4,1,.5',4);return true
end
function M.maxLevelUnlock()
 if not loaded then readAll()end
 if set[M.MAX]then return false end
 M.unlock(M.MAX);toast('MAKS SEVIYE: TUM KOSTUMLER ACILDI','.75,.5,1',6);return true
end
local revertShown=false
function M.revertToast()if not revertShown then revertShown=true;toast('Kilitli kostum cikarildi: Orijinal giyildi','1,.6,.3',4)end end
function M.unlock(id)
 if not loaded then readAll()end
 if set[id]then return false end
 set[id]=true
 local f=io.open(M.FILE,'a');if f then f:write(id..'\n');f:close()end -- append only: the file is never rewritten or deleted here
 return true
end
function M.setUniverse(fn)universe=fn;pcall(function()M.all()end)end -- fills the original-outfit set right away
function M.all()
 local ok,list=pcall(universe or function()return{}end);if not ok or type(list)~='table'then return{}end
 for _,e in ipairs(list)do if e.original then originals[e.id]=true end end
 return list
end
function M.locked()
 local out={};for _,e in ipairs(M.all())do if not e.original and not M.unlocked(e.id)then out[#out+1]=e end end
 return out
end
-- wish 4: one random locked costume, every costume has the same chance
-- job 1300 (user 09:15 6 Nov): fam = the family being played (id prefix: Goku, Broly, Vegeta, Gohan, Trunks, Gogeta, Vegito, MiniVegeta);
-- only that family's locked costumes are in the draw. fam=nil keeps the old all-heroes draw.
function M.famOf(id)return tostring(id):match('^([^:]+)')end
function M.randomUnlock(rand,fam)
 if not M.enabled()then return nil,'lock off' end
 local list=M.locked()
 if fam then local f={};for _,e in ipairs(list)do if M.famOf(e.id)==fam then f[#f+1]=e end end;list=f end
 if #list==0 then return nil,'none left' end
 local e=list[(rand or math.random)(#list)];M.unlock(e.id);return e
end
-- F2 menus: dim locked cards and prefix their caption. idOf(slotName) -> id or nil (nil = leave the card alone)
local function className(w)local ok,n=pcall(function()return w:GetClass():GetFName():ToString()end);return ok and n or''end
local function findText(w,depth)
 if not(w and w:IsValid())or depth>4 then return end
 if className(w)=='TextBlock'then return w end
 local ok,c=pcall(function()return w:GetContent()end);if ok and c then local t=findText(c,depth+1);if t then return t end end
 local okn,n=pcall(function()return w:GetChildrenCount()end)
 if okn and type(n)=='number'then for i=0,math.min(n,16)-1 do local okc,ch=pcall(function()return w:GetChildAt(i)end);if okc then local t=findText(ch,depth+1);if t then return t end end end end
end
-- job 2200 (user screenshot 21.11: the long 'KILITLI 500 Kristal - <name>' captions overlapped): the caption is the costume name only;
--  the lock is the dimmed card + a small KILITLI badge (goku_costume_scroll), the price is in the hover panel (M.hoverFor).
--  Old prefixes (any price, TR / EN) are still stripped in case a caption kept one.
local PREFIXES={'^KILITLI %d+ Kristal %- ','^LOCKED %d+ Crystals %- ','^KILITLI %- ','^LOCKED %- '}
function M.stripCaption(s)s=tostring(s or'');for _,p in ipairs(PREFIXES)do local b=s:gsub(p,'',1);s=b end;return s end
M.capText={}
local function setCaption(tb,locked,name)
 if not tb then return end
 pcall(function()
  local s=tb:GetText():ToString();local base=M.stripCaption(s)
  if name then M.capText[name]=base end
  if base~=s then tb:SetText(FText(base))end
 end)
end
function M.decorate(w,idOf)
 M.lastIdOf=idOf -- job 2200: the hover panel maps a card name to its costume id the same way
 local canvas=w:GetPropertyValue('KameButton'):GetContent()
 local captions={}
 for i=0,canvas:GetChildrenCount()-1 do local ch=canvas:GetChildAt(i);if ch and ch:IsValid()then local n=ch:GetFName():ToString():match('^Caption_(%w+)$');if n then captions[n]=ch end end end
 local n=0
 for i=0,canvas:GetChildrenCount()-1 do
  local ch=canvas:GetChildAt(i)
  if ch and ch:IsValid()then
   local name=ch:GetFName():ToString():match('^Form_(%w+)$')
   if name then
    local id=idOf(name)
    local locked=id~=nil and not M.unlocked(id)
    pcall(function()ch:SetRenderOpacity(locked and .35 or 1)end)
    setCaption(captions[name]or findText(ch,0),locked,name)
    if locked then n=n+1 end
   end
  end
 end
 return n
end
-- Claude 2026-11-21 job 2200 COSTUME_PRICES HOVER: the info panel of a costume card (form_radial options.hoverInfo, the same panel as the T form wheel).
-- hoverLines(e) is pure (tests): e = {title=, passive=<text|nil>, original=, unlocked=, price=, have=<crystals|nil>, goku=bool}
function M.hoverLines(e)
 local t={title=tostring(e.title or'?'):upper(),body={},alert={}}
 if e.goku then t.body[#t.body+1]=e.passive and('Pasif: '..e.passive)or'Pasif yok'end
 if e.shared then t.body[#t.body+1]='Ortak kostum: Goku ile ayni pasif ve fiyat'end -- job 2290
 if e.original then t.body[#t.body+1]='Orijinal kostum: her zaman acik';return t end
 if e.unlocked then t.body[#t.body+1]='KILIT ACIK';return t end
 t.alert[#t.alert+1]='KILITLI - '..tostring(e.price)..' Kristal'
 if tonumber(e.have)then
  t.body[#t.body+1]='Sende: '..math.floor(e.have)..' Kristal'
  if e.have<e.price then t.alert[#t.alert+1]='Yetersiz kristal - '..math.floor(e.price-e.have)..' Kristal daha gerekli'
  else t.body[#t.body+1]='Satin al: karta tikla, '..M.CONFIRM..' sn icinde tekrar tikla'end
 else t.body[#t.body+1]='Satin al: karta tikla, '..M.CONFIRM..' sn icinde tekrar tikla'end
 return t
end
local titleOf,titleN={},-1
local function titleFor(id)
 local list=M.all();if #list~=titleN then titleN=#list;titleOf={};for _,e in ipairs(list)do titleOf[e.id]=e.title end end
 return titleOf[id]
end
local haveAt,haveV=-10,nil
local function haveNow()
 local t=os.clock();if t-haveAt<1 and t>=haveAt then return haveV end;haveAt=t;haveV=nil
 local c=crystals();if c then local ok,h=pcall(c.read);if ok and tonumber(h)then haveV=tonumber(h)end end;return haveV
end
function M.passiveText(id)
 local n=tostring(id or''):match('^Goku:(.+)$')or sharedKey(id);if not n then return nil end -- job 2290: + shared costumes
 local P=package.loaded['goku_costume_passives'];if type(P)~='table'then local ok,m=pcall(require,'goku_costume_passives');P=ok and type(m)=='table'and m or nil end
 local p=P and P.PASSIVES and P.PASSIVES[n];return p and p.text or nil
end
function M.hoverFor(name)
 local id;if M.lastIdOf then local ok,v=pcall(M.lastIdOf,name);if ok then id=v end end
 local title=(id and titleFor(id))or M.capText[name]or name
 if not id then return{title=tostring(title):upper(),body={},alert={}}end
 local goku=M.famOf(id)=='Goku'
 local shared=(not goku)and sharedKey(id)~=nil -- job 2290 COSTUME_IDENTITY
 local orig=isOriginalId(id)or originals[id]==true
 return M.hoverLines({title=title,passive=(goku or shared)and M.passiveText(id)or nil,goku=goku or shared,shared=shared,original=orig,unlocked=(not orig)and M.unlocked(id),
  price=M.price(id),have=(not orig and not M.unlocked(id))and haveNow()or nil})
end
return M
