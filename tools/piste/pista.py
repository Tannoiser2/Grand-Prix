# Ricostruisce la rete delle caselle di una pista dall'immagine.
import cv2,numpy as np,sys,json,collections
def analizza(p, sc=0.5, verso='cw', par=None, nome='pista', out_dbg=None):
    par=par or {}
    im0=cv2.imread(p); H0,W0=im0.shape[:2]; sc=par.get('sc',sc)
    im=cv2.resize(im0,None,fx=sc,fy=sc,interpolation=cv2.INTER_AREA)
    hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); h,s,v=cv2.split(hsv)
    g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY)
    k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(par.get('kt',9),)*2)
    th=cv2.morphologyEx(g,cv2.MORPH_TOPHAT,k)
    line=((th>par.get('tht',35))&(s<par.get('lsat',70))).astype(np.uint8)
    nl,ll,sl,_=cv2.connectedComponentsWithStats(line,connectivity=8)
    big=np.zeros(nl,bool); big[1:]=(np.maximum(sl[1:,2],sl[1:,3])>par.get('lmin',40))
    line=big[ll].astype(np.uint8)
    line=cv2.dilate(line,np.ones((par.get('dil',3),)*2,np.uint8))
    R_line=line
    asph=(((s<par.get('asat',55))|(v<70))&(v<par.get('vmax',190))).astype(np.uint8)
    if par.get('terra'):
        asph=((h>=par.get('h0',4))&(h<=par.get('h1',22))&(s>50)&(v>50)&(v<225)).astype(np.uint8)
    asph=cv2.morphologyEx(asph,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
    for (x0,y0,x1,y1) in par.get('tagli',[]):
        cv2.line(line,(int(x0*im.shape[1]),int(y0*im.shape[0])),(int(x1*im.shape[1]),int(y1*im.shape[0])),1,3)
    cand=asph.copy(); cand[line>0]=0
    R_cand=cand
    if 'maschera' in par:
        for (x0,y0,x1,y1) in par['maschera']:  # zone da escludere (coord. normalizzate)
            cand[int(y0*im.shape[0]):int(y1*im.shape[0]),int(x0*im.shape[1]):int(x1*im.shape[1])]=0
    n,lab,st,cen=cv2.connectedComponentsWithStats(cand,connectivity=4)
    A=st[:,4]
    amin,amax=par.get('amin',1500),par.get('amax',20000)
    cells=[]
    for i in range(1,n):
        if A[i]<300 or A[i]>amax*1.2 or st[i,2]>par.get('dmax',260) or st[i,3]>par.get('dmax',260): continue
        m=(lab[st[i,1]:st[i,1]+st[i,3],st[i,0]:st[i,0]+st[i,2]]==i).astype(np.uint8)
        cs,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
        c=max(cs,key=cv2.contourArea)
        hull=cv2.convexHull(c); sol=cv2.contourArea(c)/max(1,cv2.contourArea(hull))
        ca=cv2.contourArea(c)
        if sol<par.get('sol',0.80) or not(amin<ca<amax): continue
        c=c+np.array([st[i,0],st[i,1]])
        cells.append(dict(lab=i,area=int(A[i]),c=c,cx=float(cen[i][0]),cy=float(cen[i][1]),
            val=float(v[lab==i].mean()), sat=float(s[lab==i].mean())))
    # adiacenze: dilatazione
    idx={c['lab']:j for j,c in enumerate(cells)}
    keepm=np.zeros(lab.shape,np.int32)
    for j,c in enumerate(cells): keepm[lab==c['lab']]=j+1
    d=par.get('gap',5)
    adj=collections.Counter()
    # due celle adiacenti: pixel a distanza <= d in orizzontale/verticale
    for dy,dx in [(0,dd) for dd in range(1,d+1)]+[(dd,0) for dd in range(1,d+1)]+[(dd,dd) for dd in range(1,d)]+[(dd,-dd) for dd in range(1,d)]:
        a=keepm[max(0,-dy):keepm.shape[0]-max(0,dy), max(0,-dx):keepm.shape[1]-max(0,dx)]
        b=keepm[max(0,dy):, max(0,dx):][:a.shape[0],:a.shape[1]]
        mm=(a>0)&(b>0)&(a!=b)
        for x,y in zip(a[mm],b[mm]):
            adj[(min(x,y)-1,max(x,y)-1)]+=1
    adj={k:v for k,v in adj.items() if v>=par.get('minb',40)}
    # componente connessa principale
    G=collections.defaultdict(set)
    for (a,b) in adj: G[a].add(b); G[b].add(a)
    seen=set(); comps=[]
    for j in range(len(cells)):
        if j in seen or j not in G: continue
        q=[j]; seen.add(j); cc=[]
        while q:
            x=q.pop(); cc.append(x)
            for y in G[x]:
                if y not in seen: seen.add(y); q.append(y)
        comps.append(cc)
    main=[x for cc in comps if len(cc)>=par.get('mincomp',6) for x in cc]; mainset=set(main)
    # direzione trasversale: struttura del gradiente della distanza dal bordo pista
    track=(keepm>0).astype(np.uint8)
    track=cv2.morphologyEx(track,cv2.MORPH_CLOSE,np.ones((2*d+1,2*d+1),np.uint8))
    dt=cv2.distanceTransform(track,cv2.DIST_L2,5)
    gx=cv2.Sobel(dt,cv2.CV_32F,1,0,ksize=5); gy=cv2.Sobel(dt,cv2.CV_32F,0,1,ksize=5)
    R=par.get('rag',60)
    for j in main:
        c=cells[j]; x,y=int(c['cx']),int(c['cy'])
        sl=(slice(max(0,y-R),y+R),slice(max(0,x-R),x+R))
        X=gx[sl].ravel(); Y=gy[sl].ravel(); M=track[sl].ravel()>0
        T=np.array([[np.sum(X[M]*X[M]),np.sum(X[M]*Y[M])],[np.sum(X[M]*Y[M]),np.sum(Y[M]*Y[M])]])
        w,V=np.linalg.eigh(T); across=V[:,1]; c['across']=across; c['tan']=np.array([-across[1],across[0]])
    lat=collections.defaultdict(set); fwd=collections.defaultdict(set)
    for (a,b) in adj:
        if a not in mainset or b not in mainset: continue
        va=np.array([cells[b]['cx']-cells[a]['cx'],cells[b]['cy']-cells[a]['cy']])
        t=(cells[a]['tan']+np.sign(cells[a]['tan']@cells[b]['tan'])*cells[b]['tan']); t/=np.linalg.norm(t)+1e-9
        vn=va/(np.linalg.norm(va)+1e-9)
        if abs(vn@t) > par.get('soglia_lat',0.6): fwd[a].add(b); fwd[b].add(a)
        else: lat[a].add(b); lat[b].add(a)
    # settori = componenti laterali
    seen=set(); sectors=[]
    for j in main:
        if j in seen: continue
        q=[j]; seen.add(j); cc=[]
        while q:
            x=q.pop(); cc.append(x)
            for y in lat[x]:
                if y not in seen: seen.add(y); q.append(y)
        sectors.append(cc)
    sec_of={}
    for si,cc in enumerate(sectors):
        for x in cc: sec_of[x]=si
    return dict(cand=cand,lab=lab,st=st,im=im,cells=cells,main=main,lat=lat,fwd=fwd,sectors=sectors,sec_of=sec_of,adj=adj,shape=im.shape,W0=W0,H0=H0,sc=sc)

def disegna(R,path,extra=None):
    im=(R['im']*0.55).astype(np.uint8)
    cells=R['cells']
    rng=np.random.default_rng(3)
    for si,cc in enumerate(R['sectors']):
        col=tuple(int(x) for x in rng.integers(70,255,3))
        for j in cc: cv2.drawContours(im,[cells[j]['c']],-1,col,-1 if len(cc)>1 else 2)
    for a in R['fwd']:
        for b in R['fwd'][a]:
            if a<b: cv2.line(im,(int(cells[a]['cx']),int(cells[a]['cy'])),(int(cells[b]['cx']),int(cells[b]['cy'])),(0,0,255),2)
    for a in R['lat']:
        for b in R['lat'][a]:
            if a<b: cv2.line(im,(int(cells[a]['cx']),int(cells[a]['cy'])),(int(cells[b]['cx']),int(cells[b]['cy'])),(255,255,255),1)
    if extra: extra(im)
    cv2.imwrite(path,im)

def trova(R,p):
    if not isinstance(p,(list,tuple)): return int(p)
    H,W=R['shape'][:2]; x,y=p[0]*W,p[1]*H
    for j,c in enumerate(R['cells']):
        if cv2.pointPolygonTest(c['c'],(float(x),float(y)),False)>=0: return j
    d=[((c['cx']-x)**2+(c['cy']-y)**2,j) for j,c in enumerate(R['cells'])]
    m=min(d)
    if m[0]<30*30: return m[1]
    raise Exception(('nessuna casella in',p))

def applica_fix(R, fix):
    cells=R['cells']; lat=R['lat']; fwd=R['fwd']
    fix=dict(fix)
    if 'togli_poli' in fix:
        H,W=R['shape'][:2]; extra=[]
        for poly in fix.pop('togli_poli'):
            pp=np.array([[x*W,y*H] for x,y in poly],np.float32)
            for j in R['main']:
                if cv2.pointPolygonTest(pp,(float(cells[j]['cx']),float(cells[j]['cy'])),False)>=0: extra.append(j)
        fix['togli']=list(fix.get('togli',[]))+extra
    fix={k:([[trova(R,a),trova(R,b)] for a,b in v] if k!='togli' else [trova(R,a) for a in v]) for k,v in fix.items()}
    for a,b in fix.get('lat',[]):
        fwd[a].discard(b); fwd[b].discard(a); lat[a].add(b); lat[b].add(a)
    for a,b in fix.get('fwd',[]):
        R['adj'][(min(a,b),max(a,b))]=9999
        lat[a].discard(b); lat[b].discard(a); fwd[a].add(b); fwd[b].add(a)
    for a,b in fix.get('stacca',[]):
        R['adj'].pop((min(a,b),max(a,b)),None)
        for G in (lat,fwd): G[a].discard(b); G[b].discard(a)
    for x in fix.get('togli',[]):
        for G in (lat,fwd):
            for y in list(G[x]): G[y].discard(x)
            G[x]=set()
        if x in R['main']: R['main'].remove(x)
    # ricalcola settori
    main=R['main']; seen=set(); sectors=[]
    for j in main:
        if j in seen: continue
        q=[j]; seen.add(j); cc=[]
        while q:
            x=q.pop(); cc.append(x)
            for y in lat[x]:
                if y not in seen and y in main: seen.add(y); q.append(y)
        sectors.append(cc)
    R['sectors']=sectors; R['sec_of']={x:si for si,cc in enumerate(sectors) for x in cc}

def ordina(R, verso):
    """ordina i settori lungo il giro. verso: 'cw' o 'ccw' (in coordinate immagine, y verso il basso)."""
    cells=R['cells']; S=R['sectors']; so=R['sec_of']
    SG=collections.defaultdict(set)
    for a in R['fwd']:
        for b in R['fwd'][a]:
            if so.get(a) is not None and so.get(b) is not None and so[a]!=so[b]: SG[so[a]].add(so[b])
    bad=[ (si,sorted(SG[si])) for si in range(len(S)) if len(SG[si])!=2]
    if bad: return None,bad
    order=[0]; prev=None; cur=0
    while True:
        nx=[x for x in SG[cur] if x!=prev]
        if len(nx)<1: break
        n=nx[0]
        if n==0: break
        if n in order: return None,[('ciclo',n)]
        order.append(n); prev,cur=cur,n
    if len(order)!=len(S): return None,[('lunghezza',len(order),len(S))]
    P=np.array([[np.mean([cells[j]['cx'] for j in S[s]]),np.mean([cells[j]['cy'] for j in S[s]])] for s in order])
    area=0.5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1])  # >0 = orario a schermo (y in giu)
    if (area>0)!=(verso=='cw'): order=[order[0]]+order[1:][::-1]
    return order,None

def corsie(R, order, pit_val):
    """dentro ogni settore ordina le caselle dall'interno (pit) all'esterno"""
    cells=R['cells']; S=R['sectors']; lat=R['lat']
    out=[]
    for k,s in enumerate(order):
        cc=S[s]
        # catena: estremi = celle con <=1 vicino laterale nel settore
        ends=[x for x in cc if len([y for y in lat[x] if y in cc])<=1]
        if len(cc)==1: chain=cc
        else:
            if len(ends)!=2: chain=None
            else:
                chain=[ends[0]]; 
                while len(chain)<len(cc):
                    nx=[y for y in lat[chain[-1]] if y in cc and y not in chain]
                    if not nx: break
                    chain.append(nx[0])
                if len(chain)!=len(cc): chain=None
        if chain is None: out.append((k,s,None)); continue
        # l'interno: lato con la cella pit (più chiara) o, senza pit, lato verso il centro di curvatura (dopo)
        if cells[chain[-1]]['val']>pit_val and cells[chain[0]]['val']<=pit_val: chain=chain[::-1]
        elif not (cells[chain[0]]['val']>pit_val) and out and out[-1][2] and len(chain)>1:
            prev=out[-1][2]; pos={x:i/(max(1,len(prev)-1)) for i,x in enumerate(prev)}
            sc_=0
            for i,x in enumerate(chain):
                for y in R['fwd'][x]:
                    if y in pos: sc_+=(i/(len(chain)-1)-0.5)*(pos[y]-0.5)
            if sc_<0: chain=chain[::-1]
        out.append((k,s,chain))
    return out

def disegna_id(R,path,zona=None,scala=1.0):
    im=(R['im']*0.6).astype(np.uint8); cells=R['cells']
    rng=np.random.default_rng(3)
    for si,cc in enumerate(R['sectors']):
        col=tuple(int(x) for x in rng.integers(70,255,3))
        for j in cc: cv2.drawContours(im,[cells[j]['c']],-1,col,-1)
    for G,colr in ((R['fwd'],(0,0,255)),(R['lat'],(255,255,255))):
        for a in G:
            for b in G[a]:
                if a<b: cv2.line(im,(int(cells[a]['cx']),int(cells[a]['cy'])),(int(cells[b]['cx']),int(cells[b]['cy'])),colr,1)
    for j in R['main']:
        c=cells[j]; cv2.putText(im,str(j),(int(c['cx'])-12,int(c['cy'])+5),cv2.FONT_HERSHEY_SIMPLEX,0.45,(0,0,0),3)
        cv2.putText(im,str(j),(int(c['cx'])-12,int(c['cy'])+5),cv2.FONT_HERSHEY_SIMPLEX,0.45,(255,255,255),1)
    if zona:
        x0,y0,x1,y1=zona; im=im[y0:y1,x0:x1]
    if scala!=1: im=cv2.resize(im,None,fx=scala,fy=scala)
    cv2.imwrite(path,im)

def pit_giallo(R, soglia=30):
    im=R['im']; hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
    y=((hsv[...,0]>12)&(hsv[...,0]<40)&(hsv[...,1]>80)&(hsv[...,2]>90)).astype(np.uint8)
    cells=R['cells']; lat=R['lat']
    for j in R['main']:
        m=np.zeros(y.shape,np.uint8); cv2.drawContours(m,[cells[j]['c']],-1,1,9)
        cells[j]['giallo']=int((m&y).sum())
    for cc in R['sectors']:
        ends=[x for x in cc if len([z for z in lat[x] if z in cc])<=1] if len(cc)>1 else []
        for x in cc: cells[x]['val']=50
        if len(ends)==2:
            a,b=ends
            ga,gb=cells[a]['giallo'],cells[b]['giallo']
            if max(ga,gb)>soglia and max(ga,gb)>2*min(ga,gb)+10:
                cells[a if ga>gb else b]['val']=200

def esporta(R, t, pit_val=90):
    cells=R['cells']; S=R['sectors']; so=R['sec_of']
    if t.get('pit')=='giallo': pit_giallo(R, t.get('soglia_giallo',30))
    if t.get('pit')=='interna':
        # la banchina è la corsia più interna di ogni settore (la più vicina al centro della pista)
        cx=np.mean([cells[j]['cx'] for j in R['main']]); cy=np.mean([cells[j]['cy'] for j in R['main']])
        for cc in S:
            for x in cc: cells[x]['val']=50
            ends=[x for x in cc if len([z for z in R['lat'][x] if z in cc])<=1] if len(cc)>1 else []
            if len(ends)==2:
                d=lambda x:(cells[x]['cx']-cx)**2+(cells[x]['cy']-cy)**2
                cells[min(ends,key=d)]['val']=200
    pits=set(j for j in R['main'] if cells[j]['val']>pit_val)
    # la corsia dei box: due vicini box per casella box (i più "attaccati")
    PG={}
    for j in pits:
        nb=[(R['adj'].get((min(j,y),max(j,y)),0),y) for y in pits if y!=j and (min(j,y),max(j,y)) in R['adj'] and so.get(y)!=so.get(j)]
        PG[j]=[y for _,y in sorted(nb,reverse=True)[:2]]
    for j in pits:
        for y in list(R['fwd'][j]):
            if y in pits and y not in PG[j] and j not in PG.get(y,[]): R['fwd'][j].discard(y); R['fwd'][y].discard(j)
        for y in PG[j]:
            if j in PG[y]:
                R['lat'][j].discard(y); R['lat'][y].discard(j); R['fwd'][j].add(y); R['fwd'][y].add(j)
    SG=collections.defaultdict(set)
    for a in R['fwd']:
        for b in R['fwd'][a]:
            if a in so and b in so and so[a]!=so[b]: SG[so[a]].add(so[b])
    C=[(np.mean([cells[j]['cx'] for j in S[k]]),np.mean([cells[j]['cy'] for j in S[k]])) for k in range(len(S))]
    dist=lambda a,b: (C[a][0]-C[b][0])**2+(C[a][1]-C[b][1])**2
    sa,sb=so[t['da']],so[t['a']]
    o=[sa,sb]; vis={sa,sb}
    while True:
        cand=[x for x in SG[o[-1]] if x not in vis]
        if not cand: break
        x=min(cand,key=lambda x:dist(o[-1],x)); o.append(x); vis.add(x)
    if len(o)!=len(S) or sa not in SG[o[-1]]:
        raise Exception(('ordine',len(o),len(S),'mancano',[[int(j) for j in S[k]] for k in range(len(S)) if k not in vis][:8],'ultimo',[int(j) for j in S[o[-1]]]))
    ib=1
    o=o[ib:]+o[:ib]   # settore 0 = primo dopo il traguardo
    ch=corsie(R,o,pit_val)
    W,H=R['shape'][1],R['shape'][0]
    caselle=[]; settori=[]; idmap={}; probl=[]
    for k,s,chain in ch:
        if chain is None: probl.append(('catena',k,[int(x) for x in S[s]])); chain=S[s]
        row=[]
        off=0 if cells[chain[0]]['val']>pit_val else 1
        for ln0,j in enumerate(chain):
            ln=ln0+off
            idmap[j]=len(caselle)
            c=cells[j]
            poly=cv2.approxPolyDP(c['c'],2.5,True).reshape(-1,2)
            caselle.append(dict(s=k,l=ln,pit=bool(cells[j]['val']>pit_val),x=round(c['cx']/W,5),y=round(c['cy']/H,5),
               poly=[[round(px/W,4),round(py/H,4)] for px,py in poly],src=int(j)))
            row.append(len(caselle)-1)
        settori.append(row)
    n=len(settori)
    avanti=[[] for _ in caselle]
    for a in R['fwd']:
        for b in R['fwd'][a]:
            if a in idmap and b in idmap:
                A,B=idmap[a],idmap[b]
                if (caselle[A]['s']+1)%n==caselle[B]['s']: avanti[A].append(B)
                elif (caselle[B]['s']-caselle[A]['s'])%n in (2,3): avanti[A].append(B)
    for i,c in enumerate(caselle):
        av=[b for b in set(avanti[i]) if caselle[b]['pit']==c['pit']]
        nxt=settori[(c['s']+1)%n]; cur=settori[c['s']]
        if c['pit']:
            pn=[b for b in nxt if caselle[b]['pit']]
            if not pn: pn=[b for b in settori[(c['s']+2)%n] if caselle[b]['pit']]
            av=pn[:1]
        elif len(nxt)==len(cur) and caselle[nxt[0]]['pit']==caselle[cur[0]]['pit']:
            av=[b for b in nxt if caselle[b]['l']==c['l']] or av
        else:
            ntc=len([b for b in cur if not caselle[b]['pit']]); ntn=len([b for b in nxt if not caselle[b]['pit']])
            if ntc>1 and ntn>1:
                av=[b for b in av if abs(caselle[b]['l']-c['l'])<=1 or caselle[b]['s']!=(c['s']+1)%n]
        avanti[i]=av
    # rimedi: chi non ha avanti va verso la casella più vicina del settore dopo; chi non ha ingressi riceve dal più vicino prima
    d2=lambda a,b:(caselle[a]['x']-caselle[b]['x'])**2*W*W+(caselle[a]['y']-caselle[b]['y'])**2*H*H
    for i,c in enumerate(caselle):
        if c['pit'] or avanti[i]: continue
        nxt=[b for b in settori[(c['s']+1)%n] if not caselle[b]['pit']]
        if nxt: avanti[i]=[min(nxt,key=lambda b:d2(i,b))]
    for k in range(n):
        for b in settori[(k+1)%n]:
            if caselle[b]['pit']: continue
            if not any(b in avanti[a] for a in settori[k]) and not any(b in avanti[a] for a in settori[(k-1)%n]):
                prv=[a for a in settori[k] if not caselle[a]['pit']]
                if prv: avanti[min(prv,key=lambda a:d2(a,b))].append(b)
    # ogni casella non pit del settore dopo deve avere almeno un ingresso
    for k in range(n):
        nxt=settori[(k+1)%n]
        for b in nxt:
            if caselle[b]['pit']: continue
            if not any(b in avanti[a] for a in settori[k]) and not any(b in avanti[a] for a in settori[(k-1)%n]):
                probl.append(('senza_ingresso',caselle[b]['src'],k+1,caselle[b]['l']))
    for i,c in enumerate(caselle):
        c['av']=sorted(set(avanti[i]))
        if not c['av']: probl.append(('senza_avanti',c['src'],c['s'],c['l']))
        # angolo: verso le caselle avanti
        if c['av']:
            dx=np.mean([caselle[b]['x'] for b in c['av']])-c['x']; dy=np.mean([caselle[b]['y'] for b in c['av']])-c['y']
            c['ang']=round(float(np.degrees(np.arctan2(dy*H,dx*W))),1)
    for i,c in enumerate(caselle):
        if 'ang' not in c: c['ang']=0
    return dict(settori=settori,caselle=caselle,aspetto=W/H),probl

def disegna_finale(P,R,path,zona=None,scala=1.0):
    im=(R['im']*0.6).astype(np.uint8); W,H=R['shape'][1],R['shape'][0]
    cs=P['caselle']
    for i,c in enumerate(cs):
        pts=(np.array(c['poly'])*[W,H]).astype(np.int32)
        col=(140,140,140) if c['pit'] else [(60,60,220),(60,200,60),(220,120,40),(200,60,200),(40,200,220),(220,220,60)][c['l']%6]
        cv2.polylines(im,[pts],True,col,2)
        for b in c['av']:
            p0=(int(c['x']*W),int(c['y']*H)); p1=(int(cs[b]['x']*W),int(cs[b]['y']*H))
            cv2.arrowedLine(im,p0,(int(p0[0]*.35+p1[0]*.65),int(p0[1]*.35+p1[1]*.65)),(0,0,255),1,tipLength=0.3)
        if c['l']==0 or c['l']==1:
            cv2.putText(im,f"{c['s']}",(int(c['x']*W)-8,int(c['y']*H)+5),cv2.FONT_HERSHEY_SIMPLEX,0.4,(255,255,255),1)
    if zona: x0,y0,x1,y1=zona; im=im[y0:y1,x0:x1]
    if scala!=1: im=cv2.resize(im,None,fx=scala,fy=scala)
    cv2.imwrite(path,im)
