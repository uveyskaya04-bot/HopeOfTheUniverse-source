-- Claude 2026-11-07 job 1400 HERO_PASSIVES5, GokuKameMenu part (goku_combat_skills feature, 50 ms).
--  CHEELAININ DOSTLUGU / KONTROLSUZ OFKE (bridge en_broly_splash): every hit on the locked target (it lost health) splashes 10 % of it to
--  EVERY character within 3 m of the target (friends included, never the player), at most every 0.3 s and 8 bodies.
local M={X=.10,R=300,GAP=.3,MAX=8,CLASSES={'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'}}
local Hub,L,H2
local T={key=nil,hp=nil,at=0}
function M.init(h,l)Hub,L=h,l;local ok,m=pcall(require,'goku_cs_hero2');if ok and type(m)=='table'and m.state then H2=m end end
function M.reset()T.key=nil;T.hp=nil end
local function around(c,t,Q)
 local me={};pcall(function()me[c.pawn:GetFullName()]=true end);pcall(function()me[L.prop(c.pawn,'PlayerReference'):GetFullName()]=true end)
 local out={};local tk='';pcall(function()tk=t:GetFullName()end)
 for _,cls in ipairs(M.CLASSES)do local ok,all=pcall(FindAllOf,cls)
  for _,a in ipairs(ok and all or{})do if #out>=M.MAX then return out end
   local okn,n=pcall(function()return a:GetFullName()end)
   if okn and not me[n]and n~=tk and not n:find('Default__',1,true)and L.prop(a,'dead?')~=true then
    local okq,q=pcall(function()return a:K2_GetActorLocation()end)
    if okq and(q.X-Q.X)^2+(q.Y-Q.Y)^2+(q.Z-Q.Z)^2<=M.R*M.R then out[#out+1]=a end
   end
  end
 end
 return out
end
function M.tick(c)
 if not H2 then return end
 local t=c.locked
 if H2.state().en_broly_splash~='1'or not L.valid(t)then T.key=nil;T.hp=nil;return end
 local key;pcall(function()key=t:GetFullName()end);local hp=L.hp(t)
 if key and key==T.key and type(hp)=='number'and type(T.hp)=='number'and hp<T.hp and c.now>=T.at then T.at=c.now+M.GAP
  local amt=(T.hp-hp)*M.X;local Q=t:K2_GetActorLocation();local n=0
  for _,a in ipairs(around(c,t,Q))do L.damage(a,amt);n=n+1 end
  if n>0 then L.log(string.format('HERO_PASSIVE Broly KONTROLSUZ OFKE alan %d hedef dmg=%.3g',n,amt))end
 end
 T.key=key;T.hp=hp
end
return M
