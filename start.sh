#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${PORT:-3000}"
OUTPUT_DIR="$PROJECT_DIR/dist"
METADATA_DIR="/home/runner/work/_temp/omgithub-web"

[[ "$PORT" =~ ^[0-9]+$ ]] && (( PORT > 0 && PORT < 65536 )) || { echo "PORT must be between 1 and 65535." >&2; exit 1; }

cd "$PROJECT_DIR"

if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
    /usr/bin/time -p npm ci --no-audit --no-fund
  else
    /usr/bin/time -p npm install --no-audit --no-fund
  fi

  HAS_BUILD="$(/usr/bin/time -p node -e 'const p=require(process.argv[1]); process.stdout.write(p.scripts?.build ? "yes" : "no")' "$PROJECT_DIR/package.json")"
  if [[ "$HAS_BUILD" == yes ]]; then
    /usr/bin/time -p npm run build
    [[ -f "$OUTPUT_DIR/index.html" ]] || { echo "Build did not create $OUTPUT_DIR/index.html." >&2; exit 1; }
  elif [[ -f "$PROJECT_DIR/index.html" ]]; then
    OUTPUT_DIR="$PROJECT_DIR"
  else
    echo "package.json has no build script and no root index.html." >&2
    exit 1
  fi
elif [[ -f "$PROJECT_DIR/index.html" ]]; then
  OUTPUT_DIR="$PROJECT_DIR"
else
  # This checkout has no application source. Keep a small, honest static page
  # available so the preview is diagnosable instead of failing before serving.
  /usr/bin/time -p mkdir -p "$OUTPUT_DIR"
  /usr/bin/time -p node -e 'const fs=require("node:fs"); const p=process.argv[1]; fs.writeFileSync(p, `<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>PlayGround</title><style>*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:radial-gradient(ellipse at 50% 20%,#2b254f,#11101d 70%);color:#fff;font:16px system-ui,sans-serif}.card{width:min(90vw,620px);padding:clamp(28px,6vw,56px);border:1px solid #ffffff24;border-radius:28px;background:#ffffff0b;box-shadow:0 24px 80px #0006}h1{margin:0 0 12px;font-size:clamp(32px,7vw,56px);letter-spacing:-.04em}p{color:#c9c4dc;line-height:1.65}.tag{color:#c4a8ff;font-size:12px;font-weight:700;letter-spacing:.16em;text-transform:uppercase}</style><main class="card"><div class="tag">Vista previa</div><h1>PlayGround</h1><p>El servidor está listo, pero este proyecto todavía no contiene archivos de la aplicación (por ejemplo, <code>index.html</code> o un proyecto npm con un script de compilación).</p></main></html>`)' "$OUTPUT_DIR/index.html"
fi

[[ "$OUTPUT_DIR" == "$PROJECT_DIR" || "$OUTPUT_DIR" == "$PROJECT_DIR"/* ]] || { echo "Static output must stay inside PROJECT_DIR." >&2; exit 1; }
[[ -f "$OUTPUT_DIR/index.html" ]] || { echo "Static output is missing index.html: $OUTPUT_DIR" >&2; exit 1; }

/usr/bin/time -p mkdir -p "$METADATA_DIR"
/usr/bin/time -p node -e 'const fs=require("node:fs"); fs.writeFileSync(process.argv[1], JSON.stringify({project:process.argv[2],directory:process.argv[3]}))' "$METADATA_DIR/deployment-output.json" "$PROJECT_DIR" "$OUTPUT_DIR"

cd "$OUTPUT_DIR"
echo "Serving $OUTPUT_DIR on 0.0.0.0:$PORT"
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$OUTPUT_DIR"
