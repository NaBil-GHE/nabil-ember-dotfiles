# Sweet Neon 2.0 Bash Prompt & Mini Fetch
# Palette: Magenta #C50ED2 / #E65CF0, Cyan #00C1E4, Mint #71F79F, Coral #ED254E, Amber #FDBC4B

__sweet_neon_git_info() {
    local branch dirty=""
    branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null) || return
    if ! git diff --quiet --ignore-submodules -- 2>/dev/null || ! git diff --cached --quiet --ignore-submodules -- 2>/dev/null; then
        dirty="*"
    fi
    printf ' \001\e[38;2;102;106;115m\002on \001\e[1;38;2;113;247;159m\002%s\001\e[1;38;2;253;188;75m\002%s\001\e[0m\002' "$branch" "$dirty"
}

__sweet_neon_prompt() {
    local exit_code=$?
    local c_mag='\[\e[38;2;197;14;210m\]'
    local c_mag_b='\[\e[1;38;2;230;92;240m\]'
    local c_cyan='\[\e[1;38;2;0;193;228m\]'
    local c_dim='\[\e[38;2;102;106;115m\]'
    local c_red='\[\e[1;38;2;237;37;78m\]'
    local c_rst='\[\e[0m\]'

    local status_badge=""
    local arrow_color="$c_mag_b"
    if [ "$exit_code" -ne 0 ]; then
        status_badge=" ${c_red}[✘ ${exit_code}]${c_rst}"
        arrow_color="$c_red"
    fi

    local git_part
    git_part=$(__sweet_neon_git_info)

    PS1="\n${c_mag}╭─${c_rst} ${c_mag_b}\u${c_rst} ${c_dim}in${c_rst} ${c_cyan}\w${c_rst}${git_part}${status_badge}\n${c_mag}╰─${arrow_color}❯${c_rst} "
}

if [[ $- == *i* ]]; then
    PROMPT_COMMAND="__sweet_neon_prompt"
fi

neonfetch() {
    local mag='\e[38;2;197;14;210m'
    local magb='\e[1;38;2;230;92;240m'
    local cyan='\e[1;38;2;0;193;228m'
    local mint='\e[1;38;2;113;247;159m'
    local amber='\e[1;38;2;253;188;75m'
    local red='\e[1;38;2;237;37;78m'
    local dim='\e[38;2;148;155;168m'
    local rst='\e[0m'

    local os_name plasma_ver kernel uptime_str ram_str
    os_name=$(grep '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d'"' -f2)
    plasma_ver=$(plasmashell --version 2>/dev/null | awk '{print $2}')
    kernel=$(uname -r)
    uptime_str=$(uptime -p 2>/dev/null | sed 's/^up //')
    ram_str=$(free -h | awk '/^Mem:/ {print $3 " / " $2}')

    echo -e ""
    echo -e "  ${magb}╭──────────────────────────────╮${rst}"
    echo -e "  ${magb}│${rst}  ${cyan}${USER}${dim}@${magb}$(hostname)${rst}"
    echo -e "  ${magb}├──────────────────────────────┤${rst}"
    echo -e "  ${mag}│${rst}  ${cyan}OS     ${dim}»${rst} ${os_name:-Ubuntu}"
    echo -e "  ${mag}│${rst}  ${cyan}DE     ${dim}»${rst} KDE Plasma ${plasma_ver:-6}"
    echo -e "  ${mag}│${rst}  ${cyan}Theme  ${dim}»${rst} Sweet Neon 2.0 (Nabil-GHE)"
    echo -e "  ${mag}│${rst}  ${cyan}Kernel ${dim}»${rst} ${kernel}"
    echo -e "  ${mag}│${rst}  ${cyan}Uptime ${dim}»${rst} ${uptime_str}"
    echo -e "  ${mag}│${rst}  ${cyan}Memory ${dim}»${rst} ${ram_str}"
    echo -e "  ${mag}│${rst}  ${cyan}Colors ${dim}»${rst} ${magb}● ${cyan}● ${mint}● ${amber}● ${red}●${rst}"
    echo -e "  ${magb}╰──────────────────────────────╯${rst}"
    echo -e ""
}
