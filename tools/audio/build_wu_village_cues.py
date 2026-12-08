"""Build the original Wu Village audio cues. Python standard library only."""

import argparse
from array import array
from math import exp, sin, tanh, tau
from pathlib import Path
from random import Random
from sys import byteorder
import wave


SAMPLE_RATE = 22_050
MAX_PEAK = 0.85
DEFAULT_OUTPUT = Path(__file__).resolve().parents[2] / "像素" / "wu_village" / "audio"


def smooth(progress):
    """Smooth interpolation with a flat tangent at both ends."""
    progress = min(1.0, max(0.0, progress))
    return progress * progress * (3.0 - 2.0 * progress)


def pulse(time, duration, attack, decay):
    """A soft attack and release with an optional exponential decay."""
    release = max(1.0 / SAMPLE_RATE, min(0.035, duration / 4.0))
    return smooth(time / attack) * smooth((duration - time) / release) * exp(-decay * time)


def sweep_phase(time, duration, start_hz, end_hz):
    """Phase of a linearly swept oscillator, integrated over time."""
    return tau * time * (start_hz + 0.5 * (end_hz - start_hz) * time / duration)


def band_noise(frame_count, seed, low_hz, high_hz):
    """Band-limited breath or texture from the difference of two low passes."""
    random = Random(seed)
    low, high = 0.0, 0.0
    low_mix = 1.0 - exp(-tau * low_hz / SAMPLE_RATE)
    high_mix = 1.0 - exp(-tau * high_hz / SAMPLE_RATE)
    for _ in range(frame_count):
        sample = 2.0 * random.random() - 1.0
        low += low_mix * (sample - low)
        high += high_mix * (sample - high)
        yield high - low


def periodic_noise(index, frame_count, lattice):
    """Read a wrapped noise lattice with a continuous value and slope."""
    position = index * len(lattice) / frame_count
    left = int(position)
    fraction = smooth(position - left)
    return lattice[left] + fraction * (lattice[(left + 1) % len(lattice)] - lattice[left])


def village_wind(frame_count):
    random = Random(184)
    gust = [2.0 * random.random() - 1.0 for _ in range(9)]
    wind_low = [2.0 * random.random() - 1.0 for _ in range(480)]
    wind_body = [2.0 * random.random() - 1.0 for _ in range(1_270)]
    dry_leaves = [2.0 * random.random() - 1.0 for _ in range(8_640)]
    leaf_edges = [2.0 * random.random() - 1.0 for _ in range(18_720)]
    for index in range(frame_count):
        sway = 0.62 + 0.32 * periodic_noise(index, frame_count, gust)
        air = (
            0.53 * periodic_noise(index, frame_count, wind_low)
            + 0.29 * periodic_noise(index, frame_count, wind_body)
        )
        leaves = (
            0.14 * periodic_noise(index, frame_count, dry_leaves)
            + 0.04 * periodic_noise(index, frame_count, leaf_edges)
        )
        yield sway * air + sway * sway * leaves


def add_part(samples, start, duration, seed, low_hz, high_hz, voice):
    """Layer one local voice with its own noise and timing into a cue."""
    first_frame = round(start * SAMPLE_RATE)
    frame_count = min(round(duration * SAMPLE_RATE), len(samples) - first_frame)
    for index, noise in enumerate(band_noise(frame_count, seed, low_hz, high_hz)):
        samples[first_frame + index] += voice(index / SAMPLE_RATE, noise)


def distant_bird(frame_count):
    samples = [0.0] * frame_count
    calls = (
        (0.02, 0.105, 1_820, 2_570, 0.7),
        (0.17, 0.132, 2_600, 2_040, 1.0),
        (0.39, 0.12, 2_270, 1_730, 0.57),
    )
    for index, (start, length, from_hz, to_hz, gain) in enumerate(calls):
        def chirp(time, noise):
            phase = sweep_phase(time, length, from_hz, to_hz) + 0.37 * sin(tau * 42 * time)
            tone = 0.79 * sin(phase) + 0.14 * sin(2.0 * phase) + 0.07 * noise
            return gain * pulse(time, length, 0.018, 5.0) * tone

        add_part(samples, start, length, 151 + index, 1_120, 3_440, chirp)
    return samples


def dog_bark(frame_count):
    samples = [0.0] * frame_count
    calls = ((0.016, 0.20, 245, 122, 1.0), (0.31, 0.26, 205, 102, 0.81))
    for index, (start, length, from_hz, to_hz, gain) in enumerate(calls):
        def bark(time, noise):
            phase = sweep_phase(time, length, from_hz, to_hz) + 0.31 * sin(tau * 38 * time)
            core = 0.52 * sin(phase) + 0.29 * sin(2 * phase) + 0.23 * sin(4 * phase)
            edge = 0.12 * sin(6 * phase) + 0.08 * sin(10 * phase) + 0.53 * noise
            roughness = 0.81 + 0.19 * sin(tau * 54 * time)
            return gain * pulse(time, length, 0.011, 12.0) * roughness * tanh(core + edge)

        add_part(samples, start, length, 701 + index, 260, 1_720, bark)
    return samples


def hen_call(frame_count):
    samples = [0.0] * frame_count
    clucks = ((0.02, 0.093, 632, 406, 0.62), (0.15, 0.105, 705, 437, 0.78),
              (0.292, 0.161, 742, 312, 1.0), (0.51, 0.10, 559, 363, 0.54))
    for index, (start, length, from_hz, to_hz, gain) in enumerate(clucks):
        def cluck(time, noise):
            phase = sweep_phase(time, length, from_hz, to_hz) + 0.43 * sin(tau * 49 * time)
            tone = 0.47 * sin(phase) + 0.35 * sin(2 * phase) + 0.18 * sin(3 * phase)
            return gain * pulse(time, length, 0.014, 9.0) * (tone + 0.51 * noise)

        add_part(samples, start, length, 208 + index, 590, 2_750, cluck)
    return samples


def impact(frame_count):
    length = frame_count / SAMPLE_RATE
    for index, noise in enumerate(band_noise(frame_count, 298, 160, 2_950)):
        time = index / SAMPLE_RATE
        low = sin(sweep_phase(time, length, 117, 45)) * exp(-15.5 * time)
        wood = 0.26 * sin(tau * 314 * time) * exp(-34.0 * time)
        grit = 0.88 * noise * exp(-39.0 * time)
        yield pulse(time, length, 0.003, 0.0) * (0.66 * low + wood + grit)


def rope_warp(frame_count):
    length = frame_count / SAMPLE_RATE
    for index, noise in enumerate(band_noise(frame_count, 924, 330, 3_480)):
        time = index / SAMPLE_RATE
        phase = sweep_phase(time, length, 370, 1_280)
        twang = (0.36 * sin(phase) + 0.12 * sin(2.0 * phase)) * exp(-4.8 * time)
        motion = smooth(time / 0.10) * exp(-3.6 * time)
        snap = 0.41 * sin(tau * 276 * time) * exp(-53.0 * time)
        yield pulse(time, length, 0.009, 0.0) * (twang + snap + 1.24 * noise * motion)


def sky_waver(frame_count):
    length = frame_count / SAMPLE_RATE
    for index, noise in enumerate(band_noise(frame_count, 659, 105, 1_480)):
        time = index / SAMPLE_RATE
        drop = sweep_phase(time, length, 320, 104)
        high = sweep_phase(time, length, 584, 221)
        hollow = 0.56 * sin(drop) + 0.21 * sin(1.51 * drop + 0.4) + 0.15 * sin(high)
        shiver = 0.78 + 0.22 * sin(tau * 6.4 * time)
        yield pulse(time, length, 0.12, 0.85) * (shiver * hollow + 0.47 * noise)


def pa_chime(frame_count):
    samples = [0.0] * frame_count
    for start, frequency, gain in ((0.015, 659.25, 0.75), (0.255, 493.88, 1.0)):
        length = 0.49
        for delay, echo_gain in ((0.0, 1.0), (0.052, 0.15)):
            def speaker(time, noise):
                phase = tau * frequency * time
                bell = 0.68 * sin(phase) + 0.29 * sin(1.995 * phase) + 0.15 * sin(2.76 * phase)
                signal = tanh(bell + 0.13 * noise * exp(-18.0 * time))
                return gain * echo_gain * pulse(time, length, 0.013, 7.5) * signal

            add_part(samples, start + delay, length, 437, 740, 2_600, speaker)
    return samples


def tally(frame_count):
    samples = [0.0] * frame_count
    beads = ((0.005, 950, 0.66), (0.063, 1_248, 0.50), (0.128, 836, 1.0))
    length = 0.095
    for index, (start, frequency, gain) in enumerate(beads):
        def bead(time, noise):
            phase = tau * frequency * time
            wood = 0.66 * sin(phase) + 0.34 * sin(1.73 * phase)
            return gain * pulse(time, length, 0.0015, 53.0) * (wood + 0.57 * noise)

        add_part(samples, start, length, 113 + index, 420, 3_800, bead)
    return samples


def gravel_step(frame_count):
    samples = [0.0] * frame_count
    scuffs = ((0.005, 0.105, 1.0), (0.035, 0.079, 0.51), (0.084, 0.086, 0.39))
    for index, (start, length, gain) in enumerate(scuffs):
        def scuff(time, noise):
            weight = 0.32 * sin(tau * 135 * time) * exp(-37.0 * time)
            grain = noise * (0.77 + 0.23 * sin(tau * 118 * time))
            return gain * pulse(time, length, 0.006, 20.0) * (weight + 1.3 * grain)

        add_part(samples, start, length, 565 + index, 280, 4_400, scuff)
    return samples


# Asset name, length in seconds, peak fraction of full scale, renderer.
CUES = (
    ("village_wind", 7.2, 0.31, village_wind),
    ("distant_bird", 0.57, 0.44, distant_bird),
    ("dog_bark", 0.65, 0.64, dog_bark),
    ("hen_call", 0.66, 0.62, hen_call),
    ("impact", 0.34, 0.74, impact),
    ("rope_warp", 0.53, 0.59, rope_warp),
    ("sky_waver", 0.92, 0.61, sky_waver),
    ("pa_chime", 0.85, 0.54, pa_chime),
    ("tally", 0.26, 0.55, tally),
    ("gravel_step", 0.19, 0.55, gravel_step),
)


def write_cue(output, name, duration, peak, render):
    if not 0.0 < peak < MAX_PEAK:
        raise ValueError(f"{name}: peak must be between zero and {MAX_PEAK}")
    samples = list(render(round(duration * SAMPLE_RATE)))
    scale = (32_767 * peak) / max(abs(sample) for sample in samples)
    pcm = array("h", (round(sample * scale) for sample in samples))
    if byteorder != "little":
        pcm.byteswap()
    with wave.open(str(output / f"{name}.wav"), "wb") as cue:
        cue.setparams((1, 2, SAMPLE_RATE, 0, "NONE", "not compressed"))
        cue.writeframes(pcm.tobytes())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT, help="Directory for the WAV cues")
    output = parser.parse_args().output
    output.mkdir(parents=True, exist_ok=True)
    for cue in CUES:
        write_cue(output, *cue)


if __name__ == "__main__":
    main()
