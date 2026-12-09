#!/usr/bin/env python3
"""Generate a deterministic C code base so every runner compiles identical input."""
import pathlib
import sys

out = pathlib.Path(sys.argv[1])
files = int(sys.argv[2])
funcs = int(sys.argv[3])
out.mkdir(parents=True, exist_ok=True)

for f in range(files):
    lines = ["#include <stdint.h>", "#include <math.h>", ""]
    for i in range(funcs):
        lines += [
            f"uint64_t f_{f}_{i}(uint64_t x, double y) {{",
            f"    uint64_t acc = x ^ {(f * 7919 + i * 104729) & 0xFFFFFFFF};",
            f"    for (int k = 0; k < {8 + i % 5}; k++) {{",
            f"        acc = acc * 6364136223846793005ULL + {i * 2 + 1};",
            "        acc ^= acc >> 29;",
            "        y = sqrt(y + (double)(acc & 0xFF)) * 1.0001;",
            "    }",
            "    return acc + (uint64_t)y;",
            "}",
            "",
        ]
    (out / f"unit_{f}.c").write_text("\n".join(lines))

calls = "\n".join(
    f"    t += f_{f}_{i}(t, 1.5);" for f in range(files) for i in range(0, funcs, 25)
)
decls = "\n".join(
    f"uint64_t f_{f}_{i}(uint64_t, double);" for f in range(files) for i in range(0, funcs, 25)
)
(out / "main.c").write_text(
    f"#include <stdio.h>\n#include <stdint.h>\n{decls}\n"
    f"int main(void) {{\n    uint64_t t = 1;\n{calls}\n    printf(\"%llu\\n\", (unsigned long long)t);\n    return 0;\n}}\n"
)
