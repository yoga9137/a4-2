#!/usr/bin/env bash
# 요구사항 6: 제공된 애플리케이션을 agent-admin 계정으로 실행한다.
# 사용법: bash scripts/03_run_app.sh <압축을 푼 폴더>
set -euo pipefail
# shellcheck source=scripts/config.sh
. "$(dirname "$0")/config.sh"
[ $# -eq 1 ] || die "사용법: bash $0 <agent-app-linux-x86 등이 있는 폴더>"
case $(uname -m) in
    x86_64) binary=agent-app-linux-x86 ;;
    aarch64 | arm64) binary=agent-app-linux-arm64 ;;
    *) die "지원하지 않는 아키텍처: $(uname -m)" ;;
esac
[ -f "$1/$binary" ] || die "$1/$binary 가 없습니다. 미션 페이지에서 '서버문단속_제공자료.zip'을 받아 압축을 푸세요."
sudo install -o agent-admin -g "$CORE_GROUP" -m 0750 "$1/$binary" "$AGENT_HOME/$binary"
echo "앱이 이 창을 차지합니다. 다른 창에서 bash scripts/verify.sh 를 실행하고, 끝낼 때는 Ctrl+C를 누르세요."
exec sudo -u agent-admin env AGENT_HOME="$AGENT_HOME" AGENT_PORT="$APP_PORT" \
    AGENT_UPLOAD_DIR="$UPLOAD_DIR" AGENT_KEY_PATH="$KEY_DIR" "$AGENT_HOME/$binary"
