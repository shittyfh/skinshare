local S,J,H=require"sys",require"json",require"heroes"
local M={dmm=false,grim=false} local AP=(os.getenv"APPDATA" or ""):gsub("\\","/")
local function num(n) n=tonumber(n) return n and n>0 and n<1e9 and n%1==0 and n or nil end
local function obj(x) return type(x)=="table" and x or {} end
local function json(f,seen) local raw=S.read(f) if not raw or raw=="" then return nil end local h=rt.hash("md5",raw) if h==seen then return nil,h,true end local d=J.decode(raw) return type(d)=="table" and d or nil,h,true end
-- Deadlock Mod Manager: one state.json, mods of the active profile
local dSeen,dRows,dOther,dDirs,dGame
local function readD(G)
  local d,h,there=json(AP.."/dev.stormix.deadlock-mod-manager/state.json",dSeen) if not there then return false end if not d then return false end
  d=d["local-config"] if type(d)=="string" then d=J.decode(d) end d=obj(d).state if type(d)~="table" or type(d.localMods)~="table" then return false end
  dSeen=h M.dmm=true dGame=type(d.gamePath)=="string" and d.gamePath or nil dRows,dOther={},0
  local pr for k,p in pairs(obj(d.profiles)) do if type(p)=="table" and (p.id==d.activeProfileId or k==d.activeProfileId) then pr=p end end
  local sub=pr and type(pr.folderName)=="string" and pr.folderName:match"^[%w_%-]+$" dDirs={"citadel/addons"..(sub and "/"..sub or "")}
  for i=2,10 do local p="citadel/addons"..i..(sub and "/"..sub or "") if G and S.exists(G.."/game/"..p.."/pak01_dir.vpk") then dDirs[#dDirs+1]=p end end
  for _,x in ipairs(d.localMods) do if type(x)=="table" and x.downloadedForSquad~=true then
    local id=tostring(x.remoteId) local t,n="Mod",num(id:match"^(%d+)$") if not n then t,n="Sound",num(id:match"^snd%-(%d+)$") end
    local en=tostring(x.status)=="installed" local pe=pr and obj(pr.enabledMods)[id] if type(pe)=="table" and pe.enabled==false then en=false end
    if not n then if en then dOther=dOther+1 end else
      local files={} for _,s in ipairs(type(x.selectedDownloads)=="table" and x.selectedDownloads or {}) do files[#files+1]=num(tostring(obj(s).url):match"gamebanana%.com/m?m?dl/(%d+)") end
      if #files==0 and type(x.downloads)=="table" and #x.downloads==1 then files[1]=num(tostring(obj(x.downloads[1]).url):match"gamebanana%.com/m?m?dl/(%d+)") end
      local k,l=0,{} for _,y in ipairs(type(obj(x.installedFileTree).files)=="table" and x.installedFileTree.files or {}) do local p=type(y)=="table" and tostring(y.path or y.name) if p and p:lower():match"%.vpk$" and not p:match"_%d%d%d%.vpk$" then l[#l+1]={p,y.is_selected~=false} end end
      table.sort(l,function(a,b) return a[1]<b[1] end) for i=1,math.min(24,#l) do if l[i][2] then k=k+2^(i-1) end end if #files>1 then k=2^24-1 end
      for i=1,math.max(1,math.min(6,#files)) do dRows[#dRows+1]={t=t,m=n,f=files[i] or 0,h=H.name(x.heroOverride) or H.name(x.detectedHero),n=tostring(x.name),en=en,k=k>0 and k or 1,src="Mod Manager"} end end end end
  return true
end
-- Grimoire: mod-metadata.json names every vpk, the folder it sits in says if it's on
local GR=AP.."/grimoire" local gSeen,gMeta,gRows,gSig,gOther,gDirs=nil,nil,nil,"",0,nil
function M.vanilla() return M.grim and S.exists(GR.."/vanilla-stash.json") end
local function readG(G)
  local d,h,there=json(GR.."/mod-metadata.json",gSeen) if not there then if S.exists(GR.."/settings.json") and not M.grim then M.grim=true gRows,gOther,gDirs={},0,{"citadel/grimoire","citadel/addons"} return true end return false end
  if d then gSeen,gMeta=h,{} M.grim=true for key,v in pairs(d) do if type(key)=="string" and type(v)=="table" and not key:find("..",1,true) and (key:match"^[^/\\:]+%.vpk$" or key:match"^addons%d/[^/\\:]+%.vpk$" or key:match"^grimoire/[^/\\:]+%.vpk$") then gMeta[#gMeta+1]={key,v} end end table.sort(gMeta,function(a,b) return a[1]<b[1] end) end
  if not gMeta or not G or M.vanilla() then return false end
  local C=G.."/game/citadel/" local sig,on=gSeen,{} for i,x in ipairs(gMeta) do on[i]=S.exists(C..(x[1]:find"/" and "" or "addons/")..x[1]) and 1 or not x[1]:find"/" and S.exists(C.."addons/.disabled/"..x[1]) and 0 or 2 end sig=sig..table.concat(on)
  if sig==gSig then return false end gSig=sig gRows,gOther={},0 gDirs={"citadel/grimoire","citadel/addons"} for i=1,9 do if S.exists(C.."addons"..i) then gDirs[#gDirs+1]="citadel/addons"..i end end
  local by,order={},{}
  local function add(v,en,id,file,name) local t=v.sourceSection=="Sound" and "Sound" or (v.sourceSection==nil or v.sourceSection=="Mod") and "Mod" id=num(id) if not t or not id then if en then gOther=gOther+1 end return end
    file=num(file) or 0 local k=t..id.."_"..file local g=by[k] if not g then g={t=t,m=id,f=file,n=tostring(name or "..."),on={},off={},hs={}} by[k]=g order[#order+1]=g end g.en=g.en or en
    local need=type(v.vpkIndex)=="number" and (type(v.archiveVpkPath)=="string" and v.archiveVpkPath or "#"..v.vpkIndex) local L=en and g.on or g.off L[#L+1]=need or ""
    local hs=H.name(v.lockerHero) and {v.lockerHero} or obj(v.heroDetection).heroes if type(hs)~="table" or not H.name(hs[1]) then hs={v.categoryName} end for _,x in ipairs(hs) do x=H.name(x) if x and not g.hs[x] then g.hs[x]=true g.hs[#g.hs+1]=x end end end
  for i,x in ipairs(gMeta) do local v=x[2] if on[i]<2 then local en=on[i]==1 local mg=type(v.merged)=="table" and v.merged.sources
    if type(mg)=="table" then for _,s in ipairs(mg) do s=obj(s) add({sourceSection=s.sourceSection or s.section,categoryName=s.categoryName,lockerHero=s.lockerHero},en,s.gameBananaId,s.gameBananaFileId or s.fileId,s.modName or s.name) end
    else add(v,en,v.gameBananaId,v.gameBananaFileId,v.modName) end end end
  for _,g in ipairs(order) do local L=#g.on>0 and g.on or {g.off[1]} local need={} for _,p in ipairs(L) do if p~="" then need[#need+1]=p end end
    for i=1,math.max(1,math.min(6,#g.hs)) do gRows[#gRows+1]={t=g.t,m=g.m,f=g.f,h=g.hs[i],n=g.n,en=g.en,k=1,src="Grimoire",need=#need>0 and need or nil} end end
  return true
end
function M.poll(G)
  local a,b=readD(G),readG(G) if not (a or b) then return end
  local out,by,don={},{},false for _,L in ipairs{dRows or {},gRows or {}} do for _,x in ipairs(L) do local k=x.t..x.m.."_"..x.f.."_"..(x.h or "") local o=by[k] don=don or x.en and x.src=="Mod Manager" if not o then by[k]=#out+1 out[#out+1]=x elseif x.en and not out[o].en then out[o]=x end end end
  M.dirs=don and dDirs or M.grim and gDirs or dDirs return {k="dmm",list=out,other=(dOther or 0)+gOther,dmm=M.dmm,grim=M.grim}
end
function M.again() dSeen,gSeen,gSig=nil,nil,"" M.grim=false end
function M.game() local s=obj((json(GR.."/settings.json"))) for _,p in ipairs{dGame or "",type(s.deadlockPath)=="string" and s.deadlockPath or ""} do p=p:gsub("\\","/"):gsub("/+$","") if p~="" and S.exists(p.."/game/citadel/gameinfo.gi") then return p end end end
return M
