-- GetAsset can flush engine loading and re-enter game-thread Lua callbacks.
-- Both voice VMs share this retained UObject gate; never nest native loads.
local M={}
local gate,registry
local localBusy=false
local gateRetryAt=0
local holderClass
local failures=0
local function valid(o)return o and o:IsValid()end
local function sharedGate()
    if valid(gate) then return gate end
    if os.clock()<gateRetryAt then return nil end
    gateRetryAt=os.clock()+2
    gate=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuVoiceLoadGuard')
    if not valid(gate) then
        local root=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuAssetLibrary')
        local class=valid(root) and root:GetClass() or nil
        if not valid(root) or not valid(class) then return nil end
        gate=StaticConstructObject(class,root:GetOuter(),FName('GokuVoiceLoadGuard'),0x80,0,false,false,nil)
        if not valid(gate) then return nil end
        gate:SetPropertyValue('bIsFullyLoaded',false)
    end
    return gate
end
function M.busy()
    if localBusy then return true end
    local g=sharedGate()
    return valid(g) and g:GetPropertyValue('bIsFullyLoaded')==true or false
end
-- A rooted, unregistered AudioComponent holds a hard Sound reference. It is
-- never attached, registered, activated, or played; no TArray mutation is needed.
local retained={}
local function retain(g,object)
    local key=object:GetFullName()
    if valid(retained[key]) then return end
    local name='GokuVoiceKeep_'..key:gsub('[^%w_]','_')
    holderClass=valid(holderClass) and holderClass or StaticFindObject('/Script/Engine.AudioComponent')
    local cls=holderClass
    assert(valid(cls),'Audio holder class unavailable')
    local holder=StaticConstructObject(cls,g:GetOuter(),FName(name),0x80,0,false,false,nil)
    assert(valid(holder),'Audio holder unavailable')
    holder:SetPropertyValue('Sound',object)
    retained[key]=holder
end
function M.load(path,kind)
    if M.busy() then return nil,'busy' end
    local g=sharedGate()
    if not valid(g) then return nil,'not-ready' end
    localBusy=true;g:SetPropertyValue('bIsFullyLoaded',true)
    local ok,object=pcall(function()
        local name=path:match('([^/]+)$')
        local asset=StaticFindObject(path..'.'..name)
        if not valid(asset) then
            registry=valid(registry) and registry or StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
            assert(valid(registry),'Audio registry unavailable')
            asset=registry:GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName(path:match('^(.*)/')),AssetName=FName(name),AssetClass=FName(kind)})
        end
        if valid(asset) then retain(g,asset);return asset end
    end)
    -- Release after every Lua failure too, so one missing clip cannot mute all voices.
    local released,why=pcall(function()g:SetPropertyValue('bIsFullyLoaded',false)end)
    localBusy=false
    if not released then return nil,tostring(why) end
    if not ok then
        failures=failures+1
        if failures<=3 then print('[GokuAudioLoader] '..path..': '..tostring(object)..'\n') end
        return nil,tostring(object)
    end
    if object then return object end
    return nil,'missing'
end
return M
