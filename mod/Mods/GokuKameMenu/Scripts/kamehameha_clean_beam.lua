-- Clean view owns a plain beam surface; it never spawns NS_Beam root/tip FX.
local M={}
local function valid(o)return o and o:IsValid()end
function M.new(log)
 local c={};local core,shell,retained
 local function load(name)
  local path='/Game/GokuCleanBeam/'..name;local o=StaticFindObject(path..'.'..name)
  do local okP,SP=pcall(require,'goku_skill_preload');if okP and type(SP)=='table'then if name:find('Library',1,true)then return nil end;return SP.get(path..'.'..name,'Material')end end -- Claude 2026-11-14 job 1492 SKILL_PRELOAD (job 1501: no library)
  if not valid(o)then
   local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   if valid(registry)then o=registry:GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName('/Game/GokuCleanBeam'),AssetName=FName(name),AssetClass=FName(name:find('Library',1,true)and'ObjectLibrary'or'Material')})end
  end
  return o
 end
 function c.prepare()
  if not valid(retained)then
   local source=load('GokuCleanBeamLibrary')
   if valid(source)then retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuCleanBeamRetained'),0x80,0,false,false,source)end
  end
  if not valid(core)then core=load('M_CleanCore')end
  if not valid(shell)then shell=load('M_CleanShell')end
 end
 function c.bind(component,color)
  c.prepare();if not valid(core)or not valid(shell)then log('CLEAN_BEAM materials missing; existing beam body retained');return end
  local materials={}
  local coreIndex=component:GetMaterialIndex(FName('Core'));if coreIndex<0 then coreIndex=0 end
  local shellIndex=component:GetMaterialIndex(FName('Shell'));if shellIndex<0 then shellIndex=1 end
  for _,binding in ipairs({{coreIndex,core},{shellIndex,shell}})do
   local m=component:CreateDynamicMaterialInstance(binding[1],binding[2],FName('None'))
   if valid(m)then m:SetVectorParameterValue(FName('BeamColor'),{R=color.R,G=color.G,B=color.B,A=1});materials[#materials+1]=m end
  end
  return {materials=materials,r=color.R,g=color.G,b=color.B}
 end
 function c.update(token,color,time)
  if not token then return end
  -- Keep energy flowing during world slow-time; throttle two small MID writes.
  if type(time)=='number'and time==time and(not token.time or time-token.time>=1/30)then
   for _,m in ipairs(token.materials)do if valid(m)then m:SetScalarParameterValue(FName('BeamTime'),time)end end
   token.time=time
  end
  if token.r==color.R and token.g==color.G and token.b==color.B then return end
  for _,m in ipairs(token.materials)do if valid(m)then m:SetVectorParameterValue(FName('BeamColor'),{R=color.R,G=color.G,B=color.B,A=1})end end
  token.r,token.g,token.b=color.R,color.G,color.B
 end
 return c
end
return M
