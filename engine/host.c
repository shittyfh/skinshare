// SkinShare host: one window, a few drawing calls, threads and channels for LuaJIT.
#define UNICODE
#define _WIN32_WINNT 0x0A00
#include <windows.h>
#include <windowsx.h>
#include <shellapi.h>
#include <shlwapi.h>
#include <stdio.h>
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
#define MINIMP3_IMPLEMENTATION
#include "minimp3/minimp3.h"
#include "bundle.h"

static wchar_t *W(const char *s){int n=MultiByteToWideChar(CP_UTF8,0,s,-1,0,0);wchar_t *b=malloc(n*2);MultiByteToWideChar(CP_UTF8,0,s,-1,b,n);return b;}
static void pushw(lua_State *L,const wchar_t *s){int n=WideCharToMultiByte(CP_UTF8,0,s,-1,0,0,0,0);char *b=malloc(n);WideCharToMultiByte(CP_UTF8,0,s,-1,b,n,0,0);lua_pushstring(L,b);free(b);}

// channels: named queues of byte strings
typedef struct Msg{struct Msg *next;size_t n;char d[];}Msg;
typedef struct Chan{char name[32];Msg *head,*tail;CONDITION_VARIABLE cv;struct Chan *next;}Chan;
static Chan *chans;static SRWLOCK lock=SRWLOCK_INIT;
static Chan *chan(const char *n){Chan *c;for(c=chans;c;c=c->next)if(!strcmp(c->name,n))return c;c=calloc(1,sizeof *c);strncpy(c->name,n,31);InitializeConditionVariable(&c->cv);c->next=chans;chans=c;return c;}
static int l_push(lua_State *L){size_t n;const char *c=luaL_checkstring(L,1),*d=luaL_checklstring(L,2,&n);Msg *m=malloc(sizeof *m+n);m->next=0;m->n=n;memcpy(m->d,d,n);
 AcquireSRWLockExclusive(&lock);Chan *q=chan(c);if(q->tail)q->tail->next=m;else q->head=m;q->tail=m;ReleaseSRWLockExclusive(&lock);WakeConditionVariable(&q->cv);return 0;}
static int l_pop(lua_State *L){const char *c=luaL_checkstring(L,1);double w=luaL_optnumber(L,2,0);ULONGLONG end=GetTickCount64()+(ULONGLONG)(w*1000);Msg *m;
 AcquireSRWLockExclusive(&lock);Chan *q=chan(c);while(!q->head){if(w<0)SleepConditionVariableSRW(&q->cv,&lock,INFINITE,0);else{ULONGLONG t=GetTickCount64();if(t>=end)break;SleepConditionVariableSRW(&q->cv,&lock,(DWORD)(end-t),0);}}
 m=q->head;if(m){q->head=m->next;if(!q->head)q->tail=0;}ReleaseSRWLockExclusive(&lock);if(!m)return 0;lua_pushlstring(L,m->d,m->n);free(m);return 1;}

// files built into the exe
static int l_res(lua_State *L){const char *n=luaL_checkstring(L,1);
#ifdef DEV
 const char *dir=getenv("SS_DIR");if(dir){char p[600];snprintf(p,600,"%s/%s",dir,n);wchar_t *w=W(p);FILE *f=_wfopen(w,L"rb");free(w);if(f){fseek(f,0,2);long s=ftell(f);rewind(f);char *b=malloc(s+1);s=fread(b,1,s,f);fclose(f);lua_pushlstring(L,b,s);free(b);return 1;}}
#endif
 for(int i=0;bundle[i].name;i++)if(!strcmp(bundle[i].name,n)){lua_pushlstring(L,(const char*)bundle[i].d,bundle[i].n);return 1;}return 0;}

// threads
typedef struct{char file[40],arg[200],err[600];HANDLE h;volatile LONG failed;}Th;
static Th ths[16];static int nth;
static int trace(lua_State *L){luaL_traceback(L,L,lua_tostring(L,1)?lua_tostring(L,1):"error",1);return 1;}
static void reg(lua_State *L);
static lua_State *state(void){lua_State *L=luaL_newstate();luaL_openlibs(L);reg(L);return L;}
static int run(lua_State *L,const char *file,const char *arg){lua_pushcfunction(L,trace);int b=lua_gettop(L);lua_getglobal(L,"host");lua_getfield(L,-1,"res");lua_pushstring(L,file);lua_call(L,1,1);size_t n;const char *d=lua_tolstring(L,-1,&n);char nm[64];snprintf(nm,64,"=%s",file);
 if(!d){lua_pushfstring(L,"missing %s",file);return 1;}if(luaL_loadbuffer(L,d,n,nm))return 1;int na=0;if(arg){lua_pushstring(L,arg);na=1;}return lua_pcall(L,na,0,b);}
static DWORD WINAPI body(void *p){Th *t=p;lua_State *L=state();if(run(L,"rt.lua",0)||run(L,t->file,t->arg[0]?t->arg:0)){strncpy(t->err,lua_tostring(L,-1)?lua_tostring(L,-1):"error",599);InterlockedExchange(&t->failed,1);}lua_close(L);return 0;}
static int l_start(lua_State *L){if(nth>=16)return luaL_error(L,"too many threads");Th *t=&ths[nth];strncpy(t->file,luaL_checkstring(L,1),39);strncpy(t->arg,luaL_optstring(L,2,""),199);t->h=CreateThread(0,4<<20,body,t,0x10000,0);lua_pushinteger(L,nth++);return 1;}
static int l_therr(lua_State *L){Th *t=&ths[luaL_checkint(L,1)];if(!t->failed)return 0;lua_pushstring(L,t->err);return 1;}
static int l_join(lua_State *L){WaitForSingleObject(ths[luaL_checkint(L,1)].h,luaL_optint(L,2,5000));return 0;}

// window and back buffer
static HWND wnd;static HDC mem;static HBITMAP dib;static int ww,wh;static HRGN clip;
typedef struct Ev{int k,a,b;wchar_t *s;}Ev;static Ev evs[256];static int eh,et;
static void ev(int k,int a,int b,wchar_t *s){int n=(et+1)%256;if(n==eh){free(s);return;}evs[et]=(Ev){k,a,b,s};et=n;}
static LRESULT CALLBACK proc(HWND h,UINT m,WPARAM w,LPARAM l){switch(m){
 case WM_PAINT:{PAINTSTRUCT p;HDC d=BeginPaint(h,&p);if(mem)BitBlt(d,0,0,ww,wh,mem,0,0,SRCCOPY);EndPaint(h,&p);return 0;}
 case WM_ERASEBKGND:return 1;case WM_CLOSE:ev(1,0,0,0);return 0;case WM_QUERYENDSESSION:return 1;case WM_ENDSESSION:if(w)ev(1,0,0,0);return 0;
 case WM_LBUTTONDOWN:SetCapture(h);ev(2,GET_X_LPARAM(l),GET_Y_LPARAM(l),0);return 0;case WM_LBUTTONUP:ReleaseCapture();ev(3,0,0,0);return 0;case WM_CAPTURECHANGED:ev(3,0,0,0);return 0;
 case WM_MOUSEMOVE:ev(4,GET_X_LPARAM(l),GET_Y_LPARAM(l),0);return 0;case WM_MOUSEWHEEL:ev(5,GET_WHEEL_DELTA_WPARAM(w),0,0);return 0;
 case WM_CHAR:ev(6,(int)w,0,0);return 0;case WM_KEYDOWN:ev(7,(int)w,0,0);return 0;
 case WM_DROPFILES:{wchar_t *b=malloc(2048);if(DragQueryFileW((HDROP)w,0,b,1024))ev(8,0,0,b);else free(b);DragFinish((HDROP)w);return 0;}
 }return DefWindowProcW(h,m,w,l);}
static void area(RECT *r){SystemParametersInfoW(SPI_GETWORKAREA,0,r,0);}
static int l_open(lua_State *L){int w=luaL_checkint(L,1),h=luaL_checkint(L,2);RECT r;
 if(!wnd){WNDCLASSW c={0};c.lpfnWndProc=proc;c.hInstance=GetModuleHandleW(0);c.lpszClassName=L"SkinShareApp";c.hCursor=LoadCursor(0,IDC_ARROW);c.hIcon=LoadIconW(c.hInstance,MAKEINTRESOURCEW(1));RegisterClassW(&c);area(&r);
  wnd=CreateWindowExW(WS_EX_APPWINDOW|WS_EX_ACCEPTFILES,c.lpszClassName,L"SkinShare",WS_POPUP|WS_MINIMIZEBOX|WS_SYSMENU,r.left+(r.right-r.left-w)/2,r.top+(r.bottom-r.top-h)/2,w,h,0,0,c.hInstance,0);mem=CreateCompatibleDC(0);SetBkMode(mem,TRANSPARENT);}
 else{GetWindowRect(wnd,&r);RECT a;area(&a);int x=(r.left+r.right-w)/2,y=(r.top+r.bottom-h)/2;if(x<a.left)x=a.left;if(y<a.top)y=a.top;SetWindowPos(wnd,0,x,y,w,h,SWP_NOZORDER);}
 BITMAPINFO b={{sizeof(BITMAPINFOHEADER),w,-h,1,32}};void *p;HBITMAP n=CreateDIBSection(0,&b,0,&p,0,0);SelectObject(mem,n);if(dib)DeleteObject(dib);dib=n;ww=w;wh=h;return 0;}
static int l_show(lua_State *L){ShowWindow(wnd,lua_toboolean(L,1)?SW_SHOW:SW_HIDE);return 0;}
static int l_poll(lua_State *L){MSG m;while(eh==et&&PeekMessageW(&m,0,0,0,PM_REMOVE)){TranslateMessage(&m);DispatchMessageW(&m);}if(eh==et)return 0;Ev e=evs[eh];eh=(eh+1)%256;lua_pushinteger(L,e.k);lua_pushinteger(L,e.a);lua_pushinteger(L,e.b);if(e.s){pushw(L,e.s);free(e.s);return 4;}return 3;}
static int l_flip(lua_State *L){GdiFlush();HDC d=GetDC(wnd);BitBlt(d,0,0,ww,wh,mem,0,0,SRCCOPY);ReleaseDC(wnd,d);return 0;}
static int l_info(lua_State *L){POINT p;GetCursorPos(&p);ScreenToClient(wnd,&p);RECT r,a;GetWindowRect(wnd,&r);area(&a);HDC d=GetDC(0);int dpi=GetDeviceCaps(d,LOGPIXELSX);ReleaseDC(0,d);
 lua_pushinteger(L,p.x);lua_pushinteger(L,p.y);lua_pushboolean(L,GetKeyState(VK_LBUTTON)<0);lua_pushboolean(L,GetForegroundWindow()==wnd);lua_pushinteger(L,r.left);lua_pushinteger(L,r.top);lua_pushinteger(L,dpi);lua_pushinteger(L,a.right-a.left);lua_pushinteger(L,a.bottom-a.top);return 9;}
static int l_move(lua_State *L){SetWindowPos(wnd,0,luaL_checkint(L,1),luaL_checkint(L,2),0,0,SWP_NOSIZE|SWP_NOZORDER|SWP_NOACTIVATE);return 0;}
static int l_min(lua_State *L){ShowWindow(wnd,SW_MINIMIZE);return 0;}
static int l_key(lua_State *L){lua_pushboolean(L,GetKeyState(luaL_checkint(L,1))<0);return 1;}

// drawing
static COLORREF rgb(lua_State *L,int i){return RGB(luaL_checkint(L,i),luaL_checkint(L,i+1),luaL_checkint(L,i+2));}
static void fill(int x,int y,int w,int h,COLORREF c){RECT r={x,y,x+w,y+h};SetBkColor(mem,c);ExtTextOutW(mem,0,0,ETO_OPAQUE,&r,0,0,0);}
static int l_rect(lua_State *L){fill(luaL_checkint(L,1),luaL_checkint(L,2),luaL_checkint(L,3),luaL_checkint(L,4),rgb(L,5));return 0;}
static int l_clip(lua_State *L){if(lua_isnoneornil(L,1))SelectClipRgn(mem,0);else{int x=luaL_checkint(L,1),y=luaL_checkint(L,2);HRGN r=CreateRectRgn(x,y,x+luaL_checkint(L,3),y+luaL_checkint(L,4));SelectClipRgn(mem,r);DeleteObject(r);}return 0;}
static int CALLBACK fnd(const LOGFONTW *f,const TEXTMETRICW *t,DWORD k,LPARAM p){*(int*)p=1;return 0;}
static int l_font(lua_State *L){wchar_t *n=W(luaL_checkstring(L,1));HFONT f=CreateFontW(-luaL_checkint(L,2),0,0,0,lua_toboolean(L,3)?700:400,0,0,0,DEFAULT_CHARSET,0,0,lua_toboolean(L,4)?CLEARTYPE_QUALITY:NONANTIALIASED_QUALITY,0,n);free(n);lua_pushlightuserdata(L,f);return 1;}
static int l_free(lua_State *L){DeleteObject(lua_touserdata(L,1));return 0;}
static int l_size(lua_State *L){SelectObject(mem,lua_touserdata(L,1));wchar_t *s=W(luaL_checkstring(L,2));SIZE z;GetTextExtentPoint32W(mem,s,wcslen(s),&z);TEXTMETRICW t;GetTextMetricsW(mem,&t);free(s);lua_pushinteger(L,z.cx);lua_pushinteger(L,t.tmHeight);return 2;}
static int l_text(lua_State *L){SelectObject(mem,lua_touserdata(L,1));wchar_t *s=W(luaL_checkstring(L,2));SetTextColor(mem,rgb(L,5));TextOutW(mem,luaL_checkint(L,3),luaL_checkint(L,4),s,wcslen(s));free(s);return 0;}
typedef struct{UINT32 v;void *cb;BOOL a,b;}GSI;
// gdiplus comes from System32 only. linked the normal way, a fake one next to the exe would win
static int (WINAPI *gpStart)(ULONG_PTR*,const GSI*,void*),(WINAPI *gpLoad)(IStream*,void**),(WINAPI *gpBits)(void*,HBITMAP*,DWORD),(WINAPI *gpFree)(void*);
static int gdip(void){static ULONG_PTR t;if(!t){HMODULE m=LoadLibraryExW(L"gdiplus.dll",0,LOAD_LIBRARY_SEARCH_SYSTEM32);if(!m)return 0;gpStart=(void*)GetProcAddress(m,"GdiplusStartup");gpLoad=(void*)GetProcAddress(m,"GdipCreateBitmapFromStream");gpBits=(void*)GetProcAddress(m,"GdipCreateHBITMAPFromBitmap");gpFree=(void*)GetProcAddress(m,"GdipDisposeImage");GSI i={1};if(!gpStart||!gpLoad||!gpBits||!gpFree||gpStart(&t,&i,0))return 0;}return 1;}
static int l_image(lua_State *L){size_t n;const char *d=luaL_checklstring(L,1,&n);if(!gdip())return 0;IStream *s=SHCreateMemStream((const BYTE*)d,(UINT)n);void *b=0;HBITMAP h=0;if(s){if(!gpLoad(s,&b)&&b){gpBits(b,&h,0xFF000000);gpFree(b);}s->lpVtbl->Release(s);}
 if(!h)return 0;BITMAP i;GetObjectW(h,sizeof i,&i);lua_pushlightuserdata(L,h);lua_pushinteger(L,i.bmWidth);lua_pushinteger(L,i.bmHeight);return 3;}
static int l_blit(lua_State *L){static HDC src;if(!src)src=CreateCompatibleDC(0);HGDIOBJ o=SelectObject(src,lua_touserdata(L,1));int v[8];for(int i=0;i<8;i++)v[i]=luaL_checkint(L,i+2);SetStretchBltMode(mem,lua_toboolean(L,10)?HALFTONE:COLORONCOLOR);SetBrushOrgEx(mem,0,0,0);StretchBlt(mem,v[4],v[5],v[6],v[7],src,v[0],v[1],v[2],v[3],SRCCOPY);SelectObject(src,o);return 0;}

static int l_time(lua_State *L){static LARGE_INTEGER f;LARGE_INTEGER t;if(!f.QuadPart)QueryPerformanceFrequency(&f);QueryPerformanceCounter(&t);lua_pushnumber(L,(double)t.QuadPart/f.QuadPart);return 1;}
static int l_sleep(lua_State *L){Sleep((DWORD)(luaL_checknumber(L,1)*1000));return 0;}
static int l_url(lua_State *L){wchar_t *u=W(luaL_checkstring(L,1));ShellExecuteW(0,L"open",u,0,0,SW_SHOWNORMAL);free(u);return 0;}
static int l_paste(lua_State *L){if(!OpenClipboard(wnd))return 0;HANDLE h=GetClipboardData(CF_UNICODETEXT);wchar_t *p=h?GlobalLock(h):0;if(p){pushw(L,p);GlobalUnlock(h);}CloseClipboard();return p?1:0;}
static int l_copy(lua_State *L){wchar_t *s=W(luaL_checkstring(L,1));size_t n=(wcslen(s)+1)*2;HGLOBAL g=GlobalAlloc(GMEM_MOVEABLE,n);memcpy(GlobalLock(g),s,n);GlobalUnlock(g);free(s);if(OpenClipboard(wnd)){EmptyClipboard();SetClipboardData(CF_UNICODETEXT,g);CloseClipboard();}return 0;}
static int l_exe(lua_State *L){wchar_t b[1024];GetModuleFileNameW(0,b,1024);pushw(L,b);return 1;}
// mp3 to 16-bit samples, louder channel only, at most max samples
static int l_mp3(lua_State *L){size_t n;const uint8_t *d=(const uint8_t*)luaL_checklstring(L,1,&n);int max=luaL_checkint(L,2),got=0,hz=0;mp3dec_t *m=malloc(sizeof *m);mp3dec_init(m);short pcm[MINIMP3_MAX_SAMPLES_PER_FRAME],*o=malloc((size_t)max*2+4096);
 while(n>0&&got<max){mp3dec_frame_info_t i;int k=mp3dec_decode_frame(m,d,n>1<<20?1<<20:(int)n,pcm,&i);if(!i.frame_bytes)break;d+=i.frame_bytes;n-=i.frame_bytes;if(k&&i.channels>0){hz=i.hz;for(int j=0;j<k&&got<max;j++){short a=pcm[j*i.channels],b=pcm[j*i.channels+i.channels-1];o[got++]=abs(a)>abs(b)?a:b;}}}
 free(m);if(got)lua_pushlstring(L,(char*)o,(size_t)got*2);free(o);if(!got)return 0;lua_pushinteger(L,hz);return 2;}

static const luaL_Reg api[]={{"push",l_push},{"pop",l_pop},{"res",l_res},{"start",l_start},{"err",l_therr},{"join",l_join},{"open",l_open},{"show",l_show},{"poll",l_poll},{"flip",l_flip},{"info",l_info},{"move",l_move},{"min",l_min},{"key",l_key},{"rect",l_rect},{"clip",l_clip},{"font",l_font},{"free",l_free},{"size",l_size},{"text",l_text},{"image",l_image},{"blit",l_blit},{"time",l_time},{"sleep",l_sleep},{"url",l_url},{"paste",l_paste},{"copy",l_copy},{"exe",l_exe},{"mp3",l_mp3},{0,0}};
static void reg(lua_State *L){luaL_register(L,"host",api);lua_settop(L,0);}
static void fail(lua_State *L){const char *s=lua_tostring(L,-1);
#ifdef DEV
 fprintf(stderr,"%s\n",s?s:"error");
#else
 wchar_t *w=W(s?s:"error");MessageBoxW(0,w,L"SkinShare stopped",MB_ICONERROR);free(w);
#endif
}
int main(int c,char **v){SetDllDirectoryW(L"");SetDefaultDllDirectories(0x800);{PROCESS_MITIGATION_IMAGE_LOAD_POLICY q={0};q.NoRemoteImages=q.NoLowMandatoryLabelImages=q.PreferSystem32Images=1;SetProcessMitigationPolicy(ProcessImageLoadPolicy,&q,sizeof q);}SetProcessDPIAware();CoInitialize(0);
#ifdef DEV
 setvbuf(stdout,0,_IONBF,0);if(c>1&&v[1][0]!='-'){char b[700];snprintf(b,700,"SS_DIR=%s",v[1]);_putenv(b);}
#endif
 lua_State *L=state();lua_newtable(L);for(int i=1;i<c;i++){lua_pushstring(L,v[i]);lua_rawseti(L,-2,i);}lua_setglobal(L,"arg");if(run(L,"rt.lua",0)||run(L,"main.lua",0)||run(L,"loop.lua",0)){fail(L);ExitProcess(1);}ExitProcess(0);}
#ifndef DEV
int WINAPI WinMain(HINSTANCE a,HINSTANCE b,LPSTR d,int s){return main(__argc,__argv);}
#endif
