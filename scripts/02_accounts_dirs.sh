#!/usr/bin/env bash
# 요구사항 3, 4, 5: 계정·그룹, 디렉토리 권한, 환경 변수, 키 파일.
# 여러 번 실행해도 결과가 같다.
set -euo pipefail
# shellcheck source=scripts/config.sh
. "$(dirname "$0")/config.sh"
need_root
command -v setfacl >/dev/null || die "acl이 없습니다: sudo apt install acl"

step "그룹과 계정"
for group in "$COMMON_GROUP" "$CORE_GROUP"; do
    getent group "$group" >/dev/null || groupadd "$group"
done
for account in agent-admin agent-dev agent-test; do
    id "$account" >/dev/null 2>&1 || useradd --create-home --shell /bin/bash "$account"
done
usermod -aG "$COMMON_GROUP,$CORE_GROUP" agent-admin
usermod -aG "$COMMON_GROUP,$CORE_GROUP" agent-dev
usermod -aG "$COMMON_GROUP" agent-test
if id -nG agent-test | tr ' ' '\n' | grep -qx "$CORE_GROUP"; then
    die "agent-test가 $CORE_GROUP 에 들어 있습니다: sudo gpasswd -d agent-test $CORE_GROUP"
fi

step "디렉토리"
# 홈(0750)은 그대로 두고 공용 그룹에 '통과(x)'만 준다. 목록 보기(r)는 주지 않는다
setfacl -m "g:$COMMON_GROUP:--x" /home/agent-admin
# 맨 앞의 2(setgid): 안에 만든 파일이 디렉토리의 그룹을 물려받는다
install -d -o agent-admin -g "$COMMON_GROUP" -m 0750 "$AGENT_HOME"
install -d -o agent-admin -g "$COMMON_GROUP" -m 2770 "$UPLOAD_DIR"
install -d -o agent-admin -g "$CORE_GROUP" -m 2770 "$KEY_DIR" "$LOG_DIR"

step "agent-test만 읽기로 제한"
# 기본 ACL(-d)이 있어야 나중에 생기는 파일에도 같은 규칙이 이어진다
setfacl -m u:agent-test:r-x "$UPLOAD_DIR"
setfacl -d -m "u::rwx,g::rwx,u:agent-test:r-x,m::rwx,o::---" "$UPLOAD_DIR"

step "환경 변수 4종"
cat > "$ENV_FILE" <<EOF
export AGENT_HOME=$AGENT_HOME
export AGENT_PORT=$APP_PORT
export AGENT_UPLOAD_DIR=$UPLOAD_DIR
export AGENT_KEY_PATH=$KEY_DIR
EOF
chmod 644 "$ENV_FILE"

step "키 파일"
if [ ! -s "$KEY_DIR/secret.key" ]; then
    # 화면과 명령 기록에 남지 않도록 입력을 받아 넣는다
    read -rsp "미션에 적힌 실습용 키 한 줄을 입력하세요(화면에 보이지 않음): " key; echo
    [ -n "$key" ] || die "키가 비어 있습니다."
    (umask 077; printf '%s\n' "$key" > "$KEY_DIR/secret.key")
fi
chown "agent-admin:$CORE_GROUP" "$KEY_DIR/secret.key"
chmod 640 "$KEY_DIR/secret.key"

step "agent-admin의 sudo 규칙 한 줄"
rule=$(mktemp); trap 'rm -f "$rule"' EXIT
echo "agent-admin ALL=(root) NOPASSWD: /usr/sbin/ufw status" > "$rule"
visudo -cf "$rule"  # 문법이 틀린 파일을 설치하면 sudo 전체가 막힌다
install -o root -g root -m 0440 "$rule" "$SUDOERS_FILE"
echo "완료. 새 셸을 열어 env | grep AGENT_ 로 확인하세요."
