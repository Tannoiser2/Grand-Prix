import sys,os,json; sys.path.insert(0,'/home/claude/dati')
from ricomponi import *
OUT='/home/claude/out_carte'; os.makedirs(OUT+'/gp',exist_ok=True); os.makedirs(OUT+'/ta',exist_ok=True)
G={g[0]:g for g in GP}
seq350=['Slingshot']*2+['Conservative']*6+['Clean Air']*4+['Chasing the Race']*5+['Oversteer']*3+['Understeer']*4+['Follow the Leader']*3+['Floor It']*3+['Late Brake']*5+['Set the Pace']*3+['Top Gear']*3+['Weaving']*3+['Overtake']*3+['Challenge']*3+['Flat Out']*5+['Power Line']*2+['Solid Line']*8+['Charge']*4
seq3=['Fast Pace']*3+['Out in Front']*4+['Slingshot']*2
assert len(seq350)==69, len(seq350)
carte={'gp_corsa':[],'gp_eventi':[],'ta_corsa':[],'ta_eventi':[]}
def fin(src,dst):
    Image.open(src).convert('RGB').resize((450,630),Image.LANCZOS).save(dst,'WEBP',quality=88)
k=0
for sheet,seq in (('350',seq350),('3',seq3)):
    for i,en in enumerate(seq):
        g=G[en]; tmp='/tmp/c.png'
        corsa(f'/home/claude/carte/gp/{sheet}_{i:02d}.png',tmp,g[1],g[4],g[7])
        nome=f'gp/c{k:02d}.webp'; fin(tmp,OUT+'/'+nome)
        carte['gp_corsa'].append(dict(id=k,en=en,nome=g[1],vel=g[2],box=g[3],mov=g[4],usura=g[5],spec=g[6],testo=g[7],img=nome)); k+=1
for i in range(32):
    n=9+i if i<24 else i-23; e=EV_GP[n]
    fas=FASCE.get(e[4]); testa=FASCE['meteo_testa'] if e[4]=='meteo' else None
    bt={-1:'TUTTE',-2:'NESSUNA'}.get(e[3],e[3])
    tmp='/tmp/e.png'
    evento(f'/home/claude/carte/gp/376_{i:02d}.png',tmp,e[1],e[5],fasce=fas,testa=testa,aderenza=e[4]=='aderenza',boxtxt=bt,bx1=560 if e[2] in ('nera','neroarancio') else 610,unione=e[4] in ('sosp_diff',))
    nome=f'gp/e{n:02d}.webp'; fin(tmp,OUT+'/'+nome)
    testo=e[5] if not fas else (FASCE.get('meteo_testa','')+'\n' if e[4]=='meteo' else '')+'Gomme rosse: '+fas[0]+'\nGomme bianche: '+fas[1]+'\nGomme blu: '+fas[2]
    carte['gp_eventi'].append(dict(id=n,en=e[0],nome=e[1],bandiera=e[2],box=e[3],eff=e[4],testo=testo,img=nome))
barre=json.load(open('/home/claude/carte/ta_barre.json'))
def tanum(sheet,i):
    if sheet=='30': return 28+i if i<=41 else i-41
    return 74+i if i<=10 else 70+(i-11)
for sheet,cnt in (('30',69),('31',15)):
    for i in range(cnt):
        n=tanum(sheet,i)
        t=[x for x in TA if x[0][0]<=n<=x[0][1]][0]
        tmp='/tmp/c.png'
        corsa(f'/home/claude/carte/ta/{sheet}_{i:02d}.png',tmp,t[2],t[5],t[8],ta=True)
        nome=f'ta/c{n:02d}.webp'; fin(tmp,OUT+'/'+nome)
        carte['ta_corsa'].append(dict(id=n,en=t[1],nome=t[2],vel=t[3],box=t[4],mov=t[5],usura=t[6],spec=t[7],testo=t[8],barra=barre[str(n)],img=nome))
carte['ta_corsa'].sort(key=lambda c:c['id'])
for i,e in enumerate(EV_TA):
    tmp='/tmp/e.png'
    evento(f'/home/claude/carte/ta/21_{i:02d}.png',tmp,e[1],e[4],ta=True,bx1=610,unione=e[3] in ('muro','cambio_rotto'))
    nome=f'ta/e{i:02d}.webp'; fin(tmp,OUT+'/'+nome)
    carte['ta_eventi'].append(dict(id=i,en=e[0],nome=e[1],bandiera=e[2],eff=e[3],testo=e[4],img=nome))
json.dump(carte,open(OUT+'/carte.json','w'),ensure_ascii=False,indent=1)
print({k:len(v) for k,v in carte.items()})
