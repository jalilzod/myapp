"""Puts recordings into files for the app: app/assets/voice/00.bin to 63.bin.

python3 tools/voice_pack.py <folder with clips.json and mp3 files> <output folder> [set] [files]
New recordings go into a new set, so the old files stay as they are:
version 2.3 is set "a" with 16 files (a00.bin to a15.bin). See Voice.sets in voice.dart.
clips.json: {"key of the text": "file.mp3"}. Each .bin: length of the index (4 bytes),
the index {"key": [start, length]} and then the sounds.
"""
import json, struct, sys
from pathlib import Path

PACKS = 64


def pack_of(key, packs=PACKS):
    h = 0x811c9dc5
    for b in key.encode():
        h = ((h ^ b) * 0x01000193) & 0xffffffff
    return h % packs


if __name__ == '__main__':
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    name_, count = (sys.argv[3], int(sys.argv[4])) if len(sys.argv) > 4 else ('', PACKS)
    dst.mkdir(parents=True, exist_ok=True)
    packs = [{} for _ in range(count)]
    for key, name in json.loads((src / 'clips.json').read_text('utf8')).items():
        packs[pack_of(key, count)][key] = (src / name).read_bytes()
    total = 0
    for n, clips in enumerate(packs):
        index, body = {}, b''
        for key in sorted(clips):
            index[key] = [len(body), len(clips[key])]
            body += clips[key]
        head = json.dumps(index, ensure_ascii=False, separators=(',', ':')).encode()
        (dst / f'{name_}{n:02d}.bin').write_bytes(struct.pack('<I', len(head)) + head + body)
        total += 4 + len(head) + len(body)
    print(sum(map(len, packs)), 'recordings', round(total / 1e6, 1), 'MB')
