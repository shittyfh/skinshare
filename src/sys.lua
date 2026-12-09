local ffi,bit=require"ffi",require"bit"
local S={}
ffi.cdef[[
int ReadFile(void*,void*,uint32_t,uint32_t*,void*); int WriteFile(void*,const void*,uint32_t,uint32_t*,void*); int GetFileSizeEx(void*,int64_t*); int SetFilePointerEx(void*,int64_t,int64_t*,uint32_t);
typedef struct{uint32_t cb;wchar_t*a;wchar_t*b;wchar_t*c;uint32_t x,y,xs,ys,xc,yc,fill,flags;uint16_t show,r2;void*r3;void*i;void*o;void*e;}SS_SI;
typedef struct{void*p;void*t;uint32_t pid,tid;}SS_PI;
typedef struct{uint32_t size,usage,pid;uintptr_t heap;uint32_t module,threads,parent;long pri;uint32_t flags;wchar_t exe[260];}SS_PE;
int MultiByteToWideChar(uint32_t,uint32_t,const char*,int,wchar_t*,int);
int WideCharToMultiByte(uint32_t,uint32_t,const wchar_t*,int,char*,int,const char*,int*);
int CreateDirectoryW(const wchar_t*,void*); int DeleteFileW(const wchar_t*); int RemoveDirectoryW(const wchar_t*);
int MoveFileExW(const wchar_t*,const wchar_t*,uint32_t); int CreateHardLinkW(const wchar_t*,const wchar_t*,void*); int CopyFileW(const wchar_t*,const wchar_t*,int);
uint32_t GetFileAttributesW(const wchar_t*);
int CreateProcessW(const wchar_t*,wchar_t*,void*,void*,int,uint32_t,void*,const wchar_t*,SS_SI*,SS_PI*);
uint32_t WaitForSingleObject(void*,uint32_t); int GetExitCodeProcess(void*,uint32_t*); int CloseHandle(void*);
int TerminateProcess(void*,uint32_t); void* CreateToolhelp32Snapshot(uint32_t,uint32_t); int Process32FirstW(void*,SS_PE*); int Process32NextW(void*,SS_PE*);
void* OpenProcess(uint32_t,int,uint32_t); int QueryFullProcessImageNameW(void*,uint32_t,wchar_t*,uint32_t*);
void* CreateFileW(const wchar_t*,uint32_t,uint32_t,void*,uint32_t,uint32_t,void*); int DeviceIoControl(void*,uint32_t,void*,uint32_t,void*,uint32_t,uint32_t*,void*);
int32_t RegGetValueW(intptr_t,const wchar_t*,const wchar_t*,uint32_t,uint32_t*,void*,uint32_t*);
]]
local K=ffi.load"kernel32"
local function w(s) local n=K.MultiByteToWideChar(65001,0,s,-1,nil,0) local b=ffi.new("wchar_t[?]",n) K.MultiByteToWideChar(65001,0,s,-1,b,n) return b end
local function n(b) local l=K.WideCharToMultiByte(65001,0,b,-1,nil,0,nil,nil) local c=ffi.new("char[?]",l) K.WideCharToMultiByte(65001,0,b,-1,c,l,nil,nil) return ffi.string(c) end
S.wide,S.narrow=w,n
local function p(s) return w((s:gsub("/","\\"))) end
local BAD=ffi.cast("void*",-1)
function S.open(path,mode)
  local wr=mode=="wb" local f=K.CreateFileW(p(path),wr and 0x40000000 or 0x80000000,7,nil,wr and 2 or 3,0x80,nil) if f==BAD then return nil end
  local h,n,q={},ffi.new"uint32_t[1]",ffi.new"int64_t[1]"
  function h:size() return K.GetFileSizeEx(f,q)~=0 and tonumber(q[0]) or 0 end
  function h:seek(o) K.SetFilePointerEx(f,o,nil,0) end
  function h:read(off,len) len=math.min(len,h:size()-(off or 0)) if len<=0 then return "" end if off then h:seek(off) end local b,got=ffi.new("uint8_t[?]",len),0 while got<len and K.ReadFile(f,b+got,len-got,n,nil)~=0 and n[0]>0 do got=got+n[0] end return ffi.string(b,got) end
  function h:write(s) local c,at=ffi.cast("const uint8_t*",s),0 while at<#s do if K.WriteFile(f,c+at,math.min(#s-at,2^26),n,nil)==0 or n[0]==0 then return false end at=at+n[0] end return true end
  function h:close() if f then K.CloseHandle(f) f=nil end end
  return h
end
function S.read(path) local f=S.open(path,"rb") if not f then return nil end local d=f:read(0,f:size()) f:close() return d end
function S.write(path,d) local f=S.open(path,"wb") if not f then return false end local ok=f:write(d) f:close() return ok end
function S.exists(path) return K.GetFileAttributesW(p(path))~=0xFFFFFFFF end
function S.mkdirs(path)
  if S.exists(path) then return end
  local up=path:match("^(.+)/[^/]+$") if up and not up:match("^%a:$") then S.mkdirs(up) end
  K.CreateDirectoryW(p(path),nil)
end
function S.rm(path) return K.DeleteFileW(p(path))~=0 end
function S.rmdir(path) return K.RemoveDirectoryW(p(path))~=0 end
function S.move(a,b) return K.MoveFileExW(p(a),p(b),9)~=0 end
function S.link(a,b) return K.CreateHardLinkW(p(b),p(a),nil)~=0 or K.CopyFileW(p(a),p(b),1)~=0 end
function S.run(args,wait,watch)
  local t={} for i,a in ipairs(args) do assert(not a:find('"'),"bad argument") t[i]='"'..a..(a:sub(-1)=="\\" and "\\" or "")..'"' end
  local si,pi=ffi.new"SS_SI",ffi.new"SS_PI" si.cb=ffi.sizeof(si)
  if K.CreateProcessW(nil,w(table.concat(t," ")),nil,nil,0,0x08000000,nil,nil,si,pi)==0 then return nil end
  local code=ffi.new("uint32_t[1]")
  if wait then while K.WaitForSingleObject(pi.p,watch and 400 or 0xFFFFFFFF)~=0 do if watch and not watch() then K.TerminateProcess(pi.p,99) end end K.GetExitCodeProcess(pi.p,code) end
  K.CloseHandle(pi.p) K.CloseHandle(pi.t)
  return tonumber(code[0])
end
function S.running()
  local s=K.CreateToolhelp32Snapshot(2,0) local e=ffi.new"SS_PE" e.size=ffi.sizeof(e) local hit=false
  if K.Process32FirstW(s,e)~=0 then repeat local x=n(e.exe):lower() if x=="deadlock.exe" or x=="project8.exe" then hit=tonumber(e.pid) end until hit or K.Process32NextW(s,e)==0 end
  K.CloseHandle(s) return hit
end
-- folder of a running Deadlock, for installs Steam's files don't mention
function S.where()
  local id=S.running() if not id then return end local h=K.OpenProcess(0x1000,0,id) if h==nil then return end local b,l=ffi.new"wchar_t[1024]",ffi.new("uint32_t[1]",1024)
  local ok=K.QueryFullProcessImageNameW(h,0,b,l)~=0 K.CloseHandle(h) local g=ok and n(b):gsub("\\","/"):match"^(.+)/game/bin/" if g and S.exists(g.."/game/citadel/gameinfo.gi") then return g end
end
function S.isLink(path) local a=K.GetFileAttributesW(p(path)) return a~=0xFFFFFFFF and bit.band(a,0x400)~=0 end
function S.junction(at,to)
  if K.CreateDirectoryW(p(at),nil)==0 then return false end
  local h=K.CreateFileW(p(at),0x40000000,7,nil,3,0x02200000,nil) local done=false
  if h~=ffi.cast("void*",-1) then local d=w("\\??\\"..to:gsub("/","\\")) local len=ffi.sizeof(d)-2 local b=ffi.new("uint8_t[?]",len+24) local q=ffi.cast("uint16_t*",b) ffi.cast("uint32_t*",b)[0]=0xA0000003 q[2]=len+12 q[5]=len q[6]=len+2 ffi.copy(b+16,d,len)
    done=K.DeviceIoControl(h,0x900A4,b,len+20,nil,0,ffi.new"uint32_t[1]",nil)~=0 K.CloseHandle(h) end
  if not done then S.rmdir(at) end return done
end
function S.steam()
  local ok,A=pcall(ffi.load,"advapi32") if not ok then return end
  local b,l=ffi.new"wchar_t[600]",ffi.new("uint32_t[1]",1200)
  if A.RegGetValueW(ffi.cast("intptr_t",-2147483647),w"Software\\Valve\\Steam",w"SteamPath",2,nil,b,l)==0 then return (n(b):gsub("\\","/")) end
end
ffi.cdef[[void* FindWindowExW(void*,void*,const wchar_t*,const wchar_t*); uint32_t GetWindowThreadProcessId(void*,uint32_t*); int IsWindowVisible(void*); int PostMessageW(void*,uint32_t,uintptr_t,intptr_t);]]
-- ask Deadlock to close, end it if it won't, then wait for Steam to notice
function S.stop()
  local id=S.running() if not id then return true end local u,o,h=ffi.load"user32",ffi.new"uint32_t[1]",nil
  for _=1,5000 do h=u.FindWindowExW(nil,h,nil,nil) if h==nil then break end u.GetWindowThreadProcessId(h,o) if o[0]==id and u.IsWindowVisible(h)~=0 then u.PostMessageW(h,0x10,0,0) end end
  for i=1,40 do if not S.running() then break end if i==20 then local x=K.OpenProcess(1,0,id) if x~=nil then K.TerminateProcess(x,0) K.CloseHandle(x) end end host.sleep(.5) end
  if S.running() then return false end
  local A,v,l=ffi.load"advapi32",ffi.new"uint32_t[1]",ffi.new"uint32_t[1]" for _=1,40 do l[0]=4 if A.RegGetValueW(ffi.cast("intptr_t",-2147483647),w"Software\\Valve\\Steam\\Apps\\1422450",w"Running",16,nil,v,l)~=0 or v[0]==0 then break end host.sleep(.5) end
  host.sleep(2) return true
end
function S.find()
  local st=S.steam() if not st then return end
  local L={st} for x in (S.read(st.."/steamapps/libraryfolders.vdf") or ""):gmatch('"path"%s+"([^"]+)"') do L[#L+1]=x:gsub("\\\\","/") end
  for _,d in ipairs(L) do local g=d.."/steamapps/common/Deadlock" if S.exists(g.."/game/citadel/gameinfo.gi") then return g end end
end
local band,bor,bxor,rol,tobit=bit.band,bit.bor,bit.bxor,bit.rol,bit.tobit
local T,R,I=ffi.new"int32_t[64]",ffi.new"int32_t[64]",ffi.new"int32_t[64]"
for i=0,63 do
  T[i]=tobit(math.floor(math.abs(math.sin(i+1))*4294967296)) R[i]=({{7,12,17,22},{5,9,14,20},{4,11,16,23},{6,10,15,21}})[math.floor(i/16)+1][i%4+1]
  I[i]=i<16 and i or i<32 and (5*i+1)%16 or i<48 and (3*i+5)%16 or (7*i)%16
end
function S.md5()
  local h,buf,len=ffi.new("int32_t[4]",{0x67452301,tobit(0xefcdab89),tobit(0x98badcfe),0x10325476}),"",0
  local function blocks(s)
    local x=ffi.cast("const int32_t*",s)
    for o=0,#s/64-1 do
      local a,b,c,d=h[0],h[1],h[2],h[3] local q=x+o*16
      for i=0,63 do
        local f if i<16 then f=bxor(d,band(b,bxor(c,d))) elseif i<32 then f=bxor(c,band(d,bxor(b,c))) elseif i<48 then f=bxor(b,c,d) else f=bxor(c,bor(b,bit.bnot(d))) end
        f=tobit(tobit(f+a)+tobit(T[i]+q[I[i]])) a,d,c,b=d,c,b,tobit(b+rol(f,R[i]))
      end
      h[0]=tobit(h[0]+a) h[1]=tobit(h[1]+b) h[2]=tobit(h[2]+c) h[3]=tobit(h[3]+d)
    end
  end
  local m={}
  function m.add(s) len=len+#s s=buf..s local k=#s-#s%64 blocks(k==#s and s or s:sub(1,k)) buf=s:sub(k+1) end
  function m.done() local l=len local e=ffi.new("uint64_t[1]",l*8) m.add("\128"..("\0"):rep((55-l)%64)..ffi.string(e,8)) return ffi.string(h,16) end
  return m
end
return S
