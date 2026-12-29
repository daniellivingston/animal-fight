"""The mog: one clip, shown instead of Gnocci while the special lasts. Nose toward +x, which the game points at the camera."""
from rig import Rig
from common import *
def animate():
    r = Rig('mog', {}, {}, (0,1.,0)); b = lambda f, p=22.: 1+.0*f if f < 0 else float(np.sin(2*np.pi*f/p))
    def pose(t):
        f = t*88; k = max(0, 1-abs(f-37)/7); s = b(f)                                      # breathes, then flexes on the frame it hits
        return D(chest=(-2+4*k+1.5*s,0,0), neck=(2-3*k,0,0), head=(3-7*k-1.2*s, 7*S(f/70)*(1-k), -5+5*k), armR=(0,-9*k,-10+15*k+1.6*s), armL=(0,9*k,10-15*k-1.6*s), foreR=(0,0,-7+13*k+2*s), foreL=(0,0,7-13*k-2*s), tail1=(0,14*S(f/44),0), tail2=(0,10*S(f/44-.1),0), root=(0,.012*s+.03*k,0))
    r.anim('neutral_special', 88, pose); return r
if __name__ == '__main__': animate().glb('glb/mog/mog.glb')
