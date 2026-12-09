import sys,os
d=sys.argv[1];L=sorted(f for f in os.listdir(d) if f.endswith(('.lua','.png')) and (f!='test.lua' or os.getenv('FILM')))
for i,f in enumerate(L):print('static const unsigned char b%d[]={%s};'%(i,','.join(map(str,open(os.path.join(d,f),'rb').read()))))
print('static const struct{const char*name;const unsigned char*d;size_t n;}bundle[]={'+''.join('{"%s",b%d,sizeof b%d},'%(f,i,i) for i,f in enumerate(L))+'{0,0,0}};')
