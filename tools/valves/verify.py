"""Check the actual shipped Luau curves against the modeled links.

Run after bake.py with the same NumPy environment. Geometry.luau separately
checks every joint against the current Studio instances and client decoder.
This test follows the output stems, crank phases and travel within the guides.
"""
import json
import re
import numpy as np
from bake import BAKER, GROUPS, ROOT, TAU, TRAVEL

# Stem group numbers with the matching crosshead. Positive crank order is
# counter-clockwise in source space. The driving wheels turn clockwise going
# forward. The rocker reverses the polarity on the slide-valve arrangements.
STEMS = {
    1: ((4,6),(24,25)), 77: ((11,5),(14,6)), 73: ((10,2),(12,4)),
    47: ((26,9),(20,8)), 41: ((17,11),(20,23)), 49: ((12,11),(19,20)),
    50: ((3,12),(7,10)), 51: ((3,12),(7,10)), 54: ((15,1),(21,3)),
    59: ((13,21),(3,6)), 94: ((5,26),(21,24)),
}
# Block and slot groups, block center, link center and available travel
# either side of center (studs). The newly fitted internal links have 0.91
# between center and end pin, a 0.07 lip and a 0.098 half-height die.
SLOTS = {
    47: ([(22,21),(15,14)],(12.2,3.45),(12.2,3.45),.80),
    49: ([(5,6),(26,27)],(6.38,6.50),(6.19,7.01),1.25),
    54: ([(18,19),(9,11)],(-.22,5.32),(.02,5.05),1.12),
    59: ([(10,8),(17,2)],(.10,2.93),(.10,2.755),.44),
    94: ([(27,28),(29,30)],(2.875,2.45),(2.875,2.45),.575),
}
for number, groups in [(77,[(19,29),(20,24)]),(73,[(17,23),(15,18)]),
                       (50,[(16,18),(6,23)]),(51,[(16,18),(6,23)])]:
    SLOTS[number]=(groups,None,None,.742)


def vectors(line):
    return np.array([[float(q)/1e6 for q in v.split(',')]
                     for v in re.findall(r'v\(([^)]+)\)',line)])


def curves(source, d, number):
    text = source.split('["'+d['family']+'"]={\n')[1].split('\n\t},')[0]
    ids = sum(GROUPS[number], [])
    rows = text.splitlines()
    assert len(rows)==len(ids)
    for i, line in zip(ids,rows):
        base, terms = line.split('gear={{')
        v = vectors(base)
        assert terms.endswith('}}},')
        powers = terms[:-4].split('},{')
        coeff = np.zeros((1+len(powers),len(v)-1,3))
        coeff[0] = v[1:]
        for k,term in enumerate(powers):
            if term:
                a=vectors(term)
                coeff[k+1,:len(a)]=a
        yield i,v[0,:2],coeff


def posed(xy,theta):
    x,y=xy
    c,s=np.cos(theta),np.sin(theta)
    return np.array([c*x-s*y,s*x+c*y]).T


def inspect(source, data, n):
    d=data[str(n)]
    coeff,centers={},{}
    for i,c,m in curves(source,d,n):
        centers[i],coeff[i]=c,m
    angle=np.arange(720)*TAU/720
    assert len({a.shape[1] for a in coeff.values()})==1
    order=len(next(iter(coeff.values()))[0])//2
    basis=np.array([np.ones_like(angle)]+[
        v for h in range(1,order+1) for v in (np.cos(h*angle),np.sin(h*angle))]).T
    output={'class':d['family'],'bodies':len(coeff)}
    if n in BAKER:
        output['yokeStopsRad']=list(BAKER[n].values())
    else:
        output['leverRad']=TRAVEL[n]
    largest=0.
    for s in np.linspace(-1,1,65):
        poses={k:basis @ np.polynomial.polynomial.polyval(s,v) for k,v in coeff.items()}
        def point(i,p):
            center=centers[i]
            pos=poses[i]
            return center+pos[:,:2]+posed(np.array(p[:2])-center,pos[:,2])
        if n in SLOTS:
            pairs,start,finish,bound=SLOTS[n]
            for block,link in pairs:
                if n==94:
                    axis=[0.,1.]
                    a,b=start,finish
                else:
                    edge=next(e for e in d['edges'] if e[2]=='p' and set(e[:2])=={block,link})
                    axis=edge[5][:2]
                    a,b=start or edge[3],finish or edge[4]
                diff=point(block,a)-point(link,b)
                dist=np.sum(diff*posed(axis,poses[link][:,2]),axis=1)
                largest=max(largest,float(np.max(abs(dist))))
        if s not in (-1.,0.,1.):
            continue
        record=[]
        for stem,cross in STEMS[n]:
            travel=poses[stem][:,0]
            # Model scale is 6.4 studs per 56 prototype inches.
            stroke=float(np.ptp(travel)*8.75)
            harmonic=np.fft.rfft(travel)[1]
            piston=d['primary'][str(cross)]['crank']
            phase=np.angle(harmonic)-np.arctan2(piston[1],piston[0])
            if n in (50,94):
                phase+=np.pi
            phase=float(np.rad2deg(np.angle(np.exp(1j*phase))))
            assert abs(phase)<15 if s==0 else s*phase>15, (n,cross,s,phase)
            record.append({'strokeIn':round(stroke,3),'phaseDeg':round(phase,2)})
        assert abs(record[0]['phaseDeg']-record[1]['phaseDeg'])<12, (n,s,record)
        output[{-1:'reverse',0:'middle',1:'forward'}[s]]=record
    if n in SLOTS:
        output['dieTravelStuds']=round(largest,5)
        output['allowedStuds']=bound
        assert largest<=bound, (n,largest,bound)
    # Class table, PRR Form 109-J (1948), row 14. The tolerance is
    # in prototype inches after allowance for the two model sides.
    full_travel = {47: 6, 49: 7, 54: 5}
    for side in range(2):
        minimum=output['middle'][side]['strokeIn']
        for name in ('forward','reverse'):
            stroke=output[name][side]['strokeIn']
            assert stroke>minimum, (n,side,name,output)
            if n in full_travel:
                assert abs(stroke-full_travel[n])<.055, (n,side,name,output)
            if n in BAKER:
                design = 8.5 if n==41 else 6.8
                assert abs(stroke-design)<.04, (n,side,name,output)
    return output


if __name__=='__main__':
    source=(ROOT.parent.parent/'src/RailValveCurves.luau').read_text()
    assert len(source.encode())<200000
    pins=json.loads((ROOT/'pins.json').read_text())
    results=[inspect(source,pins,n) for n in GROUPS]
    print(json.dumps({'gearSettings':65,'wheelPositions':720,'results':results},indent=2))
