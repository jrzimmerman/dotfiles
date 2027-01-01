#!/bin/bash
# Fast-forwards main in each folder from its named upstream. Never pushes, forces,
# resets, stashes, rebases, cleans or switches a branch.
# SYNC_LIST, SYNC_STATE and SYNC_NOTE replace the folder list, state folder and note command (tests).
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
export GIT_TERMINAL_PROMPT=0 LC_ALL=C
HERE="$(cd "$(dirname "$0")" && pwd)"
STATE="${SYNC_STATE:-$HERE/state}"; mkdir -p "$STATE"
NOTE="${SYNC_NOTE:-/Applications/Infinitary.app/Contents/Resources/axi-bin/infinitary-axi}"
REF=refs/upstream-sync/main
unset GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT
# folder|upstream|paths that an update must not touch
LIST="${SYNC_LIST:-$HOME/github/firstmate|https://github.com/kunchenguid/firstmate.git|projects data
$HOME/github/infinitary-apps|https://github.com/infinitary-labs/infinitary-apps.git|}"

say() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }
# One note per problem kind until that folder syncs again; an unsent note is tried next run.
trouble() { # name kind words
  say "$1: left alone ($2): $3"
  [ "$(cat "$STATE/$1.reported" 2>/dev/null)" = "$2" ] && return
  if "$NOTE" note "Daily upstream sync left $1 alone: $3" --source "upstream sync"; then
    echo "$2" > "$STATE/$1.reported"
  else say "$1: the note was not sent"; fi
}
g() { git -C "$dir" -c gc.auto=0 -c maintenance.auto=false -c core.hooksPath=/dev/null -c submodule.recurse=false "$@"; }

while IFS='|' read -r dir url keep <&3; do
  [ -n "$dir" ] || continue
  name="$(basename "$dir")"
  if ! g rev-parse -q --verify refs/heads/main >/dev/null 2>&1; then
    trouble "$name" missing "its folder or its main branch is not there."; continue; fi
  # Both upstreams are public: read them with no sign-in, key or address rewriting.
  if ! err="$(GIT_CONFIG_GLOBAL=/dev/null g -c credential.helper= fetch -q --no-tags --no-recurse-submodules --no-write-fetch-head "$url" "+refs/heads/main:$REF" 2>&1)"; then
    n=$(( $(cat "$STATE/$name.fetchfails" 2>/dev/null || echo 0) + 1 )); echo $n > "$STATE/$name.fetchfails"
    say "$name: fetch failed, $n in a row: $err"
    [ $n -ge 3 ] && trouble "$name" fetch "its upstream could not be read $n runs in a row."
    continue
  fi
  rm -f "$STATE/$name.fetchfails"
  old="$(g rev-parse refs/heads/main)"; new="$(g rev-parse $REF)"
  behind="$(g rev-list --count "$old..$new")"; own="$(g rev-list --count "$new..$old")"
  if [ "$own" != 0 ]; then
    trouble "$name" own-commits "main has $own commit(s) the upstream does not, and is $behind behind."; continue; fi
  if [ "$behind" = 0 ]; then say "$name: up to date at ${old:0:10}"; rm -f "$STATE/$name.reported"; continue; fi
  if [ -n "$keep" ] && [ -n "$(g diff --name-only "$old" "$new" -- $keep)" ]; then
    trouble "$name" kept-paths "the update changes files under $keep, which this job never touches."; continue; fi
  if [ "$(g symbolic-ref -q HEAD)" = refs/heads/main ]; then
    err="$(g merge --ff-only --no-autostash --no-overwrite-ignore -q "$REF" 2>&1)"; rc=$?
  else
    err="$(g fetch -q --no-tags --no-write-fetch-head . "$REF:refs/heads/main" 2>&1)"; rc=$?
  fi
  if [ $rc != 0 ] || [ "$(g rev-parse refs/heads/main)" != "$new" ]; then
    say "$err"; trouble "$name" in-the-way "main is $behind behind, but files or work in the checkout are in the way."; continue; fi
  say "$name: main moved ${old:0:10} -> ${new:0:10}, $behind commits"; rm -f "$STATE/$name.reported"
done 3<<< "$LIST"
