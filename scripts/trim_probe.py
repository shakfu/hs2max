"""Trim a float WAV to frames around the impulse in channel 1; write float32.

Usage: python3 scripts/trim_probe.py SRC DST FRAMES_BEFORE FRAMES_AFTER
"""
import struct, sys
src, dst, before, after = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
b = open(src, "rb").read()
assert b[:4] == b"RIFF" and b[8:12] == b"WAVE"
i, fmt, data = 12, None, None
while i + 8 <= len(b):
    tag, size = b[i:i+4], struct.unpack("<I", b[i+4:i+8])[0]
    body = b[i+8:i+8+size]
    if tag == b"fmt ":
        code, nc, rate = struct.unpack("<HHI", body[:8]); bits = struct.unpack("<H", body[14:16])[0]
        if code == 0xFFFE: code = struct.unpack("<H", body[24:26])[0]
        fmt = (code, nc, rate, bits)
    elif tag == b"data":
        data = body
    i += 8 + size + size % 2
code, nc, rate, bits = fmt
assert code == 3 and bits in (32, 64), fmt
w = bits // 8; f = "<f" if w == 4 else "<d"
frames = len(data) // (w * nc)
s = lambda fr, c: struct.unpack_from(f, data, (fr * nc + c) * w)[0]
start = next(fr for fr in range(frames) if s(fr, 0) >= 0.5)
lo, hi = max(0, start - before), min(frames, start + after)
out = b"".join(struct.pack("<f", s(fr, c)) for fr in range(lo, hi) for c in range(nc))
fmtc = struct.pack("<HHIIHH", 3, nc, rate, rate * nc * 4, nc * 4, 32)
riff = b"WAVE" + b"fmt " + struct.pack("<I", len(fmtc)) + fmtc + b"data" + struct.pack("<I", len(out)) + out
open(dst, "wb").write(b"RIFF" + struct.pack("<I", len(riff)) + riff)
print(f"impulse at {start}; kept {hi-lo} of {frames} frames, {nc} channels, {rate} Hz")
