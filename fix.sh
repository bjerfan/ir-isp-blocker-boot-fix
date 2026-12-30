#!/usr/bin/env bash
# Skip timer synchronization only during IR-ISP-Blocker's offline restore.
set -euo pipefail

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

main() {
    local file=/usr/local/bin/ir-isp-blocker
    local old='    sync_timers'
    local new='    if [[ "$reason" != "restore" ]]; then sync_timers; fi'
    local block line backup
    (( EUID == 0 )) || fail 'Run as root using sudo bash.'
    [[ -f "$file" && ! -L "$file" && -x "$file" ]] ||
        fail "Expected an installed regular executable at $file."
    grep -Fxq 'IRB_VERSION="2.0.0"' "$file" || fail 'Only v2.0.0 is supported.'
    bash -n "$file" || fail 'Original script failed syntax validation.'

    # Match the restore path and exactly one call in commit_stage, independent of line numbers.
    grep -Fxq '    cmd_apply 1 restore' "$file" || fail 'Unknown restore path.'
    grep -Fxq '    commit_stage "$s" "${2:-apply}"' "$file" || fail 'Unknown apply path.'
    block=$(sed -n '/^commit_stage() {$/,/^}$/p' "$file")
    grep -Fxq '    local s=$1 reason=$2 f' <<< "$block" || fail 'Unknown commit_stage layout.'
    line=$(grep -F 'sync_timers' <<< "$block" || true)
    if [[ "$line" == "$new" ]]; then
        echo 'Already patched. No changes made.'
        return 0
    fi
    [[ "$line" == "$old" ]] || fail 'Unexpected timer code. No changes made.'

    umask 077
    tmp=$(mktemp -d "$file.bootfix.XXXXXXXX")
    trap 'rm -f -- "$tmp/candidate"; rmdir -- "$tmp"' EXIT
    backup="$tmp.original"
    cp -a -- "$file" "$backup"
    cp -a -- "$backup" "$tmp/candidate"
    sed '/^commit_stage() {$/,/^}$/s/^    sync_timers$/    if [[ "$reason" != "restore" ]]; then sync_timers; fi/' "$backup" > "$tmp/candidate"
    bash -n "$tmp/candidate" || fail 'Patched script failed syntax validation.'
    grep -Fxq "$new" "$tmp/candidate" || fail 'Patch verification failed.'
    cmp -s "$backup" "$file" || fail 'Installed script changed during patching.'
    mv -fT -- "$tmp/candidate" "$file"
    printf 'Patched successfully. No services restarted.\nBackup: %s\n' "$backup"
    printf 'Undo: sudo cp -a -- %q %q\n' "$backup" "$file"
}

main "$@"
