table.insert(package.loaders,2,function(n) local d=host.res(n..".lua") if d then return assert(loadstring(d,"="..n)) end end)
package.path,package.cpath="",""
local ffi,buf=require"ffi",require"string.buffer" local S=require"sys"
rt={time=host.time,sleep=host.sleep,url=host.url,copy=host.copy,paste=host.paste,exe=host.exe}
-- channels carry plain values between threads
local C={} C.__index=C
function C:push(v) host.push(self.n,buf.encode(v)) end
function C:pop() local d=host.pop(self.n) if d then return buf.decode(d) end end
function C:demand(t) local d=host.pop(self.n,t or -1) if d then return buf.decode(d) end end
function C:clear() while host.pop(self.n) do end end
function rt.channel(n) return setmetatable({n=n},C) end
local T={} T.__index=T function T:start(a) self.id=host.start(self.f,a) end function T:getError() return self.id and host.err(self.id) end function T:wait() if self.id then host.join(self.id) end end
function rt.thread(f) return setmetatable({f=f},T) end
-- hashes and hex
ffi.cdef[[int32_t BCryptOpenAlgorithmProvider(void**,const wchar_t*,const wchar_t*,uint32_t); int32_t BCryptHash(void*,uint8_t*,uint32_t,const uint8_t*,uint32_t,uint8_t*,uint32_t);]]
local B,alg=ffi.load"bcrypt",{} local out=ffi.new"uint8_t[32]"
function rt.hash(kind,s) local a=alg[kind] if not a then local p=ffi.new"void*[1]" assert(B.BCryptOpenAlgorithmProvider(p,S.wide(kind:upper()),nil,0)==0) a=p[0] alg[kind]=a end local n=kind=="md5" and 16 or 32 assert(B.BCryptHash(a,nil,0,s,#s,out,n)==0) return ffi.string(out,n) end
ffi.cdef[[int32_t BCryptDeriveKeyPBKDF2(void*,const uint8_t*,uint32_t,const uint8_t*,uint32_t,uint64_t,uint8_t*,uint32_t,uint32_t);]]
local prf function rt.slow(s) if not prf then local p=ffi.new"void*[1]" local f=ffi.cast("int32_t(*)(void**,const wchar_t*,const wchar_t*,uint32_t)",B.BCryptOpenAlgorithmProvider) assert(f(p,S.wide"SHA256",nil,8)==0) prf=p[0] end assert(B.BCryptDeriveKeyPBKDF2(prf,s,#s,"skinshare2",10,200000,out,32,0)==0) return ffi.string(out,32) end
function rt.hex(s) return (s:gsub(".",function(c) return ("%02x"):format(c:byte()) end)) end
function rt.unhex(s) return (s:gsub("%x%x",function(c) return string.char(tonumber(c,16)) end)) end
-- the app's own folder
ffi.cdef[[typedef struct{uint32_t attr;uint32_t t[6];uint32_t hi,lo,r0,r1;wchar_t name[260];wchar_t alt[14];}SS_FD; void* FindFirstFileW(const wchar_t*,SS_FD*); int FindNextFileW(void*,SS_FD*); int FindClose(void*);]]
local K=ffi.load"kernel32" local D=(os.getenv"APPDATA" or "."):gsub("\\","/").."/".."skinshare" S.mkdirs(D) rt.dir=D
function rt.read(p) return S.read(D.."/"..p) end
function rt.write(p,d) return S.write(D.."/"..p,d) end
function rt.mkdir(p) S.mkdirs(D.."/"..p) end
function rt.remove(p) p=D.."/"..p return S.rm(p) or S.rmdir(p) end
local function find(p,each) local f=ffi.new"SS_FD" local h=K.FindFirstFileW(S.wide(((D.."/"..p):gsub("/","\\"))),f) if h==ffi.cast("void*",-1) then return end repeat each(f) until K.FindNextFileW(h,f)==0 K.FindClose(h) end
function rt.info(p) local r find(p,function(f) r=r or {type=bit.band(f.attr,0x400)~=0 and "symlink" or bit.band(f.attr,16)~=0 and "directory" or "file",size=tonumber(f.hi)*2^32+tonumber(f.lo)} end) return r end
function rt.list(p) local o={} find(p.."/*",function(f) local n=S.narrow(f.name) if n~="." and n~=".." then o[#o+1]=n end end) return o end
