"""Timing shared by the fighters that perform for themselves: they give key poses, this makes the clips every fighter needs."""
import numpy as np
from kin import S, C, D, hb, grab, throw, pummel, place
def ends(rest, name, lift=None):
    """Absolute targets for a pair of limbs: R(x, y, z, **extras), L(...), both(...). lift: how flat a foot stays once it is off the floor."""
    def one(q, sg):
        def f(x, y, z=None, **k): n = name+q; k = k if lift is None or 'g' in k or y < rest[1]+.03 and 'k' not in k else {**k, 'g': lift}; return {n: (x-rest[0], y-rest[1], 0. if z is None else (z-rest[2])*sg), **{n+a: b for a, b in k.items()}}
        return f
    R, L = one('R', 1), one('L', -1); return R, L, lambda *a, **k: {**R(*a, **k), **L(*a, **k)}
def aim(names, rest, dirs, body=0.):
    """Pitches that point a chain of bones at absolute angles (degrees up from straight ahead), given how far its parent is pitched."""
    o, last = {}, body
    for n, a, d in zip(names, rest, dirs): o[n+'.0'] = d-a-last; last = d-a
    return o
def cyc(u, st, a, up, sw=1.):
    """One step: on the ground for the share st of the cycle, then swung forward. Gives x, y and whether it is planted."""
    if u < st: return a*(1-2*u/st), 0., 1.
    v = (u-st)/(1-st); return -a*np.cos(np.pi*v), up*np.sin(np.pi*v)**sw, 0.
def states(r, K, W, tail=1.):
    """K: key poses by name. W: wiggles for the looping states, {channel: (size, cycles, phase)}."""
    B = r.norm(r.base); A = lambda *a, **k: r.anim(*a, **{'tail': tail, **k})
    def lp(p, w): p = r.norm(p); return lambda t: {**p, **{q: p.get(q, B.get(q, 0.))+a*S(f*t+h) for q, (a, f, h) in w.items()}}
    k = lambda n, *more: next((K[m] for m in (n, *more) if m in K), {})
    A('idle', K.get('idle_frames', 96), lp(k('idle'), W['idle']), loop=True); A('walk', *K['walk'], loop=True); A('run', *K['run'], loop=True)
    A('brake', 17, [(0,'l',k('brake0','brake')), (5,'x',k('brake')), (17,'s',{})]); A('jumpsquat', 6, [(0,'l',{}), (3,'o',k('squat')), (6,'l',k('squat'))])
    A('jump', 44, [(0,'l',k('push','rise')), (10,'o',k('rise')), (24,'s',k('peak','air')), (44,'s',k('air'))]); A('air_jump', 40, k('air_jump') or [(0,'l',k('coil')), (6,'x',k('push','rise')), (22,'s',k('peak','air')), (40,'s',k('air'))])
    A('fall', 40, lp(k('fall','air'), W['fall']), loop=True); A('helpless', 40, lp(k('helpless','air'), W.get('helpless', W['fall'])), loop=True)
    A('land', 14, [(0,'l',k('land0')), (3,'o',k('land','squat')), (14,'s',{})]); A('crouch', 80, lp(k('crouch','squat'), W.get('crouch', W['idle'])), loop=True); A('shield', 60, lp(k('shield'), W.get('shield', {})), loop=True)
    A('roll', 30, k('roll') or [(0,'l',{}), (4,'o',{**r.norm(k('tuck')), 'spin': -20.}), (22,'s',{**r.norm(k('tuck')), 'spin': -345.}), (30,'s',{'spin': -360.})], tail=0 if tail and 'roll' not in K else tail)
    A('spot_dodge', 26, [(0,'l',{}), (5,'x',k('slip')), (16,'l',k('slip')), (26,'s',{})]); A('air_dodge', 40, [(0,'l',k('air')), (5,'x',k('air_slip')), (26,'l',k('air_slip')), (40,'s',k('air'))])
    A('hurt1', 24, [(0,'l',r.lerp(k('hurt1'), .6)), (4,'o',k('hurt1')), (24,'s',{})]); A('hurt2', 24, [(0,'l',r.lerp(k('hurt2'), .6)), (4,'o',k('hurt2')), (24,'s',{})]); A('tumble', 30, lp(k('tumble'), W['tumble']), loop=True)
    A('ko', 30, [(0,'l',k('tumble')), (7,'i',k('lie')), (11,'o',r.lerp(k('lie'), .86)), (16,'i',k('lie')), (30,'l',k('lie'))]); A('getup', 30, [(0,'l',k('lie')), (12,'s',k('rouse','squat')), (30,'s',{})]); A('dizzy', 80, lp(k('dizzy'), W['dizzy']), loop=True)
    A('ledge_hang', 60, lp(k('hang'), W.get('hang', {})), loop=True); A('ledge_climb', 34, [(0,'l',k('hang')), (12,'s',k('climb')), (34,'s',{})])
    A('hold', 60, lp(k('hold'), W.get('hold', {})), loop=True); A('held', 30, lp(k('held'), W['held']), loop=True)
