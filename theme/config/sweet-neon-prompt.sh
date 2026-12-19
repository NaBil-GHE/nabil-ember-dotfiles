# Ember Glass — two-line prompt with one Git status query per command.
__sweet_neon_prompt() {
    local code=$? status branch changes
    local muted='\[\e[38;2;146;146;159m\]' reset='\[\e[0m\]'
    local accent='\[\e[38;2;255;53;71m\]' warm='\[\e[38;2;255;113;61m\]'
    local info="" arrow="$warm"
    if status=$(git --no-optional-locks status --porcelain=v1 --branch -uno 2>/dev/null); then
        branch=${status%%$'\n'*}
        branch=${branch#\#\# }
        __ember_branch=${branch%%...*}
        info="  ${muted}"'${__ember_branch}'
        if [[ "$status" == *$'\n'* ]]; then
            changes=${status#*$'\n'}
            info+=" ${warm}+$(wc -l <<< "$changes")"
        fi
    fi
    if (( code )); then info+="  ${accent}[$code]"; arrow="$accent"; fi
    PS1="\n${muted}╭─ ${accent}\u  ${reset}\w${info}${reset}\n${muted}╰─${arrow}❯${reset} "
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
