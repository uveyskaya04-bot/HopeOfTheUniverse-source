-- Claude 2026-11-05 job 941 (fork U, idea 'kostum setleri'): COSTUME_SETS. The three worn armour pieces (SaveBuffer EquipedIndexHead /
-- UpperBody / LowerBody) are checked every 2 s. 9 Days stores no series name per piece, so a series is guessed from the item index:
-- pieces with the same index count as one series (the game lists its armour sets in the same order per slot). 2 matching pieces
-- +5 %, all 3 +12 % power (through _G.GokuExtraPower, all stats like the Shenron armour wish). Own sets can be written to
-- Mods/GokuMod/costume_sets.txt, one per line: "<name> <head> <upper> <lower> [percent]" (a matching own set wins).
-- The worn indices are logged (COSTUME_SETS worn ...) and shown in the toast so the guess can be checked. Off: u_sets.txt = off.
local M={TWO=5,THREE=12,FILE='Mods/GokuMod/costume_sets.txt'}
function M.own(text)
 local out={}
 for line in(text or''):gmatch('[^\r\n]+')do
  local name,h,u,l,p=line:match('^%s*(%S+)%s+(%-?%d+)%s+(%-?%d+)%s+(%-?%d+)%s*([%d%.]*)')
  if name then out[#out+1]={name=name,h=tonumber(h),u=tonumber(u),l=tonumber(l),pct=tonumber(p)or M.THREE}end
 end
 return out
end
-- returns percent, label
function M.bonus(h,u,l,own)
 for _,s in ipairs(own or{})do if s.h==h and s.u==u and s.l==l then return s.pct,'SET '..s.name end end
 local function ok(v)return type(v)=='number'and v>0 end
 if ok(h)and h==u and u==l then return M.THREE,'TAM SET #'..math.floor(h)end
 if ok(h)and h==u then return M.TWO,'YARIM SET #'..math.floor(h)end
 if ok(u)and u==l then return M.TWO,'YARIM SET #'..math.floor(u)end
 if ok(h)and h==l then return M.TWO,'YARIM SET #'..math.floor(h)end
 return 0,nil
end
function M.start(api,U)
 local last
 local function read()
  local actor=api.getPlayer and api.getPlayer(true);if not U.valid(actor)then return end
  local b=U.prop(actor,'SaveBuffer');if not U.valid(b)then return end
  local h,u,l=U.num(U.prop(b,'EquipedIndexHead')),U.num(U.prop(b,'EquipedIndexUpperBody')),U.num(U.prop(b,'EquipedIndexLowerBody'))
  return h and math.floor(h),u and math.floor(u),l and math.floor(l)
 end
 U.loop(2000,function()
  if not U.on('sets')then if last then last=nil;U.setFactor('sets',1)end;return end
  local ok,h,u,l=pcall(read);if not ok or h==nil and u==nil and l==nil then return end
  local key=tostring(h)..'/'..tostring(u)..'/'..tostring(l)
  if key==last then return end
  last=key
  local pct,label=M.bonus(h,u,l,M.own(U.readAll(M.FILE)))
  U.setFactor('sets',1+pct/100)
  U.log(string.format('COSTUME_SETS worn %s -> %s +%g%%',key,tostring(label),pct))
  if label then U.toast(string.format('%s: +%g%% guc (parcalar %s)',label,pct,key),'1,.85,.3',4)end
 end)
end
return M
