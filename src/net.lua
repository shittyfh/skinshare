
local socket,W=require"socket",require"wire"
local inn,out=rt.channel"net",rt.channel"ev"
local hosts=... local L={} local rooms,me={},nil
local function len(n) local o="" repeat local b=n%128 n=math.floor(n/128) o=o..string.char(n>0 and b+128 or b) until n==0 return o end
local function s(x) return string.char(math.floor(#x/256),#x%256)..x end
local function pk(h,b) return string.char(h)..len(#b)..b end
for h in hosts:gmatch"%S+" do local a,p=h:match"^([^:]+):?(%d*)$" L[#L+1]={host=a,port=tonumber(p) or 1883,at=0,wait=2,buf="",q=""} end
local function down(c) if c.s then c.s:close() end c.s=nil c.up=false c.buf,c.q="","" c.at=rt.time()+c.wait c.wait=math.min(60,c.wait*2) end
local function send(c,d) if c.s then c.q=c.q..d if #c.q>262144 then down(c) end end end
local function sub(c,r) send(c,pk(0x82,"\0\1"..s(r.topic).."\0")) end
local C=require"crypt" local own local tick=0
local function stamp() tick=math.max(tick+1,os.time()*1000) return tick end
local function hello(r,bye) if not me then return end r.last=rt.time() local t={} for k,v in pairs(me) do t[k]=v end t.bye=bye or nil if not own then return end
  t.v=2 t.ts=stamp()
  local b=pk(0x30,s(r.topic)..W.pack(r,own,t)) for _,c in ipairs(L) do if c.up then send(c,b) end end end
local function got(c,h,b)
  local k=math.floor(h/16)
  if k==2 then if b:byte(2)==0 then c.up=true c.wait=2 for _,r in pairs(rooms) do sub(c,r) hello(r) end else down(c) end
  elseif k==3 then local n=b:byte(1)*256+b:byte(2) local t=b:sub(3,2+n)
    for name,r in pairs(rooms) do if r.topic==t then local now=rt.time() if not r.sec or now-r.sec>1 then r.sec=now r.n=0 end r.n=r.n+1 if r.n>60 then return end local m=W.unpack(r,b:sub(3+n)) if m then if (r.ts[m.id] or 0)>=m.ts or math.abs(m.ts/1000-os.time())>86400 then m=nil else if not r.ts[m.id] then r.ids=(r.ids or 0)+1 if r.ids>400 then return end end r.ts[m.id]=m.ts end end
      if m and me and m.id~=(own and own.id) then if m.bye and r.seen[m.id] then r.seen[m.id]=nil r.count=r.count-1 end if not r.seen[m.id] and not m.bye then if r.count<(name=="match" and 11 or 30) then r.count=r.count+1 r.seen[m.id]=true r.reply=r.reply or rt.time()+math.random()*.5 else m=nil end end if m then out:push{k="peer",room=name,m=m} end end end end
  end
end
local function pump(c)
  local t=rt.time()
  if not c.s then if t<c.at or not next(rooms) then return end
    local x=socket.tcp() x:settimeout(4) if not x:connect(c.host,c.port) then x:close() down(c) return end
    x:settimeout(0) c.s=x c.seen=t c.ping=t send(c,pk(0x10,s"MQTT".."\4\2\0\60"..s("ss"..W.id():sub(1,18)))) end
  if c.q~="" then local n,e,p=c.s:send(c.q) n=n or p or 0 c.q=c.q:sub(n+1) if e and e~="timeout" then return down(c) end end
  local d,e,p=c.s:receive(65536) d=d or p if d and #d>0 then c.buf=c.buf..d c.seen=t end if e=="closed" then return down(c) end
  while #c.buf>=2 do local n,m,i=0,1,2 local b repeat b=c.buf:byte(i) if not b then return end n=n+b%128*m m=m*128 i=i+1 until b<128 or i>5
    if n>65536 then return down(c) end if #c.buf<i-1+n then break end local h,x=c.buf:byte(1),c.buf:sub(i,i-1+n) c.buf=c.buf:sub(i+n) pcall(got,c,h,x) if not c.s then return end end
  if t-c.ping>25 then c.ping=t send(c,"\192\0") end if t-c.seen>70 then down(c) end
end
math.randomseed(rt.time()*1e4%1e9)
local was,stop
while true do
  local q=inn:demand(.05)
  while q do
    if q=="quit" then for _,r in pairs(rooms) do hello(r,true) end stop=true break
    elseif q.k=="me" then me=q.me own=own or C.load(q.key) for _,r in pairs(rooms) do hello(r) end
    elseif q.k=="join" then local r=W.room(q.secret) r.seen,r.count,r.last,r.ts={},0,0,{} rooms[q.room]=r for _,c in ipairs(L) do if c.up then sub(c,r) end end hello(r)
    elseif q.k=="leave" and rooms[q.room] then local r=rooms[q.room] hello(r,true) for _,c in ipairs(L) do if c.up then send(c,pk(0xA2,"\0\2"..s(r.topic))) end end rooms[q.room]=nil end
    q=inn:pop()
  end
  local n=0 for _,c in ipairs(L) do pump(c) if c.up then n=n+1 end end
  if stop then break end
  local t=rt.time() for _,r in pairs(rooms) do if (r.reply and t>r.reply) or t-r.last>20 then r.reply=nil hello(r) end end
  if n~=was then was=n out:push{k="net",n=n} end
end
for _,c in ipairs(L) do if c.s then c.s:close() end end
