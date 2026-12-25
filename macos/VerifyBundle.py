"""Check a thin ad hoc ARM64 app, including raw code pages and resources.

Only uses the Python standard library. On a Mac also use Apple's codesign.
"""
import hashlib
import plistlib
import struct
from pathlib import Path
import sys

def check(ok, label):
    if not ok:
        raise ValueError(label)

def verify(bundle):
    p = bundle / 'Contents'
    meta = (p / 'Info.plist').read_bytes()
    plist = plistlib.loads(meta)
    executable = p / 'MacOS' / plist['CFBundleExecutable']
    check(executable.stat().st_mode & 0o111, 'execution permission')
    f = executable.read_bytes()
    magic, cpu, _, kind, count = struct.unpack_from('<5I', f)
    check((magic, cpu, kind) == (0xfeedfacf, 0x100000c, 2), 'ARM64 executable')
    at = 32
    offset = None
    target = None
    for _ in range(count):
        command, size = struct.unpack_from('<II', f, at)
        if command == 0x1d:
            offset, capacity = struct.unpack_from('<II', f, at + 8)
        if command == 0x32:
            target = struct.unpack_from('<II', f, at + 8)
        at += size
    check(target == (1, 0x0e0400) and plist['LSMinimumSystemVersion'] == '14.4', 'macOS 14.4')
    check(offset and offset + capacity == len(f), 'signature bounds')
    sig = f[offset:]
    magic, size, n = struct.unpack_from('>3I', sig)
    check(magic == 0xfade0cc0 and size <= len(sig), 'signature container')
    blobs = {}
    for i in range(n):
        key, pos = struct.unpack_from('>II', sig, 12 + i * 8)
        length, = struct.unpack_from('>I', sig, pos + 4)
        check(pos + length <= size, 'slot bounds')
        blobs[key] = sig[pos:pos + length]
    cd = blobs[0]
    magic, _, _, flags, table, ident, special, slots, limit, width, alg, _, power = struct.unpack_from('>9I4B', cd)
    check(magic == 0xfade0c02 and flags & 2 and (alg, width) == (2, 32), 'ad hoc SHA256')
    check(cd[ident:].split(b'\0')[0].decode() == plist['CFBundleIdentifier'], 'identifier')
    page = 1 << power
    check(limit == offset and slots == (limit + page - 1) // page, 'signed length')
    def slot(index, body):
        start = table + index * width
        check(cd[start:start + width] == hashlib.sha256(body).digest(), f'page or special slot {index}')
    for i in range(slots):
        slot(i, f[i * page:min((i + 1) * page, limit)])
    resources = (p / '_CodeSignature' / 'CodeResources').read_bytes()
    check(special == 3, 'metadata slot count')
    slot(-1, meta)
    slot(-2, blobs[2])
    slot(-3, resources)
    files = plistlib.loads(resources)['files2']
    check(set(files) == {str(path.relative_to(p)) for path in (p / 'Resources').rglob('*') if path.is_file()}, 'file inventory')
    for name, item in files.items():
        check(item['hash2'] == hashlib.sha256((p / name).read_bytes()).digest(), name)
    print(f"Verified {plist['CFBundleShortVersionString']} ARM64 macOS 14.4 ad hoc signature, {slots} pages, {special} metadata slots and {len(files)} resources")

if __name__ == '__main__':
    verify(Path(sys.argv[1]))
