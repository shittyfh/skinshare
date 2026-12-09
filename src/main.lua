local U,J,W,H,S,Y,K,F=require"ui",require"json",require"wire",require"heroes",require"sys",require"tray",require"crypt",require"safety"
local fresh for _,x in ipairs(arg or {}) do fresh=fresh or x=="--updated" end if fresh then Y.close() elseif Y.other() then os.exit(0) end
for _,d in ipairs{"tmp_get","tmp_pre","thumb"} do rt.mkdir(d) end
local ev,cget,cgame,cnet=rt.channel"ev",rt.channel"get",rt.channel"game",rt.channel"net"
local cfg={name="",code="",game="",mods={},allow={},hidep={},hidem={},block={},who="ask",level=2,max=300,keep=true,own=true,hot=false,wipe=true,reboot=false,sync=true,inst=false,over={},claim={},tray=true,boot=false,patch=true,anyway={},build="",test="",theme="midnight",scale=1,easy=false,setup=false,voice=true,fx=true,never={},crash={},pin="",salt="",panic=false,shuffle=false}
local man={dmm=false,grim=false,other=0,name="Mod Manager"} local hasMan=false
local store,info,thumb,state,applied,peers,log={},{},{},{},{},{match={},crew={}},{}
local tab,phase,lobby,hero,netn,running,msg,link,toast="Match","off",nil,nil,0,false,"","",0
local nolog=false local threads={} local dirty,planSig,baseSig,newest local baseKeys,loadedKeys,T={},{},nil
local function act(m) return m.on and m.h and m.f>0 and (not m.dmm or cfg.sync and (m.en or m.force) and (not m.need or m.sig==m.need)) end
local function key(m) return ("%s_%d_%d_%d_%s"):format(m.t:lower(),m.m,m.f,m.k,m.h:lower():gsub("[^%a]","")) end
local function ik(m) return m.t..m.m end
local function say(s) msg=s toast=rt.time() log[#log+1]=os.date"%H:%M:%S".."  "..s if #log>300 then table.remove(log,1) end end
local function save() rt.write("config.json.tmp",J.encode(cfg)) rt.write("config.json",rt.read"config.json.tmp") rt.write("store.json",J.encode(store)) end
local mode
local function sendMe()
  local l,n,i={},{},{} if cfg.shuffle then for _,m in ipairs(cfg.mods) do if act(m) and m.t=="Mod" then n[m.h]=(n[m.h] or 0)+1 end end end
  local seed=0 for d in (lobby or cfg.id):gmatch"%x" do seed=(seed*17+tonumber(d,16))%9973 end
  for _,m in ipairs(cfg.mods) do local ok=act(m) if ok and m.t=="Mod" and (n[m.h] or 0)>1 then i[m.h]=(i[m.h] or 0)+1 ok=i[m.h]==seed%n[m.h]+1 end if ok and #l<60 then l[#l+1]={t=m.t,m=m.m,f=m.f,k=m.k,h=m.h} end end
  cnet:push{k="me",key=cfg.key,me={name=cfg.name,hero=hero,mods=l,own=cfg.claim,r=W.VER,pv=mode=="own" and lobby~=nil or nil}}
end
local function change(me) dirty=true save() if me then sendMe() end end
local function allowed(p) return not cfg.block[p.id] and (cfg.who=="all" or peers.crew[p.id] or (cfg.who=="ask" and cfg.allow[p.id])) end
-- two people with the same name get their id shown, so nobody can copy a friend
local function nm(p) local n=F.name(p.name,cfg.level) and p.name or "Player" local l,two=n:lower(),n=="Player" or n:lower()==cfg.name:lower() for _,r in ipairs{"match","crew"} do for id,q in pairs(peers[r]) do two=two or id~=p.id and q.name:lower()==l end end return two and n.." "..p.id:sub(1,4) or n end
local function hid(m) local i=info[ik(m)] return i and (i.never or cfg.level>=2 and (i.mature or i.rated) or cfg.level>=3 and i.suggest) end
local function title(m) local i=info[ik(m)] if hid(m) then return "Hidden mod" end return m.n or i and i.name or (m.t=="Sound" and "Voice " or "Mod ")..m.m end
local function shown(p,m) return not cfg.never[ik(m)] and allowed(p) and not cfg.hidep[p.id] and not cfg.hidem[p.id..key(m)] end
-- other people can only make this PC download so much
local full,asked,BUD=nil,0,{at=0} local function room(who) local t=rt.time() if t-BUD.at>3600 or not BUD.n then BUD={at=t,n={crew=0,any=0}} end if not full then full=0 for _,s in pairs(store) do for _,f in ipairs(s.files) do full=full+(f.n or 0) end end end
  local w=who or "any" if full>8e9 or BUD.n[w]>=(who and 100 or 20) then return false end BUD.n[w]=BUD.n[w]+1 return true end
local function want(m,lane,who)
  local k=key(m) if store[k] then return store[k] end if who~="me" and not state[k] and cfg.game~="" and not room(who) then return end
  if not state[k] and cfg.game~="" then 
    state[k]={s="waiting"} rt.channel(lane or "get"):push{k="get",q={key=k,t=m.t,m=m.m,f=m.f,k=m.k,h=m.h,game=cfg.game,max=cfg.max*1048576,level=cfg.level,who=who,locked=cfg.pin~=""}} end
end
local function okey(p,h) return p.id..h:gsub("[^%a]","") end
-- what player p wears as hero h on this PC: my pick for them, or their own skins
local function wears(p,h) local o=cfg.over[okey(p,h)] if o then return o.none and {} or {o},true end local l={} for _,m in ipairs(p.mods) do if m.h==h then l[#l+1]=m end end return l end
local function heroesOf(p) local l,s={},{} for _,m in ipairs(p.mods) do if not s[m.h] then s[m.h]=true l[#l+1]=m.h end end for _,h in ipairs(H.list) do if cfg.over[okey(p,h)] and not s[h] then s[h]=true l[#l+1]=h end end return l end
local function seen(p,m,mine) if mine then return not cfg.block[p.id] and not cfg.hidep[p.id] end return shown(p,m) end
local function refuse(m,who) local s=store[key(m)] if cfg.never[ik(m)] then return "blocked by you" end if s and s.meta then return F.judge(s.meta,cfg.level,who,os.time(),cfg.pin~="") end end
local function broken(k) local s=store[k] return s and (s.bad and cfg.patch or cfg.crash[k]) and not cfg.anyway[k] end
-- crew hero claims: one owner per hero, lowest id wins a tie
local function claims() local c,id={},{} for _,h in ipairs(cfg.claim) do c[h]="me" id[h]=cfg.id end for _,p in ipairs(peers.list.crew) do for _,h in ipairs(p.own) do if not id[h] or p.id<id[h] then c[h]=p.id id[h]=p.id end end end return c end
local function private() if mode then return mode=="own" end for id,p in pairs(peers.match) do if p.pv and peers.crew[id] then return true end end return false end
-- strangers count in private matches only. in matchmaking nothing of theirs gets downloaded
local function near(p) return peers.crew[p.id] or private() end
local function plan(base)
  local out,owner={},{} local add
  local function wear(p,h) if not near(p) then return end local l,mine=wears(p,h) if mine then owner[h]=owner[h] or p.id end for _,m in ipairs(l) do if seen(p,m,mine) then add(p.id,m,mine) end end end
  function add(p,m,pick) if owner[m.h] and owner[m.h]~=p then return end local who=(p=="me" or pick) and "me" or peers.crew[p] and "crew" or nil local s=want(m,nil,who) if not s or refuse(m,who) or broken(key(m)) then return end
    local fl=s.files if p~="me" and not (cfg.voice and cfg.fx) then fl={} for _,f in ipairs(s.files) do if (cfg.voice or f.p:sub(1,7)~="sounds/") and (cfg.fx or f.p:sub(1,10)~="particles/") then fl[#fl+1]=f end end end
    owner[m.h]=p if #fl>0 then out[#out+1]={key=key(m),files=fl,who=p} end end
  if cfg.panic then return {} end
  local cl=base and claims() or {} if T and T.m then if not base and T.step==1 and store[key(T.m)] then return {{key=key(T.m),files=store[key(T.m)].files}} end if not base then return {} end end
  local function mine(h) if cfg.own then for _,m in ipairs(cfg.mods) do if (m.dmm and m.en or not m.dmm and m.me~=false and m.f>0 and (m.on or m.me)) and m.h and (h and m.h==h or not h and (not cl[m.h] or cl[m.h]=="me")) then if m.dmm and not (h and not base and claims()[h] and claims()[h]~="me") then owner[m.h]=owner[m.h] or "me" else add("me",m) end end end end end
  if base then if lobby then if hero then mine(hero) owner[hero]="me" end local two={} for _,p in ipairs(peers.list.match) do if p.hero then two[p.hero]=(two[p.hero] or 0)+1 if two[p.hero]>1 then owner[p.hero]="nobody" end end end for _,p in ipairs(peers.list.match) do if p.hero then wear(p,p.hero) end end end
    mine() if cfg.keep then for _,p in ipairs(peers.list.crew) do for _,h in ipairs(heroesOf(p)) do if not cl[h] or cl[h]==p.id then wear(p,h) end end end end
  elseif lobby and cfg.hot then if hero then mine(hero) owner[hero]="me" end
    local n,two={},{} for _,p in ipairs(peers.list.match) do if p.hero then two[p.hero]=(two[p.hero] or 0)+1 end end
    -- two players claiming one hero: someone is lying, so neither gets it
    for h,c in pairs(two) do if c>1 and not owner[h] then owner[h]="nobody" end end
    for _,p in ipairs(peers.list.match) do if p.hero then wear(p,p.hero) owner[p.hero]=owner[p.hero] or p.id else for _,h in ipairs(heroesOf(p)) do n[h]=(n[h] or 0)+1 end end end
    -- hero not known yet: get their skins in place early, unless two people could be that hero
    for _,p in ipairs(peers.list.match) do if not p.hero then for _,h in ipairs(heroesOf(p)) do if n[h]==1 and not owner[h] then wear(p,h) end end end end end
  return out
end
-- restart once, early in a private match, and only when somebody's skin isn't loaded yet
-- never in matchmaking: dropping while players connect can cancel the match for everyone
local RB={up=0,at=0,last=-1e9,n=0,ok=0}
local function reboot(t)
  if not cfg.reboot or not private() or cfg.hot or not running or not lobby or phase~="playing" or RB.done==lobby or t-RB.last<600 or RB.at-RB.up<20 or t-RB.at<10 or t-RB.at>60 then return end
  local p,n,wait=plan(true),0,false for _,e in ipairs(p) do if e.who~="me" and peers.match[e.who] and not loadedKeys[e.key] then n=n+1 end end
  for _,q in pairs(peers.match) do for _,m in ipairs(q.mods) do local s=m.h==q.hero and state[key(m)] if s and not s.err then wait=true end end end
  if n==0 or n~=RB.n or wait and t-RB.at<45 then RB.n=n RB.ok=t return end if t-RB.ok<4 then return end
  RB.done,RB.last=lobby,t baseKeys={} for _,e in ipairs(p) do baseKeys[e.key]=true end return p,n
end
local function sortPeers() peers.list={} for _,r in ipairs{"match","crew"} do local l={} for _,p in pairs(peers[r]) do l[#l+1]=p end table.sort(l,function(a,b) return (a.name..a.id)<(b.name..b.id) end) peers.list[r]=l end end
local function refresh()
  dirty=false sortPeers()
  if cfg.keep then for _,p in ipairs(peers.list.crew) do for _,h in ipairs(heroesOf(p)) do local l,mine=wears(p,h) for _,m in ipairs(l) do if seen(p,m,mine) then want(m,nil,mine and "me" or "crew") end end end end end
  for first=1,2 do for _,p in ipairs(peers.list.match) do if near(p) then for _,h in ipairs(heroesOf(p)) do if (first==1)==(p.hero==h) and (first==1 or not p.hero) then local l,mine=wears(p,h) for j,m in ipairs(l) do if j<=4 and seen(p,m,mine) then want(m,nil,mine and "me" or peers.crew[p.id] and "crew" or nil) end end end end end end end
  if cfg.own then for _,m in ipairs(cfg.mods) do if not m.dmm and m.h and m.f>0 and (m.on or m.me) then want(m,nil,"me") end end end
  local p=plan(false) local s=phase.."|" for _,e in ipairs(p) do s=s..e.key..#e.files.."|" end if s~=planSig then planSig=s cgame:push{k="apply",plan=p} end
  if cfg.inst and not running then local b=plan(true) s="b" for _,e in ipairs(b) do s=s..e.key..#e.files.."|" end if s~=baseSig then baseSig=s baseKeys={} for _,e in ipairs(b) do baseKeys[e.key]=true end cgame:push{k="prep",plan=b} end end
end
local function setGame(p) p=p:gsub("\\","/"):gsub("/+$",""):gsub("/game/?[^/]*$","") if S.exists(p.."/game/citadel/gameinfo.gi") then cfg.game=p baseSig=nil cgame:push{k="set",path=p,inst=cfg.inst} for k,v in pairs(state) do if v.err then state[k]=nil end end change() say"Deadlock found" return true end end
-- when you're done playing, other people's skins go. yours and your crew's stay so they load at launch
local function wipe() local keep={} for _,m in ipairs(cfg.mods) do if m.h and m.f>0 then keep[key(m)]=true end end for _,p in pairs(peers.crew) do for _,h in ipairs(heroesOf(p)) do for _,m in ipairs((wears(p,h))) do if m.h then keep[key(m)]=true end end end end
  local l={} for k,s in pairs(store) do if not keep[k] then l[#l+1]={key=k,files=s.files} store[k]=nil state[k]=nil end end if #l>0 then cgame:push{k="drop",list=l} full=nil save() say("Deleted "..#l..(#l==1 and " skin" or " skins").." from other people") end end
local function joinCrew() for k in pairs(peers.crew) do peers.crew[k]=nil end cnet:push{k="leave",room="crew"} if #cfg.code>=12 then cnet:push{k="join",room="crew",secret="crew|"..cfg.code} end dirty=true end
local function addMod(t,m,extra) for _,x in ipairs(cfg.mods) do if x.t==t and x.m==m then if extra and extra.h and not x.dmm then x.h=x.h or extra.h end return false end end local e={t=t,m=m,on=true,k=1,n="...",f=0} for k,v in pairs(extra or {}) do e[k]=v end table.insert(cfg.mods,1,e) cget:push{k="info",t=t,m=m,ask=true} return true end
local function addLink(s,forHero) local n=0 for kind,id in s:gmatch"gamebanana%.com/(%a+)/(%d+)" do local t=({mods="Mod",sounds="Sound"})[kind] if t and tonumber(id)<1e9 and (addMod(t,tonumber(id),forHero and {on=false,h=forHero}) or forHero) then n=n+1 end end if n==0 then say(s:find"gamebanana%.com/mods/%d" and "You already have that one" or s:find"gamebanana%.com/sounds/%d" and "You already have that one" or "Not a GameBanana mod link") end return n>0 end
local function pickFile(m,r,i) local f=r.files[i] if f then m.f=f.id m.fi=i m.fn=f.file end end
local function gotInfo(r) info[ik(r)]=r if r.thumb and thumb[ik(r)]==nil and not hid(r) then thumb[ik(r)]=false cget:push{k="thumb",key=ik(r),url=r.thumb} end
  for _,m in ipairs(cfg.mods) do if m.t==r.t and m.m==r.m then m.n=r.name m.h=m.h or m.hh or r.hero m.err=nil local i=1 for j,f in ipairs(r.files) do if f.id==(m.f~=0 and m.f or m.wantf) then i=j end end pickFile(m,r,i) if #r.files==0 then m.err="no files on GameBanana" end if m.dmm then m.hud=not m.h or nil end end end end
local size local function look() if not size then host.open(780,540) end local _,_,_,_,_,_,dpi,aw,ah=host.info() local s=math.min(cfg.scale*dpi/96,aw/780,ah/540) if size~=s then size=s host.open(math.floor(780*s),math.floor(540*s)) end U.load(cfg.theme,s,cfg.easy) end
function rt.load(a)
  for k,v in pairs(J.decode(rt.read"config.json" or "{}") or {}) do if type(v)==type(cfg[k]) or k=="key" then cfg[k]=v end end
  store=J.decode(rt.read"store.json" or "{}") or {}
  local me=K.load(cfg.key) if not me then cfg.key=K.new() me=K.load(cfg.key) end cfg.id=me.id look() Y.load() if not cfg.setup then tab="Welcome" end if cfg.name=="" then cfg.name=W.text(os.getenv"USERNAME" and "Player "..cfg.id:sub(1,4) or "Player",24) end
  sortPeers()
  for _,n in ipairs{"get","pre","game","net"} do threads[n]=rt.thread((n=="pre" and "get" or n)..".lua") threads[n]:start((n=="pre" or n=="get") and n or n=="net" and "broker.emqx.io broker.hivemq.com" or nil) end
  if cfg.game=="" or not setGame(cfg.game) then cfg.game="" cgame:push{k="find"} end
  sendMe() joinCrew() for _,m in ipairs(cfg.mods) do if not m.dmm then cget:push{k="info",t=m.t,m=m.m,ask=true} end end rt.channel"pre":push{k="ver"} say"Ready"
  local tray for _,x in ipairs(a or {}) do tray=tray or x=="--tray" end if not (tray and Y.hide()) then host.show(true) Y.front() end
end
local E={}
function E.info(e) if e.r then gotInfo(e.r) change(true) elseif e.err and e.ask then say("GameBanana: "..e.err) for _,m in ipairs(cfg.mods) do if m.n=="..." then m.err=e.err end end end end
local function safePic(f) local d=rt.read(f) or "" local w,h if d:sub(2,4)=="PNG" then local a,b,c,e=d:byte(17,20) local p,q,r,s=d:byte(21,24) if s then w,h=a*2^24+b*65536+c*256+e,p*2^24+q*65536+r*256+s end
  elseif d:byte(1)==255 and d:byte(2)==216 then local i=3 while i<#d-9 and d:byte(i)==255 do local m=d:byte(i+1) if m>=192 and m<=194 then h,w=d:byte(i+5)*256+d:byte(i+6),d:byte(i+7)*256+d:byte(i+8) break end i=i+2+d:byte(i+2)*256+d:byte(i+3) end end return w and w<=1200 and h<=1200 end
function E.crash(e) local n=0 for k in pairs(e.keys) do cfg.crash[k]=true cfg.anyway[k]=nil n=n+1 end if n>0 then say("Deadlock crashed. "..(n==1 and "1 skin" or n.." skins").." turned off") change() end end
function E.thumb(e) if not safePic(e.file) then return end local i,w,h=host.image(rt.read(e.file) or "") thumb[e.key]=i and {i,w,h} or nil end
function E.state(e) state[e.key]={s=e.s} end
function E.got(e) if e.r then store[e.key]=e.r full=nil state[e.key]=nil else state[e.key]={err=e.err} say((e.key:match"^%a+_%d+")..": "..tostring(e.err)) end change() end
function E.peer(e) local r=peers[e.room] if not r then return end local m=e.m if m.bye then r[m.id]=nil dirty=true return end local o=r[m.id] m.at=rt.time()
  if o and lobby and e.room=="match" and o.hero~=m.hero then m.sw=(o.sw or 0)+1 if m.sw>3 then m.hero=o.hero end elseif o then m.sw=o.sw end if not o then say(nm(m)..(e.room=="match" and " joined your match" or " is online")) end for _,x in ipairs(m.mods) do local i=ik(x) if info[i]==nil and (allowed(m) or e.room=="crew") and not cfg.block[m.id] then info[i]=false if not peers.crew[m.id] and asked<40 then asked=asked+1 rt.channel"pre":push{k="info",t=x.t,m=x.m} end end end
  if e.room=="crew" and m.r>W.VER and m.r>(newest or 0) then newest=m.r rt.channel"pre":push{k="ver"} end
  r[m.id]=m if not o or J.encode(o.own)~=J.encode(m.own) or J.encode(o.mods)~=J.encode(m.mods) or o.hero~=m.hero or o.name~=m.name or o.pv~=m.pv then dirty=true end end
function E.net(e) local was=netn netn=e.n if e.n==0 and was>0 then say"Connection lost. Retrying" end end
function E.game(e) if cfg.game=="" and (not e.path or not setGame(e.path)) then say"Deadlock not found. Open Deadlock once" end end
function E.phase(e)
  local was,wasRun,wasLobby=mode,running,lobby mode=e.mode
  running=e.p~="off" if e.lobby~=lobby then if lobby then cnet:push{k="leave",room="match"} end peers.match={} applied={} asked=0 if e.lobby then cnet:push{k="join",room="match",secret="match|"..e.lobby} say"Match found" end end if e.lobby then T=nil end if e.p~="off" and phase=="off" then loadedKeys=baseKeys RB.up=rt.time() end if e.lobby and e.lobby~=lobby then RB.at=rt.time() RB.n=0 end
  if e.hero~=hero and e.hero then say("Playing "..e.hero) end local new=lobby~=e.lobby phase,lobby=e.p,e.lobby if hero~=e.hero or new and cfg.shuffle or was~=mode then hero=e.hero sendMe() end dirty=true if cfg.wipe and e.p=="off" and not e.lobby and (wasRun or wasLobby) then wipe() end end
function E.log(e) nolog=not e.open if nolog then say"Close Deadlock, then press Play here" end end
function E.applied(e) applied=e.res end
function E.checked(e) if not e.r then return end local n=0 for _,x in ipairs(e.r) do local s=store[x.key] if s then for _,f in ipairs(s.files) do if not x.bad or f.s==nil then f.s=x.s[f.p] end end if x.bad and not s.bad then n=n+1 end s.bad=s.bad or x.bad or nil end end
  cfg.build=e.build if n>0 and cfg.patch then say((n==1 and "1 skin" or n.." skins").." turned off after a game update") end change() end
local function rk(x) return x.t..x.m.."_"..(x.sf or x.f).."_"..(x.hk or x.h or "") end
function E.dmm(e)
  man.dmm,man.grim,man.other=e.dmm,e.grim,e.other hasMan=e.dmm or e.grim man.name=e.dmm and e.grim and "mod managers" or e.grim and "Grimoire" or "Mod Manager" man.seen=true
  local by,off,n,ask={},{},0,rt.channel"pre" for _,x in ipairs(e.list) do by[rk(x)]=x end
  for i=#cfg.mods,1,-1 do local m=cfg.mods[i] if m.dmm then local x=m.sf and by[rk(m)] if x then m.en,m.src=x.en,x.src if x.h or not m.h then m.h=x.h or m.h end if not x.need then m.k,m.need=x.k,nil else m.need=table.concat(x.need,"|") m.needl=x.need end by[rk(m)]=nil else if m.on==false then off[ik(m)]=true end table.remove(cfg.mods,i) end end end
  local mine={} for _,m in ipairs(cfg.mods) do if not m.dmm then mine[ik(m)]=true end end
  for pass=1,2 do for _,x in ipairs(e.list) do if by[rk(x)] and x.en==(pass==1) then by[rk(x)]=nil n=n+1 cfg.mods[#cfg.mods+1]={t=x.t,m=x.m,f=x.f,sf=x.f,hk=x.h or "",k=x.k,h=x.h,n=W.text(x.n,48),en=x.en,src=x.src,on=not off[ik(x)] and not mine[ik(x)],dmm=true,need=x.need and table.concat(x.need,"|"),needl=x.need} end end end
  for _,m in ipairs(cfg.mods) do if m.dmm and not m.hud then if info[ik(m)]==nil then info[ik(m)]=false ask:push{k="info",t=m.t,m=m.m} elseif info[ik(m)] and m.f==0 then gotInfo(info[ik(m)]) end if m.need and m.sig~=m.need and m.f>0 and m.en and m.h then ask:push{k="which",id=rk(m),t=m.t,m=m.m,f=m.f,need=m.needl,max=cfg.max*1048576} end end end
  if n>0 then say("Added "..(n==1 and "1 mod" or n.." mods").." from "..man.name) end change(true) end
function E.which(e) for _,m in ipairs(cfg.mods) do if m.dmm and m.need and rk(m)==e.id then if e.r then m.k=e.r m.sig=m.need end end end change(true) end
function E.ver(e) if e.r and e.r>W.VER then newest=math.max(newest or 0,e.r) if not man.up then man.up=true say("New version ready. Press Update") end end end
-- swap the exe for the new one and start it. the old one gets deleted on the next start
function E.up(e) man.busy=false if e.err then say("Update failed: "..e.err) return end local x=rt.exe() local d=rt.read(e.file) rt.remove(e.file) if not d or rt.hex(rt.hash("sha256",d))~=e.sum then say"Update failed" return end S.rm(x..".old")
  if not d or not S.write(x..".new",d) or not S.move(x,x..".old") then S.rm(x..".new") say"Can't update in this folder. Move SkinShare somewhere else" return end
  if not S.move(x..".new",x) then S.move(x..".old",x) say"Update failed" return end man.start=x rt.over=true end
function E.launched(e) if not e.err then cfg.inst=true save() end say(e.err or (e.n>0 and "Launching with "..(e.n==1 and "1 skin file" or e.n.." skin files") or "Launching")) end
function E.msg(e) if e.s:find"^Removed" then cfg.inst=false baseSig=nil save() end say(e.s) end
local last,bt=0,0
local function leave() rt.over=true end
function rt.update(dt)
  U.t=U.t+dt local e=ev:pop() while e do local ok,x=pcall(E[e.k],e) if not ok then say("Error: "..tostring(x)) end e=ev:pop() end
  for n,t in pairs(threads) do local x=t:getError() if x then say(n.." stopped: "..x) threads[n]=nil end end
  local t=rt.time() if t>(RB.t or 0) then RB.t=t+1 local p,n=reboot(t) if p then man.go=t+75 cgame:push{k="reboot",plan=p} say("Restarting Deadlock for "..(n==1 and "1 skin" or n.." skins")..". Rejoin when it opens") end end if not man.swept and U.t>8 then man.swept=true S.rm(rt.exe()..".old") end if U.t>(man.look or 21600) then man.look=U.t+21600 rt.channel"pre":push{k="ver"} end if t-last>5 then last=t for _,r in ipairs{"match","crew"} do for id,p in pairs(peers[r]) do if t-p.at>65 then peers[r][id]=nil dirty=true end end end end
  if Y.open then Y.open=false Y.show() end if Y.menu then Y.menu=false local r=Y.popup() if r==1 then Y.show() elseif r==2 then leave() end end
  if not running and cfg.game~="" and t-bt>20 then bt=t local b=S.read(cfg.game.."/game/citadel/steam.inf") or "" b=b:match"ClientVersion=(%d+)" or "" if b~="" and b~=cfg.build then local l={} for k,s in pairs(store) do l[#l+1]={key=k,files=s.files} end cget:push{k="check",game=cfg.game,list=l,build=b} cfg.build=b end end
  if T and T.m and T.step==0 and T.m.f>0 and T.m.h then want(T.m,nil,"me") if store[key(T.m)] then if loadedKeys[key(T.m)] then T={err="That skin is already loaded. Use another one"} else T.step=1 end dirty=true elseif state[key(T.m)] and state[key(T.m)].err then T={err=state[key(T.m)].err} end elseif T and T.m and T.step==0 and T.m.err then T={err=T.m.err} end
  if Y.bye then leave() end if dirty then refresh() end
  if Y.hidden then rt.sleep(.1) end
  if not (select(4,host.info())) then rt.sleep(.08) end
end
local function stat(p,m)
  local k=key(m) local no=refuse(m,not p and "me" or peers.crew[p.id] and "crew" or nil) if no then return no,"dim" end if state[k] and state[k].err then return state[k].err,"red" end if state[k] then return state[k].s,"acc" end if broken(k) then return cfg.crash[k] and "crashed" or "outdated","red" end
  if applied[k]=="on" then return "on","acc" elseif applied[k]=="late" then return "late","dim" elseif applied[k]=="busy" then return "next match","dim" end
  return store[k] and "ready" or "","dim"
end
local function pic(m,x,y) local t=not hid(m) and thumb[ik(m)] U.img("inset",x,y,52,30) if t then local s=math.min(50/t[2],28/t[3]) local w,h=t[2]*s,t[3]*s U.pic(t,x+26-w/2,y+15-h/2,w,h) end end
local P={}
local function playerList(room,x,y,w,h,empty)
  local rows,tot={},0 for _,p in ipairs(peers.list[room]) do rows[#rows+1]={p} tot=tot+28 for _,h in ipairs(heroesOf(p)) do if room=="crew" or h==p.hero then local l,mine=wears(p,h) for _,m in ipairs(l) do rows[#rows+1]={p,m,mine} tot=tot+36 end if mine and #l==0 then rows[#rows+1]={p,{h=h},"none"} tot=tot+36 end end end end
  U.list(room,x,y,w,h,tot,function(x,y,w)
    if #rows==0 then U.text(empty,x+10,y+8,"dim") end
    for _,r in ipairs(rows) do local p,m=r[1],r[2]
      if not m then U.img("flat",x,y,w,26) local no=not allowed(p)
        if U.check(not no and not cfg.hidep[p.id],nil,x+8,y+5) then if no then cfg.allow[p.id]=true cfg.block[p.id]=nil if cfg.who=="crew" then say"Settings: crew only" end else cfg.hidep[p.id]=not cfg.hidep[p.id] or nil end change() end
        U.text(nm(p),x+28,y+5,nil,200,U.b) U.text(p.hero or (room=="match" and "..." or #p.own>0 and table.concat(p.own,", ") or "no heroes claimed"),x+240,y+5,"dim",w-400)
        if U.button("Change",x+w-148,y+2,70,cfg.block[p.id]) then P.who=p P.wh=room=="match" and p.hero or nil end
        if U.button(cfg.block[p.id] and "Unblock" or "Block",x+w-74,y+2,68) then cfg.block[p.id]=not cfg.block[p.id] and p.name or nil change() end y=y+28
      elseif r[3]=="none" then U.text("Default",x+112,y+2) U.text(m.h..", your pick",x+112,y+17,"dim") if U.button("Undo",x+w-74,y+6,68) then cfg.over[okey(p,m.h)]=nil change() end y=y+36
      else local k=p.id..key(m) if not r[3] and U.check(shown(p,m),nil,x+28,y+9) then cfg.hidem[k]=not cfg.hidem[k] or nil change() end
        pic(m,x+50,y+2) U.text(title(m),x+112,y+2,nil,w-330) U.text((m.t=="Sound" and "Voice, " or "")..m.h..(r[3] and ", your pick" or ""),x+112,y+17,"dim") local s,c=stat(p,m) U.text(s,x+w-212,y+9,c,74)
        if not r[3] and U.button("Never",x+w-134,y+6,56) then cfg.never[ik(m)]=title(m) say(title(m).." blocked from everyone") change() end
        if r[3] then if U.button("Undo",x+w-74,y+6,68) then cfg.over[okey(p,m.h)]=nil change() end elseif broken(key(m)) then if U.button("Use",x+w-74,y+6,68) then cfg.anyway[key(m)]=true change() end elseif hasMan and U.button("Get",x+w-74,y+6,68) then rt.url(((man.dmm and "dlmm" or "grimoire")..":https://gamebanana.com/dl/%d,%s,%d"):format(m.f,m.t,m.m)) say("Sent "..title(m).." to "..(man.dmm and "Mod Manager" or "Grimoire")) end
        if cfg.pin=="" and U.over(x+112,y,w-330,34) and U.click then rt.url(("https://gamebanana.com/%ss/%d"):format(m.t:lower(),m.m)) end y=y+36 end end end)
end
function P.Change(x,y,w,h)
  local p=P.who U.text(P.wh and (nm(p).." as "..P.wh) or (nm(p)..": choose hero"),x,y+3,nil,w-90,U.b) if U.button("Back",x+w-70,y,70) then P.who=nil P.lk="" return end
  if not P.wh then for i,n in ipairs(H.list) do local c,r=(i-1)%6,math.floor((i-1)/6) if U.button(n,x+c*125,y+30+r*26,121) then P.wh=n end end return end
  local v,c,en=U.field("over",P.lk or "",x,y+30,w-76,"GameBanana link") if c then P.lk=v:sub(1,2000) end if (U.button("Add",x+w-70,y+30,70) or en) and (P.lk or "")~="" then if addLink(P.lk,P.wh) then P.lk="" end end
  local ok=okey(p,P.wh) local o=cfg.over[ok] local L={{n="Their skin",d="",on=not o},{n="Default",d="",none=true,on=o and o.none}} for _,m in ipairs(cfg.mods) do if m.h==P.wh and m.f>0 then L[#L+1]={n=m.n,d=m.dmm and (m.src or "Mod Manager") or m.on and "Shared" or "Not shared",m=m,on=o and not o.none and key(o)==key(m)} end end
  U.list("over",x,y+60,w,h-82,#L*36,function(x,y,w) for _,e in ipairs(L) do local hit=U.check(e.on,nil,x+8,y+9) or (U.over(x+28,y,w-30,34) and U.click) if e.m then pic(e.m,x+30,y+2) end U.text(e.n,x+92,y+2,nil,w-100) U.text(e.d,x+92,y+17,"dim")
    if hit then local m=e.m cfg.over[ok]=e.none and {none=true} or m and {t=m.t,m=m.m,f=m.f,k=m.k,h=m.h,n=m.n} or nil change() end y=y+36 end end)
  U.text("Only visible to you.",x,y+h-17,"dim")
end
function P.Match(x,y,w,h)
  if P.who then return P.Change(x,y,w,h) end
  local s=({off=lobby and "Match in progress" or "Not running",idle="In menu",found="Match found",playing="In a match"})[phase] U.text(s,x,y+3,nil,nil,U.b)
  if U.check(cfg.panic,"All default",x+190,y+3,110) then cfg.panic=not cfg.panic change() end
  if lobby then U.text("You",x+w-222,y+3,"dim") if U.button(hero or "Choose hero",x+w-190,y,190) then local i=0 for j,n in ipairs(H.list) do if n==hero then i=j end end P.pick=not P.pick end end
  if P.pick and lobby then for i,n in ipairs(H.list) do local c,r=(i-1)%6,math.floor((i-1)/6) if U.button(n,x+c*125,y+30+r*26,121) then hero=n P.pick=false sendMe() dirty=true end end return end
  local late=false for _,v in pairs(applied) do if v~="on" then late=true end end late=late or (phase=="playing" or not cfg.hot) and #peers.list.match>0 if lobby and (late or phase=="off") then h=h-20 U.text(phase=="off" and "Press Play, then rejoin the match." or not private() and "Don't quit to load skins. Leaving a real match can get you a ban." or "Skins missing? Quit Deadlock, press Play here, rejoin.",x,y+h+4,"acc") end
  local hint=lobby and "Nobody else here has SkinShare." or phase=="off" and (rt.time()<(man.go or 0) and "Starting Deadlock." or "Press Play.") or nolog and "Close Deadlock, then press Play here." or "Find a match to see who has SkinShare."
  playerList("match",x,y+30,w,h-30,hint)
end
function P.Crew(x,y,w,h)
  if P.who then return P.Change(x,y,w,h) end
  U.text("Crew code",x,y+3) local v,c=U.field("code",cfg.code,x+72,y,230,"none") if c then cfg.code=(v:match"crew code: ([%w%-]+)" or v):gsub("[^%w%-]",""):sub(1,40) P.cd=U.t+1 end
  if P.cd and U.t>P.cd then P.cd=nil joinCrew() change() end
  if U.button("New",x+308,y,60) then cfg.code=W.id():sub(1,16) joinCrew() change() end if U.button("Invite",x+374,y,60,#cfg.code<12) then rt.copy("SkinShare crew code: "..cfg.code) say"Invite copied" end
  if (select(4,host.info())) and U.t-(P.ct or -9)>1 then P.ct=U.t P.inv=(rt.paste() or ""):sub(1,300):match"SkinShare crew code: ([%w%-]+)" if P.inv and (#P.inv<12 or #P.inv>40) then P.inv=nil end end
  if P.inv and P.inv~=cfg.code then if U.button("Join "..P.inv:sub(1,8).."...",x+446,y,150) then cfg.code=P.inv joinCrew() change() say"Joined crew" end elseif cfg.code~="" and #cfg.code<12 then U.text("12 characters minimum",x+446,y+3,"dim") end
  if U.button(P.cl and "Done" or "My heroes",x+w-100,y,100) then P.cl=not P.cl end
  if P.cl then local has={} for i,n in ipairs(cfg.claim) do has[n]=i end U.text("Your skins load for the heroes you claim. "..#cfg.claim.."/12",x,y+33,"dim") local c=claims()
    for i,n in ipairs(H.list) do local a,r=(i-1)%5,math.floor((i-1)/5) local o=c[n] and c[n]~="me" and peers.crew[c[n]] if U.check(has[n]~=nil,n..(o and " ("..nm(o)..")" or ""),x+a*150,y+62+r*26,146,o and "dim" or nil) then if has[n] then table.remove(cfg.claim,has[n]) elseif #cfg.claim<12 then cfg.claim[#cfg.claim+1]=n end change(true) end end return end
  U.text("Claimed: "..(#cfg.claim>0 and table.concat(cfg.claim,", ") or "none"),x,y+28,"dim",w)
  playerList("crew",x,y+50,w,h-50,"No crew online")
end
P.Skins=function(x,y,w,h)
  local v,c,en=U.field("link",link,x,y,w-366,"GameBanana link") if c then link=v:sub(1,2000) end
  if (U.button("Add",x+w-360,y,60) or en) and link~="" then if addLink(link) then link="" end end
  if U.button("Browse",x+w-294,y,90) then rt.url"https://gamebanana.com/mods/cats/33295" end if hasMan then if U.check(cfg.sync,"Share from "..man.name,x+w-190,y+3,190) then cfg.sync=not cfg.sync change(true) end else U.text("No mod manager found",x+w-190,y+3,"dim") end
  U.text("Share",x+4,y+27,"dim") U.text("Wear",x+44,y+27,"dim") if U.check(cfg.shuffle,"Shuffle: share a different skin each match",x+134,y+27,300) then cfg.shuffle=not cfg.shuffle change(true) end
  local L,hud={},man.other for _,m in ipairs(cfg.mods) do if m.dmm and not m.h then if m.en then hud=hud+1 end else L[#L+1]=m end end
  U.list("mine",x,y+46,w,h-46,#L*36+(hud>0 and 24 or 0),function(x,y,w) if #L==0 then U.text("No skins. Paste a GameBanana link up there.",x+10,y+8,"dim") end
    for i,m in ipairs(L) do local off=m.dmm and not cfg.sync local sh=m.on and not off if m.dmm and not m.en then sh=m.force and not off end if U.check(sh,nil,x+10,y+9) and not off then if m.dmm and not m.en then m.force=not m.force or nil m.on=true if m.need and m.sig~=m.need and m.f>0 then rt.channel"pre":push{k="which",id=rk(m),t=m.t,m=m.m,f=m.f,need=m.needl,max=cfg.max*1048576} end else if m.me==nil and not m.dmm then m.me=m.on end m.on=not m.on end change(true) end local wr=m.dmm and m.en or not m.dmm and (m.me or m.me==nil and m.on) if U.check(wr,nil,x+48,y+9) then if m.dmm then say("Turn this one on or off in "..(m.src or "Mod Manager")) else m.me=not wr change() end end pic(m,x+72,y+2) U.text(m.n,x+134,y+2,off and "dim" or nil,w-484) U.text((m.t=="Sound" and "Voice, " or "")..(m.dmm and ((m.src or "Mod Manager")..(m.en and "" or ", off")..(m.err and ", "..m.err or "")) or m.err or m.fn or ""),x+134,y+17,(m.err and not m.dmm) and "red" or "dim",w-484)
      local r=info[ik(m)] if m.dmm then U.text(m.h or "...",x+w-334,y+9,"dim") elseif U.button(m.h or "Choose hero",x+w-340,y+6,112) then local j=0 for a,n in ipairs(H.list) do if n==m.h then j=a end end m.h=H.list[j%#H.list+1] change(true) end
      local s=m.h and store[key(m)] local nf=r and #r.files or 1 local nk=s and s.kinds or 1
      local kv=1 while 2^kv<=m.k do kv=kv+1 end
      if not m.dmm and m.h and broken(key(m)) then if U.button("Use",x+w-222,y+6,96) then cfg.anyway[key(m)]=true change() end elseif not m.dmm and U.button(nk>1 and ("Version "..kv.."/"..nk) or ("File "..(m.fi or 1).."/"..nf),x+w-222,y+6,96,nf<2 and nk<2) then if nk>1 and kv<math.min(nk,24) then m.k=2^kv elseif r then m.k=1 pickFile(m,r,(m.fi or 1)%nf+1) end change(true) end
      if m.h and not m.dmm then local t,c=stat(nil,m) U.text(t,x+w-120,y+9,c,70) end if not m.dmm and U.button("X",x+w-30,y+6,24) then for j,o in ipairs(cfg.mods) do if o==m then table.remove(cfg.mods,j) break end end change(true) break end y=y+36 end if hud>0 then U.text((hud==1 and "1 more mod" or hud.." more mods").." only you can see, like menus, maps and your own files.",x+10,y+4,"dim",w-20) end end)
end
local function pinHash(s) local h=cfg.salt..s for i=1,20000 do h=K.sha(h) end return K.hex(h) end
local LV={{3,"SUPERSAFE"},{2,"SAFE"},{1,"Off"}}
local LT={"Off: 18+ mods allowed. Hate and abuse content is always blocked.","SAFE Mode: stops 18+ mods. Strangers' mods need 100 downloads and 3 days online.","SUPERSAFE Mode: only popular mods, 1,000+ downloads. No 18+ or violent ones. Names hidden."}
local function level(n) cfg.level=n for k,s in pairs(state) do if s.err then state[k]=nil end end change() end
function P.Setup(x,y,w,h)
  U.text("Options",x,y+3,nil,nil,U.b) y=y+38
  local function row(s) U.text(s,x,y+3) y=y+38 return y-38 end
  local r=row"Look" for i,n in ipairs(U.order) do if U.check(cfg.theme==n,U.themes[n][1],x+130+(i-1)*112,r+3,108) then cfg.theme=n U.theme(n) save() end end
  r=row"Text size" for i,o in ipairs{{1,"Normal"},{1.25,"Large"},{1.5,"Extra large"}} do if U.check(cfg.scale==o[1],o[2],x+130+(i-1)*112,r+3,108) then P.sc=o[1] end end if U.check(cfg.easy,"Easy-read font",x+130+3*112,r+3,130) then cfg.easy=not cfg.easy P.sc=cfg.scale end
  r=row"Name" local v,c=U.field("name",cfg.name,x+130,r,230) if c then cfg.name=W.text(v,24) end
  if cfg.pin=="" then r=row"Safety" for i,o in ipairs(LV) do if U.check(cfg.level==o[1],o[2],x+130+(i-1)*112,r+3,108) then level(o[1]) end end U.text(LT[cfg.level],x+130,r+22,"dim",w-130) y=y+14
    r=row"Show skins from" for i,o in ipairs{{"all","Everyone"},{"ask","Ask first"},{"crew","Crew only"}} do if U.check(cfg.who==o[1],o[2],x+130+(i-1)*112,r+3,108) then cfg.who=o[1] save() end end end
  r=row"Other players'" if U.check(cfg.voice,"Voice lines",x+130,r+3,108) then cfg.voice=not cfg.voice save() end if U.check(cfg.fx,"Effects",x+242,r+3,108) then cfg.fx=not cfg.fx save() end U.text("Turn Effects off if flashing bothers you.",x+354,r+3,"dim")
  r=row"Keyboard" U.text("Tab or arrows to move, Enter to press, Esc to leave a box.",x+130,r+3,"dim")
  if U.button("Done",x+w-120,y+8,120) then tab=cfg.setup and "Settings" or "Welcome" change(true) end
end
local function play() man.go=rt.time()+45 cfg.setup=true nolog=false local p=plan(true) baseKeys={} for _,e in ipairs(p) do baseKeys[e.key]=true end cgame:push{k="launch",plan=p} change(true) end
function P.Welcome(x,y,w,h)
  local n,has=0,{} for _,m in ipairs(cfg.mods) do if act(m) then n=n+1 end end local ok=cfg.game~=""
  U.text(ok and "Ready" or "Open Deadlock",x+40,y+16,nil,nil,U.h) y=y+74
  local function row(v,s) U.text(s,x+40,y,v and "acc" or "dim") y=y+26 end
  row(ok,ok and "Deadlock found" or "Can't find Deadlock. Open it once from Steam and leave this open.")
  row(n>0,hasMan and (n==0 and "No skins turned on in "..man.name or (n==1 and "1 skin" or n.." skins").." added from "..man.name) or n>0 and (n==1 and "1 skin" or n.." skins").." added" or man.seen and "No skins on. Turn some on in "..man.name or "No mod manager found. You can add skins later.")
  row(netn>0,netn>0 and "Online" or "Connecting")
  y=y+2 if cfg.pin=="" then if U.check(cfg.level>=2,"SAFE Mode: stops 18+ mods",x+40,y,400) then cfg.level=cfg.level>=2 and 1 or 2 change() end if U.check(cfg.level==3,"SUPERSAFE Mode: only allows popular mods",x+40,y+22,400) then cfg.level=cfg.level==3 and 2 or 3 change() end end y=y+60
  if U.big(running and "Close Deadlock first" or "Play",x+40,y,w-80,90,running or not ok) then tab="Match" play() end y=y+104
  U.text("Leave SkinShare open while you play.",x+40,y+3,"dim") if U.button("Options",x+w-140,y,100) then tab="Setup" end
end
function P.Test(x,y,w,h)
  U.text("Test live loading",x,y+3,nil,nil,U.b) if U.button("Back",x+w-70,y,70) then P.tst=false T=nil dirty=true return end y=y+36
  local function line(s,c) U.text(s,x,y,c,w) y=y+24 end local function done(r,s) cfg.test=r cfg.hot=r~="no" T={res=s} say("Test: "..s) change() end
  if not T or T.err then if T then line("Error: "..T.err,"red") end line("Checks if Deadlock can load a skin without a restart.") line("Use a skin you don't already have on. Don't load that hero until step 1.") P.tl=P.tl or "https://gamebanana.com/mods/623055" local v,c=U.field("tl",P.tl,x,y,w-100) if c then P.tl=v:sub(1,300) end
    if U.button("Start",x+w-92,y,92,phase~="idle") then local id=tonumber(P.tl:match"gamebanana%.com/mods/(%d+)") if not id or id>=1e9 then T={err="not a GameBanana mod link"} else addMod("Mod",id,{on=false}) for _,m in ipairs(cfg.mods) do if m.t=="Mod" and m.m==id then T={m=m,step=0} if act(m) then T={err="that skin is on. Turn it off and restart Deadlock, or use another"} end end end dirty=true end end y=y+34
    if phase~="idle" then line(running and "Leave the match first." or "Press Play first.","acc") end
  elseif T.res then line(T.res,"acc")
  elseif T.step==0 then line("Downloading "..T.m.n)
  elseif T.step==1 then line(applied[key(T.m)]=="on" and "1. Enter the hero sandbox as "..T.m.h..". Is the skin on?" or "Placing files") if applied[key(T.m)]=="on" then if U.button("Yes",x,y,90) then T.step=2 dirty=true elseif U.button("No",x+98,y,90) then done("no","Live loading doesn't work. Skins need a restart.") end end
  else line("2. Leave the sandbox, then enter again as "..T.m.h..". Is the skin gone?") if U.button("Yes",x,y,90) then done("works","Live loading works every time.") elseif U.button("No",x+98,y,90) then done("once","Live loading works once per hero, until restart.") end end
end
function P.Settings(x,y,w,h)
  if P.tst then return P.Test(x,y,w,h) end
  if cfg.pin~="" and not P.ok then U.text("PIN",x,y+3) local v,c,en=U.field("pin",P.pv or "",x+130,y,120,"",true) if c then P.pv=v:sub(1,12) end if U.button("Unlock",x+258,y,90,(P.pl or 0)>U.t) or en and (P.pl or 0)<=U.t then if pinHash(P.pv or "")==cfg.pin then P.ok=true P.bad=0 else P.bad=(P.bad or 0)+1 if P.bad>=5 then P.pl=U.t+60 P.bad=0 end say"Wrong PIN" end P.pv="" end return end
  local function row(s) U.text(s,x,y+3) y=y+30 return y-30 end local r=row"Name" local v,c=U.field("name",cfg.name,x+130,r,230) if c then cfg.name=W.text(v,24) P.nm=U.t+1 end if P.nm and U.t>P.nm then P.nm=nil change(true) end
  r=row"Deadlock folder" v,c=U.field("game",P.gm or cfg.game,x+130,r,w-220,"not found") if c then P.gm=v end if U.button("Set",x+w-84,r,84,not P.gm) then if setGame(P.gm) then P.gm=nil else say"No Deadlock in that folder" end end
  r=row"Show skins from" for i,o in ipairs{{"all","Everyone"},{"ask","Ask first"},{"crew","Crew only"}} do if U.check(cfg.who==o[1],o[2],x+130+(i-1)*130,r+3,120) then cfg.who=o[1] change() end end
  r=row"Safety" for i,o in ipairs(LV) do if U.check(cfg.level==o[1],o[2],x+130+(i-1)*130,r+3,120) then level(o[1]) end end if cfg.pin=="" then local v,c=U.field("np",P.np or "",x+w-206,r,110,"New PIN",true) if c then P.np=v:sub(1,12) end if U.button("Lock",x+w-90,r,90,#(P.np or "")<4) then cfg.salt=W.id() cfg.pin=pinHash(P.np) P.np="" P.ok=false save() say"Settings locked" end elseif U.button("Remove PIN",x+w-90,r,90) then cfg.pin="" save() end
  r=row"Download limit" for i,o in ipairs{50,150,300,600} do if U.check(cfg.max==o,o.." MB",x+130+(i-1)*98,r+3,90) then cfg.max=o for k,s in pairs(state) do if s.err then state[k]=nil end end change() end end y=y+6
  for _,o in ipairs{{"hot","Try loading skins without a restart"..(({works="",once=" (once per hero)",no=" (failed test)"})[cfg.test] or " (didn't work when tested)")},{"reboot","Restart Deadlock to load skins, private matches only"},{"keep","Load crew skins at launch"},{"wipe","Delete other people's skins when you're done playing"},{"own","Show my own skins"},{"patch","Turn off skins for heroes changed by a game update"},{"voice","Other players' voice lines"},{"fx","Other players' effects"},{"tray","Keep running in tray when closed"},{"boot","Start with Windows"}} do if U.check(cfg[o[1]],o[2],x,y+3,w) then cfg[o[1]]=not cfg[o[1]] if o[1]=="boot" and not Y.boot(cfg.boot) then cfg.boot=false say"Can't change startup" end change() end y=y+20 end y=y+4
  if U.button("Test live loading",x,y,140) then P.tst=true end x=x+148
  if U.button("Unblock all",x,y,140,not next(cfg.block) and not next(cfg.never)) then cfg.block={} cfg.never={} change() end
  if U.button("Delete downloads",x+148,y,140,running or not next(store)) then local l={} for k,s in pairs(store) do l[#l+1]={key=k,files=s.files} end cgame:push{k="drop",list=l} store,state={},{} full=nil save() say"Downloads deleted" end
  if U.button("Remove from game",x+296,y,140,running or cfg.game=="") then cgame:push{k="off"} end
  if U.button("Options",x+444,y,74) then tab="Setup" end if U.button("Quit",x+526,y,74) then leave() end U.text("v"..W.VER..(newest and ". Update available: v"..newest or ""),x-148,y+26,newest and "acc" or "dim")
end
function P.Log(x,y,w,h) if U.button("Copy",x+w-60,y,60) then rt.copy(table.concat(log,"\r\n")) say"Log copied" end 
  U.list("log",x,y+30,w,h-30,#log*18+8,function(x,y,w) for i=#log,1,-1 do U.text(log[i],x+8,y+4,nil,w-12) y=y+18 end end) end
local drag
function rt.draw()
  if Y.hidden then U.click,U.wheel,U.typed,U.back,U.enter=false,0,nil,false,false return end
  if P.sc then cfg.scale=P.sc P.sc=nil look() save() end local b=U.T.bg U.begin() U.mx,U.my,U.held=host.info() U.mx,U.my=U.mx/U.s,U.my/U.s if not U.held then U.drag=nil end
  U.img("panel",0,0,780,540) U.text("SkinShare",12,8,nil,nil,U.b) if U.button("_",724,6,22) then host.min() end if U.button("X",750,6,22) then if cfg.tray and Y.hide() then if not cfg.told then cfg.told=true save() end else leave() end end
  if tab=="Setup" or tab=="Welcome" then P[tab](12,40,756,480) U.finish() host.flip() U.click,U.wheel,U.typed,U.back,U.enter=false,0,nil,false,false return end
  local x=12 for _,n in ipairs{"Match","Crew","Skins","Settings","Log"} do local key=U.item(x,36,96,24) U.img(tab==n and "over" or "btn",x,36,96,24) U.text(n,x+(96-U.f:getWidth(n))/2,40,tab==n and "acc" or "txt") if key or U.over(x,36,96,24) and U.click then tab=n P.ok=false U.focus=nil P.pick=false P.who=nil P.cl=false U.click=false end x=x+98 end
  P[tab](12,72,756,418)
  U.text(netn>0 and "Online" or "Offline",12,511,netn>0 and "acc" or "red") U.text(msg,70,511,"dim",man.up and 434 or 540)
  if man.up and U.button(man.busy and "Updating" or "Update",512,507,98,man.busy) then if running then say"Close Deadlock first" else man.busy=true say"Updating" cget:push{k="up"} end end if U.button(running and "Running" or "Play",618,507,150,running or cfg.game=="") then play() end
  U.finish() host.flip()
  U.click,U.wheel,U.typed,U.back,U.enter,U.pg=false,0,nil,false,false,false
end
U.wheel=0
function rt.mousepressed(x,y,b) if b==1 then U.click=true U.sel=nil U.mx,U.my=x/U.s,y/U.s if y/U.s<32 and x/U.s<720 then drag={x,y} end end end
function rt.mousereleased() drag=nil end
function rt.mousemoved(x,y) if drag then local _,_,_,_,a,b=host.info() host.move(a+x-drag[1],b+y-drag[2]) end end
function rt.wheelmoved(_,y) U.wheel=U.wheel+y end
function rt.textinput(t) U.typed=(U.typed or "")..t end
function rt.keypressed(k) if k=="tab" or not U.focus and (k=="down" or k=="up" or k=="left" or k=="right") then U.focus=nil local d=(k=="up" or k=="left" or k=="tab" and host.key(16)) and -1 or 1 U.sel=(U.sel or 0)+d return elseif not U.focus and U.sel and (k=="return" or k=="space") then U.press=true return elseif not U.focus and (k=="pageup" or k=="pagedown") then U.wheel=k=="pageup" and 6 or -6 U.pg=true return end if k=="backspace" then U.back=true elseif k=="return" then U.enter=true elseif k=="escape" then U.focus=nil elseif k=="v" and host.key(17) then U.typed=(rt.paste() or ""):gsub("%c"," ") end end
function rt.dropped(p) if not setGame(p) then say"No Deadlock in that folder" end end
function rt.quit() Y.quit() save() cnet:push"quit" cgame:push"quit" cget:clear() cget:push"quit" rt.channel"pre":clear() rt.channel"pre":push"quit" if threads.net then threads.net:wait() end if man.start then S.run{man.start,"--updated"} end end
