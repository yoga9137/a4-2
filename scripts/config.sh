# shellcheck shell=bash disable=SC2034
# 여러 스크립트가 함께 쓰는 값. 계정·그룹 이름과 포트는 미션에서 정한 값이다.
SSH_PORT=20022
APP_PORT=15034
COMMON_GROUP=agent-common
CORE_GROUP=agent-core
AGENT_HOME=/home/agent-admin/agent-app
UPLOAD_DIR=$AGENT_HOME/upload_files
KEY_DIR=$AGENT_HOME/api_keys
LOG_DIR=/var/log/agent-app
SSHD_DROPIN=/etc/ssh/sshd_config.d/00-agent.conf
SUDOERS_FILE=/etc/sudoers.d/agent-admin-ufw
ENV_FILE=/etc/profile.d/agent-env.sh

die() { echo "[오류] $*" >&2; exit 1; }
step() { printf '\n== %s\n' "$*"; }
need_root() { [ "$(id -u)" -eq 0 ] || die "sudo로 실행하세요: sudo bash $0"; }
