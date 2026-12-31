"""The playable ground of the seven stages, sculpted for the game: flat tops, square corners at the ledges, and
pieces that can move cut out of the deck. 1 sculpt unit = 6 m. Run: python stage_sculpts.py <name>"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '../concept_art')); os.chdir(os.path.join(HERE, '../concept_art'))
from kit import *
os.chdir(HERE)
SE = dict(rock='#b5744a', rock2='#8f5236', top='#d79a58', bark='#5a3a2c'); AR = dict(rock='#6fa8d6', rock2='#3f6fb0', top='#eaf0fb', snow='#eef2ff'); HI = dict(rock='#5f6a8c', rock2='#454d70', top='#eef1fa', snow='#f4f2fb', rope='#7a5a40')
OU = dict(rock='#c4512c', rock2='#8f3423', top='#e08a4a', bark='#efe6d8'); YE = dict(rock='#d09a62', rock2='#a8602f', top='#e8c892', orange='#dc6a22', yellow='#ecc045', aqua='#27b8b8', bark='#8a6a50'); AN = dict(rock='#6f8574', rock2='#556a60', top='#8ea58a', moss='#6f8f3a', root='#b8a183', gold='#ffb84a')
def deck(n, P, w, d=.26, depth=.55, seed=0, taper=.72, under=6, pat=None, cs=.2, round_=False, notch=None, cell=.0125, cuts=()):
    """The concept's boulder deck, trimmed at its ledges (+-w), with a notch or nested cuts (half width, depth)."""
    g = np.random.default_rng(seed); s = Sculpt(P); s.box((0,-depth*.5,0),(w*.95,depth*.5,d*.86),k=.05,col='rock',rd=.08); s.box((0,-depth*1.3,0),(w*taper*.92,depth*.6,d*.75),k=.12,col='rock',rd=.1)
    for row in range(3):
        y = -depth*(.28+.52*row); ww = w*(1 if row < 1 else taper+(1-taper)*(2-row)*.5); x = -ww
        while x < ww:
            bw = g.uniform(.13,.30); c = (min(x+bw,ww-bw*.55),y+g.uniform(-.05,.05),d*.62+g.uniform(-.04,.05)); r = (bw*1.06,depth*g.uniform(.27,.40),d*g.uniform(.38,.50)); q = (g.uniform(-10,10),g.uniform(-16,16),g.uniform(-13,13)); col = 'rock' if g.random() < .62 else 'rock2'
            s.ell(c,np.array(r)*1.22,q,k=.02,col=col) if round_ else s.box(c,r,q,k=.014,col=col,rd=.035); x += bw*1.75
    for i in range(under): x = g.uniform(-w*.6,w*.6); s.cone((x,-depth*1.4,g.uniform(-.1,.1)),(x*.8,-depth*(2.1+g.uniform(0,.7)),0),.24,.06,k=.08,col='rock2')
    for a in (-1,1): s.box((a*(w+.5),-.6,0),(.5,.8,1),k=.03,op='cut',col='rock',rd=0)                      # nothing sticks out past the ledges
    s.box((0,.4,0),(w*1.6,.4,1),k=.012,op='cut',col='top',rd=0); s.box((0,-.018,0),(w,.018,d*1.02),k=.02,col='top',rd=.008)
    for half, drop in ((notch,) if notch else cuts):
        s.box((0,.2-drop,0),(half,.2,1),k=.006,op='cut',col='rock2',rd=0)
    sculpted(n, s, cell, pattern=pat, chisel_size=cs)
def strata(s, V, N, C): b = np.sin(V[:,1]*46+2.2*noise3(V,2,3)); return C*(1+.20*b*smooth(.75,.3,np.abs(N[:,1])))[:,None]
def yellowstone_deck(n):
    from stage_specs import YE_BOWL

    def rings(s, V, N, C):
        # Rings continue down the cut faces, like mineral deposits left at old waterlines.
        r = np.hypot(V[:,0]/1.22, V[:,2]*1.04) + .015*noise3(V,7,3)
        above_rock = smooth(-.13, -.09, V[:,1])
        for a, b, c in ((-.02,.13,'aqua'),(.13,.165,'yellow'),(.165,.205,'orange'),
                        (.205,.228,'top'),(.228,.276,'orange'),(.276,.310,'yellow')):
            band = smooth(a-.008, a+.005, r) * smooth(b+.008, b-.005, r)
            C = mixc(C, s.pal[c], band * above_rock)
        return mixc(C, s.pal['orange'], smooth(.45,.75,noise3(V*np.array([3,.5,1]),3,5))*smooth(.5,.0,N[:,1])*.50)

    deck(n, YE, 1.30, seed=12, cs=.14, taper=.80, depth=.40, under=8, pat=rings,
         cell=.008, cuts=tuple((half/6, drop/6) for half, drop in YE_BOWL))
def moss(s, V, N, C): return mixc(C, s.pal['moss'], smooth(.35,.75,N[:,1]+.6*noise3(V,4,2))*.6)
W, T = .2133, .15                                                                                            # Angkor's paving: a block, a course
def paving(n):
    g = np.random.default_rng(6); s = Sculpt(AN)
    for r in range(4):
        for i in range(12+r % 2):
            x = (i-5.5-.5*(r % 2))*W; hw = W/2-.004
            if r % 2 and i in (0, 12): x += .25*W*(1 if i == 0 else -1); hw = W/4-.004
            if r or i not in (2,3,8,9): s.box((x,-T/2-T*r,0),(hw,T/2-.004,.27+.012*g.uniform(-1,1)+.03*r),(0,g.uniform(-2,2)*(r>0),g.uniform(-1,1)*(r>0)),k=.006,col='rock' if g.random() < .6 else 'rock2',rd=.014)
    s.box((0,-T-.23,0),(6*W-.02,.22,.22),k=.01,col='rock2')
    for a in (-1,1): s.box((a*(6*W+.5),-.4,0),(.5,.8,1),k=.008,op='cut',col='rock',rd=0)
    s.box((0,.2,0),(1.8,.2,.6),k=.004,op='cut',col='top',rd=0)
    for x in (-1.15,.30): s.chain([(x,-.02,.29,.026),(x+.06,-.18,.32,.040),(x-.04,-.42,.33,.035),(x+.05,-.72,.30,.03)],k=.04,col='root'); s.chain([(x+.06,-.18,.32,.03),(x+.20,-.45,.33,.025),(x+.23,-.72,.30,.02)],k=.03,col='root')
    s.box((0,.2,0),(1.8,.2,.6),k=.004,op='cut',col='top',rd=0); sculpted(n, s, .0115, pattern=moss, chisel=.5, chisel_size=.12)
def stone(n):
    s = Sculpt(AN)
    for x in (-W/2, W/2): s.box((x,-T/2,0),(W/2-.004,T/2-.004,.272),k=.006,col='rock' if x < 0 else 'rock2',rd=.014)
    s.box((0,.2,0),(1,.2,.6),k=.004,op='cut',col='top',rd=0); sculpted(n, s, .008, pattern=moss, chisel=.5, chisel_size=.12)
def gate_fragment(n, west):
    """One half of Angkor's ruined lintel, with its support behind the fighters."""
    s = Sculpt(AN)
    s.box((0,-.042,0),(.28,.042,.145),k=.007,col='top',rd=.014)
    s.box((.018 if west else -.018,-.092,-.008),(.236,.026,.122),k=.007,col='rock2',rd=.015)
    x, height, tilt = (.14,.56,3) if west else (.202,.34,-13)
    s.box((x,-height/2,-.115),(.052,height/2,.061),(0,0,tilt),k=.01,col='rock',rd=.017)
    s.box((x,-height+.014,-.115),(.078,.028,.086),k=.008,col='rock2',rd=.011)
    # The inner ends broke across the grain, leaving two different chips in the cap.
    edge = 1 if west else -1
    s.box((edge*.288,-.04,.123),(.051,.083,.055),(-9,edge*29,edge*23),k=.004,col='rock',op='cut',rd=.002)
    s.box((edge*.269,-.112,-.095),(.044,.07,.069),(16,-edge*27,edge*12),k=.004,col='rock',op='cut',rd=.004)
    s.box((0,.13,0),(.7,.13,.45),k=.001,col='top',op='cut',rd=0)
    sculpted(n, s, .0065, pattern=moss, chisel=.53, chisel_size=.095)


def counterweight(n):
    """A thin lift slab with a dark band below its separate landing surface."""
    s = Sculpt({**AN, 'band': '#927a48'})
    s.box((0,-.039,0),(.164,.039,.153),k=.007,col='top',rd=.016)
    s.box((0,-.084,-.007),(.145,.022,.134),k=.006,col='rock2',rd=.016)
    s.box((0,-.045,.151),(.142,.009,.006),k=.002,col='band',rd=.004)
    for x in (-.11, 0, .11):
        s.box((x,-.06,.153),(.005,.021,.019),(0,0,-14),k=.002,col='rock2',op='cut',rd=.002)
    s.box((0,.1,0),(.4,.1,.45),k=.001,col='top',op='cut',rd=0)
    sculpted(n, s, .0065, pattern=moss, chisel=.42, chisel_size=.085)


def plug(n):
    s = Sculpt(AR); s.box((0,-.083,0),(.247,.083,.265),k=.01,col='rock',rd=.02)
    for a, x in ((28,-.10),(-35,.06),(12,.15)): s.box((x,0,0),(.0035,.02,.4),(0,a,0),k=.004,op='cut',col='rock2',rd=0)
    s.box((0,.2,0),(1,.2,.6),k=.006,op='cut',col='top',rd=0); s.box((0,-.018,0),(.247,.018,.265),k=.012,col='top',rd=.008); sculpted(n, s, .008, chisel_size=.2)
def pads(n):
    """Lily pads with their notch and a turned-up rim, some with a lotus, lying on the water (metres)."""
    g = np.random.default_rng(8); V, N, F, C = [], [], [], []; L2 = lambda h: np.array([int(h[i:i+2], 16) for i in (1,3,5)])/255.
    def add(P, NN, tris, c): k = sum(map(len, V)); V.append(P); N.append(NN); F.append(np.array(tris)+k); C.append(c**2.2)
    spots = []
    for _ in range(4000):
        x, z = g.uniform(-24, 24), -1.2-17*g.uniform()**1.4; r = g.uniform(.38, .85)
        if (abs(x) < 9.2 and z > -3.4) or any(np.hypot(x-a, z-b) < .82*(r+q) for a, b, q in spots): continue
        if spots and g.uniform() > .12 and min(np.hypot(x-a, z-b)-r-q for a, b, q in spots) > .35: continue
        spots.append((x, z, r))
        if len(spots) == 70: break
    for i, (x, z, r) in enumerate(spots):
        k = 20; a = g.uniform(0, 6.28)+np.linspace(.2, 6.08, k); ring = np.c_[np.cos(a), 0*a, np.sin(a)]; w = 1+.03*np.sin(a*5+i); y = -3.17+.004*(i%5); at = np.array([x, y, z]); c = L2(['#2f7a50','#4f9a58','#7fb860'][g.integers(3)])
        P = np.vstack([[at], at+ring*(r*.86*w)[:, None], at+ring*(r*w)[:, None]+[0,.05*r/.6,0]]); up = np.tile([0,1.,0], (len(P), 1)); up[k+1:] -= ring*.5; t = [(0, j+1, j+2) for j in range(k-1)]+[q for j in range(k-1) for q in ((j+1, j+1+k, j+2+k), (j+1, j+2+k, j+2))]
        add(P, up/np.linalg.norm(up, axis=1, keepdims=True), t, np.vstack([[c*.72], np.where(np.arange(k)[:, None]%2, c, c*.86), np.tile(np.minimum(c*1.3, 1), (k, 1))]))
        if i%5: continue
        for m, (count, tilt, size, tint) in enumerate(((7,.35,.34,'#e88fb4'),(6,.85,.30,'#f4bcd0'),(4,1.25,.22,'#ffe9d8'))):
            for j in range(count):
                b = j*6.2832/count+m*.4; out, side = np.array([np.cos(b), 0, np.sin(b)]), np.array([-np.sin(b), 0, np.cos(b)]); d = out*np.cos(tilt)+np.array([0,np.sin(tilt),0]); o = at+[0,.04,0]; q = L2(tint)
                add(np.array([o, o+d*size*.55+side*size*.3, o+d*size, o+d*size*.55-side*size*.3]), np.tile((out*.3+[0,.95,0]), (4, 1)), [(0,1,2), (0,2,3)], np.array([q*.75, q, np.minimum(q*1.12, 1), q]))
    np.savez(f'mesh/{n}.npz', V=np.vstack(V), N=np.vstack(N), F=np.vstack(F), C=np.vstack(C), eyes=np.zeros(0))
def gnu(n):
    s = Sculpt(dict(fur='#5a4a50', mane='#1e1618', horn='#2a2222', belly='#7a6560')); s.chain([(-.5,.75,0,.17),(0,.80,0,.19),(.35,.92,0,.22)],k=.1,col='fur'); s.chain([(.4,.95,0,.15),(.68,.86,0,.11),(.86,.66,0,.07)],k=.06,col='mane'); s.both(lambda z: s.chain([(.68,.96,z*.02,.03),(.72,1.02,z*.18,.03),(.66,1.16,z*.20,.01)],k=.01,col='horn'))
    s.chain([(.05,1.0,0,.05),(.35,1.13,0,.07),(.58,1.02,0,.05)],k=.03,col='mane')
    for a, b, z in ((.35,.62,.1),(.38,.10,-.1),(-.5,-.85,.1),(-.46,-.15,-.1)): s.chain([(a,.7,z,.08),((a+b)/2+.05,.36,z,.045),(b,.05,z,.03)],k=.04,col='fur')
    s.chain([(-.62,.80,0,.03),(-.85,.60,0,.03),(-.9,.4,0,.01)],k=.02,col='mane'); s.chain([(.45,.75,0,.07),(.5,.55,0,.01)],k=.04,col='mane'); sculpted(n, s, .02)
JOBS = dict(
    g_se_deck=lambda n: deck(n, SE, 1.42, seed=3, cs=.26, taper=.8, round_=True), g_se_gnu=gnu,
    g_ar_deck=lambda n: deck(n, AR, 1.5, seed=6, cs=.30, taper=.86, depth=.42, under=9, notch=(.25,.167)), g_ar_plug=plug,
    g_hi_deck=lambda n: deck(n, HI, .95, seed=9, cs=.22, taper=.66, depth=.62, under=8),
    g_ou_a=lambda n: deck(n, OU, .62, seed=5, cs=.16, taper=.95, depth=.75, under=0, pat=strata, d=.30), g_ou_b=lambda n: deck(n, OU, .62, seed=8, cs=.16, taper=.95, depth=.75, under=0, pat=strata, d=.30),
    g_ye_deck=yellowstone_deck, g_an_deck=paving, g_an_stone=stone, g_an_pads=pads,
    g_an_gate_west=lambda n: gate_fragment(n, True), g_an_gate_east=lambda n: gate_fragment(n, False), g_an_step=counterweight)
if __name__ == '__main__':
    for n in sys.argv[1:]: JOBS[n](n); print(n, 'done')
