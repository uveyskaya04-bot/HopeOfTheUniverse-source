-- Claude 2026-11-25 jobs 3020+ FACE_FIX (user 'yuz animasyonlarindaki eksiklikleri gider'): in-game meshes that had no DBSZ face morphs get a
-- twin WITH the morphs (transferred from the native DBSZ face; geometry / UV / weights / material slots unchanged) in ZZ_GokuFaceFix*_P.
-- This module merges the generated data files goku_face_fix_<batch>.lua; a batch whose pak is missing on disk is ignored (nothing changes).
-- map[in-game mesh] = twin, rev[twin] = in-game mesh; libs = {path, pat} (ObjectLibrary + the form pattern it is rooted for).
local M={map={},rev={},libs={},n=0,batches={}}
for i=1,40 do
 local ok,D=pcall(require,'goku_face_fix_b'..i);if not ok then ok,D=pcall(dofile,'Mods/GokuVisualPreview/Scripts/goku_face_fix_b'..i..'.lua')end -- other mods' Lua states read it by file
 if ok and type(D)=='table'and type(D.map)=='table'then
  local f=D.PAK and io.open(D.PAK,'rb')
  if f then f:close();M.batches[#M.batches+1]='b'..i;M.libs[#M.libs+1]={path=D.LIB,pat=D.PAT}
   for a,x in pairs(D.map)do if not M.map[a]then M.map[a]=x;M.rev[x]=a;M.n=M.n+1 end end end
 end
end
-- profiles {ALS={mesh=...},Flight={...}}: the mesh is swapped for its twin (r.meshNoFace keeps the old path)
function M.patchProfiles(profiles)
 local n=0
 for _,p in pairs(profiles or{})do if type(p)=='table'then for _,k in ipairs({'ALS','Flight'})do local r=p[k];local x=type(r)=='table'and r.mesh and M.map[r.mesh]
  if x then r.meshNoFace=r.mesh;r.mesh=x;n=n+1 end end end end
 return n
end
-- goku_tail_forms bodies: a twin keeps the tail row of its in-game mesh (its tail-less 'nt' copy -> that copy's twin when there is one)
function M.patchTail(D)
 if type(D)~='table'or type(D.bodies)~='table'or D.__faceFix then return 0 end;D.__faceFix=true;local n=0
 for o,x in pairs(M.map)do local e=D.bodies[o];if e and not D.bodies[x]then local c={};for k,v in pairs(e)do c[k]=v end;if c.nt and M.map[c.nt]then c.nt=M.map[c.nt]end;D.bodies[x]=c;n=n+1 end end
 return n
end
function M.wants(lb,form) -- is this batch library rooted for this form? (PAT = Lua pattern or list of patterns)
 if type(form)~='string'then return false end;local p=lb.pat
 if type(p)=='string'then return form:find(p)~=nil end
 if type(p)=='table'then for _,q in ipairs(p)do if form:find(q)then return true end end end
 return false
end
function M.orig(p)return M.rev[p]or p end
-- the Broly body-size table (aura size / weapon grip) is keyed by mesh path: a twin reads the size of its in-game mesh
do local okS,S=pcall(require,'goku_broly_body_sizes');if okS and type(S)=='table'and type(S.meshes)=='table'then for a,x in pairs(M.map)do if S.meshes[a]and not S.meshes[x]then S.meshes[x]=S.meshes[a]end end end end
return M
