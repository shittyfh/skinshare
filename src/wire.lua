local J,bit=require"json",require"bit" 
local W={VER=3} local n=0
local function sha(s) return rt.hash("sha256",s) end
local function x(a,b) local o={} for i=1,#a do o[i]=string.char(bit.bxor(a:byte(i),b:byte(i))) end return table.concat(o) end
local function pad(k,c) return x(k..("\0"):rep(32),c:rep(64)) end
local function mac(k,m) return sha(pad(k,"\92")..sha(pad(k,"\54")..m)) end
local function stream(k,iv,l) local o={} for i=1,math.ceil(l/32) do o[i]=sha(k..iv..i) end return table.concat(o) end
function W.id() return rt.hex(require"crypt".random(12)) end
-- slow on purpose, so nobody can guess lobby ids or crew codes
function W.room(secret) local k=rt.slow(secret) return {topic="skinshare2/"..rt.hex(sha(k.."topic")):sub(1,40),e=sha(k.."enc"),m=sha(k.."mac")} end
function W.seal(r,t) local s,iv=J.encode(t),W.id():sub(1,16) s=x(s,stream(r.e,iv,#s)) return iv..mac(r.m,iv..s):sub(1,16)..s end
function W.open(r,d) if #d<33 or #d>32768 then return end local iv,g,s=d:sub(1,16),d:sub(17,32),d:sub(33) if mac(r.m,iv..s):sub(1,16)~=g then return end return J.decode(x(s,stream(r.e,iv,#s))) end
local function text(s,l) if type(s)~="string" then return "" end s=s:gsub("[%c\127]","") if not require"utf8".len(s) then s=s:gsub("[\128-\255]","?") end
  if require"utf8".len(s)>l then s=s:sub(1,require"utf8".offset(s,l+1)-1) end return s end
local function clean(s) s=s:gsub("\226\128[\139-\143\170-\174]",""):gsub("\226\129[\160-\175]",""):gsub("\239\187\191",""):gsub("\204[\128-\191]",""):gsub("\205[\128-\175]","") return s end
local text0=text text=function(s,l) return text0(type(s)=="string" and clean(s) or s,l) end W.text=text
local C=require"crypt"
function W.pack(r,key,t) local b=J.encode(t) return W.seal(r,{v=2,b=b,p=C.hex(key.pub),g=C.hex(C.sign(key,r.topic.."|"..b))}) end
function W.unpack(r,d) local e=W.open(r,d) if type(e)~="table" or e.v~=2 or type(e.b)~="string" or type(e.p)~="string" or type(e.g)~="string" or #e.p~=128 or #e.g~=128 or (e.p..e.g):find"%X" then return end
  local p=rt.unhex(e.p) if not C.verify(p,r.topic.."|"..e.b,rt.unhex(e.g)) then return end local m=W.clean(J.decode(e.b)) if m then m.id=C.id(p) end return m end
function W.clean(t)
  local H=require"heroes"
  if type(t)~="table" or t.v~=2 or type(t.ts)~="number" then return end
  local o={ts=t.ts,name=text(t.name,24),hero=H.name(t.hero),mods={},bye=t.bye==true,pv=t.pv==true} if not o.name:find"%S" then o.name="unnamed" end
  o.r=type(t.r)=="number" and t.r%1==0 and t.r>0 and t.r<1000 and t.r or 0 o.own={}
  if type(t.own)=="table" then for i=1,math.min(#t.own,12) do o.own[#o.own+1]=H.name(t.own[i]) end end
  if type(t.mods)=="table" then for i=1,math.min(#t.mods,60) do local m=t.mods[i]
    if type(m)=="table" and (m.t=="Mod" or m.t=="Sound") and type(m.m)=="number" and type(m.f)=="number" and m.m%1==0 and m.f%1==0 and m.m>0 and m.f>0 and m.m<1e9 and m.f<1e9 and H.name(m.h) then
      o.mods[#o.mods+1]={t=m.t,m=m.m,f=m.f,h=H.name(m.h),k=(type(m.k)=="number" and m.k%1==0 and m.k>0 and m.k<2^24) and m.k or 1} end end end
  return o
end
return W
