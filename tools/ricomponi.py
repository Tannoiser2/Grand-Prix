# Ricompone le carte in italiano sulla grafica originale.
import sys,os,glob,json
sys.path.insert(0,'/home/claude/dati')
from fa_carte import *
import numpy as np, cv2, pytesseract
from PIL import Image, ImageDraw, ImageFont
F='/home/claude/font/'
FT=F+'pk_expo-google-fonts-barlow-condensed-0.4.1/600SemiBold_Italic/BarlowCondensed_600SemiBold_Italic.ttf'
FL=F+'pk_expo-google-fonts-barlow-condensed-0.4.1/600SemiBold/BarlowCondensed_600SemiBold.ttf'
FB=F+'pk_expo-google-fonts-titillium-web-0.4.1/400Regular/TitilliumWeb_400Regular.ttf'
FBB=F+'pk_expo-google-fonts-barlow-condensed-0.4.1/500Medium/BarlowCondensed_500Medium.ttf'
def font(p,s): return ImageFont.truetype(p,s)

def righe_ocr(im):
    d=pytesseract.image_to_data(im,output_type=pytesseract.Output.DICT)
    L={}
    for i,w in enumerate(d['text']):
        if w.strip() and int(float(d['conf'][i]))>20:
            k=(d['block_num'][i],d['par_num'][i],d['line_num'][i])
            L.setdefault(k,[]).append((d['left'][i],d['top'][i],d['left'][i]+d['width'][i],d['top'][i]+d['height'][i],w))
    out=[]
    for v in L.values():
        out.append((min(a[0] for a in v),min(a[1] for a in v),max(a[2] for a in v),max(a[3] for a in v),' '.join(a[4] for a in v)))
    return sorted(out,key=lambda r:r[1])

def a_capo(dr,testo,f,w):
    righe=[]
    for par in testo.split('\n'):
        parole=par.split(); cur=''
        for p in parole:
            t=(cur+' '+p).strip()
            if dr.textlength(t,font=f)<=w: cur=t
            else:
                if cur: righe.append(cur)
                cur=p
        righe.append(cur); righe.append('§')
    return righe[:-1]

def scrivi_blocco(dr,testo,box,fpath,maxs,mins=16,col=(35,31,32),centro=False,interl=1.12):
    x0,y0,x1,y1=box
    for s in range(maxs,mins-1,-1):
        f=font(fpath,s)
        R=a_capo(dr,testo,f,x1-x0)
        h=sum((s*0.5 if r=='§' else s*interl) for r in R)
        if h<=y1-y0: break
    y=y0
    for r in R:
        if r=='§': y+=s*0.5; continue
        tw=dr.textlength(r,font=f)
        x=x0+((x1-x0-tw)/2 if centro else 0)
        dr.text((x,y),r,font=f,fill=col)
        y+=s*interl
    return s

def sfondo(a,box):
    x0,y0,x1,y1=[int(v) for v in box]
    bordo=np.concatenate([a[max(0,y0-3),x0:x1],a[min(a.shape[0]-1,y1+3),x0:x1],a[y0:y1,max(0,x0-3)],a[y0:y1,min(a.shape[1]-1,x1+3)]])
    return tuple(int(v) for v in np.median(bordo,0))

def cancella_titolo(a,box):
    """toglie il testo dal nastro del titolo (inpainting) e restituisce il colore del testo"""
    x0,y0,x1,y1=box
    reg=a[y0:y1,x0:x1].astype(int)
    lum=reg.mean(2)
    hsv=cv2.cvtColor(a[y0:y1,x0:x1],cv2.COLOR_RGB2HSV); sat=hsv[...,1]
    bg=np.median(reg.reshape(-1,3),0); bl=bg.mean()
    nd=(lum<75).sum(); nb=((lum>215)&(sat<50)).sum()
    if bl>215: nb=0
    if bl<75: nd=0
    if nd>nb: m=(lum<min(bl-60,110)); col=(25,25,25)
    else: m=(lum>max(bl+50,190))&(sat<70); col=(255,255,255)
    mask=np.zeros(a.shape[:2],np.uint8); mask[y0:y1,x0:x1]=m.astype(np.uint8)*255
    mask=cv2.dilate(mask,np.ones((5,5),np.uint8))
    a[:]=cv2.inpaint(a,mask,5,cv2.INPAINT_TELEA)
    if bl>200:
        # nastro bianco: niente aloni del testo inglese, lo ripulisco a tinta unita
        ix0,iy0,ix1,iy1=x0+10,y0+8,x1-10,y1-8
        sub=a[iy0:iy1,ix0:ix1]
        sub[sub.min(2)<253]=255
    ys,xs=np.where(m)
    return col,(x0+xs.min() if len(xs) else x0, y0+ys.min() if len(ys) else y0, x0+xs.max() if len(xs) else x1, y0+ys.max() if len(ys) else y1)

def titolo(dr,testo,area,col,hmax):
    x0,y0,x1,y1=area
    for s in range(hmax,20,-1):
        f=font(FT,s)
        if dr.textlength(testo.upper(),font=f)<=x1-x0: break
    tw=dr.textlength(testo.upper(),font=f)
    cx=(x0+x1)/2
    bb=dr.textbbox((0,0),testo.upper(),font=f)
    dr.text((cx-tw/2,(y0+y1)/2-(bb[1]+bb[3])/2),testo.upper(),font=f,fill=col)

def trova_nastro(a):
    z=a[0:170,225:745].astype(int)
    m=(np.abs(z-np.array([233,228,220])).sum(2)>30).astype(np.uint8)
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8))
    n,l,st,_=cv2.connectedComponentsWithStats(m)
    best=max(range(1,n),key=lambda i:st[i,2]*(st[i,2]>250)*(st[i,3]<140))
    x,y,w,h=st[best][:4]
    return (225+x,y,225+x+w,y+h)

def corsa(src,dst,it,mov,testo,ta=False):
    im=Image.open(src).convert('RGB'); a=np.array(im)
    W,H=im.size
    # nastro del titolo: zona fissa
    band=(150,52,695,162)
    col,bb=cancella_titolo(a,(band[0]+8,band[1]+6,band[2]-8,band[3]-5))
    im=Image.fromarray(a); dr=ImageDraw.Draw(im)
    titolo(dr,it,(band[0]+14,band[1]+4,band[2]-14,band[3]-2),col,60)
    # etichetta del movimento e testo
    R=righe_ocr(Image.fromarray(np.array(Image.open(src).convert('RGB'))))
    lab=[r for r in R if 'Movement' in r[4]]
    ly=lab[0][1] if lab else 488
    corpo=[r for r in R if r[1]>ly+20 and r[3]<(950 if ta else 1030)]
    fondo=(233,228,220) if not ta else sfondo(a,(60,ly-10,690,ly-4))
    fondo=sfondo(np.array(im),(60,ly-12,690,ly-6))
    y1=max([r[3] for r in corpo]+[ly+40])+8
    dr.rectangle((40,ly-6,710,y1),fill=fondo)
    f=font(FL,40); t=MOV[mov]; tw=dr.textlength(t,font=f)
    dr.text(((W-tw)/2,ly-6),t,font=f,fill=(35,31,32))
    if testo:
        scrivi_blocco(dr,testo,(62,ly+50,690,(940 if ta else 1020)),FB,33,18)
    im.save(dst)

def cancella_titolo_ev(a,box,unione=False):
    x0,y0,x1,y1=box
    reg=a[y0:y1,x0:x1].astype(int)
    hsv=cv2.cvtColor(a[y0:y1,x0:x1],cv2.COLOR_RGB2HSV)
    lum=reg.mean(2); sat=hsv[...,1]
    bg=np.median(reg.reshape(-1,3),0); bl=bg.mean()
    cb=a[1040,375].astype(int)
    lontano=np.abs(reg-cb).sum(2)>45
    nd=((lum<75)&lontano).sum(); nb=((lum>215)&(sat<50)&lontano).sum()
    hh=reg.shape[0]; cx0=max(0,130-x0); cx1=min(reg.shape[1],470-x0)
    sl=(slice(int(hh*0.3),int(hh*0.8)),slice(cx0,cx1))
    nd2=((lum<80)&lontano)[sl].sum(); nb2=((lum>190)&(sat<80)&lontano)[sl].sum()/1.5
    scuro = True if bl>200 else (False if bl<100 else nd2>nb2)
    if scuro: m=(lum<min(bl-60,110))&((sat<120)|(lum<60)); col=(30,30,30)
    else: m=(lum>max(bl+40,175))&(sat<90)&lontano; col=(255,255,255)
    if unione:
        # nastro a tinta unita: lo ridipingo del suo colore
        yy=np.arange(y0,y1); band_rows=[y for y in yy if np.abs(a[y,300].astype(int)-np.array(cb)).sum()>45]
        ya,yb=min(band_rows)+4,max(band_rows)-4
        c=np.median(a[ya:yb,140:470].reshape(-1,3),0).astype(np.uint8)
        a[ya:yb,118:560]=c
        z=a[ya:yb,560:650].astype(int); zl=z.mean(2); zs=cv2.cvtColor(a[ya:yb,560:650],cv2.COLOR_RGB2HSV)[...,1]
        mm=((zl>150)&(zs<110))|((zl<70)&(zs<120)); mm=cv2.dilate(mm.astype(np.uint8),np.ones((3,3),np.uint8))>0
        mk=np.zeros(a.shape[:2],np.uint8); mk[ya:yb,560:650]=mm.astype(np.uint8)*255
        mk=cv2.dilate(mk,np.ones((5,5),np.uint8)); a[:]=cv2.inpaint(a,mk,5,cv2.INPAINT_TELEA)
        return (255,255,255),(130,520)
    # tieni solo le colonne con testo vicino al centro verticale
    mask=np.zeros(a.shape[:2],np.uint8); mask[y0:y1,x0:x1]=m.astype(np.uint8)*255
    mask=cv2.dilate(mask,np.ones((7,7),np.uint8))
    a[:]=cv2.inpaint(a,mask,7,cv2.INPAINT_TELEA)
    ys,xs=np.where(m)
    return col,(x0+int(np.percentile(xs,1)),x0+int(np.percentile(xs,99))) if len(xs) else (x0,x1)

def evento(src,dst,it,testo,fasce=None,testa=None,box=None,ta=False,aderenza=False,boxtxt=None,bx1=560,unione=False):
    im=Image.open(src).convert('RGB'); a=np.array(im); W,H=im.size
    R=righe_ocr(im)
    band=(40,32,bx1,152)
    col,(tx0,tx1)=cancella_titolo_ev(a,band,unione)
    im=Image.fromarray(a); dr=ImageDraw.Draw(im)
    tx0=min(tx0,375-150); titolo(dr,it,(tx0,band[1]-4,max(tx1+40,tx0+300) if tx1<480 else 535,band[3]+4),col,58)
    aa=np.array(im)
    bgc=aa[1040,375].astype(int)
    yimg=330
    for y in range(330,720):
        row=aa[y,150:600].astype(int)
        if np.abs(row-bgc).sum(1).mean()<25:
            yimg=y; break
    pity=1025 if ta else 961
    if fasce is None:
        y0=yimg+12
        corpo=[r for r in R if r[1]>y0-5 and r[3]<pity]
        y1=(max(r[3] for r in corpo)+10) if (aderenza and corpo) else pity-8
        bg=sfondo(np.array(im),(45,y0,705,y1))
        dr.rectangle((38,y0,714,y1),fill=bg)
        scrivi_blocco(dr,testo,(50,y0+6,700,y1-2),FBB,38,17,interl=1.08)
    if fasce is not None:
        aa=np.array(im)
        for (ya,yb),t in zip([(507,645),(657,795),(807,945)],fasce):
            c=tuple(int(v) for v in np.median(aa[ya+8:yb-8,600:640].reshape(-1,3),0))
            c=tuple(int(v) for v in np.median(aa[ya+10:ya+20,70:560].reshape(-1,3),0))
            dr.rectangle((58,ya+6,565,ya+50),fill=c)
            dr.rectangle((150,ya+6,565,yb-8),fill=c)
            scrivi_blocco(dr,t,(152,ya+10,560,yb-10),FBB,32,16,interl=1.05)
    if testa:
        a2=np.array(im); m=np.zeros(a2.shape[:2],np.uint8)
        y0,y1=375,470
        reg=a2[y0:y1,60:690].mean(2)>200; m[y0:y1,60:690]=reg.astype(np.uint8)*255
        m=cv2.dilate(m,np.ones((5,5),np.uint8)); a2=cv2.inpaint(a2,m,6,cv2.INPAINT_TELEA)
        im=Image.fromarray(a2); dr=ImageDraw.Draw(im)
        f=font(FBB,30); yy=y0
        for r in a_capo(dr,testa,f,600):
            if r=='§': continue
            tw=dr.textlength(r,font=f); dr.text(((W-tw)/2,yy),r,font=f,fill=(255,255,255),stroke_width=2,stroke_fill=(30,40,60)); yy+=34
    if not ta:
        x0,y0,x1,y1=230,958,520,1008
        bg=sfondo(np.array(im),(x0,y0,x1,y1))
        dr.rectangle((x0,y0,x1,y1),fill=bg)
        f=font(FL,46); t='BOX = '+str(boxtxt)
        tw=dr.textlength(t,font=f)
        dr.text((375-tw/2,y0-4),t,font=f,fill=(35,31,32))
    im.save(dst)
