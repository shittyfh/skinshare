local U={mx=0,my=0,hot=nil,focus=nil,scroll={},t=0}
local T
U.themes={midnight={"Midnight",txt={226,230,245},dim={148,156,188},acc={124,156,255},red={255,132,132},bg={18,20,32}},classic={"Classic",txt={216,222,211},dim={178,188,168},acc={214,200,100},red={240,160,128},bg={76,88,68}},steel={"Steel",txt={232,234,236},dim={172,176,182},acc={240,160,70},red={255,130,110},bg={58,60,64}},paper={"Paper",txt={24,24,28},dim={88,90,98},acc={20,70,170},red={176,20,20},bg={226,226,222}},contrast={"High contrast",txt={255,255,255},dim={255,255,255},acc={255,230,0},red={255,150,150},bg={0,0,0}}}
U.order={"midnight","classic","steel","paper","contrast"} U.s=1
local function n(v) return math.floor(v*U.s+.5) end
local function cut(x,y,w,h) if x then host.clip(n(x),n(y),n(x+w)-n(x),n(y+h)-n(y)) else host.clip() end end
local sheet local Q={panel=0,inset=1,btn=2,over=3,down=4,box=5,tick=6,flat=7} local SX,SW={0,2,10},{2,8,2}
function U.theme(t) T=U.themes[t] or U.themes.midnight U.T=T if sheet then host.free(sheet) end sheet=host.image(host.res("skin_"..(U.themes[t] and t or "midnight")..".png")) end
local F={} F.__index=F function F:getWidth(s) return (host.size(self.f,s))/U.s end function F:getHeight() return self.h end
function U.load(theme,scale,easy)
  U.s=scale U.theme(theme) local face=easy and "Verdana" or "Tahoma"
  for k,v in pairs{f={13},b={13,true},h={26,true}} do if U[k] then host.free(U[k].f) end local o=setmetatable({f=host.font(face,n(v[1]),v[2],easy or scale>1 or v[1]>20)},F) o.h=select(2,host.size(o.f,"A"))/scale U[k]=o end
end
function U.img(k,x,y,w,h) local X,Y={n(x),n(x+2),n(x+w-2),n(x+w)},{n(y),n(y+2),n(y+h-2),n(y+h)} for j=1,3 do for i=1,3 do host.blit(sheet,Q[k]*12+SX[i],SX[j],SW[i],SW[j],X[i],Y[j],X[i+1]-X[i],Y[j+1]-Y[j]) end end end
function U.pic(t,x,y,w,h) host.blit(t[1],0,0,t[2],t[3],n(x),n(y),n(x+w)-n(x),n(y+h)-n(y),true) end
function U.fit(s,w,f) f=f or U.f if f:getWidth(s)<=w then return s end local u=require"utf8" while #s>0 and f:getWidth(s.."...")>w do s=s:sub(1,(u.offset(s,-1) or 1)-1) end return s.."..." end
function U.text(s,x,y,c,w,f) f=f or U.f c=T[c or "txt"] host.text(f.f,w and U.fit(s,w,f) or s,n(x),n(y),c[1],c[2],c[3]) end
function U.over(x,y,w,h) if U.clip and (U.my<U.clip[2] or U.my>=U.clip[2]+U.clip[4]) then return false end return U.mx>=x and U.mx<x+w and U.my>=y and U.my<y+h end
-- keyboard: Tab and arrows move, Enter or Space presses
function U.begin() U.n=0 end
function U.item(x,y,w,h) if U.clip and (y<U.clip[2] or y+h>U.clip[2]+U.clip[4]+2) then return false end U.n=U.n+1 if U.sel==U.n then U.ring={x-2,y-2,w+4,h+4} if U.press then U.press=false return true end end return false end
function U.finish() if U.sel and U.n>0 then if U.sel>U.n then U.sel=1 elseif U.sel<1 then U.sel=U.n end end if U.ring and U.sel then local r,c=U.ring,T.acc local x,y,w,h=n(r[1]),n(r[2]),n(r[3]),n(r[4]) for _,e in ipairs{{x,y,w,2},{x,y+h-2,w,2},{x,y,2,h},{x+w-2,y,2,h}} do host.rect(e[1],e[2],e[3],e[4],c[1],c[2],c[3]) end end U.ring=nil U.press=false end
function U.button(s,x,y,w,off) local k=not off and U.item(x,y,w,22) local o=not off and U.over(x,y,w,22) U.img(o and (U.held and "down" or "over") or "btn",x,y,w,22) U.text(s,x+(w-U.f:getWidth(s))/2,y+3,off and "dim" or "txt") return k or o and U.click end
function U.big(s,x,y,w,h,off) local k=not off and U.item(x,y,w,h) local o=not off and U.over(x,y,w,h) U.img(o and (U.held and "down" or "over") or "btn",x,y,w,h) U.text(s,x+(w-U.h:getWidth(s))/2,y+(h-U.h:getHeight())/2,off and "dim" or "acc",nil,U.h) return k or o and U.click end
function U.check(v,s,x,y,w,c) local k=U.item(x,y,w or 14,16) U.img(v and "tick" or "box",x,y+2,12,12) if s then U.text(s,x+18,y,c,w and w-18) end return k or U.over(x,y-2,w or 18,20) and U.click end
function U.field(id,v,x,y,w,hint,secret)
  if U.item(x,y,w,22) then U.focus=id U.typed=nil end
  if U.click then if U.over(x,y,w,22) then U.focus=id elseif U.focus==id then U.focus=nil end end
  local on=U.focus==id U.img("inset",x,y,w,22) local changed
  if on then if U.typed then v=v..U.typed changed=true end if U.back and #v>0 then v=v:sub(1,(require"utf8".offset(v,-1) or 1)-1) changed=true end end
  cut(x+3,y,w-6,22) local real=v if secret then v=("*"):rep(#v) end local tw=U.f:getWidth(v) local ox=math.max(0,tw-(w-14)) if v=="" and not on then U.text(hint or "",x+6,y+3,"dim") else U.text(v..(on and U.t%1<.5 and "|" or ""),x+6-ox,y+3) end cut()
  return real,changed,on and U.enter
end
function U.list(id,x,y,w,h,total,draw)
  U.img("inset",x,y,w,h) local max=math.max(0,total-h+4) local s=math.min(max,U.scroll[id] or 0) if (U.over(x,y,w,h) or U.pg) and U.wheel~=0 then s=math.max(0,math.min(max,s-U.wheel*44)) end
  if max>0 then local bh=math.max(24,(h-4)*h/total) if U.held and (U.drag==id or U.click and U.over(x+w-14,y,14,h)) then U.drag=id s=math.max(0,math.min(max,(U.my-y-bh/2)/(h-4-bh)*max)) end U.img("btn",x+w-14,y+2+(h-4-bh)*s/max,12,bh) end
  U.scroll[id]=s U.clip={x,y+2,w,h-4} cut(x+2,y+2,w-4,h-4) draw(x+2,y+2-math.floor(s),w-(max>0 and 18 or 4)) cut() U.clip=nil
end
return U
