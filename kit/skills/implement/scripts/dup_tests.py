"""Find Swift tests that differ only in literal values: candidates for one parameterized test.

Usage: python3 -I dup_tests.py FILE...   or   python3 -I dup_tests.py --all [DIR]
Prints one line per group: path:line  testA, testB, testC
Compares tests within the same file. Standard library only; reads files, changes nothing.
"""
import os
import re
import sys

FUNC = re.compile(r'\bfunc\s+(\w+)\s*\(')
STRING = re.compile(r'"""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"')
NUMBER = re.compile(r'(?<![\w.])-?\d[\d_]*(?:\.\d+)?(?:e-?\d+)?\b')
COMMENT = re.compile(r'//[^\n]*|/\*[\s\S]*?\*/')
SKIP_DIRS = {".git", ".build", "Pods", "DerivedData", "node_modules", "Carthage"}


def body_at(src, start):
    """Text between the first '{' at or after start and its matching '}', skipping strings."""
    i = src.find("{", start)
    if i < 0:
        return None
    depth, j, n = 0, i, len(src)
    while j < n:
        c = src[j]
        if c == '"':
            m = STRING.match(src, j)
            if m:
                j = m.end()
                continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return src[i + 1:j]
        j += 1
    return None


def normalize(body):
    body = COMMENT.sub("", body)
    body = STRING.sub("S", body)
    body = NUMBER.sub("N", body)
    body = re.sub(r"\b(true|false|nil)\b", "B", body)
    return re.sub(r"\s+", " ", body).strip()


def tests_in(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            src = f.read()
    except OSError:
        return []
    is_xctest = "XCTestCase" in src
    found = []
    for m in FUNC.finditer(src):
        name = m.group(1)
        # declaration header: attributes and modifiers since the previous brace
        header = src[max(src.rfind("}", 0, m.start()), src.rfind("{", 0, m.start())) + 1:m.start()]
        if not ("@Test" in header or (is_xctest and name.startswith("test"))):
            continue
        if "arguments:" in header:  # already parameterized
            continue
        body = body_at(src, m.end())
        if body is None:
            continue
        norm = normalize(body)
        if len(norm) < 20:  # trivial bodies say nothing
            continue
        found.append((src.count("\n", 0, m.start()) + 1, name, norm))
    return found


def groups(path):
    by_shape = {}
    for line, name, norm in tests_in(path):
        by_shape.setdefault(norm, []).append((line, name))
    return [g for g in by_shape.values() if len(g) >= 2]


def test_files(root):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fn in filenames:
            if fn.endswith(".swift") and ("Test" in fn or "Tests" in dirpath):
                yield os.path.join(dirpath, fn)


def main(argv):
    if argv[:1] == ["--all"]:
        files = sorted(test_files(argv[1] if len(argv) > 1 else "."))
    else:
        files = [a for a in argv if a.endswith(".swift")]
    total = 0
    for path in files:
        for g in groups(path):
            g.sort()
            total += len(g) - 1
            print(f"{os.path.relpath(path)}:{g[0][0]}  {', '.join(n for _, n in g)}")
    if argv[:1] == ["--all"] and total:
        print(f"{total} tests could fold into parameterized ones")


if __name__ == "__main__":
    main(sys.argv[1:])
