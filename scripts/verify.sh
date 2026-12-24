#!/usr/bin/env bash
# 체크리스트의 확인 명령어를 실행해 '명령어 + 출력 원문'을 그대로 보여 준다.
# 앱을 실행한 상태에서 일반 계정으로 실행한다: bash scripts/verify.sh | tee /tmp/verify.txt
# 통과 여부는 출력을 읽고 직접 판단해 docs/worklog.md에 옮긴다.
set -uo pipefail
# shellcheck source=scripts/config.sh
. "$(dirname "$0")/config.sh"
[ "$(id -u)" -ne 0 ] || die "일반 계정으로 실행하세요. root로는 권한 거부를 확인할 수 없습니다."
if id -nG | tr ' ' '\n' | grep -qxE "$COMMON_GROUP|$CORE_GROUP"; then die "실습 계정은 역할 그룹에 속하지 않아야 합니다."; fi

show() { printf '\n$ %s\n' "$1"; bash -c "$1" 2>&1; local code=$?; [ $code -eq 0 ] || echo "(종료 코드 $code)"; }
title() { printf '\n##### %s\n' "$*"; }

title "1. SSH 포트와 root 원격 로그인"
show "ss -tlnH | grep $SSH_PORT"
show "sudo sshd -T | grep -E '^port|^permitrootlogin'"
title "2. 방화벽"
show "sudo ufw status verbose"
title "3. 계정과 그룹"
for account in agent-admin agent-dev agent-test; do show "id $account"; done
show "sudo visudo -cf $SUDOERS_FILE"
show "sudo -u agent-admin sudo -n ufw status"
title "4. 공용 디렉토리: 핵심 그룹은 쓰기, 테스터는 읽기만"
show "sudo ls -ld $UPLOAD_DIR $KEY_DIR $LOG_DIR"
show "sudo getfacl -p $UPLOAD_DIR"
show "sudo -u agent-dev sh -c 'umask 022; echo hello > $UPLOAD_DIR/from-dev.txt'"
show "sudo -u agent-test cat $UPLOAD_DIR/from-dev.txt"
show "sudo -u agent-test touch $UPLOAD_DIR/from-test.txt"
title "4. 보안 디렉토리: 테스터 접근 거부 (Permission denied가 정상)"
show "sudo -u agent-test ls $KEY_DIR"
show "sudo -u agent-test cat $KEY_DIR/secret.key"
show "sudo -u agent-test ls $LOG_DIR"
title "5. 환경 변수와 키 파일 (키 값은 출력하지 않음)"
show "env -i bash -lc 'env | grep AGENT_'"
show "sudo ls -l $KEY_DIR/secret.key"
title "6. 애플리케이션"
show "ps -u agent-admin -o pid,ppid,user,args"
show "ss -tlnH | grep $APP_PORT"
sudo rm -f "$UPLOAD_DIR/from-dev.txt"
