import numpy as np, subprocess, os, sys
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(1911)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'music')


def mf(m): return 440.0 * 2 ** ((m - 69) / 12)
def T(n): return np.arange(n) / SR
def noise(n): return rng.uniform(-1, 1, n)
def lp(x, fc, o=2): return sosfilt(butter(o, min(fc, SR * 0.45) / (SR / 2), 'low', output='sos'), x)
def hp(x, fc, o=2): return sosfilt(butter(o, fc / (SR / 2), 'high', output='sos'), x)
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo / (SR / 2), min(hi, SR * 0.45) / (SR / 2)], 'band', output='sos'), x)
def norm(x, p=0.9):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * p


# ------------------------------------------------------------ instrumentos
def kick(dur=0.45, f0=46, sweep=120, decay=7.0, click=0.25):
    n = int(dur * SR); t = T(n)
    f = f0 + sweep * np.exp(-t * 32)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay)
    s += click * hp(noise(n), 2000) * np.exp(-t * 140)
    return np.tanh(s * 1.7) * 0.9

def snare(dur=0.3, tone=190, nz=0.8, decay=20.0):
    n = int(dur * SR); t = T(n)
    return hp(noise(n), 1200) * np.exp(-t * decay) * nz + np.sin(2 * np.pi * tone * t * (1 + 0.3 * np.exp(-t * 40))) * np.exp(-t * 28) * 0.5

def rim(dur=0.12):
    n = int(dur * SR); t = T(n)
    return (np.sin(2 * np.pi * 1700 * t) * 0.4 + bp(noise(n), 1500, 6000) * 0.6) * np.exp(-t * 55)

def clap():
    n = int(0.32 * SR); t = T(n); s = np.zeros(n)
    for off in (0.0, 0.012, 0.024):
        i = int(off * SR)
        s[i:] += bp(noise(n - i), 900, 3500) * np.exp(-T(n - i) * 70) * 0.5
    s += bp(noise(n), 900, 3200) * np.exp(-t * 16) * 0.35 * (t > 0.03)
    return s

def hat(open_=False):
    d = 0.28 if open_ else 0.06
    n = int(d * SR); t = T(n)
    return hp(noise(n), 7000) * np.exp(-t * (14 if open_ else 75)) * 0.55

def shaker():
    n = int(0.08 * SR); t = T(n)
    return bp(noise(n), 5000, 11000) * np.minimum(1, t / 0.02) * np.exp(-t * 40) * 0.5

def tom(f=120, dur=0.4, decay=9.0):
    n = int(dur * SR); t = T(n)
    ff = f * (1 + 0.5 * np.exp(-t * 25))
    return np.sin(2 * np.pi * np.cumsum(ff) / SR) * np.exp(-t * decay) * 0.9

def cowbell():
    n = int(0.3 * SR); t = T(n)
    s = (np.sign(np.sin(2 * np.pi * 562 * t)) + np.sign(np.sin(2 * np.pi * 845 * t))) * 0.3
    return bp(s, 500, 3200) * np.exp(-t * 14)

def guiro(dur=0.1):
    n = int(dur * SR); t = T(n)
    ridges = 0.45 + 0.55 * (np.sin(2 * np.pi * 110 * t) > 0)
    env = np.minimum(1, t / 0.01) * np.exp(-t * 22)
    return bp(noise(n) * ridges, 2500, 8000) * env * 0.8

def riser(dur=2.0):
    n = int(dur * SR); t = T(n)
    x = noise(n)
    out = np.zeros(n)
    for k in range(6):
        a, b = int(k * n / 6), int((k + 1) * n / 6)
        out[a:b] = bp(x[a:b], 600 + k * 900, 2500 + k * 1800)
    return out * (t / dur) ** 2 * 0.6

def bass808(f, dur, glide=0.0):
    n = int((dur + 0.15) * SR); t = T(n)
    ft = f * 2 ** (glide / 12 * np.exp(-t * 22)) if glide else np.full(n, f)
    env = np.where(t < dur, 1.0, np.exp(-(t - dur) * 30)) * np.exp(-t * 1.3) * np.minimum(1, t / 0.004)
    return np.tanh(np.sin(2 * np.pi * np.cumsum(ft) / SR) * env * 2.4) * 0.75

def sub(f, dur, att=0.3, rel=0.5):
    n = int((dur + rel) * SR); t = T(n)
    env = np.minimum(1, t / att) * np.where(t < dur, 1.0, np.exp(-(t - dur) * 6))
    return (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 2 * t)) * env * 0.7

def pluck(f, dur, bright=1.0, decay=3.0):
    n = int(dur * SR); t = T(n); s = np.zeros(n); k = 1
    while f * k < 9000 and k <= 16:
        s += np.sin(2 * np.pi * f * k * t * (1 + 0.0002 * k * k) + rng.uniform(0, 6.28)) / k ** 1.15 * np.exp(-t * decay * (1 + 0.55 * k * bright))
        k += 1
    s *= np.minimum(1, t / 0.002)
    s += 0.18 * bp(noise(n), 1500, 5000) * np.exp(-t * 120) * np.max(np.abs(s))
    return norm(s, 0.8)

def bell(f, dur, ratio=3.5, idx=2.0, decay=2.5):
    n = int(dur * SR); t = T(n)
    return np.sin(2 * np.pi * f * t + idx * np.exp(-t * 3) * np.sin(2 * np.pi * f * ratio * t)) * np.exp(-t * decay) * np.minimum(1, t / 0.002) * 0.8

def saw_osc(f, n, dets=(0,), vib=0.0, vr=5.5):
    t = T(n); out = np.zeros(n)
    for dc in dets:
        ff = f * 2 ** (dc / 1200) * (1 + vib * np.sin(2 * np.pi * vr * t))
        ph = np.cumsum(np.broadcast_to(ff, (n,))) / SR + rng.uniform()
        out += 2 * (ph % 1) - 1
    return out / len(dets)

def adsr(n, a, rel, dur):
    t = T(n)
    return np.minimum(1, t / max(a, 1e-4)) * np.where(t < dur, 1.0, np.exp(-(t - dur) * (5.0 / max(rel, 1e-3))))

def pad(notes, dur, bright=1700, att=0.5, rel=0.8):
    n = int((dur + rel) * SR)
    s = sum(saw_osc(mf(m), n, (-11, 0, 9)) for m in notes) / len(notes)
    return lp(s, bright) * adsr(n, att, rel, dur) * 0.9

def lead(f, dur, bright=3500, att=0.02, rel=0.15, vib=0.004, dets=(-8, 0, 8), decay=0.0):
    n = int((dur + rel) * SR)
    s = saw_osc(f, n, dets, vib)
    e = adsr(n, att, rel, dur) * np.exp(-T(n) * decay)
    return lp(s, bright) * e * 0.8

def accordion(f, dur):
    n = int((dur + 0.08) * SR); t = T(n)
    x = saw_osc(f, n, (-7, 0, 8)) * 0.6 + np.sign(np.sin(2 * np.pi * f * 1.003 * t)) * 0.25
    x = bp(x, 220, 3800) * (1 + 0.07 * np.sin(2 * np.pi * 6.2 * t)) * adsr(n, 0.02, 0.06, dur)
    return x * 0.9

def chord_stab(notes, dur=0.12):
    n = int((dur + 0.05) * SR)
    s = sum(saw_osc(mf(m), n, (-6, 6)) for m in notes) / len(notes)
    return bp(s, 250, 3500) * adsr(n, 0.004, 0.05, dur)

def strum(notes, dur=0.18, spread=0.012):
    n = int((dur + 0.1) * SR); out = np.zeros(n)
    for i, m in enumerate(notes):
        p = pluck(mf(m), dur + 0.1, bright=2.2, decay=9.0)
        o = int(i * spread * SR)
        out[o:] += p[:n - o]
    return out * 0.6

def cello(f, dur, att=0.18, rel=0.3):
    n = int((dur + rel) * SR)
    s = saw_osc(f, n, (-6, 0, 6), vib=0.005, vr=5.0)
    return lp(s, 1500) * adsr(n, att, rel, dur) * 0.8


# ------------------------------------------------------------ mezcla
class Mix:
    def __init__(s, L, tail=5.0):
        s.L = L; s.N = L + int(tail * SR); s.g = {}; s.kicks = []

    def add(s, grp, sig, t, gain=1.0, pan=0.0, jit=0.0):
        buf = s.g.setdefault(grp, np.zeros((2, s.N)))
        i = int((t + (rng.uniform(-jit, jit) if jit else 0.0)) * SR)
        i = max(i, 0)
        if i >= s.N: return
        seg = sig[:s.N - i]
        a = (pan + 1) * np.pi / 4
        buf[0, i:i + len(seg)] += seg * gain * np.cos(a)
        buf[1, i:i + len(seg)] += seg * gain * np.sin(a)

    def kick_at(s, grp, sig, t, gain=1.0):
        s.add(grp, sig, t, gain)
        s.kicks.append(t)


def reverb_ir(rt=2.4, decay=2.6, damp=5500):
    n = int(rt * SR); t = T(n)
    return np.stack([lp(noise(n), damp) * np.exp(-t * decay) for _ in range(2)]) * 0.12


def duck_env(m, depth, tau=0.16):
    d = np.ones(m.N)
    for k in m.kicks:
        i = int(k * SR)
        ln = min(int(0.5 * SR), m.N - i)
        if ln <= 0: continue
        d[i:i + ln] = np.minimum(d[i:i + ln], 1 - depth * np.exp(-np.arange(ln) / SR / tau))
    return d


def master(m, cfg, name, beat, rev=(2.6, 2.4, 5000), rev_level=1.0, delay_beats=0.75, delay_fb=0.38, target_rms=0.155):
    N = m.N
    dry = np.zeros((2, N)); rbus = np.zeros((2, N)); dbus = np.zeros((2, N))
    for grp, buf in m.g.items():
        lvl, duck, rs, ds = cfg.get(grp, (1.0, 0.0, 0.0, 0.0))
        b = buf * (duck_env(m, duck) if duck else 1.0)
        dry += b * lvl
        rbus += b * lvl * rs
        dbus += b * lvl * ds
    ir = reverb_ir(*rev)
    wet = np.stack([fftconvolve(rbus[c], ir[c])[:N] for c in range(2)])
    # delay ping-pong
    dt = int(delay_beats * beat * SR)
    dly = np.zeros((2, N)); cur = dbus.copy(); sgn = 0
    for k in range(1, 7):
        cur = lp(cur, 4200) * delay_fb
        sh = np.zeros((2, N)); sh[:, dt:] = cur[:, :N - dt]
        cur = sh
        if k % 2 == 1:
            cur = cur[::-1]  # ping-pong
        dly += cur
    out = dry + wet * rev_level + dly * 0.7
    tail = N - m.L
    out[:, :tail] += out[:, m.L:m.L + tail]
    out = out[:, :m.L]
    out = np.stack([hp(out[c], 28) for c in range(2)])
    rms = np.sqrt(np.mean(out ** 2))
    out = out / rms * target_rms
    out = np.tanh(out * 1.25) / np.tanh(1.25)   # limitador suave
    out = out / max(1.0, np.max(np.abs(out)) / 0.93)
    wav = (out.T * 32000).astype(np.int16)
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.join(OUT, f'_{name}.wav')
    wavfile.write(tmp, SR, wav)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '5', os.path.join(OUT, f'{name}.ogg')], check=True)
    os.remove(tmp)
    print(name, 'segundos', round(m.L / SR, 1), 'pico', round(float(np.max(np.abs(out))), 3), 'rms', round(float(np.sqrt(np.mean(out ** 2))), 3))


# ============================================================ VERSIÓN 11 · GÁNSTER
# Instrumentos nuevos: piano eléctrico FM, bajo funk, silbido G-Funk, metales,
# contrabajo, mandolina en trémolo, cuerdas, coro y crujido de vinilo.

def epiano(f, dur, bright=1.0, decay=2.2, vel=1.0):
    """Piano eléctrico tipo Rhodes: FM de razón 1 + campanilla corta."""
    n = int((dur + 0.25) * SR); t = T(n)
    amp = np.exp(-t * decay) * np.minimum(1, t / 0.003)
    idx = 1.1 * bright * np.exp(-t * 4.5) + 0.12
    car = np.sin(2 * np.pi * f * t + idx * 2.2 * np.sin(2 * np.pi * f * t))
    tine = np.sin(2 * np.pi * f * 7 * t) * np.exp(-t * 30) * 0.12 * bright
    rel = np.where(t < dur, 1.0, np.exp(-(t - dur) * 18))
    return (car + tine) * amp * rel * 0.75 * vel


def funk_bass(f, dur, cut=950):
    """Bajo sintetizado con filtro que se abre al ataque (golpe de bajo G-Funk)."""
    n = int((dur + 0.08) * SR); t = T(n)
    s = saw_osc(f, n, (0,)) * 0.55 + np.sign(np.sin(2 * np.pi * f * t)) * 0.25 + np.sin(2 * np.pi * f * t) * 0.7
    w = np.exp(-t * 14)
    out = lp(s, 240) * (1 - w) + lp(s, cut * 2.5) * w
    return np.tanh(out * 1.6) * adsr(n, 0.004, 0.06, dur) * 0.8


def upright(f, dur):
    """Contrabajo: fundamental con armónicos que mueren rápido y golpe de madera."""
    n = int((dur + 0.1) * SR); t = T(n)
    s = np.sin(2 * np.pi * f * t) + 0.9 * np.sin(4 * np.pi * f * t) * np.exp(-t * 4.5) + 0.5 * np.sin(6 * np.pi * f * t) * np.exp(-t * 7)
    s = s * np.exp(-t * 3.2) * np.minimum(1, t / 0.004)
    s += 0.15 * lp(noise(n), 600) * np.exp(-t * 60)
    return s * np.where(t < dur, 1.0, np.exp(-(t - dur) * 25)) * 0.9


def mono_line(seq, total, glide=0.06, vib=0.005, vr=5.4, h2=0.12, bright=3600):
    """Línea monofónica con portamento y vibrato (silbido G-Funk / falsete soul).
    seq: [(inicio_seg, nota_midi, duracion_seg)]"""
    n = int(total * SR); seq = sorted(seq)
    tf = np.full(n, mf(seq[0][1])); g = np.zeros(n); age = np.zeros(n)
    for (ts, nt, d) in seq:
        a = int(ts * SR); b = min(int((ts + d) * SR), n)
        if a >= n: break
        tf[a:] = mf(nt)
        g[a:b] = 1.0
        age[a:b] = np.arange(b - a) / SR
    lg = np.log2(tf)
    al = 1 - np.exp(-1 / (glide * SR))
    sm = lfilter([al], [1, -(1 - al)], lg - lg[0]) + lg[0]
    t = T(n)
    ph = np.cumsum(2 ** sm * (1 + vib * np.minimum(1, age / 0.25) * np.sin(2 * np.pi * vr * t))) / SR
    sig = np.sin(2 * np.pi * ph) + h2 * np.sin(4 * np.pi * ph)
    r = np.exp(-1 / (0.007 * SR))
    gs = lfilter([1 - r], [1, -r], g)
    return lp(sig, bright) * gs * 0.8


def brass(notes, dur=0.25, bright=2400):
    """Golpe de metales (sección de trompetas/trombones sintética)."""
    n = int((dur + 0.12) * SR); t = T(n)
    s = sum(saw_osc(mf(m), n, (-9, 9)) for m in notes) / len(notes)
    e = adsr(n, 0.014, 0.07, dur) * (1 + 0.6 * np.exp(-t * 18))
    return lp(s, bright) * e * 0.8


def trem(f, dur, rate=13.0):
    """Mandolina: púa en trémolo rápido."""
    n = int((dur + 0.2) * SR); out = np.zeros(n)
    step = 1.0 / rate
    k = 0
    while k * step < dur:
        p = pluck(f, 0.32, 1.3, 9.0)
        o = int(k * step * SR)
        seg = p[:n - o]
        out[o:o + len(seg)] += seg * (0.7 + 0.3 * (k % 2))
        k += 1
    return out * 0.5 * np.where(T(n) < dur, 1.0, np.exp(-(T(n) - dur) * 14))


def strings(notes, dur, att=0.6, rel=1.0, bright=2400):
    """Sección de cuerdas con coro de desafinaciones."""
    n = int((dur + rel) * SR)
    s = sum(saw_osc(mf(m), n, (-14, -5, 6, 15), vib=0.002, vr=5.2) for m in notes) / len(notes)
    return lp(s, bright, 2) * adsr(n, att, rel, dur) * 0.8


def choir(notes, dur, att=0.5, rel=0.8, vowel='o'):
    """Coro de 'ooh/aah': dientes de sierra pasados por formantes vocálicos."""
    n = int((dur + rel) * SR)
    s = sum(saw_osc(mf(m), n, (-10, 0, 10), vib=0.003, vr=5.0) for m in notes) / len(notes)
    fm = {'a': (800, 1150, 2900), 'o': (450, 800, 2830)}[vowel]
    out = sum(bp(s, f * 0.85, f * 1.15, 2) * g for f, g in zip(fm, (1.0, 0.6, 0.25)))
    return out * adsr(n, att, rel, dur) * 1.8


def vinyl(n, level=0.02):
    """Crujido de disco: chasquidos dispersos + siseo suave."""
    x = np.zeros(n)
    k = int(n / SR * 18)
    idx = rng.integers(0, n, k)
    x[idx] = rng.uniform(-1, 1, k) * rng.uniform(0.2, 1, k)
    return (lp(x, 6000) + lp(hp(noise(n), 800), 5000) * 0.05) * level


def snare_hard():
    return snare(0.32, 205, 0.95, 16.0)


def sw(t0, step, s16, swing=0.0):
    """Tiempo de un paso de semicorchea con swing en los pasos impares."""
    return t0 + step * s16 + (swing * s16 if step % 2 else 0.0)


# ------------------------------------------------------------ MENÚ: mafia noir (3/4, re menor)
def track_menu():
    bpm = 66; beat = 60 / bpm; bar = 3 * beat; bars = 24
    m = Mix(int(bars * bar * SR))
    C = {'Dm': ([50, 53, 57, 62], 38), 'A7': ([49, 52, 55, 57], 45), 'Gm': ([46, 50, 55, 58], 43)}
    prog = ['Dm', 'A7', 'Dm', 'A7', 'Gm', 'Dm', 'A7', 'Dm']
    mel = [  # (pulso, nota, duración en pulsos) por compás del ciclo de 8
        [(0, 74, 2), (2, 77, 1)], [(0, 76, 1.5), (1.5, 73, .5), (2, 76, 1)],
        [(0, 77, 2), (2, 81, 1)], [(0, 79, 1.5), (1.5, 77, .5), (2, 76, 1)],
        [(0, 74, 2), (2, 70, 1)], [(0, 74, 1), (1, 72, 1), (2, 69, 1)],
        [(0, 73, 2), (2, 76, 1)], [(0, 74, 3)]]
    m.add('vinyl', vinyl(m.N, 0.10), 0.0, 1.0)
    for b in range(bars):
        name = prog[b % 8]; notes, root = C[name]; t0 = b * bar; cyc = b // 8
        m.add('pad', strings(notes, bar + 0.3, 1.0, 1.2, 1500 if cyc == 0 else 2300), t0, 0.5 + 0.15 * cyc, 0)
        m.add('bass', upright(mf(root), beat * 1.4), t0, 0.85)
        if b >= 2:
            m.add('bass', upright(mf(root + 7), beat * 0.9), t0 + 2 * beat, 0.4)
        if b >= 2:
            tones = [notes[0] + 12, notes[2] + 12, notes[1] + 12, notes[3] + 12, notes[2] + 12, notes[1] + 12]
            for i, nt in enumerate(tones):
                m.add('gtr', pluck(mf(nt), 1.2, 1.0, 3.2), t0 + i * beat / 2, 0.7 if i % 3 == 0 else 0.45, -0.3, 0.004)
        if b >= 8:
            up = 12 if cyc == 2 else 0
            for (bt, nt, d) in mel[b % 8]:
                m.add('mel', trem(mf(nt + up), d * beat * 0.95), t0 + bt * beat, 0.8, 0.2)
                m.add('mel', cello(mf(nt - 12), d * beat * 0.97), t0 + bt * beat, 0.6, -0.15)
        if b >= 12:
            m.add('perc', tom(55, 1.0, 3.4), t0, 0.8)
            m.add('perc', tom(62, 0.7, 5.0), t0 + 2 * beat, 0.4)
        if b % 8 == 0 and b >= 8:
            m.add('perc', tom(46, 1.8, 2.4), t0, 1.0)
    cfg = {'pad': (0.9, 0, 0.55, 0), 'bass': (0.95, 0, 0.05, 0), 'gtr': (1.0, 0, 0.4, 0.2), 'mel': (0.95, 0, 0.55, 0.25),
           'perc': (0.8, 0, 0.35, 0), 'vinyl': (1.0, 0, 0, 0)}
    master(m, cfg, 'menu_theme', beat, rev=(3.0, 2.0, 4200), rev_level=1.3, delay_beats=0.75, delay_fb=0.3)


# ------------------------------------------------------------ RADIO 1: West Coast G-Funk (sol menor)
def track_gfunk():
    bpm = 92; beat = 60 / bpm; s16 = beat / 4; bar = 4 * beat; bars = 24
    m = Mix(int(bars * bar * SR))
    K, SN, CL, H, HO, SH = kick(0.42, 46, 105, 7.5), snare_hard(), clap(), hat(), hat(True), shaker()
    prog = [([55, 58, 62, 65], 43, [0, 12, 0, 10, 7, 0]),      # Gm7
            ([55, 58, 62, 65], 43, [0, 12, 0, 10, 7, 0]),      # Gm7
            ([51, 55, 58, 60], 48, [0, 12, 0, 10, 7, 3]),      # Cm7
            ([54, 57, 60, 62], 50, [0, 12, 0, 4, 7, 10])]      # D7
    b_steps, b_durs = [0, 3, 6, 8, 11, 12], [3, 1, 2, 2, 1, 4]
    LA = [[(0, 86, 4), (4, 84, 2), (6, 82, 2), (8, 79, 4), (12, 82, 4)],
          [(0, 84, 4), (4, 82, 2), (6, 79, 2), (8, 77, 6), (14, 79, 2)],
          [(0, 86, 3), (3, 87, 1), (4, 86, 2), (6, 84, 2), (8, 82, 4), (12, 79, 4)],
          [(0, 81, 4), (4, 84, 4), (8, 81, 2), (10, 78, 2), (12, 81, 4)]]
    LB = [[(0, 89, 2), (2, 86, 2), (4, 89, 4), (8, 86, 2), (10, 84, 2), (12, 82, 4)],
          [(0, 86, 4), (4, 84, 4), (8, 82, 4), (12, 79, 4)],
          [(0, 87, 2), (2, 86, 2), (4, 84, 4), (8, 82, 4), (12, 84, 4)],
          [(0, 81, 2), (2, 84, 2), (4, 81, 4), (8, 78, 4), (12, 74, 4)]]
    seq = []
    for b in range(4, bars):
        part = LB if 12 <= b < 20 else LA
        base = b * bar
        for (st, nt, d) in part[b % 4]:
            seq.append((base + st * s16, nt, d * s16 * 0.96))
    m.add('lead', mono_line(seq, m.L / SR + 0.5, glide=0.07, vib=0.006), 0.0, 0.7, 0.0)
    for b in range(bars):
        t0 = b * bar; notes, root, deg = prog[b % 4]
        drums = b >= 2 and not (b == 11)
        for st in (2, 7, 10):                                    # acordes de piano eléctrico a contratiempo
            for k, nt in enumerate(notes):
                m.add('keys', lp(epiano(mf(nt + 12), 2.6 * s16 if st != 7 else 1.5 * s16, 1.0, 5.0), 3800), sw(t0, st, s16, 0.12), 0.3 if st != 7 else 0.2, -0.3 + 0.2 * k, 0.003)
        for st, d, dg in zip(b_steps, b_durs, deg):
            m.add('bass', funk_bass(mf(root + dg), d * s16 * 0.92), sw(t0, st, s16, 0.12), 0.95, 0, 0.002)
        if drums:
            for st in (0, 7, 10) + ((14,) if b % 4 == 3 else ()):
                m.kick_at('drums', K, sw(t0, st, s16, 0.12), 1.0)
            for st in (4, 12):
                m.add('drums', SN, t0 + st * s16, 0.85, 0, 0.002)
                m.add('drums', CL, t0 + st * s16 + 0.004, 0.7, 0.1)
            m.add('drums', SN, sw(t0, 15, s16, 0.12), 0.14, 0)
            for st in range(0, 16, 2):
                m.add('drums', H, sw(t0, st, s16, 0.12), 0.75 if st % 4 == 0 else 0.5, 0.3, 0.003)
            if b % 2 == 1:
                m.add('drums', HO, sw(t0, 14, s16, 0.12), 0.35, -0.3)
            for st in range(1, 16, 2):
                m.add('drums', SH, sw(t0, st, s16, 0.12), 0.26, 0.4)
        if 12 <= b < 20:
            m.add('pad', strings([n - 12 + 12 for n in notes], bar + 0.2, 0.7, 0.8, 1800), t0, 0.5, 0)
        if b == 23:
            for k in range(8):
                m.add('drums', SN, t0 + (8 + k) * s16, 0.12 + 0.06 * k, 0)
    cfg = {'keys': (0.85, 0.2, 0.3, 0.2), 'bass': (0.75, 0.3, 0, 0), 'drums': (0.9, 0, 0.1, 0), 'lead': (0.8, 0.1, 0.45, 0.35),
           'pad': (0.8, 0.3, 0.45, 0)}
    master(m, cfg, 'radio_gfunk', beat, rev=(1.4, 3.4, 6000), delay_beats=0.75, delay_fb=0.28)


# ------------------------------------------------------------ RADIO 2: Boom-Bap mafioso (do menor, swing)
def track_boombap():
    bpm = 88; beat = 60 / bpm; s16 = beat / 4; bar = 4 * beat; bars = 24; swing = 0.28
    m = Mix(int(bars * bar * SR))
    K, SN, H, HO = kick(0.4, 50, 95, 8.0), snare_hard(), hat(), hat(True)
    prog = [([48, 51, 55, 58, 62], 36, 'Cm'), ([56, 60, 63, 67], 32, 'Ab'),
            ([53, 56, 60, 63], 41, 'Fm'), ([55, 59, 62, 65], 43, 'G7')]
    brass_notes = {'Cm': [60, 63, 67, 72], 'Ab': [60, 63, 68, 72], 'Fm': [60, 65, 68, 72], 'G7': [59, 62, 65, 71]}
    m.add('vinyl', vinyl(m.N, 0.16), 0.0, 1.0)
    for b in range(bars):
        t0 = b * bar; notes, root, nm = prog[b % 4]
        drums = b >= 4
        hook = 12 <= b < 16 or b >= 20
        # bucle de piano polvoriento
        for st, sub_, d, g in ((0, notes, 5, 0.34), (7, notes[-2:], 2, 0.26), (10, notes, 3, 0.3), (14, notes[-1:], 2, 0.22)):
            for k, nt in enumerate(sub_):
                m.add('keys', lp(epiano(mf(nt), d * s16, 0.8, 3.0), 3000), sw(t0, st, s16, swing), g, -0.25 + 0.12 * k, 0.004)
        # contrabajo
        for st, off, d in ((0, 0, 4), (6, 0, 2), (10, 7, 3), (14, 5 if nm == 'G7' else 0, 2)):
            m.add('bass', upright(mf(root + off), d * s16 * 0.95), sw(t0, st, s16, swing), 0.9, 0, 0.003)
        if drums:
            for st in (0, 7, 10) + ((13,) if b % 2 else ()):
                m.kick_at('drums', K, sw(t0, st, s16, swing), 1.0)
            for st in (4, 12):
                m.add('drums', SN, t0 + st * s16, 1.0, 0, 0.002)
            m.add('drums', SN, sw(t0, 15, s16, swing), 0.12, 0)
            for st in range(0, 16, 2):
                m.add('drums', H, t0 + st * s16, 0.85 if st % 4 == 0 else 0.55, 0.25, 0.004)
            m.add('drums', HO, sw(t0, 11, s16, swing), 0.3, -0.25)
        if b == 3:                                                 # redoble de entrada
            for k in range(4):
                m.add('drums', SN, sw(t0, 12 + k, s16, swing), 0.25 + 0.15 * k, 0)
        if b >= 8 and b % 2 == 1:                                  # metales mafiosos
            m.add('horn', brass(brass_notes[nm], 0.22 * 1.0), sw(t0, 10, s16, swing), 0.55, 0.15)
        if hook:
            m.add('horn', brass(brass_notes[nm], 0.35), t0, 0.6, 0.1)
            m.add('pad', strings([n for n in notes[:4]], bar + 0.2, 0.5, 0.8, 1700), t0, 0.5, 0)
        if b == 23:
            for k in range(6):
                m.add('drums', SN, sw(t0, 10 + k, s16, swing), 0.15 + 0.08 * k, 0)
    cfg = {'keys': (1.4, 0.15, 0.25, 0.1), 'bass': (0.5, 0.25, 0, 0), 'drums': (0.95, 0, 0.08, 0), 'horn': (0.8, 0.1, 0.4, 0.2),
           'pad': (0.8, 0.3, 0.4, 0), 'vinyl': (1.0, 0, 0, 0)}
    master(m, cfg, 'radio_boombap', beat, rev=(1.0, 4.2, 5000), delay_beats=0.75, delay_fb=0.15, target_rms=0.16)


# ------------------------------------------------------------ RADIO 3: Trap oscuro de calle (fa menor)
def track_trap():
    bpm = 140; beat = 60 / bpm; s16 = beat / 4; bar = 4 * beat; bars = 32
    m = Mix(int(bars * bar * SR))
    K, SN, CL, H, HO = kick(0.45, 44, 130, 6.5), snare_hard(), clap(), hat(), hat(True)
    chords = [[65, 68, 72], [61, 65, 68], [63, 67, 70], [65, 68, 72]]     # Fm Db Eb Fm
    roots = [29, 25, 27, 29]
    m_hat_rng = np.random.default_rng(7)
    for b in range(bars):
        t0 = b * bar; c = b % 4; ch = chords[c]
        intro = b < 4; build = 4 <= b < 8; full = 8 <= b < 16 or b >= 20; brk = 16 <= b < 20
        # arpegio de piano oscuro
        pat = [0, 1, 2, 1, 0, 1, 2, 1]
        for i, ix in enumerate(pat):
            if intro and i % 2: continue
            m.add('keys', lp(epiano(mf(ch[ix] + 12), 1.8 * s16, 1.5, 3.4), 4200), t0 + i * 2 * s16, 0.42, -0.4 + 0.1 * i, 0.002)
        if b >= 8:
            m.add('pad', choir([n - 12 for n in ch], bar + 0.2, 0.7, 1.0, 'o'), t0, 0.5, 0)
        if b >= 4 and not brk:
            for st, d, off in ((0, 6, 0), (6, 2, 0), (10, 4, 0 if c != 3 else 3)):
                gl = 5 if (st == 10 and b % 4 == 3) else 0
                m.add('bass', bass808(mf(roots[c] + off), d * s16, gl), t0 + st * s16, 0.95)
        if brk:
            m.add('bass', bass808(mf(roots[c]), bar * 0.95), t0, 0.85)
        if full:
            for st in (0, 7, 10):
                m.kick_at('drums', K, t0 + st * s16, 1.0)
            m.add('drums', SN, t0 + 8 * s16, 0.65, 0, 0.002)
            m.add('drums', CL, t0 + 8 * s16 + 0.003, 0.5, 0.1)
        if (full or build) :
            for st in range(16):
                g = 0.5 if st % 4 == 0 else (0.34 if st % 2 == 0 else 0.24)
                g *= m_hat_rng.uniform(0.8, 1.1)
                m.add('drums', H, t0 + st * s16, g, 0.3, 0.001)
            m.add('drums', HO, t0 + 6 * s16, 0.3, -0.3)
            if b % 4 == 3:                                           # redoble de hi-hats a 32avos
                for k in range(8):
                    m.add('drums', H, t0 + (12 + k * 0.5) * s16, 0.25 + 0.05 * k, 0.2)
            if b % 8 == 7:                                           # tresillo
                for k in range(6):
                    m.add('drums', H, t0 + (8 + k * 4 / 6) * s16, 0.3, -0.2)
        if b in (7, 15, 31):
            m.add('fx', riser(bar), t0, 0.5)
        if b == 31:
            for k in range(8):
                m.add('drums', SN, t0 + (8 + k) * s16, 0.15 + 0.06 * k, 0)
    cfg = {'keys': (0.85, 0.25, 0.4, 0.35), 'pad': (0.85, 0.35, 0.5, 0), 'bass': (0.55, 0.4, 0, 0), 'drums': (0.85, 0, 0.12, 0),
           'fx': (0.6, 0, 0.5, 0)}
    master(m, cfg, 'radio_trap', beat, rev=(2.2, 2.8, 6000), delay_beats=0.75, delay_fb=0.4)


# ------------------------------------------------------------ RADIO 4: Lowrider soul chicano (la menor, 12/8)
def track_lowrider():
    bpm = 74; beat = 60 / bpm; st3 = beat / 3; bar = 4 * beat; bars = 20
    m = Mix(int(bars * bar * SR))
    K, RIM, SH = kick(0.4, 50, 80, 8.5), rim(), shaker()
    prog = [([57, 60, 64, 67], 45), ([53, 57, 60, 64], 41), ([55, 60, 64, 67], 48), ([55, 59, 62, 67], 43)]
    LEAD = [[(0, 76, 6), (6, 79, 3), (9, 76, 3)], [(0, 77, 6), (6, 76, 3), (9, 72, 3)],
            [(0, 76, 6), (6, 72, 3), (9, 74, 3)], [(0, 74, 9), (9, 71, 3)]]
    seq = []
    for b in range(4, bars):
        up = 12 if b >= 16 else 0
        for (st, nt, d) in LEAD[b % 4]:
            seq.append((b * bar + st * st3, nt + up, d * st3 * 0.97))
    m.add('lead', mono_line(seq, m.L / SR + 0.5, glide=0.09, vib=0.011, vr=5.0, h2=0.18, bright=3000), 0.0, 0.7, 0.0)
    m.add('vinyl', vinyl(m.N, 0.09), 0.0, 1.0)
    for b in range(bars):
        t0 = b * bar; notes, root = prog[b % 4]
        # arpegio de Rhodes en 12/8
        for beat_i in range(4):
            for k in range(3):
                nt = notes[(0, 1, 2)[k]] + (12 if k == 2 else 0)
                m.add('keys', lp(epiano(mf(nt), st3 * 2.6, 0.9, 2.6), 3600), t0 + (beat_i * 3 + k) * st3, 0.42 if k == 0 else 0.3, -0.3 + 0.3 * k, 0.003)
        # contrabajo caminando
        for st, off, d in ((0, 0, 2), (3, 7, 2), (6, 0, 2), (9, 5 if b % 4 != 3 else -1, 2)):
            m.add('bass', upright(mf(root + off), d * st3 * 0.95), t0 + st * st3, 0.85 if st == 0 else 0.6)
        if b >= 4:
            m.kick_at('drums', K, t0, 0.9)
            m.kick_at('drums', K, t0 + 6 * st3, 0.65)
            for st in (3, 9):
                m.add('drums', RIM, t0 + st * st3, 1.3, 0.1)
            for st in range(12):
                m.add('drums', SH, t0 + st * st3, 0.5 if st % 3 == 0 else 0.28, 0.4, 0.003)
            # guitarra con wah en los contratiempos
            for st in (5, 11):
                g = strum(notes, 0.25)
                m.add('gtr', bp(g, 500 + 300 * (st == 11), 2400 + 600 * (st == 11)), t0 + st * st3, 0.55, -0.35)
        if 8 <= b < 20:
            m.add('pad', pad(notes, bar + 0.2, 1500, 0.1, 0.5), t0, 0.45, 0)
            m.add('choir', choir([n for n in notes[1:]], bar + 0.2, 0.6, 0.9, 'o'), t0, 0.5, 0.0)
        if b == 19:
            for k in range(4):
                m.add('drums', RIM, t0 + (6 + k * 1.5) * st3, 0.4 + 0.1 * k, 0)
    cfg = {'keys': (0.9, 0.15, 0.35, 0.2), 'bass': (0.85, 0.2, 0, 0), 'drums': (0.9, 0, 0.12, 0), 'lead': (0.8, 0, 0.5, 0.35),
           'gtr': (0.8, 0, 0.4, 0.25), 'pad': (0.7, 0.2, 0.5, 0), 'choir': (0.7, 0.2, 0.55, 0), 'vinyl': (1.0, 0, 0, 0)}
    master(m, cfg, 'radio_lowrider', beat, rev=(2.4, 2.6, 5000), delay_beats=0.75, delay_fb=0.32)


TRACKS = {'menu': track_menu, 'gfunk': track_gfunk, 'boombap': track_boombap, 'trap': track_trap, 'lowrider': track_lowrider}

if __name__ == '__main__':
    which = sys.argv[1:] or list(TRACKS)
    for w in which:
        TRACKS[w]()
