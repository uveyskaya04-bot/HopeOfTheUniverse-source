-- Per-slot costume persistence retired at the user's request.
-- Keep the existing callers compatible without hooks, disk I/O or costume writes.
local M={enabled=false}
function M.preload()return false end
function M.start()return false end
function M.tick()return false end
return M
