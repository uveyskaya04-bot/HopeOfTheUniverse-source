local M={}
M.rows={{id='default',title='VARSAYILAN'}}
M.rows[#M.rows+1]={id='NativeSword',title='ENERJI KILICI'}
M.rows[#M.rows+1]={id='Saber',title='DOGU SAVASCISI KILICI'}
M.rows[#M.rows+1]={id='DojoSword',title='DOJO KILICI'}
M.rows[#M.rows+1]={id='Katana',title='KATANA'}
M.rows[#M.rows+1]={id='KatanaPair',title='IKILI KATANA SETI'}
M.rows[#M.rows+1]={id='Trunks',title='TRUNKS KILICI'}
M.rows[#M.rows+1]={id='Janemba',title='JANEMBA KILICI'}
M.rows[#M.rows+1]={id='Knight',title='SOVALYE KILICI',swordOnly=true} -- Claude 2026-11-23 job 2453 KNIGHT_SWORD: Tundra statue sword (ZZ_GokuKnightSword_P), sword selectors only
M.rows[#M.rows+1]={id='Hammer',title='INFERNO HAMMER'}
M.rows[#M.rows+1]={id='Pole',title='GOKU ASASI'}
M.rows[#M.rows+1]={id='TBStaff',title='TIME BREAKER ASASI'} -- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: Time Breaker SSJ4 Goku staff (Lenon pack), same catalog convention / grip / scale as GOKU ASASI
M.rows[#M.rows+1]={id='BlackScythe',title='BLACK TIRPANI'}
M.rows[#M.rows+1]={id='Anubis',title='ANUBIS SILAHI'}
M.rows[#M.rows+1]={id='Ripper',title='RIPPER GHOST SILAHI'}
M.rows[#M.rows+1]={id='Reaper',title='GRIM REAPER TIRPANI'}
M.rows[#M.rows+1]={id='Spear',title='DOJO MIZRAGI'}
M.rows[#M.rows+1]={id='Club',title='DOJO SOPASI'}
M.rows[#M.rows+1]={id='Knife',title='BICAK'}
local directory='Mods/GokuVisualPreview/'
local path=directory..'melee_choices.txt'
M.grips={{id='default',title='VARSAYILAN'},{id='one',title='TEK SILAH'},{id='two',title='CIFT SILAH'}}
M.leftRows={{id='none',title='YOK'},{id='same',title='SAG ELLE AYNI'}}
for _,r in ipairs(M.rows)do if r.id~='default'then M.leftRows[#M.leftRows+1]=r end end
local selected={staff='default',sword='default',grip='default',staffLeft='none',swordLeft='none'};local nextRead=-1;local meshes={};local retained
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local ids={};for _,r in ipairs(M.rows)do ids[r.id]=true end
local swordOnly={};for _,r in ipairs(M.rows)do if r.swordOnly then swordOnly[r.id]=true end end -- job 2453
local function leftChannel(k)return k=='staffLeft'or k=='swordLeft'end
local function allowed(k,id)
 if k=='grip'then return id=='default'or id=='one'or id=='two'end
 if swordOnly[id]and(k=='staff'or k=='staffLeft')then return false end -- job 2453
 if leftChannel(k)then return id=='none'or id=='same'or(id~='default'and ids[id]==true)end
 return(k=='staff'or k=='sword')and ids[id]==true
end
local staffLists={} -- job 2453: sword-only rows (KNIGHT SWORD) are not offered on the staff selectors
function M.options(channel)
 local list=channel=='grip'and M.grips or leftChannel(channel)and M.leftRows or M.rows
 if channel=='staff'or channel=='staffLeft'then
  local t=staffLists[channel];if not t then t={};for _,r in ipairs(list)do if not swordOnly[r.id]then t[#t+1]=r end end;staffLists[channel]=t end;return t
 end
 return list
end
function M.load()
 local t=os.time();if t<nextRead then return end;nextRead=t+1
 local h=io.open(path,'r');if not h then return end;local s=h:read('*a');h:close()
 for _,channel in ipairs({'staff','sword','grip','staffLeft','swordLeft'})do
  local value=s:match(channel..'=([%w_]+)')
  if allowed(channel,value)then selected[channel]=value
  elseif leftChannel(channel)and not value then selected[channel]=selected.grip=='two'and'same'or'none'end
 end
end
function M.current(channel)M.load();return selected[channel]or'default'end
function M.select(channel,id)
 if not allowed(channel,id)then return false end
 M.load();local old={};for k,v in pairs(selected)do old[k]=v end;selected[channel]=id
 if channel=='grip'then selected.staffLeft=id=='two'and'same'or'none';selected.swordLeft=selected.staffLeft
 elseif leftChannel(channel)then selected.grip=(selected.staffLeft~='none'or selected.swordLeft~='none')and'two'or'one'end
 local tmp=path..'.pending';local h=io.open(tmp,'w');if not h then selected=old;return false end
 for _,key in ipairs({'staff','sword','grip','staffLeft','swordLeft'})do h:write(key..'='..selected[key]..'\n')end;h:close()
 local previous=io.open(path,'r');local before;if previous then before=previous:read('*a');previous:close()end
 os.remove(path);local ok=os.rename(tmp,path)
 if not ok then if before then local restore=io.open(path,'w');if restore then restore:write(before);restore:close()end end;selected=old;return false end
 nextRead=os.time()+1;return true
end
function M.left(channel)return M.current(channel..'Left')end
function M.byId(id,channel)local pair=meshes[id];local mesh=pair and pair[channel];return valid(mesh)and mesh or nil end
function M.preload(logger)
 if valid(retained)then return true end
 local D='/Game/GokuMeleeCatalog';local package=D..'/GokuMeleeCatalogLibrary';local lib=StaticFindObject(package..'.GokuMeleeCatalogLibrary')
 if not valid(lib)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  if valid(registry)then pcall(function()lib=registry:GetAsset({ObjectPath=FName(package..'.GokuMeleeCatalogLibrary'),PackageName=FName(package),PackagePath=FName(D),AssetName=FName('GokuMeleeCatalogLibrary'),AssetClass=FName('ObjectLibrary')})end)end
 end
 if not valid(lib)then if logger then logger('MELEE model library unavailable')end;return false end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary')
 retained=StaticConstructObject(cls,lib:GetOuter(),FName('GokuMeleeCatalogRetained'),0x80,0,false,false,lib)
 if not valid(retained)then return false end
 pcall(function() --[[ Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: the TB staff meshes (/Game/GokuMeleeCatalog/Meshes/SM_TBStaff_*) are retained through their own library ]] local p='/Game/GokuTBSSJ4/Runtime/GokuTBSSJ4WeaponLibrary';local n='GokuTBSSJ4WeaponLibrary';local x=StaticFindObject(p..'.'..n);if not valid(x)then local g=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');if valid(g)then x=g:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuTBSSJ4/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})end end;if valid(x)then M.tbRetained=StaticConstructObject(cls,x:GetOuter(),FName('GokuTBSSJ4WeaponRetained'),0x80,0,false,false,x)elseif logger then logger('MELEE TB staff library unavailable')end end)
 for _,r in ipairs(M.rows)do if r.id~='default'then
  meshes[r.id]={}
  for _,channel in ipairs({'Staff','Sword'})do local n='SM_'..r.id..'_'..channel;local o=StaticFindObject(D..'/Meshes/'..n..'.'..n);if valid(o)then meshes[r.id][channel:lower()]=o end end
 end end
 pcall(function() -- Claude 2026-11-23 job 2453 KNIGHT_SWORD: sword + shield meshes (/Game/GokuKnightSword, ZZ_GokuKnightSword_P) retained through their own library
  local p='/Game/GokuKnightSword/GokuKnightSwordLibrary';local n='GokuKnightSwordLibrary';local x=StaticFindObject(p..'.'..n)
  if not valid(x)then local g=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');if valid(g)then x=g:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuKnightSword'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})end end
  if valid(x)then M.knightRetained=StaticConstructObject(cls,x:GetOuter(),FName('GokuKnightSwordRetained'),0x80,0,false,false,x)end
  local s=StaticFindObject('/Game/GokuKnightSword/SM_Knight_Sword.SM_Knight_Sword');if valid(s)then meshes.Knight=meshes.Knight or{};meshes.Knight.sword=s end
  local h=StaticFindObject('/Game/GokuKnightSword/SM_Knight_Shield.SM_Knight_Shield');if valid(h)then M.knightShield=h end
  if logger then logger('MELEE knight sword '..(valid(s)and'ready'or'MISSING')..', shield '..(valid(h)and'ready'or'MISSING'))end
 end)
 M.load();return true
end
-- job 2453 KNIGHT_SHIELD: the knight sword is in exactly one hand (right only or left only; 'same' on the left copies the right weapon)
function M.knightOneHand()
 local r=M.current('sword');local l=M.left('sword');local rk=r=='Knight';local lk=l=='Knight'or(l=='same'and rk)
 return rk~=lk
end
function M.shield()return valid(M.knightShield)and M.knightShield or nil end
function M.override(channel)
 local id=M.current(channel);local pair=meshes[id];local mesh=pair and pair[channel];return valid(mesh)and mesh or nil
end
return M
