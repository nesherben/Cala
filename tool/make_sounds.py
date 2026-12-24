"""Genera los sonidos de la cala: todo sintetizado aquí, sin grabaciones de nadie.

Uso: python tool/make_sounds.py   (necesita numpy y ffmpeg)

Los bucles nacen periódicos (ruido hecho en frecuencia y envolventes que dan la vuelta),
así que se repiten sin corte. SoundPool admite 1 MB descomprimido por sonido: 14 s en mono
a 32 kHz.
"""
import os
import subprocess
import wave

import numpy as np

RATE, SECONDS = 32000, 14
N = RATE * SECONDS
OUT = "android/app/src/main/res/raw"
rng = np.random.default_rng(7)
t = np.arange(N) / RATE


def noise(shape, n=N):
    """Ruido periódico; `shape` da la fuerza de cada frecuencia."""
    f = np.fft.rfftfreq(n, 1 / RATE)
    spectrum = shape(np.maximum(f, 1)) * np.exp(2j * np.pi * rng.random(len(f)))
    spectrum[0] = 0
    x = np.fft.irfft(spectrum, n)
    return x / np.sqrt(np.mean(x**2))


def band(low, high, slope=0.0):
    """Paso de banda suave, con caída de `slope` dB por octava dentro."""
    return lambda f: (
        1 / np.sqrt(1 + (low / f) ** 4) / np.sqrt(1 + (f / high) ** 4)
        * (f / low) ** (-slope / 6)
    )


def slow(parts, n=N):
    """Vaivén lento y periódico entre 0 y 1."""
    x = np.arange(n) / n
    y = sum(np.sin(2 * np.pi * (k * x + rng.random())) / k**0.5 for k in range(1, parts + 1))
    return (y - y.min()) / (y.max() - y.min())


def add(x, at, piece):
    """Suma un trozo dando la vuelta al final."""
    x[(int(at) + np.arange(len(piece))) % len(x)] += piece


def rain():
    x = noise(band(500, 6500, 2.5)) * (0.85 + 0.15 * slow(5))
    x += 0.35 * noise(band(150, 500))
    # Gotas sueltas, unas cerca y otras lejos.
    for _ in range(620):
        f, n = rng.uniform(1300, 4800), int(RATE * rng.uniform(0.006, 0.02))
        u = np.arange(n) / RATE
        drop = np.sin(2 * np.pi * f * u * (1 + 9 * u)) * np.exp(-u * 330)
        add(x, rng.integers(N), drop * rng.uniform(0.6, 3.2) ** 1.3)
    return x


def wind():
    x = 0.55 * noise(band(90, 420, 3)) * (0.4 + 0.6 * slow(5))
    # Silbidos anchos que suben y bajan.
    for f in (330, 470, 690, 980):
        x += (260 / f) * noise(band(f * 0.88, f * 1.13)) * slow(7) ** 2.2
    return x


def waves():
    x = 0.16 * noise(band(120, 900, 3))
    body, foam = noise(band(140, 900, 3)), noise(band(900, 6000, 4))
    for at, size, rise in ((0.4, 1.0, 1.7), (5.2, 0.72, 1.4), (9.6, 0.88, 2.0)):
        u = (t - at) % SECONDS
        swell = np.where(u < rise, (u / rise) ** 2, np.exp(-(u - rise) / 1.0))
        late = np.maximum(u - rise * 0.8, 0)
        hiss = (late / 0.5) * np.exp(1 - late / 0.5) * 0.5 + 0.5 * (
            1 - np.exp(-late / 0.4)
        ) * np.exp(-late / 1.5)
        x += size * (0.8 * swell * body + 0.62 * hiss * foam)
    return x


def crickets():
    x = np.zeros(N)
    for f, every, level in ((4150, 0.875, 1.0), (4520, 1.0, 0.5), (3870, 0.7, 0.32)):
        start = rng.random()
        for k in range(round(SECONDS / every)):
            for pulse in range(3):
                n = int(RATE * 0.026)
                u = np.arange(n) / RATE
                chirp = np.sin(2 * np.pi * f * u) * np.sin(np.pi * u / 0.026) ** 1.5
                at = start + k * every + pulse * 0.042 + rng.uniform(-0.006, 0.006)
                add(x, at * RATE, chirp * level * rng.uniform(0.75, 1))
    return x + 0.006 * noise(band(300, 2500))


def thunder(length, crack):
    n = int(RATE * length)
    u = np.arange(n) / RATE
    x = noise(band(45, 260, 2), n) * 1.3
    x += noise(band(200, 800, 5), n) * 0.55 * np.exp(-u / (length * 0.3))
    # Retumba: varios golpes, cada vez más lejos.
    env = np.zeros(n)
    for k in range(9):
        at = 0.05 + (k / 9) ** 1.2 * length * 0.68 + rng.uniform(0, 0.15)
        v = np.maximum(u - at, 0)
        env += np.where(u > at, (1 - np.exp(-v / 0.05)) * np.exp(-v / 0.55), 0) * (
            rng.uniform(0.6, 1) * 0.86**k
        )
    x *= env
    x += crack * noise(band(500, 3500, 5), n) * np.exp(-u / 0.13) * np.minimum(u / 0.004, 1)
    return x * np.minimum((length - u) / 0.8, 1)


def horn():
    length = 4.6
    n = int(RATE * length)
    u = np.arange(n) / RATE
    env = np.minimum(u / 0.28, 1) * np.where(u < 2.1, 1, np.exp(-(u - 2.1) / 0.22))
    phase = 2 * np.pi * 138 * (u + 0.004 * np.exp(-u / 0.25))
    x = sum(np.sin(k * phase + k) / k**1.25 for k in range(1, 8)) * env
    x += 0.05 * noise(band(250, 1200, 3), n) * env
    # La bahía lo devuelve más apagado.
    for delay, level in ((0.31, 0.3), (0.67, 0.2), (1.13, 0.12)):
        d = int(delay * RATE)
        x[d:] += level * np.convolve(x, np.ones(24) / 24, "same")[: n - d]
    return x * np.minimum((length - u) / 0.6, 1)


def save(name, x, level, loop):
    """`level` es el volumen medio en dBFS; los picos se redondean, no se cortan."""
    x = x / np.sqrt(np.mean(x**2)) * 10 ** (level / 20)
    x = np.tanh(x / 0.9) * 0.9
    wav = f"{OUT}/{name}.wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    ogg = f"{OUT}/sound_{name}.ogg"
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "3",
         "-fflags", "+bitexact", "-flags:a", "+bitexact", ogg],
        check=True,
    )
    os.remove(wav)
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", ogg, "-f", "s16le", "-"], check=True, capture_output=True
    ).stdout
    y = np.frombuffer(raw, "<i2") / 32768
    # El salto entre el final y el principio, comparado con los de dentro.
    jump = abs(y[0] - y[-1]) / np.percentile(np.abs(np.diff(y)), 99.9)
    note = f" costura={jump:.2f}" if loop else ""
    print(f"{name}: {len(y)} de {len(x)} muestras, {len(raw)//1024} KB en memoria, "
          f"{os.path.getsize(ogg)//1024} KB, pico={np.abs(y).max():.2f}{note}")
    assert len(y) == len(x) and len(raw) < 1 << 20


for name, make, level in (
    ("rain", rain, -23), ("wind", wind, -22), ("waves", waves, -22), ("crickets", crickets, -31),
):
    save(name, make(), level, True)
save("thunder_near", thunder(5.5, 1.6), -17, False)
save("thunder_far", thunder(7, 0.0), -19, False)
save("horn", horn(), -23, False)
