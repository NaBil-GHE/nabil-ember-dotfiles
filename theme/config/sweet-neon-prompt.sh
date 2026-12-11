# Obsidian Ice — Liquid Glass Bash Prompt & Mini Fetch
# Palette: Obsidian #0D1117, Ice Specular #E2F1FF, Ice Cyan #38BDF8, Electric Sky #60A5FA

__sweet_neon_git_info() {
    local branch dirty=""
    branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null) || return
    if ! git diff --quiet --ignore-submodules -- 2>/dev/null || ! git diff --cached --quiet --ignore-submodules -- 2>/dev/null; then
        dirty="*"
    fi
    printf ' \001\e[38;2;118;131;148m\002on \001\e[1;38;2;96;165;250m\002%s\001\e[1;38;2;226;241;255m\002%s\001\e[0m\002' "$branch" "$dirty"
}

__sweet_neon_prompt() {
    local exit_code=$?
    local c_navy='\[\e[38;2;56;189;248m\]'
    local c_ice='\[\e[1;38;2;226;241;255m\]'
    local c_sky='\[\e[1;38;2;96;165;250m\]'
    local c_dim='\[\e[38;2;118;131;148m\]'
    local c_err='\[\e[1;38;2;248;113;113m\]'
    local c_rst='\[\e[0m\]'

    local status_badge=""
    local arrow_color="$c_navy"
    if [ "$exit_code" -ne 0 ]; then
        status_badge=" ${c_err}[✘ ${exit_code}]${c_rst}"
        arrow_color="$c_err"
    fi

    local git_part
    git_part=$(__sweet_neon_git_info)

    PS1="\n${c_navy}╭─${c_rst} ${c_ice}\u${c_rst} ${c_dim}in${c_rst} ${c_sky}\w${c_rst}${git_part}${status_badge}\n${c_navy}╰─${arrow_color}❯${c_rst} "
}

if [[ $- == *i* ]]; then
    PROMPT_COMMAND="__sweet_neon_prompt"
fi

neonfetch() {
    local cyan='\e[1;38;2;56;189;248m'
    local sky='\e[1;38;2;96;165;250m'
    local ice='\e[1;38;2;226;241;255m'
    local deep='\e[38;2;30;58;95m'
    local dim='\e[38;2;148;163;184m'
    local rst='\e[0m'

    local os_name plasma_ver kernel uptime_str ram_str
    os_name=$(grep '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d'"' -f2)
    plasma_ver=$(plasmashell --version 2>/dev/null | awk '{print $2}')
    kernel=$(uname -r)
    uptime_str=$(uptime -p 2>/dev/null | sed 's/^up //')
    ram_str=$(free -h | awk '/^Mem:/ {print $3 " / " $2}')

    echo -e ""
    echo -e "  ${cyan}╭───────────────────────────────╮${rst}"
    echo -e "  ${cyan}│${rst}  ${ice}${USER}${dim}@${sky}$(hostname)${rst}"
    echo -e "  ${deep}├───────────────────────────────┤${rst}"
    echo -e "  ${deep}│${rst}  ${sky}OS     ${dim}»${rst} ${os_name:-Ubuntu}"
    echo -e "  ${deep}│${rst}  ${sky}DE     ${dim}»${rst} KDE Plasma ${plasma_ver:-6}"
    echo -e "  ${deep}│${rst}  ${sky}Theme  ${dim}»${rst} Obsidian Ice (Liquid Glass)"
    echo -e "  ${deep}│${rst}  ${sky}Kernel ${dim}»${rst} ${kernel}"
    echo -e "  ${deep}│${rst}  ${sky}Uptime ${dim}»${rst} ${uptime_str}"
    echo -e "  ${deep}│${rst}  ${sky}Memory ${dim}»${rst} ${ram_str}"
    echo -e "  ${deep}│${rst}  ${sky}Colors ${dim}»${rst} ${ice}● ${cyan}● ${sky}● ${deep}●${rst}"
    echo -e "  ${cyan}╰───────────────────────────────╯${rst}"
    echo -e ""
}
