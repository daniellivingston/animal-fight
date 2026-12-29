from kit import *; import sys
g = np.random.default_rng(11)
def assets():
    P = dict(bark='#6a4a36', moss='#6f8f34', wood='#c98a4e', dark='#2c1d18', root='#5a3e30', fungus='#e08a3c', lichen='#9db7a0')
    # deck: a fallen kapok, 16 m of flat top. 1 unit = 6 m
    s = Sculpt(P); s.chain([(-1.42,-.27,0,.33),(-.5,-.25,.02,.30),(.6,-.25,0,.285),(1.40,-.27,0,.27)], k=.1, col='bark')
    for i in range(9): a = 2*np.pi*i/9; s.chain([(-1.28,-.26,0,.12),(-1.50,-.26+.34*np.sin(a),.34*np.cos(a),.075),(-1.60-.1*(i%2),-.26+.60*np.sin(a),.58*np.cos(a),.030)], k=.07, col='root')
    for i in range(12): a = 2*np.pi*i/12; s.cone((1.34,-.27+.17*np.sin(a),.17*np.cos(a)),(1.62+.08*(i%3),-.27+.19*np.sin(a),.19*np.cos(a)),.055,.008,k=.03,col='wood')
    s.ell((1.44,-.27,0),(.12,.15,.15),k=.03,col='wood')
    for x in np.linspace(-1.2,1.2,15): z = .30*(1 if g.random() < .8 else -1); y = g.uniform(-.42,-.12); s.chain([(x,y,z*.9,.030),(x+.22,y+.02,z*.98,.034),(x+.42,y-.01,z*.88,.02)], k=.03, col='bark')         # bark ridges
    for x, y in ((-.92,-.30),(-.80,-.40),(-1.0,-.42),(.42,-.36),(.55,-.44),(1.05,-.34)): s.ell((x,y,.29),(.10,.022,.11),(12,0,4),k=.012,col='fungus')
    s.box((0,.25,0),(2.2,.25,1),k=.03,col='moss',op='cut',rd=.0)
    for x in np.linspace(-1.33,1.33,34): s.ell((x,-.03,g.choice([-1,1])*g.uniform(.20,.27)),(.09,.035,.07),k=.05,col='moss')
    s.box((0,-.030,0),(1.334,.030,.26),k=.03,col='moss',rd=.02)
    def pat(s, V, N, C): n = noise3(V, 5, 2); return mixc(C, s.pal['moss'], smooth(.35,.8,N[:,1]+.5*n)*.85*(1-np.clip(s.reg['fungus']*1.5,0,1)))
    sculpted('am_deck', s, .0115, pattern=pat, chisel_size=.13)
    # standing trunks that carry it
    s = Sculpt(P); s.chain([(0,.1,0,.20),(0,-.7,0,.22),(.02,-1.6,0,.30)], k=.1, col='bark')
    for i in range(7): a = 2*np.pi*i/7+.3; s.chain([(.12*np.cos(a),-.2,.12*np.sin(a),.05),(.22*np.cos(a),-1.0,.22*np.sin(a),.07),(.62*np.cos(a),-1.7,.62*np.sin(a),.05)], k=.08, col='root')
    sculpted('am_post', s, .02)
    # hanging log platforms, 4.5 m wide
    s = Sculpt(P); s.chain([(-.375,-.035,0,.058),(.375,-.035,0,.052)], k=.03, col='bark'); s.chain([(-.35,-.035,.09,.050),(.36,-.035,.09,.048)], k=.02, col='bark'); s.chain([(-.36,-.035,-.09,.050),(.35,-.035,-.09,.048)], k=.02, col='bark')
    s.box((0,-.012,0),(.372,.014,.13),k=.03,col='moss',rd=.01); s.box((0,.10,0),(.6,.10,.4),k=.01,col='moss',op='cut',rd=0)
    for x in (-.28,.28): s.chain([(x,.03,.15,.014),(x,-.10,.10,.016),(x,-.10,-.10,.016),(x,.03,-.15,.014)], k=.01, col='root'); s.cone((x,.0,.14),(x*.96,1.2,.02),.011,.009,k=.01,col='root'); s.cone((x,.0,-.14),(x*.96,1.2,-.02),.011,.009,k=.01,col='root')
    sculpted('am_plat', s, .0085, chisel_size=.09, dab=.05)
    # background kapok: buttress roots, bare column
    s = Sculpt(P); s.chain([(0,-1.6,0,.26),(0,-.6,0,.20),(.03,1.0,0,.17),(.0,2.4,0,.19)], k=.1, col='bark')
    for i in range(8): a = 2*np.pi*i/8+.2; s.chain([(.10*np.cos(a),.0,.10*np.sin(a),.05),(.26*np.cos(a),-.9,.26*np.sin(a),.06),(.85*np.cos(a),-1.65,.85*np.sin(a),.05)], k=.10, col='root')
    for a, y, q in ((.4,1.3,1),(2.7,1.7,.9),(1.4,2.0,.8),(3.6,1.1,.7)): s.chain([(0,y,0,.09),(.45*q*np.cos(a),y+.22,.45*q*np.sin(a),.06),(1.05*q*np.cos(a),y+.34,1.05*q*np.sin(a),.03)], k=.07, col='bark')
    sculpted('am_tree', s, .026)
    # emerald tree boa looped over a liana
    s = Sculpt(dict(fur='#3f9a3a', white='#f0f0d8', belly='#d9d56a', dark='#101810', vine='#4a3a2a')); s.chain([(-.6,1.10,0,.03),(.0,1.02,0,.035),(.6,1.12,0,.03)], k=.02, col='vine')
    s.chain([(.18,1.10,.07,.03),(.16,1.16,-.05,.055),(.10,.92,-.08,.06),(.04,1.10,.07,.065),(-.02,1.17,-.05,.068),(-.08,.86,-.06,.07),(-.12,1.08,.08,.072),(-.16,1.18,-.03,.07),(-.22,.80,-.02,.062),(-.14,.52,.06,.055),(-.02,.40,.04,.045),(.10,.44,.02,.040)], k=.02)
    with s.frame((.14,.45,.02),(0,-20,8),.62): s.ell((.04,.0,0),(.16,.075,.115),k=.04); s.ell((.15,-.005,0),(.09,.055,.075),k=.03); s.both(lambda z: s.eye((.13,.045,z*.070),.032,(.7,.1,z*.8),'#e8c93a',pupil='slit')); s.chain([(.23,-.02,0,.006),(.13,-.02,.10,.007)],k=.006,col='dark',op='cut')
    def pat(s, V, N, C): q = noise3(V, 7, 2); return mixc(C, s.pal['white'], smooth(.72,.86,np.abs(((V[:,0]*4+V[:,1]*6+.5*q) % 1)-.5)*2)*smooth(-.1,.5,N[:,1]+.3*q)*np.clip(s.reg['fur'],0,1)*.9)
    s.build(.0085).paint(pattern=pat, furry=('fur',), clump=.04, clump_h=.008, chisel=.2, dab=.05).save('mesh/am_boa.npz')
    warm = ['#12301f','#1f5130','#3f7f38','#8fb242','#e2d56a']; leaves('am_canopy', [((g.uniform(-5,5),g.uniform(-1,1.4),g.uniform(-1.5,1.5)), (g.uniform(1.4,2.4),g.uniform(.7,1.2),1.2)) for _ in range(12)], 900, .55, warm, 2)
    leaves('am_bush', [((g.uniform(-3,3),g.uniform(-.4,.4),g.uniform(-.8,.8)), (1.1,.8,.8)) for _ in range(9)], 380, .5, ['#0f2b24','#1c5038','#2f7a45','#79a83f'], 3, thin=.5)
    g2 = np.random.default_rng(5); blades('am_grass', [(g2.uniform(-7.9,7.9),-.03,g2.choice([-1.45,1.42])+g2.uniform(-.14,.14)) for _ in range(420)], .34, .055, ['#7fa03a','#5e8a34','#a9bd4d'], 1)
    fern = []; dr = []
    for cx, cz in ((-7.4,-1.2),(-6.9,1.3),(-2.2,-1.45),(2.6,-1.4),(6.8,-1.3),(7.5,1.2)):
        for k in range(13): a = 2*np.pi*k/13+g2.uniform(-.2,.2); fern.append((cx,-.05,cz)); dr.append((np.cos(a),0,np.sin(a)))
    blades('am_fern', fern, 1.05, .20, ['#3f8a45','#5fa548','#2e7040'], 2, .75, 7, dr)
    fg = [(0,0,0)]*15; blades('am_big', fg, 3.1, .85, ['#0d2a22','#12382b','#184632'], 4, .85, 9, [(np.cos(a),0,np.sin(a)) for a in np.linspace(0,2*np.pi,15,endpoint=False)])
    v = Sculpt(dict(bark='#3a3a28')); 
    for x, d in ((-1.35,.5),(-.95,.2),(.1,.35),(.98,.25),(1.5,.6)): v.chain([(x,1.9,-.25,.012),(x+.05,1.1,-.25,.014),(x+.02,1.9-1.2*d-.4,-.24,.010)], k=.01, col='bark')
    sculpted('am_vines', v, .014)
def scene(out, size=(1920,1080), samples=20, people=True, c=None, threads=4):
    hz = lambda f, low, col='#f2c878': dict(col=hexc(col).tolist(), f=f, low=low, y0=-9, y1=7)
    m = [put('am_deck',scale=6), put('am_post',(-4.6,-3.1,-.2),6), put('am_post',(4.4,-3.1,-.3),6,70), put('am_plat',(-3.75,2.6,0),6), put('am_plat',(3.75,2.6,0),6,180), put('am_grass'), put('am_fern'), put('am_vines',scale=6)]
    for x, z, k, y, f, low, col in ((-10.5,-9,5.6,0,.20,.75,'#8fc0a0'),(9.5,-11,6.2,40,.26,.80,'#8fc0a0'),(-2.6,-22,6.5,80,.52,.92,'#e0c884'),(16,-24,7,10,.50,.90,'#9cc4a4'),(-19,-25,7,130,.52,.90,'#b8c890'),(5.5,-38,8,200,.72,.96,'#f0cf88'),(-11,-42,8,20,.74,.97,'#f4d28a'),(24,-44,8,90,.74,.96,'#b9d0a8')): m.append(put('am_tree',(x,-1.5,z),k,y,haze=hz(f,low,col)))
    for x, y, z, k, a, f, col in ((-10,9.8,-9,1.1,0,.10,'#8fc0a0'),(10,10.4,-10,1.2,30,.16,'#8fc0a0'),(0,12.6,-14,1.3,0,.30,'#e0c884'),(-19,11,-26,1.9,10,.52,'#cfcf90'),(17,12,-26,1.9,0,.50,'#9cc4a4'),(4,15,-34,1.9,0,.62,'#f0cf88')): m.append(put('am_canopy',(x,y,z),k,a,haze=hz(f,f+.1,col)))
    for x, y, z, k, a, f, low, col in ((-9,-5.2,-5,1.5,0,.12,.6,'#7fb8a0'),(9,-5.6,-6,1.6,20,.15,.6,'#7fb8a0'),(0,-7.6,-9,1.9,0,.30,.8,'#a8c896'),(-14,-7,-18,2.6,0,.55,.9,'#c8cc90'),(13,-7,-18,2.6,0,.52,.9,'#a0c8a4'),(1,-9,-30,3.4,0,.74,.97,'#eccf8c')): m.append(put('am_bush',(x,y,z),k,a,haze=hz(f,low,col)))
    m += [put('am_boa',(8.0,2.9,-1.6),3.0,-12)]
    m += [put('am_big',(-6.6,-3.0,8.4),.62,0), put('am_big',(6.9,-3.2,8.4),.62,40), put('am_canopy',(-7.4,6.6,7.0),.42,0,tint=(.35,.45,.5)), put('am_canopy',(7.6,6.9,7.0),.42,20,tint=(.35,.45,.5))]
    if people: m += [fighter('gorilla',-1.45,k=1.04), fighter('tiger',2.3,face=-1,k=1.04)]
    c = c or cam(19,.0,2.2)
    li = [['SUN',[-5,9,3.5],[0,0,0],3.7,[1,.86,.62],3],['AREA',[-6,7,-9],[0,1,0],1500,[1,.80,.45],6],['AREA',[7,4,9],[0,1,0],620,[.50,.75,.80],7]]
    shoot(m, out, c['yaw'], c['elev'], c['at'], c['dist'], size, c['fov'], samples, li, ground=False, ambient=[[.26,.46,.47],.95], threads=threads)
    W, H = size; bg = sky(size, [(0,'#4f9a8c'),(.3,'#a9c98e'),(.55,'#ffe09a'),(.8,'#e6cf90'),(1,'#9ab98c')], (.36,.24), '#fff3c4', .42, .95)
    finish(np.array(Image.open(out)), bg, out.replace('.png','.jpg'), rays=((.34,-.12),'#ffe9a8',.42), motes=90, r=3 if H > 900 else 2, vig=.32)
if __name__ == '__main__':
    if 'a' in sys.argv[1]: assets()
    if 's' in sys.argv[1]: scene('out/amazon_s.png', (1120,630), 10)
    if 'f' in sys.argv[1]: scene('out/amazon.png', (1920,1080), 28)
