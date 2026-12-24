#!/usr/bin/env bash
# 요구사항 1, 2: 방화벽 허용 규칙을 먼저 넣고 SSH 포트를 바꾼다.
# 실행 전: docs/worklog.md의 되돌리기 절차를 먼저 적고, 지금 접속한 창은 닫지 않는다.
set -euo pipefail
# shellcheck source=scripts/config.sh
. "$(dirname "$0")/config.sh"
need_root
command -v ufw >/dev/null || die "ufw가 없습니다: sudo apt install ufw"
[ -x /usr/sbin/sshd ] || die "sshd가 없습니다: sudo apt install openssh-server"

echo "SSH 포트를 $SSH_PORT 로 바꾸고 방화벽을 켭니다. 콘솔이나 docker exec로 다시 들어올 방법이 있어야 합니다."
read -rp "복구 방법을 확보했고 되돌리기 절차를 적어 두었습니까? (yes 입력): " answer
[ "$answer" = yes ] || die "중단했습니다. 아무것도 바꾸지 않았습니다."

step "설정 백업"
backup=/root/agent-backup-$(date +%Y%m%d-%H%M%S)
mkdir -m 700 "$backup"
cp -a /etc/ssh/sshd_config /etc/ssh/sshd_config.d "$backup"/ 2>/dev/null || cp -a /etc/ssh/sshd_config "$backup"/
ufw status numbered > "$backup/ufw-before.txt"
echo "백업 위치: $backup"

step "허용 규칙을 방화벽보다 먼저 추가"
ufw allow "$SSH_PORT/tcp"
ufw allow "$APP_PORT/tcp"

step "SSH 설정"
# Port는 여러 줄이면 모두 열리므로, 다른 곳에 적힌 Port가 있으면 사람이 먼저 정리한다
if grep -rhiE '^[[:space:]]*Port[[:space:]]' /etc/ssh/sshd_config /etc/ssh/sshd_config.d/ 2>/dev/null | grep -vqE "[[:space:]]$SSH_PORT\$"; then
    die "다른 Port 설정이 있습니다. grep -rn '^Port' /etc/ssh 로 찾아 주석 처리한 뒤 다시 실행하세요."
fi
grep -qE '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config.d/' /etc/ssh/sshd_config \
    || die "sshd_config가 sshd_config.d를 읽지 않습니다. sshd_config에 직접 Port와 PermitRootLogin을 적으세요."
printf 'Port %s\nPermitRootLogin no\n' "$SSH_PORT" > "$SSHD_DROPIN"
mkdir -p /run/sshd
if ! sshd -t; then
    rm -f "$SSHD_DROPIN"
    die "문법 검사에 실패해 새 설정을 지웠습니다. SSH는 바뀌지 않았습니다."
fi

step "SSH 다시 시작"
if [ -d /run/systemd/system ]; then
    # Ubuntu 22.10 이후에는 ssh.socket이 포트를 정한다. 설정을 다시 읽게 해야 바뀐다
    systemctl daemon-reload
    if systemctl is-active --quiet ssh.socket; then systemctl restart ssh.socket; fi
    systemctl restart ssh
elif [ -s /run/sshd.pid ]; then
    kill -HUP "$(cat /run/sshd.pid)"
else
    /usr/sbin/sshd
fi

step "방화벽 켜기"
ufw default deny incoming
ufw default allow outgoing
ufw --force enable
ufw status verbose
echo
echo "허용 규칙이 두 포트뿐인지 확인하세요. 예전 규칙이 남아 있으면 sudo ufw status numbered 로 번호를 보고 sudo ufw delete <번호> 로 지웁니다."
echo "지금 창을 닫지 말고 새 창에서 접속을 확인하세요: ssh -p $SSH_PORT <계정>@<서버>"
