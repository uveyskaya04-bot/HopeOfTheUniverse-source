-- Same sqrt(virtual maximum health * best damage) comparison as relative speed.
-- A locked opponent is authoritative. Other candidates must actually target us.
local M={}
local enemies,scanAt,world={},0,nil
local checkedAt,answer,identity,power=0,false,nil,nil
local function valid(o)if not o or type(o)~='userdata'and type(o)~='table'then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local leftWorlds,curWorld={},nil -- job 2187 TARGET_SUBLEVEL: worlds the player has LEFT; an actor of any other UWorld counts as this map
--  (UE4SS GetWorld walks the outer chain: an NPC placed in a streamed sub-level returns the sub-level UWorld, e.g. SublevelForest/Dragon_Den)
local function okWorld(a,w)if curWorld~=w then if curWorld then leftWorlds[curWorld]=true end;leftWorlds[w]=nil;curWorld=w end
 local ok,n=pcall(function()return a:GetWorld():GetFullName()end);if not ok or type(n)~='string'then return false end;return n==w or not leftWorlds[n]end
local function positive(o,keys)for _,k in ipairs(keys)do local v=prop(o,k);if finite(v)and v>0 then return v end end end
local function best(o)local d=0;for _,k in ipairs({'Damage','MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','ExtinctionDamage'})do local v=prop(o,k);if finite(v)then d=math.max(d,v)end end;return d end
local function same(a,b)return valid(a)and valid(b)and a:GetFullName()==b:GetFullName()end
local function rating(hp,dmg)if hp and dmg and hp>0 and dmg>0 then return math.sqrt(hp)*math.sqrt(dmg)end end
function M.stronger(owner,pc)
 if not valid(owner)or not valid(pc)then return false end
 local pawn=pc:K2_GetPawn();if not valid(pawn)then return false end
 local w=owner:GetWorld():GetFullName();if w~=world then world=w;enemies={};scanAt=0;checkedAt=0;identity=nil end
 local hp=positive(owner,{'HealthMaximumPlayer'});local base=prop(prop(owner,'SaveBuffer'),'HealthNumberStat');local factor=prop(owner,'TransformMultipler')
 if hp and hp>=1900000000 and finite(base)and base>0 and finite(factor)and factor>0 then hp=math.max(hp,math.max(6,math.min(1900000000,base))*factor)end
 local fraction=require('goku_power_fraction').fraction();local me=rating(hp and hp*fraction,best(owner));if not me then return false end
 local locked=prop(owner,'LockONActor');if not valid(locked)then locked=prop(pawn,'LockONActor')end
 local origin=pawn:K2_GetActorLocation()
 local function stronger(a,authoritative)
  if not valid(a)or same(a,owner)or same(a,pawn)or not okWorld(a,w)then return false end -- job 2187 TARGET_SUBLEVEL
  if prop(a,'dead?')==true or prop(a,'IsDead')==true or prop(a,'AIHealthEmpty')==true then return false end
  local health;for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then health=v;break end end;if not health or health<=0 then return false end
  local p=a:K2_GetActorLocation();if(p.X-origin.X)^2+(p.Y-origin.Y)^2+(p.Z-origin.Z)^2>20000^2 then return false end
  if not authoritative then
   local targeted=false
   for _,key in ipairs({'LockONActor','TargetActor','Enemy','AttackTarget','Target'})do local target=prop(a,key);if same(target,owner)or same(target,pawn)then targeted=true;break end end
   if not targeted then return false end
  end
  local pr=rating(positive(a,{'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})or health,best(a))
  return pr~=nil and pr>me
 end
 if stronger(locked,true)then return true end
 local key=owner:GetFullName()..'|'..pawn:GetFullName()
 if os.clock()<checkedAt and identity==key and power==me then return answer end
 checkedAt=os.clock()+1;identity=key;power=me
 if os.clock()>=scanAt then
  scanAt=os.clock()+10;enemies={};local seen={}
  for _,class in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'})do
   if #enemies>=256 then break end
   for _,a in ipairs(FindAllOf(class)or{})do if valid(a)then local n=a:GetFullName();if not seen[n]then seen[n]=true;enemies[#enemies+1]=a;if #enemies>=256 then break end end end end
  end
 end
 for _,a in ipairs(enemies)do if stronger(a,false)then answer=true;return true end end
 answer=false;return false
end
-- IKARI_MATCH (user 01.11 16:45/16:47 'sadece kilitlenen rakibe kiyasla'): locked target's power / our power, read once when Ikari
-- starts (same rating as stronger()). Returns 0 without a living lock-on target.
function M.ratio(owner,pc)
 if not valid(owner)or not valid(pc)then return 0 end
 local pawn=pc:K2_GetPawn();if not valid(pawn)then return 0 end
 local w=owner:GetWorld():GetFullName()
 local hp=positive(owner,{'HealthMaximumPlayer'});local base=prop(prop(owner,'SaveBuffer'),'HealthNumberStat');local factor=prop(owner,'TransformMultipler')
 if hp and hp>=1900000000 and finite(base)and base>0 and finite(factor)and factor>0 then hp=math.max(hp,math.max(6,math.min(1900000000,base))*factor)end
 local fraction=require('goku_power_fraction').fraction();local me=rating(hp and hp*fraction,best(owner));if not me then return 0 end
 local locked=prop(owner,'LockONActor');if not valid(locked)then locked=prop(pawn,'LockONActor')end
 local origin=pawn:K2_GetActorLocation();local top,who=0,nil
 local function look(a,authoritative)
  if not valid(a)or same(a,owner)or same(a,pawn)or not okWorld(a,w)then return end -- job 2187 TARGET_SUBLEVEL
  if prop(a,'dead?')==true or prop(a,'IsDead')==true or prop(a,'AIHealthEmpty')==true or prop(a,'RealmAlly')==true then return end
  local health;for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then health=v;break end end;if not health or health<=0 then return end
  local p=a:K2_GetActorLocation();if(p.X-origin.X)^2+(p.Y-origin.Y)^2+(p.Z-origin.Z)^2>20000^2 then return end
  if not authoritative then
   local targeted=false
   for _,key in ipairs({'LockONActor','TargetActor','Enemy','AttackTarget','Target','SeenActorAI','AttackerReferenceAI'})do local target=prop(a,key);if same(target,owner)or same(target,pawn)then targeted=true;break end end
   if not targeted then return end
  end
  local pr=rating(positive(a,{'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})or health,best(a))
  if pr and pr/me>top then top=pr/me;who=a end
 end
 look(locked,true)
 return top,who
end
require('goku_travel_guard').listen(function()enemies={};world=nil;scanAt=0;checkedAt=0;answer=false;identity=nil;power=nil end)
return M
