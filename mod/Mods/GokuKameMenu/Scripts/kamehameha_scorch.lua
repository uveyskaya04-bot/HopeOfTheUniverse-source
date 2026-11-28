-- Reuse 9 Days AN_BP_VoxelDestruction's actual burnt-ground palette entry.
-- Paint density-independent voxel materials; no floating plane or global MID.
local M={CHANNEL=4,TARGET=2,FALLOFF=.5,ENABLED=false}
function M.material()
 return{Type=3,MultiIndex={Channel={Channel=M.CHANNEL},TargetValue=M.TARGET,LockedChannels={}}}
end
function M.new(sphere,log)
 local api={};local failed=false;local noted=false
 function api.paint(world,cut)
  -- Claude 2026-10-21 (user: "son erroru coz"): crash UECC 22F6C688 22:50:31, 113 s, AV read 0xc inside
  -- UE4SS parameter conversion on the GameThread, right after the first crater cut = this SetMaterialSphere
  -- call (nested FVoxelPaintMaterial struct). Native burnt paint is OFF until it is proven safe; the
  -- crater, damage and FX are unchanged. Set M.ENABLED=true only after an in-game test.
  if not M.ENABLED then return false end
  if failed then return false end
  local ok,why=pcall(function()
   -- Identical native palette, strength, falloff type and falloff as the
   -- game's notify. Keep modified-material recording/multithreading OFF.
   sphere:SetMaterialSphere({}, {},world,cut.position,cut.radius,M.material(),1,0,M.FALLOFF,false,false,false,true)
  end)
  if not ok and not failed then failed=true;log('KAME_SCORCH native paint unavailable '..tostring(why))end
  if ok and not noted then noted=true;log('KAME_SCORCH native burnt material channel4 applied')end
  return ok
 end
 return api
end
return M
