-- Human cancelled custom dual eye rays. Native Laser Beam is untouched.
local M={}
function M.allowed(form,costume)
 return type(form)=='string'and not form:find('^Black')and not form:find('^Broly')and not form:find('^Vegeta')and(costume=='SupermanBlue'or costume=='SupermanBlack'or costume=='SupermanBlueNoCape'or costume=='SupermanBlackNoCape')
end
function M.stop()end
function M.sync()end
function M.preload(logger)if logger then logger('SUPERMAN_EYES custom dual rays disabled by user')end end
return M
