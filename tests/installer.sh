#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work/home" XDG_STATE_HOME="$work/state" PATH="$work/bin:$PATH"
unset NABIL_BACKUP_DIR
mkdir -p "$work/bin" "$HOME/.config/gtk-3.0" "$HOME/.config/Code/User"
for cmd in systemd-run plasmashell kwriteconfig6 qdbus6 systemctl plasma-apply-colorscheme plasma-apply-desktoptheme sudo; do
  cat > "$work/bin/$cmd" <<'STUB'
#!/usr/bin/env bash
echo "${0##*/} $*" >> "$HOME/events"
case "${0##*/}" in
  qdbus6) echo 4 ;;
  systemd-run) touch "$HOME/focus" ;;
  systemctl)
    if [[ "$*" == *nabil-ember-focus.service ]]; then
      if [[ "$*" == *is-active* ]]; then test -e "$HOME/focus"; exit $?; fi
      if [[ "$*" == *stop* ]]; then rm -f "$HOME/focus"; fi
    fi ;;
  sudo) exit 1 ;;
  plasma-apply-colorscheme) exit "${FAIL_THEME:-0}" ;;
esac
STUB
  chmod +x "$work/bin/$cmd"
done
echo original > "$HOME/.config/gtk-3.0/gtk.css"
echo '# local' > "$HOME/.bashrc"
echo '{ /* keep */ "other": ["https://example.org",], }' > "$HOME/.config/Code/User/settings.json"
cp "$HOME/.config/Code/User/settings.json" "$work/original"
./install.sh --dry-run
test ! -e "$XDG_STATE_HOME"
if ./install.sh --theme=invalid --yes; then exit 1; fi
if FAIL_THEME=1 ./install.sh --yes --with-vscode; then exit 1; fi
grep -q 'systemctl --user start plasma-plasmashell.service' "$HOME/events"
./install.sh --yes --with-vscode
grep -q 'keep' "$HOME/.config/Code/User/settings.json"
grep -Eq '^plugin=(AndromedaLauncher|org\.kde\.plasma\.kickoff)$' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
cli="$HOME/.local/bin/nabil-os"
layout="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
if grep -Eq '^plugin=(nabil\.sweetneon\.hud|org\.kde\.plasma\.panelspacer)$' "$layout"; then exit 1; fi
for value in thickness=48 panelLengthMode=1; do
  test "$(grep -Fxc "$value" "$HOME/.config/plasmashellrc")" = 2
done
grep -Eq '^plugin=(KdeControlStation|nabil\.ember\.controlcenter)$' "$layout"
for widget in sweetneon.clock crimson.media; do
  grep -Fqx "plugin=nabil.$widget" "$layout"
done
test -f "$HOME/.local/share/nabil-ember/settings/Settings.qml"
"$cli" gaming on
"$cli" gaming on
"$cli" focus on
"$cli" accent '#55aaff'
"$cli" ui-state > "$work/ui"
diff -u <(printf 'ember\nlow\non\non\non\n') <(head -5 "$work/ui")
"$cli" theme ice
grep -q -- '--accent-color #55aaff' "$HOME/events"
"$cli" focus off
"$cli" gaming off
"$cli" accent off
"$cli" theme ember
"$cli" ui-state > "$work/ui"
diff -u <(printf 'ember\nbalanced\noff\noff\noff\n') <(head -5 "$work/ui")
"$cli" backup demo
"$cli" theme minimal
"$cli" restore demo
cmp theme/gtk-3.0/gtk.css "$HOME/.config/gtk-3.0/gtk.css"
cmp theme/wallpapers/P3.png "$HOME/Pictures/Wallpapers/P3.png"
./uninstall.sh --yes
grep -qx original "$HOME/.config/gtk-3.0/gtk.css"
cmp "$work/original" "$HOME/.config/Code/User/settings.json"
test ! -e "$HOME/.config/kdeglobals"
test ! -e "$cli"
test ! -e "$HOME/Pictures/Wallpapers/P3.png"
test ! -e "$XDG_STATE_HOME/nabil-ember/state.env"
diff -u <(echo '# local') "$HOME/.bashrc"
