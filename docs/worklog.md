# 요구사항 수행 내역서

> ⏳ 작성 전 양식이다. 출력은 **내 서버에서 직접 실행한 원문**만 붙이고, ✍️ 표시는 본인의 말로 쓴다.
> `bash scripts/verify.sh`가 아래 순서대로 명령과 출력을 보여 준다. 다 채우면 이 안내를 지운다.

- 실습 환경(OS, 컨테이너/VM):
- 작업 날짜:

## 1. 되돌리기 절차 (설정을 바꾸기 전에 적는다)

아래는 스크립트 기준 초안이다. 내 환경에 맞는지 확인하고 고친다.

| 상황 | 되돌리는 방법 |
| --- | --- |
| 새 포트로 접속되지 않음 | 열어 둔 기존 창이나 콘솔에서 `sudo rm /etc/ssh/sshd_config.d/00-agent.conf` → `sudo sshd -t` → SSH 재시작 |
| 방화벽 때문에 접속이 끊김 | 콘솔 또는 `docker exec`로 들어가 `sudo ufw disable` |
| sudo 규칙 오류 | `sudo rm /etc/sudoers.d/agent-admin-ufw` |

✍️ 접속을 완전히 잃었을 때 다시 들어갈 방법:

## 2. 작업 순서

| 순서 | 한 일 | 사용한 명령어 | 시각 |
| --- | --- | --- | --- |
| 1 | | | |

## 3. 체크리스트

| 항목 | 확인 명령어 | 결과 |
| --- | --- | --- |
| SSH가 20022에서 리슨 | `ss -tlnH \| grep 20022` | |
| root 원격 로그인 차단 | `sudo sshd -T \| grep -E '^port\|^permitrootlogin'` | |
| 방화벽 활성, 허용 포트 2개 | `sudo ufw status verbose` | |
| 계정 3개와 그룹 2개 소속 | `id agent-admin` 등 | |
| sudoers 문법 | `sudo visudo -cf /etc/sudoers.d/agent-admin-ufw` | |
| 공용 디렉토리 쓰기 허용 | `sudo -u agent-dev sh -c 'echo hello > ...'` | |
| 테스터는 읽기만 | `sudo -u agent-test touch ...` 거부 | |
| ACL 설정 | `sudo getfacl -p $AGENT_UPLOAD_DIR` | |
| 키·로그 디렉토리 접근 거부 | `sudo -u agent-test ls ...` 거부 | |
| 새 셸에서 환경 변수 4종 | `env \| grep AGENT_` | |
| 실행 점검 5단계와 Agent READY | 앱 실행 화면 | |
| 15034 리슨, 앱 프로세스 2개 | `ss -tlnH \| grep 15034`, `ps -u agent-admin` | |

## 4. 확인 출력

### 4-1. SSH

```text
```

### 4-2. 방화벽

```text
```

### 4-3. 계정과 그룹

```text
```

### 4-4. 디렉토리 권한과 접근 제어 목록

```text
```

### 4-5. 환경 변수와 키 파일

```text
```

### 4-6. 애플리케이션 실행 점검

```text
```

## 5. 직접 작성하는 설명

- ✍️ UFW(또는 firewalld)를 선택한 이유:
- ✍️ 경로를 절대 경로로 적은 이유:
- ✍️ 키 값을 기록에서 제외한 이유:

## 6. 보너스: 되돌리기 연습

| 설정 | 되돌리는 명령어 | 다시 적용하는 명령어 |
| --- | --- | --- |
| 방화벽 20022/tcp | `ufw delete allow 20022/tcp` | `ufw allow 20022/tcp` |
| 방화벽 15034/tcp | `ufw delete allow 15034/tcp` | `ufw allow 15034/tcp` |
| agent-test 접근 ACL | `setfacl -x u:agent-test <경로>` | `setfacl -m u:agent-test:r-x <경로>` |
| agent-test 기본 ACL | `setfacl -d -x u:agent-test <경로>` | `setfacl -d -m u:agent-test:r-x <경로>` |

```text
(sudo bash scripts/rollback_practice.sh 출력)
```
