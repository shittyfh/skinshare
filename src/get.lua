
local S,J,V,H,F=require"sys",require"json",require"vpk",require"heroes",require"safety"
local lane=... lane=lane or "get" local TMP="tmp_"..lane
local inn,out=rt.channel(lane),rt.channel"ev"
local API="https://gamebanana.com" local BIN=((os.getenv"SystemRoot" or "C:\\Windows").."\\System32")
local save=rt.dir
local stock,stockOf
local function say(t) out:push(t) end
local HOME="https://raw.githubusercontent.com/shittyfh/skinshare/main/"
local KEY="c3297125934250503ad3ac1a7d235d1b85cca47320b4fff5520297fa8b0cf549f3a43dc1678435e58ffe1316a1359ec40ad6bd36a03a59adf92bf1ac2852bf4a"
local function curl(url,file,max)
  local sch=API:match"^https" and "=https" or "=http"
  local c=S.run({BIN.."\\curl.exe","-sSfL","--proto",sch,"--proto-redir",sch,"--connect-timeout","10","--max-time","900","--max-filesize",("%d"):format(max),"-A","SkinShare/1","-o",save.."/"..file,url},true)
  if c==nil then return nil,"curl.exe is missing" end
  if c==63 then return nil,"over size limit" end
  return c==0 or nil,c~=0 and "download failed (curl "..c..")" or nil
end
local function info(t,m)
  local ok,e=curl(("%s/apiv11/%s/%d/ProfilePage"):format(API,t,m),TMP.."/info.json",4e6) if not ok then return nil,e end
  local d=J.decode(rt.read(TMP.."/info.json") or "") if type(d)~="table" or not d._sName then return nil,"no reply from GameBanana" end
  if type(d._aGame)~="table" or d._aGame._idRow~=20948 then return nil,"not a Deadlock mod" end
  if d._bIsTrashed or d._bIsWithheld or d._bIsPrivate then return nil,"removed from GameBanana" end
  local W=require"wire" local tags={} for _,x in ipairs(type(d._aTags)=="table" and d._aTags or {}) do tags[#tags+1]=type(x)=="table" and tostring(x._sTitle or x._sValue or "") or tostring(x) end
  local by=type(d._aSubmitter)=="table" and tostring(d._aSubmitter._sName) or "" local r=F.scan(tostring(d._sName),tostring(d._sDescription or ""),tostring(d._sText or ""):sub(1,20000),table.concat(tags," "))
  r.t,r.m,r.name,r.by,r.files=t,m,W.text(d._sName,48),W.text(by,30),{} r.down=tonumber(d._nDownloadCount) or 0 r.added=tonumber(d._tsDateAdded) or 0
  local rated=type(d._aContentRatings)=="table" and next(d._aContentRatings) r.rated=(d._sInitialVisibility~="show" or rated) and true or false
  for _,c in ipairs{"_aCategory","_aSuperCategory","_aRootCategory"} do r.hero=r.hero or (type(d[c])=="table" and H.name(d[c]._sName)) or nil end
  for _,f in ipairs(d._aFiles or {}) do if type(f._idRow)=="number" then r.files[#r.files+1]={id=f._idRow,file=W.text(f._sFile,60),size=tonumber(f._nFilesize) or 0,md5=f._sMd5Checksum,added=tonumber(f._tsDateAdded) or 0,unscanned=not (f._sAnalysisState=="done" and f._sAvState=="done" and f._sAnalysisResult and f._sAvResult) and true or false,virus=(f._sAnalysisResult and f._sAnalysisResult~="ok" or f._sAvResult and f._sAvResult~="clean") and true or false} end end
  local i=type(d._aPreviewMedia)=="table" and d._aPreviewMedia._aImages and d._aPreviewMedia._aImages[1]
  if i and i._sFile100 then local u=tostring(i._sBaseUrl).."/"..tostring(i._sFile100) if u:match"^https://images%.gamebanana%.com/[%w/_%.%-]+$" then r.thumb=u end end
  return r
end
local function wipe(d) for _,x in ipairs(rt.list(d)) do local p=d.."/"..x local i=rt.info(p) if i and i.type=="directory" then wipe(p) end rt.remove(p) end end
local function vpks(d,o,n) n=n or 0 if n>8 then return o end for _,x in ipairs(rt.list(d)) do local p=d.."/"..x local i=rt.info(p)
  if i and i.type=="directory" then vpks(p,o,n+1) elseif i and i.type=="file" and x:lower():match"%.vpk$" and not x:match"_%d%d%d%.vpk$" then o[#o+1]=p end end table.sort(o) return o end
local function weigh(d,n) local t=0 for _,x in ipairs(rt.list(d)) do local i=rt.info(d.."/"..x) if i then t=t+(i.type=="directory" and n<9 and weigh(d.."/"..x,n+1) or i.size or 0) end end return t end
local began local function watch() return rt.time()-began<180 and weigh(TMP.."/x",0)<2.5e9 end
local function unpack_(ar) began=rt.time()
  rt.mkdir(TMP.."/x") wipe(TMP.."/x")
  for _,t in ipairs{{BIN.."\\tar.exe","-xf",save.."/"..ar,"-C",save.."/"..TMP.."/x","--include","*.vpk","--include","*.VPK"},{"C:\\Program Files\\7-Zip\\7z.exe","x","-y","-o"..save.."/"..TMP.."/x",save.."/"..ar,"-ir!*.vpk"}} do
    if S.exists(t[1]) and S.run(t,true,watch)==0 then local l=vpks(TMP.."/x",{}) if #l>0 then return l end end end
  return nil,"can't unpack it. Try installing 7-Zip"
end
local roots={models=1,materials=1,particles=1,sounds=1}
local exts={vmdl_c=1,vmesh_c=1,vmorf_c=1,vmat_c=1,vtex_c=1,vpcf_c=1,vsnap_c=1,vsnd_c=1,vanim_c=1,vagrp_c=1,vseq_c=1,vphys_c=1,vnmskel_c=1,vnmclip_c=1,vnmgraph_c=1}
local function u(s,i) local a,b,c,d=s:byte(i,i+3) return d and a+b*256+c*65536+d*16777216 or 0 end
-- every compiled file must have a sane header with all its blocks inside the file
local function sane(d) if #d<16 then return false end local size,off,n=u(d,1),u(d,9),u(d,13) if size>#d or size<16 or d:byte(5)~=12 or d:byte(6)~=0 or n<1 or n>64 then return false end
  for i=0,n-1 do local a=9+off+i*12 if a+11>size then return false end local o,l=u(d,a+4),u(d,a+8) if a+3+o+l>size then return false end end return true end
local function loud(d) local x=d:sub(u(d,1)+1) if #x<4000 then return false end local hz=44100
  if x:byte(1)==255 and x:byte(2)>=224 or x:sub(1,3)=="ID3" then x,hz=host.mp3(x,44100*120) if not x then return false end end local p=require"ffi".cast("const int16_t*",x) local v={function(i) return p[i]/32768 end,math.min(math.floor(#x/2),hz*240),hz}
  local w=math.floor(v[3]*.4) for a=0,v[2]-w,w do local t=0 for i=a,a+w-1,3 do local q=v[1](i) t=t+q*q end if math.sqrt(t/(w/3))>.5 then return true end end return false end
local function keep(p,hero)
  if p:find("..",1,true) or p:find"[^%w_%-%./ %(%)+@&',]" or #p>200 or p:find"//" or p:find"[ %.]/" then return false end for x in p:gmatch"[^/%.]+" do if x=="con" or x=="prn" or x=="aux" or x=="nul" or x:match"^com%d$" or x:match"^lpt%d$" then return false end end
  local r,x=p:match"^([^/]+)/.+%.([^./]+)$" if not r or not roots[r] or not exts[x] then return false end
  local c=H.folder(p) c=c and H.code(c) if c and c~=hero then return false end
  return H.has(p,hero) or not stock[p]
end
local function loadStock(game)
  local ver=game..(S.read(game.."/game/citadel/steam.inf") or "") if stockOf==ver and stock then return true end
  local t=V.tree(game.."/game/citadel/pak01_dir.vpk") if not t then return false end
  stock,stockOf={},ver for _,e in ipairs(t) do stock[e.p]={e.crc,e.n+#e.pre} end return true
end
local function fetch(q)
  local r,e=info(q.t,q.m) if not r then return nil,e end
  say{k="info",r=r}
  local f for _,x in ipairs(r.files) do if x.id==q.f then f=x end end if not f then return nil,"file removed from GameBanana" end
  if f.size>q.max then return nil,"over size limit" end
  local meta={never=r.never,mature=r.mature,suggest=r.suggest,rated=r.rated,down=r.down,added=r.added,fadded=f.added,virus=f.virus,unscanned=f.unscanned} local no=F.judge(meta,q.level,q.who,os.time(),q.locked) if no then return nil,no end
  if not loadStock(q.game) then return nil,"can't read game files" end
  say{k="state",key=q.key,s="downloading"}
  local ok ok,e=curl(("%s/dl/%d"):format(API,f.id),TMP.."/a.bin",q.max) if not ok then return nil,e end
  if type(f.md5)=="string" and #f.md5==32 then
    local h,m=S.open(save.."/"..TMP.."/a.bin","rb"),S.md5() local n=h:size() for o=0,n-1,4194304 do m.add(h:read(o,math.min(4194304,n-o))) end h:close()
    if rt.hex(m.done())~=f.md5:lower() then return nil,"download damaged" end
  end
  say{k="state",key=q.key,s="unpacking"}
  local l l,e=unpack_(TMP.."/a.bin") if not l then return nil,e end
  local pick,total,count,seen={},0,0,{}
  for i=1,math.min(24,#l) do if math.floor(q.k/2^(i-1))%2==1 then local path=save.."/"..l[i] local t,base=V.tree(path) if not t then return nil,base end
    pick[#pick+1]={t=t,path=path,base=base} for _,x in ipairs(t) do total=total+x.n+#x.pre count=count+1 end end end
  if #pick==0 then return nil,"version not found" end
  if count>8000 then return nil,"too many files" end if total>2e9 then return nil,"too big unpacked" end
  local hero=q.h
  local dir=q.game.."/game/citadel/skinshare/store/"..q.key local files={}
  for _,v in ipairs(pick) do local read,close=V.reader(v.path,v.base) for _,x in ipairs(v.t) do if not seen[x.p] and keep(x.p,hero) then seen[x.p]=true
    local d=read(x) if d and not sane(d) then close() return nil,"damaged game files" end if d and q.who~="me" and x.p:sub(1,7)=="sounds/" then if loud(d) then close() return nil,"too loud" end end
    if stock[x.p] and stock[x.p][2]>200000 and x.p:find"%.vmdl_c$" and d and #d<stock[x.p][2]*.2 then meta.thin=true end if not d then close() return nil,"the vpk is damaged" end
    S.mkdirs((dir.."/"..x.p):match"^(.+)/") if not S.write(dir.."/"..x.p,d) then close() return nil,"can't write to the game folder" end
    files[#files+1]={p=x.p,n=#d,crc=x.crc,s=stock[x.p] and stock[x.p][1]}
  end end close() end
  if #files==0 then return nil,"nothing for "..hero end
  no=F.judge(meta,q.level,q.who,os.time(),q.locked) if no then return nil,no end
  return {key=q.key,files=files,hero=hero,meta=meta,kinds=#l,skipped=count-#files}
end
while true do
  local q=inn:demand() if q=="quit" then break end
  local ok,r,e=pcall(function()
    if q.k=="info" then return info(q.t,q.m) end
    if q.k=="check" then if not loadStock(q.game) then return nil end local r={} for _,x in ipairs(q.list) do local bad,s=false,{} for _,f in ipairs(x.files) do local c=stock[f.p] and stock[f.p][1] s[f.p]=c if f.s and f.s~=c and (f.p:find"%.vmdl_c$" or f.p:find"%.vmesh_c$") then bad=true end end r[#r+1]={key=x.key,bad=bad,s=s} end return r end
    -- which vpks of an archive a manager installed, as a bit mask over the sorted list
    if q.k=="which" then local i,x=info(q.t,q.m) if not i then return nil,x end local f for _,y in ipairs(i.files) do if y.id==q.f then f=y end end if not f or f.size>q.max or f.virus then return {k=1} end
      if not curl(("%s/dl/%d"):format(API,f.id),TMP.."/a.bin",q.max) then return nil,"download failed" end local l=unpack_(TMP.."/a.bin") if not l then return {k=1} end
      local size,by={},{} for j,p in ipairs(l) do size[j]=(rt.info(p) or {}).size or 0 by[j]=j end table.sort(by,function(a,b) if size[a]~=size[b] then return size[a]<size[b] end return l[a]<l[b] end)
      local k,hit=0,{} for _,w in ipairs(q.need) do local n=tonumber(w:match"^#(%d+)$") local j=n and by[n+1] if not n then w=w:lower():gsub("\\","/") for a,p in ipairs(l) do p=p:lower() if not hit[a] and (p:sub(-#w-1)=="/"..w) then j=a break end end end if j and j<=24 and not hit[j] then hit[j]=true k=k+2^(j-1) end end return {k=k>0 and k or 1} end
    if q.k=="ver" then return curl(HOME.."version.txt",TMP.."/v.txt",1000) and tonumber((rt.read(TMP.."/v.txt") or ""):match"^%d+") end
    -- version.txt has the version, the sha256 of the exe and my signature over both
    if q.k=="up" then local v,sum,sig if curl(HOME.."version.txt",TMP.."/v.txt",1000) then v,sum,sig=(rt.read(TMP.."/v.txt") or ""):match"^(%d+)%s+(%x+)%s+(%x+)" end if not sig or #sum~=64 or #sig~=128 then return nil,"can't reach GitHub" end
      if tonumber(v)<=require"wire".VER or not require"crypt".verify(rt.unhex(KEY),"skinshare-update|"..v.."|"..sum,rt.unhex(sig)) then return nil,"not signed by dizay" end
      local f=TMP.."/new.bin" local ok,x=curl(HOME.."SkinShare.exe",f,5e7) if not ok then return nil,x end local b=rt.read(f) or "" if b:sub(1,2)~="MZ" or rt.hex(rt.hash("sha256",b))~=sum:lower() then rt.remove(f) return nil,"bad download, try again in a few minutes" end return {f=f,sum=sum:lower()} end
    if q.k=="thumb" then local f="thumb/"..q.key..".img" return curl(q.url,f,3e5) and f end
    return fetch(q.q)
  end)
  if not ok then e="error: "..tostring(r) r=nil end
  if q.k=="which" then say{k="which",id=q.id,r=r and r.k} rt.remove(TMP.."/a.bin") wipe(TMP.."/x") elseif q.k=="up" then say{k="up",file=r and r.f,sum=r and r.sum,err=not r and (e or "unknown") or nil} elseif q.k=="ver" then say{k="ver",r=r} elseif q.k=="check" then say{k="checked",r=r,build=q.build} elseif q.k=="info" then say{k="info",r=r,err=e,ask=q.ask} elseif q.k=="thumb" then if r then say{k="thumb",key=q.key,file=r} end
  else say{k="got",key=q.q.key,r=r,err=e,pre=lane=="pre"} rt.remove(TMP.."/a.bin") wipe(TMP.."/x") end
end
