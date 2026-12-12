# CLAUDE.md

영어로 말하면 한국어로 번역해 클립보드로 내보내고, 사이드 패널에서 영어 표현을 교정해 주는 어시스턴트.
요구사항 원문은 [SPEC.md](./SPEC.md). 기능 ID(F1~F4)는 SPEC 기준으로 부른다.

## 절대 원칙 (SPEC 4장)
- **서버·DB 유지비 0원**: 백엔드·DB를 추가하는 설계는 CTO ADR 없이 금지.
- **LLM 1회 호출**: 번역 + 교정은 한 번의 호출, JSON 응답으로 받는다.
- **AI 호출부는 인터페이스로 분리**: BYOK / 크레딧 결제를 나중에 갈아끼울 수 있게.
- **API 키·사용자 발화는 로그/커밋/이슈에 원문으로 남기지 않는다.**

## 기술 스택
아직 미정. 결정되면 `docs/adr/`에 ADR로 남기고 이 섹션을 갱신한다(CTO 담당).
스택이 정해지면 여기에 **빌드 / 테스트 / 린트 / 단일 테스트 실행 명령**을 적는다.

## 에이전트 구조
| 호출 | 역할 | 산출물 | 코드 수정 |
|------|------|--------|-----------|
| `/pm [요구사항]` | 요구사항 분해, 이슈 생성 | GitHub 이슈 | ✗ |
| `/planner [이슈#]` | 사용자 플로우, 와이어프레임 | `docs/planning/`, 이슈 댓글 | 문서만 |
| `/cto design [이슈#]` | 기술 검토, ADR, 설계 | `docs/adr/`, `docs/design/`, 이슈 댓글 | 문서만 |
| `/developer [이슈#]` | 브랜치, 구현, 테스트, PR | 코드, PR | ✓ |
| `/cto review [PR#]` | 독립 코드 리뷰 (fresh context) | PR 리뷰 | ✗ |
| `/feature [요구사항]` | 위 전체를 순서대로 진행 | — | — |

정의: `.claude/agents/*.md` (단일 원본). 슬래시 명령은 `.claude/skills/*`이고 이 에이전트에 위임만 한다.
에이전트 간 인수인계는 **GitHub 이슈/PR 본문과 댓글**로 한다. 대화 맥락에 의존하지 않는다.
설계 근거: [docs/agents/README.md](./docs/agents/README.md)

## Git 규칙 (요약, 원문은 CTO 소유 [docs/conventions/branch-strategy.md](./docs/conventions/branch-strategy.md))
- `main`에 직접 커밋/푸시 금지. 강제 푸시 금지. (`.claude/hooks/guard-git.sh`가 차단)
- 브랜치: `<type>/issue-<번호>-<slug>` (예: `feature/issue-12-stt-recording`) — **예외 없음**, 훅이 이름까지 검사
- 클라우드 세션이 `claude/*` 브랜치로 시작해도 거기서 작업·푸시하지 않는다. 이슈 번호로 규칙 브랜치를 새로 만든다.
- 커밋: `[#이슈번호] type: 메시지` — type = feat / fix / refactor / docs / test / chore
- PR: 본문에 `Closes #번호`, CTO 리뷰 통과 + CI 통과 후 **squash merge**. 머지는 사용자 승인 후.

## GitHub 조작
`gh issue` / `gh pr` 같은 porcelain 명령이 막힌 환경(클라우드 세션)이 있으므로 **`gh api` REST 호출을 기본**으로 쓴다.
예시 명령은 각 에이전트 파일에 있다.

## 작업 보고 (사용자 규칙)
작업을 마치면 **항상 HTML 보고서로 최종 보고**한다. 텍스트 답변은 짧게, 상세는 보고서에.
- 위치: `reports/YYYY-MM-DD-<slug>.html` (gitignore 됨, 커밋하지 않음)
- 단일 파일: CSS·SVG 인라인, 외부 리소스(CDN·폰트·스크립트) 없이 바로 열려야 한다
- 내용: 한 줄 요약 → 무엇이 바뀌었나(전/후 비교) → 그림(흐름도·구조도·트리) → 검증 결과 → 다음 할 일·결정 필요 항목
- 다 만들면 SendUserFile(`display: render`)로 바로 보여준다
- 보고서는 메인 대화가 만든다(서브에이전트는 결과만 반환)
