"""Junior: one clip, an uppercut from the pouch. Placed on his mother by visuals.py."""
from rig import Rig
from common import *
def animate():
    r = Rig('joey', {}, {}, (0,.5,0))
    crouch = D(chest=(-16,0,0), neck=(-10,0,0), head=(-8,0,0), armR=(0,0,0), foreR=(20,0,0), armL=(0,0,0), foreL=(20,0,0))
    load = D(chest=(-14,-34,0), neck=(6,14,0), head=(6,18,0), armR=(-70,0,0), foreR=(-10,0,0), armL=(10,0,0), foreL=(26,0,0))
    hit = D(chest=(10,34,0), neck=(20,-14,0), head=(20,-20,0), armR=(88,0,0), foreR=(-84,0,0), armL=(-40,0,0), foreL=(44,0,0))
    proud = D(chest=(6,20,0), neck=(8,-6,0), head=(10,-12,8), armR=(96,0,0), foreR=(-66,0,0), armL=(-20,0,0), foreL=(50,0,0))
    r.anim('down_special', 46, [(0,'l',crouch), (3,'l',crouch), (6,'o',load), (9,'x',hit), (14,'l',{**hit, 'chest': (13,38,0)}), (22,'s',proud), (29,'s',proud), (35,'s',crouch), (46,'l',crouch)]); return r
if __name__ == '__main__': animate().glb('glb/joey/joey.glb')
