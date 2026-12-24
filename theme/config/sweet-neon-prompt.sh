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
    echo -e "  ${deep}│${rst}  ${orng}Theme  ${dim}»${rst} Nabil Ember (Liquid Glass)"
    echo -e "  ${deep}│${rst}  ${orng}Kernel ${dim}»${rst} ${kernel}"
    echo -e "  ${deep}│${rst}  ${orng}Uptime ${dim}»${rst} ${uptime_str}"
    echo -e "  ${deep}│${rst}  ${orng}Memory ${dim}»${rst} ${ram_str}"
    echo -e "  ${deep}│${rst}  ${orng}Colors ${dim}»${rst} ${crim}● ${deep}● ${orng}● ${charc}●${rst}"
    echo -e "  ${crim}╰───────────────────────────────╯${rst}"
    echo -e ""
}
