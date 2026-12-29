from sculpt import *
def big_cat(s, P):
    """P: spine, blades, legs, tail, head pose; shared big-cat anatomy."""
    s.tag = 'body'; s.chain(P['spine'], k=.14)
    for e in P.get('mass', []): s.ell(*e[:2], e[2] if len(e) > 2 else (0,0,0), k=.12)
    s.both(lambda z: s.ell(P['blade'][z], P['blade_r'], (0,0,P.get('blade_rot', -28)), k=.09))
    s.chain(P['neck'], k=.13)
    for name in ('FR','FL','HR','HL'):
        L = P[name]; s.tag = 'leg'; s.chain(L['p'], k=.07)
        if 'haunch' in L: s.ell(*L['haunch'], k=.10)
        x, y, z = L['p'][-1][:3]; q = L.get('paw', 1.0); pr = L.get('pr', 0)
        with s.frame((x, y, z), (0, L.get('yaw', 0), pr), q):
            s.ell((.05,-.035,0),(.125,.070,.105), k=.05)
            for i in range(4):
                zz = (i-1.5)*.054; e = .012*(1.5-abs(i-1.5))
                s.ell((.145+e,-.045,zz),(.060,.050,.036), k=.018)
                if L.get('claw'): s.cone((.185+e,-.045,zz),(.245+e,-.085,zz),.016,.003, k=.006, col='claw')
    s.tag = 'tail'; s.chain(P['tail'], k=.05)
def cat_head(s, P):
    s.tag = 'head'; g = P['g']
    s.ell((0,.03,0),(.200,.170,.185), k=.06); s.ell((-.06,-.02,0),(.17,.17,.20), k=.08)
    s.cone((.04,.105,0),(.275,.020,0),.082,.056, k=.05)                                                     # brow to nose
    s.both(lambda z: s.ell((.235,-.055,z*.055),(.095,.068,.068),(0,z*-12,0), k=.03, col='white'))            # whisker pads
    s.cone((.02,-.135-.02*g,0),(.215,-.165-.035*g,0),.080,.052, k=.03, col='white', flat=((0,1,0),.8))                # lower jaw
    s.ell((.318,.012,0),(.032,.030,.050),(0,0,-18), k=.018, col='nose')
    s.both(lambda z: s.ell((.345,.004,z*.024),(.012,.010,.012), k=.006, col='dark', op='cut'))
    s.ell((.235,-.112-.008*g,0),(.135,.020+.018*g,.080),(0,0,10*g), k=.012, col='gum', op='cut'); s.ell((.190,-.140-.016*g,0),(.085,.020,.040),(0,0,8), k=.008, col='tongue')
    s.both(lambda z: s.cone((.292,-.085,z*.046),(.300,-.150-.030*g,z*.050),.019,.004, k=.005, col='claw')); s.both(lambda z: s.cone((.236,-.165-.030*g,z*.036),(.246,-.120-.015*g,z*.038),.013,.003, k=.005, col='claw'))
    s.both(lambda z: s.ell((.158,.052,z*.092),(.034,.032,.036), k=.02, col='dark', op='cut'))
    s.both(lambda z: s.eye((.138,.050,z*.086),.040,(1,-.06,z*.34),P['iris'], psize=.30))
    s.both(lambda z: s.cone((.196,.060,z*.050),(.142,.094,z*.130),.024,.021, k=.010))                       # scowling brow
    s.both(lambda z: s.cone((.185,.018,z*.060),(.125,.022,z*.128),.014,.012, k=.012, col='white'))
    for z in (1,-1):                                                                                      # ears, back a touch
        with s.frame((-.045,.165,z*.128),(z*22, z*(28), 12)):
            r = P.get('ear', 1); s.cone((-.01,-.03,0),(-.01,.085*r,0),.078*r,.046*r, k=.025, flat=((1,0,0),.42)); s.ell((.034,.050*r,0),(.026,.062*r,.046*r), k=.012, col='white', op='cut')
    for i in range(P['ruff']):                                                                              # cheek ruff
        for z in (1,-1):
            a = i/max(P['ruff']-1,1); y = .06-.24*a; s.cone((.0-.03*a,y,z*.150),(-.10-.05*a,y-.10-.05*a,z*(.265-.05*a)),.066,.008, k=.03, col='white' if i % 2 else 'fur')
def tiger(h=.0085):
    s = Sculpt(dict(fur='#d9711c', white='#f1e3c8', dark='#17120f', claw='#d8c497', nose='#c2675a', gum='#3d1417', tongue='#c4605c', stripe='#1c1412', scar='#e0a58c'))
    P = dict(spine=[(-.86,.92,0,.27),(-.45,.90,0,.285),(.02,.84,0,.315),(.42,.86,0,.34)],
             mass=[((-.10,.70,0),(.42,.20,.22)), ((.46,.72,0),(.26,.28,.25))],
             blade={1:(.42,1.08,.20), -1:(.36,1.13,-.20)}, blade_r=(.21,.24,.13), neck=[(.48,.96,0,.28),(.82,.98,.02,.215)],
             FR=dict(p=[(.46,.86,.27,.215),(.38,.52,.33,.150),(.60,.22,.34,.112),(.68,.10,.34,.095)], paw=1.28, claw=1),
             FL=dict(p=[(.50,.86,-.26,.205),(.72,.62,-.32,.150),(1.06,.50,-.32,.115),(1.20,.44,-.32,.095)], paw=1.28, claw=1, pr=-30),
             HR=dict(p=[(-.80,.86,.20,.24),(-.52,.52,.28,.155),(-.90,.30,.28,.082),(-.84,.10,.28,.078)], haunch=((-.76,.78,.19),(.27,.30,.17),(0,0,-20)), paw=1.12),
             HL=dict(p=[(-.86,.86,-.20,.23),(-.84,.50,-.28,.150),(-1.22,.32,-.28,.080),(-1.20,.10,-.28,.076)], haunch=((-.84,.78,-.19),(.26,.30,.16),(0,0,-5)), paw=1.12),
             tail=[(-1.06,.98,0,.085),(-1.34,.86,.04,.075),(-1.60,.90,.10,.070),(-1.74,1.12,.12,.068),(-1.66,1.36,.08,.066),(-1.50,1.44,.04,.050)])
    big_cat(s, P)
    with s.frame((1.02,.98,.05),(0,-20,-6),1.18): s.mark('head'); cat_head(s, dict(iris='#e9b92e', ruff=5, g=1, ear=.9))
    s.tag = 'body'; r = np.random.default_rng(3)
    for i in range(12): z = r.uniform(-.16,.16); x = r.uniform(.45,.80); s.cone((x,.72,z),(x-.10,.50+r.uniform(-.03,.05),z*1.2),.075,.008, k=.03, col='white')      # chest fur
    def pat(s, V, N, C):
        W = sum(s.tw.values())+1e-9; w = {k: v/W for k, v in s.tw.items()}; n = noise3(V, 2.2, 7); n2 = noise3(V, 5, 8); x, y, z = V.T
        belly = smooth(.66,.50, y+.04*n)*w['body']; inner = smooth(.10,-.25, N[:,2]*np.sign(z))*w['leg']*smooth(.75,.5,y); C = mixc(C, s.pal['white'], np.clip(belly+inner*.8, 0, 1))
        deep = smooth(.8,1.15,y+.06*n)*w['body']; C = mixc(C, hexc('#b84d12'), deep*.7)
        # body stripes: slanted, forked bands that thin toward the belly
        u = x*4.1+.55*n+.30*n2-.35*np.abs(z)+.25*(y-.8); b = np.abs((u % 1)-.5)*2; wid = .30+.24*smooth(.55,1.1,y)+.14*n2; st = smooth(1-wid,1-wid+.10,b)*smooth(-.75,-.35,n+.5*n2)*w['body']*smooth(.50,.66,y)
        u = y*7.5+.5*n+.3*n2; b = np.abs((u % 1)-.5)*2; wid = .36+.18*n2; st = np.maximum(st, smooth(1-wid,1-wid+.12,b)*w['leg']*smooth(.20,.34,y)*smooth(-.6,.3,-N[:,0]+.6*np.abs(N[:,2])))
        d = np.hypot(np.hypot(x+1.06,y-.98),z); tl = np.where(x < -1.0, np.arctan2(y-1.05,-(x+1.30))*1.0+d*1.6, 0); b = np.abs(((tl*2.6) % 1)-.5)*2; st = np.maximum(st, smooth(.50,.62,b)*w['tail'])
        tipm = smooth(-1.62,-1.50,x)*smooth(1.30,1.38,y)*w['tail']; st = np.maximum(st, tipm)
        H = s.local('head', V); hx, hy, hz = H.T; hw = w['head']; az = np.abs(hz)
        st = np.maximum(st, hw*smooth(.13,.18,hy)*smooth(.12,-.02,hx-.02)*smooth(.45,.62,np.abs(((hx*9+az*5+.3*n2) % 1)-.5)*2)*smooth(.16,.11,az))        # forehead chevrons
        st = np.maximum(st, hw*smooth(.12,.15,az)*smooth(.10,.02,hx)*smooth(.10,.05,hy)*smooth(.52,.68,np.abs(((hx*7.5-hy*3.5+.35*n2) % 1)-.5)*2))        # cheek bars
        es = smooth(.052,.030,np.hypot(hy-.125,(az-.085)*.9))*smooth(.05,.10,hx)*hw; C = mixc(C, s.pal['white'], es)                                       # white eye spots
        st = np.maximum(st, hw*smooth(.062,.050,np.hypot(np.hypot(hx-.150,hy-.045),(az-.095)))*.9)
        earb = hw*smooth(.21,.25,hy)*smooth(.02,-.02,hx+.05)*smooth(.2,-.2,N[:,0]); st = np.maximum(st, earb*.95)
        return mixc(C, s.pal['stripe'], np.clip(st, 0, 1))
    return s.build(h).paint(pattern=pat, dab=.07, clump=.075, clump_h=.018, chisel=.5, furry=('fur','white'))
def mixc(C, c, m): return C*(1-m[:, None])+np.asarray(c)*m[:, None]
def puma(h=.008):
    s = Sculpt(dict(fur='#c08a52', white='#f0e0c6', dark='#1c1512', claw='#d8c497', nose='#b5695c', gum='#3d1417', tongue='#c4605c', tip='#2a1c15'))
    # a drawn bow: hips high and loaded, chest near the ground
    P = dict(spine=[(-.72,1.00,0,.225),(-.36,1.02,0,.205),(.06,.86,0,.225),(.40,.68,0,.245)], mass=[((.42,.56,0),(.20,.20,.18))],
             blade={1:(.36,.86,.16), -1:(.42,.88,-.16)}, blade_r=(.16,.19,.095), neck=[(.46,.76,0,.19),(.78,.86,.02,.145)],
             FR=dict(p=[(.42,.66,.20,.150),(.26,.36,.27,.105),(.60,.14,.27,.080),(.70,.085,.27,.075)], paw=1.02, claw=1),
             FL=dict(p=[(.46,.66,-.20,.145),(.46,.34,-.26,.105),(.86,.14,-.26,.080),(.98,.085,-.26,.075)], paw=1.02, claw=1),
             HR=dict(p=[(-.72,.94,.16,.225),(-.36,.62,.24,.150),(-.78,.32,.24,.075),(-.66,.085,.24,.068)], haunch=((-.66,.86,.16),(.27,.29,.15),(0,0,-35)), paw=.95),
             HL=dict(p=[(-.76,.94,-.16,.215),(-.56,.56,-.24,.145),(-1.00,.32,-.24,.073),(-.92,.085,-.24,.068)], haunch=((-.74,.86,-.16),(.25,.29,.15),(0,0,-20)), paw=.95),
             tail=[(-.90,1.08,0,.070),(-1.18,1.12,.03,.066),(-1.46,.98,.08,.066),(-1.70,.94,.12,.070),(-1.90,1.08,.10,.074),(-1.96,1.26,.06,.062)])
    big_cat(s, P)
    with s.frame((.95,.92,.05),(0,-22,-4),.92): s.mark('head'); cat_head(s, dict(iris='#9fbf4a', ruff=0, g=.6, ear=1.05))
    def pat(s, V, N, C):
        W = sum(s.tw.values())+1e-9; w = {k: v/W for k, v in s.tw.items()}; n = noise3(V, 2.2, 7); n2 = noise3(V, 5, 8); x, y, z = V.T
        belly = smooth(.1,-.6, N[:,1]+.2*n)*w['body']; C = mixc(C, s.pal['white'], np.clip(belly, 0, 1)*.9); C = mixc(C, hexc('#8a5a30'), smooth(.35,.95,N[:,1]+.2*n)*w['body']*.6)
        C = mixc(C, s.pal['tip'], smooth(-1.80,-1.88,x+.03*n2)*w['tail']); H = s.local('head', V); hx, hy, hz = H.T; az = np.abs(hz); hw = w['head']
        m = smooth(.05,.03,np.abs(np.hypot(hx-.235,hy+.03)-.125))*smooth(.03,.055,az)*smooth(-.10,-.05,hy)*smooth(.02,-.01,hy); C = mixc(C, s.pal['tip'], m*hw*.9)     # moustache mark
        C = mixc(C, s.pal['tip'], hw*smooth(.058,.046,np.hypot(np.hypot(hx-.150,hy-.045),(az-.095)))*.85); C = mixc(C, s.pal['tip'], hw*smooth(.20,.25,hy)*smooth(.2,-.2,N[:,0])*.8)
        # old claw rake across the shoulder
        for i in range(3): C = mixc(C, hexc('#ecc7a4'), smooth(.016,.006,np.abs((x-.36)*.55+(y-.80)+.055*i-.06))*smooth(.14,.10,np.abs(x-.36))*smooth(.05,.1,z)*w['body'])
        return C
    return s.build(h).paint(pattern=pat, dab=.06, clump=.06, clump_h=.010, chisel=.55, furry=('fur','white'))
if __name__ == '__main__':
    import sys; n = sys.argv[1]; dict(tiger=tiger, puma=puma)[n](*map(float, sys.argv[2:3])).save(f'mesh/{n}.npz')
