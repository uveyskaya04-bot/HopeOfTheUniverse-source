-- Claude 2026-11-05 job 942 (fork U, idea 'agirlikli kiyafet'): WEIGHTED_CLOTHING. Shift+F10 puts the weighted training clothes on /
-- takes them off. While on: walk and flight speed x0.6 (CharacterMovement MaxWalkSpeed / MaxFlySpeed of the walking and the flight
-- body, re-applied when the game changes them). Taking them off after wearing them gives 20 s of speed x(1+0.3*w) and power x(1+0.5*w),
-- w = worn time / 60 s (max 1), power through _G.GokuExtraPower. No cape model yet (toast + HUD line only). State is not saved: a
-- new game start begins without the weights. Off: Mods/GokuMod/u_weighted.txt = off.
local M={SLOW=.6,BOOST_SPEED=.3,BOOST_POWER=.5,BOOST_SEC=20,FULL_AFTER=60}
local function close(a,b)return a and b and math.abs(a-b)<=math.max(1e-3,math.abs(b)*1e-4)end
function M.start(api,U)
 local st={on=false,since=0,boostUntil=0,w=0,recs={},hudAt=0}
 local function speedK(now)
  if st.on then return M.SLOW end
  if now<st.boostUntil then return 1+M.BOOST_SPEED*st.w end
  return 1
 end
 local function bodies()
  local _,pawn,owner=U.player();local out={};local seen={}
  for _,b in ipairs({pawn,owner})do if U.valid(b)then local cm=U.prop(b,'CharacterMovement')
   if U.valid(cm)then local n=cm:GetFullName();if not seen[n]then seen[n]=true;out[#out+1]={cm=cm,key=n}end end end end
  return out
 end
 local FIELDS={'MaxWalkSpeed','MaxFlySpeed'}
 local function applySpeed(k)
  local live={}
  for _,b in ipairs(bodies())do
   live[b.key]=true
   local r=st.recs[b.key]or{orig={},applied={}};st.recs[b.key]=r;r.cm=b.cm
   for _,f in ipairs(FIELDS)do local cur=U.num(U.prop(b.cm,f))
    if cur then
     if not close(cur,r.applied[f])then r.orig[f]=cur end
     local want=r.orig[f]*k
     if k==1 then if r.applied[f]and close(cur,r.applied[f])then U.set(b.cm,f,r.orig[f])end;r.applied[f]=nil
     elseif not close(cur,want)then U.set(b.cm,f,want);r.applied[f]=want end
    end
   end
  end
  if k==1 then for key,r in pairs(st.recs)do if not live[key]then st.recs[key]=nil end end end
 end
 U.bind(U.KEY.SHIFT_F10,'SHIFT',function()
  if not U.on('weighted')then return end
  local now=os.clock()
  if not st.on then st.on=true;st.since=now;st.boostUntil=0;U.setFactor('weighted',1)
   U.toast('AGIRLIKLI KIYAFET giyildi: yavassin (Shift+F10: cikar)','.8,.7,.5',4)
  else st.on=false;st.w=math.min(1,(now-st.since)/M.FULL_AFTER);st.boostUntil=now+M.BOOST_SEC
   U.setFactor('weighted',1+M.BOOST_POWER*st.w)
   U.toast(string.format('AGIRLIK CIKTI! %d sn hiz x%.2f guc x%.2f',M.BOOST_SEC,1+M.BOOST_SPEED*st.w,1+M.BOOST_POWER*st.w),'1,.9,.3',4)
  end
  U.log(string.format('WEIGHTED %s w=%.2f',st.on and'on'or'off',st.w))
  applySpeed(speedK(now))
 end)
 U.loop(250,function()
  local now=os.clock()
  if not U.on('weighted')then if st.on or now<st.boostUntil then st.on=false;st.boostUntil=0;U.setFactor('weighted',1)end applySpeed(1);return end
  if not st.on and st.boostUntil>0 and now>=st.boostUntil then st.boostUntil=0;U.setFactor('weighted',1);U.toast('Agirlik bonusu bitti','.8,.8,.8',2)end
  applySpeed(speedK(now))
  if st.on and now>=st.hudAt then st.hudAt=now+60;if now-st.since>5 then U.toast(string.format('AGIRLIKLI: %d sn',math.floor(now-st.since)),'.8,.7,.5',2)end end
 end)
 U.api=U.api or api
end
return M
