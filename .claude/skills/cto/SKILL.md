---
name: cto
description: 기술 검토·설계(design) 또는 독립 코드 리뷰(review)를 한다 (CTO 에이전트에 위임)
argument-hint: "design <이슈#> | review <PR#|브랜치> | <자유 질문>"
disable-model-invocation: true
---
`cto` 서브에이전트(`.claude/agents/cto.md`)에게 다음을 맡겨라: $ARGUMENTS

- 첫 단어가 `design` 이면 design 모드, `review` 면 review 모드로 실행하라고 명시해서 넘긴다.
- review 모드는 반드시 새 서브에이전트로 띄운다(작성자 맥락이 섞이지 않게). 구현 대화 내용을 프롬프트에 붙이지 말고 PR 번호/브랜치만 넘긴다.
- 사용자 결정이 필요한 항목은 요약해서 사용자에게 묻는다.
