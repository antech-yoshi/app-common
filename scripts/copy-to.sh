#!/bin/bash
# 共通部品を、アプリのリポジトリへ写す。
#
#   ./scripts/copy-to.sh <アプリのフォルダー>…     例：./scripts/copy-to.sh ../inputhub ../makkura
#
# 写すもの：
#   Sources/AppCommon/*.swift                      → <アプリ>/Sources/AppCommon/（前にあったものは消してから写す）
#   scripts/app-version.sh・release.sh・install-release.sh → <アプリ>/scripts/
# アプリごとの名前（表示名・zip の名前など）は、そのアプリの scripts/app.env に書く（ここからは写さない）。
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
[ $# -ge 1 ] || { sed -n '2,10p' "$0"; exit 1; }
for target in "$@"; do
  target="$(cd "$target" && pwd)"
  [ -f "$target/scripts/app.env" ] || { echo "$target/scripts/app.env がありません（先に作ってください）"; exit 1; }
  rm -rf "$target/Sources/AppCommon"
  mkdir -p "$target/Sources/AppCommon"
  cp "$HERE"/Sources/AppCommon/*.swift "$target/Sources/AppCommon/"
  cp "$HERE/scripts/app-version.sh" "$HERE/scripts/release.sh" "$HERE/scripts/install-release.sh" "$target/scripts/"
  chmod +x "$target/scripts/release.sh" "$target/scripts/install-release.sh"
  echo "写しました：$target"
done
