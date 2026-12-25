# Nhac nen va am thanh tu sang tac/tong hop cho game (python3 scripts/make-audio.py)
import os,wave,numpy as np
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','sounds');R=16000
rg=np.random.default_rng(2412)
def save(n,a,i):
    a=np.asarray(a);a=a/max(1,np.abs(a).max()/.92)
    w=wave.open(f'{D}/{n}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((a*32000).astype('<i2').tobytes());w.close()
    open(f'{D}/{n}.wav.meta','w').write(f'id: {i}\nkind: audio\nversion: 1\n')
T=lambda s:np.arange(int(s*R))/R
hz=lambda m:440*2**((m-69)/12)
def pluck(m,s,b=1.):   # dan day: hai hoa am tat nhanh
    t=T(s);f=hz(m);return sum(np.sin(2*np.pi*f*k*t+.3*k)*np.exp(-(3+2.6*k)*t)*b**(k-1)/k for k in range(1,6))*np.minimum(1,t*500)*np.minimum(1,(s-t)*60)
def flute(m,s):        # sao: rung nhe, hoi gio
    t=T(s);f=hz(m);v=2*np.pi*f*t+.9*np.minimum(1,t*3)*np.sin(2*np.pi*5.2*t)*f/520
    return (np.sin(v)+.22*np.sin(2*v)+.07*np.sin(3*v)+.03*rg.normal(size=t.size))*np.minimum(1,t*14)*np.minimum(1,(s-t)*12)
def bass(m,s):t=T(s);f=hz(m);return (np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t))*np.exp(-3.2*t)*np.minimum(1,t*200)*np.minimum(1,(s-t)*40)
def drum(f=62,s=.3):t=T(s);return np.sin(2*np.pi*(f*t+2.4*(1-np.exp(-32*t))))*np.exp(-11*t)
def stick(s=.07):t=T(s);return rg.normal(size=t.size)*np.exp(-75*t)*.5+np.sin(2*np.pi*1150*t)*np.exp(-60*t)*.4
def shaker(s=.06):t=T(s);n=rg.normal(size=t.size);return np.diff(n,prepend=0)*np.exp(-60*t)*.35
def gong(f,s):t=T(s);return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-d*t) for r,a,d in((1,1,1.6),(1.47,.6,2.2),(2.09,.45,3),(2.76,.3,4.2),(3.9,.16,6)))*np.minimum(1,t*90)
# moi bai: 12 o nhip, giai dieu sinh tu mot mo-tip rieng roi bien tau AABA' / nghi
def song(name,i,bpm,root,scale,roots,seed,lead,drive):
    r=np.random.default_rng(seed);b=60/bpm;N=12;L=int(N*4*b*R);m=np.zeros(L+R*4)
    def put(x,beat,v):j=int(beat*b*R);m[j:j+x.size]+=x*v
    P=lambda d:root+12*(d//len(scale))+scale[d%len(scale)]
    def motif():
        o=[];d=int(r.integers(4,8))
        for h in r.choice([0,1],size=8,p=[.3,.7]) if drive else r.choice([0,1],size=8,p=[.5,.5]):
            d=int(np.clip(d+r.choice([-2,-1,-1,1,1,2]),2,10));o.append(d if h else None)
        o[0]=o[0] or 5;return o
    A,B,C=motif(),motif(),motif();form=[A,B,A,C,A,B,C,A,B,C,A,B]
    for k in range(N):
        d0=roots[k%len(roots)];mo=form[k]
        for q in range(4 if drive else 2):put(bass(P(d0)-12,b*1.1),k*4+q*(1 if drive else 2),.4 if q%2==0 else .27)
        for q in range(8):   # dem rai
            put(pluck(P(d0+[0,2,4,2,5,4,2,4][q]),b*1.6,.6),k*4+q*.5,.11 if drive else .15)
        for q,d in enumerate(mo):
            if d is None:continue
            n=1
            while q+n<8 and mo[q+n] is None:n+=1
            dd=d+(1 if k>=8 and q>5 else 0)
            x=flute(P(dd)+12,min(n*.5,2)*b*.95) if (lead=='sao' or (lead=='ca hai' and k%4>1)) else pluck(P(dd)+12,b*1.5,.8)
            put(x,k*4+q*.5,.17 if x.size and lead!='dan' else .3)
        if drive:
            for q in range(4):put(drum(),k*4+q,.5 if q%2==0 else .22);put(stick(),k*4+q+.5,.2)
            for q in range(8):put(shaker(),k*4+q*.5,.3)
            if k%4==3:
                for q in (3,3.25,3.5,3.75):put(drum(95,.2),k*4+q,.34)
        else:
            put(drum(55,.4),k*4,.24);put(shaker(),k*4+2,.25)
        if k%4==0:put(gong(hz(root)/2,3),k*4,.12)
    m[:R*4]+=m[L:L+R*4];m=m[:L]
    save(name,np.tanh(m*1.15)*.82,i)
pen=[0,2,4,7,9];minor=[0,3,5,7,10]
song('nhac_nha','hsv10030',92,62,pen,[0,3,1,4],11,'sao',False)
song('nhac_v1','hsv10031',126,62,pen,[0,0,3,4],23,'ca hai',True)
song('nhac_v2','hsv10032',134,65,pen,[0,4,3,1],37,'dan',True)
song('nhac_v3','hsv10033',120,57,minor,[0,0,3,2],58,'sao',True)
# am thanh
t=T(1.6);save('chieng',gong(196,1.6)*.7+np.pad(pluck(74,.5)*.3,(3000,t.size-3000-int(.5*R))),'hsv10040')
t=T(.32);save('keo_day',(np.sin(2*np.pi*(95*t+160*t*t))*.5+rg.normal(size=t.size)*.08)*np.minimum(1,t*30)*np.exp(-5*t),'hsv10041')
t=T(.5);save('bang',sum(np.sin(2*np.pi*f*t)*np.exp(-d*t) for f,d in((1870,14),(2630,18),(3410,24)))*.25+rg.normal(size=t.size)*np.exp(-26*t)*.45,'hsv10042')
x=np.zeros(int(.6*R))
for k,m in enumerate((74,78,81,86)):y=pluck(m,.3);j=int(k*.07*R);x[j:j+y.size]+=y*.4
save('nang_cap',x,'hsv10043')
t=T(2.0);n=np.convolve(rg.normal(size=t.size+400),np.ones(60)/60,'same')[:t.size];f=np.minimum(1,np.minimum(t,2-t)*8);a=n*(.75+.25*np.sin(2*np.pi*4*t))
h=int(.1*R);a[:h]=a[:h]*np.linspace(0,1,h)+a[-h:]*np.linspace(1,0,h);save('lan',a[:-h]*3.2,'hsv10044')
