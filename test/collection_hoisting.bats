#!/usr/bin/env bats

# Static contract: BetMasApi serving modules must bind eXist collections once
# at module scope (`declare variable $ns:... := collection(...);`), never per
# request/iteration inside function bodies or util:eval strings.
#
# In eXist-db, re-evaluating collection($path) inside a function costs ~47 ms
# per lookup vs ~0.23 ms through a module-bound variable (BetMasWeb#342/#344).

setup() {
  REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
}

@test "no per-call collection() bindings in local/ or specifications/ modules" {
  run node -e '
    const fs = require("node:fs");
    const path = require("node:path");
    const root = process.argv[1];
    const dirs = ["local", "specifications"];
    const hits = [];

    for (const dir of dirs) {
      const fullDir = path.join(root, dir);
      for (const entry of fs.readdirSync(fullDir)) {
        if (!/\.(xq|xql|xqm|xquery)$/.test(entry)) continue;
        const file = path.join(dir, entry);
        const raw = fs.readFileSync(path.join(root, file), "utf8");
        // Replace XQuery comments with equal newline count so line numbers stay exact.
        const stripped = raw.replace(/\(:[\s\S]*?:\)/g, (m) => m.replace(/[^\n]/g, " "));
        const lines = stripped.split(/\r?\n/);
        lines.forEach((line, idx) => {
          const lineNo = idx + 1;
          if (/^\s*declare\s+variable\b/.test(line)) return;
          if (/^\s*declare\s+function\s+[A-Za-z0-9_-]+:collection\s*\(/.test(line)) return;
          if (/(^|[^:A-Za-z0-9_-])collection\s*\(/.test(line)) {
            hits.push(`${file}:${lineNo}: ${line.trim()}`);
          }
          if (/switch2:collection\s*\(/.test(line)) {
            hits.push(`${file}:${lineNo}: ${line.trim()}`);
          }
        });
      }
    }

    if (hits.length > 0) {
      console.error(hits.join("\n"));
      process.exit(1);
    }
  ' "$REPO_ROOT"

  if [ "$status" -ne 0 ]; then
    printf '%s\n' "$output" >&2
  fi
  [ "$status" -eq 0 ]
}
