local ffi=require"ffi"
local S=require"sys"
local V={}
local function u32(s,i) local a,b,c,d=s:byte(i,i+3) return a+b*256+c*65536+d*16777216 end
local function u16(s,i) local a,b=s:byte(i,i+1) return a+b*256 end
local function p32(n) return string.char(n%256,math.floor(n/256)%256,math.floor(n/65536)%256,math.floor(n/16777216)%256) end
function V.tree(path)
  local f=S.open(path,"rb") if not f then return nil,"can't open vpk" end
  local h=f:read(0,28) if #h<12 or u32(h,1)~=0x55aa1234 then f:close() return nil,"not a vpk" end
  local ver,ts=u32(h,5),u32(h,9) local hd=ver==2 and 28 or 12
  if (ver~=1 and ver~=2) or ts>2^28 then f:close() return nil,"unknown vpk version" end
  local t=f:read(hd,ts) f:close() if #t~=ts then return nil,"vpk is cut short" end
  local i,out=1,{}
  local function z() local j=t:find("\0",i,true) or error"bad tree" local s=t:sub(i,j-1) i=j+1 return s end
  local ok,e=pcall(function()
    while true do local ext=z() if ext=="" then break end
      while true do local dir=z() if dir=="" then break end
        while true do local nm=z() if nm=="" then break end
          local pre=u16(t,i+4) out[#out+1]={p=((dir==" " and "" or dir.."/")..nm..(ext==" " and "" or "."..ext)):lower(),crc=u32(t,i),ar=u16(t,i+6),o=u32(t,i+8),n=u32(t,i+12),pre=t:sub(i+18,i+17+pre)}
          i=i+18+pre
        end end end end)
  if not ok then return nil,"vpk tree is damaged" end
  return out,hd+ts
end
function V.reader(path,base)
  local h={}
  return function(e)
    local a=e.ar h[a]=h[a] or S.open(a==0x7fff and path or (path:gsub("_dir%.vpk$",("_%03d.vpk"):format(a))),"rb")
    if not h[a] then return nil end
    local d=h[a]:read((a==0x7fff and base or 0)+e.o,e.n) if #d~=e.n then return nil end return e.pre..d
  end,function() for _,f in pairs(h) do f:close() end end
end
function V.build(out,files)
  local g,ex,off={},{},0
  for _,f in ipairs(files) do
    local d,n,x=f.p:match"^(.*)/([^/]+)%.([^/.]+)$" f.o=off off=off+f.n
    if not g[x] then g[x]={} ex[#ex+1]=x end g[x][d]=g[x][d] or {} table.insert(g[x][d],{n,f})
  end
  if off>=2^32 then return nil,"over 4 GB of skins" end
  local t={}
  for _,x in ipairs(ex) do t[#t+1]=x.."\0"
    for d,l in pairs(g[x]) do t[#t+1]=d.."\0" for _,e in ipairs(l) do t[#t+1]=e[1].."\0"..p32(e[2].crc).."\0\0\255\127"..p32(e[2].o)..p32(e[2].n).."\255\255" end t[#t+1]="\0" end
    t[#t+1]="\0" end
  t[#t+1]="\0" t=table.concat(t)
  local f=S.open(out..".tmp","wb") if not f then return nil,"can't write to the game folder" end
  local m,ok=S.md5(),true local function w(s,raw) ok=f:write(s) and ok if not raw then m.add(s) end end
  w(p32(0x55aa1234)..p32(2)..p32(#t)..p32(off)..p32(0)..p32(48)..p32(0)) w(t)
  for _,e in ipairs(files) do local s=S.read(e.src) if not s or #s~=e.n then f:close() S.rm(out..".tmp") return nil,"a stored file is missing" end w(s) end
  local a,b=S.md5(),S.md5() a.add(t) w(a.done()..b.done()) w(m.done(),true) f:close()
  if not ok then return nil,"disk is full" end
  return S.move(out..".tmp",out) or nil,"can't replace the old pak"
end
return V
