
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly
from math import gcd
from pathlib import Path

TARGET_RATE = 16000

files = [
    "Black-capped-Chickadee.wav",
    "Great-Horned-Owl.wav",
    "Northern-Cardinal.wav",
    "Red-tailed-Hawk.wav"
]

for filename in files:

    # Read original WAV file
    sample_rate, data = wavfile.read(filename)

    # Calculate resampling ratio
    common = gcd(sample_rate, TARGET_RATE)

    up = TARGET_RATE // common
    down = sample_rate // common

    # Resample audio with anti-aliasing filtering
    resampled = resample_poly(
        data.astype(np.float64),
        up,
        down,
        axis=0
    )

    # Convert back to signed 16-bit PCM
    resampled = np.clip(
        np.round(resampled),
        -32768,
        32767
    ).astype(np.int16)

    # Generate new filename
    output_name = Path(filename).stem + "_16k.wav"

    # Save new WAV file
    wavfile.write(
        output_name,
        TARGET_RATE,
        resampled
    )

    print(f"Input: {filename}")
    print(f"Original rate: {sample_rate} Hz")
    print(f"New rate: {TARGET_RATE} Hz")
    print(f"Output: {output_name}")
    print()
