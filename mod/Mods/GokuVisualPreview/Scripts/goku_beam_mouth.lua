-- Claude 2026-11-24 job 2701 KAME_MOUTH (user 24.11 11:33 'Karakterler Kamehameha vs. diyince agizlari animasyona girsin, konusma bitince
--  sarj alma esnasinda dislerini siksin'). UE4SS.log 24.11 11:29-11:31: 9 Kamehameha charges (KAME_VOICE GV_US_41_0621 / GV_US_21_0621) and
--  not one 'FACE_BEAM start': the 1732 montage check never saw the beam clip on the face component, and the ki-charge flag (PowerUp?, also
--  true during a beam charge) put the face straight into charge-clench - the 'Kamehame...' line was spoken with clenched teeth, and when the
--  flag was off the face stayed idle (smiling) through the whole line.
-- Now GokuKameMenu tells the face directly: kamehameha_engine already writes Mods/GokuKameMenu/player_beam.txt '<phase> <os.clock> <mode>' on
--  every beam phase (charge / fire / none = end or cancel); job 2701 appends the shout it just started: ' voice=<clip> dur=<USoundBase Duration>'.
--  This module (pure, no engine calls) reads that line at most every READ s (one small file read, cached in between) and answers per frame:
--   talk   - the shout clip is playing (charge line 'Kamehame...', 'Final...', 'Galick...', Gohan / Trunks / fusion lines ...): mouth opening 0..1
--            from a syllable rhythm over the clip length (the clip's loudness envelope is not readable from Lua; the rhythm is seeded by the clip
--            name, so the same line always moves the same way, and it closes at the clip end);
--   clench - the line is over and the beam still charges: teeth clenched until fire (max CHARGE_MAX s);
--   fire   - the fire shout ('HAAAA!') plays: mouth wide open (at least FIRE_MIN s);
--   hold   - fire shout over, beam still streaming: strained clench until the beam ends (max FIRE_MAX s);
--   nil    - no beam / beam ended / cancelled ('none') / stale line: the normal face logic.
local M={FILE='Mods/GokuKameMenu/player_beam.txt',READ=.1,FRESH=2,SKEW=5,CHARGE_MAX=30,FIRE_MAX=12,FIRE_MIN=.8,
 DUR_MIN=.3,DUR_MAX=6,DUR_DEF={charge=1.6,fire=1.4},RATE=5.2,ATTACK=.06,RELEASE=.12,FLOOR=.06}
M.read_file=function(p)local ok,f=pcall(io.open,p,'r');if not ok or not f then return nil end;local s=f:read('*l');f:close();return s end
function M.parse(line)
 if type(line)~='string'then return nil end
 local ph,t,mode=line:match('^%s*(%a+)%s+([%d%.%-eE]+)%s*(%S*)');t=tonumber(t)
 if not ph or not t then return nil end
 local v=line:match('%svoice=(%S+)');local d=tonumber(line:match('%sdur=([%d%.%-eE]+)'))
 return{phase=ph,t=t,mode=(mode~=''and mode~='-'and not mode:find('=',1,true))and mode or nil,voice=v,dur=d}
end
local function clampDur(s)
 local d=s.dur;if type(d)~='number'or d~=d or d<=0 or d>100 then d=M.DUR_DEF[s.phase]or 1.5 end
 return math.max(M.DUR_MIN,math.min(M.DUR_MAX,d))
end
local cache={at=-1e9,line=nil,sig=nil,first=true}
M.cache=cache
-- the current beam signal (rate-limited file read). base = the phase start on THIS state's os.clock: the writer's own stamp when the two
--  clocks agree (same process: they do), else the moment we first saw the line. A line already in the file when we start counts only if fresh.
function M.read(now)
 if now>=cache.at and now-cache.at<M.READ then return cache.sig end;cache.at=now
 local line=M.read_file(M.FILE)
 if line==cache.line then return cache.sig end
 cache.line=line;local s=M.parse(line);local first=cache.first;cache.first=false
 if not s or(s.phase~='charge'and s.phase~='fire')then cache.sig=nil;return nil end
 local age=now-s.t
 if first and not(age>=-.5 and age<=M.FRESH)then cache.sig=nil;return nil end -- left over from an earlier beam / session
 s.base=(age>=-.5 and age<=M.SKEW)and s.t or now;s.len=clampDur(s);s.seen=now;s.n=(cache.n or 0)+1;cache.n=s.n
 cache.sig=s;return s
end
local function seedOf(name)local h=7;for i=1,#(name or'')do h=(h*31+name:byte(i))%1000003 end;return h end
-- mouth opening 0..1 at u s into a clip of len s: syllables at ~RATE Hz (+-15 % per clip), each a soft open-close arc with its own
--  strength (0.55..1), a short attack at the start, closing over the last RELEASE s; never fully shut mid-line (FLOOR).
function M.flap(name,u,len)
 if u<0 or u>=len then return 0 end
 local h=seedOf(name);local rate=M.RATE*(.85+(h%31)/100)
 local x=u*rate;local k=math.floor(x);local f=x-k
 local amp=.55+((h+k*977)%46)/100
 local o=math.sin(math.pi*f);o=o>0 and o^.7 or 0
 o=M.FLOOR+(1-M.FLOOR)*o*amp
 if u<M.ATTACK then o=o*(u/M.ATTACK)end
 local left=len-u;if left<M.RELEASE then o=o*(left/M.RELEASE)end
 return math.max(0,math.min(1,o))
end
-- what the face should do now; nil = normal face logic
function M.state(s,now)
 if not s then return nil end
 local u=now-s.base
 if s.phase=='charge'then
  if s.voice and u<s.len then return{mode='talk',o=M.flap(s.voice,u,s.len),u=u,len=s.len,voice=s.voice}end
  if u<M.CHARGE_MAX then return{mode='clench',u=u}end
  return nil
 end
 if s.phase=='fire'then
  local open=s.voice and math.max(M.FIRE_MIN,s.len)or M.FIRE_MIN
  if u<open then return{mode='fire',u=u,o=1}end
  if u<M.FIRE_MAX then return{mode='hold',u=u}end
 end
 return nil
end
function M.reset()cache.at=-1e9;cache.line=nil;cache.sig=nil;cache.first=true end
return M
