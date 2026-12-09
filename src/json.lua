local J={}
local esc={['"']='\\"',['\\']='\\\\',['\n']='\\n',['\r']='\\r',['\t']='\\t'}
local function enc(v,o)
  local t=type(v)
  if t=="table" then
    if #v>0 or (next(v)==nil and getmetatable(v)==J.arr) then
      o[#o+1]="[" for i=1,#v do if i>1 then o[#o+1]="," end enc(v[i],o) end o[#o+1]="]"
    else
      o[#o+1]="{" local f=true
      for k,x in pairs(v) do if not f then o[#o+1]="," end f=false enc(tostring(k),o) o[#o+1]=":" enc(x,o) end
      o[#o+1]="}"
    end
  elseif t=="string" then o[#o+1]='"'..v:gsub('[%c"\\]',function(c) return esc[c] or string.format("\\u%04x",c:byte()) end)..'"'
  elseif t=="number" then o[#o+1]=(v%1==0 and math.abs(v)<1e15) and string.format("%.0f",v) or tostring(v)
  elseif t=="boolean" then o[#o+1]=tostring(v) else o[#o+1]="null" end
end
J.arr={}
function J.encode(v) local o={} enc(v,o) return table.concat(o) end
local function u8(c)
  if c<0x80 then return string.char(c) elseif c<0x800 then return string.char(0xC0+math.floor(c/64),0x80+c%64)
  elseif c<0x10000 then return string.char(0xE0+math.floor(c/4096),0x80+math.floor(c/64)%64,0x80+c%64) end
  return string.char(0xF0+math.floor(c/262144),0x80+math.floor(c/4096)%64,0x80+math.floor(c/64)%64,0x80+c%64)
end
local un={b="\b",f="\f",n="\n",r="\r",t="\t"}
local function str(s,i)
  local o,a={},i
  while true do
    local j=s:find('["\\]',a) or error("json string")
    o[#o+1]=s:sub(a,j-1)
    if s:byte(j)==34 then return table.concat(o),j+1 end
    local c=s:sub(j+1,j+1)
    if c=="u" then
      local n=tonumber(s:sub(j+2,j+5),16) or error("json escape") a=j+6
      if n>=0xD800 and n<0xDC00 and s:sub(a,a+1)=="\\u" then
        local m=tonumber(s:sub(a+2,a+5),16) or 0xDC00 n=0x10000+(n-0xD800)*1024+(m-0xDC00) a=a+6
      end
      o[#o+1]=u8(n)
    else o[#o+1]=un[c] or c a=j+2 end
  end
end
local function val(s,i,d)
  if d>60 then error("json depth") end
  i=s:find("%S",i) or error("json end")
  local c=s:sub(i,i)
  if c=="{" then
    local t={} i=s:find("%S",i+1)
    if s:sub(i,i)=="}" then return t,i+1 end
    while true do
      i=s:find("%S",i) if s:sub(i,i)~='"' then error("json key") end
      local k k,i=str(s,i+1) i=s:find("%S",i)
      if s:sub(i,i)~=":" then error("json colon") end
      t[k],i=val(s,i+1,d+1) i=s:find("%S",i)
      local e=s:sub(i,i) i=i+1
      if e=="}" then return t,i elseif e~="," then error("json object") end
    end
  elseif c=="[" then
    local t,n={},0 i=s:find("%S",i+1)
    if s:sub(i,i)=="]" then return t,i+1 end
    while true do
      n=n+1 t[n],i=val(s,i,d+1) i=s:find("%S",i)
      local e=s:sub(i,i) i=i+1
      if e=="]" then return t,i elseif e~="," then error("json array") end
    end
  elseif c=='"' then return str(s,i+1)
  elseif s:sub(i,i+3)=="true" then return true,i+4
  elseif s:sub(i,i+4)=="false" then return false,i+5
  elseif s:sub(i,i+3)=="null" then return nil,i+4 end
  local n=s:match("^-?%d+%.?%d*[eE]?[+-]?%d*",i) or error("json value")
  return tonumber(n),i+#n
end
function J.decode(s) local ok,v=pcall(val,s,1,0) if ok then return v end return nil,v end
return J
