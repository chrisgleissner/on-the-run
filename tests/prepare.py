"""Puts the zero page addresses of a build in front of a test: prepare.py <labels> <test.js> <out.js>"""
import json, re, sys
z = {m[2]: int(m[1], 16) for m in re.finditer(r'^al ([0-9a-f]+) \.(\w+)$', open(sys.argv[1]).read(), re.M)}
z = {k: v for k, v in z.items() if v < 256}
open(sys.argv[3], 'w').write('const ZP=' + json.dumps(z) + ';\n' + open(sys.argv[2]).read())
