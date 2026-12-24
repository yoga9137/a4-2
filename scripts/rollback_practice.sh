#!/usr/bin/env bash
# 보너스: 방화벽 규칙과 agent-test의 ACL을 되돌렸다가 다시 적용한다. SSH 포트는 건드리지 않는다.
# 20022 규칙이 잠시 사라지므로 사용 중인 접속은 유지되지만 새 접속은 막힌다. 콘솔을 확보하고 실행한다.
set -euo pipefail
# shellcheck source=scripts/config.sh
. "$(dirname "$0")/config.sh"
need_root
run() { printf '\n$ %s\n' "$*"; "$@"; }
restore() {
    ufw allow "$SSH_PORT/tcp" >/dev/null; ufw allow "$APP_PORT/tcp" >/dev/null
    setfacl -m u:agent-test:r-x "$UPLOAD_DIR"; setfacl -d -m u:agent-test:r-x "$UPLOAD_DIR"
}
trap restore EXIT  # 중간에 멈춰도 허용 규칙은 반드시 복구한다

echo "##### 되돌리기"
run ufw delete allow "$SSH_PORT/tcp"
run ufw delete allow "$APP_PORT/tcp"
run setfacl -x u:agent-test "$UPLOAD_DIR"
run setfacl -d -x u:agent-test "$UPLOAD_DIR"
run ufw status
run getfacl -p "$UPLOAD_DIR"
echo; echo "##### 다시 적용"
run ufw allow "$SSH_PORT/tcp"
run ufw allow "$APP_PORT/tcp"
run setfacl -m u:agent-test:r-x "$UPLOAD_DIR"
run setfacl -d -m u:agent-test:r-x "$UPLOAD_DIR"
run ufw status
run getfacl -p "$UPLOAD_DIR"
