"""Bake crank-synchronous secondary valve motion from Measure.luau's detached pins.

Run with NumPy. Each body is a planar rigid transform about its mean pin position.
The primary axle and crosshead displacements are inputs from RailRig. Solve the
closed chains offline, then keep a small periodic series per body. No solver
runs in the player's render loop, and no model instances are serialized here.
"""
import json
import os
from pathlib import Path
os.environ["OPENBLAS_NUM_THREADS"] = "1"
import numpy as np

ROOT = Path(__file__).resolve().parent
# Group numbers in pins.json. Keep these lists explicit: choosing a train
# controller, tender or side rod by name can silently grab the wrong model.
GROUPS = {
    1: [[4,5,8,9,10,12,13,14,15,16,35], [22,23,24,27,28,29,30,31,32,34,33]],
    77: [[9,10,11,15,16,17,18,19,29,30,32,33,31], [12,13,14,20,24,25,27,28,26]],
    73: [[10,11,16,17,23,24,26,27,25], [12,13,14,15,18,19,21,22,20]],
    47: [[6,7,21,22,23,24,25,26,28], [13,14,15,16,17,18,19,20,29]],
    41: [[8,9,12,13,14,16,17,27,28], [4,5,6,7,18,19,20,21,24]],
    49: [[5,6,7,9,10,12,13,15,14], [18,19,21,22,23,25,26,27,24]],
    50: [[3,14,15,16,18,19,21,22,20], [4,5,6,7,23,24,26,27,25]],
    51: [[3,14,15,16,18,19,21,22,20], [4,5,6,7,23,24,26,27,25]],
    54: [[2,14,15,16,17,18,19,20,25], [4,7,8,9,10,11,12,21,26]],
    59: [[8,9,10,11,12,13,23,24,26], [1,2,3,4,16,17,18,25,19]],
    94: [[5,6,13,14,17,20,27,28,15,16,19,21,22,25,29,30,1,2,18]],
}
# Signed full-gear reach of the reversing shaft in radians. These are
# mechanical fits to the models. Check both quartered sides and the
# limits of each slotted link in verify.py after changing the throws.
# Baker gear has separate forward and backward travel stops. Each
# pair gives the forward and reverse yoke angles in radians on one
# side. Fit the J to 8.5 in, and balance the M to its measured 6.8 in
# forward stroke. Pilliod, Baker Valve Gear (1946), pp. 35-36.
BAKER = {1: {35: (.2773, .4585), 33: (.2747, .4631)},
         41: {27: (.4544, .57465), 6: (.4488, .538)}}
TRAVEL = {77: .345, 73: .37, 50: .345, 51: .345, 47: .280, 49: .535, 54: .542, 59: .335, 94: .25}
TAU = np.pi * 2


def rotate(p, angle):
    x, y = p
    c, s = np.cos(angle), np.sin(angle)
    return np.array([x*c-y*s, x*s+y*c])


def primary_point(body, point, angle):
    if not body:
        return point
    if body['kind'] == 'Driver':
        return body['bind'][:2] + rotate(point-body['origin'][:2], angle)
    crank = np.array(body['crank'][:2])
    delta = rotate(crank, angle)-crank
    x, y = body['reach'][:2]-delta
    stroke = np.sqrt(np.dot(body['arm'], body['arm']) - y*y)-x
    return point-body['origin'][:2]+body['bind'][:2]+[stroke,0]


class Gear:
    def __init__(self, number, d, ids):
        self.number = number
        self.ids = ids
        self.size = len(ids)*3
        self.primary = {int(k): v for k,v in d['primary'].items()}
        self.edges = []
        self.centers = {}
        points = {i: [] for i in ids}
        for edge in d['edges']:
            a,b,kind,p,q,axis = edge[:6]
            if a in ids:
                points[a].append(p)
            if b in ids:
                points[b].append(q)
            if a not in ids and b not in ids:
                continue
            assert all(i in ids or i in self.primary or not i for i in (a,b)), edge
            if edge not in self.edges:
                self.edges.append([a,b,kind,p,q,axis,edge[6] if kind=="r" else None])
        for i, v in points.items():
            self.centers[i] = np.mean(v,axis=0)
        self.lever = None
        self.setting = 0
        if number == 94:
            # Hangers move with the cross-shaft. The cab lever pivots at
            # the center of its invisible guide. The two link blocks slide
            # between the eccentric rod pins (originally surface contact).
            for block,link in ((27,28),(29,30)):
                pt = self.centers[block].tolist()
                self.edges.append([block,link,'p',pt,pt,[0,1,0],None])
            base = [-9.75,4.8824,3.1453]
            self.edges.append([1,0,'h',base,base,[0,0,1],None])
            self.lever = 18
        elif number == 41:
            # Baker. The reach rod sets the yoke. It stays put at fixed
            # admission while the radius bar and bell crank oscillate.
            self.lever = 27 if 27 in ids else 6
        elif number in TRAVEL or number in BAKER:
            self.lever = ids[-1]
            assert d['gs'][self.lever-1][0] == 'Reversing Arm'
        self.idx = {n: i*3 for i,n in enumerate(ids)}

        self.depth = {g: v['bind'][2] - v['origin'][2] for g,v in self.primary.items()}
        self.depth.update(zip(ids,self.lateral()))
        for e in self.edges:
            a,b,k,p,q,_,length = e
            if k == 'r':
                # A stored copy need not be settled to its specified rod length.
                # Remove the fixed lateral separation to get the planar reach.
                dz = p[2]+self.depth.get(a,0)-q[2]-self.depth.get(b,0)
                e[6] = np.sqrt(length**2 - dz**2)

    def errors(self, x, angle):
        # Jacobian rows for pin centers, captured rods, and longitudinal guides.
        err, rows = [], []
        def point(g,p):
            xy = np.array(p[:2])
            J = np.zeros((2,self.size))
            if g not in self.idx:
                return primary_point(self.primary.get(g),xy,angle), J, 0
            i = self.idx[g]
            ctr = self.centers[g][:2]
            arm = rotate(xy-ctr, x[i+2])
            J[:,i:i+3] = [[1,0,-arm[1]],[0,1,arm[0]]]
            return ctr+x[i:i+2]+arm, J, x[i+2]

        for a,b,k,p,q,axis,reach in self.edges:
            A, Ja, ra = point(a,p)
            B, Jb, rb = point(b,q)
            d, J = A-B, Ja-Jb
            if k == 'p':
                # The normal follows the first group's guide, not the world.
                normal = rotate([-axis[1],axis[0]], ra)
                grad = normal @ J
                if a in self.idx:
                    grad[self.idx[a]+2] -= rotate(axis[:2],ra) @ d
                err.append(normal @ d)
                rows.append(grad)
                grad = np.zeros(self.size)
                if a in self.idx:
                    grad[self.idx[a]+2] = 1
                if b in self.idx:
                    grad[self.idx[b]+2] = -1
                err.append(ra-rb)
                rows.append(grad)
            elif k == 'r':
                span = np.linalg.norm(d)
                err.append(span - reach)
                rows.append(d @ J / span)
            else:
                err.extend(d)
                rows.extend(J)
        if self.lever is not None:
            grad = np.zeros(self.size)
            index = self.idx[self.lever]+2
            if self.number in BAKER:
                # Keep mid gear at its actual pivot. Interpolate the two
                # stops with one smooth, monotone function through zero.
                fwd, rev = BAKER[self.number][self.lever]
                travel = .5*((fwd+rev)+(fwd-rev)*self.setting)
            else:
                travel = TRAVEL[self.number]
            grad[index] = 1
            rows.append(grad)
            err.append(x[index]+travel*self.setting)
        return np.array(err), np.array(rows)

    def solve(self, n=128):
        poses, gaps = [], []
        x = np.zeros(self.size)
        for angle in np.arange(n+1)*TAU/n:
            for _ in range(40):
                err,J = self.errors(x,angle)
                step = np.linalg.lstsq(J,-err,rcond=1e-8)[0]
                x = x+step/max(1,np.max(abs(step))/.45)
                if np.max(abs(step)) < 1e-9:
                    break
            gaps.append(max(abs(self.errors(x,angle)[0])))
            poses.append(x.copy())
        assert max(gaps) < .0001 and max(abs(poses[0]-x)) < .0001
        assert np.linalg.matrix_rank(J) == self.size
        return np.array(poses[:-1])

    def lateral(self):
        # Hinges and prismatic guides seat in Z. Cylindrical joints allow
        # axial motion. Distribute tiny incompatible pin depths on the J.
        rows, depths = [], []
        for a,b,k,p,q,_,_ in self.edges:
            if k not in ('h','b','p'):
                continue
            row = np.zeros(len(self.ids))
            for g,sign in [(a,1),(b,-1)]:
                if g in self.idx:
                    row[self.ids.index(g)] = sign
            rows.append(row)
            depths.append(q[2]-p[2]+self.depth.get(b,0)-self.depth.get(a,0))
        z = np.linalg.lstsq(rows,depths,rcond=None)[0]
        assert max(abs(np.array(rows) @ z-depths)) < .07
        return z

    def coefficients(self):
        poses = self.solve()
        transform = np.fft.rfft(poses,axis=0) / len(poses)
        for order in range(2,7):
            series = np.vstack([transform[0].real,
                *[f for v in transform[1:order+1] for f in (2*v.real,-2*v.imag)]]).round(6)
            peak = 0
            # Include angles halfway between solve positions.
            for a in np.arange(len(poses)*2)*TAU/(len(poses)*2):
                basis = [1]+[f for k in range(1,order+1) for f in (np.cos(k*a),np.sin(k*a))]
                e,_ = self.errors(basis @ series, a)
                peak = max(peak,max(abs(e)))
            if peak < .002:
                print(self.number,'links',len(self.ids),'order',order,'peak',round(peak,6))
                return series
        raise ValueError(f'Poor fit for {self.number}: {peak}')


    def shifted(self):
        # At each Chebyshev point solve a complete revolution at a fixed,
        # signed cutoff. Fit the Fourier coefficients in that control so
        # all moving pins share a single smooth intermediate pose.
        knots = np.cos(np.linspace(0, np.pi, 9))
        spectra = []
        for setting in knots:
            self.setting = setting
            poses = self.solve(80)
            transform = np.fft.rfft(poses, axis=0) / len(poses)
            spectra.append(np.vstack([transform[0].real,
                *[f for v in transform[1:7] for f in (2*v.real,-2*v.imag)]]))
        grid = np.array(spectra)
        for order,degree in [(4,4),(5,5),(6,6),(6,8)]:
            # Use the same resolution on both quartered sides of the J.
            if self.number == 41 and order < 6:
                continue
            series = grid[:,:1+2*order,:].reshape(len(knots),-1)
            coeff = np.polynomial.polynomial.polyfit(knots,series,degree)
            coeff = coeff.reshape(degree+1,1+2*order,-1).round(6)
            peak = 0.
            for setting in np.linspace(-1,1,17):
                self.setting = setting
                row = np.polynomial.polynomial.polyval(setting, coeff)
                for a in np.arange(160)*TAU/160:
                    basis = [1]+[f for k in range(1,order+1) for f in (np.cos(k*a),np.sin(k*a))]
                    e,_ = self.errors(basis @ row, a)
                    peak = max(peak,max(abs(e)))
                    if peak >= .0025:
                        break
                if peak >= .0025:
                    break
            if peak < .0025:
                print(self.number,'links',len(self.ids),'order',order,'degree',degree,'peak',round(peak,6))
                return coeff
        raise ValueError(f'Poor gear setting fit for {self.number}: {peak}')


def scalar(v):
    return '0' if abs(v) < .0000005 else f'{v:.6f}'.rstrip('0').rstrip('.')


def vector(v):
    # Store micro-units in decimal integers to fit Studio's script limit.
    return 'v(' + ','.join(str(round(float(k)*1e6)) for k in v) + ')'


def bake():
    data = json.loads((ROOT / 'pins.json').read_text())
    lines = ['-- Generated by tools/valves/bake.py from the in-place crank pins.',
             '-- Pin centroid, bearing depth correction, mean (dx,dy,radians), then cosine/sine pairs.',
             '-- gear[k] adds the term in signed cutoff raised to k, using the same series.',
             '-- Integer micro-units keep this ModuleScript below the Studio source size limit.',
             'local function v(x,y,z) return Vector3.new(x/1e6,y/1e6,z/1e6) end', 'return {']
    for n, halves in GROUPS.items():
        name = data[str(n)]['family']
        lines.append(f'\t["{name}"]={{')
        for ids in halves:
            gear = Gear(n, data[str(n)], ids)
            shifted = gear.shifted() if gear.lever else None
            coeff = shifted[0] if shifted is not None else gear.coefficients()
            for i in ids:
                z = gear.depth[i]
                j = gear.idx[i]
                row = [vector(gear.centers[i]),scalar(z),*map(vector,coeff[:,j:j+3])]
                if shifted is not None:
                    terms = []
                    for power in shifted[1:]:
                        part = power[:,j:j+3]
                        while len(part) and not part[-1].any():
                            part = part[:-1]
                        terms.append('{'+','.join(map(vector,part))+'}')
                    row.append('gear={'+','.join(terms)+'}')
                lines.append('\t\t{'+','.join(row)+'},')
        lines.append('\t},')
    lines.append('}')
    (ROOT.parent.parent / 'src/RailValveCurves.luau').write_text(
        '\n'.join(lines)+'\n', encoding='utf-8',newline='\n')

if __name__ == '__main__':
    bake()
