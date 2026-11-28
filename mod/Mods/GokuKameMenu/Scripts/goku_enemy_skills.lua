-- Claude 2026-10-22 (user 17:28): enemy skills removed (23 skills, Mouse 4 cast, numpad direct casts, Mouse 5 / Page Up wheel).
-- The full module is in backups/before-claude-remove-enemy-skills-*/GokuKameMenu-goku_enemy_skills.lua.
-- This stub only keeps the two features that were started from it: fast flight (goku_warp) and the Colossal Blast growth.
local M={}
function M.start(h,log)
 log=log or function(s)print('[GokuKameMenu] '..s..'\n')end
 do local ok,m=pcall(require,'goku_warp');if ok then local s2,why=pcall(m.start,h,log);if not s2 then log('warp: '..tostring(why))end else log('warp module: '..tostring(m))end end
 do local ok,m=pcall(require,'goku_colossal');if ok then local s2,why=pcall(m.start,h,log);if not s2 then log('colossal: '..tostring(why))end else log('colossal module: '..tostring(m))end end
 log('ENEMY_SKILLS removed (fast flight + Colossal growth kept)')
end
return M
