"""Find call sites of imported APIs and references to strings/resource IDs in HDKWIN.EXE.
Usage: python3 -I xref.py EXE API [API...]   -> prints disassembly around each call
"""
import sys, pefile, capstone

exe = sys.argv[1]
names = set(sys.argv[2:])
pe = pefile.PE(exe)
base = pe.OPTIONAL_HEADER.ImageBase
text = next(s for s in pe.sections if s.Name.startswith(b'.text'))
code = text.get_data()
tva = base + text.VirtualAddress

iat = {}
for e in pe.DIRECTORY_ENTRY_IMPORT:
    for i in e.imports:
        nm = (i.name or b'#%d' % i.ordinal).decode()
        iat[i.address] = f"{e.dll.decode()}!{nm}"

md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_32)
md.detail = False
insns = list(md.disasm(code, tva))
idx = {ins.address: n for n, ins in enumerate(insns)}

def ann(ins):
    s = f"{ins.address:08x}  {ins.mnemonic:6} {ins.op_str}"
    for a, nm in iat.items():
        if f"0x{a:x}" in ins.op_str:
            s += f"   ; {nm}"
    return s

before = int(os.environ.get('B', 25)) if (os := __import__('os')) else 25
after = int(os.environ.get('A', 25))
for n, ins in enumerate(insns):
    hit = False
    for a, nm in iat.items():
        if nm.split('!')[1] in names and f"0x{a:x}" in ins.op_str:
            hit = True
    for x in names:
        if x.startswith('0x') and x in ins.op_str:
            hit = True
    if hit:
        print('=' * 70)
        for j in insns[max(0, n - before): n + after]:
            print(('>> ' if j is ins else '   ') + ann(j))
