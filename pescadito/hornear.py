# Calcula una sola vez el cielo nocturno (galaxias, cintas y estrellas) y lo guarda como imagen.
# Traduccion de spirals.glsl / sky.glsl del shader Java SnyderX.
import sys
import numpy as np
from PIL import Image, ImageFilter
F = np.float32
SIZE, SS, TMAX = 2048, 2, np.radians(85.0)
TAU = 2*np.pi

def fr(x): return x - np.floor(x)
def ss(a, b, x):
    t = np.clip((x - a)/(b - a), 0, 1); return t*t*(3 - 2*t)
def sq(x): return x*x
def v3(*c): return np.array(c, F)
def mix(a, b, t):
    t = np.asarray(t, F)[..., None]; return a*(1 - t) + b*t
def hash12(x, y):
    a, b, c = fr(x*0.1031), fr(y*0.1031), fr(x*0.1031)
    d = a*(b + 33.33) + b*(c + 33.33) + c*(a + 33.33)
    return fr((a + b + 2*d)*(c + d))
def hash22(x, y):
    a, b, c = fr(x*0.1031), fr(y*0.1030), fr(x*0.0973)
    d = a*(b + 33.33) + b*(c + 33.33) + c*(a + 33.33)
    a, b, c = a + d, b + d, c + d
    return fr((a + b)*c), fr((a + c)*b)
def hash13(x, y, z):
    x, y, z = fr(x*0.1031), fr(y*0.1031), fr(z*0.1031)
    d = x*(z + 31.32) + y*(y + 31.32) + z*(x + 31.32)
    return fr((x + y + 2*d)*(z + d))
def noise(x, y):
    ix, iy = np.floor(x), np.floor(y); fx, fy = x - ix, y - iy
    ux, uy = fx*fx*(3 - 2*fx), fy*fy*(3 - 2*fy)
    a = hash12(ix, iy)*(1 - ux) + hash12(ix + 1, iy)*ux
    b = hash12(ix, iy + 1)*(1 - ux) + hash12(ix + 1, iy + 1)*ux
    return a*(1 - uy) + b*uy
def noise3(x, y, z):
    ix, iy, iz = np.floor(x), np.floor(y), np.floor(z)
    f = [x - ix, y - iy, z - iz]
    ux, uy, uz = [t*t*(3 - 2*t) for t in f]
    def pl(k):
        a = hash13(ix, iy, iz + k)*(1 - ux) + hash13(ix + 1, iy, iz + k)*ux
        b = hash13(ix, iy + 1, iz + k)*(1 - ux) + hash13(ix + 1, iy + 1, iz + k)*ux
        return a*(1 - uy) + b*uy
    return pl(0)*(1 - uz) + pl(1)*uz

def gem(h):
    c = mix(v3(0.10, 0.34, 1.30), v3(0.42, 0.20, 1.30), ss(0.30, 0.45, h))
    c = mix(c, v3(1.15, 0.24, 0.72), ss(0.52, 0.64, h))
    c = mix(c, v3(1.25, 0.16, 0.14), ss(0.74, 0.80, h))
    return mix(c, v3(1.25, 0.66, 0.28), ss(0.87, 0.92, h))

def spiral(c, out, at, size, flat, roll, hue):
    at = v3(*at); at /= np.linalg.norm(at)
    idx = np.nonzero(c @ at >= np.cos(size*1.25))[0]
    if not len(idx): return
    d = c[idx]
    t = np.cross(at, v3(1, 0, 0)); t /= np.linalg.norm(t); b = np.cross(at, t)
    sx, sy = d @ t/size, d @ b/size
    cr, sr = np.cos(roll), np.sin(roll)
    sx, sy = cr*sx - sr*sy, sr*sx + cr*sy
    px, py = sx, sy/flat
    r = np.hypot(px, py)
    bulge = np.exp(-(sx*sx + sy*sy)*190)*1.9 + np.exp(-sq(np.hypot(sx, sy/(flat*0.65 + 0.35))/0.135))*0.85
    col = v3(1.0, 0.80, 0.78)*bulge[:, None]
    m = r <= 1.25
    sx, sy, px, py, r = sx[m], sy[m], px[m], py[m], r[m]
    turn = np.arctan2(py, px)
    rough = noise(px*5 + hue*40, py*5 + hue*40) - 0.5
    wind = turn*2 + 7.2*np.log(r + 0.06) + rough*1.1
    wave = 0.5 + 0.5*np.cos(wind)
    fine = 0.5 + 0.5*np.cos(wind*2 + 1.3 + rough*4)
    grain = noise(px*13 + 7, py*13 + 7)*0.6 + noise(px*31, py*31)*0.4
    disc = np.exp(-r*2.5)*ss(1.2, 0.55, r)
    wx, wy = np.cos(wind*0.5), np.sin(wind*0.5)
    wisp = (noise3(wx*4.5, wy*4.5, r*3 + hue*9)*0.5 + noise3(wx*11, wy*11, r*6)*0.3 + noise3(wx*25, wy*25, r*11)*0.2)
    wisp = ss(0.30, 0.72, wisp)
    arm = (wave**2.2*0.85 + 0.40*fine**3)*(0.15 + 1.25*wisp)*(0.6 + 0.8*grain)
    tint = mix(v3(1.0, 0.60, 0.42), v3(0.88, 0.30, 0.56), ss(0.14, 0.38, r))
    tint = mix(tint, v3(0.34, 0.20, 1.05)*(1 - hue) + v3(0.62, 0.22, 0.95)*hue, ss(0.30, 0.52, r + rough*0.2))
    tint = mix(tint, v3(0.10, 0.26, 0.95), ss(0.46, 0.80, r + rough*0.4))
    part = col[m] + tint*(disc*(arm*2.3 + 0.16))[:, None]
    lane = (0.5 + 0.5*np.cos(wind + 1.9))**6*ss(0.10, 0.25, r)*ss(0.9, 0.5, r)
    part *= (1 - 0.75*lane*ss(0.3, 0.7, grain))[:, None]
    for i, n in enumerate((17.0, 34.0)):
        gx, gy = sx*n*(size/0.30), sy*n*(size/0.30)
        ix, iy = np.floor(gx), np.floor(gy)
        ox, oy = hash22(ix + F(hue*91 + i*37), iy + F(hue*91 + i*37))
        h = hash12(ix + F(5 + hue*53), iy + F(5 + hue*53))
        dd = np.hypot(gx - ix - 0.25 - 0.5*ox, gy - iy - 0.25 - 0.5*oy)
        here = ss(0.35, 0.95, wave*0.8 + 0.3*fine)*ss(0.12, 0.28, r)*ss(1.15, 0.6, r)
        part += (gem(h)*(np.exp(-dd*8)*1.15)[:, None] + (np.exp(-sq(dd/0.075))*0.9)[:, None])*(ss(0.25, 0.10, dd)*(ox >= 0.35)*here)[:, None]
    col[m] = part
    out[idx] += col

def ribbon(c, out, n, origin, seed):
    n, origin = v3(*n), v3(*origin)
    n /= np.linalg.norm(n); origin /= np.linalg.norm(origin)
    y = c @ n
    idx = np.nonzero(np.abs(y) <= 0.30)[0]
    d, y = c[idx], y[idx]
    a = np.arctan2(d @ np.cross(n, origin), d @ origin)
    x = y - 0.130*np.sin(a*2 + seed) - 0.050*np.sin(a*5 + seed*3) - 0.012*np.sin(a*13 + seed)
    m = np.abs(x) <= 0.075
    idx, a, x = idx[m], a[m], x[m]
    s = F(seed)
    dense = ss(0.34, 0.66, noise(a*1.9 + 20, a*0 + s)*0.7 + noise(a*7 + 60, a*0 + s)*0.3)
    loose = 0.5 + 1.6*noise(a*3.1 + 80, a*0 + s + 3)
    col = mix(v3(0.16, 0.16, 0.70), v3(0.55, 0.16, 0.55), noise(a*5 + 40, a*0 + s + 9))*(np.exp(-sq(x/(0.012*loose)))*0.10)[:, None]
    for i, count in enumerate((150.0, 460.0)):
        wide = (0.007 if i == 0 else 0.022)*loose
        k = a/F(TAU)*count; ident = np.floor(k)
        hx, hy = hash22(ident, ident*0 + s + i*13)
        qx = (k - ident - 0.3 - 0.4*hx)/count*F(TAU); qy = x - (hy - 0.5)*2*wide
        dd = np.hypot(qx, qy); mm = fr(hx*57 + hy*31)
        big = (1.0 if i == 0 else 0.5)*(0.10 + 1.25*mm**3)
        edge = ss(0.5, 0.25, np.abs(k - ident - 0.5))
        col += (gem(fr(hy*91))*(np.exp(-dd*330)*1.3)[:, None] + (np.exp(-sq(dd/0.0019))*1.5)[:, None])*(big*edge*(0.8 + 0.2*np.sin(hy*40)))[:, None]
    out[idx] += col*dense[:, None]

def cells(c, n, salt):
    q = c*F(n); cell = np.floor(q)
    h = hash13(cell[:, 0] + salt, cell[:, 1] + salt, cell[:, 2] + salt)
    return q, cell, h
def jitter(cell, a):
    return hash13(cell[:, 0] + F(a), cell[:, 1] + F(a), cell[:, 2] + F(a))
def star_layer(c, out, n, chance, size):
    q, cell, h = cells(c, n, F(17.0))
    idx = np.nonzero(h <= chance)[0]
    q, cell, h = q[idx], cell[idx], h[idx]
    o = np.stack([jitter(cell, 3.1), jitter(cell, 5.7), jitter(cell, 9.2)], 1)*0.6 + 0.2
    s = cell + o; s *= n/np.linalg.norm(s, axis=1)[:, None]
    d = np.linalg.norm(q - s, axis=1); m = h/chance
    b = np.exp(-d*d/(size*size))*(0.18 + m**9*3.2)
    tint = mix(v3(0.50, 0.70, 1.25), v3(1.15, 1.0, 0.85), ss(0.35, 0.95, o[:, 2]))
    return idx, tint*b[:, None]
def gem_stars(c, out, n, chance, gain):
    q, cell, h = cells(c, n, F(71.0))
    idx = np.nonzero(h <= chance)[0]
    q, cell, h = q[idx], cell[idx], h[idx]
    o = np.stack([jitter(cell, 1.7), jitter(cell, 8.3), jitter(cell, 4.9)], 1)
    s = cell + 0.35 + 0.3*o; s *= n/np.linalg.norm(s, axis=1)[:, None]
    d = np.linalg.norm(q - s, axis=1)
    b = (0.35 + 0.65*h/chance)*ss(0.34, 0.05, d)
    out[idx] += (gem(o[:, 0])*(np.exp(-d*17)*0.55 + np.exp(-sq(d/0.034))*1.6)[:, None] + (np.exp(-sq(d/0.020))*1.3)[:, None])*(b*gain)[:, None]

GALAXIES = [((-0.5446,-0.1456,0.8259),0.540,0.40,0.22,0.00), ((-0.7547,-0.5026,0.4217),0.170,0.34,0.20,0.50),
 ((-0.4384,0.6014,0.6679),0.210,0.42,-0.25,0.80), ((-0.5736,-0.2120,-0.7912),0.480,0.45,-0.30,0.35),
 ((-0.3907,-0.8891,-0.2382),0.180,0.38,0.35,0.90), ((-0.8290,0.3594,-0.4284),0.210,0.60,0.50,0.20),
 ((-0.3746,0.8030,-0.4636),0.320,0.36,0.18,0.60), ((-0.8988,-0.3973,-0.1853),0.200,0.85,1.10,0.75),
 ((0.3090,0.9303,0.1977),0.420,0.42,0.30,0.10), ((0.3420,-0.9391,0.0328),0.420,0.42,-0.30,0.45),
 ((0.7431,-0.0583,0.6666),0.300,0.60,0.40,0.70), ((0.7071,-0.0616,-0.7044),0.320,0.50,-0.50,0.25)]
RIBBONS = [((-0.8350,0.0024,-0.5502),(-0.5446,-0.1456,0.8259),1.0), ((0.7773,-0.4573,0.4320),(-0.5446,-0.1456,0.8259),8.3),
 ((0.8049,0.0335,-0.5925),(-0.5736,-0.2120,-0.7912),15.6), ((0.4977,-0.8574,-0.1311),(-0.7547,-0.5026,0.4217),22.9)]

N = SIZE*SS
lin = np.zeros((SIZE, SIZE, 3), F)
STEP = 256
for y0 in range(0, N, STEP):
    i, j = np.meshgrid(np.arange(N, dtype=F), np.arange(y0, y0 + STEP, dtype=F))
    x = ((i + 0.5)/N*2 - 1).ravel(); y = ((j + 0.5)/N*2 - 1).ravel()
    rad = np.hypot(x, y); th = rad*F(TMAX); k = np.sin(th)/np.maximum(rad, 1e-6)
    # celeste: x = hacia el sol, y/z = plano alrededor de la luna (en el centro)
    c = np.stack([-np.cos(th), k*x, k*y], 1).astype(F)
    out = np.zeros((len(x), 3), F)
    for g in GALAXIES: spiral(c, out, *g)
    for r in RIBBONS: ribbon(c, out, *r)
    for n_, ch, sz, gain in ((85.0, 0.090, 0.080, 1.5), (140.0, 0.150, 0.115, 1.15), (230.0, 0.150, 0.170, 0.7)):
        idx, col = star_layer(c, out, F(n_), ch, sz); out[idx] += col*gain
    gem_stars(c, out, F(15.0), 0.16, 1.0); gem_stars(c, out, F(31.0), 0.06, 0.6)
    out *= (ss(1.0, 0.86, rad))[:, None]
    lin[y0//SS:(y0 + STEP)//SS] = out.reshape(STEP//SS, SS, SIZE, SS, 3).mean((1, 3))

def shoulder(x):
    s = 0.52; return np.where(x > s, s + (1 - s)*(1 - np.exp(-(x - s)/(1 - s))), x)
def finish(c):   # grade.glsl de noche y paso a sRGB
    per = shoulder(c); peak = c.max(-1)
    hue = c*(shoulder(peak)/np.maximum(peak, 1e-5))[..., None]
    hue = mix(hue, v3(1, 1, 1), ss(1.6, 9.0, peak)*0.75)
    c = mix(per, hue, np.full(peak.shape, 0.55, F))
    Y = c @ v3(0.2126, 0.7152, 0.0722)
    sat = (c.max(-1) - c.min(-1))/np.maximum(c.max(-1), 1e-4)
    c = np.maximum(mix(np.repeat(Y[..., None], 3, -1), c, 1 + 0.42 - 0.28*sat), 0)
    c = c + (1 - ss(0.0, 0.22, Y))[..., None]*v3(0.0, 0.0006, 0.0045)
    g = np.clip(c, 0, 1)**(1/2.2); s = g*g*(3 - 2*g)
    c = np.clip(g + (s - g)*0.55, 0, 1)**2.2
    return np.where(c <= 0.0031308, c*12.92, 1.055*c**(1/2.4) - 0.055)

BG = v3(0.0015, 0.0060, 0.050)
# resplandor suave alrededor de lo brillante (como el bloom del original)
def blur(a, r):
    f = np.fft.fftfreq(SIZE); fx = np.fft.rfftfreq(SIZE)
    k = np.exp(-2*(np.pi*r)**2*(f[:, None]**2 + fx[None, :]**2))
    return np.stack([np.fft.irfft2(np.fft.rfft2(a[..., n])*k, s=(SIZE, SIZE)) for n in range(3)], -1).clip(0).astype(F)
lin += blur(lin, 6)*0.20 + blur(lin, 24)*0.10
img = finish(lin + BG) - finish(np.zeros((1, 1, 3), F) + BG)
img = (np.clip(img, 0, 1)*255 + 0.5).astype(np.uint8)
Image.fromarray(img).save(sys.argv[1], optimize=True)
