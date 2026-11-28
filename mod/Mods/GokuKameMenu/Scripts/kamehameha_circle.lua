-- Native round plane/sphere cuts. No rectangular excavation or smoothing pass.
local M={PATCH_RADIUS=29,SPEED=1.3*1.4*3*15,
 -- Claude 2026-10-21 (user: terraces look fake): small overlapping cuts, rings at half a cut apart,
 -- so depth steps between rings are ~1/20 of the crater depth instead of big flat stairs.
 PATCH_FRACTION=.1,MIN_PATCH=2,RING_STEP=1.12,ARC_STEP=1.12,LAYER_STEP=1.2}
-- Claude 2026-11-20 job 1780 CRATER_SMOOTH (user 20.11 'krater derinligi iyi ama katman katman yapiyor ve o katmanlar kaybolmuyor'):
--  the old layers did NOT overlap vertically (first floor 0.5 voxel under the impact plane, then steps of 1.2 x the cut radius): a
--  TrimSphere only reaches its own radius above its floor, so a 4-7 m terrain sheet stayed between two layers (offline check: 70 % of
--  the bowl had floating sheets, 893 cuts) and each ring's flat floor made an ~8.7 m terrace. Now: (1) layers start LAYER_STEP x cut
--  radius under the top and step by LAYER_STEP (below the 0.61 x radius that every point of a layer is covered), so nothing is left
--  between layers; (2) the floor plane of every cut is tilted to the cone slope (normal = up - slope x outward), so the rings join as
--  one smooth cone / bowl; (3) optional lift(ring, angle) (terrain height above the impact plane, from ground probes) starts the layers
--  that much higher, so a slope / hill inside the crater is not left as a roof over a cave, and lower where the ground falls away (no
--  cuts in the air, e.g. around a mountain top). Size and depth unchanged (200 m / 78 m).
M.LAYER_STEP=.55;M.TILT=true;M.BOTTOM_ROUND=.35 -- Claude 2026-10-22: wider steps (spheres still overlap) = fewer native cuts; 64^3-voxel cuts cost 30-77 ms each (log 09:13)
 -- Claude 2026-10-21 (user: dig faster): ~3x fewer cuts (ring .5->.8, arc .7->.9, layer .5->.8 of a cut) -- Claude 2026-10-21: user asked 15x the dig speed
local function vector(x,y,z)return{X=x,Y=y,Z=z}end
local function sub(a,b)return vector(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
local function length(a)return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z)end
local function unit(a)local n=length(a);assert(n>1e-9,'Degenerate voxel transform');return vector(a.X/n,a.Y/n,a.Z/n)end
local function dot(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function cross(a,b)return vector(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X)end
local function move(p,a,s)return vector(p.X+a.X*s,p.Y+a.Y*s,p.Z+a.Z*s)end
function M.new(world,center,normal,u,v,radius,depth,profile,lift,opts)
 local c0=world:GlobalToLocalFloatBP(center);local c=vector(c0.X,c0.Y,c0.Z)
 local function delta(axis)local q=world:GlobalToLocalFloatBP(move(center,axis,100));return sub(q,c)end
 local du,dv,dn=delta(u),delta(v),delta(normal)
 local U,V=unit(du),unit(dv);local N=unit(cross(U,V));if dot(N,dn)<0 then N=move(vector(0,0,0),N,-1)end
 -- Keep every native sphere's padded bounding cube below64^3 voxels.
 local R=radius*math.min(length(du),length(dv))/100
 local D=depth*math.abs(dot(dn,N))/100
 assert(R>0 and D>0,'Invalid circular crater size')
 local P=math.max(math.min(M.MIN_PATCH,R),math.min(M.PATCH_RADIUS,R*M.PATCH_FRACTION));local outer=math.max(0,R-P)
 -- job 1780: overlapping layers (see the header). Each arc position gets its own level list: it starts lift(ring, angle) above the
 --  impact plane (terrain probes; 0 without probes) and ends on the cone floor. Pass k cuts level k of every arc position that has one,
 --  so the band still opens from the top down; a ring is finished (all passes) before the next ring starts.
 local step=math.max(1e-3,math.min(D,P*M.LAYER_STEP))
 local voxelsPerCm=math.abs(dot(dn,N))/100
 local function levelsFor(r,a)
  local target=D*profile(r,R);local top=0
  -- h > 0: ground above the plane (start higher); h < 0: ground below it (no cuts in the air above it)
  -- job 1810: with the column (above the impact plane, see M.column) the cone only takes the ground up to opts.liftMaxCm, the column the rest
  local cap=D;if type(opts)=='table'and type(opts.liftMaxCm)=='number'and opts.liftMaxCm>=0 then cap=math.min(D,opts.liftMaxCm*voxelsPerCm)end
  if type(lift)=='function'then local ok,h=pcall(lift,r,R,a);if ok and type(h)=='number'and h==h and h~=0 then top=-math.max(-2*D,math.min(h*voxelsPerCm,cap))end end
  local z=top+step
  if z>=target then return{target}end
  local list={z}
  while z<target-1e-9 do z=math.min(target,z+step);list[#list+1]=z end
  return list
 end
 local slope=0;do local h=math.max(1e-3,P*.25);slope=D*(profile(math.max(0,R*.5-h),R)-profile(R*.5+h,R))/(2*h)end -- job 1780 cone slope (depth per voxel outward)
 local ring,index,count,pass=0,0,1,1;local complete=false;local lists,passes,lastIndex
 local function prepareRing()
  lists={};passes=0;lastIndex={}
  for i=0,count-1 do local l=levelsFor(ring,2*math.pi*i/count);lists[i]=l;if #l>passes then passes=#l end end
  for k=1,passes do for i=count-1,0,-1 do if #lists[i]>=k then lastIndex[k]=i;break end end end
 end
 local function setRing(r)
  ring=r;index=0;pass=1
  local spacing=P*M.ARC_STEP
  if ring==outer and outer>0 then spacing=math.sqrt(4*P*math.min(1,P*.1))end
  count=ring==0 and 1 or math.max(3,math.ceil(2*math.pi*ring/spacing))
  lists=nil
 end
 local function skipEmpty()
  -- move to the next arc position that has a level in this pass (next pass / next ring when the pass is done)
  while true do
   if not lists then prepareRing()end
   if pass>passes then
    if ring<outer then setRing(math.min(outer,ring+P*M.RING_STEP))else complete=true;return end
   elseif index>=count then index=0;pass=pass+1
   elseif #lists[index]<pass then index=index+1
   else return end
  end
 end
 local function nextCut()
  if complete then return nil,true end
  skipEmpty();if complete then return nil,true end
  local a=2*math.pi*index/count;local x,y=ring*math.cos(a),ring*math.sin(a)
  local list=lists[index];local target=D*profile(ring,R)
  local floor=math.min(list[pass],target)
  local p=move(move(move(c,U,x),V,y),N,-floor)
  -- job 1780: the floor plane follows the cone (rises outward with the crater slope) instead of a flat step; the centre cut's floor
  --  is lifted a little (BOTTOM_ROUND) so the tilted first ring meets it without a pit edge
  local n=N
  if M.TILT and ring>0 and slope>0 then
   local ca,sa=math.cos(a),math.sin(a)
   n=unit(vector(N.X-slope*(U.X*ca+V.X*sa),N.Y-slope*(U.Y*ca+V.Y*sa),N.Z-slope*(U.Z*ca+V.Z*sa)))
  elseif M.TILT and ring==0 and floor>=D-1e-9 then
   p=move(p,N,math.min(floor,P*slope*M.BOTTOM_ROUND))
  end
  local bandDone=pass==passes and index==lastIndex[pass]
  local out={position=p,normal=n,radius=P,layer=pass,totalLayers=passes,depth=floor,radial=ring,outer=R,bandDone=bandDone,tilted=n~=N}
  index=index+1;skipEmpty()
  return out,complete
 end
 local levels=levelsFor(0,0)
 return nextCut,{radius=R,depth=D,levels=levels,maxRadius=P,slope=slope,layerStep=step}
end
-- Claude 2026-11-20 job 1810 CRATER_COLUMN (user 20.11 'bana verdigin koni asiri iyidi' + 'en genis olan kisimlarindan yukariya cizdigim
--  gibi dumduz bi 150 metre daha ilerlesin', sketch = vertical lines up from the rim): above the impact plane the crater goes on as a
--  vertical cylinder with the RIM radius R, COLUMN_RATIO x R high (200 m crater -> 150 m; a smaller charge = a smaller crater = a
--  proportionally lower column). Below the plane the 1780 cone is unchanged. Only ground that is really there is cut (lift(r, R, angle) =
--  terrain height from the ground probes, cm above the plane): flat ground gets no column cut at all.
--  * bulk: full native spheres (RemoveSphere, world space, radius = the cone's cut radius P, so the cost per cut and the tick budget are the
--    same as the cone's) on a body-centred lattice (cell BULK_STEP x P, layers half a cell apart, every other layer shifted half a cell
--    in x and y; covering radius 0.56 x BULK_STEP x P < P) plus one ring of spheres on the bulk edge, sphere centres at most R - P from
--    the axis and at least P above the plane, so no bulk cut reaches outside the cylinder or below the plane; a lattice point is cut only
--    when the probed ground (+ COLUMN_MARGIN x P, the probes are ~100 m apart at the rim) reaches into its sphere and is higher than the
--    part the cone takes (CONE_LIFT x P);
--  * wall: TrimSphere half-balls centred ON the cylinder (radius R) with a horizontal normal pointing at the axis: each removes only the
--    inner half, so the wall face is a flat vertical plane locally (polygon with WALL_ARC x P sides, <0.3 m off the circle); rows from
--    P above the plane (no cut below the rim), the first row denser (WALL_ARC0) so the wall foot is clean down to the rim;
--  Offline check (job 1810 sim, 1 m voxels): no ground left inside the cylinder, no cut outside R + 1.5 m or below the plane, wall face
--  within -0.5 / +1.5 m of R, the cone surface below the plane within 1 m of the 1780 cone; flat ground: the same 842 cuts as 1780.
--  * order: from the top layer down to the plane (no part of the hill is ever left hanging over an emptied space), inside out in a layer,
--    the wall cuts of that height last; the cone (M.new) follows and takes the ground from the plane up to opts.liftMaxCm.
--  Returns nextCut() -> cut,last (cut=nil,last=false = a layer without ground, nothing to do this call) and an info table.
M.COLUMN_RATIO=.75;M.BULK_STEP=1.7;M.BOUND_ARC=1.2;M.WALL_STEP=1.2;M.WALL_ARC=1.15;M.WALL_ARC0=.6;M.COLUMN_EPS=.1;M.COLUMN_MARGIN=.5;M.CONE_LIFT=.9
function M.column(world,center,normal,u,v,radius,height,lift)
 local c0=world:GlobalToLocalFloatBP(center);local c=vector(c0.X,c0.Y,c0.Z)
 local function delta(axis)local q=world:GlobalToLocalFloatBP(move(center,axis,100));return sub(q,c)end
 local du,dv,dn=delta(u),delta(v),delta(normal)
 local U,V=unit(du),unit(dv);local N=unit(cross(U,V));if dot(N,dn)<0 then N=move(vector(0,0,0),N,-1)end
 local R=radius*math.min(length(du),length(dv))/100
 assert(R>0,'Invalid circular crater size')
 local P=math.max(math.min(M.MIN_PATCH,R),math.min(M.PATCH_RADIUS,R*M.PATCH_FRACTION))
 local cmPerVoxel=radius/R;local voxelsPerCm=math.abs(dot(dn,N))/100
 local info={radius=R,maxRadius=P,cmPerVoxel=cmPerVoxel,coneLiftCm=M.CONE_LIFT*P*cmPerVoxel,bulk=0,wall=0,layers=0,checked=0}
 local H -- column top above the plane (voxels), read on the first call (after the ground probes)
 local s=M.BULK_STEP*P;local dz=s/2;local eps=M.COLUMN_EPS*P;local coneTop=M.CONE_LIFT*P
 local margin=M.COLUMN_MARGIN*P -- the probes are ~100 m apart at the rim: one more half cut above the highest probe around a point
 local Rb=math.max(0,R-P)
 local function ground(r,a)
  if type(lift)~='function'then return 0 end
  local ok,h=pcall(lift,r,R,a);if ok and type(h)=='number'and h==h then return math.min(H,h*voxelsPerCm)end;return 0
 end
 local function world3(x,y,z)
  -- local voxel point -> world (cm): the same frame the cone uses, through the plane centre
  local hx,hy,hz=x*cmPerVoxel,y*cmPerVoxel,z/voxelsPerCm
  return{X=center.X+u.X*hx+v.X*hy+normal.X*hz,Y=center.Y+u.Y*hx+v.Y*hy+normal.Y*hz,Z=center.Z+u.Z*hx+v.Z*hy+normal.Z*hz}
 end
 local k,list,idx,complete=nil,{},1,false
 local function build(layer)
  -- one bulk layer + the wall rows of its height band; only points with ground above the sphere's lower part
  local out={};local z=P+layer*dz;local odd=layer%2==1
  info.layers=info.layers+1
  -- body-centred lattice in the plane frame (odd layers shifted half a cell in both directions), centres inside R - P
  local half=odd and .5 or 0
  local m=math.ceil(Rb/s)+1
  local function add(x,y)
   local rho=math.sqrt(x*x+y*y);local a=math.atan(y,x)
   local g=ground(rho,a);info.checked=info.checked+1
   if g+margin>z-P+eps and g>coneTop then out[#out+1]={kind='sphere',rho=rho,a=a,z=z}end
  end
  for i=-m,m do for j=-m,m do local x,y=(i+half)*s,(j+half)*s
   if x*x+y*y<=Rb*Rb then add(x,y)end end end
  -- boundary ring on the bulk edge (R - P): closes the gap between the lattice and the wall half-balls
  if Rb>0 then local n=math.max(6,math.ceil(2*math.pi*Rb/(M.BOUND_ARC*P)))
   for j=0,n-1 do local a=2*math.pi*(j+half)/n;add(Rb*math.cos(a),Rb*math.sin(a))end end
  table.sort(out,function(p,q)if p.rho~=q.rho then return p.rho<q.rho end;return p.a<q.a end)
  -- wall rows whose height falls in this band (band = [z - dz/2, z + dz/2), the lowest band also takes everything below)
  local row=0
  while true do
   local wz=P+row*M.WALL_STEP*P
   if wz-P>=H then break end
   local lo,hi=z-dz/2,z+dz/2;if layer==0 then lo=-math.huge end
   if wz>=lo and wz<hi then
    local spacing=(row==0 and M.WALL_ARC0 or M.WALL_ARC)*P;local n=math.max(6,math.ceil(2*math.pi*R/spacing))
    for j=0,n-1 do local a=2*math.pi*j/n;local g=ground(math.max(0,R-P*.5),a);info.checked=info.checked+1
     if g+(row>0 and margin or 0)>wz-P+eps then out[#out+1]={kind='wall',rho=R,a=a,z=wz}end end
   end
   row=row+1
  end
  return out
 end
 local function nextCut()
  if complete then return nil,true end
  if not H then
   local h=type(height)=='function'and height()or height
   H=(type(h)=='number'and h==h and h>0)and h*voxelsPerCm or 0
   info.height=H*cmPerVoxel
   if H<=coneTop then complete=true;return nil,true end -- flat ground / low ground: the cone alone (no column cut, no extra cost)
   k=math.max(0,math.ceil(H/dz)-1) -- top layer: its spheres' lower half still reaches into the column (k x dz < H)
  end
  while idx>#list do
   if k<0 then complete=true;return nil,true end
   list=build(k);idx=1;k=k-1
   if #list==0 then if k<0 then complete=true;return nil,true end;return nil,false end
  end
  local p=list[idx];idx=idx+1
  local ca,sa=math.cos(p.a),math.sin(p.a)
  local x,y=p.rho*ca,p.rho*sa
  local cut
  if p.kind=='sphere'then
   info.bulk=info.bulk+1
   cut={kind='sphere',position=move(move(move(c,U,x),V,y),N,p.z),world=world3(x,y,p.z),radius=P,radiusCm=P*cmPerVoxel,radial=p.rho,height=p.z,outer=R,column=true}
  else
   info.wall=info.wall+1
   local n=unit(vector(-(U.X*ca+V.X*sa),-(U.Y*ca+V.Y*sa),-(U.Z*ca+V.Z*sa)))
   cut={kind='wall',position=move(move(move(c,U,x),V,y),N,p.z),normal=n,radius=P,radial=p.rho,height=p.z,outer=R,column=true}
  end
  local last=idx>#list and k<0
  if last then complete=true end
  return cut,last
 end
 return nextCut,info
end
return M
