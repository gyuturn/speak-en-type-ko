#!/usr/bin/env bash
# PreToolUse(Bash) 가드: 브랜치 규칙(docs/conventions/branch-strategy.md) 중 예외 없는 것만 강제한다.
#  1) 보호 브랜치(main/master)로의 push 차단
#  2) 강제 push(--force, -f, +refspec) 차단 (--force-with-lease 는 허용)
#  3) 보호 브랜치 위에서의 git commit 차단
#  4) 브랜치 이름 규칙 <type>/issue-<번호>-<slug> 강제 — 예외 없음 (claude/* 등 자동 브랜치 포함)
#     - 생성: git switch -c / checkout -b / branch <name> / branch -m <new>
#     - 커밋: 규칙에 안 맞는 브랜치 위에서 커밋 차단 (detached HEAD 는 허용)
#     - 푸시: 대상 브랜치 이름 검사 (--delete, 태그는 제외)
# 차단 = exit 2 + stderr 사유 (Claude 에게 전달됨). 그 외는 exit 0 (일반 권한 흐름).

# set -u 미사용: macOS 기본 bash 3.2 에서 빈 배열 확장이 에러가 된다
input=$(cat)

# JSON 에서 tool_input.command 추출: jq → python3 → node 순으로 시도
cmd=""
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""' 2>/dev/null)
elif command -v python3 >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("tool_input",{}).get("command",""))' 2>/dev/null)
elif command -v node >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{console.log((JSON.parse(s).tool_input||{}).command||"")}catch(e){}})' 2>/dev/null)
fi
[ -z "$cmd" ] && exit 0

# git 명령이 없으면 통과
printf '%s' "$cmd" | grep -Eq '(^|[;&|[:space:]])git([[:space:]]|$)' || exit 0

PROTECTED='main|master'
NAME_RE='^(feature|fix|refactor|docs|chore)/issue-[0-9]+-[a-z0-9]+(-[a-z0-9]+)*$'
block() { echo "[guard-git] 차단: $1 (규칙: docs/conventions/branch-strategy.md)" >&2; exit 2; }
current_branch() { git symbolic-ref --short -q HEAD 2>/dev/null || echo ""; }
check_name() { # $1 = 브랜치 이름
  local n="${1#refs/heads/}"
  printf '%s' "$n" | grep -Eq "$NAME_RE" && return 0
  block "브랜치 이름 '$n' 은 규칙 위반. <type>/issue-<번호>-<slug> 만 허용 (type: feature|fix|refactor|docs|chore, 예외 없음). 이슈부터 만드세요."
}

# 명령을 ; && || | 기준으로 나눠 각 git 호출을 검사
while IFS= read -r part; do
  part=$(printf '%s' "$part" | sed -E 's/^[[:space:]]+//')
  printf '%s' "$part" | grep -Eq '^(sudo[[:space:]]+)?git([[:space:]]|$)' || continue
  # git -C <dir> 같은 전역 옵션 제거
  sub=$(printf '%s' "$part" | sed -E 's/^(sudo[[:space:]]+)?git([[:space:]]+(-C[[:space:]]+[^[:space:]]+|-c[[:space:]]+[^[:space:]]+|--[a-z-]+(=[^[:space:]]+)?))*[[:space:]]+//')
  # 리다이렉션 제거 (2>&1, >/dev/null, > file, < file) — 인자로 오인하지 않게
  sub=$(printf '%s' "$sub" | sed -E 's/[0-9]*[<>]+[[:space:]]*&?[^[:space:]]*//g; s/[[:space:]]+$//; s/[[:space:]]+&$//')

  case "$sub" in
    push*)
      if printf '%s' "$sub" | grep -Eq '(^|[[:space:]])(--force|-f)([[:space:]]|$)'; then
        block "강제 push 금지. 필요하면 --force-with-lease 로 본인 브랜치에만."
      fi
      if printf '%s' "$sub" | grep -Eq '[[:space:]]\+[^[:space:]]+'; then
        block "+refspec 강제 push 금지."
      fi
      if printf '%s' "$sub" | grep -Eq "(^|[[:space:]:])(refs/heads/)?($PROTECTED)([[:space:]]|$)"; then
        block "보호 브랜치(main) 로 직접 push 금지. PR 로 머지하세요."
      fi
      # 인자 없는 push 는 현재 브랜치를 기준으로 판단
      cur=$(current_branch)
      if printf '%s' "$cur" | grep -Eq "^($PROTECTED)$" \
         && printf '%s' "$sub" | grep -Eq '^push([[:space:]]+(-u|--set-upstream|origin|HEAD))*[[:space:]]*$'; then
        block "현재 브랜치가 $cur 입니다. 작업 브랜치에서 push 하세요."
      fi
      # 브랜치 이름 검사: 원격 다음의 refspec 들, 없으면 현재 브랜치
      printf '%s' "$sub" | grep -Eq '(^|[[:space:]])(--delete|-d|--tags)([[:space:]]|$)' && continue
      read -r -a toks <<<"$sub"
      positional=()
      for t in "${toks[@]:1}"; do
        case "$t" in -*) ;; *) positional+=("$t") ;; esac
      done
      refspecs=("${positional[@]:1}")
      if [ ${#refspecs[@]} -eq 0 ]; then
        [ -n "$cur" ] && check_name "$cur"
      else
        for rs in "${refspecs[@]}"; do
          rs="${rs#+}"
          case "$rs" in refs/tags/*|*:refs/tags/*) continue ;; esac
          if [[ "$rs" == *:* ]]; then dst="${rs#*:}"; [ -z "$dst" ] && continue; else dst="$rs"; fi
          [ "$dst" = "HEAD" ] && dst="$cur"
          [ -n "$dst" ] && check_name "$dst"
        done
      fi
      ;;
    commit*)
      cur=$(current_branch)
      if printf '%s' "$cur" | grep -Eq "^($PROTECTED)$"; then
        block "$cur 브랜치에 직접 커밋 금지. <type>/issue-<번호>-<slug> 브랜치를 만드세요."
      fi
      [ -n "$cur" ] && check_name "$cur"
      ;;
    switch*|checkout*)
      new=$(printf '%s' "$sub" | sed -nE 's/^(switch|checkout)[[:space:]]+(.*[[:space:]])?(-c|-C|--create|--force-create|-b|-B|--orphan)[[:space:]]+([^[:space:]]+).*/\4/p')
      [ -n "$new" ] && check_name "$new"
      ;;
    branch*)
      read -r -a toks <<<"$sub"
      if printf '%s' "$sub" | grep -Eq '(^|[[:space:]])(-m|-M|--move)([[:space:]]|$)'; then
        args=(); for t in "${toks[@]:1}"; do case "$t" in -*) ;; *) args+=("$t") ;; esac; done
        [ ${#args[@]} -ge 1 ] && check_name "${args[${#args[@]}-1]}"
      elif [ ${#toks[@]} -ge 2 ] && [[ "${toks[1]}" != -* ]]; then
        check_name "${toks[1]}"
      fi
      ;;
  esac
done < <(printf '%s\n' "$cmd" | sed -E 's/(&&|\|\||;|\|)/\n/g')

exit 0
