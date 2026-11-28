-- Claude 2026-11-05 job 1002 KEY_GUIDE (user 16:50 '3 yap'): Ctrl+F1 opens an in-game guide of every mod key on the toast panel
-- (goku_toast.panel, left side). Ctrl+F1 again = next page; after the last page it closes. It also closes by itself after 60 s.
-- One key table (M.PAGES) is the single source for the guide; keys were checked against the live RegisterKeyBind / polled-key code
-- on 2026-11-05 16:55. Job 1030 (19:18): Kaioken Shift+F7 -> G; job 1032 (19:55): Kaioken -> T, M = radar. Off: Mods/GokuKameMenu/key_guide.txt = off.
local M={TIME=60,FILE='Mods/GokuKameMenu/key_guide.txt'}
M.PAGES={
 {'MENULER VE GENEL',{
  {'Ctrl+F1','Bu tus rehberi (tekrar: sonraki sayfa)'},{'F1','Ayarlar paneli ac / kapat (Esc: kapat)'}, -- job 1457
  {'P','9 Days karakterine gec / geri don'},{'F2','Kostum menusu'},{'Ctrl+F2','Kostum boyama paneli (oklar / Home / End)'},
  {'F3','Karakter secimi'},{'F4','Aura ac / kapa'},{'F5','HUD gizle / goster'},{'F6','Hizli donusum ac / kapa'},
  {'F8 / F9','Sonraki / onceki form'},{'Z','Hizli form gecisi: son iki form'},--[[ job 1402b: F11 battle damage removed ]]
  {'F7','Savas hasarli kiyafet (DBSZ)'}, -- job 1920: back on F7 (Original costume <-> DBSZ torn version; not with the ALTERNATIF body)
  {'B','Goku vucut: NORMAL / ALTERNATIF (Ayarlar > Goku vucut ile ayni)'}, -- job 2050 ALTBODY_KEY
  {'PageUp','Karakter ozellestirme'},{'PageDown','Bekleme yuzu menusu'},{'Delete','Fotograf modu (Ctrl+Delete: canli kamera)'},
 }},
 {'DOVUS',{
  {'H','Senzu fasulyesi ye'},{'M','Ejder radari ac / kapa'},{'N','Rakip panosu ac / kapa (en guclu 5 rakip, gorev odulu)'},
  {'T','Form menusu ac / kapat'},{'Space','Hizli ucus'},{'G','Kombodan kacis: saldiranin arkasina isinlan (5 s bekleme)'}, -- job 1422b G combo escape (Numpad 3 rivals, RAKIP AI: AKILLI)
  {'otomatik','Afterimage (kacinca), ki sarj bonusu'},
 }},
 {'YOLDAS',{
  {'Numpad 0','Yoldas / dusman cagirma menusu'},{'Numpad 3-6','Yoldas menusu'},{'Numpad 7','Yoldas komutlari'},
  {'J','Ikili saldiri (yoldas yakindayken)'},{'Alt+Numpad1','Sadakat komutu sec'},{'Alt+Numpad2','Sadakat komutunu uygula'},
 }},
 {'DUNYA',{
  {'Ctrl+1','Anlik Isinlanma (kilitli dusmana)'}, -- job 1506: Ctrl+2 Ucan bulut / Ctrl+3 Capsule Corp removed
  {'Numpad 8','Antrenman mankeni'},
  {'Ctrl+Shift+1','Potara fuzyonu'},{'Ctrl+Shift+2','Kuyruk tak / cikar'}, -- job 1481: Oozaru off
 
 }},
 {'ANTRENMAN VE FOTOGRAF',{
  {'Shift+F10','Agirlikli kiyafet giy / cikar'},{'Shift+F11','Hiperbolik Zaman Odasi (dovus disi)'},
  {'Fotograf modu','` panel, F7/1 ekstralar, F8 donmus/canli, T/Y form, B/N yuz, O yorunge, Backspace sifirla, G izgara, P ekran goruntusu, Esc cikis'},
 }},
}
-- pages longer than 10 rows are split so the panel (620x360, font 17) never overflows
M.ROWS=10
local function split()
 local out={}
 for _,p in ipairs(M.PAGES)do
  local rows=p[2];local n=math.max(1,math.ceil(#rows/M.ROWS))
  for k=1,n do local part={};for j=(k-1)*M.ROWS+1,math.min(#rows,k*M.ROWS)do part[#part+1]=rows[j]end
   out[#out+1]={n>1 and(p[1]..' ('..k..')')or p[1],part}end
 end
 return out
end
M.VIEW=split()
local st={open=false,page=0,untilT=0}
local function on()local f=io.open(M.FILE,'r');if not f then return true end;local v=f:read('*l');f:close();return not((v or''):lower():match('off'))end
-- CLAUDE 2650 KEYBINDS: a guide row whose key is the default of a changed shortcut shows the new key
function M.keyText(k)
 local ok,KB=pcall(require,'goku_keybinds');if not ok then return k end
 local s=KB.state()
 for _,a in ipairs(KB.ACTIONS)do if KB.show(a.defB)==k and s.over[a.id]and s.from[a.id]=='user'then return KB.show(s.eff[a.id])end end
 return k
end
function M.text(i)
 local p=M.VIEW[i];if not p then return''end
 local out={string.format('TUS REHBERI  %d/%d  -  %s',i,#M.VIEW,p[1]),''}
 for _,row in ipairs(p[2])do out[#out+1]=M.keyText(row[1])..'  :  '..row[2]end -- CLAUDE 2650 KEYBINDS
 out[#out+1]='';out[#out+1]=((i<#M.VIEW)and'Ctrl+F1: sonraki sayfa'or'Ctrl+F1: kapat'):gsub('^Ctrl%+F1',M.keyText('Ctrl+F1'))
 return table.concat(out,'\n')
end
local function toast()local ok,T=pcall(require,'goku_toast');if ok then return T end end
function M.close()st.open=false;st.page=0;local T=toast();if T then pcall(T.panel,'',0)end end
function M.toggle()
 if not on()then return end
 local T=toast();if not T then return end
 if st.open and os.clock()<st.untilT then st.page=st.page+1 else st.page=1 end
 if st.page>#M.VIEW then M.close();return end
 st.open=true;st.untilT=os.clock()+M.TIME
 pcall(T.panel,M.text(st.page),M.TIME)
end
function M.isOpen()return st.open and os.clock()<st.untilT end
local started=false
function M.start(log)
 if started then return end;started=true
 local Travel=require('goku_travel_guard')
 local ok,e=pcall(function()
  require('goku_keybinds').reg('keyGuide',function() -- CLAUDE 2650 KEYBINDS (no file = Ctrl+F1)
   Travel.queue(function()if Travel.cameraActive()then return end;M.toggle()end,'goku_key_guide')
  end)
 end)
 if log then log('KEY_GUIDE Ctrl+F1 '..(ok and'hazir'or('baglanamadi '..tostring(e))))end
end
return M
