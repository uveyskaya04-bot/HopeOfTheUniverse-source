-- Claude 2026-11-05 job 980 EXTRA_LINES (user 16:28 '1: yap'): many more SZ battle lines for every hero voice set, from the
-- Sparking ZERO banks (ZZ_GokuExtraLines_P, clips XL_<lang>_<variant>_<id> in /Game/GokuExtraLines/Voice/<lang>/).
--  * merged pools (half the time an extra line, else the user's own pool): fight start, victory, low health, transform shout
--  * new moments: 'frustrated' after a heavy hit, 'excited' / 'serious' now and then in a long fight
--  * shares the player's voice set with GokuMod (CHAR_DIALOG) and honours GokuMod's quiet window while a dialogue line plays
-- Switch: Mods/GokuVisualPreview/extra_lines.txt = off (AYARLAR > OYNANIS > EK REPLIKLER).
local M={FILE='Mods/GokuVisualPreview/extra_lines.txt',VOICE_FILE='Mods/GokuVisualPreview/player_voice.txt',
 QUIET_FILE='Mods/GokuVisualPreview/voice_quiet.txt',FIGHT_FILE='Mods/GokuKameMenu/fight_state.txt',GAP=14,DIR='/Game/GokuExtraLines/Voice/'}
local okD,D=pcall(require,'goku_voice_more_data');if not okD then D={cats={},dialog={},text={}}end
M.data=D
local function rd(p)local ok,f=pcall(io.open,p,'r');if not(ok and f)then return nil end;local v=f:read('*l');f:close();return v end
local function wr(p,s)pcall(function()local f=io.open(p,'w');if f then f:write(s);f:close()end end)end
local onCache,onAt=true,-99
function M.on()local t=os.clock();if t-onAt>=3 then onAt=t;local v=rd(M.FILE);onCache=not(v and v:lower():match('off'))end;return onCache end
-- goku_voice categories that get extra lines (category -> data pool)
M.MERGE={combatStart='start',combatEnd='victory',victory='victory',low='struggle',transform='transform',frustrated='frustrated',excited='excited',serious='serious'}
M.ONLY={frustrated=true,excited=true,serious=true} -- new moments: the extra pool is the only pool
function M.isToken(id)return type(id)=='string'and id:sub(1,3)=='XL:'end
function M.clipName(lang,v,id)return'XL_'..lang..'_'..v..'_'..id:sub(4)end
function M.isClip(name)return type(name)=='string'and name:sub(1,3)=='XL_'end
function M.ids(v,pool)local c=D.cats[v];return c and c[pool]end
function M.merge(v,cat,base)
 local pool=M.MERGE[cat];if not pool or not M.on()then return base end
 local ids=M.ids(v,pool);if not ids or #ids==0 then return base end
 if not M.ONLY[cat]and base and #base>0 and math.random()<.5 then return base end
 local out={};for i,id in ipairs(ids)do out[i]='XL:'..id end
 return out
end
local st={hp=nil,max=nil,lowAt=-99,extraAt=-99,pending=nil,fightAt=0,inFight=false,fightStart=nil,nextChat=nil,ratio=nil,voiceKey=nil,quietAt=0,plays=0}
M.st=st
local function fight(t)
 if t<st.fightAt then return end;st.fightAt=t+1
 local line=rd(M.FIGHT_FILE);local f,secs,r=(line or''):match('^(%d)%s+(%d+)%s+(%S+)')
 local inF=f=='1';if inF and not st.inFight then st.fightStart=t;st.nextChat=t+25+math.random()*15 end
 st.inFight=inF;st.ratio=tonumber(r)
end
-- called from goku_voice.sync (~120 ms) with the voice state, its play() and the module table
function M.tick(s,play,V,t)
 -- share the player's voice set (variant / language / form) with GokuMod's CHAR_DIALOG
 local v=V.FORM_VARIANT[s.form or'Base']or'00';local key=v..' '..tostring(V.lang)..' '..tostring(s.form)
 if key~=st.voiceKey then st.voiceKey=key;wr(M.VOICE_FILE,key)end
 -- GokuMod dialogue line playing: stay quiet until it ends
 if t>=st.quietAt then st.quietAt=t+.5;local u=tonumber(rd(M.QUIET_FILE)or'');local now=os.time()
  if u and u>now then local q=os.clock()+(u-now);if not V.quietUntil or V.quietUntil<q then V.quietUntil=q end end end
 if not M.on()or not s.parent then return end
 fight(t)
 local hp,max=s.hp,s.max
 if hp and max and max>0 then
  if st.hp and st.max==max then
   local drop=(st.hp-hp)/max
   -- frustrated line shortly after a heavy hit (the hurt grunt plays first)
   if drop>=.06 and hp>0 and not st.pending and t-st.extraAt>=M.GAP and math.random()<.35 then st.pending={cat='frustrated',at=t+.9}end
   -- low health: once when health falls under 30 %
   if hp/max<.3 and st.hp/max>=.3 and hp>0 and t-st.lowAt>=40 then st.lowAt=t;st.pending={cat='low',at=t+.4}end
  end
  st.hp=hp;st.max=max
 end
 -- long fight: now and then an excited (we are ahead) or serious (enemy is stronger) line
 if st.inFight and st.nextChat and t>=st.nextChat then
  st.nextChat=t+35+math.random()*20
  if not st.pending and t-st.extraAt>=M.GAP then st.pending={cat=(st.ratio and st.ratio<1)and'excited'or'serious',at=t}end
 end
 if not st.inFight then st.nextChat=nil end
 local p=st.pending
 if p and t>=p.at then
  st.pending=nil
  if t-p.at<4 then local ok,r=pcall(play,p.cat);if ok and r then st.extraAt=t;st.plays=st.plays+1 end end
 end
end
-- goku_voice.preload: keep the library rooted (lookup-only during play)
function M.preload(registry,log,valid)
 local lp='/Game/GokuExtraLines/Runtime/GokuExtraLinesLibrary';local src=StaticFindObject(lp..'.GokuExtraLinesLibrary')
 if not valid(src)and valid(registry)then src=registry:GetAsset({ObjectPath=FName(lp..'.GokuExtraLinesLibrary'),PackageName=FName(lp),PackagePath=FName('/Game/GokuExtraLines/Runtime'),AssetName=FName('GokuExtraLinesLibrary'),AssetClass=FName('ObjectLibrary')})end
 if valid(src)then M.retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuExtraLinesRetained'),0x80,0,false,false,src);log('VOICE extra lines retained '..tostring(valid(M.retained)))
 else log('VOICE extra lines library missing')end
end
return M
