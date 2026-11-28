-- Native menu evidence: KiType owns slot 1/2/3 and save indices 1/4/7.
-- No guessed index and no write until the actual attack adapter is ready.
-- Custom identifier is transient; the runtime keeps native save buffers intact.
local M={ID='goku_kamehameha'}
function M.new(adapter,options)
    local skillID=options and options.id or M.ID
    for _,name in ipairs({'ready','slot','current','select','read'}) do
        assert(type(adapter[name])=='function',name)
    end
    local busy=false
    return {choose=function(_,menu)
        if busy then return false,'busy' end
        if not adapter.current(menu) then return false,'inactive-menu' end
        if not adapter.ready() then return false,'attack-not-ready' end
        local slot=adapter.slot(menu)
        if slot~=1 and slot~=2 and slot~=3 then return false,'invalid-slot' end
        local before=adapter.read(menu,slot)
        busy=true
        local ok,why=pcall(adapter.select,menu,skillID)
        busy=false
        if not ok then return false,'selection-failed: '..tostring(why) end
        if not adapter.current(menu) then return false,'menu-changed' end
        if adapter.read(menu,slot)~=skillID then return false,'selection-not-applied' end
        return true,{slot=slot,previous=before,id=skillID}
    end}
end
return M
