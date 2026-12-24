# 🚀 내 서버에 아무나 못 들어오게 문단속하기

## 🗂️ 미션 소개

리눅스 서버의 SSH 포트를 바꾸고 방화벽으로 두 포트만 연 다음, 관리자·개발자·테스터의 접근 범위를 나눈다. 제공된 애플리케이션이 일반 계정에서 점검 5단계를 통과하면 완성이다.

## 📌 진행 상태

설정 스크립트와 기록 양식이 준비되어 있다. 계정·권한·ACL과 SSH 설정 부분은 시험 환경에서 동작을 확인했고, **실제 UFW와 제공 애플리케이션은 아직 확인하지 않았다.**

- [ ] 미션 페이지에서 `서버문단속_제공자료.zip` 받기 (저장소에는 올리지 않음)
- [ ] 내 서버에서 실행하고 `docs/worklog.md`에 출력 원문 기록
- [ ] 도구 선택 이유, 절대 경로 이유, 키 제외 이유를 본인의 말로 작성

## 🗂️ 실습 서버 준비 (Docker 예시)

포트 매핑과 네트워크 권한은 컨테이너를 만들 때만 정할 수 있다.

```bash
docker run -dit --name agent-lab --cap-add NET_ADMIN -p 20022:20022 -p 15034:15034 ubuntu:22.04
docker exec -it agent-lab bash
apt update && apt install -y sudo openssh-server ufw acl iproute2 procps git
adduser student && usermod -aG sudo student
su - student
git clone https://github.com/yoga9137/a4-2.git && cd a4-2
```

제공 자료는 내 컴퓨터에서 압축을 풀고 `docker cp <폴더> agent-lab:/tmp/agent`로 넣는다.

## 🗂️ 실행 순서

`student` 같은 sudo 가능한 일반 계정으로 실행한다. **되돌리기 절차를 `docs/worklog.md`에 먼저 적는다.**

```bash
sudo bash scripts/01_firewall_ssh.sh      # 요구사항 1, 2
sudo bash scripts/02_accounts_dirs.sh     # 요구사항 3, 4, 5
bash scripts/03_run_app.sh /tmp/agent     # 요구사항 6 (이 창은 앱이 사용)
bash scripts/verify.sh                    # 다른 창에서: 확인 출력 모으기
sudo bash scripts/rollback_practice.sh    # 보너스
```

⚠️ 01번을 실행한 창을 닫지 말고 새 창에서 `ssh -p 20022 student@<서버>`가 되는지 먼저 확인한다.

스크립트를 읽고 한 줄씩 직접 입력해도 된다. 그 편이 설명을 준비하기에 좋다.

## 🗂️ 권한 설계

| 경로 | 소유 그룹 | 권한 | admin | dev | test |
| --- | --- | --- | --- | --- | --- |
| `upload_files` | agent-common | 2770 + ACL | 읽기·쓰기 | 읽기·쓰기 | **읽기만** |
| `api_keys` | agent-core | 2770 | 읽기·쓰기 | 읽기·쓰기 | 거부 |
| `/var/log/agent-app` | agent-core | 2770 | 읽기·쓰기 | 읽기·쓰기 | 거부 |

## 🗂️ 폴더 구조

```text
a4-2
├── docs/worklog.md              # 산출물: 수행 내역서
└── scripts/
    ├── config.sh                # 공통 값(포트, 경로, 이름)
    ├── 01_firewall_ssh.sh
    ├── 02_accounts_dirs.sh
    ├── 03_run_app.sh
    ├── verify.sh                # 명령과 출력 원문을 함께 표시
    └── rollback_practice.sh     # 보너스
```

## 🗂️ 평가 때 설명할 내용

**Q. SSH 포트 변경과 root 차단이 왜 기본 보안인가?**

자동 공격은 22번 포트와 어디에나 있는 `root` 이름을 먼저 노린다. root를 막으면 공격자는 계정 이름부터 알아내야 하고, 누가 접속했는지도 기록에 남는다. 포트 변경은 자동 공격을 줄일 뿐 그 자체로 완전한 방어는 아니다.

**Q. 방화벽 규칙을 왜 먼저 넣고 켜는가?**

기본 정책이 "들어오는 연결 차단"이므로 먼저 켜면 내 접속까지 끊길 수 있다. 스크립트는 허용 규칙 → SSH 변경 → 방화벽 켜기 순서를 지킨다.

**Q. 그룹 권한만으로 테스터를 읽기로 제한할 수 없는 이유는?**

리눅스 기본 권한은 소유자·그룹·기타 세 자리뿐이다. 테스터도 공용 그룹이라 그룹에 쓰기를 주면 테스터도 쓰게 된다. ACL은 `user:agent-test:r-x`처럼 계정 하나의 규칙을 추가하며, 이것이 그룹 규칙보다 먼저 적용된다.

**Q. 기본 ACL은 왜 따로 필요한가?**

디렉토리의 ACL은 그 디렉토리에만 적용된다. 기본 ACL(`setfacl -d`)을 두어야 나중에 만든 파일에도 같은 규칙이 이어진다.

**Q. 환경 변수로 실행 환경을 고정하는 이유는?**

앱은 이 값으로 파일과 포트를 찾는다. 값이 없거나 상대 경로면 어디서 누가 실행했는지에 따라 다른 곳을 보게 된다.

**Q. 앱이 일반 계정으로 실행되려면?**

root가 아니고, 환경 변수 4종이 있고, 키 파일을 읽을 수 있고, 15034 포트가 비어 있고, 로그 디렉토리에 쓸 수 있어야 한다. 실행 점검 5단계가 바로 이 조건이다.

## 🗂️ AI 활용

코드, 스크립트, 문서의 초안을 AI(Claude)로 작성했다. 제출 전에 직접 실행하고 이해한 내용으로 고친다.
