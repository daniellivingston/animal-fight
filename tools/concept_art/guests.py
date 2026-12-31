"""The four guests: Sammy, Toast, Gnocci (and his mog) and HussHussHuss. Same clay as the cast, rounder and bigger-headed."""
import json, sys
from sculpt import *
from cats import mixc
U = lambda v: np.array(v, float)/np.linalg.norm(v)
class Guest(Sculpt):
    """A sculpt plus thin things (whiskers, rims, chains) that the distance grid can't hold."""
    def __init__(s, pal): super().__init__(pal); s.wires, s.parts = [], []
    def wire(s, pts, r, col, closed=False, taper=False, sides=6):
        s.wires.append((np.array([s._w(p) for p in pts]), r*s._k(), hexc(col), closed, taper, sides))
    def ring(s, c, n, r, w, col, k=40):
        n = U(n); a = U(np.cross(n, (0,1,.01))); b = np.cross(n, a); s.wire([np.array(c)+r*(np.cos(t)*a+np.sin(t)*b) for t in np.linspace(0, 2*np.pi, k, endpoint=False)], w, col, closed=True, sides=8)
    def lid(s, c, r, look, line, col, grow=1.16, tilt=0):
        """Upper eyelid: a shell over the eye, open below [line] (in eye radii above the middle)."""
        a = np.degrees(np.arctan2(look[2], look[0])); f = U((look[0], 0, look[2])); c = np.array(c); s.ell(c, r*grow, k=.012, col=col); s.box(c+f*r*1.12+np.array([0, r*(line-1.3), 0]), (r*1.1, r*1.3, r*1.35), (tilt, -a, 0), k=.008, col=col, op='cut', rd=.004)
    def save(s, path):
        V, F, N, C = [s.V], [s.F], [s.Ns], [lin(s.C)]; k = len(s.V)
        for P, r, col, closed, taper, m in s.wires:
            n = len(P); T = np.gradient(P, axis=0) if not closed else np.roll(P, -1, 0)-np.roll(P, 1, 0); T /= np.linalg.norm(T, axis=1, keepdims=True)+1e-9; u = np.cross(T, U((.13,.21,.97))); u /= np.linalg.norm(u, axis=1, keepdims=True)+1e-9; w = np.cross(T, u); a = np.arange(m)*2*np.pi/m
            nn = np.cos(a)[None, :, None]*u[:, None]+np.sin(a)[None, :, None]*w[:, None]; rr = r*(np.linspace(1, .15, n) if taper else np.ones(n)); v = (P[:, None]+nn*rr[:, None, None]).reshape(-1, 3); nn = nn.reshape(-1, 3); f = []
            for i in range(n if closed else n-1):
                for j in range(m): p, q, x, y = i*m+j, i*m+(j+1) % m, ((i+1) % n)*m+j, ((i+1) % n)*m+(j+1) % m; f += [(p, q, y), (p, y, x)]
            V.append(v); N.append(nn); F.append(np.array(f)+k); C.append(lin(np.clip(np.tile(col, (len(v), 1))*(.72+.42*nn[:, 1:2]), 0, 1))); k += len(v)
        for v, f, n, c in s.parts: V.append(v); N.append(n); F.append(f+k); C.append(lin(np.clip(c, 0, 1))); k += len(v)
        np.savez(path, V=np.vstack(V).astype(np.float32), F=np.vstack(F).astype(np.int32), N=np.vstack(N).astype(np.float32), C=np.vstack(C).astype(np.float32), eyes=json.dumps(s.eyes))
    def solid(s, m):
        """A clean ready-made part (V, F, N, C) placed in the current frame."""
        V, F, N, C = m; R, t, k = s.stack[-1]; s.parts.append((V @ R.T*k+t, F, N @ R.T, C))
def extrude(a, px, depth, colour, soft=1.6, b=.022, step=2):
    """A bevelled slab of the shape [a] (a mask, y up, [px] per pixel), centred in x, from y = 0, in the xy plane."""
    a = np.pad(a, 12); D2 = (ndi.distance_transform_edt(~a)-ndi.distance_transform_edt(a))*px; D2 = ndi.gaussian_filter(D2, soft)[::step, ::step]; px *= step; nz = int(depth*2/px)+10; z = (np.arange(nz)-nz/2)*px
    A, B = D2[None]+b, (np.abs(z)-depth)[:, None, None]+b; D = np.minimum(np.maximum(A, B), 0)+np.sqrt(np.maximum(A, 0)**2+np.maximum(B, 0)**2)-b; V, F, _, _ = measure.marching_cubes(D.astype(np.float32), 0.); G = np.stack([ndi.map_coordinates(np.gradient(D, axis=i), V.T, order=1) for i in (2,1,0)], -1); N = G/(np.linalg.norm(G, axis=1, keepdims=True)+1e-9)
    P = np.stack([V[:, 2]*px, V[:, 1]*px, (V[:, 0]-nz/2)*px], -1); P[:, 0] -= (P[:, 0].min()+P[:, 0].max())/2; P[:, 1] -= P[:, 1].min(); fn = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]); F = F if (fn*N[F[:, 0]]).sum() > 0 else F[:, ::-1]
    return P, F, N, colour(P, N, ndi.map_coordinates(D2, V[:, 1:].T, order=1))
def numeral(ch, face='#ffffff', side='#4f7fd8', height=.48, q=220):
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new('L', (q*2, q*2), 0); f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', int(q*1.25)); ImageDraw.Draw(im).text((q, q), ch, 255, font=f, anchor='mm'); a = np.asarray(im)[::-1] > 127; ys = np.nonzero(a)[0]
    def colour(P, N, d): m = (smooth(.55,.80,np.abs(N[:, 2]))*smooth(-.012,-.022,d))[:, None]; g = P[:, 1:2]/height; return (hexc(face)*(.90+.10*g))*m+hexc(side)*(.70+.35*g)*(1-m)
    return extrude(ndi.binary_dilation(a, iterations=3), height/(ys.max()-ys.min()), .070, colour)
def bread(px=.0045):
    """A slice of toast lying flat, crown forward."""
    u, v = np.meshgrid(np.arange(-.80,.80,px), np.arange(-.80,.80,px), indexing='ij'); m = ((u > -.62) & (u < .40) & (np.abs(v) < .52)) | (np.hypot(u-.33, np.abs(v)-.27) < .345) | ((u > 0) & (u < .60) & (np.abs(v) < .2)); m = ndi.gaussian_filter(m.astype(float), .045/px) > .5
    def colour(P, N, d):
        top = smooth(.6,.85,np.abs(N[:, 2])); n = noise3(P*[1,1,0], 3.2, 4); n2 = noise3(P, 17, 5); C = np.tile(hexc('#b06a30'), (len(P), 1)); C = mixc(C, hexc('#86481c'), smooth(-.1,.4,n+.3*n2)*.7); inside = smooth(-.050,-.072,d+.010*n2)*top
        c = np.tile(hexc('#ecbd72'), (len(P), 1)); c = mixc(c, hexc('#cf8f45'), smooth(-.05,.35,n+.35*n2)*.75); c = mixc(c, hexc('#f8dc9c'), smooth(.10,.40,-n+.4*n2)*.6); c = mixc(c, hexc('#a9662c'), smooth(-.17,-.07,d)*.55); return C*(1-inside[:, None])+c*inside[:, None]
    P, F, N, C = extrude(m, px, .085, colour, soft=1.2, b=.040); sw = lambda A: np.stack([A[:, 1], A[:, 2], A[:, 0]], -1); P = sw(P)-[.62,0,0]; return P, F, sw(N), C
def weights(s): W = sum(s.tw.values())+1e-9; return {k: v/W for k, v in s.tw.items()}

#region Sammy
DOG = dict(fur='#7f838e', white='#fbf6ec', dark='#17161a', ear='#29262d', nose='#17151a', gum='#6a2830', tongue='#f08c98', rim='#4d4546')
def lock(s, pts, r, col, k=.022, flat=None):
    """A lock of hair through the points: full at the root, soft at the tip."""
    n = len(pts)-1; q = [(*p, r*(1-(i/n)**1.8*.80)) for i, p in enumerate(pts)]; s.chain(q, k=k, col=col, flat=flat)
def dog_head(s, open_=0):
    """A round teddy-bear head: eyes that look ahead, a short broad muzzle in a moustache, and ears like curtains."""
    s.tag = 'head'; s.ell((-.01,.055,0),(.205,.185,.208), k=.06); s.ell((-.015,.135,0),(.180,.125,.190), k=.06); s.both(lambda z: s.ell((.050,-.060,z*.092),(.130,.120,.108), k=.06))
    s.both(lambda z: s.ell((.200,.040,z*.092),(.028,.034,.034), k=.030, col='rim', op='cut'))
    s.cone((.08,.040,0),(.200,.015,0),.080,.070, k=.05); s.cone((.180,.018,0),(.272,.000,0),.066,.062, k=.05, col='white'); s.both(lambda z: s.ell((.228,-.050,z*.054),(.100,.074,.080),(0,z*-14,0), k=.035, col='white')); s.ell((.262,-.070,0),(.060,.050,.050), k=.03, col='white')
    s.ell((.330,.016,0),(.040,.033,.050),(0,0,-12), k=.010, col='nose'); s.ell((.332,-.010,0),(.034,.030,.034), k=.018, col='nose'); s.both(lambda z: s.ell((.368,.004,z*.026),(.014,.009,.013), k=.008, col='dark', op='cut'))
    d = -.10-.10*open_; s.cone((.03,-.105,0),(.185,d-.022,0),.115,.092, k=.04, col='white', flat=((0,1,0),.52)); s.ell((.205,d-.030,0),(.072,.040,.068), k=.03, col='white')
    if open_: s.ell((.215,-.105-.035*open_,0),(.125,.050*open_,.066),(0,0,-14*open_), k=.012, col='gum', op='cut'); s.ell((.185,-.140-.055*open_,0),(.100,.020,.046),(0,0,-22*open_), k=.008, col='tongue'); y = -.187-.055*(open_-.85); s.ell((.265,y+.017,.006),(.090,.018,.040),(0,0,-24), k=.012, col='tongue'); s.cone((.300,y+.001,.008),(.335,y-.017,.010),.031,.031, k=.010, col='tongue', flat=((.4,1,0),.45)); s.cone((.335,y-.017,.010),(.346,y-.041,.012),.031,.025, k=.012, col='tongue', flat=((1,.35,0),.45))      # it always hangs out a little
    else: s.cone((.275,-.108,.008),(.312,-.128,.010),.030,.030, k=.006, col='tongue', flat=((.4,1,0),.45)); s.cone((.312,-.128,.010),(.322,-.150,.012),.030,.024, k=.012, col='tongue', flat=((1,.35,0),.45))
    s.both(lambda z: s.eye((.150,.040,z*.088),.052,(1,.02,z*.30),'#4a2a1a',psize=.62,shine=.20))
    g = np.random.default_rng(11)
    for z in (1,-1):
        lock(s, [(.160,.124,z*.038),(.158,.134,z*.080),(.137,.124,z*.125),(.105,.098,z*.160)], .026, 'fur', k=.02); lock(s, [(.168,.112,z*.055),(.158,.115,z*.095),(.130,.100,z*.135)], .021, 'fur', k=.018)      # kind eyebrows
    for i in range(60):                                                                                                                 # a tousled crown
        th = .10+.95*(i/59)**.75; ph = i*2.39996+g.uniform(-.3,.3)
        at = lambda t, h, dp: (-.015+.186*h*np.sin(t)*np.cos(ph+dp), .098+.158*h*np.cos(t), .194*h*np.sin(t)*np.sin(ph+dp)); w = g.uniform(.12,.34)*g.choice((-1,1))/max(np.sin(th), .35); up = 1.16-.11*th+g.uniform(-.05,.05)
        lock(s, [at(th-.22,.93,0), at(th-.02,up-.03,w*.5), at(th+.16,up,w*1.2), at(th+.32,up-.08,w*.8)], g.uniform(.022,.032), 'fur', k=.022)
        if i % 3 == 1 and i < 40: v = .3*np.sign(w); lock(s, [at(th-.05,.98,0), at(th+.02,up+.10,v*.3), at(th+.11,up+.15,v*.8), at(th+.21,up+.15,v*1.5)], .022, 'fur', k=.02)                    # that won't lie down
    for z in (1,-1):                                                                                                                    # moustache and cheeks
        for i in range(6): u = i/5; lock(s, [(.290-.13*u,-.045+.010*u,z*(.045+.070*u)),(.282-.15*u,-.090+.022*u,z*(.068+.078*u)),(.262-.16*u,-.122+.034*u,z*(.080+.082*u))], .030, 'white', k=.022)
        for i in range(5): u = i/4; lock(s, [(.085-.10*u,-.03-.02*u,z*.180),(.078-.11*u,-.090,z*.196),(.075-.12*u,-.145,z*.178)], .034, 'fur', k=.024)
    for z in (1,-1):                                                                                                                   # ears
        s.chain([(-.030,.172,z*.140,.045),(-.040,.135,z*.212,.062),(-.036,.030,z*.246,.084),(-.022,-.080,z*.246,.088),(-.014,-.130,z*.240,.066)], k=.03, col='ear', flat=((.2,0,1),.50))
        for i in range(7): u = (i-3)/3; w = .016*(-1)**i; lock(s, [(-.035+.030*u,.130,z*(.226-.01*abs(u))),(-.036+.066*u+w,.030,z*(.282-.022*abs(u))),(-.024+.092*u-w,-.080,z*(.286-.030*abs(u))),(-.016+.074*u+w,-.190+.045*abs(u)+.018*(i % 2),z*(.262-.01*abs(u)))], .033, 'ear', k=.020)
def dog_flow(s, V, N, fl):
    """Which way Sammy's hair lies: down the ears, legs and chest, back along the body, and outwards from the nose and the crown. All of it waves."""
    w = weights(s); H = s.local('head', V); hx, hy, hz = H.T; R = s.marks['head'][0]; one = np.ones(len(V)); sg = np.tanh(hz/.03)
    down = np.stack([0*one, -one, 0*one], -1); body = np.stack([-one, -.55*one, 0*one], -1); f = smooth(.16,.34,V[:, 0])[:, None]; body = body*(1-f)+down*f
    crown = np.stack([hx+.03, -.35*np.clip(np.hypot(hx+.03, hz), 0, .2), hz], -1); muzzle = np.stack([-.5*one, -.35-2.2*np.clip(-hy, 0, .2), .9*sg*smooth(0,.03,np.abs(hz))], -1); cheek = np.stack([-.45*one, -one, .25*sg], -1)
    a, b = smooth(.06,.13,hy)[:, None], (smooth(.10,.17,hx)*smooth(.09,.05,hy))[:, None]; h = crown/(np.linalg.norm(crown, axis=1, keepdims=True)+.02)*a+cheek*(1-a); h = h*(1-b)+muzzle*b; e = np.clip(s.reg.get('ear', 0), 0, 1)*w['head']; e = e[:, None] if np.ndim(e) else 0; h = h*(1-e)+np.array([0,-1.,0])*e
    q = w['head'][:, None]; F = (h @ R.T)*q+(body*(w['body'])[:, None]+down*w['leg'][:, None]+fl*w['tail'][:, None])*(1-q); F -= (F*N).sum(1, keepdims=True)*N; F /= np.linalg.norm(F, axis=1, keepdims=True)+1e-9
    ph = (V*F).sum(1)*46+5*noise3(V, 4, 21); return F+np.cross(N, F)*(.55*np.sin(ph))[:, None]
def dog_coat(s, V, N, C):
    """Blue merle with a white shirt: charcoal patches on silver, white collar, chest and socks, cream over the eyes, a dark stripe between them and a pink spot behind the nose."""
    w = weights(s); n = noise3(V, 2.6, 7); n2 = noise3(V, 7, 8); n3 = noise3(V, 22, 9); x, y, z = V.T; white = s.pal['white']; furm = np.clip(s.reg.get('fur',0), 0, 1)*(1-w['head']); silver, coal = hexc('#a3a7b1'), hexc('#34333b')
    C = C*(1-.46*furm)[:, None]; C = mixc(C, silver, smooth(.10,.45,-n+.5*n2)*furm*.38); C = mixc(C, coal, smooth(-.46,-.10,n+.50*n2+.40*smooth(.48,.74,y))*furm*.92)
    C = mixc(C, white, smooth(.40,.30,y+.05*n2)*w['leg']); C = mixc(C, hexc('#c99a6c'), smooth(.075,.0,np.abs(y-.41+.10*n2))*smooth(-.1,.25,n3+n)*w['leg']*(x < -.1)*.6); C = mixc(C, white, smooth(.10,-.55,N[:,1]+.25*n)*w['body']*.9)
    C = mixc(C, white, smooth(.10,.17,x+.05*n2)*(w['body'])); C = mixc(C, silver, smooth(.46,.58,y+.10*n2)*smooth(.10,.16,np.abs(z))*smooth(.34,.26,x)*w['leg']*(x > 0)*.9)
    H = s.local('head', V); hx, hy, hz = H.T; hw = w['head']; az = np.abs(hz); f = np.clip(s.reg.get('fur',0), 0, 1)*hw; front = smooth(.02,.08,hx)
    C = mixc(C, coal, smooth(-.25,.20,noise3(V,5,3)+.20*n3)*f*smooth(.11,.17,hy)*.82); C = mixc(C, silver, smooth(.0,.35,-noise3(V,5,3)+.15*n3)*f*smooth(.10,.16,hy)*.7)                 # crown
    C = mixc(C, hexc('#b3a596'), smooth(.05,.0,hy)*f*.75); C = mixc(C, hexc('#e9e4de'), smooth(.135,.165,az)*smooth(.15,.08,hy)*smooth(-.10,.0,hy)*front*f*.75)                       # cheeks, and the pale fringe beside the eyes
    brow = smooth(.050,.028,np.hypot((hy-.112+.10*(az-.09))*1.25,(az-.092)*.62))*front*f; C = mixc(C, hexc('#f3e8d6'), brow*.95); C = mixc(C, hexc('#c99b6b'), smooth(.036,.014,np.hypot(hy-.088,(az-.080)*.6))*front*f*.65)
    C = mixc(C, white, smooth(.10,.06,az)*smooth(.050,.015,hy)*smooth(.10,.17,hx)*f*.9); C = mixc(C, coal, smooth(.046,.018,az+.012*n3)*smooth(.022,.055,hy)*smooth(.25,.17,hy)*front*hw*.80)
    m = np.clip(s.reg.get('white',0), 0, 1)*hw; C = mixc(C, hexc('#f2b3b0'), smooth(.030,.012,np.hypot(hx-.285,hz))*smooth(.03,.05,hy)*m*.9); C = mixc(C, hexc('#ecd8bc'), smooth(-.10,-.17,hy)*m*.55)
    e = np.clip(s.reg.get('ear',0), 0, 1)*hw; C = C*(1+(.8*n3+.5*n2)*e)[:, None]; C = mixc(C, s.pal['gum'], smooth(.45,.80,np.clip(s.reg.get('gum',0)-s.reg.get('tongue',0), 0, 1))*hw); return mixc(C, hexc('#5d4636'), smooth(.02,.07,hx+.02*n3)*smooth(.10,-.05,hy)*e*.35*(1+n3))
HAIR = dict(blend=.015, pattern=dog_coat, flow=dog_flow, dab=.026, dab_v=.045, dab_n=.30, stretch=5, contrast=.50, clump=.042, clump_s=3.8, clump_h=.016, chisel=.06, tip_v=.20, dab_h=.015, lit=(.80,.26), furry=('fur','white','ear'))
def dog_paw(s, x, z): s.ell((x+.040,.086,z),(.118,.068,.102), k=.04, col='white'); [s.ell((x+.118,.066,z+(i-1)*.052),(.046,.042,.034), k=.024, col='white') for i in range(3)]
def dog_tail(s, t, g): [s.ell(np.array(t)+.060*U(g.normal(size=3)),.062, k=.03, col='ear') for _ in range(9)]
def sammy(h=.0070, bark=False):
    s = Guest(DOG); s.tag = 'body'; q = 1 if bark else 0
    if bark: s.chain([(-.46,.74,0,.225),(-.02,.62,0,.245),(.26,.52,0,.24)], k=.12); hp = (.50,.86,.05)
    else: s.chain([(-.40,.58,0,.225),(0,.60,0,.240),(.26,.64,0,.235)], k=.12); hp = (.44,1.06,.05)
    s.ell((.34,.56-.10*q,0),(.17,.22,.215), k=.08, col='white'); g = np.random.default_rng(2)
    s.tag = 'leg'
    def leg(p, c='fur'): s.chain(p, k=.05, col=c); dog_paw(s, p[-1][0], p[-1][2])
    if bark: s.both(lambda z: leg([(.24,.44,z*.17,.120),(.40,.24,z*.20,.108),(.50,.09,z*.21,.100)], 'white')); s.both(lambda z: leg([(-.46,.66,z*.17,.165),(-.34,.36,z*.19,.125),(-.54,.20,z*.19,.094),(-.50,.09,z*.19,.092)]))
    else: s.both(lambda z: leg([(.24,.46,z*.15,.120),(.27,.26,z*.16,.108),(.28,.09,z*.16,.100)], 'white')); s.both(lambda z: leg([(-.42,.50,z*.15,.162),(-.32,.30,z*.17,.122),(-.46,.17,z*.17,.094),(-.42,.09,z*.17,.092)]))
    s.tag = 'tail'; t = (-.66,.80+.18*q,0); s.cone((-.55,.68+.12*q,0),t,.075,.085, k=.05, col='ear'); dog_tail(s, t, g)
    s.tag = 'head'
    with s.frame(hp,(13-6*q,-36,(2 if not bark else 14)),1.46 if not bark else 1.40): s.mark('head'); dog_head(s, 1.25 if bark else .7)
    return s.build(h).paint(**HAIR)
def sammy_bark(h=.0070): return sammy(h, True)
#endregion
#region Cats
def whisker_fan(s, r=.0032, size=1.0, root=(.186,-.070,.080)):
    """Four whiskers a side. Each side lies in one plane, with roots and angles in the same order, so they never cross from any view."""
    for z in (1,-1):
        out = U((-.30,0,z)); up = np.array([0,1.,0]); c = np.array(root)*(1,1,z)
        for i, (a, l) in enumerate(((22,.28),(9,.35),(-4,.34),(-17,.27))):
            a = np.radians(a); s.wire([c+up*(.030-.020*i)+size*l*t*(np.cos(a)*out+np.sin(a)*up)-up*.070*size*t*t for t in np.linspace(0, 1, 9)], r, WHISK, taper=True, sides=4)
def cat_face(s, eye=1.0, iris='#c9c840', lid=None, look=.40, ear=1.0, inner='inner', white='white', pupil=.50, brows=True):
    """A house cat's head: round, wide between the ears, small nose."""
    s.tag = 'head'; s.ell((0,.04,0),(.215,.180,.225), k=.06); s.both(lambda z: s.ell((.045,-.065,z*.085),(.150,.115,.125), k=.07, col='cheek'))
    r = .066*eye
    s.both(lambda z: s.ell((.150,.042,z*.108),(.050,.052,.048)*np.array(eye), k=.03, col='dark', op='cut'))
    for z in (1,-1):
        c, l = (.140,.040,z*.106), (1,-.03,z*look); s.eye(c,r,l,iris,pupil='oval',psize=pupil)
        if lid is not None: s.lid(c, r, l, lid, 'lidc')
    s.cone((.13,.045,0),(.205,-.018,0),.062,.042, k=.035, col='bridge'); s.both(lambda z: s.ell((.172,-.070,z*.048),(.070,.052,.064),(0,z*-16,0), k=.022, col=white)); s.ell((.145,-.130,0),(.068,.046,.074), k=.03, col='chin')
    s.ell((.236,-.028,0),(.022,.019,.030),(0,0,-20), k=.010, col='nose')
    for z in (1,-1):
        with s.frame((-.035,.150,z*.138),(z*20, z*24, 6)): s.cone((-.01,-.03,0),(-.01,.205*ear,0),.092,.016, k=.03, flat=((1,0,0),.42), col='earc'); s.wire([(-.012,.195*ear,0),(-.018,.235*ear,.004),(-.030,.285*ear,.010)],.011,'#1c1a20',taper=True) if ear > 1.1 else None; s.ell((.030,.070*ear,0),(.022,.100*ear,.050), k=.012, col=inner, op='cut')
    whisker_fan(s)
    for z in (1,-1):
        for i in range(2 if brows else 0): s.wire([np.array((.150+.040*(1.17*u-.17*u*u),.115+.175*(1.17*u-.17*u*u),z*(.080+.03*i+(.04+.02*i)*u+(.04+.02*i)*u*u))) for u in np.linspace(0,1,6)],.0028,WHISK,taper=True,sides=4)
WHISK = '#f2eee6'
def slab(s):
    """The toast, with butter giving up on it."""
    s.solid(bread()); s.tag = 'butter'; y = 0; s.ell((.22,y+.080,.10),(.36,.026,.40), k=.02, col='butter'); s.ell((.34,y+.082,.34),(.24,.028,.24), k=.03, col='butter'); s.ell((-.06,y+.080,.36),(.22,.024,.15), k=.03, col='butter')
    for x, zz, l, q in ((.22,.605,.09,.044),(.37,.625,.17,.050),(-.02,.525,.05,.040)): s.chain([(x,y+.062,zz-.12,q*1.3),(x,y+.050,zz-.005,q),(x,y+.040-l,zz+.008,q*.95)], k=.07, col='butter')
def toast(h=.0085, shoot=False):
    s = Guest(dict(fur='#23222b', cheek='#23222b', bridge='#23222b', chin='#23222b', lidc='#2b2a34', white='#26252e', earc='#23222b', dark='#0d0c10', inner='#6b4a4a', nose='#17151a', crust='#a8642c', crumb='#e6b265', butter='#ffd94a', pat='#ffe67e', claw='#888888')); g = np.random.default_rng(3)
    with s.frame((0,.40,0),(20,0,5)):
        s.mark('slab'); slab(s)
        with s.frame((.47,.150,.37),(0,28,4)): s.tag = 'butter'; s.box((0,0,0),(.105,.055,.095), k=.012, col='pat', rd=.018)
    with s.frame((-.10,.50,-.05),(7,0,2)):                                                                                              # the loaf
        s.tag = 'body'; s.ell((-.06,.250,0),(.46,.270,.330), k=.08); s.ell((-.30,.230,0),(.27,.250,.335), k=.08); s.ell((.26,.255,0),(.20,.235,.240), k=.08); s.both(lambda z: s.ell((.36,.050,z*.095),(.120,.062,.080), k=.03))
        s.tag = 'tail'; s.chain([(-.52,.10,.10,.075),(-.42,.07,.32,.070),(-.12,.06,.42,.066),(.10,.06,.41,.052)], k=.03)
        s.tag = 'head'
        with s.frame((.37,.620,.05),(0,-30,-3),1.24): s.mark('head'); cat_face(s, eye=1.10, iris='#cfd45a', lid=.24, pupil=.46, brows=False)
    def pat(s, V, N, C):
        w = weights(s); n = noise3(V, 5, 4)
        b = w['butter']; C = mixc(C, hexc('#fff3b0'), smooth(.75,.98,N[:,1]+.25*n)*b*.55); f = w['body']+w['head']+w['tail']; return mixc(C, hexc('#4a4a5e'), smooth(.55,1.0,N[:,1]+.25*n)*f*.42)
    return s.build(h).paint(pattern=pat, dab=.060, dab_v=.05, dab_n=.40, clump=.060, clump_h=.010, chisel=.32, furry=('fur','cheek','bridge','chin'), tip_v=.2, dab_h=.025)
def tux(s, V, C, w, n, n2, up=True):
    """Gnocci's face: white blaze and muzzle, black moustache and goatee."""
    H = s.local('head', V); hx, hy, hz = H.T; az = np.abs(hz); hw = w['head']; W_, K_ = s.pal['white'], s.pal['fur']; j = .012*n2
    m = smooth(.060+.0,.040,az+j-.10*np.clip(.10-hy, 0, .30)*1.9)*smooth(-.10,.0,hx)*smooth(.30,.24,hy); m = np.maximum(m, smooth(.012,-.012,hy+.55*np.clip(az-.13,0,1)+j)*smooth(-.10,-.02,hx)); C = mixc(C, W_, np.clip(m,0,1)*hw)
    return mixc(C, K_, np.clip(s.reg.get('mous', 0), 0, 1)**.6*smooth(.35,.6,s.tw.get('mous', 0))*(w['mous'] > .3))
def moustache(s, x=.226, y=-.052, k=1.0, chin=(.205,-.150)):
    s.tag = 'mous'; s.both(lambda z: s.chain([(x+.006,y+.006,z*.014,.020*k),(x,y-.002,z*.055,.023*k),(x-.030,y-.002,z*.100,.015*k),(x-.052,y+.012,z*.122,.006*k)], k=.012, col='mous'))
    if chin: [s.cone((chin[0]-.02,chin[1]+.012,a*.020),(chin[0]+.012,chin[1]-.050+.010*abs(a),a*.017),.022,.007, k=.012, col='mous') for a in (-2,-1,0,1,2)]
PAL_G = dict(mous='#1a181d', fur='#26242b', cheek='#26242b', bridge='#f4f0e8', chin='#f4f0e8', lidc='#2b2932', white='#f4f0e8', earc='#26242b', dark='#121014', inner='#c99a94', nose='#1b181b', cup='#2b4a8c', coffee='#2a1509', gold='#e0b23c', claw='#888888', gum='#5a1f28', pad='#d98a8a')
def monocle(s, z=1, r=.092):
    c = np.array((.176,.038,z*.120)); n = (1,-.03,z*.42); s.ring(c, n, r, .0105, '#e8b93e'); a = U(n); e = U(np.cross((0,1,0), a)); u = np.cross(a, e)
    for t0, t1, k, w in ((.75,1.25,.62,.0075),(1.42,1.55,.62,.0065)): s.wire([c+a*.026+r*k*(np.cos(t)*-e*1+np.sin(t)*u) for t in np.linspace(t0,t1,7)], w, '#ffffff', sides=5)
    return c-u*r
def cup(s):
    """An espresso cup, full and black."""
    s.tag = 'cup'; s.cone((0,-.075,0),(0,.075,0),.082,.120, k=.01, col='cup'); s.box((0,.19,0),(.2,.10,.2), k=.004, col='cup', op='cut', rd=.01); s.ell((0,.095,0),(.104,.050,.104), k=.004, col='cup', op='cut'); s.ell((0,.052,0),(.118,.020,.118), k=.002, col='coffee')
    s.ring((.150,.005,0),(0,0,1),.050,.016,'#2b4a8c'); s.ring((0,.088,0),(.001,1,0),.112,.010,'#e8b93e')
    t = np.linspace(0, 2*np.pi, 33)[:-1]; r = np.repeat([.0,.07,.112], 32); V = np.c_[r*np.cos(np.tile(t,3)), .080+0*r, r*np.sin(np.tile(t,3))]; F = np.array([(k*32+i, (k+1)*32+(i+1) % 32, (k+1)*32+i) for k in range(2) for i in range(32)]+[(k*32+i, k*32+(i+1) % 32, (k+1)*32+(i+1) % 32) for k in range(2) for i in range(32)]); C = np.tile(hexc('#2c1408'), (96, 1)); C[32:64] = hexc('#4a2410'); C[70:76] = hexc('#a8703c'); s.solid((V, F, np.tile([0,1.,0], (96, 1)), C))
def gnocci(h=.0085):
    s = Guest(PAL_G); s.tag = 'body'; s.chain([(-.02,.40,0,.255),(.0,.62,0,.225),(.03,.88,0,.180)], k=.12); s.ell((.10,.50,0),(.20,.25,.205), k=.08); s.ell((.11,.86,0),(.12,.14,.15), k=.07)
    s.tag = 'leg'; s.both(lambda z: (s.ell((-.01,.27,z*.150),(.185,.200,.130), k=.07), s.cone((.0,.16,z*.165),(.03,.075,z*.17),.105,.075, k=.05), s.ell((.095,.058,z*.175),(.165,.060,.095), k=.03, col='white'), [s.ell((.225,.048,z*.175+(i-1)*.050),(.044,.042,.032), k=.012, col='white') for i in range(3)]))
    s.tag = 'arm'; s.chain([(.05,.88,.165,.095),(.10,.66,.290,.080),(.33,.66,.320,.070)], k=.05); s.ell((.39,.670,.325),(.085,.075,.080), k=.03, col='white'); s.chain([(.05,.88,-.165,.095),(-.14,.70,-.255,.080),(-.24,.60,-.08,.070)], k=.05); s.ell((-.26,.58,-.03),(.075,.075,.080), k=.03, col='white')
    with s.frame((.47,.800,.340),(30,-40,2),1.12): cup(s)
    s.tag = 'arm'; [s.cone((.39,.695,.385-.055*i),(.46,.750+.02*(i == 0),.420-.045*i),.034,.026, k=.012, col='white') for i in range(3)]
    s.tag = 'tail'; s.chain([(-.20,.26,-.02,.085),(-.46,.17,-.04,.078),(-.68,.32,-.06,.074),(-.70,.60,-.06,.072),(-.56,.80,-.05,.070),(-.60,1.00,-.04,.050)], k=.05)
    s.tag = 'head'
    with s.frame((.09,1.225,.04),(4,-42,7),1.38):
        s.mark('head'); cat_face(s, eye=1.04, iris='#d0ad3a', lid=.42, ear=1.22, pupil=.44); moustache(s); e = monocle(s); E = s._w(e)
    a = E; b = np.array((.13,.80,.215)); s.stack = s.stack[:1]; b = np.array((.16,.80,.17)); s.wire([a*(1-t)+b*t+np.array([.05*np.sin(np.pi*t),-.10*np.sin(np.pi*t),.10*np.sin(np.pi*t)]) for t in np.linspace(0,1,24)],.0065,'#e8b93e')
    def pat(s, V, N, C):
        w = weights(s); n = noise3(V, 2.6, 7); n2 = noise3(V, 7, 8); x, y, z = V.T; W_, K_ = s.pal['white'], s.pal['fur']; C = tux(s, V, C, w, n, n2)
        bib = smooth(-.02,.06,x-.02-.04*n2-.10*smooth(.45,.25,y))*smooth(.175,.135,np.abs(z)+.03*n)*w['body']; C = mixc(C, W_, bib); C = mixc(C, W_, smooth(.20,.13,y+.03*n2)*w['leg'])
        cf = smooth(.24,.28,x)*w['arm']*smooth(.05,.1,z); C = mixc(C, W_, cf*.95); C = mixc(C, W_, smooth(.92,.96,y+.03*n2)*w['tail']); k = np.clip(1-C.mean(1)*3.2, 0, 1)*(1-w['cup']); return mixc(C, hexc('#55546a'), smooth(.55,1.0,N[:,1]+.25*n)*k*.40)
    return s.build(h).paint(pattern=pat, dab=.060, dab_v=.045, dab_n=.40, contrast=.80, clump=.060, clump_h=.010, chisel=.32, tip_v=.14, dab_h=.02, furry=('fur','white','cheek','bridge','chin'))
def chad(s, pout=False):
    """The same cat after the zoom: jaw, cheekbones, cleft chin, hunter eyes. pout: brows pulled together and pushed-out lips."""
    s.tag = 'head'; s.ell((-.01,.075,0),(.200,.165,.195), k=.05); s.box((.000,-.115,0),(.150,.100,.170), k=.05, col='chin', rd=.05)
    s.both(lambda z: s.cone((-.03,-.150,z*.178),(.175,-.225,z*.045),.052,.044, k=.028, col='chin')); s.box((.172,-.222,0),(.050,.044,.066), k=.03, col='chin', rd=.024)                    # jaw line to a square chin
    s.both(lambda z: s.cone((.170,-.006,z*.080),(.050,.012,z*.166),.036,.034, k=.02, col='cheek')); s.both(lambda z: s.ell((.150,-.108,z*.150),(.095,.046,.034),(z*14,z*38,0), k=.028, col='shade', op='cut'))
    s.both(lambda z: s.ell((.150,.050,z*.096),(.050,.040,.050), k=.02, col='dark', op='cut'))
    for z in (1,-1): c, l = (.132,.046,z*.098), (1,-.02,z*.10); s.eye(c,.056,l,'#d0ad3a',pupil='oval',psize=.46); s.lid(c,.056,l,.10,'lidc',tilt=z*-9)
    if pout: s.both(lambda z: (s.cone((.212,.066,z*.024),(.146,.136,z*.160),.034,.025, k=.010, col='fur'), s.cone((.226,.082,z*.013),(.214,.128,z*.017),.009,.006, k=.010, col='shade', op='cut')))
    else: s.both(lambda z: s.cone((.198,.090,z*.022),(.140,.122,z*.158),.030,.024, k=.012, col='fur'))
    s.cone((.16,.075,0),(.222,-.020,0),.042,.036, k=.022, col='bridge'); s.both(lambda z: s.ell((.180,-.070,z*.042),(.056,.042,.056), k=.02, col='white'))
    s.ell((.238,-.028,0),(.022,.020,.032), k=.010, col='nose'); s.cone((.236,-.262,0),(.226,-.212,0),.012,.009, k=.012, col='shade', op='cut'); s.ell((.150,-.140,0),(.075,.040,.075), k=.03, col='chin'); 
    if pout: s.ell((.224,-.116,0),(.034,.019,.046), k=.010, col='pad'); s.ell((.226,-.150,0),(.036,.022,.040), k=.010, col='pad'); s.chain([(.232,-.142,-.056,.007),(.262,-.132,0,.007),(.232,-.142,.056,.007)], k=.005, col='dark', op='cut')
    else: s.chain([(.206,-.140,-.056,.009),(.224,-.146,0,.010),(.198,-.118,.080,.009)], k=.006, col='dark', op='cut')
    for z in (1,-1):
        with s.frame((-.045,.165,z*.132),(z*18, z*10, 6)): s.cone((-.01,-.03,0),(-.01,.235,0),.092,.016, k=.03, flat=((1,0,0),.42), col='earc'); s.wire([(-.012,.225,0),(-.018,.27,.004),(-.030,.325,.010)],.011,'#1c1a20',taper=True); s.ell((.030,.082,0),(.022,.115,.050), k=.012, col='inner', op='cut')
    whisker_fan(s, r=.0036, size=.92)
    moustache(s, .232, -.056, .80, None)
def mog(h=.0095):
    s = Guest(dict(PAL_G, shade='#8d8a94')); b = s.both; s.tag = 'body'; s.chain([(-.02,.46,0,.175),(-.01,.66,0,.170),(-.02,.96,0,.215)], k=.10); s.ell((-.03,1.00,0),(.200,.260,.315), k=.08); b(lambda z: s.ell((-.04,.90,z*.265),(.120,.250,.105),(z*14,0,0), k=.05))
    b(lambda z: s.ell((.150,1.080,z*.150),(.095,.108,.165),(z*-8,0,0), k=.012, col='white')); b(lambda z: [s.ell((.148-.006*i,.880-.105*i,z*.056),(.046,.049,.053), k=.008, col='white') for i in range(4)]); b(lambda z: s.ell((.06,.72,z*.150),(.08,.16,.05),(z*8,0,0), k=.03))
    b(lambda z: s.cone((-.02,1.30,z*.06),(-.03,1.215,z*.300),.120,.085, k=.05)); s.cone((-.02,1.18,0),(.02,1.44,0),.215,.195, k=.05)
    s.tag = 'arm'; b(lambda z: (s.ell((-.01,1.195,z*.450),(.175,.165,.170), k=.022), s.cone((.0,1.17,z*.48),(.03,1.20,z*.80),.105,.095, k=.025), s.ell((.055,1.325,z*.665),(.108,.120,.140),(z*8,0,0), k=.014), s.ell((-.01,1.085,z*.65),(.090,.095,.150), k=.022), s.chain([(.03,1.21,z*.820,.100),(.06,1.38,z*.815,.120),(.09,1.62,z*.720,.066)], k=.020)))
    b(lambda z: (s.ell((.11,1.705,z*.700),(.092,.088,.095), k=.025, col='white'), [s.ell((.175,1.685+.012*i,z*.700+(i-1.5)*.043),(.042,.048,.026), k=.010, col='white') for i in range(4)]))
    s.tag = 'leg'; b(lambda z: (s.chain([(-.01,.46,z*.13,.165),(.05,.27,z*.215,.125),(.0,.08,z*.235,.080)], k=.05), s.ell((.09,.38,z*.17),(.09,.15,.10),(0,0,10), k=.03), s.ell((.09,.058,z*.245),(.165,.060,.100), k=.03, col='white'), [s.ell((.225,.048,z*.245+(i-1)*.052),(.044,.042,.032), k=.012, col='white') for i in range(3)]))
    s.tag = 'tail'; s.chain([(-.16,.40,0,.080),(-.34,.26,-.20,.074),(-.40,.30,-.50,.070),(-.38,.52,-.70,.068),(-.36,.76,-.66,.066),(-.36,.94,-.74,.046)], k=.05); s.tag = 'head'
    with s.frame((.055,1.665,0),(0,0,4),1.36): s.mark('head'); chad(s); E = s._w(monocle(s, 1, .084)+np.array([-.004,0,-.008]))
    s.wire([E*(1-t)+np.array((.23,1.16,.05))*t+np.array([.06*np.sin(np.pi*t),-.12*np.sin(np.pi*t),.04*np.sin(np.pi*t)]) for t in np.linspace(0,1,24)],.0075,'#e8b93e')
    def pat(s, V, N, C):
        w = weights(s); n = noise3(V, 2.6, 7); n2 = noise3(V, 7, 8); x, y, z = V.T; W_ = s.pal['white']; C = tux(s, V, C, w, n, n2); C = mixc(C, W_, smooth(.0,.06,x-.02)*smooth(.250,.215,np.abs(z)+.02*n2+.35*np.clip(.98-y,0,.3))*smooth(1.30,1.22,y)*w['body'])
        C = mixc(C, W_, smooth(.20,.13,y+.03*n2)*w['leg']); C = mixc(C, W_, smooth(1.48,1.54,y+.03*n2)*w['arm']); k = np.clip(1-C.mean(1)*3.2, 0, 1); return mixc(C, hexc('#66657c'), smooth(.35,1.0,N[:,1]+.25*n)*k*.55)
    return s.build(h).paint(pattern=pat, dab=.060, dab_v=.045, dab_n=.35, contrast=1.05, clump=.050, clump_h=.004, chisel=.55, tip_v=.08, dab_h=.02, furry=('fur','white','cheek','bridge','chin'))
#endregion
#region HussHussHuss
def huss(h=.0085, hands=((.10,.70,.50),(.46,.98,-.40))):
    s = Guest(dict(fur='#f6efe6', pink='#eda3a0', ear='#f0a9a4', dark='#1c1416', nose='#e58a8a', mouth='#b5545c', digit='#ffffff', claw='#f3d6d0', shade='#e7d6c8'))
    with s.frame((0,0,0),(0,-22,0)):
        s.tag = 'body'; s.ell((-.02,.46,0),(.40,.44,.41), k=.10); s.ell((.02,.78,0),(.335,.36,.335), k=.14)
        s.tag = 'head'; s.mark('head'); s.ell((.05,1.03,0),(.315,.270,.310), k=.12); s.ell((.27,.955,0),(.170,.140,.165), k=.10); s.both(lambda z: s.ell((.375,.905,z*.050),(.075,.065,.068), k=.03)); s.ell((.300,.830,0),(.090,.050,.080), k=.03)
        s.ell((.438,.985,0),(.040,.034,.052), k=.016, col='nose'); s.both(lambda z: s.ell((.474,.980,z*.022),(.012,.010,.010), k=.005, col='mouth', op='cut')); s.cone((.452,.950,0),(.425,.880,0),.010,.010, k=.008, col='mouth', op='cut'); s.both(lambda z: s.cone((.425,.878,0),(.375,.855,z*.075),.012,.010, k=.008, col='mouth', op='cut'))
        s.both(lambda z: s.ell((.272,1.085,z*.190),(.050,.056,.050), k=.02, col='dark', op='cut')); s.both(lambda z: s.eye((.258,1.085,z*.180),.056,(1,.10,z*.85),'#3a1c1c',psize=.68))
        for z in (1,-1):
            with s.frame((-.06,1.235,z*.235),(z*38,z*34,8)): s.cone((0,-.03,0),(0,.075,0),.085,.105, k=.03, col='ear', flat=((1,0,0),.36)); s.ell((.052,.070,0),(.034,.080,.078), k=.012, col='pink', op='cut')
        g = np.random.default_rng(4)
        for z in (1,-1):
            for i in range(4): a = -.3+.2*i; s.wire([(.385,.935-.012*i,z*.10),(.40,.94+a*.05,z*.24),(.37,.92+a*.18,z*.36)],.0032,'#ffffff',taper=True,sides=4)
        s.tag = 'leg'; s.both(lambda z: (s.ell((.20,.050,z*.200),(.165,.050,.080), k=.03, col='pink'), [s.ell((.345,.042,z*.200+(i-1.5)*.040),(.050,.032,.022), k=.01, col='pink') for i in range(4)]))
        for z, H in ((1,hands[0]),(-1,hands[1])):
            s.tag = 'arm'; H = np.array(H); s.chain([(.18,.78,z*.27,.115),(*((np.array((.18,.78,z*.27))+H)/2+[0,-.05,z*.03]),.090),(*H,.062)], k=.06)
            with s.frame(H,(0,0,0)): s.ell((.035,.015,0),(.075,.045,.066), k=.02, col='pink'); [s.cone((.05,.02,(i-1.5)*.036),(.095,.060,(i-1.5)*.048),.021,.017, k=.008, col='pink') for i in range(4)]
            with s.frame(H+np.array([.045,.055,0]),(0,52,7 if z > 0 else -8),1.0): s.solid(numeral('6' if z > 0 else '7'))
        s.tag = 'tail'; s.chain([(-.34,.14,0,.066),(-.62,.07,.06,.052),(-.90,.08,.14,.042),(-1.12,.20,.16,.034),(-1.20,.42,.12,.027),(-1.08,.58,.10,.018)], k=.03, col='pink')
    def pat(s, V, N, C):
        w = weights(s); n = noise3(V, 3, 7); n2 = noise3(V, 9, 8); C = mixc(C, s.pal['shade'], smooth(.05,.35,n)*w['body']*.6); H = s.local('head', V); hx, hy, hz = H.T; C = mixc(C, hexc('#f3b9b2'), smooth(.36,.44,hx)*smooth(1.03,.97,hy)*smooth(.10,.04,np.abs(hz))*w['head']*.75)
        return mixc(C, hexc('#d98482'), smooth(.3,.7,np.abs(((V[:,0]*16) % 1)-.5)*2)*w['tail']*.35)
    return s.build(h).paint(pattern=pat, dab=.060, dab_v=.04, dab_n=.38, contrast=.75, clump=.070, clump_h=.007, chisel=.28, tip_v=.12, dab_h=.018, furry=('fur',))
#endregion
if __name__ == '__main__':
    n = sys.argv[1]; globals()[n](*map(float, sys.argv[2:3])).save(f'mesh/{n}.npz')
