# 브랜치·커밋·PR 규칙

- 소유자: **CTO** (이 문서는 CTO 에이전트 또는 사용자만 바꾼다)
- 상태: v1.1 (2026-12-12) — `claude/*` 예외 삭제, 브랜치 이름 훅 강제 (#1)

## 1. 전략: GitHub Flow (main + 짧은 작업 브랜치)

1인 개발 + 서버 없는 클라이언트 앱이라 `develop`/`release` 브랜치는 두지 않는다.
`main`은 **항상 동작하는 상태**를 유지하고, 모든 변경은 작업 브랜치 → PR → squash merge로 들어간다.

```
main ──●────────●────────●──
        \      /  \     /
         feat-A    fix-B
```

## 2. 브랜치 이름

`<type>/issue-<이슈번호>-<slug>`

| type | 용도 | 예 |
|------|------|----|
| `feature` | 새 기능 | `feature/issue-12-stt-recording` |
| `fix` | 버그 수정 | `fix/issue-31-clipboard-safari` |
| `refactor` | 동작 변경 없는 구조 개선 | `refactor/issue-40-llm-provider` |
| `docs` | 문서·기획·ADR | `docs/issue-5-wireframes` |
| `chore` | 설정·빌드·의존성·하네스 | `chore/issue-2-claude-harness` |

- slug: 소문자 영어, 하이픈, 3~5단어.
- **이슈 없는 브랜치는 만들지 않는다.** 이슈부터 만든다(사소해도 `/pm`).
- **예외 없음.** `claude/*` 같은 도구가 자동으로 만든 브랜치, `wip`, `test` 등 규칙 밖 이름은 생성·커밋·푸시 모두 금지.
  - Claude 클라우드 세션이 `claude/...` 브랜치로 시작하면 그 브랜치에서 작업하지 않는다.
    이슈를 만들고(또는 기존 이슈 번호로) `git switch -c <type>/issue-<번호>-<slug> origin/main` 후 거기서 작업한다.
    세션이 정한 `claude/*` 브랜치는 푸시하지 않는다(이 저장소 규칙이 세션 기본값보다 우선).
- 브랜치 수명은 짧게(목표 3일 이내). 머지되면 원격 브랜치를 삭제한다.

## 3. 커밋 메시지

```
[#<이슈번호>] <type>: <무엇을 했는지, 한국어 OK, 50자 안팎>

(선택) 본문: 왜 그렇게 했는지
```
type: `feat` `fix` `refactor` `docs` `test` `chore`

## 4. PR

- 제목: `[#<이슈번호>] <요약>`
- 본문: `.github/pull_request_template.md` 형식, `Closes #<번호>` 필수
- draft로 열고 → CTO 리뷰(review 모드, 독립 인스턴스) → 🔴 0건이면 ready
- 하나의 PR = 하나의 이슈. 리뷰하기 어렵게 크면(대략 변경 400줄 이상) 쪼갠다.

## 5. 머지

- 조건: CTO 리뷰 🔴 0건 **그리고** CI 통과(CI가 생긴 뒤부터) **그리고** 사용자 승인
- 방식: **squash merge만** 사용. 머지 커밋 제목 = PR 제목
- 머지는 사람이(또는 사용자가 명시적으로 지시했을 때만 에이전트가) 한다.

## 6. 금지 (예외 없음 → `.claude/hooks/guard-git.sh`가 강제)

- `main`에 직접 커밋 / 직접 push
- 강제 push (`--force`, `-f`, `+refspec`). 본인 작업 브랜치 정리가 꼭 필요하면 `--force-with-lease`만.
- 규칙 밖 이름의 브랜치 생성(`switch -c`, `checkout -b`, `branch`, `branch -m`), 그 위에서의 커밋, 그 이름으로의 push

## 7. GitHub 저장소 설정 (사용자 작업, 권장)

훅은 로컬 Claude만 막는다. 저장소 차원에서도 막으려면 `main`에 브랜치 보호 규칙을 켠다:
PR 필수, 강제 push 금지, 삭제 금지, squash merge만 허용, 머지 후 브랜치 자동 삭제.

## 8. 태그·릴리스

배포 형태(ADR로 결정 예정)가 정해지면 추가한다. 잠정: `vMAJOR.MINOR.PATCH` 태그를 `main`에.
