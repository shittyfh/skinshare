local U={}
function U.len(s) local n,i=0,1 while i<=#s do local c=s:byte(i) local l=c<128 and 1 or c>=0xC2 and c<0xE0 and 2 or c>=0xE0 and c<0xF0 and 3 or c>=0xF0 and c<0xF5 and 4 if not l then return nil,i end for j=1,l-1 do local x=s:byte(i+j) if not x or x<128 or x>191 then return nil,i end end i=i+l n=n+1 end return n end
function U.offset(s,n) if n<0 then local i=#s+1 for _=1,-n do repeat i=i-1 local c=s:byte(i) if not c then return nil end until c<128 or c>191 end return i end local i=1 for _=2,n do if i>#s then return nil end i=i+1 while (s:byte(i) or 0)>=128 and s:byte(i)<192 do i=i+1 end end return i end
return U
