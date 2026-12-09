local function ch(c) if c<128 then return string.char(c) elseif c<2048 then return string.char(192+math.floor(c/64),128+c%64) elseif c<65536 then return string.char(224+math.floor(c/4096),128+math.floor(c/64)%64,128+c%64) end return string.char(240+math.floor(c/262144),128+math.floor(c/4096)%64,128+math.floor(c/64)%64,128+c%64) end
local keys={[8]="backspace",[9]="tab",[13]="return",[27]="escape",[32]="space",[33]="pageup",[34]="pagedown",[37]="left",[38]="up",[39]="right",[40]="down",[86]="v"}
local hi,last=nil,rt.time() rt.load(arg)
while not rt.over do
  local k,a,b,s=host.poll()
  while k do
    if k==1 then rt.over=true elseif k==2 then rt.mousepressed(a,b,1) elseif k==3 then rt.mousereleased() elseif k==4 then rt.mousemoved(a,b) elseif k==5 then rt.wheelmoved(0,a/120)
    elseif k==6 then if a>=0xD800 and a<0xDC00 then hi=a elseif a>=0xDC00 and a<0xE000 then if hi then rt.textinput(ch(0x10000+(hi-0xD800)*1024+a-0xDC00)) end hi=nil elseif a>=32 and a~=127 then rt.textinput(ch(a)) end
    elseif k==7 then if keys[a] then rt.keypressed(keys[a]) end elseif k==8 then rt.dropped(s) end
    k,a,b,s=host.poll()
  end
  local t=rt.time() rt.update(t-last) last=t if not rt.over then rt.draw() end rt.sleep(.012)
end
rt.quit()
