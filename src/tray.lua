local ffi=require"ffi" local T={on=false,open=false,menu=false}
ffi.cdef[[
typedef intptr_t (__stdcall *SS_WP)(void*,uint32_t,uintptr_t,intptr_t);
typedef struct{uint32_t style;SS_WP proc;int a,b;void*inst;void*icon;void*cur;void*bg;const wchar_t*menu;const wchar_t*name;}SS_WC;
typedef struct{uint32_t size;void*wnd;uint32_t id,flags,msg;void*icon;wchar_t tip[128];uint32_t state,mask;wchar_t info[256];uint32_t ver;wchar_t title[64];uint32_t iflags;uint8_t guid[16];void*bal;}SS_NI;
typedef struct{long x,y;}SS_PT;
uint16_t RegisterClassW(const SS_WC*); void* CreateWindowExW(uint32_t,const wchar_t*,const wchar_t*,uint32_t,int,int,int,int,void*,void*,void*,void*);
intptr_t DefWindowProcW(void*,uint32_t,uintptr_t,intptr_t); void* FindWindowW(const wchar_t*,const wchar_t*); int PostMessageW(void*,uint32_t,uintptr_t,intptr_t); int ShowWindow(void*,int); int SetForegroundWindow(void*); int AllowSetForegroundWindow(uint32_t);
uint32_t RegisterWindowMessageW(const wchar_t*); void* CreateIconFromResourceEx(const uint8_t*,uint32_t,int,uint32_t,int,int,uint32_t); void* LoadIconW(void*,intptr_t);
void* CreatePopupMenu(void); int AppendMenuW(void*,uint32_t,uintptr_t,const wchar_t*); int TrackPopupMenu(void*,uint32_t,int,int,int,void*,void*); int DestroyMenu(void*); int GetCursorPos(SS_PT*);
int Shell_NotifyIconW(uint32_t,SS_NI*); void* GetModuleHandleW(const wchar_t*);
int32_t RegSetKeyValueW(intptr_t,const wchar_t*,const wchar_t*,uint32_t,const void*,uint32_t); int32_t RegDeleteKeyValueW(intptr_t,const wchar_t*,const wchar_t*);
]]
local u,s,k=ffi.load"user32",ffi.load"shell32",ffi.load"kernel32" local w=require"sys".wide
local CLS,wnd,main,ni,cb,again=w"SkinShareTray"
function T.other() local o=u.FindWindowW(CLS,nil) if o==nil then return false end u.AllowSetForegroundWindow(0xFFFFFFFF) u.PostMessageW(o,0x8002,0,0) return true end
function T.close() for i=1,40 do local o=u.FindWindowW(CLS,nil) if o==nil then return end u.PostMessageW(o,0x8003,0,0) rt.sleep(.15) end end
local function proc(h,m,a,b)
  if m==0x8001 then local e=tonumber(b)%65536 if e==0x202 or e==0x203 then T.open=true elseif e==0x205 then T.menu=true end return 0 end
  if m==0x8002 then T.open=true return 0 end if m==0x8003 then T.bye=true return 0 end if m==again and T.on then s.Shell_NotifyIconW(0,ni) end
  return u.DefWindowProcW(h,m,a,b)
end
jit.off(proc,true)
function T.load()
  cb=ffi.cast("SS_WP",proc) again=u.RegisterWindowMessageW(w"TaskbarCreated") local c=ffi.new"SS_WC" c.proc=cb c.inst=k.GetModuleHandleW(nil) c.name=CLS T.c=c u.RegisterClassW(c)
  wnd=u.CreateWindowExW(0,CLS,CLS,0,0,0,0,0,nil,nil,c.inst,nil) main=u.FindWindowW(w"SkinShareApp",w"SkinShare") if wnd==nil or main==nil then return false end
  ni=ffi.new"SS_NI" ni.size=ffi.sizeof(ni) ni.wnd=wnd ni.id=1 ni.flags=7 ni.msg=0x8001 local d=host.res"icon.png" ni.icon=u.CreateIconFromResourceEx(d,#d,1,0x30000,32,32,0) if ni.icon==nil then ni.icon=u.LoadIconW(nil,32512) end
 
  ffi.copy(ni.tip,w"SkinShare",20) T.on=s.Shell_NotifyIconW(0,ni)~=0 return T.on
end
function T.front() u.SetForegroundWindow(main) end
function T.hide() if T.on then u.ShowWindow(main,0) T.hidden=true return true end end
function T.show() u.ShowWindow(main,5) u.ShowWindow(main,9) u.SetForegroundWindow(main) T.hidden=false end
function T.popup() local m,p=u.CreatePopupMenu(),ffi.new"SS_PT" u.AppendMenuW(m,0,1,w"Open") u.AppendMenuW(m,0,2,w"Quit") u.GetCursorPos(p) u.SetForegroundWindow(wnd) local r=u.TrackPopupMenu(m,0x100,p.x,p.y,0,wnd,nil) u.DestroyMenu(m) return r end
jit.off(T.popup) jit.off(T.hide) jit.off(T.show) jit.off(T.load)
function T.quit() if T.on then s.Shell_NotifyIconW(2,ni) T.on=false end end
local RUN=w"Software\\Microsoft\\Windows\\CurrentVersion\\Run"
function T.boot(on) local a=ffi.load"advapi32" if on then local v='"'..rt.exe():gsub("/","\\")..'" --tray' local b=w(v) return a.RegSetKeyValueW(-2147483647,RUN,w"SkinShare",1,b,ffi.sizeof(b))==0 end a.RegDeleteKeyValueW(-2147483647,RUN,w"SkinShare") return true end
return T
