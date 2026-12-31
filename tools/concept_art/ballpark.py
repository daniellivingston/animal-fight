"""Fenway Bark's props and scenery: the infield on its brick park, the snacks on balloons, the wall, the stands with
their crowd and the skyline. stages.py puts them together. Sculpts are 1 unit = 6 m, everything else is in meters."""
from kit import *
P = dict(brick='#a8482f', brick2='#8a3524', stone='#e6d3b0', door='#1f5a40', grass='#4a8238', grass2='#5b9642', dirt='#a9693f', chalk='#fdf8ea', dark='#2a1c1c')
SNACK = dict(bun='#e0a050', crust='#b8702c', sausage='#c0432c', mustard='#ffcf2e', lobster='#d42a1a', mayo='#fff0d0', leaf='#6fae3a', wood='#d59a58', grip='#6a4030', red='#d8362e', white='#f6efe0', navy='#2b4f9c', string='#6a5a50', dark='#241616')
TOP = 8.8                                                          # of the wall in left field
HALF = 8.5/6                                                       # the ledges are 8.5 m from the middle
FUR = ['#a8744a','#7a5238','#d9b27a','#e9ddc8','#8c8a92','#5a5560','#c98048','#b8a088','#e0a848','#6f7f8a']

def infield(n):
    s = Sculpt(P); s.box((0,-1.0,-.01),(HALF-.05,.96,.25),k=.01,col='brick',rd=.012)
    s.box((0,-.085,0),(HALF-.012,.03,.272),k=.006,col='stone',rd=.01); s.box((0,-.21,0),(HALF-.035,.012,.256),k=.004,col='stone',rd=.005)
    xs = np.linspace(-1.17, 1.17, 7)
    for y in (-.62,-1.22):
        for x in xs:
            s.box((x,y,.25),(.105,.16,.05),k=.003,op='cut',col='dark',rd=.004); s.cone((x,y+.16,.20),(x,y+.16,.40),.105,.105,k=.003,op='cut',col='dark')
            s.box((x,y+.04,.205),(.098,.22,.012),k=.002,col='door',rd=.004); s.box((x,y-.17,.25),(.125,.014,.022),k=.003,col='stone',rd=.004)
            for a in np.linspace(-1.2, 1.2, 7): s.box((x+.125*np.sin(a),y+.16+.125*np.cos(a),.243),(.019,.027,.013),(0,0,-np.degrees(a)),k=.002,col='stone',rd=.004)
    for x in (*(xs[:-1]+xs[1:])/2, -HALF+.07, HALF-.07): s.box((x,-1.05,.24),(.036,.82,.02),k=.004,col='brick2',rd=.006)
    s.box((0,-.028,0),(HALF,.028,.278),k=.012,col='grass',rd=.012); g = np.random.default_rng(2)
    for x in np.linspace(-HALF+.05, HALF-.05, 62): s.ell((x,-.045-g.uniform(0,.018),.268),(.028,.030+g.uniform(0,.014),.018),k=.014,col='grass')
    s.box((0,.2,0),(HALF+.5,.2,.6),k=.004,op='cut',col='grass',rd=0)
    for a in (-1,1): s.box((a*(HALF+.5),-.4,0),(.5,.8,1),k=.004,op='cut',col='grass',rd=0)
    def painted(s, V, N, C):
        """Courses of brick on the walls; mown stripes, dirt and chalk on the field."""
        x, y, z = V.T; wall = np.abs(N[:,2]) > np.abs(N[:,0]); u = np.where(wall, x, z); row = np.floor(y/.052); w = u/.125+.5*(row % 2); tone = np.sin(row*12.99+np.floor(w)*78.2)*43758.5; tone -= np.floor(tone)
        mortar = np.maximum(smooth(.40,.47,np.abs(y/.052-row-.5)), smooth(.455,.485,np.abs(w-np.floor(w)-.5))); red = np.clip(np.maximum(s.reg['brick'], s.reg['brick2'])-1.2*np.maximum(np.maximum(s.reg['door'], s.reg['stone']), s.reg['grass']), 0, 1)*smooth(-.12,-.13,y)
        C = mixc(C, s.pal['door'], smooth(.232,.224,z)*smooth(.5,.8,N[:,2])*smooth(-.3,-.32,y)*(1-s.reg['stone'])*(.85+.15*np.sign(np.sin(x*190))))
        C = C*(1+red*(tone-.5)*.42)[:, None]; C = mixc(C, s.pal['stone'], mortar*red*.42); top = smooth(-.02,-.008,y)*smooth(.5,.8,N[:,1])
        C = mixc(C, s.pal['grass2'], top*(np.floor(x/.17+40) % 2)); dirt = np.maximum(smooth(1.06,.98,np.hypot(x/.44, z/.215)), smooth(1.13,1.16,np.abs(x)+.02*noise3(V,9,1))); C = mixc(C, s.pal['dirt'], top*dirt)
        ax = np.abs(x); box = (np.abs(ax-.165) < .085) & (np.abs(z) < .14) & ~((np.abs(ax-.165) < .070) & (np.abs(z) < .122)); plate = (ax < .045) & (z > -.05) & (z < .055-ax*.9)
        return mixc(C, s.pal['chalk'], top*np.maximum(box, plate))
    sculpted(n, s, .0105, pattern=painted, chisel=.22, chisel_size=.12, dab=.045, dab_n=.45)

def balloons(s, x, k=1., cols=('red','white','navy')):
    """Three balloons behind the fighters, tied to one end of something heavier than they could carry."""
    for i, (dx, y) in enumerate(((-.065,.40),(.07,.43),(0,.53))):
        q = (x+dx*k, y*k, -.17+.02*i); s.cone((x,-.02,-.085),q,.0045,.0045,k=.002,col='string'); s.ell(q,(.062,.074,.062),k=.004,col=cols[i]); s.cone((q[0],q[1]-.082,q[2]),(q[0],q[1]-.066,q[2]),.014,.004,k=.006,col=cols[i])
def flat_top(s, col): s.box((0,.12,0),(.6,.12,.4),k=.004,op='cut',col=col,rd=0)
def bun(s):
    """Open toward the camera, so the filling shows; the back half is higher."""
    for z, y in ((-.082,-.062), (.085,-.112)): s.chain([(-.255,y,z,.040),(-.2,y,z,.052),(.2,y,z,.052),(.255,y,z,.040)],k=.02,col='bun')
    s.box((0,-.140,0),(.24,.022,.09),k=.03,col='crust',rd=.02)
def crumbs(s, V, N, C): return mixc(C, s.pal['crust'], np.clip(s.reg['bun']-s.reg.get('sausage', 0)-s.reg.get('lobster', 0), 0, 1)*smooth(-.1,-.8,N[:,1]+.25*noise3(V,8,3))*.8)
def frank(n):
    s = Sculpt(SNACK); bun(s); s.chain([(-.335,-.045,.02,.032),(-.28,-.062,.02,.062),(.28,-.062,.02,.062),(.335,-.045,.02,.032)],k=.012,col='sausage'); flat_top(s, 'bun')
    xs = np.linspace(-.25,.25,13); s.chain([(x,*((-.004,.040) if i % 2 else (-.046,.081)),.0115) for i, x in enumerate(xs)],k=.004,col='mustard'); balloons(s, -.225, .74); balloons(s, .225, .70, ('navy','red','white')); sculpted(n, s, .0062, pattern=crumbs, chisel=.15, dab=.035, dab_n=.4)
def lobster_roll(n):
    g = np.random.default_rng(4); s = Sculpt(SNACK); bun(s); s.box((0,-.06,.01),(.25,.035,.05),k=.02,col='lobster',rd=.02)
    for i in range(26): s.ell((-.25+(i % 13)*.0415,-.026-.034*(i > 12)+g.uniform(-.008,.006),.045+.022*(i > 12)+g.uniform(-.012,.012)),(.033,.026,.026),(0,g.uniform(0,180),g.uniform(-30,30)),k=.004,col='lobster' if i % 7 else 'mayo')
    for x in (-.17,-.03,.12,.22): s.ell((x,-.078,.085),(.045,.014,.026),(35,0,g.uniform(-20,20)),k=.004,col='leaf')
    flat_top(s, 'bun')
    for a in (-1, 1):                                              # the claws hold on to the bun from outside, waving at the crowd
        s.chain([(a*.25,-.05,-.05,.018),(a*.325,-.03,-.06,.020)],k=.01,col='lobster'); s.ell((a*.355,.022,-.06),(.034,.052,.026),(0,0,-a*14),k=.012,col='lobster'); s.cone((a*.345,.06,-.06),(a*.325,.125,-.06),.021,.005,k=.008,col='lobster'); s.cone((a*.380,.05,-.06),(a*.398,.112,-.06),.016,.004,k=.008,col='lobster')
    balloons(s, -.215, .94, ('white','navy','red')); balloons(s, .215); sculpted(n, s, .0062, pattern=crumbs, chisel=.15, dab=.035, dab_n=.4)
def bat(n):
    s = Sculpt(SNACK); s.chain([(-.372,-.033,0,.033),(-.358,-.033,0,.033)],k=.006,col='grip'); s.chain([(-.36,-.026,0,.022),(-.20,-.027,0,.025)],k=.01,col='grip'); s.chain([(-.20,-.027,0,.025),(-.02,-.036,0,.036),(.16,-.052,0,.052),(.325,-.058,0,.058),(.352,-.056,0,.050)],k=.02,col='wood'); flat_top(s, 'wood')
    for x in np.linspace(-.34,-.21,7): s.box((x,-.027,0),(.003,.026,.026),(0,0,18),k=.003,op='cut',col='dark',rd=0)
    for x in (-.29,.27): balloons(s, x, .82)
    def grain(s, V, N, C): return mixc(C*(1+.10*np.sin(V[:,1]*260+3*noise3(V*[2,6,6],2,1)))[:, None], s.pal['navy'], s.reg['wood']*(np.abs(V[:,0]-.10) < .012))
    sculpted(n, s, .0062, pattern=grain, chisel=.12, dab=.035, dab_n=.4)

class Pile:
    """Quads and triangles with a color each, for scenery cut from flat planes."""
    def __init__(s): s.V, s.N, s.F, s.C = [], [], [], []
    def face(s, p, c, out=None):
        p = np.array(p, float); n = np.cross(p[1]-p[0], p[2]-p[0]); n /= np.linalg.norm(n)+1e-9; k = len(s.V)
        if out is not None and n @ out < 0: n = -n
        s.V += list(p); s.N += [n]*len(p); s.C += [c]*len(p); s.F.append([k,k+1,k+2,k+(3 if len(p) > 3 else 2)])
    def box(s, x0, x1, y0, y1, z0, z1, c):
        c = L(c) if isinstance(c, str) else c; v = lambda i, j, k: ((x0,x1)[i],(y0,y1)[j],(z0,z1)[k])
        for q in (((0,0,1),(1,0,1),(1,1,1),(0,1,1)), ((0,1,1),(1,1,1),(1,1,0),(0,1,0)), ((0,0,0),(0,0,1),(0,1,1),(0,1,0)), ((1,0,1),(1,0,0),(1,1,0),(1,1,1))): s.face([v(*i) for i in q], c)
    def blob(s, c, r, col, k=6):
        """A gem with k sides."""
        c, r = np.array(c, float), np.ones(3)*r; a = np.arange(k)*2*np.pi/k; ring = lambda y, w: c+np.stack([np.cos(a)*w, 0*a+y, np.sin(a)*w], 1)*r; lo, hi = ring(-.45,.85), ring(.45,.85)
        for i in range(k):
            j = (i+1) % k; s.face([lo[i],lo[j],hi[j],hi[i]], col, lo[i]+hi[j]-2*c)
            for y, e in ((1,hi), (-1,lo)): s.face([e[i],e[j],c+r*[0,y,0]], col, e[i]+e[j]-2*c+[0,y,0])
    def save(s, n): store(n, s.V, s.F, s.C, s.N)

def monster_wall(n):
    """Left field: green tin plates, a ladder that nobody needs, and the seats on top."""
    g = np.random.default_rng(5); p = Pile(); c = L('#2f7a50')
    for i in range(16):
        for j in range(9): x, y = 3.2-2.4*(i+1), -12+2.4*j; p.box(x+.03, x+2.37, y+.03, min(y+2.37, TOP), -15, -13.5+g.uniform(0,.03), c*g.uniform(.86,1.12))
    p.box(-35,3.2,-12,TOP,-15,-13.55,'#173f2c'); p.box(-35,3.3,TOP,TOP+.22,-15.1,-13.3,'#d8c060'); p.box(3.0,3.4,-12,TOP+.2,-15,-13.3,'#e8c840')
    for x in (-.35,.35): p.box(1.2+x-.05, 1.2+x+.05, -12, TOP+.3, -13.4, -13.3, '#e0dcc8')
    for y in np.arange(-6, TOP+.2, .45): p.box(.85, 1.55, y, y+.08, -13.4, -13.32, '#e0dcc8')
    for i in range(3): p.box(-35, 3.2, TOP-.5, TOP+.2+.75*i, -16.4-1.3*i, -15.1-1.3*i, c*(.9-.12*i))
    p.save(n)
def bleachers(n):
    """The rest of the outfield: a low wall and rows of green seats, except for one red one (row 37, seat 21; 502 feet from home)."""
    p = Pile(); p.box(3.3,40,-12,1.5,-16,-14.6,'#2a6e49'); p.box(3.3,40,1.5,1.68,-16,-14.5,'#e8c840'); g = np.random.default_rng(6)
    for i in range(9):
        y, z = 1.2+.62*i, -16-1.25*i; p.box(3.3, 44, -12, y, z-1.25, z, '#8d9a94' if i % 2 else '#7f8d88')
        for k in range(38): x = 3.75+k*1.04; p.box(x-.4, x+.4, y, y+.46, z-1.05, z-.92, '#e0201c' if (i, k) == (6, 6) else L('#2c7d58')*g.uniform(.85,1.15))
    p.save(n)
def outfield(n):
    p = Pile()
    for i in range(28): p.box(-42+3*i, -39+3*i, -9, -3.4, -12, -4.6, '#6aa844' if i % 2 else '#589838')
    p.box(-42,42,-9,-3.4,-14.6,-12,'#bb7a4c'); p.box(-42,42,-10,-3.8,-4.7,-4.5,'#8a4430'); p.save(n)
def critter(p, g, x, y, z, k):
    """A fan: a bear, a cat, a rabbit, a dog or a duck, from the belly up."""
    kind = g.choice(5, p=(.25,.25,.2,.2,.1)); c = L('#f2ead0' if kind == 4 else FUR[g.integers(len(FUR))])*g.uniform(.85,1.15); d = c*.6; v = lambda a, b, e: (x+a*k, y+b*k, z+e*k)
    p.blob(v(0,.34,0), np.array([.30,.40,.24])*k, c); p.blob(v(0,.86,.05), np.array([.27,.25,.24])*k, c, 7)
    for a in (-1, 1):
        if kind == 0: p.blob(v(a*.20,1.07,0), .10*k, d, 5)
        elif kind == 1: p.face([v(a*.05,1.05,.05),v(a*.25,1.0,.05),v(a*.21,1.33,0)], d, (0,0,1))
        elif kind == 2: p.blob(v(a*.11,1.31,0), np.array([.065,.32,.05])*k, c, 5)
        elif kind == 3: p.blob(v(a*.28,.82,.03), np.array([.07,.21,.10])*k, d, 5)
        p.face([v(a*.11-.035,.87,.30),v(a*.11+.035,.87,.30),v(a*.11+.035,.96,.29),v(a*.11-.035,.96,.29)], L('#1c1416'), (0,0,1))
    if kind == 4: p.blob(v(0,.80,.30), np.array([.13,.05,.14])*k, L('#f0952c'), 5)
    else: p.blob(v(0,.79,.24), np.array([.11,.085,.09])*k, np.minimum(c*1.5, .9), 5)
    if g.random() < .13:
        q = g.choice([-1,1])*.36; p.box(x+(q-.02)*k, x+(q+.02)*k, y+.4*k, y+1.75*k, z, z+.03, '#e8dcc0'); p.face([v(q,1.75,.02),v(q,1.40,.02),v(q+.62,1.57,.02)], L(['#d8362e','#ffcf2e','#f6efe0','#3a62b8'][g.integers(4)]), (0,0,1))
def crowd(n):
    g = np.random.default_rng(9); p = Pile()
    for i in range(2):
        for x in np.arange(-24, 2.8, 1.04): critter(p, g, x+g.uniform(-.1,.1), TOP+.15+.75*i, -15.6-1.3*i, g.uniform(.95,1.2)) if g.random() < .92 else None
    for i in range(9):
        for k in range(26):
            if (i, k) != (6, 6) and g.random() < .84: critter(p, g, 3.75+k*1.04+g.uniform(-.1,.1), 1.2+.62*i, -16.6-1.25*i, g.uniform(.9,1.15))
    p.save(n)
def skyline(n):
    """Back Bay: brownstones, the tall one with a crown and the one made of sky."""
    g = np.random.default_rng(3); p = Pile(); w = Pile()
    def tower(x, r, y, z, c, dx=1.5, dy=1.5, lit=.3, win=.42):
        p.box(x-r, x+r, -25, y, z-6, z, c)
        for a in np.arange(x-r+dx*.6, x+r-dx*.3, dx):
            for b in np.arange(y-dy, -8, -dy):
                if g.random() < lit: w.box(a-dx*win*.5, a+dx*win*.5, b-dy*.28, b+dy*.28, z, z+.05, ['#ffe2a0','#fff2cc','#ffc878'][g.integers(3)])
    x = -48.
    while x < 60: r = g.uniform(2.0,4.0); tower(x+r, r, g.uniform(3.5,8.5), -48-g.uniform(0,6), ['#a05a48','#8a4c44','#b4745a','#94584a'][g.integers(4)], 1.5, 1.9, .34); x += 2*r+g.uniform(-.3,.5)
    tower(17, 3.6, 19, -70, '#8f97a8', 1.2, 1.2, .3); p.box(14.4,19.6,19,20.6,-75,-70.6,'#7f8798'); p.box(16.9,17.1,20.6,26,-73,-72.8,'#7f8798'); tower(29, 2.8, 22, -74, '#7fb0d8', 1.4, 1.1, .12, .8); tower(-3, 4, 14, -78, '#a0a4b8'); tower(-22, 4, 17, -80, '#9aa0b8'); tower(7.5, 2.8, 12, -66, '#b09a98')
    p.save(n); w.save(n+'_w')
def light_towers(n):
    p = Pile(); w = Pile()
    for x, z, y in ((8.5,-31,13.0), (24,-33,13.8), (-19,-30,14.0)):
        for a in (-1.1, 1.1): p.box(x+a-.13, x+a+.13, -12, y, z-.3, z, '#5a7068')
        for b in np.arange(2, y-1, 2.2): p.box(x-1.1, x+1.1, b, b+.14, z-.2, z-.05, '#5a7068')
        p.box(x-3.0, x+3.0, y-.3, y+3.1, z-.4, z, '#3e544c')
        for i in range(6):
            for j in range(3): w.blob((x-2.4+.96*i, y+.35+1.02*j, z+.1), (.36,.36,.12), L('#fff6d8'), 8)
    p.save(n); w.save(n+'_w')
def foul_pole(n):
    p = Pile(); p.box(12.3,12.54,-12,17,-9.6,-9.36,'#ffd23a'); p.box(11.5,12.3,5,16.5,-9.5,-9.46,'#e8b830'); p.save(n)
MADE = dict(fw_deck=infield, fw_frank=frank, fw_roll=lobster_roll, fw_bat=bat, fw_wall=monster_wall, fw_stands=bleachers, fw_field=outfield, fw_crowd=crowd, fw_city=skyline, fw_lights=light_towers, fw_pole=foul_pole)
def make():
    for n, f in MADE.items():
        if not os.path.exists(f'mesh/{n}.npz'): f(n)
