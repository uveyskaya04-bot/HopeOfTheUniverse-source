-- Claude 2026-11-19 job 1652 POWER_FMT (user: '192 yazmak yerine hem sayi hem harflerle belirtilsin'): one formatter for form power
--  multipliers, shared by GokuMod (T wheel hover panel, mastery toasts) and GokuKameMenu (AYARLAR mastery / non-canon lists); the same file
--  is in both Scripts folders. Short scale, ASCII. TR: '.' thousands / ',' decimals, EN: ',' / '.'.
--  M.full(n)  -> '1.920.000.000.000.000.000 (1,92 kentilyon)'   digits + words; digits only while they stay readable (< 1e19), above
--               that words only ('300 undesilyon'); below 1000 the plain number ('50', '2,5').
--  M.words(n) -> '1,92 kentilyon' (lists where space is tight); past the largest name: '3.0e42'.
--  Words use up to 3 significant digits, trailing zeros trimmed. Digits: exact below 2^53 ('%.0f'), else the 3-digit mantissa + zeros
--  (never more digits than the double really holds). Language: goku_lang (GokuLang.enabled) or Mods/GokuMod/language.txt.
local M={DIGITS_BELOW=1e19}
M.TR={'bin','milyon','milyar','trilyon','katrilyon','kentilyon','seksilyon','septilyon','oktilyon','nonilyon','desilyon','undesilyon','dodesilyon'}
M.EN={'thousand','million','billion','trillion','quadrillion','quintillion','sextillion','septillion','octillion','nonillion','decillion','undecillion','duodecillion'}
function M.en()
 local G=rawget(_G,'GokuLang');if type(G)=='table'and type(G.enabled)=='function'then local ok,v=pcall(G.enabled);if ok then return v==true end end
 local f=io.open('Mods/GokuMod/language.txt','r');if not f then return false end;local v=(f:read('*l')or''):lower();f:close();return v:match('^%s*en')~=nil
end
local function seps(en)if en then return',','.'end;return'.',','end
-- up to 3 significant digits, trailing zeros trimmed, decimal separator of the language
local function sig3(x,en)local s=string.format('%.3g',x);if s:find('e',1,true)then s=string.format('%.0f',x)end
 if s:find('%.')then s=s:gsub('0+$',''):gsub('%.$','')end;local _,dec=seps(en);return(s:gsub('%.',dec))end
local function group(int,en)local th=seps(en);local out=int:reverse():gsub('(%d%d%d)','%1'..th):reverse();if out:sub(1,#th)==th then out=out:sub(#th+1)end;return out end
function M.wordsOf(n,en)
 if en==nil then en=M.en()end
 n=tonumber(n)or 0;local a=math.abs(n);local neg=n<0 and'-'or''
 if a<1000 then return neg..sig3(a,en)end
 local k=math.floor(math.log(a,10)/3+1e-9);local m=a/10^(3*k)
 if m<1 then k=k-1;m=m*1000 elseif m>=1000 then k=k+1;m=m/1000 end
 if tonumber(string.format('%.3g',m))>=1000 then k=k+1;m=m/1000 end -- 999.999 -> 1 milyon
 local names=en and M.EN or M.TR
 if k>#names then return neg..(string.format('%.1e',a):gsub('e%+0*','e'):gsub('e%-0*','e-'))end
 return neg..sig3(m,en)..' '..names[k]
end
function M.digitsOf(n,en)
 if en==nil then en=M.en()end
 local a=math.abs(tonumber(n)or 0);local int
 if a<2^53 then int=string.format('%.0f',a)
 else local d1,d2,ex=string.format('%.2e',a):match('^(%d)%.(%d+)e%+?(%d+)$');local d=(d1 or'1')..((d2 or''):gsub('0+$',''));ex=tonumber(ex)or 0
  int=d..string.rep('0',math.max(0,ex+1-#d))end -- past 2^53: the 3-digit mantissa + zeros
 return((tonumber(n)or 0)<0 and'-'or'')..group(int,en)
end
function M.words(n,en)return M.wordsOf(n,en)end
function M.full(n,en)
 if en==nil then en=M.en()end
 local a=math.abs(tonumber(n)or 0)
 if a<1000 then return M.wordsOf(n,en)end
 local w=M.wordsOf(n,en)
 if a<M.DIGITS_BELOW then return M.digitsOf(n,en)..' ('..w..')'end
 return w
end
return M
