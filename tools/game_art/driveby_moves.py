"""The mog that drives by: one clip, shown instead of Gnocci during his dash attack. Nose toward +x, which the game points at the camera."""
from rig import Rig
from common import *
def animate():
    r = Rig('driveby', {}, {}, (0,1.,0))
    def pose(t):
        f = t*42; k = max(0, 1-abs(f-9)/6); s = S(f/26)                                   # a flex as it hits, then he just stands there while the ground goes by
        return D(chest=(3*k+1.2*s,0,0), neck=(-1.5*k,0,0), head=(-2*k-.8*s,0,0), armL=(0,0,-7*k-1.6*s), foreL=(0,0,-5*k-1.6*s), tail1=(0,12*S(f/40),0), tail2=(0,10*S(f/40-.1),0), root=(0,.010*s+.025*k,0))
    r.anim('dash_attack', 42, pose); return r
if __name__ == '__main__': animate().glb('glb/driveby/driveby.glb')
