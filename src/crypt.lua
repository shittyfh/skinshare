local ffi=require"ffi" local C={}
ffi.cdef[[
int32_t BCryptOpenAlgorithmProvider(void**,const wchar_t*,const wchar_t*,uint32_t); int32_t BCryptGenerateKeyPair(void*,void**,uint32_t,uint32_t); int32_t BCryptFinalizeKeyPair(void*,uint32_t);
int32_t BCryptExportKey(void*,void*,const wchar_t*,uint8_t*,uint32_t,uint32_t*,uint32_t); int32_t BCryptImportKeyPair(void*,void*,const wchar_t*,void**,const uint8_t*,uint32_t,uint32_t); int32_t BCryptDestroyKey(void*);
int32_t BCryptSignHash(void*,void*,const uint8_t*,uint32_t,uint8_t*,uint32_t,uint32_t*,uint32_t); int32_t BCryptVerifySignature(void*,void*,const uint8_t*,uint32_t,const uint8_t*,uint32_t,uint32_t);
int32_t BCryptGenRandom(void*,uint8_t*,uint32_t,uint32_t);
]]
local B=ffi.load"bcrypt" local w=require"sys".wide local alg
local function A() if not alg then local p=ffi.new"void*[1]" assert(B.BCryptOpenAlgorithmProvider(p,w"ECDSA_P256",nil,0)==0,"no ECDSA") alg=p[0] end return alg end
function C.random(n) local b=ffi.new("uint8_t[?]",n) assert(B.BCryptGenRandom(nil,b,n,2)==0) return ffi.string(b,n) end
function C.hex(s) return rt.hex(s) end function C.sha(s) return rt.hash("sha256",s) end
function C.new() local k,b,n=ffi.new"void*[1]",ffi.new"uint8_t[200]",ffi.new"uint32_t[1]" assert(B.BCryptGenerateKeyPair(A(),k,256,0)==0 and B.BCryptFinalizeKeyPair(k[0],0)==0) assert(B.BCryptExportKey(k[0],nil,w"ECCPRIVATEBLOB",b,200,n,0)==0) B.BCryptDestroyKey(k[0]) return C.hex(ffi.string(b,n[0])) end
function C.load(hex) if type(hex)~="string" or #hex~=208 or hex:find"%X" then return end local d=rt.unhex(hex) local k=ffi.new"void*[1]" if B.BCryptImportKeyPair(A(),nil,w"ECCPRIVATEBLOB",k,d,#d,0)~=0 then return end local p=d:sub(9,72) return {k=k[0],pub=p,id=C.id(p)} end
function C.id(pub) return C.hex(C.sha(pub)):sub(1,24) end
function C.sign(k,m) local s,n=ffi.new"uint8_t[64]",ffi.new"uint32_t[1]" assert(B.BCryptSignHash(k.k,nil,C.sha(m),32,s,64,n,0)==0) return ffi.string(s,64) end
function C.verify(pub,m,sig) if #pub~=64 or #sig~=64 then return false end local k=ffi.new"void*[1]" local b="ECS1\32\0\0\0"..pub if B.BCryptImportKeyPair(A(),nil,w"ECCPUBLICBLOB",k,b,#b,0)~=0 then return false end local r=B.BCryptVerifySignature(k[0],nil,C.sha(m),32,sig,64,0) B.BCryptDestroyKey(k[0]) return r==0 end
return C
