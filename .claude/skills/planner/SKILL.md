---
name: planner
description: 이슈의 사용자 플로우와 와이어프레임을 기획한다 (기획자 에이전트에 위임)
argument-hint: "[이슈 번호]"
disable-model-invocation: true
---
`planner` 서브에이전트(`.claude/agents/planner.md`)에게 이슈 #$ARGUMENTS 의 화면 기획을 맡겨라.
결과(문서 경로, 이슈 댓글 링크, 확인 필요 항목)를 사용자에게 보고하고, 사용자가 기획을 검토할 수 있게 멈춰라.
