---
name: developer
description: 이슈를 구현하고 PR을 연다 (개발자 에이전트에 위임)
argument-hint: "[이슈 번호]"
disable-model-invocation: true
---
`developer` 서브에이전트(`.claude/agents/developer.md`)에게 이슈 #$ARGUMENTS 구현을 맡겨라.
PR이 열리면 이어서 `cto` 서브에이전트를 **새로** 띄워 review 모드로 그 PR을 리뷰하게 하라.
🔴 항목이 있으면 developer에게 수정시키고 다시 리뷰(최대 2회). 결과와 PR 링크를 보고하라. 머지는 하지 않는다.
