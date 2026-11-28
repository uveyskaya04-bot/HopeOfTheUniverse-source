-- Native garment copies; models retain the original skeleton, morphs and material order.
local data=require('goku_clothing_map')
local M={}
function M.new(asset,valid,log)
    local failed={}
    local positions={}
    local original={}
    local function load(path)
        if not path or failed[path] then return nil end
        local ok,value=pcall(asset,path)
        if ok and valid(value) then return value end
        failed[path]=true
        log('CLOTHING skipped: '..tostring(path)..' / '..tostring(value))
    end
    local function objectPath(mesh)
        if not valid(mesh) then return nil end
        return mesh:GetFullName():match('^%S+%s+(.+)$')
    end
    local api={}
    function api.material(path)
        return load((data.materials or {})[path])
    end
    function api.mesh(mesh)
        local path=objectPath(mesh)
        local copy=load((data.meshes or {})[path])
        if not valid(copy) then return mesh end
        local ok,same=pcall(function()
            return copy:GetSkeleton():GetFullName()==mesh:GetSkeleton():GetFullName()
                and copy:GetPropertyValue('Materials'):GetArrayNum()==mesh:GetPropertyValue('Materials'):GetArrayNum()
        end)
        if ok and same then return copy end
        log('CLOTHING rejected skeleton/material mismatch: '..tostring(path))
        return mesh
    end
    function api.costume(path)
        local mapped=(data.meshes or {})[path]
        if not mapped then return path,nil end
        -- The default mesh exists before component registration, so native cloth
        -- contexts initialize in their normal order rather than on an empty actor.
        local class=load((data.actors or {})[path])
        local mesh=class and load(mapped)
        if valid(class) and valid(mesh) then return mapped,class end
        return path,nil
    end
    function api.followClock(actor,owner)
        if not valid(actor) or not valid(owner) then return end
        pcall(function()
            local value=owner:GetPropertyValue('CustomTimeDilation')
            if type(value)=='number' and value>0 and value==value and value<math.huge
                and actor:GetPropertyValue('CustomTimeDilation')~=value then
                actor:SetPropertyValue('CustomTimeDilation',value)
            end
        end)
    end
    local function ownsCloth(mesh)
        return valid(mesh) and (mesh:GetFullName():find('/Game/GokuCloth/Meshes/',1,true) or mesh:GetFullName():find('/Game/GokuSuperman/Costume_',1,true))
    end
    function api.prepare(component,mesh)
        if not valid(component) or not ownsCloth(mesh) then return end
        pcall(function()
            local name=component:GetFullName()
            if not original[name] then
                original[name]={lod=component:GetForcedLOD(),allow=component:GetAllowClothActors(),
                    scale=component:GetClothMaxDistanceScale(),suspended=component:IsClothingSimulationSuspended()}
            end
            component:SetAllowClothActors(true)
            component:SetForcedLOD(1)
        end)
    end
    function api.restore(component)
        if not valid(component) then return end
        local name=component:GetFullName()
        local saved=original[name];original[name]=nil;positions[name]=nil
        if not saved then return end
        pcall(function()
            component:SetForcedLOD(saved.lod)
            component:SetClothMaxDistanceScale(saved.scale)
            component:SetAllowClothActors(saved.allow)
            if saved.suspended then component:SuspendClothingSimulation() else component:ResumeClothingSimulation() end
        end)
    end
    function api.reset(component)
        if not valid(component) then return end
        local ok,mesh=pcall(function()return component:GetPropertyValue('SkeletalMesh')end)
        if not ok or not ownsCloth(mesh) then api.restore(component);return end
        api.prepare(component,mesh)
        pcall(function()
            component:SetClothMaxDistanceScale(1.0)
            component:ResumeClothingSimulation()
            component:ForceClothNextUpdateTeleportAndReset()
        end)
        positions[component:GetFullName()]=nil
    end
    function api.update(component,owner)
        if not valid(component) then return end
        local name=component:GetFullName()
        local now=os.clock()
        local old=positions[name]
        if old and now-old.time<0.10 then return end
        local p=component:K2_GetComponentLocation()
        local speed=0
        pcall(function()
            local source=owner or component:GetOwner()
            if valid(source) then
                local v=source:GetVelocity()
                local value=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
                if value==value and value<math.huge then speed=value end
            end
        end)
        if old then
            local dx,dy,dz=p.X-old.x,p.Y-old.y,p.Z-old.z
            local limit=4000+3*math.max(speed,old.speed or 0)*math.max(0,now-old.time)
            if dx*dx+dy*dy+dz*dz>limit*limit then
                pcall(function()component:ForceClothNextUpdateTeleportAndReset()end)
            end
        end
        positions[name]={x=p.X,y=p.Y,z=p.Z,time=now,speed=speed}
    end
    function api.clear() positions={};original={} end
    return api
end
return M
