local H={list={},by={}}
for l in ([[Abrams=abrams atlas atlas_detective
Apollo=fencer
Bebop=bebop
Billy=punkgoat
Calico=nano
Celeste=unicorn
Deadman Danny=deadpack
Doorman=doorman
Drifter=drifter
Dynamo=dynamo prof_dynamo
Graves=necro
Grey Talon=archer grey_talon orion
Haze=haze
Holliday=astro
Infernus=inferno
Ivy=ivy tengu
Kelvin=kelvin kelvin_explorer
Lady Geist=geist ghost
Lash=lash
McGinnis=mcginnis engineer forge
Mina=vampirebat
Mirage=mirage
Mo & Krill=digger mokrill krill
Nurse Harrow=nurse
Paige=bookworm
Paradox=chrono
Pocket=pocket synth
Rat King=ratking
Rem=familiar
Seven=gigawatt gigawatt_prisoner
Shiv=shiv shiv_ult
Silver=werewolf
Sinclair=magician
Solomon=chessmaster
Venator=priest
Victor=frank
Vindicta=hornet vindicta
Violet=artist
Viscous=viscous
Vyper=viper
Warden=warden
Wraith=wraith wraith_gen_man wraith_magician wraith_puppeteer
Wrecker=butcher wrecker
Yamato=yamato]]):gmatch"[^\n]+" do
  local n,c=l:match"(.-)=(.+)" H.list[#H.list+1]=n for x in c:gmatch"%S+" do H.by[x]=n end
end
local flat={} local function f(s) return (s:lower():gsub("^the ",""):gsub("[^%a]","")) end
for _,n in ipairs(H.list) do flat[f(n)]=n end
function H.code(s) s=s:lower():gsub("^hero_",""):gsub("_v%d+$","") return H.by[s] end
function H.name(s) return type(s)=="string" and flat[f(s)] or nil end
function H.folder(p) p=p:gsub("^materials/","") return p:match"^models/heroes[_%a]*/([^/]+)/" end
function H.has(p,hero) for s in p:gmatch"[^/]+" do if H.code((s:gsub("%..*$","")))==hero then return true end end return false end
return H
