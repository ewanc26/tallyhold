"""Render one validated sound to 16-bit mono samples. Standard library only.

Sample math is integer. The only float is the sine table, computed once and
rounded to integers at import, so every run gives the same samples.

Pitch: a sound with notes 1 sweeps linearly from startHz to endHz over its
duration. A sound with notes N >= 2 holds N equal steps from startHz to endHz,
so two notes make a two-note chime. Frequencies are kept in millihertz.

Envelope: a linear attack from silence over attackMs, a linear decay to silence
over the last decayMs, and full level between them.

Noise: a fixed-seed linear congruential generator. A new random value is drawn
each time the phase wraps, so the noise steps at the sound's current frequency.

Peak: amplitude is 0.8 of full scale at volume 100 (26213 of 32767), and scales
with volume, so no sample exceeds 0.8 of full scale.
"""
import math

RATE = 22050
FULL = 32767
PEAK_LIMIT = 26213
PHASE_BITS = 32
PHASE_MASK = (1 << PHASE_BITS) - 1
TABLE_BITS = 10
NOISE_SEED = 0x2545F491
SINE_TABLE = [int(round(math.sin(2 * math.pi * k / (1 << TABLE_BITS)) * FULL))
              for k in range(1 << TABLE_BITS)]


def sample_count(ms):
    """Whole samples in a duration in milliseconds. The header of every WAV must match this."""
    return ms * RATE // 1000


def frequency_mhz(sound, index, total):
    """Frequency in millihertz at one sample index."""
    start = sound["startHz"] * 1000
    span = (sound["endHz"] - sound["startHz"]) * 1000
    notes = sound["notes"]
    if notes == 1:
        return start + span * index // total
    step = index * notes // total
    return start + span * step // (notes - 1)


def envelope(index, total, attack, decay):
    """Gain from 0 to FULL at one sample index."""
    gain = FULL
    if attack and index < attack:
        gain = index * FULL // attack
    if decay and index >= total - decay:
        gain = min(gain, (total - index) * FULL // decay)
    return gain


def render(sound):
    """Return the list of signed 16-bit sample values for one validated sound."""
    total = sample_count(sound["durationMs"])
    attack = sample_count(sound["attackMs"])
    decay = sample_count(sound["decayMs"])
    amplitude = PEAK_LIMIT * sound["volume"] // 100
    wave = sound["wave"]
    phase = 0
    value = 0
    noise_state = NOISE_SEED
    samples = []
    for index in range(total):
        increment = frequency_mhz(sound, index, total) * (1 << PHASE_BITS) // (RATE * 1000)
        previous = phase
        phase = (phase + increment) & PHASE_MASK
        if wave == "noise":
            if phase < previous:
                noise_state = (noise_state * 1664525 + 1013904223) & PHASE_MASK
                value = ((noise_state >> 16) * 2 - 65535) * FULL // 65535
        elif wave == "sine":
            value = SINE_TABLE[phase >> (PHASE_BITS - TABLE_BITS)]
        elif wave == "square":
            value = FULL if phase < (1 << (PHASE_BITS - 1)) else -FULL
        else:
            value = _triangle(phase)
        gain = envelope(index, total, attack, decay)
        samples.append((value * gain // FULL) * amplitude // FULL)
    return samples


def _triangle(phase):
    """Triangle from -FULL to FULL and back over one cycle, using the top 12 bits of the phase."""
    x = phase >> (PHASE_BITS - 12)
    if x < 2048:
        return x * 65534 // 2048 - FULL
    return FULL - (x - 2048) * 65534 // 2048
