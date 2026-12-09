
local S,J,V,H,MM=require"sys",require"json",require"vpk",require"heroes",require"mods"
local inn,out=rt.channel"game",rt.channel"ev"
local G,pos,run,phase,lobby,hero,tail,nextRun=nil,nil,nil,"off",nil,nil,"",0
local live,index={},{} local closed local mode -- "own": I started this private match, "queue": matchmaking
local function say(t) out:push(t) end
local function root() return G.."/game/citadel/skinshare" end
local function saveLive() S.write(root().."/live.json",J.encode(live)) end
local function set(p,h) if p~=phase or h then phase=p if h~=nil then hero=h or nil end say{k="phase",p=phase,lobby=lobby,hero=hero,mode=mode} end end
local function locked() return phase=="playing" end
local lastApply,clean=-999,true local others,upAt,inAt={},0,nil local knows=rt.info"exit.ok"
local function clear(keep)
  local dirs={}
  for p,key in pairs(live) do if not keep or keep[p]~=key then if S.rm(root().."/live/"..p) or not S.exists(root().."/live/"..p) then live[p]=nil dirs[p:match"^(.+)/"]=true end end end
  for d in pairs(dirs) do while d do if not S.rmdir(root().."/live/"..d) then break end d=d:match"^(.+)/" end end
end
local function apply(plan)
  local want,res={},{} for _,e in ipairs(plan) do for _,f in ipairs(e.files) do want[f.p]=want[f.p] or e.key end end if #plan>0 then lastApply=rt.time() end
  if not locked() then clear(want) end
  for _,e in ipairs(plan) do local bad,add=0,0
    for _,f in ipairs(e.files) do local d=root().."/live/"..f.p
      if live[f.p]~=e.key then
        if live[f.p] and not locked() and not (res[live[f.p]] or false) and S.rm(d) then live[f.p]=nil end
        if live[f.p] then bad=bad+1 else S.mkdirs(d:match"^(.+)/") if S.link(root().."/store/"..e.key.."/"..f.p,d) then live[f.p]=e.key add=add+1 else bad=bad+1 end end
      end end
    res[e.key]=bad==0 and "on" or "busy" if add>0 and locked() then res[e.key]="late" end
  end
  saveLive() say{k="applied",res=res}
end
local inst,forced,giSeen,lastPlan,stNext,vanSeen=false,false,nil,nil,0,false
local GI=function() return G.."/game/citadel/gameinfo.gi" end
local function strip(t) return (t:gsub("[ \t]*// SkinShare %- Start.-// SkinShare %- End[^\n]*\n","")) end
local function put(t) return S.write(GI()..".sstmp",t) and S.move(GI()..".sstmp",GI()) end
local SP='[\r\n]%s*"?SearchPaths"?[^\r\n{]*[\r\n]*%s*{[^\r\n]*\r?\n'
local function inside(t,b) return (("\n"..t:sub(b+1,(t:find("\n%s*}",b) or #t))):gsub("//[^\n]*","")) end
local function mounts(body) return body:find'\n%s*"?[Gg]ame"?%s+"?citadel/addons' or body:find'\n%s*"?[Gg]ame"?%s+"?citadel/grimoire' end
-- the game dies at startup with mod folders mounted and these missing
local function lacks(body) local o={} for _,x in ipairs{"Mod citadel","Write citadel","Mod core","Write core"} do local k,p=x:match"(%a+) (%a+)" if not body:find('\n%s*"?'..k..'"?%s+"?'..p..'"?%s') then o[#o+1]=x end end return o end
local function gameinfo()
  local had=S.read(GI()) if not had or had=="" then return nil,"can't read gameinfo.gi" end
  local t=strip(had) local a,b=t:find(SP) if not a then return nil,"gameinfo.gi has an unknown layout. Not changed" end
  local block=t:match"// Deadlock Mod Manager.-Start.-// Deadlock Mod Manager[^\n]-End" or "" local body=inside(t,b) local mounted=mounts(body)
  local modded=(block:gsub("//[^\n]*","")):find'\n%s*"?Game"?%s+"?citadel/' or mounted vanSeen=MM.vanilla()
  if forced or not vanSeen and (modded or not MM.dmm) then
    local nl=t:find"\r\n" and "\r\n" or "\n" local L={"// SkinShare - Start","Game citadel/skinshare/live","Game citadel/skinshare/base"}
    if not mounted then for _,p in ipairs(MM.dirs or {"citadel/addons"}) do L[#L+1]="Game "..p end end
    for _,x in ipairs(lacks(body)) do L[#L+1]=x end
    L[#L+1]="// SkinShare - End" t=t:sub(1,b).."\t\t\t"..table.concat(L,nl.."\t\t\t")..nl..t:sub(b+1)
  end
  if t~=had then if not had:find"// SkinShare" then S.write(GI()..".skinshare.bak",had) end if not put(t) then return nil,"can't write gameinfo.gi. It may be read-only" end end
  giSeen=t return true
end
-- the game downloads replays into the first mod folder but reads them from citadel/replays
local function replays() local at,to=root().."/live/replays",G.."/game/citadel/replays" if S.isLink(at) then return end if S.exists(at) and not S.rmdir(at) and (S.exists(to) or not S.move(at,to)) then return end S.mkdirs(to) S.junction(at,to) end
local function ungame()
  inst=false local t=S.read(GI()) if t and t:find"// SkinShare" then t=strip(t) local a,b=t:find(SP) if a then local body=inside(t,b) local L=lacks(body) if mounts(body) and #L>0 then t=t:sub(1,b).."\t\t\t"..table.concat(L,"\r\n\t\t\t").."\r\n"..t:sub(b+1) end end if not put(t) then return nil end end
  clear() saveLive() if S.isLink(root().."/live/replays") then S.rmdir(root().."/live/replays") end S.rm(root().."/base/pak01_dir.vpk") lastPlan=nil return true
end
local function prep(plan)
  for _,d in ipairs{"live","base","store"} do S.mkdirs(root().."/"..d) end
  clear() saveLive() for _,f in ipairs{"live/maps/start.vpk","live/maps/start_000.vpk","base/pak02_dir.vpk","base/pak02_000.vpk"} do S.rm(root().."/"..f) end
  local files,seen,sig={},{},"p" for _,e in ipairs(plan) do sig=sig.."|"..e.key for _,f in ipairs(e.files) do if not seen[f.p] then seen[f.p]=true files[#files+1]={p=f.p,n=f.n,crc=f.crc,src=root().."/store/"..e.key.."/"..f.p} end end end
  others={} for _,e in ipairs(plan) do if e.who~="me" then others[e.key]=true end end local pak=root().."/base/pak01_dir.vpk"
  if sig~=lastPlan or (#files>0)~=S.exists(pak) then
    if #files>0 then local ok,e=V.build(pak,files) if not ok then return nil,e end elseif S.exists(pak) and not S.rm(pak) then return nil,"can't clear the old pak" end lastPlan=sig end
  replays() local ok,e=gameinfo() if not ok then return nil,e end return #files
end
local function launch(plan)
  if S.running() then return nil,"Deadlock is already running" end
  inst,forced=true,true local n,e=prep(plan) if not n then return nil,e end
  local st=S.steam() if not st then return nil,"can't find Steam" end
  if S.run{st.."/steam.exe","-applaunch","1422450","-condebug"}==nil then return nil,"Steam didn't start" end
  return n
end
local function line(l)
  if l:find("[GCClient] Send msg",1,true) then if l:find("k_EMsgClientToGCStartMatchmaking)",1,true) then mode="queue" elseif l:find("k_EMsgClientToGCPartyStartMatch)",1,true) then mode="own" end return end
  local id=l:match"Lobby%s+(%d+)%s+for%s+Match%s+%d+%s+created" if id then lobby=id hero=nil set("found",false) return end
  id=l:match"Lobby%s+(%d+)%s+for%s+Match%s+%d+%s+destroyed" if id then if id==lobby then lobby=nil set("idle",false) end return end
  local m=l:match'%[Client%] Map:%s+"([^"]+)"' or l:match"%[Client%] Created physics for%s+(%S+)"
  if m then m=m:lower() if m=="dl_hideout" then mode=nil if phase~="idle" then lobby=nil set("idle",false) end elseif m~="start" and m~="<empty>" and lobby then if phase~="playing" then inAt=rt.time() end set"playing" end return end
  if l:find("EventAppShutdown_t",1,true) or l:find("Source2Shutdown",1,true) then clean=true if not knows then knows=true rt.write("exit.ok","1") end return end
  local c=l:find("VMDL Camera Pose Success",1,true) and l:match"models/heroes[_%a]*/([%w_]+)/" if c and lobby and not hero and H.code(c) then set(phase,H.code(c)) end
end
-- without -condebug the log on disk is from an older session
local old,fresh,nextPeek local function LOG() return G.."/game/citadel/console.log" end
local function peek() local f=S.open(LOG(),"rb") if not f then return "none" end local n=f:size() local h=f:read(0,math.min(n,400)) f:close() return n..h end
local function poll()
  local t=rt.time()
  if t>nextRun then nextRun=t+3 local r=S.running()
    if r~=run then run=r if r then upAt,inAt=t,nil clean=false mode=nil pos,tail=0,"" closed=nil lobby=nil fresh=old and t+40 or nil set("idle",false) if not S.exists(LOG()) then say{k="log"} end else if knows and not clean and next(others) and (t-upAt<120 or inAt and t-inAt<240) then say{k="crash",keys=others} end if lobby and knows and not clean and t-lastApply<240 then local k={} for _,x in pairs(live) do k[x]=true end say{k="crash",keys=k} end forced=false closed=lobby and t+600 lobby=lobby set("off",hero or false) end end end
  if not run and closed and t>closed then closed=nil lobby=nil set("off",false) end
  if not run then if t>(nextPeek or 0) then nextPeek=t+2 old=peek() end if inst then local x=S.read(GI()) if x and x~="" and (x~=giSeen or MM.vanilla()~=vanSeen) then local ok,e=gameinfo() if not ok then giSeen=x say{k="msg",s=e} end end end return end
  if fresh then if old~=peek() then fresh=nil say{k="log",open=true} else if t>fresh then fresh=t+1e9 say{k="log"} end return end end
  local f=S.open(LOG(),"rb") if not f then return end
  local n=f:size() if n<pos then pos,tail=0,"" lobby=nil set("idle",false) end
  if n>pos then if n-pos>2^25 then pos=n-2^25 end local d=tail..f:read(pos,n-pos) pos=n local a=1
    while true do local j=d:find("\n",a,true) if not j then break end line(d:sub(a,j-1)) a=j+1 end tail=d:sub(a):sub(-4096) end
  f:close()
end
local look=false
while true do
  local c=inn:demand(.25)
  if c=="quit" then break end
  local ok,e=pcall(function()
    if c then
      if c.k=="find" then MM.poll() say{k="game",path=S.find() or MM.game()} MM.again() look=true
      elseif c.k=="set" then G=c.path pos=0 run=nil live=J.decode(S.read(root().."/live.json") or "{}") or {}
        inst=c.inst giSeen,lastPlan,stNext,look=nil,nil,0,false MM.again()
      elseif c.k=="prep" and G and inst and not S.running() then local n,x=prep(c.plan) if not n then say{k="msg",s=x} end
      elseif c.k=="apply" and G and run then apply(c.plan)
      elseif c.k=="launch" and G then local n,x=launch(c.plan) say{k="launched",n=n,err=x}
      elseif c.k=="reboot" and G and run and lobby then clean=true
        if S.stop() then run=false closed=rt.time()+600 old=peek() set("off",hero or false) local n,x=launch(c.plan) say{k="launched",n=n,err=x} else say{k="msg",s="Deadlock didn't close"} end
      elseif c.k=="off" and G then if S.running() then say{k="msg",s="Close Deadlock first"} else say{k="msg",s=ungame() and "Removed from game" or "Can't edit gameinfo.gi"} end
      elseif c.k=="drop" and G then for _,x in ipairs(c.list) do local d=root().."/store/"..x.key for _,f in ipairs(x.files) do S.rm(d.."/"..f.p) local u=(d.."/"..f.p):match"^(.+)/" while #u>=#d and S.rmdir(u) do u=u:match"^(.+)/" end end end
      end
    end
    if rt.time()>stNext then stNext=rt.time()+4 if look and not G then local p=S.where() or S.find() or MM.game() if p then say{k="game",path=p} end end local r=MM.poll(G) if r then say(r) end end
    if G then poll() end
  end)
  if not ok then say{k="msg",s="Game watcher: "..tostring(e)} rt.sleep(1) end
end
