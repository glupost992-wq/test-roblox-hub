import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const ROOT = path.dirname(fileURLToPath(import.meta.url));
const MANIFEST_PATH = path.join(ROOT, "modules", "manifest.json");

function validateLuau(src) {
  const lines = src.split("\n");
  let i = 0;
  let line = 1;
  const tokens = [];
  const n = src.length;
  const isAlpha = (c) => /[A-Za-z_]/.test(c);
  const isAlnum = (c) => /[A-Za-z0-9_]/.test(c);
  const isDigit = (c) => /[0-9]/.test(c);

  function readLongBracket() {
    if (src[i] !== "[") return -1;
    let j = i + 1;
    while (src[j] === "=") j++;
    if (src[j] === "[") return j - i - 1;
    return -1;
  }

  while (i < n) {
    const c = src[i];
    if (c === "\n") {
      line++;
      i++;
      continue;
    }
    if (/\s/.test(c)) {
      i++;
      continue;
    }
    if (c === "-" && src[i + 1] === "-") {
      i += 2;
      const eq = readLongBracket();
      if (eq >= 0) {
        i += 2 + eq;
        const close = "]" + "=".repeat(eq) + "]";
        while (i < n && src.slice(i, i + close.length) !== close) {
          if (src[i] === "\n") line++;
          i++;
        }
        i += close.length;
      } else {
        while (i < n && src[i] !== "\n") i++;
      }
      continue;
    }
    const eq = readLongBracket();
    if (eq >= 0) {
      const startLine = line;
      i += 2 + eq;
      const close = "]" + "=".repeat(eq) + "]";
      while (i < n && src.slice(i, i + close.length) !== close) {
        if (src[i] === "\n") line++;
        i++;
      }
      i += close.length;
      tokens.push({ t: "str", v: "[[...]]", line: startLine });
      continue;
    }
    if (c === '"' || c === "'") {
      const q = c;
      const startLine = line;
      i++;
      let val = "";
      while (i < n && src[i] !== q) {
        if (src[i] === "\\") {
          val += src[i] + (src[i + 1] || "");
          if (src[i + 1] === "\n") line++;
          i += 2;
          continue;
        }
        if (src[i] === "\n") {
          tokens.push({ t: "err", v: "unterminated string", line: startLine });
          break;
        }
        val += src[i];
        i++;
      }
      i++;
      tokens.push({ t: "str", v: val, line: startLine });
      continue;
    }
    if (c === "`") {
      const startLine = line;
      i++;
      while (i < n && src[i] !== "`") {
        if (src[i] === "\\") {
          i += 2;
          continue;
        }
        if (src[i] === "\n") line++;
        i++;
      }
      i++;
      tokens.push({ t: "str", v: "`...`", line: startLine });
      continue;
    }
    if (isDigit(c) || (c === "." && isDigit(src[i + 1] || ""))) {
      let j = i;
      while (j < n && /[0-9A-Fa-fxX_.]/.test(src[j])) {
        if ((src[j] === "e" || src[j] === "E") && (src[j + 1] === "+" || src[j + 1] === "-")) j++;
        j++;
      }
      tokens.push({ t: "num", v: src.slice(i, j), line });
      i = j;
      continue;
    }
    if (isAlpha(c)) {
      let j = i;
      while (j < n && isAlnum(src[j])) j++;
      tokens.push({ t: "id", v: src.slice(i, j), line });
      i = j;
      continue;
    }
    if (src.slice(i, i + 3) === "...") {
      tokens.push({ t: "op", v: "...", line });
      i += 3;
      continue;
    }
    const two = src.slice(i, i + 2);
    if (["==", "~=", "<=", ">=", "::", "..", "+=", "-=", "*=", "/=", "//", "%=", "^="].includes(two)) {
      tokens.push({ t: "op", v: two, line });
      i += 2;
      continue;
    }
    tokens.push({ t: "sym", v: c, line });
    i++;
  }

  const delim = [];
  const blocks = [];
  const errors = [];
  const fnScopes = [{ name: "<top>", line: 1, live: 0, maxLive: 0, depths: [0] }];
  const over200 = [];

  function addLocals(cnt, lno) {
    const f = fnScopes[fnScopes.length - 1];
    f.live += cnt;
    if (f.live > f.maxLive) f.maxLive = f.live;
    if (f.live > 200) over200.push({ fn: f.name, fnLine: f.line, line: lno, live: f.live });
  }
  function pushBlockScope() {
    const f = fnScopes[fnScopes.length - 1];
    f.depths.push(f.live);
  }
  function popBlockScope() {
    const f = fnScopes[fnScopes.length - 1];
    if (f.depths.length > 1) f.live = f.depths.pop();
  }

  for (let k = 0; k < tokens.length; k++) {
    const tk = tokens[k];
    const prev = tokens[k - 1];
    const next = tokens[k + 1];
    if (tk.t === "err") {
      errors.push(`${tk.v} at ${tk.line}`);
      continue;
    }
    if (tk.t === "sym") {
      if ("({[".includes(tk.v)) delim.push(tk);
      else if (")}]".includes(tk.v)) {
        const top = delim.pop();
        const map = { ")": "(", "}": "{", "]": "[" };
        if (!top || top.v !== map[tk.v]) errors.push(`Mismatch ${tk.v} at ${tk.line}`);
      }
      continue;
    }
    if (tk.t !== "id") continue;
    const v = tk.v;
    if (prev && (prev.v === "." || prev.v === ":")) continue;

    if (v === "function") {
      let fname = `anon@${tk.line}`;
      if (next && next.t === "id") fname = `${next.v}@${tk.line}`;
      else if (prev && prev.v === "=" && tokens[k - 2] && tokens[k - 2].t === "id") fname = `${tokens[k - 2].v}@${tk.line}`;
      let p = k + 1;
      while (p < tokens.length && tokens[p].v !== "(") p++;
      let pcnt = 0;
      if (tokens[p] && tokens[p].v === "(") {
        let q = p + 1;
        while (q < tokens.length && tokens[q].v !== ")") {
          if (tokens[q].t === "id" && tokens[q + 1]?.v !== ":" && tokens[q - 1]?.v !== ":") pcnt++;
          q++;
        }
      }
      blocks.push({ kind: "function", line: tk.line });
      fnScopes.push({ name: fname, line: tk.line, live: pcnt, maxLive: pcnt, depths: [pcnt] });
    } else if (v === "if") {
      const isExpr = prev && ["=", "(", "[", "{", ",", "return", "+", "-", "*", "/", "..", "and", "or", "not", "==", "~=", "<", ">", "<=", ">="].includes(prev.v);
      if (!isExpr) {
        blocks.push({ kind: "if", line: tk.line });
        pushBlockScope();
      }
    } else if (v === "do") {
      const top = blocks[blocks.length - 1];
      if (!top || (top.kind !== "for" && top.kind !== "while")) {
        blocks.push({ kind: "do", line: tk.line });
        pushBlockScope();
      }
    } else if (v === "for" || v === "while") {
      blocks.push({ kind: v, line: tk.line });
      pushBlockScope();
      if (v === "for") {
        let q = k + 1;
        let vc = 0;
        while (q < tokens.length && tokens[q].v !== "do" && tokens[q].v !== "in" && tokens[q].v !== "=") {
          if (tokens[q].t === "id") vc++;
          q++;
        }
        addLocals(Math.max(1, vc) + 2, tk.line);
      }
    } else if (v === "repeat") {
      blocks.push({ kind: "repeat", line: tk.line });
      pushBlockScope();
    } else if (v === "until") {
      const top = blocks.pop();
      if (!top || top.kind !== "repeat") errors.push(`Unexpected until at ${tk.line}`);
      else popBlockScope();
    } else if (v === "else" || v === "elseif") {
      popBlockScope();
      pushBlockScope();
    } else if (v === "end") {
      const top = blocks.pop();
      if (!top) errors.push(`Unexpected end at ${tk.line}`);
      else if (top.kind === "function") fnScopes.pop();
      else popBlockScope();
    } else if (v === "local") {
      if (next && next.v === "function") {
        addLocals(1, tk.line);
      } else {
        let q = k + 1;
        let vc = 0;
        while (q < tokens.length && tokens[q].t === "id") {
          vc++;
          q++;
          if (tokens[q]?.v === ":") q += 2;
          if (tokens[q]?.v === ",") q++;
          else break;
        }
        addLocals(Math.max(1, vc), tk.line);
      }
    }
  }

  const rx = /(?:(?::\s*Add(?:Toggle|Slider|Dropdown|Input|Keybind|KeyPicker|ColorPicker)\s*\()|(?:\badd(?:Toggle|Slider|Dropdown|Input|KeyPicker|ColorPicker)\s*\(\s*[^,]+,))\s*["']([^"']+)["']/g;
  const uiMatches = [...src.matchAll(rx)].map((m) => m[1]);
  const keyCounts = {};
  for (const k of uiMatches) keyCounts[k] = (keyCounts[k] || 0) + 1;
  const dupKeys = Object.entries(keyCounts).filter(([, c]) => c > 1);
  const renderStepped = [...src.matchAll(/RenderStepped\s*:\s*Connect/g)].length;

  return {
    lines: lines.length,
    errorsCount: errors.length,
    errors: errors.slice(0, 10),
    delimRemaining: delim.length,
    blockRemaining: blocks.length,
    fnScopesRemaining: fnScopes.length,
    topMaxLive: fnScopes[0].maxLive,
    over200: over200.slice(0, 10),
    uiKeysTotal: uiMatches.length,
    uiKeysUnique: Object.keys(keyCounts).length,
    dupKeys,
    renderSteppedConnects: renderStepped,
  };
}

function minifyLuau(src) {
  const parts = [];
  let i = 0;
  let atLineStart = true;
  const n = src.length;

  function readLongBracket(pos) {
    if (src[pos] !== "[") return -1;
    let j = pos + 1;
    while (src[j] === "=") j++;
    if (src[j] === "[") return j - pos - 1;
    return -1;
  }

  function trimTrailingSpacesOnLine() {
    while (parts.length > 0) {
      const last = parts[parts.length - 1];
      if (last === " " || last === "\t") {
        parts.pop();
      } else {
        break;
      }
    }
  }

  while (i < n) {
    const c = src[i];
    if (c === "-" && src[i + 1] === "-") {
      i += 2;
      const eq = readLongBracket(i);
      if (eq >= 0) {
        i += 2 + eq;
        const close = "]" + "=".repeat(eq) + "]";
        const endIdx = src.indexOf(close, i);
        i = endIdx >= 0 ? endIdx + close.length : n;
      } else {
        while (i < n && src[i] !== "\n") i++;
      }
      continue;
    }

    if (c === "\n") {
      trimTrailingSpacesOnLine();
      if (parts.length > 0 && parts[parts.length - 1] !== "\n") {
        parts.push("\n");
      }
      atLineStart = true;
      i++;
      continue;
    }

    if (atLineStart && (c === " " || c === "\t" || c === "\r")) {
      i++;
      continue;
    }

    const eq = readLongBracket(i);
    if (eq >= 0) {
      const close = "]" + "=".repeat(eq) + "]";
      const endIdx = src.indexOf(close, i + 2 + eq);
      const sliceEnd = endIdx >= 0 ? endIdx + close.length : n;
      parts.push(src.slice(i, sliceEnd));
      atLineStart = false;
      i = sliceEnd;
      continue;
    }

    if (c === '"' || c === "'" || c === "`") {
      const q = c;
      let j = i + 1;
      while (j < n && src[j] !== q) {
        if (src[j] === "\\") {
          j += 2;
          continue;
        }
        if (q !== "`" && src[j] === "\n") break;
        j++;
      }
      if (j < n && src[j] === q) j++;
      parts.push(src.slice(i, j));
      atLineStart = false;
      i = j;
      continue;
    }

    if (c !== "\r") {
      parts.push(c);
      atLineStart = false;
    }
    i++;
  }

  trimTrailingSpacesOnLine();
  if (parts.length > 0 && parts[parts.length - 1] !== "\n") parts.push("\n");
  return parts.join("");
}

function build() {
  const args = process.argv.slice(2);
  const checkOnly = args.includes("--check");
  const verifyParity = args.includes("--parity");
  const doMinify = args.includes("--minify");

  const manifest = JSON.parse(fs.readFileSync(MANIFEST_PATH, "utf8"));
  const parts = manifest.modules.map((m) => {
    const full = path.join(ROOT, m.path);
    const text = fs.readFileSync(full, "utf8");
    return text.endsWith("\n") ? text.slice(0, -1) : text;
  });

  const bundled = parts.join("\n") + (manifest.trailingNewline ? "\n" : "");
  const outPath = path.join(ROOT, manifest.entryOutput || "glupost_hub.lua");
  const report = validateLuau(bundled);
  const ok =
    report.errorsCount === 0 &&
    report.delimRemaining === 0 &&
    report.blockRemaining === 0 &&
    report.fnScopesRemaining === 1 &&
    report.topMaxLive <= 200 &&
    report.over200.length === 0 &&
    report.dupKeys.length === 0;

  if (verifyParity) {
    const cur = fs.readFileSync(outPath);
    const builtBuf = Buffer.from(bundled, "utf8");
    const curSha = crypto.createHash("sha256").update(cur).digest("hex");
    const builtSha = crypto.createHash("sha256").update(builtBuf).digest("hex");
    if (curSha !== builtSha) {
      console.error("PARITY_MISMATCH", { curSha, builtSha });
      process.exit(1);
    }
    console.log("PARITY_OK", builtSha);
  }

  if (!checkOnly) {
    fs.writeFileSync(outPath, bundled, "utf8");
  }

  let minifyInfo;
  if (doMinify) {
    const minSrc = minifyLuau(bundled);
    const minReport = validateLuau(minSrc);
    const minOk =
      minReport.errorsCount === 0 &&
      minReport.delimRemaining === 0 &&
      minReport.blockRemaining === 0 &&
      minReport.fnScopesRemaining === 1 &&
      minReport.topMaxLive <= 200 &&
      minReport.over200.length === 0 &&
      minReport.dupKeys.length === 0;
    const minOutName = (manifest.entryOutput || "glupost_hub.lua").replace(/\.lua$/i, ".min.lua");
    if (!checkOnly && minOk) {
      fs.writeFileSync(path.join(ROOT, minOutName), minSrc, "utf8");
    }
    minifyInfo = {
      output: minOutName,
      ok: minOk,
      bytes: Buffer.byteLength(minSrc, "utf8"),
      savedBytes: Buffer.byteLength(bundled, "utf8") - Buffer.byteLength(minSrc, "utf8"),
    };
    if (!minOk) {
      console.error("MINIFY_VALIDATION_FAILED", minReport);
      process.exit(1);
    }
  }

  console.log(JSON.stringify({ modules: manifest.modules.length, output: manifest.entryOutput, checkOnly, ok, ...report, ...(minifyInfo ? { minify: minifyInfo } : {}) }, null, 2));
  if (!ok) process.exit(1);
}

build();
