---
name: pm
description: 요구사항을 분석해 GitHub 이슈로 등록한다 (PM 에이전트에 위임)
argument-hint: "[요구사항 설명]"
disable-model-invocation: true
---
`pm` 서브에이전트(`.claude/agents/pm.md`)에게 아래 요구사항을 넘겨 이슈를 만들게 하라.
에이전트가 돌려준 이슈 번호·링크와 `확인 필요` 항목을 그대로 사용자에게 보고하라.

요구사항: $ARGUMENTS
