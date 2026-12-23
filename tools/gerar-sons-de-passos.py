"""Gera os sons de passo da menina (godot/audio/step-*.ogg) por síntese simples, sem amostras de fora.

Cada passo é uma batida grave curta (o calcanhar na madeira) com um estalinho de ruído filtrado
por cima. As quatro variações mudam o tom e o ruído para não soar repetido.
Uso: python3 tools/gerar-sons-de-passos.py  (precisa de numpy e do ffmpeg com libvorbis)
"""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT_DIR = Path(__file__).resolve().parent.parent / "godot" / "audio"
VARIANTS = [(92, 7), (104, 11), (86, 13), (98, 17)]


def low_pass(signal, strength):
    smoothed = np.copy(signal)
    for _ in range(strength):
        smoothed = np.convolve(smoothed, np.ones(5) / 5, mode="same")
    return smoothed


def footstep(tone, seed):
    rng = np.random.default_rng(seed)
    time = np.arange(int(RATE * 0.16)) / RATE
    thump = np.sin(2 * np.pi * tone * time * (1 - 0.35 * time / time[-1])) * np.exp(-time * 38)
    tick = low_pass(rng.uniform(-1, 1, time.size), 6) * np.exp(-time * 90) * 2.2
    attack = np.minimum(1.0, time / 0.004)
    sound = (thump + tick) * attack
    return sound / np.max(np.abs(sound)) * 0.55


def write_ogg(samples, path):
    with tempfile.NamedTemporaryFile(suffix=".wav") as temp_wav:
        with wave.open(temp_wav.name, "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(RATE)
            wav.writeframes((samples * 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", temp_wav.name, "-c:a", "libvorbis", "-q:a", "4", str(path)], check=True)


for index, (tone, seed) in enumerate(VARIANTS, start=1):
    write_ogg(footstep(tone, seed), OUT_DIR / f"step-{index}.ogg")
    print(f"step-{index}.ogg")
