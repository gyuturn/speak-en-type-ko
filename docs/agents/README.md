# Claude 에이전트 하네스 설계

이 저장소의 `.claude/` 구성이 왜 이렇게 생겼는지 정리한 문서.

## 출처

1. **기존 프로젝트** `gyuturn/blue`, `gyuturn/stock`의 PM → Planner → CTO → Developer 파이프라인
   - 그대로 가져온 것: 4개 역할, 이슈 중심 인수인계, 커밋/브랜치 규칙, 이슈·기획·기술검토 템플릿
   - 고친 것 (stock의 `docs/agents/agent-system-redesign.md` 진단과 같은 문제들)
     - `agents/*.md`와 `commands/*.md`에 같은 내용이 두 번 있어서 서로 달라짐 → **에이전트 정의는 `.claude/agents/` 한 곳**, 슬래시 명령은 위임만
     - blue는 stock 설정을 복사해 와서 settings.json·기술 스택이 다른 프로젝트 것으로 남아 있었음 → 프로젝트 고유 값만 둠
     - settings.json의 `project`/`techStack`/`agents` 키는 Claude Code가 읽지 않는 키(무시됨) → 제거, 그 정보는 CLAUDE.md로
     - 로컬 절대경로(`/Users/...`) 권한 → 제거
2. **Claude Code 공식 문서** (code.claude.com/docs: sub-agents, settings, permissions, hooks, skills, best-practices)
3. **GitHub 공개 컬렉션** (VoltAgent/awesome-claude-code-subagents, everything-claude-code 등) — 역할 분리·최소 권한 패턴 참고

## 적용한 베스트 프랙티스

| 항목 | 적용 |
|------|------|
| 서브에이전트는 frontmatter 필수 (`name`, `description`) | 4개 모두 frontmatter. description에 "언제 쓰는지"를 구체적으로 |
| 최소 권한 (`tools` 허용 목록) | PM: 쓰기 도구 없음 / Planner·CTO: 문서만 쓰기 / Developer: 전체 |
| 작성자와 리뷰어 분리 (writer/reviewer) | 별도 리뷰 에이전트를 추가하지 않고 **CTO review 모드를 새 인스턴스로** 띄워 독립 검증 |
| 서브에이전트는 다른 서브에이전트를 못 띄움 | `/feature`는 메인 대화가 오케스트레이션, 단계 간엔 이슈/PR 번호만 전달 |
| 슬래시 명령은 skills 권장 | `.claude/skills/<name>/SKILL.md`, 부작용 있는 명령이라 `disable-model-invocation: true` |
| CLAUDE.md는 짧게(200줄 이하), 레포에서 알 수 있는 건 빼기 | 원칙·명령·규칙 요약만. 상세는 링크 |
| 예외 없는 규칙은 지시문이 아니라 훅/거부 규칙으로 | main 직접 커밋·푸시, 강제 푸시, 규칙 밖 브랜치 이름(`claude/*` 포함) → `PreToolUse` 훅이 exit 2로 차단 |
| 비밀값 보호 | `permissions.deny`에 `.env` 읽기/쓰기 |
| 팀 공유 vs 개인 설정 | `.claude/settings.json`은 커밋, `settings.local.json`·`CLAUDE.local.md`는 `.gitignore` |

## 파일 지도

```
CLAUDE.md                         # 항상 로드: 원칙, 에이전트 표, git 규칙 요약
.claude/settings.json             # 권한(allow/ask/deny) + 훅 등록
.claude/hooks/guard-git.sh        # main 보호, 강제 push 차단, 브랜치 이름 규칙 강제
.claude/agents/{pm,planner,cto,developer}.md   # 역할 정의 (단일 원본)
.claude/skills/{pm,planner,cto,developer,feature}/SKILL.md  # /명령 → 에이전트 위임
docs/conventions/branch-strategy.md  # 브랜치 규칙 (CTO 소유)
docs/adr/      # 기술 결정 기록 (CTO)
docs/design/   # 기능별 설계 (CTO)
docs/planning/ # 사용자 플로우·와이어프레임 (Planner)
.github/ISSUE_TEMPLATE/, pull_request_template.md
```

## 일부러 안 넣은 것 (스택 결정 후 추가)

- **포맷/린트 훅** (`PostToolUse`에서 prettier/eslint 등): 스택 미정
- **Stop 훅으로 타입체크·테스트 강제**: 스택 미정
- **CI 워크플로우**: 스택 미정. 생기면 머지 조건에 CI 통과가 자동으로 들어간다
- **deploy-checker** (stock에 있던 배포 검증 에이전트): 서버 배포가 없는 구조라 불필요. 배포 형태가 정해지면 다시 검토
- **impact-analyst** (stock의 영향 분석 병렬 에이전트): 코드가 커지기 전엔 이점 없음. 내장 `Explore` 에이전트로 대체 가능

## 알려진 한계

- CTO review 모드의 "쓰기 금지"는 지시문 수준이다(도구 목록은 design 모드와 공유). 강제가 필요해지면 `cto-reviewer`를 읽기 전용 도구로 분리한다.
- 권한 규칙 `Bash(git push --force:*)`는 `git -C . push --force` 같은 변형을 못 잡는다 → 그래서 훅을 같이 둔다. 훅도 보안 경계는 아니고 실수 방지용이다.
- 훅은 `jq` → `python3` → `node` 순으로 JSON을 파싱한다. 셋 다 없으면 검사 없이 통과한다.
