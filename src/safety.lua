local F={}
local function set(s) local t={} for x in s:gmatch"%S+" do t[#t+1]=x end return t end
-- roots match anywhere in a word, =word matches the whole word only
local never=set"=loli =lolis lolicon =shota shotacon =cunny =jailbait pedoph nazi swastika hitler holocaust =kkk kukluxklan =isis nigger nigga faggot =kike =tranny =rape =rapist beheading =gore snuff"
local mature=set"nsfw =nude =nudes nudity naked lewd hentai porn =sex sexy =xxx erotic topless bottomless uncensored =r18 =r34 rule34 =boobs =tits titty =nipple nipples =penis =cock =dick =pussy =vagina =bdsm bondage fetish =futa stripper =thong lingerie =cum ahegao =milf"
local suggest=set"thicc bikini =busty jiggle swimsuit bunnygirl =booty =butt =ass =hot waifu blood bloody zombie =gun cigarette smoking weed =drunk beer =fuck fucking =shit bitch =demon satan horror jumpscare"
local leet={["0"]="o",["1"]="i",["3"]="e",["4"]="a",["5"]="s",["7"]="t",["@"]="a",["$"]="s",["!"]="i"}
local function has(s,list)
  local low=" "..tostring(s):gsub("(%l)(%u)","%1 %2"):lower():gsub("<[^>]*>"," ") local a=low:gsub("[013457@$!]",leet)
  local words={} for _,t in ipairs{low,a} do for x in t:gmatch"%a+" do words[x]=true end end local joined=a:gsub("%A+","")
  for _,x in ipairs(list) do if x:sub(1,1)=="=" then if words[x:sub(2)] then return true end elseif list==never and #x>5 and joined:find(x,1,true) then return true else for k in pairs(words) do if k:find(x,1,true) then return true end end end end
  return false
end
function F.scan(...) local s=table.concat({...}," ") return {never=has(s,never),mature=has(s,mature),suggest=has(s,suggest)} end
function F.name(s,level) if level>=3 then return false end return not (has(s,never) or (level>=2 and has(s,mature))) end
-- level 1 open, 2 standard, 3 strict. who: "me", "crew" or nil for everyone else
function F.judge(m,level,who,now,locked)
  if m.never then return "blocked content" end if m.virus then return "failed GameBanana's virus scan" end
  local mine=who=="me" and not locked
  if not mine and m.unscanned then return "not virus scanned yet" end
  if not mine and m.thin then return "may be invisible" end
  if not mine and level>=2 and (m.rated or m.mature) then return "mature, hidden" end
  if not mine and level>=3 and m.suggest then return "hidden by SUPERSAFE" end
  if who=="me" and not locked or who and level<3 then return nil end
  if level<2 and (m.down<25 or now-m.added<86400) then return "too new" end
  if level>=2 then local days=(now-m.added)/86400 local fd=(now-m.fadded)/86400 local d,n=level>=3 and 14 or 3,level>=3 and 1000 or 100 if days<d or fd<1 then return "too new" end if m.down<n then return "too few downloads" end end
end
return F
