-- Camera math uses real time. It never alters pawn speed or world time dilation.
local M={RANGE=10000}
local function clamp(x,a,b)return math.max(a,math.min(b,x))end
function M.copy(p)return {X=p.X,Y=p.Y,Z=p.Z}end
function M.new(p,r,fov,target)
 return {pos=M.copy(p),origin=M.copy(p),target=M.copy(target),pitch=tonumber(r.Pitch)or 0,yaw=tonumber(r.Yaw)or 0,roll=tonumber(r.Roll)or 0,
 fov=clamp(fov,15,200),speed=300,ev=0,orbit=false,grid=false,panel=true}
end
function M.aim(s)
 local x,y,z=s.target.X-s.pos.X,s.target.Y-s.pos.Y,s.target.Z-s.pos.Z
 s.yaw=math.deg(math.atan(y,x));s.pitch=math.deg(math.atan(z,math.sqrt(x*x+y*y)))
end
function M.step(s,i,dt)
 dt=clamp(dt,0,.05)
 local look=i.look and 1 or 0
 s.yaw=(s.yaw+(i.turn or 0)*65*dt+(i.mx or 0)*.32*look)%360
 s.pitch=clamp(s.pitch+(i.tilt or 0)*65*dt+(i.my or 0)*.32*look,-89,89)
 s.roll=clamp(s.roll+(i.roll or 0)*25*dt,-180,180)
 s.fov=clamp(s.fov+(i.zoom or 0)*25*dt,15,200)
 s.ev=clamp(s.ev+(i.exposure or 0)*.8*dt,-3,3)
 s.speed=clamp(s.speed*math.exp((i.speed or 0)*dt),20,2000)
 local p,y=math.rad(s.pitch),math.rad(s.yaw)
 local f={X=math.cos(p)*math.cos(y),Y=math.cos(p)*math.sin(y),Z=math.sin(p)}
 local right={X=-math.sin(y),Y=math.cos(y),Z=0}
 local x,z,u=i.forward or 0,i.right or 0,i.up or 0
 local n=math.max(1,math.sqrt(x*x+z*z+u*u));local speed=s.speed*dt*(i.fast and 3 or i.fine and .2 or 1)/n
 if s.orbit then
  local d=math.sqrt((s.pos.X-s.target.X)^2+(s.pos.Y-s.target.Y)^2+(s.pos.Z-s.target.Z)^2)
  d=clamp(d-x*speed,30,M.RANGE)
  s.yaw=(s.yaw+z*45*dt)%360;s.pitch=clamp(s.pitch+u*45*dt,-89,89)
  p,y=math.rad(s.pitch),math.rad(s.yaw)
  s.pos={X=s.target.X-d*math.cos(p)*math.cos(y),Y=s.target.Y-d*math.cos(p)*math.sin(y),Z=s.target.Z-d*math.sin(p)}
 else
  s.pos={X=s.pos.X+(f.X*x+right.X*z)*speed,Y=s.pos.Y+(f.Y*x+right.Y*z)*speed,Z=s.pos.Z+(f.Z*x+u)*speed}
 end
 local dx,dy,dz=s.pos.X-s.origin.X,s.pos.Y-s.origin.Y,s.pos.Z-s.origin.Z
 local d=math.sqrt(dx*dx+dy*dy+dz*dz)
 if d>M.RANGE then local t=M.RANGE/d;s.pos={X=s.origin.X+dx*t,Y=s.origin.Y+dy*t,Z=s.origin.Z+dz*t}end
 return s
end
return M
