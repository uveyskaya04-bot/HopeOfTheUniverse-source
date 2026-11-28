-- Claude 2026-11-08 job 1404b TEMPO_WHEEL (+ job 1405b WHEEL_HOOKFIX) (user 00:01 'rakipten gucluyken uygulanan %'lik zaman yavaslamasini fare tekerlegiyle
--  azaltip artirayim; gucumun verdigi yavaslamanin otesine gecemeyeyim; tekerlek adimi ayarlardan, orn. %0.0001 veya %1'; 00:02 yon:
--  tekerlek ILERI = zaman hizlanir, GERI = zaman yavaslar; 00:03 yeni hedefte kaldigi % devam etsin, satir YAVASLAMAYI KORU).
--  P = the power slowdown goku_tempo computes (world = enemyPR / myPR -> P = (1 - world) x 100 %). The user slowdown S is 0 .. P:
--  wheel UP / forward = S - step (time faster, toward 0 % = normal time), wheel DOWN / back = S + step (time slower, never above P).
--  want = the user's wanted S in % (nil = follow the full P). Effective S = min(want, P); scrolling back to P sets want = nil again.
--  YAVASLAMAYI KORU ACIK (default): want survives a new target (a lower new P caps it, the wish stays for later targets),
--  except a %0 wish (job 1630: %0 = this rival only); KAPALI: every new fight starts at the full P (job 1630: new fight = new
--  reference target, no target for FIGHT_GAP s, or a map change). TEKERLEK ILE ZAMAN KAPALI: wheel ignored and always the full P.
--  Wheel read (job 1405b, user 00:18 MOD ERROR goku_tempo_wheel:178): this UE4SS build (v3.0.1, ProcessInternal 0x0) cannot hook
--  Blueprint functions, so there are NO RegisterHook calls any more. While the wheel can be used, a per-frame game-thread loop
--  (Travel.loop 1 ms = once per engine tick, started only while armed, stops itself when disarmed) polls
--  PlayerController:WasInputKeyJustPressed(MouseScrollUp / MouseScrollDown), at most once per frame (GetRealTimeSeconds changes
--  every tick). If that call fails: one log line and the wheel stays unused for this session (the rows keep working).
--  Ignored while the mouse cursor is shown (our menus,
--  AYARLAR, radial wheels, the game's menus), while paused, in photo / debug camera, while ZAMAN is KAPALI or P = 0.
--  The game's own wheel use (camera zoom etc.) is not consumed: it still happens.
--  Files (Mods/GokuKameMenu): tempo_wheel.txt on|off (default on), tempo_wheel_step.txt <% step> (default 1, 0.0001 .. 50),
--  tempo_keep.txt on|off (default on); all join MODU SIFIRLA. Game-thread work only in Travel.loop (no RegisterHook).
local M={}
local Travel=require('goku_travel_guard')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function log(s)print('[GokuKameMenu] '..s..'\n')end
M.WHEEL_FILE='Mods/GokuKameMenu/tempo_wheel.txt'
M.STEP_FILE='Mods/GokuKameMenu/tempo_wheel_step.txt'
M.KEEP_FILE='Mods/GokuKameMenu/tempo_keep.txt'
-- Claude 2026-11-08 job 1406b WHEEL_INVERT (user 00:31 'tekerlegin yavaslatma veya hizlandirma yonunu tersine ceviren secenek'):
--  tempo_wheel_invert.txt on = TEKERLEK YONU: ILERI YAVASLATIR (wheel forward / up = time slower, back / down = time faster);
--  missing / off = ILERI HIZLANDIRIR (as before). Joins MODU SIFIRLA.
M.INVERT_FILE='Mods/GokuKameMenu/tempo_wheel_invert.txt'
M.FILES={M.WHEEL_FILE,M.STEP_FILE,M.KEEP_FILE,M.INVERT_FILE}
M.STEP_MIN=0.0001;M.STEP_MAX=50;M.STEP_DEFAULT=1
M.STEP_PRESETS={0.0001,0.001,0.01,0.1,0.5,1,5,10}
local S={want=nil,P=0,world=1,applyAt=-10,lastRef=nil,armed=false,pc=nil,lastT=nil,fast=false,failed=false,logs=0}
M.S=S
local function rd(p)local v;pcall(function()local f=io.open(p,'r');if f then v=f:read('*l');f:close()end end);return v end
local function wr(p,v)local ok=false;pcall(function()local f=io.open(p,'w');if f then f:write(v);f:close();ok=true end end);return ok end
-- number formatting: up to 4 decimals, trailing zeros dropped (0.0001, 1, 12.5)
function M.fmt(v)
 v=tonumber(v)or 0
 local s=string.format('%.4f',v):gsub('0+$',''):gsub('%.$','')
 if s=='-0'then s='0'end
 return s
end
-- text -> step in % (0.0001 .. 50) | nil,'bad'; second value true when clamped. Accepts '0.0001', '%1', '1%', '1,5'.
function M.parseStep(s)
 if type(s)~='string'then return nil,'bad'end
 local t=s:gsub('^%s+',''):gsub('%s+$',''):gsub('%%',''):gsub('^%s+',''):gsub('%s+$','')
 if not t:match('^%d*[%.,]?%d+$')then return nil,'bad'end
 local v=tonumber((t:gsub(',','.')));if not finite(v)then return nil,'bad'end
 if v<=0 then return nil,'bad'end
 local clamped=false
 if v<M.STEP_MIN then v=M.STEP_MIN;clamped=true end
 if v>M.STEP_MAX then v=M.STEP_MAX;clamped=true end
 v=math.floor(v*10000+.5)/10000
 return v,clamped
end
local cache={at=-10}
local function settings()
 local now=os.clock()
 if now-cache.at>=1 or now<cache.at then cache.at=now
  cache.wheel=((rd(M.WHEEL_FILE)or''):lower():match('^%s*off'))==nil
  cache.keep=((rd(M.KEEP_FILE)or''):lower():match('^%s*off'))==nil
  cache.step=(M.parseStep(rd(M.STEP_FILE)or''))or M.STEP_DEFAULT
  cache.invert=((rd(M.INVERT_FILE)or''):lower():match('^%s*on'))~=nil -- job 1406b
 end
 return cache
end
M.settings=settings
function M.invalidate()cache.at=-10 end
-- effective user slowdown (%) for the current P
function M.current()
 local P=S.P or 0;if P<=0 then return 0 end
 if S.want==nil or not settings().wheel then return P end
 return math.max(0,math.min(S.want,P))
end
-- called by goku_tempo every tick (10 Hz) with the power world dilation and the reference enemy name -> world dilation to use
-- Claude 2026-11-19 job 1630 TEMPO_FIGHT_RESET (user 19.11 'en son ki rakipten guclu olmama ragmen yavaslatmayi %0'a aldigim icin bir
--  sonra ki rakipte calismadi'): the wheel wish S.want lived in Lua memory for the whole session and the only reset was a NEW reference
--  name while YAVASLAMAYI KORU was KAPALI. KORU is ACIK by default (no tempo_keep.txt), so a %0 wish (= power slowdown fully off)
--  followed the player to every later rival. Now a new fight = (a) a different reference target, (b) no reference target for
--  M.FIGHT_GAP s (rival dead / gone / unlocked), (c) a map change (Travel.listen, pure flag). On a new fight:
--  KORU KAPALI -> any wish is dropped (full power slowdown again); KORU ACIK -> a wish above %0 is kept (documented: 'orn. %30 devam
--  eder'), but a %0 wish is dropped: %0 means 'no slowdown against THIS rival' and must never switch the automatic slowdown off for good.
M.FIGHT_GAP=10
local travelled=false
Travel.listen(function()travelled=true end) -- may run off the game thread: only a Lua flag here
local function newFight(st,why)
 if S.want==nil then return end
 if not st.keep then S.want=nil;log('TEMPO_WHEEL '..why..' -> full slowdown (YAVASLAMAYI KORU KAPALI)')
 elseif S.want<=1e-9 then S.want=nil;log('TEMPO_WHEEL '..why..' -> %0 was for the last rival only, full slowdown again (KORU ACIK keeps only a wish above %0)')
 end
end
M.newFight=newFight
function M.apply(world,refName)
 if not finite(world)then return world end
 local now=os.clock()
 S.applyAt=now
 local st=settings()
 if travelled then travelled=false;if S.lastRef~=nil then newFight(st,'map change');S.lastRef=nil end end
 if refName then
  if refName~=S.lastRef then
   if S.lastRef~=nil then newFight(st,'new target')end
   S.lastRef=refName
  end
  S.refSeenAt=now
 elseif S.lastRef~=nil and(now-(S.refSeenAt or now)>=M.FIGHT_GAP or now<(S.refSeenAt or now))then
  newFight(st,'no target for '..M.FIGHT_GAP..' s (fight over)');S.lastRef=nil
 end
 local P=world<1 and(1-world)*100 or 0
 S.P=P;S.world=world
 if P<=0 or not st.wheel or S.want==nil then return world end
 local s=math.max(0,math.min(S.want,P))
 if s>=P then return world end
 return math.max(world,1-s/100)
end
-- one wheel notch: dir = 1 up / forward (time faster, less slowdown), -1 down / back (time slower, more slowdown, max P)
function M.step(dir)
 local P=S.P or 0;if P<=0 then return false end
 local st=settings();if not st.wheel then return false end
 local cur=M.current()
 local n=cur-dir*st.step
 n=math.floor(n*1e6+.5)/1e6
 if n<0 then n=0 end
 if n>=P-1e-9 then S.want=nil;n=P else S.want=n end
 M.toast()
 if S.logs<30 then S.logs=S.logs+1;log(string.format('TEMPO_WHEEL %s -> %s%% / %s%% (step %s)',dir>0 and'up'or'down',M.fmt(n),M.fmt(P),M.fmt(st.step)))end
 return true
end
function M.toastText()return'ZAMAN YAVASLAMA: %'..M.fmt(M.current())..' / %'..M.fmt(S.P or 0)end
function M.toast()pcall(function()require('goku_toast').push('@tempowheel@'..M.toastText(),{R=.78,G=.5,B=1},2)end)end
-- ---------- wheel input ----------
local gs
local function GS()gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');return gs end
local function blockedNow(pc)
 if not valid(pc)then return true end
 if prop(pc,'bShowMouseCursor')==true then return true end
 local paused=false;pcall(function()paused=GS():IsGamePaused(pc)==true end);if paused then return true end
 local cam=false;pcall(function()cam=Travel.cameraActive()==true end);if cam then return true end
 local sp=package.loaded['goku_settings_panel'];if sp and sp.shown then local ok,v=pcall(sp.shown);if ok and v then return true end end
 return false
end
M.blockedNow=blockedNow
local function tempoOn()local T=package.loaded['goku_tempo'];return T~=nil and T.mode~=nil and T.mode~='off'end
local KEY_UP,KEY_DN
local function keys()if not KEY_UP then KEY_UP={KeyName=FName('MouseScrollUp')};KEY_DN={KeyName=FName('MouseScrollDown')}end;return KEY_UP,KEY_DN end
-- one poll per engine frame; returns dir or nil
function M.poll()
 if not S.armed or S.failed then return nil end
 local pc=S.pc;if not valid(pc)then S.armed=false;return nil end
 local t=nil;pcall(function()t=GS():GetRealTimeSeconds(pc)end)
 if t~=nil then if t==S.lastT then return nil end;S.lastT=t end -- same frame already read
 local dir=nil
 local up,dn=keys()
 local ok,why=pcall(function()
  local a=pc:WasInputKeyJustPressed(up);local b=pc:WasInputKeyJustPressed(dn)
  if a==true and b~=true then dir=1 elseif b==true and a~=true then dir=-1 end
 end)
 if not ok then S.failed=true;S.armed=false;log('TEMPO_WHEEL WasInputKeyJustPressed failed ('..tostring(why)..') - wheel unused this session');return nil end
 if not dir then return nil end
 if blockedNow(pc)then S.armed=false;return nil end -- a menu opened since the last gate
 if settings().invert then dir=-dir end -- job 1406b TEKERLEK YONU: ILERI YAVASLATIR
 M.step(dir)
 return dir
end
-- per-frame loop, only while armed
local function startFast()
 if S.fast then return end
 S.fast=true;S.fastN=(S.fastN or 0)+1
 if S.fastN<=3 then log('TEMPO_WHEEL wheel poll on (per frame)')end
 Travel.loop(1,function()
  if not S.armed or S.failed then S.fast=false;return true end
  pcall(M.poll)
  return false
 end)
end
M.startFast=startFast
-- 250 ms gate: the per-frame poll runs only while this says the feature can use the wheel
local function gate()
 local st=settings()
 local fresh=os.clock()-S.applyAt<1.5
 if S.failed or not(st.wheel and tempoOn()and fresh and(S.P or 0)>0)then S.armed=false;return end
 local pc;pcall(function()pc=require('UEHelpers').GetPlayerController()end)
 S.pc=valid(pc)and pc or nil
 S.armed=S.pc~=nil and not blockedNow(S.pc)
 if S.armed then startFast()end
end
M.gate=gate
local started=false
function M.start()
 if started then return end;started=true
 Travel.loop(250,function()pcall(gate)end)
end
-- ---------- AYARLAR rows (OYNANIS > DOVUS, under ZAMAN) ----------
M.INFO={}
M.INFO.tempoWheel="ZAMAN aciksa ve rakipten gucluysen fare tekerlegi yavaslamayi ayarlar.\n\n   ACIK: tekerlek ILERI = zaman hizlanir (en az normal zaman), GERI = zaman yavaslar (en fazla gucunun verdigi kadar)\n   KAPALI: tekerlek bos, hep tam guc yavaslamasi\n\nHer tik TEKERLEK ADIMI kadar; ekranda ZAMAN YAVASLAMA: %simdiki / %en fazla.\nImlec ya da menu acikken tekerlek menude kalir; oyunun kendi tekerlek islevi yine calisir.\nYonu TEKERLEK YONU satiri ters cevirir." -- job 1406b: + direction note
M.INFO.tempoInvert="Fare tekerleginin yonu.\n\n   ILERI HIZLANDIRIR: ileri / yukari = zaman hizlanir, geri / asagi = zaman yavaslar (varsayilan)\n   ILERI YAVASLATIR: tersi; ileri / yukari = zaman yavaslar, geri / asagi = zaman hizlanir\n\nSinirlar ayni: en az normal zaman, en fazla gucunun verdigi yavaslama." -- job 1406b
M.INFO.tempoStep="Bir tekerlek tikinin yavaslamayi kac puan degistirdigi.\n\nAralik: %0.0001 - %50.\nTikla: liste acilir; kutuya sayi yazip UYGULA, orn. 0.0001, %1 ya da 1.5."
M.INFO.tempoKeep="Yeni rakipte yavaslamanin nasil baslayacagi.\n\n   ACIK: ayarladigin yavaslama (orn. %30) yeni rakipte de surer; yeni rakip daha azina izin veriyorsa o kadar\n   KAPALI: her yeni rakipte tam guc yavaslamasiyla baslar\n\nACIK iken istegin sonraki rakipler icin saklanir; %0 secersen sadece o rakip icindir.\nYeni rakip = baska hedef, 10 sn hedefsiz kalmak ya da harita degisimi." -- job 1630
M.WHEEL_OFF_NOTE='TEKERLEK ILE ZAMAN KAPALI iken etkisiz.'
M.STEP_BAD='Gecersiz deger: %0.0001 - %50 arasi bir sayi yaz (orn. 0.0001, %1, 1,5)'
function M.stepText(v)return'TEKERLEK ADIMI: %'..M.fmt(v)end
function M.setStep(v)
 local n=tonumber(v);if not n then n=M.parseStep(tostring(v))end
 if not n then return false end
 n=math.max(M.STEP_MIN,math.min(M.STEP_MAX,n));n=math.floor(n*10000+.5)/10000
 wr(M.STEP_FILE,M.fmt(n));M.invalidate()
 local ok=math.abs(settings().step-n)<1e-9
 log('TEMPO_WHEEL step -> '..M.fmt(n)..'% ('..(ok and'ok'or('YAZILAMADI '..M.STEP_FILE))..')')
 return ok
end
function M.applyStepText(s)
 local n=M.parseStep(s)
 if not n then log('TEMPO_WHEEL step input refused: '..tostring(s));return false,M.STEP_BAD end
 return M.setStep(n)
end
function M.stepOptions()
 local cur=settings().step;local out={};local known=false
 for _,n in ipairs(M.STEP_PRESETS)do local sel=math.abs(n-cur)<1e-9;if sel then known=true end
  out[#out+1]={value=n,label=(sel and'> 'or'')..'%'..M.fmt(n),selected=sel,current=false,locked=false}end
 if not known then out[#out+1]={value=cur,label='> %'..M.fmt(cur),selected=true,current=false,locked=false}end
 return out
end
function M.stepTitle()return'TEKERLEK ADIMI  |  SIMDI: %'..M.fmt(settings().step)..'  |  YAZ:'end
function M.rows()
 local t={}
 t.tempoWheel={key='tempoWheel',text=function()return'TEKERLEK ILE ZAMAN: '..(settings().wheel and'ACIK'or'KAPALI')end,on=function()return settings().wheel end,
  colors={{R=.62,G=.3,B=.9,A=.95}},file=M.WHEEL_FILE,
  flip=function()local n=settings().wheel and'off'or'on';wr(M.WHEEL_FILE,n);M.invalidate();log('TEMPO_WHEEL wheel -> '..n)end}
 t.tempoStep={key='tempoStep',text=function()return M.stepText(settings().step)end,on=function()return true end,
  colors={{R=.5,G=.3,B=.8,A=.95}},file=M.STEP_FILE,inactive=function()if not settings().wheel then return M.WHEEL_OFF_NOTE end end,
  menu=true,options=function()return M.stepOptions()end,choose=function(v)return M.setStep(v)end,menuTitle=function()return M.stepTitle()end,
  input={hint=function()return'%0.0001 - %50'end,value=function()return M.fmt(settings().step)end,apply=function(s)return M.applyStepText(s)end},
  flip=function()local cur=settings().step;local n=M.STEP_PRESETS[1] -- no list popup: cycle the presets
   for _,p in ipairs(M.STEP_PRESETS)do if p>cur+1e-9 then n=p;break end end;M.setStep(n)end}
 t.tempoKeep={key='tempoKeep',text=function()return'YAVASLAMAYI KORU: '..(settings().keep and'ACIK'or'KAPALI')end,on=function()return settings().keep end,
  colors={{R=.55,G=.35,B=.85,A=.95}},file=M.KEEP_FILE,inactive=function()if not settings().wheel then return M.WHEEL_OFF_NOTE end end,
  flip=function()local n=settings().keep and'off'or'on';wr(M.KEEP_FILE,n);M.invalidate();log('TEMPO_WHEEL keep -> '..n)end}
 -- job 1406b WHEEL_INVERT row
 t.tempoInvert={key='tempoInvert',text=function()return'TEKERLEK YONU: '..(settings().invert and'ILERI YAVASLATIR'or'ILERI HIZLANDIRIR')end,on=function()return true end,
  colors={{R=.58,G=.32,B=.88,A=.95}},file=M.INVERT_FILE,inactive=function()if not settings().wheel then return M.WHEEL_OFF_NOTE end end,
  flip=function()local n=settings().invert and'off'or'on';wr(M.INVERT_FILE,n);M.invalidate();log('TEMPO_WHEEL invert -> '..n..(n=='on'and' (forward = slower)'or' (forward = faster)'))end}
 return t
end
return M
