# Crimson Ember (Nabil Signature Edition) Bash Prompt & Mini Fetch
# Palette: Crimson Red #EF2929, Deep Red #8D080D, Orange Glow #FF651C, Charcoal Black #151419

__sweet_neon_git_info() {
    local branch dirty=""
    branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null) || return
    if ! git diff --quiet --ignore-submodules -- 2>/dev/null || ! git diff --cached --quiet --ignore-submodules -- 2>/dev/null; then
        dirty="*"
    fi
    printf ' \001\e[38;2;126;120;130m\002on \001\e[1;38;2;255;101;28m\002%s\001\e[1;38;2;239;41;41m\002%s\001\e[0m\002' "$branch" "$dirty"
}

__sweet_neon_prompt() {
    local exit_code=$?
    local c_deep='\[\e[38;2;141;8;13m\]'
    local c_crim='\[\e[1;38;2;239;41;41m\]'
    local c_orng='\[\e[1;38;2;255;101;28m\]'
    local c_dim='\[\e[38;2;126;120;130m\]'
    local c_rst='\[\e[0m\]'

    local status_badge=""
    local arrow_color="$c_orng"
    if [ "$exit_code" -ne 0 ]; then
        status_badge=" ${c_crim}[✘ ${exit_code}]${c_rst}"
        arrow_color="$c_crim"
    fi

    local git_part
    git_part=$(__sweet_neon_git_info)

    PS1="\n${c_deep}╭─${c_rst} ${c_crim}\u${c_rst} ${c_dim}in${c_rst} ${c_orng}\w${c_rst}${git_part}${status_badge}\n${c_deep}╰─${arrow_color}❯${c_rst} "
}

if [[ $- == *i* ]]; then
    PROMPT_COMMAND="__sweet_neon_prompt"
fi

neonfetch() {
    local deep='\e[38;2;141;8;13m'
    local crim='\e[1;38;2;239;41;41m'
    local orng='\e[1;38;2;255;101;28m'
    local charc='\e[38;2;70;66;82m'
    local dim='\e[38;2;156;149;158m'
    local rst='\e[0m'

    local os_name plasma_ver kernel uptime_str ram_str
    os_name=$(grep '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d'"' -f2)
    plasma_ver=$(plasmashell --version 2>/dev/null | awk '{print $2}')
    kernel=$(uname -r)
    uptime_str=$(uptime -p 2>/dev/null | sed 's/^up //')
    ram_str=$(free -h | awk '/^Mem:/ {print $3 " / " $2}')

    echo -e ""
    echo -e "  ${crim}╭───────────────────────────────╮${rst}"
    echo -e "  ${crim}│${rst}  ${orng}${USER}${dim}@${crim}$(hostname)${rst}"
    echo -e "  ${deep}├───────────────────────────────┤${rst}"
    echo -e "  ${deep}│${rst}  ${orng}OS     ${dim}»${rst} ${os_name:-Ubuntu}"
    echo -e "  ${deep}│${rst}  ${orng}DE     ${dim}»${rst} KDE Plasma ${plasma_ver:-6}"
    echo -e "  ${deep}│${rst}  ${orng}Theme  ${dim}»${rst} Nabil Ember"
    echo -e "  ${deep}│${rst}  ${orng}Kernel ${dim}»${rst} ${kernel}"
    echo -e "  ${deep}│${rst}  ${orng}Uptime ${dim}»${rst} ${uptime_str}"
    echo -e "  ${deep}│${rst}  ${orng}Memory ${dim}»${rst} ${ram_str}"
    echo -e "  ${deep}│${rst}  ${orng}Colors ${dim}»${rst} ${crim}● ${deep}● ${orng}● ${charc}●${rst}"
    echo -e "  ${crim}╰───────────────────────────────╯${rst}"
    echo -e ""
}
