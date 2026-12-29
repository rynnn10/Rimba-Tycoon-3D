"""Buang animasi .glb yang namanya tidak muncul di kode .gd. Jalankan dari folder godot/ sesudah menambah model: python alat/pangkas_anim.py"""
import glob, io, json, struct, re

# ponytail: nama animasi dicocokkan dengan teks berkutip di .gd; nama yang dirakit saat jalan ("Walk" + "_A") tidak terdeteksi
kata = set()
for f in glob.glob('*.gd') + glob.glob('alat/*.gd'):
    kata |= set(re.findall(r'"([^"\n]*)"', io.open(f, encoding='utf-8').read()))

total = [0, 0]
for f in sorted(glob.glob('assets/models/*.glb')):
    b = open(f, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    lama = j.get('animations', [])
    baru = [a for a in lama if a.get('name') in kata]
    if len(baru) == len(lama) or not baru:
        continue
    bin_ = b[28 + n:]
    j['animations'] = baru
    ref = []  # (wadah, kunci) yang menunjuk accessor
    for m in j.get('meshes', []):
        for p in m['primitives']:
            ref += [(p['attributes'], k) for k in p['attributes']]
            ref += [(p, 'indices')] if 'indices' in p else []
            ref += [(t, k) for t in p.get('targets', []) for k in t]
    ref += [(s, 'inverseBindMatrices') for s in j.get('skins', []) if 'inverseBindMatrices' in s]
    ref += [(s, k) for a in baru for s in a['samplers'] for k in ('input', 'output')]
    pakai = sorted({w[k] for w, k in ref})
    peta = {old: i for i, old in enumerate(pakai)}
    for w, k in ref:
        w[k] = peta[w[k]]
    j['accessors'] = [j['accessors'][i] for i in pakai]

    lihat = [(a, 'bufferView') for a in j['accessors'] if 'bufferView' in a]
    lihat += [(a['sparse'][s], 'bufferView') for a in j['accessors'] if 'sparse' in a for s in ('indices', 'values')]
    lihat += [(i, 'bufferView') for i in j.get('images', []) if 'bufferView' in i]
    pakai = sorted({w[k] for w, k in lihat})
    peta = {old: i for i, old in enumerate(pakai)}
    for w, k in lihat:
        w[k] = peta[w[k]]
    isi, views = bytearray(), []
    for i in pakai:
        v = dict(j['bufferViews'][i])
        data = bin_[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]
        isi += b'\0' * (-len(isi) % 4)
        v['byteOffset'] = len(isi)
        isi += data
        views.append(v)
    isi += b'\0' * (-len(isi) % 4)
    j['bufferViews'] = views
    j['buffers'] = [{'byteLength': len(isi)}]
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    out = struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(isi)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(isi), 0x004E4942) + isi
    open(f, 'wb').write(out)
    total[0] += len(b)
    total[1] += len(out)
    print(f, len(lama), '->', len(baru), 'animasi,', len(b) // 1024, '->', len(out) // 1024, 'KB')
print('total', total[0] // 1048576, '->', total[1] // 1048576, 'MB')
