from kit import *; import sys
from PIL import ImageDraw, ImageFont
FL = dict(furry=())
def rockdeck(n, P, w, d=.26, depth=.55, seed=0, top='top', body='rock', taper=.72, under=6, pat=None, cs=.2, round_=False):
    """A plateau built from packed boulders, flat top at y=0, half-width w (1 unit = 6 m)."""
    g = np.random.default_rng(seed); s = Sculpt(P); s.box((0,-depth*.5,0),(w*.95,depth*.5,d*.86),k=.05,col=body,rd=.08); s.box((0,-depth*1.3,0),(w*taper*.92,depth*.6,d*.75),k=.12,col=body,rd=.1)
    for row in range(3):
        y = -depth*(.28+.52*row); ww = w*(1 if row < 1 else taper+(1-taper)*(2-row)*.5); x = -ww
        while x < ww:
            bw = g.uniform(.13,.30); c = (min(x+bw,ww-bw*.55),y+g.uniform(-.05,.05),d*.62+g.uniform(-.04,.05)); r = (bw*1.06,depth*g.uniform(.27,.40),d*g.uniform(.38,.50)); q = (g.uniform(-10,10),g.uniform(-16,16),g.uniform(-13,13)); col = body if g.random() < .62 else 'rock2'
            s.ell(c,np.array(r)*1.22,q,k=.02,col=col) if round_ else s.box(c,r,q,k=.014,col=col,rd=.035); x += bw*1.75
    for i in range(under): x = g.uniform(-w*.6,w*.6); s.cone((x,-depth*1.4,g.uniform(-.1,.1)),(x*.8,-depth*(2.1+g.uniform(0,.7)),0),.24,.06,k=.08,col='rock2')
    s.box((0,.4,0),(w*1.6,.4,1),k=.012,op='cut',col=top,rd=0); s.box((0,-.018,0),(w,.018,d*1.02),k=.03,col=top,rd=.014)
    sculpted(n, s, .0125, pattern=pat, chisel_size=cs); return n
def slab(n, P, w, body='rock', top='top', d=.13, th=.05, seed=1):
    g = np.random.default_rng(seed); s = Sculpt(P); s.box((0,-th,0),(w,th*.95,d),k=.03,col=body,rd=.03)
    for i in range(int(w*22)): s.box((g.uniform(-w*.85,w*.85),-th*g.uniform(1.0,1.9),g.uniform(-.6,.6)*d),(g.uniform(.05,.10),th*.7,.07),(g.uniform(-10,10),g.uniform(-20,20),g.uniform(-14,14)),k=.03,col=body,rd=.015)
    s.box((0,.2,0),(w*1.5,.2,.6),k=.01,op='cut',col=top,rd=0); s.box((0,-.010,0),(w,.010,d*1.02),k=.012,col=top,rd=.008); sculpted(n, s, .0085, chisel_size=.09, dab=.05); return n
def peak(n, P, seed, snow=.35):
    g = np.random.default_rng(seed); s = Sculpt(P); s.cone((0,-.4,0),(0,1.0,0),.95,.03,k=.1,col='rock')
    for i in range(9): a = g.uniform(0,6.3); r = g.uniform(.35,.95); s.cone((r*np.cos(a),-.4,r*np.sin(a)*.6),(r*.45*np.cos(a),g.uniform(.25,.75),r*.3*np.sin(a)),.45,.02,k=.05,col='rock')
    sculpted(n, s, .022, pattern=lambda s, V, N, C: mixc(C, s.pal['snow'], smooth(snow-.12,snow+.12,V[:,1]*.7+.35*N[:,1]+.22*noise3(V,3,seed))), chisel=1.0, chisel_size=.22, dab_n=1.0); return n
def puffs(n, seed, h, w, col='#f4f2ee', sh='#b9c3d2'):
    g = np.random.default_rng(seed); s = Sculpt(dict(a=col, b=sh))
    for i in range(30): t = (i/29)**.8; r = w*(.30+.9*t)*g.uniform(.6,1.1); s.ell((g.uniform(-1,1)*w*(.12+.95*t)+.12*t*t*h,t*h,g.uniform(-1,1)*w*.5*t),r*np.array([1,.85,.9]),k=.06,col='a' if i % 4 else 'b')
    s.build(.018).paint(furry=('a','b'), clump=.10, clump_h=.03, stretch=1.3, contrast=.6, chisel=.3).save(f'mesh/{n}.npz'); return n
def berg(n):
    s = Sculpt(dict(rock='#6fa4e0', snow='#eef3ff')); g = np.random.default_rng(8)
    for c, r, q in (((0,.25,0),(.42,.42,.32),(6,20,9)),((.42,.10,.05),(.34,.26,.28),(-6,-18,-12)),((-.42,.05,.08),(.30,.24,.26),(4,30,16)),((.10,.62,-.05),(.20,.26,.18),(10,40,-14)),((-.12,-.05,.2),(.5,.16,.25),(0,8,3))): s.box(c,r,q,k=.02,col='rock',rd=.02)
    sculpted(n, s, .018, pattern=lambda s, V, N, C: mixc(C, s.pal['snow'], smooth(.25,.65,N[:,1]+.1*noise3(V,4,1))), chisel=1, chisel_size=.2, dab_n=1.0); return n
def pine(n, seed, col): 
    g = np.random.default_rng(seed); s = Sculpt(dict(a=col[0], b=col[1], t='#4a3628')); s.cone((0,0,0),(0,1.7,0),.05,.012,col='t'); s.cone((0,1.45,0),(0,1.95,0),.085,.006,k=.03,col='a')
    for i in range(11): y = .28+i*.135; r = .36*(1-i/11.2); [s.cone((0,y+.10,0),(r*np.cos(a),y-.05,r*np.sin(a)),.055,.012,k=.03,col='a' if j % 2 else 'b') for j, a in enumerate(np.linspace(0,6.28,8,endpoint=False)+g.uniform(0,1))]
    s.build(.017).paint(furry=('a','b'), clump=.05, clump_h=.02, chisel=.3).save(f'mesh/{n}.npz'); return n
def boxes(n, seed, cnt, xr, zr, hr, wall, wins, y0=-14, lit=.34):
    """City blocks plus a separate glowing-window mesh."""
    g = np.random.default_rng(seed); B0 = [[], [], [], []]; W = [[], [], [], []]; w = L(wall)
    def q(B, p, c, nn): k = len(B[0]); B[0] += p; B[1].append([k,k+1,k+2,k+3]); B[2] += [c]*4; B[3] += [nn]*4
    for _ in range(cnt):
        x, z, a, d, h = g.uniform(*xr), g.uniform(*zr), g.uniform(1.4,3.4), g.uniform(1.4,3), g.uniform(*hr); c = w*g.uniform(.6,1.5); x0, x1, z1, z0 = x-a, x+a, z+d, z-d
        q(B0,[(x0,y0,z1),(x1,y0,z1),(x1,h,z1),(x0,h,z1)],c,(0,0,1)); q(B0,[(x1,y0,z1),(x1,y0,z0),(x1,h,z0),(x1,h,z1)],c*.8,(1,0,0)); q(B0,[(x0,y0,z0),(x0,y0,z1),(x0,h,z1),(x0,h,z0)],c*.8,(-1,0,0)); q(B0,[(x0,h,z1),(x1,h,z1),(x1,h,z0),(x0,h,z0)],c*1.3,(0,1,0))
        nx = int(a*2/.62)
        for i in range(nx):
            for j in range(int((h-y0)/.95)):
                if g.random() < lit: wx, wy = x0+.2+i*(2*a-.3)/nx, h-.8-j*.95; q(W,[(wx,wy,z1+.02),(wx+.36,wy,z1+.02),(wx+.36,wy+.5,z1+.02),(wx,wy+.5,z1+.02)],L(wins[g.integers(len(wins))])*g.uniform(.3,1),(0,0,1))
    store(n, *B0); store(n+'_w', *W); return n
def sign(n, text, size, col, stroke=3, font='/usr/share/fonts/truetype/fonts-japanese-gothic.ttf', px=110, vertical=True):
    f = ImageFont.truetype(font, px); rows = list(text) if vertical else [text]; bb = [f.getbbox(r) for r in rows]; w = max(b[2] for b in bb)+20; im = Image.new('L', (w, px*len(rows)+20), 0); d = ImageDraw.Draw(im)
    for i, r in enumerate(rows): d.text((10, 6+i*px), r, 255, font=f, stroke_width=stroke)
    M = np.array(im) > 128; k = size/M.shape[0]; ys, xs = np.nonzero(M); V = []; c = L(col)
    for y, x in zip(ys, xs): X, Y = (x-M.shape[1]/2)*k, (M.shape[0]/2-y)*k; V += [(X,Y,0),(X+k,Y,0),(X+k,Y+k,0),(X,Y+k,0)]
    store(n, V, np.arange(len(V)).reshape(-1, 4), [c]*len(V), [(0,0,1)]*len(V)); return n
def run(name, m, li, amb, bg, c=None, pts=None, **fx):
    S = SIZE; c = c or cam(19,0,2.3); o = f'out/{name}.png'; shoot(m, o, c['yaw'], c['elev'], c['at'], c['dist'], S, c['fov'], SAMP, li, ground=False, ambient=amb, threads=2, points=pts or []); finish(np.array(Image.open(o)), bg(S), o.replace('.png','.jpg'), r=2 if S[1] < 800 else 3, **fx)
hz = lambda col, f, low=None, y0=-9, y1=7: dict(col=hexc(col).tolist(), f=f, low=low if low is not None else f, y0=y0, y1=y1)
def flat(n, col, y, z0=6, z1=-90, w=90): return quad(n, [(-w,y,z0),(w,y,z0),(w,y,z1),(-w,y,z1)], col)

def serengeti():
    P = dict(rock='#b5744a', rock2='#8f5236', top='#d79a58', bark='#5a3a2c'); rockdeck('se_deck', P, 1.42, seed=3, cs=.26, taper=.8, round_=True); slab('se_ledge', P, .27, seed=4)
    s = Sculpt(P); s.chain([(.0,-.1,0,.07),(.03,.30,0,.05),(-.10,.62,0,.04),(-.34,.80,.03,.02)],k=.04,col='bark'); s.chain([(.03,.30,0,.045),(.20,.58,-.03,.035),(.42,.80,0,.018)],k=.04,col='bark'); s.chain([(.14,.48,0,.03),(.10,.80,.04,.015)],k=.03,col='bark'); sculpted('se_acacia', s, .009, dab=.04, chisel_size=.07)
    leaves('se_can', [((x,0+.12*np.sin(x*3),z),(.85,.24,.75)) for x in np.linspace(-2.1,2.1,6) for z in (-.6,.5)], 520, .22, ['#2e2a1c','#5c5426','#9a8a34','#e0b64a'], 1, .1)
    s = Sculpt(dict(fur='#3a2a28')); s.chain([(-.5,.75,0,.17),(0,.80,0,.19),(.35,.92,0,.22)],k=.1); s.chain([(.4,.95,0,.15),(.68,.86,0,.11),(.86,.66,0,.07)],k=.06); s.chain([(.68,.96,.02,.03),(.72,1.02,.18,.03),(.66,1.16,.20,.01)],k=.01); s.chain([(.68,.96,-.02,.03),(.72,1.02,-.18,.03),(.66,1.16,-.20,.01)],k=.01)
    for a, b, z in ((.35,.62,.1),(.38,.10,-.1),(-.5,-.85,.1),(-.46,-.15,-.1)): s.chain([(a,.7,z,.08),((a+b)/2+.05,.36,z,.045),(b,.05,z,.03)],k=.04)
    s.chain([(-.62,.80,0,.03),(-.85,.60,0,.03),(-.9,.4,0,.01)],k=.02); s.chain([(.45,.75,0,.07),(.5,.55,0,.01)],k=.04); sculpted('se_gnu', s, .03); puffs('se_dust', 3, .55, .6, '#f0b878', '#c98452')
    g = np.random.default_rng(2); blades('se_grass', [(g.uniform(-8.3,8.3),-.03,g.choice([-1.5,1.45])+g.uniform(-.1,.1)) for _ in range(300)], .42, .05, ['#d9a040','#b87a34','#e8bf5c'], 1); flat('se_plain','#c77a3c',-4.0)
    m = [put('se_deck',scale=6), put('se_grass'), put('se_ledge',(-6.2,2.6,0),6), put('se_acacia',(4.6,0,-2.2),6.0), put('se_can',(4.7,5.0,-1.2),1.12), put('se_plain',haze=hz('#f2a254',.45))]
    for x, z, k in ((-14,-26,1.0),(17,-34,1.3),(-4,-48,1.5),(9,-58,1.6),(-26,-52,1.6)): m += [put('se_acacia',(x,-4,z),6*k,haze=hz('#e8854a',.55+abs(z)/200)), put('se_can',(x,-4+5*k,z),1.25*k,haze=hz('#e8854a',.55+abs(z)/200))]
    for i in range(15): x = -21+i*2.7+g.uniform(-.7,.7); z = -27-g.uniform(0,7); m += [put('se_gnu',(x,-3.9+g.uniform(0,.8),z),2.7,haze=hz('#c8603a',.30)), put('se_dust',(x-2.2,-4.7,z-.4),2.3,haze=hz('#f6b468',.62))]
    m += [fighter('rhino',-2.4,k=1.0), fighter('chimp',2.6,face=-1)]
    run('serengeti', m, [['SUN',[7,3.6,2.5],[0,0,0],3.9,[1,.66,.36],2],['AREA',[7,5,-9],[0,1,0],1500,[1,.45,.25],6],['AREA',[-7,5,9],[0,1,0],500,[.50,.45,.85],7]], [[.42,.30,.42],.9], lambda S: sky(S,[(0,'#4b2f5e'),(.22,'#a8405a'),(.42,'#f07a3c'),(.62,'#ffc060'),(1,'#f0a050')],(.70,.50),'#fff0b0',.20,1.0,clouds=.5,cc='#ff9a5c',cy=(.05,.42)), motes=50, mote='#ffd080')
def arctic():
    P = dict(rock='#6fa8d6', rock2='#3f6fb0', top='#eaf0fb', snow='#eef2ff'); rockdeck('ar_deck', P, 1.5, seed=6, cs=.30, taper=.86, depth=.42, under=9); slab('ar_floe', P, .30, seed=7, th=.07); berg('ar_berg'); mountain('ar_mt', 5, '#3f4486', '#e6dcf6', .22); flat('ar_sea','#2a3a78',-5.2)
    s = Sculpt(dict(c='#0c1c4a')); pts = [(-.02,-.10,.0),(.10,0,.09),(.05,0,.20),(.2,0,.27)]; 
    m = [put('ar_deck',scale=6), put('ar_floe',(-11.6,-.9,0),6), put('ar_floe',(11.8,.5,-.3),5.4,180), put('ar_sea',mat='wet',haze=hz('#8f7ac8',.25))]
    for x, z, k, a, f in ((-15,-20,5,0,.35),(12,-26,7,60,.42),(-3,-44,8,20,.55),(24,-40,9,120,.55)): m.append(put('ar_berg',(x,-4.4,z),k*1.15,a,haze=hz('#a48fd6',f*.55,f+.15,-6,1)))
    for x, z, k, a in ((-24,-72,20,0),(7,-85,26,0),(38,-76,20,0)): m.append(put('ar_mt',(x,-5,z),k,a,haze=hz('#a88fd8',.38,.80,-6,9)))
    m += [fighter('wolverine',-2.8,k=1.12), fighter('grizzly',2.9,face=-1,k=1.02)]
    def bg(S):
        im = sky(S,[(0,'#1c1b52'),(.3,'#4a3a90'),(.55,'#b478b8'),(.72,'#f0a8a8'),(1,'#8f7ac8')],(.25,.62),'#ffd0b8',.22,.7); W, H = S; X, Y = np.meshgrid(np.arange(W)/W, np.arange(H)/H)
        for k, (y0, c, a) in enumerate(((.20,'#5cf0b8',.75),(.32,'#50c8f0',.45),(.12,'#b070f0',.35))): yy = y0+.06*np.sin(X*5+k*2)+.03*np.sin(X*13+k); str_ = .6+.4*np.sin(X*90+8*np.sin(X*7+k)); q = np.exp(-np.maximum(Y-yy,0)*60)*0+smooth(yy-.22,yy,Y)*smooth(yy+.03,yy,Y)*str_*a; im = 1-(1-im)*(1-q[...,None]*hexc(c))
        return im.astype(np.float32)
    run('arctic', m, [['SUN',[-6,5,4],[0,0,0],2.6,[1,.74,.74],3],['AREA',[2,9,-9],[0,1,0],1900,[.35,1,.75],7],['AREA',[7,5,9],[0,1,0],600,[.55,.6,1],7]], [[.40,.40,.75],.9], bg, motes=260, mote='#eef0ff', vig=.35)
    im = cv2.imread('out/arctic.jpg'); H, W = im.shape[:2]; g = np.random.default_rng(4); q = np.zeros((H,W),np.float32)          # the gust
    for _ in range(46): x, y, l = g.uniform(-.1,1)*W, g.uniform(.12,.72)*H, g.uniform(.05,.22)*W; p = np.array([[x+l*t,y+7*np.sin(t*5+x)] for t in np.linspace(0,1,16)],np.int32); cv2.polylines(q,[p],False,float(g.uniform(.12,.42)),int(g.choice([1,1,2])),cv2.LINE_AA)
    cv2.imwrite('out/arctic.jpg', (255*(1-(1-im/255.)*(1-cv2.GaussianBlur(q,(0,0),1)[...,None]))).astype(np.uint8), [1,93])
def himalaya():
    P = dict(rock='#5f6a8c', rock2='#454d70', top='#eef1fa', snow='#f4f2fb', rope='#7a5a40'); rockdeck('hi_deck', P, .95, seed=9, cs=.22, taper=.66, depth=.62, under=8); slab('hi_l', P, .26, seed=2); mountain('hi_p1', 8, '#55588e', '#ffe2da', .20); mountain('hi_p2', 13, '#4c5288', '#ffd2ca', .24, 6)
    cols = ['#2f62c0','#f2f0ea','#c8342c','#2f8a50','#eec03a']; V, F, C, N = [], [], [], []
    for (a, b, sag, cnt) in (((-10.5,7.4,-3),(4.5,6.0,-2.2),1.5,30),((-2,8.6,-4),(12,5.2,-2.5),1.7,28)):
        a, b = np.array(a), np.array(b)
        for i in range(cnt): t = (i+.5)/cnt; p = a*(1-t)+b*t-np.array([0,sag*4*t*(1-t),0]); k = len(V); d = (b-a)/cnt*.42; V += [p-d,p+d,p+d*.9+[.10,-.52,.10*(i%2)],p-d*.9+[.10,-.50,.1]]; F.append([k+3,k+2,k+1,k]); C += [L(cols[i%5])]*4; N += [(0,.3,.95)]*4
    store('hi_flags', V, F, C, N)
    m = [put('hi_deck',scale=6), put('hi_l',(-7.4,1.9,0),6), put('hi_l',(7.6,3.1,0),6,180), put('hi_flags')]
    for n, x, z, k, a, f in (('hi_p1',-15,-32,17,0,.10),('hi_p2',15,-44,23,0,.20),('hi_p1',0,-74,36,0,.36),('hi_p2',-40,-66,28,0,.40),('hi_p1',44,-72,30,0,.42)): m.append(put(n,(x,-9,z),k,a,haze=hz('#9db4ec',f,f+.55,-10,7)))
    gg = np.random.default_rng(3); s = Sculpt(dict(a='#ffffff', b='#d4def4'))
    for i in range(34): s.ell((gg.uniform(-2.2,2.2),gg.uniform(-.06,.10),gg.uniform(-.3,.3)),(gg.uniform(.18,.40),gg.uniform(.10,.20),.22),k=.05,col='a' if i % 3 else 'b')
    s.build(.022).paint(furry=('a','b'), clump=.10, clump_h=.02, stretch=1.3, contrast=.6, chisel=.3).save('mesh/hi_cloud.npz')
    for x, y, z, k, f in ((-3,-7.0,-14,6,.25),(9,-6.4,-20,7,.35),(-14,-6.2,-24,7,.35),(2,-7.5,-34,11,.5)): m.append(put('hi_cloud',(x,y,z),k,haze=hz('#dfe6fa',f)))
    m += [fighter('eagle',-2.4,1.2,k=1.0), fighter('puma',2.0,face=-1,k=1.0)]
    run('himalaya', m, [['SUN',[-7,5,3.5],[0,0,0],3.6,[1,.78,.70],2],['AREA',[6,6,-9],[0,1,0],1200,[.6,.75,1],6],['AREA',[7,4,9],[0,1,0],520,[.55,.65,1],7]], [[.40,.50,.85],.95], lambda S: sky(S,[(0,'#1f4fae'),(.35,'#4f8ae0'),(.62,'#b8d0f4'),(.8,'#ffd6cc'),(1,'#d8dcf4')],clouds=.75,cc='#ffeee8',cy=(.35,.85),seed=6), motes=120, mote='#ffffff')
def outback():
    P = dict(rock='#c4512c', rock2='#8f3423', top='#e08a4a', bark='#efe6d8'); 
    def strata(s, V, N, C): b = np.sin(V[:,1]*46+2.2*noise3(V,2,3)); return C*(1+.20*b*smooth(.75,.3,np.abs(N[:,1])))[:,None]
    rockdeck('ou_a', P, .62, seed=5, cs=.16, taper=.95, depth=.75, under=0, pat=strata, d=.30); rockdeck('ou_b', P, .62, seed=8, cs=.16, taper=.95, depth=.75, under=0, pat=strata, d=.30)
    s = Sculpt(P); g = np.random.default_rng(4)
    for i in range(26): x = g.uniform(-1.6,1.6); s.box((x,g.uniform(-.8,.35)-.12*abs(x),g.uniform(-.2,.2)),(g.uniform(.2,.5),g.uniform(.10,.4),.3),(0,g.uniform(-18,18),g.uniform(-3,3)),k=.03,col='rock' if i%2 else 'rock2',rd=.03)
    sculpted('ou_wall', s, .022, pattern=strata, chisel_size=.2); s = Sculpt(P); s.chain([(-.42,-.04,0,.045),(.0,-.045,.02,.05),(.42,-.035,0,.04)],k=.03,col='bark'); s.chain([(.2,-.04,.02,.03),(.32,.05,.10,.02),(.36,.12,.14,.006)],k=.02,col='bark'); s.box((0,.1,-.03),(.6,.1,.09),k=.01,op='cut',col='bark',rd=0); s.box((0,-.012,0),(.40,.012,.09),k=.02,col='bark',rd=.01); sculpted('ou_log', s, .008, dab=.05, chisel_size=.08)
    s = Sculpt(P); s.chain([(0,-.1,0,.075),(.05,.35,0,.05),(-.05,.7,0,.04),(.1,1.05,0,.02)],k=.04,col='bark'); s.chain([(.03,.42,0,.04),(.28,.75,0,.028),(.42,.98,0,.012)],k=.03,col='bark'); sculpted('ou_gum', s, .011, dab=.05, chisel_size=.08); leaves('ou_leaf', [((x,y,0),(.8,.45,.7)) for x, y in ((-.6,0),(.5,.5),(1.6,.1),(.2,-.3),(2.3,-.2))], 420, .34, ['#28422f','#4f7040','#8fa254','#cfc46a'], 3, .9, .22)
    flat('ou_water','#1f8f94',-4.6); gg = np.random.default_rng(1); blades('ou_spin', [(q*gg.uniform(2.3,8.9),-.03,gg.choice([-1.6,1.62])) for q in (-1,1) for _ in range(120)], .42, .04, ['#cdb35a','#a8953e'], 1)
    m = [put('ou_a',(-5.65,0,0),6), put('ou_b',(5.65,0,0),6), put('ou_log',(0,2.5,0),6), put('ou_spin'), put('ou_water',mat='wet',haze=hz('#46b8b0',.25)), put('ou_gum',(-8.0,0,-1.6),5.2), put('ou_leaf',(-8.3,5.6,-1.6),.95), put('ou_wall',(-14,.5,-13),7.5,20,haze=hz('#f0a070',.18,.35)), put('ou_wall',(14,1.5,-15),8,-25,haze=hz('#f0a070',.22,.40)), put('ou_wall',(-4,.5,-34),9,8,haze=hz('#f4b890',.50,.62)), put('ou_wall',(13,1,-46),10,-8,haze=hz('#f6c4a0',.62,.72))]
    m += [fighter('kangaroo',-5.0,k=1.02), fighter('croc',5.4,face=-1,k=.92)]
    run('outback', m, [['SUN',[4,10,5],[0,0,0],4.1,[1,.93,.80],2],['AREA',[-6,6,-9],[0,1,0],900,[.5,.9,1],6],['AREA',[-7,2,9],[0,1,0],380,[.5,.8,.9],7]], [[.45,.55,.65],.85], lambda S: sky(S,[(0,'#1f86c8'),(.4,'#5cc0dc'),(.7,'#c8e8dc'),(1,'#f0dcc0')],clouds=.5,cc='#ffffff',cy=(.08,.5),seed=3), motes=30, mote='#ffe0b0')
def yellowstone():
    P = dict(rock='#d09a62', rock2='#a8602f', top='#e8c892', orange='#dc6a22', yellow='#ecc045', aqua='#27b8b8', bark='#8a6a50'); 
    def rings(s, V, N, C):
        r = np.hypot(V[:,0]/1.35,V[:,2]*1.5)+.03*noise3(V,5,2); t = smooth(-.05,-.02,V[:,1])*smooth(.4,.8,N[:,1])
        for a, b, c in ((.0,.17,'aqua'),(.17,.22,'yellow'),(.22,.31,'orange')): C = mixc(C, s.pal[c], smooth(a-.015,a+.01,r)*smooth(b+.015,b-.01,r)*t)
        return mixc(C, s.pal['orange'], smooth(.45,.75,noise3(V*np.array([3,.5,1]),3,5))*smooth(.5,.0,N[:,1])*.75)
    rockdeck('ye_deck', P, 1.30, seed=12, cs=.14, taper=.80, depth=.40, under=8, pat=rings); slab('ye_pl', P, .33, seed=3); pine('ye_pine', 1, ('#153a34','#27564a')); puffs('ye_steam', 5, 2.1, .24, '#fbf4ea', '#c4cbe0'); mountain('ye_mt', 21, '#5f6f9c', '#eef0fa', .42); flat('ye_low','#8fae8c',-6.5)
    g = np.random.default_rng(3); m = [put('ye_deck',scale=6), put('ye_pl',(-4.6,2.4,0),6), put('ye_pl',(4.6,2.4,0),6,180), put('ye_pl',(0,4.9,0),5.6), put('ye_steam',(-.3,-.2,-3.4),5.0,haze=hz('#f6efe8',.42,.55,0,9)), put('ye_low',haze=hz('#c8c8dc',.6))]
    for i in range(34): z = -g.uniform(10,44); x = g.uniform(-1,1)*(10-z*.55); f = np.clip(.18-z/70,.2,.75); m.append(put('ye_pine',(x,-6.8,z),g.uniform(4.2,7),g.uniform(0,360),haze=hz('#a4b0d8',f*.8,min(1,f+.3),-7,3)))
    for x, z, k in ((-22,-78,24),(20,-88,30)): m.append(put('ye_mt',(x,-8,z),k,haze=hz('#b4bee6',.40,.92,-6,11)))
    for x, z, k in ((-12,-9,2.4),(12.5,-14,3)): m.append(put('ye_steam',(x,-5.5,z),k,40,haze=hz('#eceaf4',.45)))
    m += [fighter('puma',-3.6), fighter('wolverine',3.6,face=-1,k=1.12)]
    run('yellowstone', m, [['SUN',[6,7,4],[0,0,0],3.4,[1,.88,.68],3],['AREA',[-6,7,-9],[0,1,0],1300,[.8,.8,1],6],['AREA',[-7,3,9],[0,1,0],420,[.5,.8,.85],7]], [[.48,.52,.68],.95], lambda S: sky(S,[(0,'#3f66b8'),(.35,'#86a6e0'),(.62,'#f6d8c4'),(1,'#c4c6e4')],(.74,.42),'#fff0c8',.34,.8,clouds=.5,cc='#fff4ee',cy=(.05,.5),seed=9), motes=30)
def angkor():
    P = dict(rock='#6f8574', rock2='#556a60', top='#8ea58a', moss='#6f8f3a', root='#b8a183', gold='#ffb84a'); g = np.random.default_rng(6)
    s = Sculpt(P)
    for r in range(4):
        for i in range(12): x = -1.28+.233*i+(.1165 if r % 2 else 0)-.05; s.box((x,-.075-.15*r,0),(.113,.070,.27+.012*g.uniform(-1,1)+.03*r),(0,g.uniform(-2,2),g.uniform(-1,1)*(r>0)),k=.006,col='rock' if g.random() < .6 else 'rock2',rd=.016)
    s.box((0,-.33,0),(1.28,.32,.22),k=.01,col='rock2'); s.box((0,.2,0),(1.8,.2,.6),k=.004,op='cut',col='top',rd=0)
    for x in (-1.0,.75): s.chain([(x,.02,.30,.030),(x+.06,-.18,.32,.040),(x-.04,-.42,.33,.035),(x+.05,-.72,.30,.03)],k=.04,col='root'); s.chain([(x+.06,-.18,.32,.03),(x+.22,-.45,.33,.025),(x+.25,-.72,.30,.02)],k=.03,col='root')
    mp = lambda s, V, N, C: mixc(C, s.pal['moss'], smooth(.35,.75,N[:,1]+.6*noise3(V,4,2))*.6); sculpted('an_deck', s, .0115, pattern=mp, chisel=.5, chisel_size=.12)
    s = Sculpt(P); s.box((0,-.05,0),(.52,.048,.14),k=.006,col='rock',rd=.015); s.box((0,-.13,0),(.46,.035,.12),k=.006,col='rock2',rd=.012); [s.box((x,-.32,-.02),(.062,.17,.075),k=.006,col='rock',rd=.012) for x in (-.36,.36)]; [s.box((x,-.485,-.02),(.085,.035,.10),k=.006,col='rock2',rd=.012) for x in (-.36,.36)]; s.chain([(.18,.01,-.10,.02),(.44,.0,-.08,.03),(.50,-.25,-.06,.026),(.54,-.52,-.04,.03)],k=.03,col='root'); sculpted('an_gate', s, .008, pattern=mp, chisel=.4, chisel_size=.09, dab=.05)
    s = Sculpt(P); [s.box((0,.12+.0*i-.5+.34*i,0),(.52-.07*i,.18,.52-.07*i),k=.02,col='rock' if i % 2 else 'rock2',rd=.04) for i in range(4)]; [s.ell((0,.80+.17*j,0),(.30-.065*j,.12,.30-.065*j),k=.015,col='rock' if j % 2 else 'rock2') for j in range(4)]; s.cone((0,1.32,0),(0,1.62,0),.08,.015,k=.03,col='rock')                                  # serene stone face
    with s.frame((0,.22,.40)): s.ell((0,0,0),(.30,.38,.16),k=.05,col='rock'); s.both(lambda z: s.ell((z*.115,.07,.135),(.075,.022,.03),(0,0,z*-4),k=.02,col='rock2')); s.both(lambda z: s.chain([(z*.03,.125,.155,.012),(z*.12,.150,.140,.016),(z*.21,.115,.10,.010)],k=.02,col='rock')); s.chain([(0,.10,.150,.024),(0,-.04,.190,.042)],k=.03,col='rock'); s.both(lambda z: s.ell((z*.035,-.045,.18),(.03,.022,.025),k=.015,col='rock')); s.chain([(-.13,-.135,.120,.016),(-.05,-.155,.160,.026),(.05,-.155,.160,.026),(.13,-.135,.120,.016)],k=.02,col='rock'); s.chain([(-.14,-.128,.140,.005),(0,-.150,.190,.007),(.14,-.128,.140,.005)],k=.01,op='cut',col='rock2')
    sculpted('an_tower', s, .017, pattern=mp, chisel=.35, chisel_size=.12, dab=.06); leaves('an_can', [((g.uniform(-4,4),g.uniform(-.8,1),g.uniform(-1,1)),(1.8,.9,1.1)) for _ in range(9)], 700, .45, ['#0c2a2a','#17453c','#2f6a4a','#6fa060'], 2); flat('an_water','#1c5a58',-3.6)
    leaves('an_lily', [((g.uniform(-14,14),-3.5,g.uniform(-14,-1)),(.6,.02,.6)) for _ in range(40)], 6, .9, ['#2f7a50','#6fb060'], 1, 0, .95)
    if not os.path.exists('mesh/am_tree.npz'): raise SystemExit('run amazon.py a first')
    m = [put('an_deck',scale=6), put('an_gate',(0,3.35,-.4),6.6), put('an_water',mat='wet',haze=hz('#4fa08c',.18)), put('an_lily')]
    for x, z, k, a, f in ((-9.5,-12,5.4,16,.22),(10.5,-16,6.2,-18,.30),(-1,-30,8.5,0,.52),(-21,-34,8,20,.58),(20,-38,9,-14,.60)): m.append(put('an_tower',(x,-1.2,z),k,a,haze=hz('#5fb39c',f,f+.3,-5,4)))
    m += [put('am_tree',(-16,-2,-20),5,20,haze=hz('#5fb39c',.45,.7)), put('am_tree',(16.5,-2,-24),6,80,haze=hz('#5fb39c',.5,.7))]
    for x, y, z, k in ((-10,10,-8,1.1),(11,10.4,-10,1.2),(1,13,-24,1.6)): m.append(put('an_can',(x,y,z),k,haze=hz('#4f9a8a',.12-z/60)))
    m += [fighter('cobra',-3.0,k=1.05), fighter('tiger',3.0,face=-1)]
    run('angkor', m, [['SUN',[-5,8,-3.2],[0,0,0],2.2,[.70,.95,1],2],['AREA',[-5,6,9],[0,1,0],900,[.62,.90,.85],7],['AREA',[8,3,6],[0,1,0],520,[1,.70,.35],4]], [[.26,.50,.50],1.0], lambda S: sky(S,[(0,'#0f2f48'),(.35,'#1f6a70'),(.65,'#5fb39c'),(1,'#3f8a80')],(.30,.20),'#f4ffe8',.085,1.0,clouds=.4,cc='#8fd0b8',cy=(.05,.5),seed=4), pts=[[[-7.6,1.0,1.2],160,[1,.6,.2]],[[7.6,1.0,1.2],160,[1,.6,.2]]], motes=110, mote='#ffd860', rays=((.30,-.05),'#bff0dc',.30), vig=.35)
def tokyo():
    P = dict(rock='#4a4660', rock2='#35324a', top='#5c5a78', steel='#c4475a', tank='#6a7a90', dark='#1a1826', wood='#8a5a48')
    def roof(name, w, tank=None):          # a rooftop w metres either side of its middle, walls falling away below
        s = Sculpt(P); a = w/6; nx = max(3, int(round(a*7.7))); xs = np.linspace(-a*.81, a*.81, nx); s.box((0,-.10,0),(a,.10,.30),k=.01,col='rock',rd=.012); s.box((0,-1.02,-.02),(a-.045,.86,.26),k=.01,col='rock2',rd=.012)
        for y in (-.44,-.76,-1.08,-1.40):
            for x in xs: s.box((x,y,.245),(.075,.10,.02),k=.004,op='cut',col='dark',rd=.004); s.box((x,y-.105,.262),(.085,.01,.02),k=.004,col='rock',rd=.004)
        s.box((0,.2,0),(a+.5,.2,.6),k=.004,op='cut',col='top',rd=0); s.box((0,-.012,0),(a,.012,.305),k=.006,col='top',rd=.006); s.chain([(-a+.05,-.20,.30,.018),(-a+.05,-1.7,.30,.018)],k=.01,col='tank'); sculpted(name, s, .0115, chisel=.25, chisel_size=.12, dab_n=.5)
    roof('to_deck', 5.5); roof('to_side', 2.0)
    s = Sculpt(P); s.box((0,-.03,0),(.32,.028,.12),k=.004,col='steel',rd=.006); [s.cone((x,-.05,z),(x,-.52,z),.010,.010,k=.004,col='steel') for x in (-.27,.27) for z in (-.09,.09)]; [s.cone((a,-.06,z),(-a,-.50,z),.006,.006,k=.004,col='steel') for a in (-.27,.27) for z in (-.09,)]; sculpted('to_scaf', s, .006, chisel=.2, dab=.04)
    s = Sculpt(P); s.cone((0,.0,0),(0,.30,0),.20,.20,k=.01,col='tank'); s.box((0,.60,0),(.4,.12,.4),k=.004,op='cut',col='tank',rd=0); s.cone((0,.46,0),(0,.60,0),.21,.02,k=.01,col='steel'); [s.cone((.13*x,-.1,.13*z),(.15*x,-.50,.15*z),.012,.012,k=.004,col='dark') for x in (-1,1) for z in (-1,1)]; sculpted('to_tank', s, .009, chisel=.2, dab=.05)
    s = Sculpt(P); s.box((0,-.03,0),(.36,.030,.07),k=.004,col='steel',rd=.006); s.cone((-.30,0,0),(0,.55,0),.006,.006,k=.002,col='dark'); s.cone((.30,0,0),(0,.55,0),.006,.006,k=.002,col='dark'); s.cone((0,.55,0),(0,1.6,0),.007,.007,k=.002,col='dark'); sculpted('to_beam', s, .0055, chisel=.2, dab=.04)
    boxes('to_c1', 3, 26, (-26,26), (-30,-14), (-4,6), '#2a2350', ['#ffd890','#ff8fc0','#7fe0ff','#fff0d0']); boxes('to_c2', 5, 44, (-46,46), (-64,-40), (-2,15), '#3a2a6a', ['#ffb0d8','#90d8ff','#ffe0a0'], lit=.42)
    sign('to_s1','猛獣',4.6,'#ff2f86',3); sign('to_s2','拉麺',3.2,'#2fe0ff',3); quad('to_b1',[(-1.5,-2.7,0),(1.5,-2.7,0),(1.5,2.7,0),(-1.5,2.7,0)],'#1c1030')
    m = [put('to_deck',scale=6), put('to_side',(-10.5,-1,0),6), put('to_side',(10.5,-1,0),6), put('to_scaf',(3.4,2.8,0),5.4), put('to_scaf',(-3.4,2.8,0),5.4), put('to_beam',(0,5.1,0),6), put('to_tank',(-11.3,1.25,-.9),4.6), put('to_c1',(0,0,-4),haze=hz('#5a3a98',.10,.75,-15,3)), put('to_c1_w',(0,0,-4),mat='glow',glow=1.5), put('to_c2',(0,0,-4),haze=hz('#7a48b0',.45,.9,-15,10)), put('to_c2_w',(0,0,-4),mat='glow',glow=.7), put('to_b1',(10.7,3.3,-1.5),1.0,-8), put('to_s1',(10.7,3.3,-1.4),1.0,-8,mat='glow',glow=5), put('to_b1',(-7.0,4.4,-6),.8,14), put('to_s2',(-7.0,4.4,-5.9),1.0,14,mat='glow',glow=4)]
    m += [fighter('cassowary',-6.6,1.1), fighter('gorilla',1.5,face=-1)]
    run('tokyo', m, [['SUN',[-2,8,5],[0,0,0],.9,[.65,.65,1],4],['AREA',[10.5,6,-3.5],[2,0,0],3000,[1,.16,.50],4],['AREA',[-12,5,-3.5],[-2,0,0],2600,[.15,.80,1],4],['AREA',[-1,4.5,10],[0,1,0],1900,[.86,.80,1],5]], [[.34,.28,.62],.75], lambda S: sky(S,[(0,'#120c34'),(.4,'#3a2070'),(.7,'#a0408f'),(1,'#5a3a98')],(.6,.75),'#ff7ab0',.45,.6), c=cam(28.5,0,1.7), rain=430, vig=.35, bloom=.6)
def fenway():
    import ballpark; ballpark.make()
    m = [put('fw_deck',scale=6), put('fw_frank',(-5.2,2.3,0),6), put('fw_roll',(5.0,3.3,0),6), put('fw_bat',(-.2,4.9,0),6), put('fw_field',haze=hz('#ffd9a8',.12)), put('fw_wall',haze=hz('#ffd9a8',.12,.16)), put('fw_stands',haze=hz('#ffdcb0',.26)), put('fw_crowd',haze=hz('#ffdcb0',.26)), put('fw_pole',haze=hz('#ffdcb0',.10)),
         put('fw_lights',haze=hz('#ffd0a8',.34)), put('fw_lights_w',mat='glow',glow=1.6), put('fw_city',haze=hz('#f6b89c',.50,.72,-8,20)), put('fw_city_w',mat='glow',glow=.9)]
    run('fenway', m, [['SUN',[-6,8,7],[0,0,0],3.0,[1,.88,.70],5],['AREA',[8,8,-9],[0,1,0],1800,[1,.62,.42],6]], [[.50,.58,.74],.95], lambda S: sky(S,[(0,'#3f86cc'),(.40,'#8cc4e4'),(.68,'#ffe0b0'),(.86,'#ffb088'),(1,'#f09a80')],(.72,.80),'#fff0c0',.35,.6,.85,'#fff4e4',5,(.05,.62)), c=cam(21,0,2.3), motes=20)
SIZE, SAMP = (1120,630), 12
if __name__ == '__main__':
    if len(sys.argv) > 2: SIZE, SAMP = (1600,900), 20
    globals()[sys.argv[1]]()
