#!/usr/bin/env bash
# User-facing local build, packaging, installation, and setup assistant.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LIB_DIR="$SCRIPT_DIR/lib"
BUILD_DIR="${BUILD_DIR:-}"
PLUGIN_ID="org.kde.plasma.punchi-dock-remastered"

# shellcheck source=lib/setup-localization.sh
source "$LIB_DIR/setup-localization.sh"
# shellcheck source=lib/plasma-shell-control.sh
source "$LIB_DIR/plasma-shell-control.sh"
# shellcheck source=lib/qtpaths-resolver.sh
source "$LIB_DIR/qtpaths-resolver.sh"
# shellcheck source=lib/build-concurrency.sh
source "$LIB_DIR/build-concurrency.sh"
# shellcheck source=lib/setup-terminal-ui.sh
source "$LIB_DIR/setup-terminal-ui.sh"
# shellcheck source=lib/setup-updates.sh
source "$LIB_DIR/setup-updates.sh"
if [[ -r "$PROJECT_ROOT/scripts-dev/lib/setup-progress.sh" ]]; then
    # shellcheck source=../scripts-dev/lib/setup-progress.sh
    source "$PROJECT_ROOT/scripts-dev/lib/setup-progress.sh"
fi

ACTION=""
ACTION_OPTION=""
PULL_UPDATES=0
NO_RESTART=0
AUTO_YES=0
TARGET_PACKAGE=""

show_help() {
    punchi_gettext_line 'Usage: scripts-user/setup.sh [options] [path/to/package.plasmoid]

Builds Punchi Dock Remastered for the current Linux system without running
developer tests, creates a local .plasmoid package, installs it, and manages
Plasma Shell integration.

If run without a primary action, it opens the interactive setup menu.

Primary actions (choose only one):
  --install         Build and install the plasmoid locally.
  --build-only      Build the local package without installing or restarting Plasma.
  --package         Alias for --build-only.
  --update          Install or update from the newest universal package in dist/.
  --git-update      Pull the latest source from the configured Git remote.
  --check-deps      Check system build dependencies for the current distribution.
  --uninstall       Uninstall the plasmoid from the local Plasma environment.
  --restart-plasma  Restart Plasma Shell on demand.

Modifiers:
  -j, --jobs N      Set the number of parallel build jobs (e.g. -j 1 for safe mode).
  --parallel N      Alias for --jobs.
  --no-restart      Skip restarting Plasma Shell after install or uninstall.
  -y, --yes         Automatically confirm prompts.
  --lang CODE       Override the detected language (en, es, de, pt_BR).
  -h, --help        Show this help.

Passing a .plasmoid path installs that existing package without compiling the
source tree. Build dependencies are required only by actions that compile.

Developer validation is available separately through scripts-dev/setup.sh.'
    printf '\n'
    punchi_gettext_line 'Update check:'
    punchi_gettext_line '  --check-updates   Fetch the configured Git remote and report whether the checkout is behind.'
    punchi_gettext_line '  --pull            With --check-updates, run git pull --ff-only when behind.'
}

message() {
    local key="$1"
    shift || true
    case "$key" in
        menu_title)      punchi_gettext_line 'What would you like to do?' ;;
        menu_primary)    punchi_ui_write_styled_line heading 1 "$(punchi_gettext 'Primary actions')" ;;
        menu_maintenance) punchi_ui_write_styled_line heading 1 "$(punchi_gettext 'Maintenance')" ;;
        menu_settings)   punchi_ui_write_styled_line heading 1 "$(punchi_gettext 'Settings and help')" ;;
        menu_opt1)       punchi_ui_write_styled_line success 1 "$(punchi_gettext '  [1] Build and install locally (Recommended)')" ;;
        menu_opt2)       punchi_gettext_line '  [2] Build .plasmoid package only (no install)' ;;
        menu_opt3)       punchi_gettext_line '  [3] Update from the newest universal package in dist/' ;;
        menu_opt4)       punchi_gettext_line '  [4] Update from the Git repository (git pull)' ;;
        menu_opt5)       punchi_gettext_line '  [5] Install an existing .plasmoid package from a path' ;;
        menu_opt6)       punchi_gettext_line '  [6] Uninstall the plasmoid from this system' ;;
        menu_opt7)       punchi_gettext_line '  [7] Restart Plasma Shell only' ;;
        menu_opt8)       punchi_gettext_line '  [8] Configure build concurrency (Safe / Balanced / Custom)' ;;
        menu_opt9)       punchi_gettext_line '  [9] Check system build dependencies' ;;
        menu_opt10)      punchi_gettext_line '  [10] Help (show CLI options)' ;;
        menu_opt11)      punchi_gettext_line '  [11] Exit' ;;
        menu_prompt)     punchi_gettext 'Select an option [1-11]: ' ;;
        git_checking)    punchi_gettext_line '==> Checking the Git repository for updates...' ;;
        git_not_checkout) punchi_gettext_line 'Error: this installation is not a Git checkout. Use --update to install a .plasmoid package.' >&2 ;;
        git_dirty)       punchi_gettext_line 'Error: the Git worktree has local changes. Commit or stash them before updating.' >&2 ;;
        git_updated)     punchi_gettext_format 'Repository updated: %s -> %s.\n' "${1:-unknown}" "${2:-unknown}" ;;
        git_up_to_date)  punchi_gettext_format 'Already up to date: %s.\n' "${1:-unknown}" ;;
        prompt_git_build) punchi_gettext 'Build and install the updated source now? [Y/n]: ' ;;
        git_update_failed) punchi_gettext_line 'Error: Git update failed. Check the remote and your network connection.' >&2 ;;
        update_check_git_required) punchi_gettext_line 'Error: update checks require git. Install git and try again.' >&2 ;;
        update_check_no_upstream) punchi_gettext_format 'Error: the Git checkout has no upstream branch. Set one with: git branch --set-upstream-to=origin/main %s\n' "${1:-main}" >&2 ;;
        update_check_fetch_failed) punchi_gettext_format 'Error: could not fetch from %s. Check the network and try again.\n' "${1:-origin}" >&2 ;;
        update_check_versions) punchi_gettext_format 'Local version: %s\nRemote version: %s\n' "${1:-unknown}" "${2:-unknown}" ;;
        update_check_installed) punchi_gettext_format 'Installed version: %s\n' "${1:-unknown}" ;;
        update_check_installed_none) punchi_gettext_line 'Installed version: not found' ;;
        update_check_modified) punchi_gettext_format 'The checkout has %s modified file(s); pulling may conflict.\n' "${1:-0}" ;;
        update_check_behind) punchi_gettext_format 'The checkout is %s commit(s) behind %s.\n' "${1:-0}" "${2:-origin/main}" ;;
        update_check_ahead) punchi_gettext_format 'The checkout is %s commit(s) ahead of %s; no newer remote commit was found.\n' "${1:-0}" "${2:-origin/main}" ;;
        update_check_current) punchi_gettext_format 'The checkout matches %s.\n' "${1:-origin/main}" ;;
        prompt_check_updates_pull) punchi_gettext 'Update the checkout now with git pull --ff-only? [y/N]: ' ;;
        update_check_pull_hint) punchi_gettext_line 'To update, run: ./scripts-user/setup.sh --check-updates --pull' ;;
        prompt_restart)  punchi_gettext 'Restart Plasma Shell now to apply the changes? [Y/n]: ' ;;
        prompt_uninstall_restart) punchi_gettext 'Restart Plasma Shell now to finish uninstalling? [Y/n]: ' ;;
        prompt_package)  punchi_gettext 'Enter the path to a .plasmoid package: ' ;;
        restart_skipped) punchi_gettext_line 'Plasma Shell restart skipped. Log out and back in or restart Plasma later.' ;;
        start_build)     punchi_gettext_line '==> Building the native QML module without developer tests...' ;;
        start_uninstall) punchi_gettext_line '==> Uninstalling Punchi Dock Remastered...' ;;
        uninstall_done)  punchi_gettext_line '==> Plasmoid uninstalled successfully.' ;;
        uninstall_none)  punchi_gettext_line 'Notice: No local installation was found.' ;;
        build_only_done) punchi_gettext_format 'Local package created without installation: %s\n' "${1:-}" ;;
        invalid_choice)  punchi_gettext_format "Error: Invalid menu option: '%s'\n" "${1:-}" >&2 ;;
        cancelled)       punchi_gettext_line 'Operation cancelled.' ;;
        *)               echo "Internal error: unknown message key: $key" >&2; return 2 ;;
    esac
}

die() {
    punchi_gettext_format 'Error: %s\n' "$*" >&2
    exit 1
}

resolve_data_root() {
    punchi_qt6_writable_data_root "$HOME/.local/share"
}

safe_label_component() {
    local value="${1:-unknown}"
    value="${value//[^[:alnum:]._-]/_}"
    printf '%s\n' "${value:-unknown}"
}

project_version() {
    awk -F '"' '/"Version"[[:space:]]*:/ { print $4; exit }' "$PROJECT_ROOT/metadata.json"
}

system_display_name() {
    local distribution_name="Linux"
    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        source /etc/os-release
        distribution_name="${PRETTY_NAME:-${NAME:-${ID:-Linux}}}"
    fi
    punchi_ui_sanitize_text "$distribution_name"
}

show_setup_header() {
    local package_version=""
    local distribution_name=""
    local architecture=""
    local ram_display=""
    local cpu_cores=""
    local current_jobs=""
    local environment_line=""
    local resources_line=""

    package_version="$(project_version)"
    distribution_name="$(system_display_name)"
    architecture="$(uname -m)"
    ram_display="$(punchi_format_ram_display "$(punchi_detect_total_ram_mb)")"
    cpu_cores="$(punchi_detect_cpu_cores)"
    current_jobs="$(punchi_get_concurrency_level)"
    environment_line="$(punchi_gettext_format 'Version %s | %s | %s' \
        "${package_version:-unknown}" "$distribution_name" "$architecture")"
    resources_line="$(punchi_gettext_format 'RAM %s | CPU cores %s | Build jobs %s' \
        "$ram_display" "$cpu_cores" "$current_jobs")"

    punchi_ui_render_header 1 \
        "$(punchi_gettext 'Punchi Dock Remastered · Setup')" \
        "$environment_line" \
        "$resources_line"
}

local_platform_label() {
    local distribution_id="linux"
    local distribution_version=""

    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        source /etc/os-release
        distribution_id="${ID:-linux}"
        distribution_version="${VERSION_ID:-}"
    fi

    local id_comp=""
    local ver_comp=""
    local arch_comp=""
    id_comp="$(safe_label_component "$distribution_id")"
    arch_comp="$(safe_label_component "$(uname -m)")"
    if [[ -n "$distribution_version" && "$distribution_version" != "unknown" ]]; then
        ver_comp="$(safe_label_component "$distribution_version")"
        printf '%s%s-%s\n' "$id_comp" "$ver_comp" "$arch_comp"
    else
        printf '%s-%s\n' "$id_comp" "$arch_comp"
    fi
}

resolve_user_build_dir() {
    local platform_label=""
    platform_label="$(local_platform_label)"
    printf '%s
' "${XDG_CACHE_HOME:-$HOME/.cache}/punchi-dock-remastered/user-local-${platform_label}"
}

punchi_os_release_path() {
    printf '%s\n' "${PUNCHI_OS_RELEASE_FILE:-/etc/os-release}"
}

punchi_detect_user_distro() {
    local distro_id="unknown"
    local os_release_path=""
    os_release_path="$(punchi_os_release_path)"
    if [[ -r "$os_release_path" ]]; then
        # shellcheck disable=SC1090,SC1091
        source "$os_release_path"
        distro_id="${ID:-${NAME:-unknown}}"
        distro_id="${distro_id:-unknown}"
    fi
    printf '%s\n' "$distro_id" | tr '[:upper:]' '[:lower:]'
}

punchi_detect_user_distro_like() {
    local distro_like=""
    local os_release_path=""
    os_release_path="$(punchi_os_release_path)"
    if [[ -r "$os_release_path" ]]; then
        # shellcheck disable=SC1090,SC1091
        source "$os_release_path"
        distro_like="${ID_LIKE:-}"
    fi
    printf '%s\n' "$distro_like" | tr '[:upper:]' '[:lower:]'
}

punchi_user_distro_family() {
    local distro_id="${1:-unknown}"
    local distro_like="${2:-}"

    case "$distro_id" in
        *neon*|*debian*|*ubuntu*|*kubuntu*|*pop*|*mint*)
            printf 'debian\n'
            ;;
        *arch*|*manjaro*|*endeavouros*|*garuda*|*artix*|*cachyos*)
            printf 'arch\n'
            ;;
        *fedora*|*rhel*|*nobara*|*centos*)
            printf 'fedora\n'
            ;;
        *)
            case " $distro_like " in
                *arch*)
                    printf 'arch\n'
                    ;;
                *debian*|*ubuntu*)
                    printf 'debian\n'
                    ;;
                *fedora*|*rhel*)
                    printf 'fedora\n'
                    ;;
                *)
                    printf 'unsupported\n'
                    ;;
            esac
            ;;
    esac
}

punchi_missing_deb_packages() {
    local package_name=""
    for package_name in "$@"; do
        if ! dpkg-query -W -f='${Status}' "$package_name" 2>/dev/null | grep -qx 'install ok installed'; then
            printf '%s\n' "$package_name"
        fi
    done
}

punchi_debian_missing_dependencies() {
    local distro_id="${1:-}"
    local activities_dev_package="libplasmaactivities-dev"
    if [[ "$distro_id" == *neon* ]]; then
        activities_dev_package="plasma-activities-dev"
    fi

    local -a deb_pkgs=(
        binutils
        build-essential
        cmake
        extra-cmake-modules
        gettext
        kpackagetool6
        pkg-config
        qt6-base-dev
        qt6-declarative-dev
        qt6-shader-baker
        libplasma-dev
        "$activities_dev_package"
        libplasmaactivitiesstats-dev
        libpipewire-0.3-dev
        libkf6config-dev
        libkf6i18n-dev
        libkf6kio-dev
        unzip
        zip
    )
    punchi_missing_deb_packages "${deb_pkgs[@]}"
}

punchi_user_missing_dependencies() {
    local distro_id=""
    local distro_like=""
    local distro_family=""
    distro_id="$(punchi_detect_user_distro)"
    distro_like="$(punchi_detect_user_distro_like)"
    distro_family="$(punchi_user_distro_family "$distro_id" "$distro_like")"
    local -a missing=()

    case "$distro_family" in
        arch)
            local -a arch_pkgs=(
                base-devel
                cmake
                extra-cmake-modules
                qt6-base
                qt6-declarative
                qt6-shadertools
                plasma-workspace
                plasma-activities
                plasma-activities-stats
                pipewire
                kconfig
                ki18n
                kio
                kpackage
                kservice
                unzip
                zip
            )
            for pkg in "${arch_pkgs[@]}"; do
                if ! pacman -Qq "$pkg" >/dev/null 2>&1 && ! pacman -Qg "$pkg" >/dev/null 2>&1; then
                    missing+=("$pkg")
                fi
            done
            if (( ${#missing[@]} > 0 )); then
                printf 'distro:arch\n'
                printf '%s\n' "${missing[@]}"
            fi
            ;;
        debian)
            mapfile -t missing < <(punchi_debian_missing_dependencies "$distro_id")
            if (( ${#missing[@]} > 0 )); then
                printf 'distro:debian\n'
                printf '%s\n' "${missing[@]}"
            fi
            ;;
        fedora)
            local -a fedora_pkgs=(
                binutils
                gcc-c++
                cmake
                extra-cmake-modules
                gettext
                pkgconf-pkg-config
                qt6-qtbase-devel
                qt6-qtdeclarative-devel
                qt6-qtshadertools
                plasma-workspace-devel
                plasma-activities-devel
                plasma-activities-stats-devel
                pipewire-devel
                kf6-kconfig-devel
                kf6-ki18n-devel
                kf6-kio-devel
                kf6-kpackage
                unzip
                zip
            )
            for pkg in "${fedora_pkgs[@]}"; do
                if ! rpm -q "$pkg" >/dev/null 2>&1; then
                    missing+=("$pkg")
                fi
            done
            if (( ${#missing[@]} > 0 )); then
                printf 'distro:fedora\n'
                printf '%s\n' "${missing[@]}"
            fi
            ;;
        *)
            printf 'distro:unsupported\n'
            printf '%s\n' "${distro_id:-unknown}"
            ;;
    esac
}

punchi_check_and_report_dependencies() {
    local raw_output=()
    mapfile -t raw_output < <(punchi_user_missing_dependencies)

    if (( ${#raw_output[@]} == 0 )); then
        echo "==> All required build packages are already installed for your distribution." >&2
        return 0
    fi

    local distro_type="${raw_output[0]}"
    if [[ "$distro_type" == "distro:unsupported" ]]; then
        punchi_gettext_format 'Automatic dependency checks are not available for %s. Install the build dependencies manually or use the documented package list.\n' \
            "${raw_output[1]:-unknown}" >&2
        return 1
    fi
    local missing_pkgs=("${raw_output[@]:1}")

    echo "==> Notice: Missing build dependencies detected:" >&2
    for pkg in "${missing_pkgs[@]}"; do
        echo "  - $pkg" >&2
    done
    echo "" >&2

    local install_cmd=""
    case "$distro_type" in
        distro:arch)
            install_cmd="sudo pacman -S --needed ${missing_pkgs[*]}"
            ;;
        distro:debian)
            install_cmd="sudo apt-get update && sudo apt-get install ${missing_pkgs[*]}"
            ;;
        distro:fedora)
            install_cmd="sudo dnf install ${missing_pkgs[*]}"
            ;;
    esac

    if [[ -n "$install_cmd" ]] && [[ -t 0 ]]; then
        echo "To install missing packages automatically with sudo:" >&2
        echo "  $install_cmd" >&2
        echo "" >&2
        local answer=""
        read -r -p "¿Deseas instalar las dependencias faltantes ahora con sudo? [S/n]: " answer || true
        case "${answer:-s}" in
            s|S|y|Y|si|Si|yes|Yes|"")
                echo "==> Installing build dependencies with sudo..." >&2
                if eval "$install_cmd"; then
                    echo "==> Dependencies successfully installed." >&2
                    return 0
                else
                    echo "Error: Failed to install dependencies." >&2
                    return 1
                fi
                ;;
            *)
                echo "Skipping automatic installation. Please install the packages manually." >&2
                ;;
        esac
    else
        echo "To install the missing dependencies on your system, run:" >&2
        echo "  $install_cmd" >&2
        echo "" >&2
    fi
}

required_commands_for_action() {
    local action="$1"
    case "$action" in
        build_only)
            printf '%s\n' cmake c++ msgfmt pkg-config readelf strip unzip zip
            ;;
        install)
            printf '%s\n' cmake c++ msgfmt pkg-config readelf strip unzip zip kpackagetool6
            ;;
        install_package)
            printf '%s\n' kpackagetool6
            ;;
        update)
            printf '%s\n' kpackagetool6 unzip
            ;;
        git_update)
            printf '%s\n' git
            ;;
        check_updates)
            printf '%s\n' git
            ;;
        uninstall|restart_plasma|check_deps)
            ;;
        *)
            die "unsupported action for dependency resolution: $action"
            ;;
    esac
}

require_action_commands() {
    local action="$1"
    local command_name=""
    local -a missing=()
    local -a required=()

    mapfile -t required < <(required_commands_for_action "$action")
    for command_name in "${required[@]}"; do
        command -v "$command_name" >/dev/null 2>&1 || missing+=("$command_name")
    done

    if (( ${#missing[@]} == 0 )); then
        return 0
    fi

    printf 'Commands required for %s are missing:\n' "$action" >&2
    printf '  - %s\n' "${missing[@]}" >&2
    echo "" >&2
    # The command list alone does not say how to install them, so report the
    # distribution packages that provide them before giving up.
    punchi_check_and_report_dependencies || true

    missing=()
    for command_name in "${required[@]}"; do
        command -v "$command_name" >/dev/null 2>&1 || missing+=("$command_name")
    done

    if (( ${#missing[@]} > 0 )); then
        printf 'Commands still missing for %s:\n' "$action" >&2
        printf '  - %s\n' "${missing[@]}" >&2
        return 1
    fi
}

run_command_with_transient_progress() {
    if [[ ! -t 2 || "${TERM:-}" == dumb ]] \
        || ! declare -F punchi_progress_run >/dev/null; then
        "$@" >&2
        return
    fi

    (
        local progress_log=""
        if progress_log="$(mktemp "${TMPDIR:-/tmp}/punchi-user-progress.XXXXXX.log")"; then
            trap 'rm -f -- "$progress_log"' EXIT
            (punchi_progress_run "$progress_log" "$@")
        else
            "$@"
        fi
    ) >&2
}

do_build_package() {
    local check_dependencies="${1:-1}"
    local package_version=""
    local platform_label=""
    local package_file=""
    local target_build_dir=""

    package_version="$(project_version)"
    [[ -n "$package_version" ]] || die "the package version could not be read from metadata.json"

    platform_label="$(local_platform_label)"
    package_file="$PROJECT_ROOT/dist/punchi-dock-remastered-${package_version}-${platform_label}-local-build.plasmoid"
    target_build_dir="$(resolve_user_build_dir)"

    # Sanity check: if CMakeCache.txt belongs to another directory or contains invalid tool paths, clear target_build_dir
    if [[ -f "$target_build_dir/CMakeCache.txt" ]]; then
        local cached_src=""
        cached_src="$(grep '^CMAKE_HOME_DIRECTORY:' "$target_build_dir/CMakeCache.txt" | cut -d'=' -f2 || true)"
        if [[ "$cached_src" != "$PROJECT_ROOT" ]]; then
            rm -rf "$target_build_dir"
            echo "==> Stale CMake cache cleared: $target_build_dir" >&2
        fi
    fi

    if (( check_dependencies == 1 )); then
        punchi_check_and_report_dependencies || true
    fi

    message start_build >&2
    printf 'Package output: %s

' "${package_file#"$PROJECT_ROOT/"}" >&2

    run_command_with_transient_progress env \
        PUNCHI_PACKAGE_CORE=1 \
        PUNCHI_PACKAGE_VALIDATION_MODE=minimal \
        PUNCHI_PROGRESS_PRESENTATION=dynamic \
        BUILD_DIR="$target_build_dir" \
        PACKAGE_BUILD_TYPE=Release \
        PACKAGE_OUTPUT_FILE="$package_file" \
        "$LIB_DIR/package-plasmoid.sh"

    [[ -f "$package_file" ]] || die "the build completed without creating the expected package: $package_file"
    printf '%s
' "$package_file"
}

run_build_package_flow() {
    local package_file=""
    local platform_detail=""
    local package_detail=""
    local total=3

    platform_detail="$(system_display_name) | $(uname -m)"
    punchi_ui_render_phase 2 1 "$total" success \
        "$(punchi_gettext 'Environment')" \
        "$(punchi_gettext 'Completed')" \
        "$platform_detail"

    punchi_ui_render_phase 2 2 "$total" active \
        "$(punchi_gettext 'Dependency check')" \
        "$(punchi_gettext 'In progress')"
    if punchi_check_and_report_dependencies; then
        punchi_ui_render_phase 2 2 "$total" success \
            "$(punchi_gettext 'Dependency check')" \
            "$(punchi_gettext 'Reviewed')"
    else
        punchi_ui_render_phase 2 2 "$total" warning \
            "$(punchi_gettext 'Dependency check')" \
            "$(punchi_gettext 'Needs attention')"
    fi

    punchi_ui_render_phase 2 3 "$total" active \
        "$(punchi_gettext 'Build package')" \
        "$(punchi_gettext 'In progress')"
    package_file="$(do_build_package 0)"
    package_detail="${package_file#"$PROJECT_ROOT/"}"
    punchi_ui_render_phase 2 3 "$total" success \
        "$(punchi_gettext 'Build package')" \
        "$(punchi_gettext 'Completed')" \
        "$package_detail"

    printf '%s\n' "$package_file"
}

ask_restart_plasma() {
    local prompt_key="${1:-prompt_restart}"
    local answer=""

    if (( NO_RESTART == 1 )); then
        message restart_skipped
        return 0
    fi
    if (( AUTO_YES == 1 )); then
        punchi_restart_plasma_shell
        return
    fi

    message "$prompt_key"
    read -r answer || true
    case "$answer" in
        [yY]|[sS]|[jJ]|""|[yY][eE][sS]|[sS][iI][mM]|[jJ][aA])
            punchi_restart_plasma_shell
            ;;
        *)
            message restart_skipped
            ;;
    esac
}

do_install_package() {
    local package_file="$1"
    local prompt_for_restart="${2:-1}"

    [[ -f "$package_file" ]] || die "package file not found: $package_file"

    if (( NO_RESTART == 1 || prompt_for_restart == 1 )); then
        "$SCRIPT_DIR/setup-universal.sh" --no-restart "$package_file"
        if (( prompt_for_restart == 1 )); then
            echo ""
            ask_restart_plasma prompt_restart
        fi
    else
        "$SCRIPT_DIR/setup-universal.sh" "$package_file"
    fi
}

ask_build_after_git_update() {
    local answer=""

    if (( AUTO_YES == 1 )); then
        return 0
    fi
    if [[ ! -t 0 ]]; then
        return 1
    fi

    message prompt_git_build
    read -r answer || return 1
    case "$answer" in
        [yY]|[sS]|[jJ]|""|[yY][eE][sS]|[sS][iI][mM]|[jJ][aA]) return 0 ;;
        *) return 1 ;;
    esac
}

do_git_update() {
    local prompt_for_restart="${1:-1}"
    local previous_version=""
    local current_version=""
    local previous_head=""
    local current_head=""
    local package_file=""

    message git_checking

    if ! git -C "$PROJECT_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        message git_not_checkout
        return 1
    fi

    if [[ -n "$(git -C "$PROJECT_ROOT" status --porcelain --untracked-files=no)" ]]; then
        message git_dirty
        return 1
    fi

    previous_version="$(project_version)"
    previous_head="$(git -C "$PROJECT_ROOT" rev-parse HEAD 2>/dev/null || true)"

    if ! git -C "$PROJECT_ROOT" pull --ff-only; then
        message git_update_failed
        return 1
    fi

    current_version="$(project_version)"
    current_head="$(git -C "$PROJECT_ROOT" rev-parse HEAD 2>/dev/null || true)"

    if [[ -n "$previous_head" && "$previous_head" == "$current_head" ]]; then
        message git_up_to_date "${current_version:-unknown}"
    else
        message git_updated "${previous_version:-unknown}" "${current_version:-unknown}"
    fi

    if ask_build_after_git_update; then
        package_file="$(run_build_package_flow)"
        do_install_package "$package_file" "$prompt_for_restart"
    fi
}

do_uninstall() {
    local prompt_for_restart="${1:-1}"
    local data_root=""
    local install_dir=""
    local removed=0

    data_root="$(resolve_data_root)"
    [[ -n "$data_root" && "$data_root" != "/" ]] || die "could not resolve a safe user data directory"
    install_dir="$data_root/plasma/plasmoids/$PLUGIN_ID"

    message start_uninstall
    if command -v kpackagetool6 >/dev/null 2>&1 \
        && kpackagetool6 --type Plasma/Applet -r "$PLUGIN_ID" 2>/dev/null; then
        removed=1
    fi

    if [[ -d "$install_dir" ]]; then
        [[ "$install_dir" == "$data_root/plasma/plasmoids/$PLUGIN_ID" ]] \
            || die "refusing to remove an unexpected installation path: $install_dir"
        rm -rf -- "$install_dir"
        removed=1
    fi

    if (( removed == 0 )); then
        message uninstall_none
        return 0
    fi

    message uninstall_done
    echo ""
    if (( prompt_for_restart == 1 )); then
        ask_restart_plasma prompt_uninstall_restart
    elif (( AUTO_YES == 1 && NO_RESTART == 0 )); then
        punchi_restart_plasma_shell
    else
        message restart_skipped
    fi
}

set_primary_action() {
    local action="$1"
    local option="$2"

    if [[ -n "$ACTION" ]]; then
        die "primary actions cannot be combined: $ACTION_OPTION and $option"
    fi
    ACTION="$action"
    ACTION_OPTION="$option"
}

parse_args() {
    while (( $# > 0 )); do
        case "$1" in
            --install)
                set_primary_action install "$1"
                shift
                ;;
            --build-only|--package)
                set_primary_action build_only "$1"
                shift
                ;;
            --update)
                set_primary_action update "$1"
                shift
                ;;
            --git-update)
                set_primary_action git_update "$1"
                shift
                ;;
            --check-updates|--updates)
                set_primary_action check_updates "$1"
                shift
                ;;
            --pull)
                PULL_UPDATES=1
                shift
                ;;
            --check-deps)
                set_primary_action check_deps "$1"
                shift
                ;;
            --uninstall)
                set_primary_action uninstall "$1"
                shift
                ;;
            --restart-plasma)
                set_primary_action restart_plasma "$1"
                shift
                ;;
            --no-restart)
                NO_RESTART=1
                shift
                ;;
            -y|--yes)
                AUTO_YES=1
                shift
                ;;
            --lang)
                shift 2
                ;;
            --lang=*)
                shift
                ;;
            -j|--jobs|--parallel)
                (( $# >= 2 )) || die "$1 requires a positive integer argument"
                punchi_set_concurrency_level "$2" || die "invalid number of parallel jobs: $2"
                shift 2
                ;;
            -j=*|--jobs=*|--parallel=*)
                punchi_set_concurrency_level "${1#*=}" || die "invalid number of parallel jobs: ${1#*=}"
                shift
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *.plasmoid)
                set_primary_action install_package "$1"
                TARGET_PACKAGE="$1"
                shift
                ;;
            *)
                show_help >&2
                die "unknown option: $1"
                ;;
        esac
    done

    if [[ "$ACTION" == "restart_plasma" && "$NO_RESTART" == "1" ]]; then
        die "--restart-plasma cannot be combined with --no-restart"
    fi
    if (( PULL_UPDATES == 1 )) && [[ "$ACTION" != "check_updates" ]]; then
        die "--pull requires --check-updates"
    fi
}

interactive_menu() {
    local choice=""
    local package_file=""
    local target_package=""

    while true; do
        echo ""
        show_setup_header
        echo ""
        message menu_title
        echo ""
        message menu_primary
        message menu_opt1
        message menu_opt2
        message menu_opt3
        message menu_opt4
        message menu_opt5
        echo ""
        message menu_maintenance
        message menu_opt6
        message menu_opt7
        echo ""
        message menu_settings
        message menu_opt8
        message menu_opt9
        message menu_opt10
        message menu_opt11
        echo ""
        message menu_prompt

        read -r choice || break
        case "$choice" in
            1)
                require_action_commands install
                package_file="$(run_build_package_flow)"
                do_install_package "$package_file" 1
                break
                ;;
            2)
                require_action_commands build_only
                package_file="$(run_build_package_flow)"
                echo ""
                message build_only_done "$package_file"
                break
                ;;
            3)
                require_action_commands update
                "$SCRIPT_DIR/setup-universal.sh" --no-restart
                echo ""
                ask_restart_plasma prompt_restart
                break
                ;;
            4)
                require_action_commands git_update
                do_git_update 1
                break
                ;;
            5)
                message prompt_package
                read -r target_package || break
                require_action_commands install_package
                if [[ -n "$target_package" ]]; then
                    do_install_package "$target_package" 1
                else
                    message cancelled
                fi
                break
                ;;
            6)
                do_uninstall 1
                break
                ;;
            7)
                punchi_restart_plasma_shell
                break
                ;;
            8)
                punchi_configure_build_concurrency_interactive
                ;;
            9)
                echo ""
                punchi_check_and_report_dependencies
                ;;
            10)
                echo ""
                show_help
                ;;
            11|[qQ])
                message cancelled
                break
                ;;
            *)
                message invalid_choice "$choice"
                ;;
        esac
    done
}

main() {
    local package_file=""

    punchi_scan_setup_language_option "$@" || exit 1
    punchi_prepare_setup_localization "$PROJECT_ROOT"
    parse_args "$@"
    (( EUID != 0 )) || die "run this script as the Plasma desktop user, not with sudo"

    if [[ -z "$ACTION" ]]; then
        interactive_menu
        return 0
    fi

    show_setup_header
    echo ""
    require_action_commands "$ACTION"
    case "$ACTION" in
        build_only)
            package_file="$(run_build_package_flow)"
            echo ""
            message build_only_done "$package_file"
            ;;
        install)
            package_file="$(run_build_package_flow)"
            do_install_package "$package_file" 0
            ;;
        check_deps)
            punchi_check_and_report_dependencies
            ;;
        install_package)
            do_install_package "$TARGET_PACKAGE" 0
            ;;
        update)
            local -a update_arguments=()
            if (( NO_RESTART == 1 )); then
                update_arguments+=(--no-restart)
            fi
            if (( AUTO_YES == 1 )); then
                update_arguments+=(--yes)
            fi
            "$SCRIPT_DIR/setup-universal.sh" "${update_arguments[@]}"
            ;;
        git_update)
            do_git_update 0
            ;;
        check_updates)
            punchi_check_updates "$PULL_UPDATES" 0
            ;;
        uninstall)
            do_uninstall 1
            ;;
        restart_plasma)
            punchi_restart_plasma_shell
            ;;
    esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
