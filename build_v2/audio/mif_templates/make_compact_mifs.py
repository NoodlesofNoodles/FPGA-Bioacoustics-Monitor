from pathlib import Path
import re

# Original ROM word addresses, in frame-ID order.
FRAMES = {'Red-tailed-Hawk': [0, 512, 1024, 1536, 4096, 5120, 6144, 9216], 'Black-capped-Chickadee': [0, 512, 1024, 1536, 2048, 2560, 5632, 6144], 'Northern-Cardinal': [5632, 6656, 7680, 8192, 8704, 11264, 12288, 12800], 'Great-Horned-Owl': [3072, 3584, 4096, 9728, 10240, 11264, 15872, 16384]}

def read_mif(path):
    text = path.read_text()
    assert re.search(r"WIDTH\s*=\s*32\s*;", text, re.I), path
    assert re.search(r"ADDRESS_RADIX\s*=\s*HEX\s*;", text, re.I), path
    assert re.search(r"DATA_RADIX\s*=\s*HEX\s*;", text, re.I), path
    depth = int(re.search(r"DEPTH\s*=\s*(\d+)\s*;", text, re.I)[1])
    words = {}
    for a, v in re.findall(r"^\s*([0-9A-F]+)\s*:\s*([0-9A-F]+)\s*;", text, re.I | re.M):
        address = int(a, 16)
        assert address not in words and int(v, 16) < 2**32, path
        words[address] = int(v, 16)
    assert set(words) == set(range(depth)), path
    return words

def generate(src_dir, dst_dir):
    dst_dir.mkdir(parents=True, exist_ok=True)
    for name, starts in FRAMES.items():
        original = read_mif(src_dir / (name + '_16k.mif'))
        packed = [original[a+i] for a in starts for i in range(512)]
        assert len(packed) == 4096
        target = dst_dir / (name + '_16k_compact.mif')
        target.write_text('DEPTH = 4096;\nWIDTH = 32;\nADDRESS_RADIX = HEX;\nDATA_RADIX = HEX;\nCONTENT BEGIN\n' + ''.join(f'{i:03X} : {v:08X};\n' for i,v in enumerate(packed)) + 'END;\n')
        check = read_mif(target)
        for f,a in enumerate(starts):
            assert all(check[f*512+i] == original[a+i] for i in range(512))
        print(f'{target.name}: verified all 4096 words')

if __name__ == '__main__':
    here = Path(__file__).resolve().parent
    generate(here, here)
