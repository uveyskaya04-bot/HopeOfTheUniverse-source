-- Claude 2026-11-20 jobs 1821-1831 GOKU_ALTBODY (user: 'bunu da cauiflla gibi yapicagiz (2 vucut secenegi)', 'alternatif yazsa yeter',
--  'simdilik sadece ssj de calissin'): second Goku body, chosen like the Caulifla body (AYARLAR > OYNANIS > GORSEL row 'Goku vucut',
--  Mods/GokuMod/goku_body.txt). Values: normal (default / no file) | alt_gi | alt (= alt_yarim) | alt_ciplak. While an ALTERNATIF value is set,
--  the SSJ form (costume 'Original') wears the muscular body with one of its 3 costumes:
--   alt_gi     ORIJINAL GI      our gi + sash refitted to the muscular body          (/Game/GokuAltBody2, goku_altbody_data2.lua, job 1830)
--   alt        YARISI YIRTIK    the half-torn top + torn pants                       (/Game/GokuAltBody,  goku_altbody_data.lua,  job 1825)
--   alt_ciplak TAMAMEN YIRTIK   shirtless, torn pants, wristbands                    (/Game/GokuAltBody2, goku_altbody_data2.lua, job 1830)
--  Face (+ DBSZ face morphs), SSJ hair, hands and boots are ours in all 3. Every other form / costume = normal body.
--  Read by GokuVisualPreview main.lua: formAssets wrapper (M.pick) + changeForm (M.key, live switch like Caulifla's costumeKey).
--  The file is re-read at most every 2 s. A missing pak / data file = that costume falls back to YARISI YIRTIK, then to NORMAL.
-- Claude 2026-11-20 job 1899 GOKU_ALTBODY_F2: the 3 costumes are now picked in the F2 costume menu (GokuMod goku_altbody_menu.lua writes the same
--  goku_body.txt values); the settings row is only NORMAL / ALTERNATIF. While ALTERNATIF is on and the alt body exists for the form (SSJ), it is
--  worn whatever wardrobe costume is selected: M.costume() reports 'Original' there (main.lua / wardrobe.lua use it), so no costume body is
--  spawned over it; other forms keep the selected costume and the normal body.
-- Claude 2026-11-21 jobs 1960-1962 GOKU_ALTBODY20 (user: 'bu alternatif vucudu god ve ui haric canon formlara ekle'): the ALTERNATIF body + its 3
--  costumes now also on Base, SSJ2, SSJ3, SSB (Blue) and MUI (canon Goku forms of goku_canon_forms.lua; SSG + UI excluded by the user, SSJ4 kept on
--  its own red-fur body: user 23.10 'ssj4 govde modullerini elleme'). Each form keeps its own head: face + DBSZ face morphs, hair, eye / hair
--  colour = the form's in-game materials (SSJ3 = our SSJ3F face of job 1661 + the SSJ3 hair tone of job 1666). Meshes in goku_altbody_data3.lua
--  (pak ZZ_GokuAltBody20_P), one ObjectLibrary per form, loaded at start only while ALTERNATIF is on, otherwise the first time a form needs it.
--  M.forms() = forms with an alt body (written to Mods/GokuMod/goku_altbody_forms.txt for the GokuMod F2 menu).
--  Rollback: restore.json of job 1962, or remove goku_altbody_data3.lua (SSJ-only again).
local M={FILE='Mods/GokuMod/goku_body.txt',CHECK=2,FORMS={SSJ=true,Base=true,SSJ2=true,SSJ3=true,SSB=true,MUI=true},ready=false,mesh={},slots={},
 ORDER={'Base','SSJ','SSJ2','SSJ3','SSB','MUI'},FORMS_FILE='Mods/GokuMod/goku_altbody_forms.txt',TONE_FILE='Mods/GokuVisualPreview/ssj3_hair_tone.txt',
 HAIRTONE='/Game/GokuSSJ3HairTone/Materials/M_SSJ3HairTone.M_SSJ3HairTone',HAIR_OLD='/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_HIR000.MI_0000_23_00_HIR000',
 lazy={},have={}}
M.VARIANTS={alt='yarim',alt_yarim='yarim',alt_gi='gi',alt_ciplak='ciplak'}
local at,cur=-1e9,nil
local function valid(o)return o~=nil and o:IsValid()end
-- Claude 2026-11-23 job 2471 COSTUME_DAMAGE (user 12:49 / 12:50 / 13:01: 'can yenilendiginde kostum yenilenmeyecek', 'kostum sadece ben istedigimde
--  yenilenecek (F2'de degistirince)', 'sadece kostum icindi'): the HP level below is a ratchet (goku_battle_damage.lua, costume only): it only gets
--  MORE torn as HP falls; HP back (senzu, regen, respawn, load) keeps the torn costume; only an F2 costume pick renews it. Per save.
--  battle_damage_mode.txt = live -> the old 2 % hysteresis rule below.
local BDm;local function bd()if BDm==nil then local ok,m=pcall(require,'goku_battle_damage');BDm=ok and type(m)=='table'and m or false end;return BDm or nil end -- job 2471 COSTUME_DAMAGE (cached; missing module = old rule)
-- Claude 2026-11-21 job 2120 ALTBODY_HP (user: 'alternatif vucutta Goku'nun cani %50-%75 arasinda ustu yari yirtik olan kostum, %50'nin altinda
--  oldugunda ustunun komple yirtik oldugu hali cikacak'): while the ALTERNATIF body is worn the costume follows Goku's HP with the YARALAR SAVASCI
--  thresholds + 2 % hysteresis (same rule as goku_wounds M.level): above 75 % the F2 choice (goku_body.txt), 50-75 % YARISI YIRTIK, 50 % and
--  below TAMAMEN YIRTIK; a better level only 2 % above its threshold (back to the F2 choice above 77 %, full -> half above 52 %). Only ever MORE
--  torn than the F2 choice (TAMAMEN YIRTIK chosen = TAMAMEN YIRTIK at every HP). goku_body.txt / goku_altbody_costume.txt are never written here
--  (the saved F2 choice stays). Independent of YARALAR. AYARLAR > OYNANIS > GORSEL 'ALTERNATIF KOSTUM CANA GORE' = Mods/GokuVisualPreview/
--  altbody_hp.txt (off = KAPALI, no file = ACIK), re-read together with goku_body.txt (2 s).
--  HP: main.lua changeForm passes the player actor to M.key (not while a transformation runs); read at most every 0.1 s, and the value
--  goku_wounds read in the last 0.25 s for the same actor is reused (one HP read per tick when YARALAR SAVASCI is on). A level change only
--  changes M.key -> changeForm re-applies the form once (the same live path as an F2 pick / B / the settings row; form changes, F7 and travel
--  use M.pick, which wears the effective costume).
M.HP={FILE='Mods/GokuVisualPreview/altbody_hp.txt',LOW=.5,HIGH=.75,HYST=.02,HALF=.5,DT=.1,SHARE=.25}
M.RANK={gi=1,yarim=2,ciplak=3}
M.hp={on=true,level=0,at=-1e9,ratio=nil}
function M.parseHpMode(v)return not(type(v)=='string'and v:lower():match('^%s*off'))end
local function finite(n)return type(n)=='number'and n==n and n>-math.huge and n<math.huge end
-- 0 = none, .5 = half, 1 = full (the goku_wounds rule); unknown HP: level unchanged
function M.hpLevel(cur,ratio)
 cur=tonumber(cur)or 0
 if not finite(ratio)then return cur end
 local L,H,d=M.HP.LOW,M.HP.HIGH,M.HP.HYST
 if cur>=1 then if ratio>H+d then return 0 elseif ratio>L+d then return M.HP.HALF end;return 1 end
 if cur>0 then if ratio<=L then return 1 elseif ratio>H+d then return 0 end;return M.HP.HALF end
 if ratio<=L then return 1 elseif ratio<=H then return M.HP.HALF end;return 0
end
function M.hpVariant(level)level=tonumber(level)or 0;if level>=1 then return'ciplak'elseif level>0 then return'yarim'end;return nil end
-- the costume worn: the F2 choice, or the HP costume when that one is more torn
function M.effective(chosen,level)local h=M.hpVariant(level);if chosen and h and(M.RANK[h]or 0)>(M.RANK[chosen]or 0)then return h end;return chosen end
local function full(o)if o==nil then return''end;local ok,n=pcall(function()return o:GetFullName()end);return ok and type(n)=='string'and n or''end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function live(o)if o==nil then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
-- same read as goku_wounds.hpRatio: HealthPlayer / HealthMaximumPlayer (flying pawn: its PlayerReference)
function M.hpRatio(actor)
 for _,a in ipairs({actor,prop(actor,'PlayerReference')})do
  if live(a)then
   local hp,mx=tonumber(prop(a,'HealthPlayer')),tonumber(prop(a,'HealthMaximumPlayer'))
   if finite(hp)and finite(mx)and mx>0 then return math.max(0,math.min(1,hp/mx))end
  end
 end
end
function M.hpTick(actor,now)
 local h=M.hp;now=now or os.clock()
 if M.chosen()==nil or not h.on then return h.level end
 if now-h.at<M.HP.DT and now>=h.at then return h.level end
 h.at=now
 local W=package.loaded['goku_wounds'];local ws=type(W)=='table'and type(W.st)=='table'and W.st or nil
 local an=full(actor);local r
 if ws and type(ws.hpAt)=='number'and now>=ws.hpAt and now-ws.hpAt<=M.HP.SHARE and an~=''and ws.actor==an then r=ws.ratio;h.shared=(h.shared or 0)+1
 else r=M.hpRatio(actor);h.reads=(h.reads or 0)+1 end
 h.ratio=r
 local lv=M.hpLevel(h.level,r)
 do local B=bd();if B then local okB,v=pcall(B.update,r,now);if okB and type(v)=='number'then lv=v end end end -- job 2471: ratchet level
 if lv~=h.level then
  h.level=lv
  if M.log then local c=M.chosen();pcall(M.log,string.format('ALTBODY_HP seviye %.1f (can %%%.0f) -> kostum %s (F2: %s)',lv,(r or 0)*100,tostring(M.effective(c,lv)),tostring(c)))end
 end
 return h.level
end
-- nil = NORMAL, else 'gi' | 'yarim' | 'ciplak' = the F2 choice (job 2120: M.variant() = the costume worn)
function M.chosen()
 local t=os.clock()
 if t-at>=M.CHECK or t<at then
  at=t;local v
  local f=io.open(M.FILE,'r');if f then v=f:read('*l');f:close()end
  v=type(v)=='string'and v:lower():match('^%s*([%w_]+)')or nil
  cur=v and M.VARIANTS[v]or nil
  local hv;pcall(function()local g=io.open(M.HP.FILE,'r');if g then hv=g:read('*l');g:close()end end)
  M.hp.on=M.parseHpMode(hv) -- job 2120
 end
 return cur
end
function M.variant()local c=M.chosen();if not c or not M.hp.on then return c end;return M.effective(c,M.hp.level)end -- job 2120
function M.enabled()return M.variant()~=nil end
local function toneOld()local f=io.open(M.TONE_FILE,'r');if not f then return false end;local v=f:read('*l')or'';f:close();return v:lower():find('old',1,true)~=nil end
-- data rows: {mesh=, slots=, variant= (default 'yarim'), rig= (default = the row key)}; only=form (data3: one library per form)
local function add(asset,class,D,name,lib,only)
 local src=asset(lib or D.LIB);assert(valid(src),'library missing: '..tostring(lib or D.LIB))
 local keep=StaticConstructObject(class,src:GetOuter(),FName(name),0x80,0,false,false,src)
 assert(valid(keep),'retention failed');M.keep=M.keep or{};M.keep[#M.keep+1]=keep
 local n=0;local old=toneOld()
 for form,rigs in pairs(D.forms)do
  if not only or form==only then
   for rig,row in pairs(rigs)do
    local o=StaticFindObject(row.mesh)
    if valid(o)then
     local sl=row.slots
     if old then sl={};for i,p in ipairs(row.slots)do sl[i]=(p==M.HAIRTONE)and M.HAIR_OLD or p end end -- job 1962: ssj3_hair_tone.txt = old
     local k=(row.variant or'yarim')..':'..form..':'..(row.rig or rig);M.mesh[k]=o;M.slots[k]=sl;n=n+1
    end
   end
  end
 end
 return n
end
-- job 1962: data3 = per-form libraries (LIBS), loaded once per form
local function load3(form)
 local D3=M.D3;if not D3 or not D3.LIBS[form]or M.lazy[form]~=nil then return end
 M.lazy[form]=false
 local ok,why=pcall(add,M.asset,M.class,D3,'GokuAltBody20'..form..'Retained',D3.LIBS[form],form)
 M.lazy[form]=ok and why or false;M.ready=M.ready or(ok and why>0)
 if M.log then M.log('ALTBODY3 '..form..' '..(ok and('ready: '..tostring(why)..' meshes')or('off: '..tostring(why))))end
end
-- forms with an alt body (data rows present), in canon order
function M.forms()local out={};for _,f in ipairs(M.ORDER)do if M.have[f]then out[#out+1]=f end end;return out end
local function writeForms()
 local s=table.concat(M.forms(),',');local f=io.open(M.FORMS_FILE,'r');local cur=f and f:read('*l');if f then f:close()end
 if cur~=s then pcall(function()local w=io.open(M.FORMS_FILE,'w');if w then w:write(s);w:close()end end)end
end
function M.preload(asset,class,log)
 M.asset,M.class,M.log=asset,class,log
 local ok,why=pcall(function()
  local n=add(asset,class,require('goku_altbody_data'),'GokuAltBodyRetained')
  assert(n>0,'no alt body meshes loaded');M.ready=true;return n
 end)
 local ok2,why2=pcall(function()
  local okD,D2=pcall(require,'goku_altbody_data2');if not okD or type(D2)~='table'then error('no data2 ('..tostring(D2)..')')end
  return add(asset,class,D2,'GokuAltBody2Retained')
 end)
 if log then
  log('ALTBODY '..(ok and('ready: '..tostring(why)..' meshes')or('off: '..tostring(why))))
  log('ALTBODY2 '..(ok2 and('ready: '..tostring(why2)..' meshes (gi / ciplak)')or('off: '..tostring(why2))))
 end
 if ok or ok2 then M.have.SSJ=true end
 -- job 1962: the other canon forms (goku_altbody_data3.lua, ZZ_GokuAltBody20_P)
 local ok3,D3=pcall(require,'goku_altbody_data3')
 if ok3 and type(D3)=='table'and type(D3.LIBS)=='table'and type(D3.forms)=='table'then
  M.D3=D3;for f in pairs(D3.forms)do if D3.LIBS[f]then M.have[f]=true end end
  if M.variant()~=nil then for _,f in ipairs(M.ORDER)do load3(f)end -- ALTERNATIF on at start: load now, no hitch later
  elseif log then log('ALTBODY3 deferred (NORMAL): '..table.concat(M.forms(),','))end
 elseif log then log('ALTBODY3 off: '..tostring(D3))end
 pcall(writeForms)
 return ok
end
-- mesh + slot list (material paths) of the alternative body for this form / rig / costume, or nil = normal body
function M.pick(form,flight,costume)
 if not M.FORMS[form]then return nil end
 local v=M.variant();if not v then return nil end
 if M.lazy[form]==nil and M.D3 then load3(form)end -- job 1962: first use of this form while ALTERNATIF is on
 if not M.ready then return nil end
 local rig=flight and'Flight'or'ALS'
 for _,x in ipairs({v,'yarim'})do
  local k=x..':'..form..':'..rig;local o=M.mesh[k]
  if valid(o)then return o,M.slots[k],x end
 end
 return nil
end
-- job 1899: the costume slot the visual state should use (alt body active -> 'Original', else the wardrobe selection)
function M.costume(api,form,flight)
 local sel=api and api.selected and api.selected()or'Original'
 if sel~='Original'and M.pick(form,flight)~=nil then return'Original'end
 return sel
end
function M.key(form,flight,costume,actor)if actor~=nil then pcall(M.hpTick,actor)end;local o,_,v=M.pick(form,flight,costume);return o and('alt:'..v)or'normal'end -- job 2120: actor = HP tick (main.lua changeForm)
return M
