from sculpt import *
def gorilla(h=.012):
    s = Sculpt(dict(fur='#2c303e', silver='#b9c4cc', mid='#4a546c', skin='#40343a', face='#4b3c40', lip='#6e5052', dark='#15131a', nail='#1f1b1f', tooth='#efe2c4', scar='#a5786c'))
    # torso: a wedge, all chest
    s.chain([(-.62,.78,0,.33),(-.30,.90,0,.42),(.12,1.14,0,.50),(.36,1.24,0,.44)], k=.18)
    s.ell((-.18,.80,0),(.44,.34,.42), k=.15)                       # belly
    s.ell((-.30,1.10,0),(.50,.26,.40),(0,0,22), k=.12, col='silver')   # silver saddle
    s.ell((-.62,.86,0),(.26,.26,.34), k=.12, col='silver')
    s.ell((.24,1.54,0),(.34,.25,.30),(0,0,-8), k=.14)               # trapezius hump
    s.both(lambda z: s.ell((.50,1.13,z*.20),(.20,.24,.24),(0,0,15), k=.07, col='skin'))     # pecs
    def arm(z, el, wr, fist_r):
        sh = (.36,1.36,z*.50)
        s.ell(sh,(.31,.33,.28),(0,0,-10), k=.07)                                          # deltoid
        s.chain([(*sh,.21),(*el,.175)], k=.09)
        m = [el[i]*.55+wr[i]*.45 for i in range(3)]
        s.chain([(*el,.185),(*m,.235),(*wr,.145)], k=.07)                                   # oversized forearm
        d = np.array(wr)-np.array(el); d /= np.linalg.norm(d)
        for i, (t, o) in enumerate([(.02,-.17),(.22,-.20),(.42,-.17),(-.12,-.15),(.32,-.13)]):      # hanging forearm fur
            p = np.array(el)*(1-t)+np.array(wr)*t; q = p+np.array([o*1.45,.0,z*(.03+.05*(i%2))]); s.cone(q*.50+p*.50, q+d*.24+np.array([-.05,-.02,0]), .080,.008, k=.025, col='mid')
        with s.frame(wr, fist_r):                                                      # knuckle fist, local -y = down the arm
            s.ell((.03,-.09,0),(.15,.13,.17), k=.06, col='skin')
            for i in range(4):
                zz = (i-1.5)*.083; s.chain([(.08,-.07,zz,.060),(.155,-.165,zz,.062),(.03,-.225,zz,.052)], k=.018, col='skin')
                s.ell((.150,-.150,zz),(.046,.040,.040), k=.02, col='lip')
            s.chain([(.02,-.05,-z*.15,.055),(.12,-.14,-z*.17,.05),(.16,-.17,-z*.12,.04)], k=.02, col='skin')
    arm(1,(.44,.82,.82),(.72,.27,.74),(0,0,4)); arm(-1,(.62,.84,-.78),(1.00,.27,-.60),(0,0,8))
    def leg(z, kn, an):
        s.ell((-.56,.72,z*.27),(.30,.30,.22),(0,0,-25), k=.10); s.chain([(-.54,.68,z*.30,.25),(*kn,.185)], k=.09)
        s.chain([(*kn,.18),(*an,.105)], k=.06)
        a = np.array(an); s.chain([(a[0]-.06,.085,a[2],.085),(a[0]+.20,.075,a[2]+z*.03,.085)], k=.06, col='skin')
        for i in range(4): s.cone((a[0]+.20,.07,a[2]+z*.03+(i-1.5)*.055),(a[0]+.32,.045,a[2]+z*.03+(i-1.5)*.062),.042,.036,k=.018,col='skin')
        s.chain([(a[0]+.06,.06,a[2]-z*.08,.05),(a[0]+.19,.045,a[2]-z*.17,.042)], k=.03, col='skin')
        for t in (0,.5): s.cone((kn[0]*(1-t)+an[0]*t-.10,kn[1]*(1-t)+an[1]*t,kn[2]+z*.03),(kn[0]*(1-t)+an[0]*t-.20,kn[1]*(1-t)+an[1]*t-.16,kn[2]+z*.03),.08,.012,k=.04)
    leg(1,(-.22,.47,.50),(-.50,.16,.46)); leg(-1,(-.38,.42,-.46),(-.74,.16,-.42))
    # head
    with s.frame((.80,1.50,.03),(0,-16,-8),1.26):
        s.ell((-.02,.04,0),(.20,.20,.175), k=.08); s.ell((-.09,.20,0),(.17,.16,.085),(0,0,14), k=.09)      # skull, crest
        s.ell((-.10,-.05,0),(.18,.20,.21), k=.10)                                                       # jaw muscle
        s.ell((.10,.02,0),(.10,.14,.135), k=.05, col='face')
        s.chain([(.150,.070,-.135,.036),(.198,.085,-.055,.050),(.205,.070,0,.040),(.200,.108,.058,.050),(.150,.098,.135,.036)], k=.03, col='face')   # brow bar
        s.ell((.180,-.115,0),(.135,.100,.138), k=.05, col='face')                                         # muzzle
        s.ell((.20,-.185,0),(.085,.050,.090), k=.03, col='lip')                                             # lower lip / chin
        s.chain([(.255,-.150,.085,.013),(.292,-.153,.03,.014),(.292,-.150,-.03,.014),(.250,-.128,-.095,.013)], k=.012, col='dark', op='cut')   # crooked smirk
        s.cone((.268,-.158,-.062),(.272,-.118,-.064),.014,.004,k=.004,col='tooth')
        s.both(lambda z: s.ell((.272,-.028,z*.050),(.050,.042,.052),(0,0,-20), k=.022, col='skin'))       # nostrils
        s.both(lambda z: s.ell((.318,-.040,z*.048),(.026,.019,.024), k=.012, col='dark', op='cut'))
        s.cone((.19,.03,0),(.255,-.01,0),.036,.034,k=.03,col='skin')
        s.both(lambda z: s.ell((.190,.020,z*.072),(.030,.028,.034), k=.02, col='dark', op='cut'))
        s.both(lambda z: s.eye((.168,.022,z*.072),.037,(1,-.12,z*.10),'#e8982c', psize=.34))
        s.both(lambda z: s.cone((.204,.044+.008*(z>0),z*.035),(.176,.058+.012*(z>0),z*.120),.027,.024,k=.010,col='face'))        # heavy lids
        s.both(lambda z: s.ell((-.04,.03,z*.185),(.045,.055,.022),(0,z*20,0), k=.02, col='skin'))
        s.both(lambda z: [s.cone((-.02-.06*i,-.10-.02*i,z*.18),(-.06-.09*i,-.27+.02*i,z*(.22+.01*i)),.065,.01,k=.04) for i in range(3)])
        s.cone((.150,.105,-.105),(.205,.00,-.128),.010,.007,k=.008,col='scar')                              # brow scar
    # shoulder ruff and back fur clumps
    r = np.random.default_rng(4)
    for i in range(26):
        t = r.uniform(0, 1); z = r.choice([-1, 1]); x = .42-1.05*t; y = 1.62-.62*t+r.uniform(-.03,.03); zz = z*r.uniform(.05,.36)
        y -= (abs(zz)/.42)**2*.16; s.cone((x,y-.03,zz),(x-r.uniform(.22,.34),y-.0-r.uniform(.0,.08),zz*1.2),.085,.008,k=.03,col='silver' if t > .38 else 'fur')
    def pat(s, V, N, C):
        g = smooth(.08,-.32, V[:,0]+.10*noise3(V, 3.2, 5)) * smooth(.62,.98, V[:,1]+.07*noise3(V, 4, 2)) * smooth(.60,.40, np.abs(V[:,2]))
        C = C*(1-g[:,None]*.85)+s.pal['silver']*g[:,None]*.85
        d = smooth(.40,.0, V[:,1])*.35                                  # river mud on the knuckles and feet
        return C*(1-d[:,None])+hexc('#7a5238')*d[:,None]
    return s.build(h).paint(pattern=pat, dab=.085, clump=.105, clump_h=.042, furry=('fur','silver','mid'))
if __name__ == '__main__':
    import sys; gorilla(float(sys.argv[1]) if len(sys.argv) > 1 else .012).save('mesh/gorilla.npz')
