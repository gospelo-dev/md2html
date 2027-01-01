#!/usr/bin/env bash
# このリポジトリのテスト。手元の repo-harness pr-gate が実行する。
# どこから呼んでも、作業ツリーのルートに移動してから動く。
if [ -z "${BASH_VERSINFO:-}" ] || (( BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 4) )); then
  echo "bash 4.4 以上が必要です（現在: ${BASH_VERSION:-不明}）。macOS では brew install bash" >&2
  exit 1
fi
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

mapfile -t sh_files < <(git ls-files '*.sh')
if (( ${#sh_files[@]} > 0 )); then
  command -v shellcheck >/dev/null || { echo "shellcheck が必要です。" >&2; exit 1; }
  echo "== shellcheck (${#sh_files[@]} files)"
  shellcheck "${sh_files[@]}"
fi

# 残っている Python（kumihan と extract_markdown.py）のテスト。
# Python とライブラリの版は .github/workflows/ci.yml と揃える（golden の SVG が生成時の版に依存する）。
# --exclude-newer: 版を書いていない依存（pytest など）も、この日付より新しいものは入れない
command -v uv >/dev/null || { echo "uv が必要です（https://docs.astral.sh/uv/）。" >&2; exit 1; }
echo "== pytest"
uv run --no-project --python 3.14.9 --exclude-newer 2026-12-20T00:00:00Z \
  --with pytest --with brotli \
  --with fonttools==4.65.0 --with uharfbuzz==0.56.2 --with budoux==0.9.2 --with resvg-py \
  pytest tests/kumihan tests/test_extract_markdown.py -q

# TypeScript の本体。npm test はビルドしてから、ブラウザを使うテストも含めて実行する。
# ブラウザ（chrome-headless-shell）は先に node scripts/md2html.mjs setup で入れておく
skill=skills/claude/gospelo-md2html
echo "== npm ($skill)"
(cd "$skill" && npm ci && npm test)

echo "== コミット済みの md2html.mjs がソースと一致するか"
git diff --exit-code -- "$skill/scripts/md2html.mjs"
