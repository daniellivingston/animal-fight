"""Reads the concept scenes (tools/concept_art/stages.py) as data: what stands where, its haze, the lights and the sky."""
import os, sys, importlib
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../concept_art')
def capture(name):
    cwd = os.getcwd(); os.chdir(ART); sys.path.insert(0, ART); import stages as st, kit
    keep = {}; skip = lambda f: (lambda n, *a, **k: n if os.path.exists(f'mesh/{n}.npz') else f(n, *a, **k))
    for q in ('sculpted','rockdeck','slab','puffs','berg','pine','mountain','boxes','sign','peak','leaves','blades','quad','store'):
        if hasattr(st, q): setattr(st, q, skip(getattr(kit, q, getattr(st, q))))
    def run(nm, m, li, amb, bg, c=None, pts=None, **fx): keep.update(items=[i for i in m if '/mesh/' in i['file']], lights=li, ambient=amb, bg=bg, points=pts or [], fx=fx)
    class Stop(Exception): pass
    def sky(S, stops, sun=None, sunc='#ffffff', r=.3, amt=.8, clouds=0, cc='#ffffff', seed=1, cy=(.1,.6)): keep['sky'] = dict(stops=stops, sun=sun, sunc=sunc, r=r, amt=amt, clouds=clouds, cc=cc, cy=cy); raise Stop
    st.run, st.sky, st.fighter = run, sky, lambda n, *a, **k: dict(file='')
    real = st.cv2.imread; st.cv2.imread = lambda *a: None
    try: getattr(st, name)()
    except AttributeError: pass                          # paints over the finished picture: not needed here
    st.cv2.imread = real
    try: keep['bg']((160,90))
    except Stop: pass
    os.chdir(cwd); return keep
def picture(name, size):
    """The concept's painted sky as an image."""
    cwd = os.getcwd(); keep = capture(name); os.chdir(ART); import stages as st, kit; st.sky = kit.sky; im = keep['bg'](size); os.chdir(cwd); return im
if __name__ == '__main__':
    for n in sys.argv[1:]:
        k = capture(n); print('==', n, k['lights'], k['ambient']); print(k['sky'])
        for i in k['items']: print(os.path.basename(i['file'])[:-4], [round(float(x), 2) for x in i['pos']], i['scale'], i['yaw'], {a: b for a, b in i.items() if a not in ('file','pos','scale','yaw')})
