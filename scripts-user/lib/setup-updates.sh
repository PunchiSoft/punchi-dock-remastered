#!/usr/bin/env bash
# Read-only update checks for the public source checkout.

punchi_update_run_with_timeout() {
    local seconds="${1:?seconds are required}"
    shift
    if command -v timeout >/dev/null 2>&1; then
        timeout "$seconds" "$@"
    else
        "$@"
    fi
}

punchi_update_installed_version() {
    local data_root=""
    local metadata_file=""

    data_root="$(resolve_data_root 2>/dev/null || true)"
    if [[ -z "$data_root" ]]; then
        return 1
    fi
    metadata_file="$data_root/plasma/plasmoids/$PLUGIN_ID/metadata.json"
    if [[ ! -r "$metadata_file" ]]; then
        return 1
    fi
    awk -F '"' '/"Version"[[:space:]]*:/ { print $4; exit }' "$metadata_file"
}

punchi_check_updates() {
    local pull_requested="${1:-0}"
    local prompt_for_restart="${2:-0}"
    local branch=""
    local upstream=""
    local remote=""
    local fetch_output=""
    local fetch_status=0
    local counts=""
    local ahead="0"
    local behind="0"
    local local_version=""
    local remote_version=""
    local installed_version=""
    local modified="0"
    local answer=""

    if ! command -v git >/dev/null 2>&1; then
        message update_check_git_required
        return 1
    fi
    if ! git -C "$PROJECT_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        message git_not_checkout
        return 1
    fi

    branch="$(git -C "$PROJECT_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
    if ! upstream="$(git -C "$PROJECT_ROOT" rev-parse --abbrev-ref \
        --symbolic-full-name '@{upstream}' 2>/dev/null)"; then
        upstream=""
    fi
    if [[ -z "$upstream" ]]; then
        message update_check_no_upstream "${branch:-main}"
        return 1
    fi
    remote="${upstream%%/*}"

    message git_checking
    fetch_output="$(GIT_TERMINAL_PROMPT=0 punchi_update_run_with_timeout 20 \
        git -C "$PROJECT_ROOT" fetch --quiet --prune "$remote" 2>&1)" \
        || fetch_status=$?
    if (( fetch_status != 0 )); then
        message update_check_fetch_failed "$remote"
        if [[ -n "$fetch_output" ]]; then
            printf '%s\n' "${fetch_output%%$'\n'*}" >&2
        fi
        return 1
    fi

    counts="$(git -C "$PROJECT_ROOT" rev-list --left-right --count \
        "HEAD...$upstream" 2>/dev/null || true)"
    if [[ -n "$counts" ]]; then
        ahead="$(awk '{print $1}' <<<"$counts")"
        behind="$(awk '{print $2}' <<<"$counts")"
    fi

    local_version="$(project_version)"
    remote_version="$(git -C "$PROJECT_ROOT" show "$upstream:metadata.json" \
        2>/dev/null | awk -F '"' '/"Version"[[:space:]]*:/ { print $4; exit }')"
    installed_version="$(punchi_update_installed_version || true)"

    message update_check_versions "${local_version:-unknown}" \
        "${remote_version:-unknown}"
    if [[ -n "$installed_version" ]]; then
        message update_check_installed "$installed_version"
    else
        message update_check_installed_none
    fi

    modified="$(git -C "$PROJECT_ROOT" status --porcelain --untracked-files=no \
        2>/dev/null | wc -l)"
    if (( modified > 0 )); then
        message update_check_modified "$modified"
    fi

    if (( behind > 0 )); then
        message update_check_behind "$behind" "$upstream"
        if (( pull_requested == 0 )); then
            message update_check_pull_hint
            return 0
        fi
        if (( modified > 0 )); then
            message git_dirty
            return 1
        fi
        if (( AUTO_YES == 0 )) && [[ -t 0 ]]; then
            message prompt_check_updates_pull
            read -r answer || true
            case "$answer" in
                [yY]|[sS]|[jJ]|[yY][eE][sS]|[sS][iI][mM]|[jJ][aA]) ;;
                *) return 0 ;;
            esac
        fi
        do_git_update "$prompt_for_restart"
        return $?
    fi

    if (( ahead > 0 )); then
        message update_check_ahead "$ahead" "$upstream"
    else
        message update_check_current "$upstream"
    fi
    return 0
}
