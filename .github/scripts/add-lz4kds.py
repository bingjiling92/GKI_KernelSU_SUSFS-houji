#!/usr/bin/env python3
import os, sys

p = "crypto/lz4kd.c"
s = open(p).read()
if "alg_lz4kds" in s:
    print("[=] lz4kds already present")
    sys.exit(0)

a = s.index("static struct crypto_alg alg_lz4kd = {")
b = s.index("};", a) + 2
blk = s[a:b]
blk = blk.replace("alg_lz4kd", "alg_lz4kds")
blk = blk.replace('"lz4kd-generic"', '"lz4kds-generic"')
blk = blk.replace('"lz4kd"', '"lz4kds"')
s = s[:b] + "\n\n" + blk + s[b:]

old_init = "\treturn crypto_register_alg(&alg_lz4kd);"
new_init = ("\tint ret;\n"
            "\n"
            "\tret = crypto_register_alg(&alg_lz4kd);\n"
            "\tif (ret)\n"
            "\t\treturn ret;\n"
            "\n"
            "\tret = crypto_register_alg(&alg_lz4kds);\n"
            "\tif (ret)\n"
            "\t\tcrypto_unregister_alg(&alg_lz4kd);\n"
            "\n"
            "\treturn ret;")
if old_init not in s:
    print("[!] init pattern not found")
    sys.exit(1)
s = s.replace(old_init, new_init, 1)

old_exit = "\tcrypto_unregister_alg(&alg_lz4kd);"
new_exit = "\tcrypto_unregister_alg(&alg_lz4kds);\n\tcrypto_unregister_alg(&alg_lz4kd);"
s = s.replace(old_exit, new_exit, 1)

s = s.replace('MODULE_ALIAS_CRYPTO("lz4kd");',
              'MODULE_ALIAS_CRYPTO("lz4kd");\nMODULE_ALIAS_CRYPTO("lz4kds");')

open(p, "w").write(s)
print("[+] lz4kds alias registered in crypto/lz4kd.c")
