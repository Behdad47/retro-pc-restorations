#!/usr/bin/env python3
"""Cross-platform equivalent of HDK-Patch.ps1's EXE fixes (for Wine/Linux/macOS users).
Usage: python3 hdk_patch.py path/to/HDKWIN.EXE [--revert]

Fixes (each skipped if already applied; every check passes before anything is written):
  1. 0x57810: 75 -> EB  (skip the "will not run on Windows NT" refusal)
  2. 20 asset-path strings '../Hdkwin/...' -> './...' (retail EXE only runs from a folder named HDKWIN)
"""
import shutil, sys, hashlib, pathlib

PATCH_OFF, SIG_OFF, WILD = 0x57810, 0x57805, 11
SIG = bytes([0x83,0x7D,0xFC,0x02,0x59,0x59,0xBE,0x98,0xA3,0x4A,0x00,0x00,0x0C,0x6A,0x6C,0x8B,0xCE])
STOCK, PATCHED, SIZE = 0x75, 0xEB, 803328
KNOWN_GOOD = '3deeb9b18ac2f6ee7b4af4769d1499fdfe0bde8de44482b57ab4bf6196617b76'
PATHFIX = [
    (0x7AC80, '25732f48646b77696e2f557365722f5573657225302e32642e48444b00', '25732f557365722f5573657225302e32642e48444b0000000000000000'),
    (0x7ACAC, '25732f48646b77696e2f53797374656d2f252e38732e48444b00', '25732f53797374656d2f252e38732e48444b0000000000000000'),
    (0x7ACCC, '2e2e00', '2e0000'),
    (0x7ACF0, '2e2e2f48646b77696e2f6269746d61702f48646b534b59253032642e424d5000', '2e2f6269746d61702f48646b534b59253032642e424d50000000000000000000'),
    (0x88A20, '2e2e2f48646b77696e2f6269746d61702f48646b43485264302e424d5000', '2e2f6269746d61702f48646b43485264302e424d50000000000000000000'),
    (0x88A44, '2e2e2f48646b77696e2f6269746d61702f48646b43485263302e424d5000', '2e2f6269746d61702f48646b43485263302e424d50000000000000000000'),
    (0x88A68, '2e2e2f48646b77696e2f6269746d61702f48646b43485262302e424d5000', '2e2f6269746d61702f48646b43485262302e424d50000000000000000000'),
    (0x88A8C, '2e2e2f48646b77696e2f6269746d61702f48646b43485261302e424d5000', '2e2f6269746d61702f48646b43485261302e424d50000000000000000000'),
    (0x88AB0, '2e2e2f48646b77696e2f6269746d61702f48646b45464630302e424d5000', '2e2f6269746d61702f48646b45464630302e424d50000000000000000000'),
    (0x88AD4, '2e2e2f48646b77696e2f6269746d61702f48646b4d415062302e424d5000', '2e2f6269746d61702f48646b4d415062302e424d50000000000000000000'),
    (0x88AF8, '2e2e2f48646b77696e2f6269746d61702f48646b4d415061302e424d5000', '2e2f6269746d61702f48646b4d415061302e424d50000000000000000000'),
    (0x88B1C, '2e2e2f48646b77696e2f6269746d61702f48646b4d504530302e424d5000', '2e2f6269746d61702f48646b4d504530302e424d50000000000000000000'),
    (0x88B40, '2e2e2f48646b77696e2f6269746d61702f48646b53595330302e424d5000', '2e2f6269746d61702f48646b53595330302e424d50000000000000000000'),
    (0x88B64, '2e2e2f48646b77696e2f6269746d61702f48646b434f4e30302e424d5000', '2e2f6269746d61702f48646b434f4e30302e424d50000000000000000000'),
    (0x88B9C, '2e2e2f48646b77696e2f6269746d61702f48646b41534b2e424d5000', '2e2f6269746d61702f48646b41534b2e424d50000000000000000000'),
    (0x88BC0, '2e2e2f48646b77696e2f6269746d61702f48646b4f5055532e424d5000', '2e2f6269746d61702f48646b4f5055532e424d50000000000000000000'),
    (0x88BE4, '2e2e2f48646b77696e2f6269746d61702f48646b585349562e424d5000', '2e2f6269746d61702f48646b585349562e424d50000000000000000000'),
    (0x88C08, '2e2e2f48646b77696e2f6269746d61702f48646b5449544c452e424d5000', '2e2f6269746d61702f48646b5449544c452e424d50000000000000000000'),
    (0xA5220, '2e2e2f68646b77696e2f7761762f386269742f25732e77617600', '2e2f7761762f386269742f25732e776176000000000000000000'),
    (0xA5240, '2e2e2f68646b77696e2f7761762f25732e77617600', '2e2f7761762f25732e776176000000000000000000')
]

def main():
    exe = pathlib.Path(sys.argv[1]); bak = exe.with_name(exe.name + '.bak')
    if '--revert' in sys.argv:
        if bak.exists(): shutil.copy2(bak, exe); print('restored from', bak)
        else: print('no backup found')
        return
    d = bytearray(exe.read_bytes())
    print('sha256', hashlib.sha256(d).hexdigest())
    if len(d) != SIZE: sys.exit(f'unexpected size {len(d)}; only retail v1.0.0.1 supported')
    for i, b in enumerate(SIG):
        if i != WILD and d[SIG_OFF + i] != b: sys.exit(f'signature mismatch at {SIG_OFF+i:#x}; unchanged')
    changes = []
    if d[PATCH_OFF] == STOCK: changes.append((PATCH_OFF, bytes([PATCHED]), 'NT check 75 -> EB'))
    elif d[PATCH_OFF] != PATCHED: sys.exit(f'unexpected byte {d[PATCH_OFF]:#x} at {PATCH_OFF:#x}; unchanged')
    for off, old, new in PATHFIX:
        old, new = bytes.fromhex(old), bytes.fromhex(new)
        cur = bytes(d[off:off+len(old)])
        if cur == new: continue
        if cur != old: sys.exit(f'path string at {off:#x} matches neither original nor fixed bytes; unchanged')
        changes.append((off, new, f'path string at {off:#x}'))
    if not changes: print('already fully patched'); return
    if not bak.exists(): shutil.copy2(exe, bak); print('backup', bak)
    for off, new, what in changes: d[off:off+len(new)] = new
    exe.write_bytes(d)
    n_path = sum(1 for c in changes if c[2].startswith('path'))
    if any(c[2].startswith('NT') for c in changes): print(f'patched {PATCH_OFF:#x}: 75 -> EB')
    if n_path: print(f"rewrote {n_path} asset-path strings '../Hdkwin/' -> './'")
    h = hashlib.sha256(d).hexdigest()
    print('patched sha256', h, '(matches known-good build)' if h == KNOWN_GOOD else '')

if __name__ == '__main__':
    main()
