import sys,json; sys.path.insert(0,'/home/claude'); from pista import *
cfg=json.load(open('/home/claude/piste.json')); key=sys.argv[1]; t=cfg[key]
R=analizza('/home/claude/src/'+t['img'],par=t.get('par',{}))
applica_fix(R,t.get('fix',{}))
t['da']=trova(R,t['da']); t['a']=trova(R,t['a'])
P,pr=esporta(R,t,t.get('pit_val',90))
print(key,'settori',len(P['settori']),'caselle',len(P['caselle']),'problemi',len(pr))
for p in pr: print(' ',p)
for k in ('nome','luogo','giri','griglia','gioco'): P[k]=t.get(k)
json.dump(P,open(f'/home/claude/out_piste/{key}.json','w'))
z=[int(x) for x in sys.argv[2].split(',')] if len(sys.argv)>2 else None
disegna_finale(P,R,'/home/claude/vis/fin.jpg',zona=z,scala=float(sys.argv[3]) if len(sys.argv)>3 else 0.95)
