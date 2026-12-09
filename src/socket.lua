local ffi=require"ffi" local S={}
ffi.cdef[[
typedef struct SS_AI{int flags,family,type,proto;size_t len;char*name;void*addr;struct SS_AI*next;}SS_AI; typedef struct{uint32_t n;uintptr_t s[64];}SS_FS; typedef struct{long s,u;}SS_TV;
int WSAStartup(uint16_t,void*); int getaddrinfo(const char*,const char*,const SS_AI*,SS_AI**); void freeaddrinfo(SS_AI*); uintptr_t socket(int,int,int); int ioctlsocket(uintptr_t,long,unsigned long*); int connect(uintptr_t,const void*,int);
int select(int,SS_FS*,SS_FS*,SS_FS*,const SS_TV*); int send(uintptr_t,const char*,int,int); int recv(uintptr_t,char*,int,int); int closesocket(uintptr_t); int WSAGetLastError(void);
]]
local W=ffi.load"ws2_32" W.WSAStartup(0x202,ffi.new"char[1024]")
local T={} T.__index=T
function S.tcp() return setmetatable({t=4},T) end
function T:settimeout(t) self.t=t end
function T:connect(host,port)
  local h,r=ffi.new("SS_AI",{0,0,1,6}),ffi.new"SS_AI*[1]" if W.getaddrinfo(host,tostring(port),h,r)~=0 then return nil,"host not found" end
  local a,ok=r[0],false while a~=nil and not ok do local s=W.socket(a.family,1,6) if s~=ffi.cast("uintptr_t",-1) then
      W.ioctlsocket(s,-2147195266,ffi.new("unsigned long[1]",1)) W.connect(s,a.addr,tonumber(a.len))
      local w,e=ffi.new"SS_FS",ffi.new"SS_FS" w.n=1 w.s[0]=s e.n=1 e.s[0]=s if W.select(0,nil,w,e,ffi.new("SS_TV",{self.t,0}))>0 and w.n>0 then self.s=s ok=true else W.closesocket(s) end end a=a.next end
  W.freeaddrinfo(r[0]) return ok or nil
end
function T:send(d) local n=W.send(self.s,d,#d,0) if n<0 then return nil,W.WSAGetLastError()==10035 and "timeout" or "closed",0 end if n<#d then return nil,"timeout",n end return n end
local b=ffi.new"char[65536]"
function T:receive() local n=W.recv(self.s,b,65536,0) if n==0 then return nil,"closed" elseif n<0 then return nil,W.WSAGetLastError()==10035 and "timeout" or "closed","" end return ffi.string(b,n) end
function T:close() if self.s then W.closesocket(self.s) self.s=nil end end
return S
