"""Borrowed performances. A Kin rig plays another fighter's clips on its own body: limb and body offsets are
scaled to its legs and belly height, and every attack is retimed to its own frame data. Its own module then
replaces the clips that make it who it is. Hitboxes name a bone and are placed where the clip puts it."""
import numpy as np
from rig import Rig
S, C = lambda t: float(np.sin(2*np.pi*t)), lambda t: float(np.cos(2*np.pi*t))
D = lambda *a, **k: {q: v for d in (*a, k) for q, v in d.items()}
def hb(s, e, at, r, dmg, ang=361, bk=20., kg=100., near=0, **k):
    """at: (x, y) in units, 'bone', ('bone', dx, dy) in units, or ('bone', (x, y, z)) in the bone's own space. near: also hit this share of the way to the body."""
    return dict(start_frame=s, end_frame=e, offset=at, radius=r, damage=dmg, angle=ang, base_knockback=bk, knockback_growth=kg, near=near, **k)
def grab(s, e, at, r, near=.45): return dict(start_frame=s, end_frame=e, offset=at, radius=r, grab=True, near=near)
def throw(f, dmg, ang, bk, kg, **k): return dict(start_frame=f, end_frame=f, offset=(6, 8), radius=4, damage=dmg, angle=ang, base_knockback=bk, knockback_growth=kg, **k)
def pummel(f, dmg, lag): return dict(start_frame=f, end_frame=f, damage=dmg, hitlag_multiplier=lag)
def place(moves, r):
    """Turns bone names into offsets, measured on the clip while the hitbox is active."""
    out = {}
    for slot, m in moves.items():
        hs = []
        for h in m['hitboxes']:
            h = dict(h); near = h.pop('near', 0); at = h.get('offset')
            if isinstance(at, str) or (at and isinstance(at[0], str)):
                b, dx, dy, off = (at, 0, 0, (0,0,0)) if isinstance(at, str) else (at[0], 0, 0, at[1]) if len(at) == 2 else (*at, (0,0,0)); p = np.mean([r.tip(slot, f, b, off) for f in range(h['start_frame'], h['end_frame']+1)], 0)*10; h['offset'] = (round(float(p[0]+dx)*2)/2, round(float(p[1]+dy)*2)/2)
            hs.append(h)
            if near: x, y = h['offset']; hs.append({**h, 'offset': (round(x*near*2)/2, round((y*near+r.mid*(1-near))*2)/2)})
        out[slot] = {**m, 'hitboxes': hs}
    return out
times = lambda m: [0]+([m['charge_frame']] if m.get('charge_frame') else [])+[min(h['start_frame'] for h in m['hitboxes']), max(h['end_frame'] for h in m['hitboxes']), m['total_frames']]
class Kin(Rig):
    """front, hind, body: how long this fighter's limbs and how high its belly is next to the lender's."""
    def __init__(s, n, limbs, base, center, tail=(), front=1., hind=1., body=1., side=1., flex=1., jaw=(13., 1.), lender_jaw=13., tails=9, heel=0., mid=8.):
        super().__init__(n, limbs, base, center, tail); s.f, s.h, s.b, s.w, s.flex, s.jw, s.lj, s.nt, s.heel, s.mid = front, hind, body, side, flex, jaw, lender_jaw, tails, heel, mid; s.lent, s.now = {}, True; s.names_ = set(s.names)
    def fit(s, p):
        """A pose written for the lender, resized to this fighter."""
        o = {}
        for q, v in s.norm(p).items():
            b, _, i = q.partition('.'); c = b[:2]
            if b in ('hR','hL','fR','fL'): v *= (s.f if c[0] == 'h' else s.h)*(s.w if i == '2' else 1)
            elif b in ('root','all'): v *= s.b
            elif len(b) == 3 and b[:2] in ('hR','hL','fR','fL') and b[2] == 's': v *= s.b
            elif b == 'jaw': v = s.jw[0]+(v-s.lj)*s.jw[1]
            elif b in ('spine','chest','neck') and i in ('0',''): v *= s.flex
            elif b[:4] == 'tail' and b not in s.names_: continue
            o[q] = v
            if s.heel and len(b) == 3 and b[0] == 'f' and b[2] == 'k': o[b[:2]+'r'] = v*s.heel
        return o
    def anim(s, name, length, src, loop=False, tail=1.0):
        if s.now is True: s.lent[name] = (length, src, loop, tail); return                               # borrowing: kept until settle()
        super().anim(name, length, src, loop, tail)
    def borrow(s, module, moves):
        """Takes every clip of another fighter's module; attacks are retimed from its frame data to moves."""
        s.now = True; module.animate(s); s.now = False; theirs = module.moves(); b = s.base
        for name, (length, src, loop, tail) in s.lent.items():
            if name.startswith(('neutral_special', 'side_special', 'down_special', 'special_throw')): continue            # those are nobody else's
            if callable(src): super().anim(name, length, lambda t, f=src: s.fit(f(t)), loop, tail); continue
            w = lambda f: f; n = length
            if name in moves and name in theirs:
                a, c = times(theirs[name]), times(moves[name]); (len(a) > len(c)) and a.pop(1); (len(c) > len(a)) and c.pop(1); w = lambda f, a=a, c=c: float(np.interp(f, a, c)); n = moves[name]['total_frames']
            super().anim(name, n, [(w(f), e, s.fit(p)) for f, e, p in src], loop, tail)

def lerp(a, b, w):
    """Between two poses already in normal form."""
    return {q: a.get(q, 0.)*(1-w)+b.get(q, 0.)*w for q in a.keys() | b.keys()}
def over(r, T, gait, period, pose, hold, end):
    """A move that keeps running: the gait with a pose laid on top until frame hold, then back to standing by end."""
    f = r.lent[gait][1]; Z = r.norm(r.base); P = r.norm(pose)
    def src(t):
        i = t*T; g = lerp(Z, {**Z, **r.fit(f(i/period % 1)), **P}, min(i/4, 1))
        return g if i <= hold else lerp(g, Z, float(np.clip((i-hold)/(end-hold), 0, 1))**.6)
    return src
