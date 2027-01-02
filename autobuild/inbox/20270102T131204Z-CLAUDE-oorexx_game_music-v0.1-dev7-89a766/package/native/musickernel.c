/* musickernel.c -- the loops of the music library that touch every sample.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.
   Each function is the twin of a method of MusicKernelRexx in src/MusicKernel.cls: the same sums in the same
   order.  Samples are doubles; positions count from 1 as there.  Called through the ooRexx Foreign Runtime.
   Build: sh native/build.sh                                                                               */
#include <math.h>
#include <stdint.h>
#include <string.h>
#define API __attribute__((visibility("default")))
typedef int64_t I;
typedef double D;
static D sine[4096];
__attribute__((constructor)) static void table(void) { for (int i = 0; i < 4096; i++) sine[i] = sin(i * 2.0 * M_PI / 4096); }
static inline D sn(D phase) { return sine[(int)phase & 4095]; }
/* a filter that has gone quiet would go on for ever with numbers so small that the processor takes a hundred times as long over each */
static inline D quiet(D y) { return y < 1e-25 && y > -1e-25 ? 0 : y; }
static inline D least(D a, D b) { return a < b ? a : b; }

API I mk_version(void) { return 1; }
API D mk_peek(const D *a, I i) { return a[i - 1]; }
API void mk_poke(D *a, I i, D v) { a[i - 1] = v; }
API void mk_noise(D *o, I n, I one, I two) {
    for (I i = 0; i < n; i++) { one = one * 171 % 30269; two = two * 172 % 30307; D v = one / 30269.0 + two / 30307.0; o[i] = (v >= 1 ? v - 1 : v) * 2 - 1; } }
API void mk_ring(D *o, I from, I last, D c1, D c2, D y1, D y2) {
    for (I i = from - 1; i < last; i++) { o[i] += y1; D y = c1 * y1 - c2 * y2; y2 = y1; y1 = y; } }
API void mk_copy(const D *in, D *o, I n, D g) { for (I i = 0; i < n; i++) o[i] = in[i] * g; }
API void mk_resonate(const D *in, D *o, I n, D b, D a1, D a2) {
    D x1 = 0, x2 = 0, y1 = 0, y2 = 0;
    for (I i = 0; i < n; i++) { D x = in[i], y = b * (x - x2) + a1 * y1 - a2 * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; o[i] += y; } }
API void mk_highpass(D *a, I n, D keep) { D x1 = 0, y = 0; for (I i = 0; i < n; i++) { D x = a[i]; y = quiet(keep * (y + x - x1)); x1 = x; a[i] = y; } }
API void mk_lowpass(D *a, I n, D keep) { D y = 0, give = 1 - keep; for (I i = 0; i < n; i++) { y = quiet(give * a[i] + keep * y); a[i] = y; } }
API void mk_add(D *o, const D *in, I m, D g, I power) {
    for (I i = 1; i <= m; i++) { D f = 1, u = 1 - (D)i / m; for (I p = 0; p < power; p++) f *= u; o[i - 1] += in[i - 1] * g * f; } }
API void mk_add_dying(D *o, const D *in, I m, D g, D keep) { for (I i = 0; i < m; i++) { o[i] += in[i] * g; g *= keep; } }
API void mk_ramp(D *o, I count, D slope) { for (I i = 1; i <= count; i++) o[i - 1] *= i * slope; }
API void mk_rise(D *o, I count, D rise) { for (I i = 1; i <= count; i++) { D u = i / rise; o[i - 1] *= u * u * (3 - 2 * u); } }
API void mk_letgo(D *a, I n, I from, D keep) {
    D g = 1; for (I i = from; i <= n; i++) { a[i - 1] *= g; g *= keep; }
    for (I i = n - 200 < 1 ? 1 : n - 200; i <= n; i++) a[i - 1] *= (n - i) / 200.0; }
API D mk_loudest(const D *a, I n, I size) {
    D best = 0, sum = 0; I c = 0;
    for (I i = 0; i < n; i++) { sum += a[i] * a[i]; if (++c == size) { if (sum > best) best = sum; sum = 0; c = 0; } }
    return best == 0 ? sum : best; }
API D mk_top(const D *a, I n) { D t = 0; for (I i = 0; i < n; i++) { D x = fabs(a[i]); if (x > t) t = x; } return t; }
API void mk_string(D *o, I n, D *line, I whole, D b, D s, D a) {
    D y = 0, z = 0, before = 0; I p = 0;
    for (I i = 0; i < n; i++) { D x = line[p]; y = b * x + s * y; z = a * (y - z) + before; before = y; line[p] = z; if (++p >= whole) p = 0; o[i] = x; } }
API void mk_tremolo(D *o, I n, D turn) { D ph = 0; for (I i = 0; i < n; i++) { ph += turn; if (ph >= 4096) ph -= 4096; o[i] *= 0.8 + 0.2 * sn(ph); } }
API void mk_section(D *o, const D *one, I n, D behind, D deep, D turn, D phase) {
    for (I i = (I)(behind + deep) + 2; i <= n; i++) {
        phase += turn; if (phase >= 4096) phase -= 4096;
        D at = i - behind - deep * sn(phase); I j = (I)at; D part = at - j;
        o[i - 1] += one[j - 1] + (one[j] - one[j - 1]) * part; } }
API void mk_bow(D *o, I n, const D *hiss, I hisses, I from, D ph, D wob, D base, D wobStep, I h, D up, D late, D deep, D slip, D ripple) {
    D stick = 1 - slip, jitter = 0;
    for (I i = from; i <= n; i++) {
        D age = i - from, z;
        wob += wobStep; if (wob >= 4096) wob -= 4096;
        jitter = jitter * 0.9994 + hiss[h - 1] * 0.00006; if (++h > hisses) h = 1;
        z = hiss[h - 1];
        D bend = jitter, u, y;
        if (age > late) bend += deep * sn(wob) * least(1, (age - late) / late);
        ph += base * (1 + bend); if (ph >= 1) ph -= 1;
        if (ph < stick) { u = ph / stick; y = 2 * u - 1 + 0.09 * sine[(I)(ph * ripple) % 4096] * (1 - u) + z * 0.03; }
        else { u = (ph - stick) / slip; y = 1 - 2 * u * u * (3 - 2 * u) + z * 0.10; }
        if (age < up) { u = age / up; y = y * u + z * 0.25 * u * (1 - u); }
        o[i - 1] += y; } }
API void mk_brass(D *o, I n, const D *hiss, I hisses, D full, D stepUp, D wobStep, D wob, D up, D settle, D end, D late, D fade) {
    D ph = 0, y = 0, drift = 0; I h = 1;
    for (I i = 1; i <= n; i++) {
        D press = i < up ? i / up : i < up + settle ? 1 - 0.14 * (i - up) / settle : 0.86;
        if (i > end) { D f = 1 - (i - end) / fade; press *= f > 0 ? f : 0; }
        drift = drift * 0.999 + hiss[h - 1] * 0.00006; if (++h > hisses) h = 1;
        D step = stepUp * (1 + drift);
        if (i < up) step *= 1 - 0.018 * (1 - press);
        if (i > late) { wob += wobStep; if (wob >= 4096) wob -= 4096; step *= 1 + 0.0022 * sn(wob); }
        ph += step; if (ph >= 4096) ph -= 4096;
        D steep = full * press * 651.9;
        for (int k = 0; k < 3; k++) { D at = ph + steep * y; if (at < 0) at += 4096; if (at >= 4096) at -= 4096; y = 0.35 * y + 0.65 * sn(at); }
        o[i - 1] = (y + hiss[h - 1] * 0.012) * press; } }
API void mk_reed(D *o, I n, D *tube, I size, const D *hiss, I hisses, D span, D breath, D up, D wobStep, D live) {
    D wob = 0, before = 0, level = 0; I q = 1, h = 1;
    for (I i = 1; i <= n; i++) {
        if (level < 1) level += up;
        wob += wobStep; if (wob >= 4096) wob -= 4096;
        D blow = breath * level * (1 + 0.05 * hiss[h - 1] + 0.012 * live * sn(wob)); if (++h > hisses) h = 1;
        D at = q - span; if (at < 1) at += size;
        I j = (I)at; D part = at - j; I k = j + 1; if (k > size) k = 1;
        D x = tube[j - 1] + (tube[k - 1] - tube[j - 1]) * part, back = -0.475 * (x + before); before = x;
        D over = back - blow, reed = 0.7 - 0.3 * over; if (reed > 1) reed = 1; else if (reed < -1) reed = -1;
        D v = blow + over * reed; tube[q - 1] = v; if (++q > size) q = 1; o[i - 1] = v; } }
API void mk_uneven(D *o, I n, D g) { for (I i = 0; i < n; i++) o[i] += g * o[i] * o[i]; }
API void mk_flute(D *o, I n, const D *hiss, I hisses, D step, D wobStep, D up, D late, D swing, D a1, D a2, D gain, D b1) {
    D ph = 0, wob = 0, drift = 0, y1 = 0, y2 = 0, z1 = 0, z2 = 0; I h = 1;
    for (I i = 1; i <= n; i++) {
        D blow = i < up ? i / up : 1, shake = 0;
        drift = drift * 0.9993 + hiss[h - 1] * 0.00005;
        if (i > late) { wob += wobStep; if (wob >= 4096) wob -= 4096; shake = 0.13 * sn(wob) * least(1, (i - late) / late); }
        ph += step * (1 + drift + shake * 0.012); if (ph >= 4096) ph -= 4096;
        D x = 0.3 + swing * blow * (1 + shake) * sn(ph); if (x > 1) x = 1; else if (x < -1) x = -1;
        x = (1.5 * x - 0.5 * x * x * x) * blow;
        D air = hiss[h - 1] * blow * (1.3 - 0.5 * x); if (++h > hisses) h = 1;
        D y = gain * air + a1 * y1 - a2 * y2; y2 = y1; y1 = y;
        if (b1 != 0) { D z = gain * air * 0.7 + b1 * z1 - a2 * z2; z2 = z1; z1 = z; y += z; }
        D chiff = i < up * 1.6 ? air * 0.11 * (1 - i / (up * 1.6)) : 0;
        o[i - 1] = x + y * 1.1 + air * 0.012 + chiff; } }
API void mk_cone(D *o, I n, const D *hiss, I hisses, D base, D wobStep, D up, D late, D wide, D scoop, D air) {
    D ph = 0, wob = 0, drift = 0, last = 0; I h = 1;
    for (I i = 1; i <= n; i++) {
        D blow = 1, bend = drift, flow = 0;
        if (i < up) { blow = i / up; bend -= scoop * (1 - blow); }
        drift = drift * 0.9993 + hiss[h - 1] * 0.00006;
        if (i > late) { wob += wobStep; if (wob >= 4096) wob -= 4096; bend += 0.0055 * sn(wob) * least(1, (i - late) / late); }
        ph += base * (1 + bend); if (ph >= 1) ph -= 1;
        if (ph < wide) { D u = ph / wide; flow = u * u * (1 - u) * 6.75; }
        flow *= blow;
        o[i - 1] = flow - 0.97 * last + air * hiss[h - 1] * blow * (0.3 + flow); last = flow; if (++h > hisses) h = 1; } }
API void mk_pipe(D *o, I n, D step, D ph, D g, D up) {
    for (I i = 1; i <= n; i++) { ph += step; if (ph >= 4096) ph -= 4096; D y = g * sn(ph); o[i - 1] += i < up ? y * i / up : y; } }
API void mk_tine(D *o, I n, D step, D bstep, D g, D keep, D bell, D bellkeep) {
    D ph = 0, b = 0;
    for (I i = 0; i < n; i++) {
        ph += step; if (ph >= 4096) ph -= 4096; b += bstep; while (b >= 4096) b -= 4096;
        D x = g * sn(ph) + 0.28; o[i] = x / (1 + x * x) * 2 + bell * sn(b); g *= keep; bell *= bellkeep; } }
API void mk_pulse(D *o, I n, D step, D wide, D wobStep, D late, D fade) {
    D ph = 0, wob = 0;
    for (I i = 1; i <= n; i++) {
        wob += wobStep; if (wob >= 4096) wob -= 4096; D now = i > late ? step * (1 + 0.004 * sn(wob)) : step;
        ph += now; if (ph >= 1) ph -= 1;
        if (wide == 0) { int u = (int)(ph * 32); if (u > 15) u = 31 - u; o[i - 1] = u / 7.5 - 1; }
        else { D y = ph < wide ? 1 - wide : -wide;
            if (ph < now) y -= 1 - ph / now; else if (ph >= wide && ph < wide + now) y += 1 - (ph - wide) / now;
            o[i - 1] = y * (1 - 0.35 * least(1, i / fade)); } } }
API void mk_throat(D *o, I n, const D *hiss, I hisses, D ph, D wob, D base, D wobStep, I h, D late, D open) {
    D jitter = 0, last = 0;
    for (I i = 1; i <= n; i++) {
        wob += wobStep; if (wob >= 4096) wob -= 4096;
        jitter = jitter * 0.9995 + hiss[h - 1] * 0.00007; if (++h > hisses) h = 1;
        ph += base * (1 + jitter + 0.007 * sn(wob) * least(1, i / late)); if (ph >= 1) ph -= 1;
        D flow = 0, u;
        if (ph < open) { u = ph / open; flow = u * u * (3 - 2 * u); } else if (ph < open + 0.16) { u = (ph - open) / 0.16; flow = 1 - u * u; }
        o[i - 1] += flow - last + 0.012 * hiss[h - 1] * flow; last = flow; } }
API void mk_skin(D *o, I n, D step, D g, D keep, D bend, D calm) {
    D ph = 0; for (I i = 0; i < n; i++) { ph += step * (1 + bend); while (ph >= 4096) ph -= 4096; bend *= calm; o[i] += g * sn(ph); g *= keep; } }
API void mk_wires(D *o, const D *w, I n, D keep) { D g2 = 1.1; for (I i = 1; i <= n; i++) { o[i - 1] = o[i - 1] * 0.75 + w[i - 1] * g2 * (i < 90 ? i / 90.0 : 1); g2 *= keep; } }
API void mk_two_ways(D *o, I n, D g, D keep, D s, D slow) { for (I i = 0; i < n; i++) { o[i] *= g + s; g *= keep; s *= slow; } }
API void mk_swell(D *o, I n, D rise, D fall) { for (I i = 1; i <= n; i++) { D g; if (i < rise) { g = i / rise; g = g * g * g; } else { g = 1 - (i - rise) / fall; if (g < 0) g = 0; } o[i - 1] *= g; } }
API void mk_grain(D *o, I n, D top) { for (I i = 1; i <= n; i++) { D g = i < top ? i / top : 1 - (i - top) / (n - top); o[i - 1] *= g * g; } }
API D mk_lag(const D *a, I from, I window, I step, I lag) {
    D sum = 0; for (I i = from - 1; i < from + window; i += step) { D d = a[i] - a[i + lag]; sum -= d * d; } return sum; }

/* the renderer */
API void mk_press(const D *a, int16_t *disc, I n) { for (I i = 0; i < n; i++) { D x = a[i]; if (x > 1) x = 1; else if (x < -1) x = -1; disc[i] = (int16_t)lrint(x * 32767); } }
API void mk_lay(const int16_t *disc, D *out, I at, I count, D g) { for (I i = 0; i < count; i++) out[at + i] += disc[i] * g; }
/* a note of the bank, let go FROM samples in: it dies away by KEEP and has ended at COUNT */
API void mk_lay_cut(const int16_t *disc, D *o, I at, I count, D g, I from, D keep) {
    D f = 1; for (I i = 0; i < count; i++) { D v = disc[i] * g; if (i >= from) { v *= f; f *= keep; } if (i >= count - 200) v *= (count - i) / 200.0; o[at + i] += v; } }
/* from another pitch to its own: read at RATIO times the speed at first, then ever nearer to 1, by KEEP a sample; from sample START on */
API void mk_slide(const D *in, D *o, I n, D ratio, D keep, D start) {
    D at = start, more = ratio - 1; for (I i = 0; i < n; i++) { I j = (I)at; if (j + 1 >= n) break; D part = at - j; o[i] = in[j] + (in[j + 1] - in[j]) * part; at += 1 + more; more *= keep; } }
API void mk_mix(D *o, const D *in, I at, I from, I count, D g) { for (I i = 0; i < count; i++) o[at + i] += in[from + i] * g; }
API void mk_line(D *o, I from, I count, D g, D step) { for (I i = 0; i < count; i++) { o[from + i] *= g; g += step; } }
API void mk_room(D *left, D *right, I n, I stereo, I k, I na, I nb, I nc, I nd, I ne, I nf, I nw, D *m, D g1, D g2, D g3, D g4, D wet) {
    D *a = m, *b = a + na, *c = b + nb, *d = c + nc, *e = d + nd, *f = e + ne, *w = f + nf;
    I ia = 0, ib = 0, ic = 0, id = 0, ie = 0, iff = 0, iw = 0; D la = 0, lb = 0, lc = 0, ld = 0, oldL = 0, oldR = 0, rumble = 0;
    for (I j = 0; j < n; j++) {
        I base = j * k; D x = 0;
        for (I i = base; i < base + k; i++) { x += left[i]; if (stereo) x += right[i]; }
        x = x / k * 0.5; rumble += 0.07 * (x - rumble);
        D t = w[iw], u, v; w[iw] = x - rumble; if (++iw >= nw) iw = 0;
        u = e[ie]; v = t + 0.6 * u; e[ie] = v; t = u - 0.6 * v; if (++ie >= ne) ie = 0;
        u = f[iff]; v = t + 0.6 * u; f[iff] = v; t = u - 0.6 * v; if (++iff >= nf) iff = 0;
        la += 0.62 * (a[ia] - la); lb += 0.62 * (b[ib] - lb); lc += 0.62 * (c[ic] - lc); ld += 0.62 * (d[id] - ld);
        D va = la * g1, vb = lb * g2, vc = lc * g3, vd = ld * g4, half = (va + vb + vc + vd) * 0.5;
        a[ia] = t + va - half; b[ib] = vb - half - t; c[ic] = t + vc - half; d[id] = vd - half + t;
        ia = (ia + 1) % na; ib = (ib + 1) % nb; ic = (ic + 1) % nc; id = (id + 1) % nd;
        D newL = stereo ? (la + lc) * wet * 1.5 : (la + lb + lc - ld) * wet * 1.1, newR = (lb - ld) * wet * 1.5;
        for (I i = 1; i <= k; i++) { D part = (D)i / k; left[base + i - 1] += oldL + (newL - oldL) * part; if (stereo) right[base + i - 1] += oldR + (newR - oldR) * part; }
        oldL = newL; oldR = newR; } }
API D mk_power(const D *a, I count) { D s = 0; for (I i = 0; i < count; i += 7) s += a[i] * a[i]; return s; }
API void mk_bend(D *a, I n, D g) {
    for (I i = 0; i < n; i++) { D x = a[i] * g; if (x > 0.7) x = 0.7 + 0.28 * (1 - 1 / (1 + (x - 0.7) / 0.28)); else if (x < -0.7) x = -0.7 - 0.28 * (1 - 1 / (1 + (-x - 0.7) / 0.28)); a[i] = x; } }
API void mk_towav(const D *left, const D *right, I n, I channels, int16_t *o) { mk_press(left, o, channels == 1 ? n : 0);
    if (channels == 2) for (I i = 0; i < n; i++) for (int c = 0; c < 2; c++) { D x = c ? right[i] : left[i]; if (x > 1) x = 1; else if (x < -1) x = -1; o[2 * i + c] = (int16_t)lrint(x * 32767); } }
API void mk_fromwav(const int16_t *in, I n, I channels, I which, D *o) { for (I i = 0; i < n; i++) o[i] = in[i * channels + which] / 32768.0; }
API void mk_halve(const D *a, D *o, I n) {
    for (I i = 1; i <= n - 1; i += 2) { I k = (i - 1) / 2;
        if (i < 6 || i > n - 5) o[k] = a[i - 1] * 0.5 + a[i] * 0.5;
        else o[k] = 0.5 * a[i - 1] + 0.3032 * (a[i - 2] + a[i]) - 0.0626 * (a[i - 4] + a[i + 2]) + 0.0094 * (a[i - 6] + a[i + 4]); } }

/* the desk */
API void mk_biquad(D *a, I n, D b0, D b1, D b2, D a1, D a2) {
    D x1 = 0, x2 = 0, y1 = 0, y2 = 0; for (I i = 0; i < n; i++) { D x = a[i], y = quiet(b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2); x2 = x1; x1 = x; y2 = y1; y1 = y; a[i] = y; } }
/* works on power; KNEE is round by itself: 1/(1+(p/t)^c) bends over an octave.  Answers the strongest pull in dB. */
API D mk_squeeze(D *left, D *right, I n, I stereo, D threshold, D slope, D attack, D release, D makeup, D start) {
    D env = start, most = 0;
    for (I i = 0; i < n; i++) {
        D p = left[i] * left[i]; if (stereo) { D r = right[i] * right[i]; p = r > p ? r : p; }
        env = quiet(p + (env - p) * (p > env ? attack : release));
        D over = env / threshold, pull = slope * log1p(over * over) * 0.25, g = exp(-pull) * makeup;
        if (pull > most) most = pull;
        left[i] *= g; if (stereo) right[i] *= g; }
    return most * 8.685889638; }
API D mk_env(const D *left, const D *right, I n, I stereo, D attack, D release) {
    D env = 0; for (I i = 0; i < n; i++) { D p = left[i] * left[i]; if (stereo) { D r = right[i] * right[i]; p = r > p ? r : p; } env = quiet(p + (env - p) * (p > env ? attack : release)); } return env; }
/* tape: tanh, averaged between one sample and the next so that what it adds does not fold back */
static inline D lcosh(D x) { x = fabs(x); return x + log1p(exp(-2 * x)) - M_LN2; }
API void mk_warm(D *a, I n, D drive, D lean) {
    D x0 = lean, f0 = lcosh(lean), rest = tanh(lean), g = drive * (1 - rest * rest);
    for (I i = 0; i < n; i++) { D x = a[i] * drive + lean, f = lcosh(x), dx = x - x0;
        D y = fabs(dx) < 1e-5 ? tanh((x + x0) * 0.5) : (f - f0) / dx; x0 = x; f0 = f; a[i] = (y - rest) / g; } }
API void mk_chorus(const D *in, D *o, I n, D behind, D deep, D turn, D phase, D g) {
    for (I i = (I)(behind + deep) + 2; i <= n; i++) { phase += turn; if (phase >= 4096) phase -= 4096;
        D at = i - behind - deep * sn(phase); I j = (I)at; D part = at - j; o[i - 1] += g * (in[j - 1] + (in[j] - in[j - 1]) * part); } }
API void mk_width(D *left, D *right, I n, D w) { for (I i = 0; i < n; i++) { D m = (left[i] + right[i]) * 0.5, s = (left[i] - right[i]) * 0.5 * w; left[i] = m + s; right[i] = m - s; } }
/* looks LOOK samples ahead; the gain goes down in a straight line before the peak comes and back by RELEASE */
API D mk_limit(D *left, D *right, I n, I stereo, D ceiling, I look, D release) {
    D g = 1, least_ = 1;
    for (I i = 0; i < n; i++) {
        D want = 1; I end = i + look < n ? i + look : n - 1;
        for (I j = i; j <= end; j += 1) { D p = fabs(left[j]); if (stereo) { D r = fabs(right[j]); if (r > p) p = r; }
            if (p > ceiling) { D q = ceiling / p, here = q + (1 - q) * (D)(j - i) / (look + 1); if (here < want) want = here; } }
        D back = 1 - (1 - g) * release; g = want < back ? want : back; if (g < least_) least_ = g;
        left[i] *= g; if (stereo) right[i] *= g; }
    return least_; }
