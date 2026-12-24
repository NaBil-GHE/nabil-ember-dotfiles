#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work/home with spaces ü" XDG_STATE_HOME="$work/state" PATH="$work/bin:$PATH"
unset NABIL_BACKUP_DIR
mkdir -p "$work/bin" "$HOME/.config/gtk-3.0" "$HOME/.config/Code/User"
mapfile -d '' -t wallpapers < <(find theme/wallpapers -maxdepth 1 -type f -print0 | sort -z)
test "${#wallpapers[@]}" -gt 0
check_wallpapers() {
  local wallpaper
  for wallpaper in "${wallpapers[@]}"; do
    cmp "$wallpaper" "$HOME/Pictures/Wallpapers/${wallpaper##*/}"
  done
}
for cmd in systemd-run kde-inhibit plasmashell plasma-apply-wallpaperimage kwriteconfig6 qdbus6 systemctl plasma-apply-colorscheme plasma-apply-desktoptheme sudo; do
  cat > "$work/bin/$cmd" <<'STUB'
#!/usr/bin/env bash
echo "${0##*/} $*" >> "$HOME/events"
case "${0##*/}" in
  plasmashell) [ "${1:-}" = "--version" ] && echo "plasmashell ${PLASMA_VERSION:-6.6.7}" ;;
  qdbus6)
    case "$*" in
      *VirtualDesktopManager.desktops*)
        printf '%s\n' '11111111-1111-1111-1111-111111111111' '22222222-2222-2222-2222-222222222222' '33333333-3333-3333-3333-333333333333' '44444444-4444-4444-4444-444444444444' ;;
      *) echo 4 ;;
    esac ;;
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
cat > "$HOME/.config/kwinrulesrc" <<'EOF'
# personal KWin rules
[7]
Description=My personal rule
wmclass=my-terminal
wmclassmatch=2

[General]
count=1
rules=7
EOF
cp "$HOME/.config/kwinrulesrc" "$work/kwinrules.original"
./install.sh --dry-run
test ! -e "$XDG_STATE_HOME"
if PLASMA_VERSION=5.27.0 ./install.sh --dry-run; then exit 1; fi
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
grep -Fq 'import "../qml/NabilEmber"' "$HOME/.local/share/nabil-ember/settings/Settings.qml"
grep -Fq 'import "../qml/NabilSettings"' "$HOME/.local/share/nabil-ember/settings/Settings.qml"
grep -Fq 'import "../qml/NabilLauncher/launcherSearch.js"' "$HOME/.local/share/nabil-ember/settings/Settings.qml"
grep -Fxq '2.4.0' "$HOME/.local/share/nabil-ember/settings/VERSION"
test -f "$HOME/.local/share/nabil-ember/settings/launcher_apps.py"
test -f "$HOME/.local/share/nabil-ember/settings/accent.py"
test -f "$HOME/.local/share/nabil-ember/gallery/Gallery.qml"
grep -Fq 'import "../qml/NabilEmber"' "$HOME/.local/share/nabil-ember/gallery/Gallery.qml"
for asset in ControlCenterPreview.qml ControlCenterPreviewWindow.qml LauncherPreview.qml LauncherPreviewWindow.qml SettingsPreview.qml SettingsPreviewWindow.qml preview-art.svg; do
  test -f "$HOME/.local/share/nabil-ember/gallery/$asset"
done
grep -Fq 'import "../qml/NabilControlCenter"' "$HOME/.local/share/nabil-ember/gallery/ControlCenterPreview.qml"
grep -Fq 'import "../qml/NabilLauncher"' "$HOME/.local/share/nabil-ember/gallery/LauncherPreview.qml"
grep -Fq 'launcherSearch.js' "$HOME/.local/share/nabil-ember/gallery/LauncherPreview.qml"
grep -Fq 'import "../qml/NabilSettings"' "$HOME/.local/share/nabil-ember/gallery/SettingsPreview.qml"
grep -Fq 'SettingsPanel' "$HOME/.local/share/nabil-ember/gallery/SettingsPreview.qml"
grep -Fq 'LauncherPreview' "$HOME/.local/share/nabil-ember/gallery/Gallery.qml"
grep -Fq 'SettingsPreview' "$HOME/.local/share/nabil-ember/gallery/Gallery.qml"
for pname in "$HOME"/.local/share/plasma/plasmoids/nabil.*; do
  test -f "$pname/contents/ui/NabilEmber/qmldir"
done
test -f "$HOME/.local/share/plasma/plasmoids/nabil.ember.controlcenter/contents/ui/NabilControlCenter/qmldir"
grep -Fq 'import "NabilControlCenter"' "$HOME/.local/share/plasma/plasmoids/nabil.ember.controlcenter/contents/ui/main.qml"
test -f "$HOME/.local/share/plasma/plasmoids/nabil.ember.launcher/contents/ui/NabilLauncher/qmldir"
test -f "$HOME/.local/share/plasma/plasmoids/nabil.ember.launcher/contents/ui/NabilLauncher/launcherSearch.js"
grep -Fq 'import "NabilLauncher"' "$HOME/.local/share/plasma/plasmoids/nabil.ember.launcher/contents/ui/main.qml"
grep -Fq 'NabilLauncher/launcherSearch.js' "$HOME/.local/share/plasma/plasmoids/nabil.ember.launcher/contents/ui/main.qml"
if grep -Eq 'org\.kde\.plasma|BluezQt|Plasma5Support|Mpris' \
    "$HOME/.local/share/nabil-ember/gallery/ControlCenterPreview.qml" \
    "$HOME/.local/share/nabil-ember/gallery/ControlCenterPreviewWindow.qml" \
    "$HOME/.local/share/nabil-ember/qml/NabilControlCenter/"*.qml; then
  exit 1
fi
if grep -Eq 'org\.kde\.plasma|org\.kde\.runner|Kicker|PlasmoidItem|Plasma5Support|BluezQt|Mpris|DataSource' \
    "$HOME/.local/share/nabil-ember/gallery/LauncherPreview.qml" \
    "$HOME/.local/share/nabil-ember/gallery/LauncherPreviewWindow.qml" \
    "$HOME/.local/share/nabil-ember/qml/NabilLauncher/"*.qml \
    "$HOME/.local/share/nabil-ember/qml/NabilLauncher/launcherSearch.js"; then
  exit 1
fi
if grep -Eq 'org\.kde\.plasma|org\.kde\.runner|Kicker|PlasmoidItem|Plasma5Support|BluezQt|Mpris|DataSource' \
    "$HOME/.local/share/nabil-ember/gallery/SettingsPreview.qml" \
    "$HOME/.local/share/nabil-ember/gallery/SettingsPreviewWindow.qml" \
    "$HOME/.local/share/nabil-ember/qml/NabilSettings/"*.qml \
    "$HOME/.local/share/nabil-ember/qml/NabilSettings/settingsLogic.js"; then
  exit 1
fi
python3 - "$HOME" <<'PY'
import json, pathlib, sys
home = pathlib.Path(sys.argv[1])
expected = [
    "EmberTokens", "GlassSurface", "GlassCard", "GlassPill", "GlassButton",
    "GlassIconButton", "GlassToggle", "GlassSlider", "EmberCompactButton",
    "GlassProgressBar", "GlassSectionHeader", "GlassStatusIndicator", "GlassDivider",
]
qml = home / ".local/share/nabil-ember/qml/NabilEmber"
qmldir = (qml / "qmldir").read_text(encoding="utf-8")
for name in expected:
    assert name in qmldir, name
    assert (qml / f"{name}.qml").is_file(), name
for pname in (
    "nabil.sweetneon.hud", "nabil.sweetneon.clock", "nabil.crimson.media",
    "nabil.ember.controlcenter", "nabil.ember.launcher",
):
    mod = home / ".local/share/plasma/plasmoids" / pname / "contents/ui/NabilEmber"
    for name in expected:
        assert (mod / f"{name}.qml").is_file(), (pname, name)
cc_expected = ["ControlCenterPanel", "ControlCenterTile", "ControlCenterThemeCard"]
cc_mod = home / ".local/share/nabil-ember/qml/NabilControlCenter"
cc_qmldir = (cc_mod / "qmldir").read_text(encoding="utf-8")
for name in cc_expected:
    assert name in cc_qmldir, name
    assert (cc_mod / f"{name}.qml").is_file(), name
bundled = home / ".local/share/plasma/plasmoids/nabil.ember.controlcenter/contents/ui/NabilControlCenter"
for name in cc_expected:
    assert (bundled / f"{name}.qml").is_file(), name
launcher_expected = [
    "LauncherPanel", "LauncherSearchBar", "LauncherResultItem",
    "LauncherCategoryBar", "LauncherPinnedGrid",
]
l_mod = home / ".local/share/nabil-ember/qml/NabilLauncher"
l_qmldir = (l_mod / "qmldir").read_text(encoding="utf-8")
for name in launcher_expected:
    assert name in l_qmldir, name
    assert (l_mod / f"{name}.qml").is_file(), name
assert (l_mod / "launcherSearch.js").is_file()
l_bundled = home / ".local/share/plasma/plasmoids/nabil.ember.launcher/contents/ui/NabilLauncher"
for name in launcher_expected:
    assert (l_bundled / f"{name}.qml").is_file(), name
assert (l_bundled / "launcherSearch.js").is_file()
launcher_meta = json.loads(
    (home / ".local/share/plasma/plasmoids/nabil.ember.launcher/metadata.json").read_text(encoding="utf-8")
)
assert launcher_meta["KPlugin"]["Id"] == "nabil.ember.launcher"
assert launcher_meta["KPlugin"]["Version"] == "2.0.0", launcher_meta["KPlugin"]["Version"]
settings_expected = [
    "SettingsPanel", "SettingsNav", "SettingsNavItem", "SettingsPageHeader",
    "SettingsStatusBanner", "SettingsThemeCard", "SettingsPerformanceCard",
    "SettingsTextInput", "SettingsOverviewPage", "SettingsAppearancePage",
    "SettingsDesktopPage", "SettingsWidgetsPage", "SettingsLauncherPage",
    "SettingsPerformancePage", "SettingsBackupPage", "SettingsAboutPage",
]
s_mod = home / ".local/share/nabil-ember/qml/NabilSettings"
s_qmldir = (s_mod / "qmldir").read_text(encoding="utf-8")
for name in settings_expected:
    assert name in s_qmldir, name
    assert (s_mod / f"{name}.qml").is_file(), name
assert (s_mod / "settingsLogic.js").is_file()
settings_dir = home / ".local/share/nabil-ember/settings"
assert (settings_dir / "VERSION").read_text(encoding="utf-8").strip() == "2.4.0"
assert (settings_dir / "launcher_apps.py").is_file()
assert (settings_dir / "accent.py").is_file()
assert (home / ".local/share/nabil-ember/gallery/SettingsPreview.qml").is_file()
assert (home / ".local/share/nabil-ember/gallery/SettingsPreviewWindow.qml").is_file()
PY
check_wallpapers
# Deployed configs must not retain the original author's hardcoded home path,
# and file URLs must be percent-encoded for spaces/non-ASCII HOME paths.
# Derive all expected values from the source configs instead of personal names.
python3 - "$HOME" "$PWD/theme/config" <<'PY'
import pathlib, sys, urllib.parse

home = pathlib.Path(sys.argv[1])
source = pathlib.Path(sys.argv[2])


def read_values(path):
    values = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            values.setdefault(key, []).append(value)
    return values


def rewrite_file_url(url, source_home):
    assert url.startswith("file://"), url
    path = urllib.parse.unquote(urllib.parse.urlsplit(url).path)
    assert path.startswith(source_home + "/"), (url, source_home)
    target = str(home) + path[len(source_home):]
    return "file://" + urllib.parse.quote(target, safe="/:@")


def assert_line(path, key, value):
    lines = path.read_text(encoding="utf-8").splitlines()
    expected = f"{key}={value}"
    assert expected in lines, (path.name, expected, lines)


ks_src = read_values(source / "kscreenlockerrc")
pl_src = read_values(source / "plasma-org.kde.plasma.desktop-appletsrc")
pm_src = read_values(source / "plasmarc")

image_url = next(v for v in ks_src.get("Image", []) if v.startswith("file://"))
image_path = urllib.parse.unquote(urllib.parse.urlsplit(image_url).path)
assert "/Pictures/" in image_path, image_path
source_home = image_path.split("/Pictures/", 1)[0]
assert source_home and source_home != str(home), source_home

encoded_home = urllib.parse.quote(str(home), safe="/:@")
assert encoded_home != str(home), "test HOME must exercise URL encoding"
ks_dst = home / ".config/kscreenlockerrc"
pl_dst = home / ".config/plasma-org.kde.plasma.desktop-appletsrc"
pm_dst = home / ".config/plasmarc"
for deployed in (ks_dst, pl_dst, pm_dst):
    assert source_home not in deployed.read_text(encoding="utf-8"), deployed.name

# Lock screen: Image, PreviewImage and SlidePaths must be rewritten strictly.
for key in ("Image", "PreviewImage"):
    assert ks_src.get(key), f"missing source {key}"
    expected_url = rewrite_file_url(ks_src[key][0], source_home)
    assert expected_url.startswith("file://" + encoded_home + "/"), expected_url
    assert " " not in expected_url and "ü" not in expected_url
    assert_line(ks_dst, key, expected_url)
assert ks_src.get("SlidePaths"), "missing source SlidePaths"
ks_slide = ks_src["SlidePaths"][0]
assert source_home in ks_slide, ks_slide
assert_line(ks_dst, "SlidePaths", ks_slide.replace(source_home, str(home)))

# Plasma layout: Image and SlidePaths must be rewritten strictly.
for key in ("Image", "SlidePaths"):
    assert pl_src.get(key), f"missing source plasma {key}"
    value = pl_src[key][0]
    if key == "Image":
        assert_line(pl_dst, key, rewrite_file_url(value, source_home))
    else:
        assert source_home in value, value
        assert_line(pl_dst, key, value.replace(source_home, str(home)))

# plasmarc: every usersWallpapers path must be rewritten for this HOME.
assert pm_src.get("usersWallpapers"), "missing source usersWallpapers"
users = pm_src["usersWallpapers"][0].split(",")
assert users and all(p.startswith(source_home + "/") for p in users), users
expected_users = ",".join(str(home) + p[len(source_home):] for p in users)
assert_line(pm_dst, "usersWallpapers", expected_users)
PY
# Managed KWin rules merge with unrelated user rules and stay stable on reinstall.
grep -Fq '# personal KWin rules' "$HOME/.config/kwinrulesrc"
grep -Fq 'Description=My personal rule' "$HOME/.config/kwinrulesrc"
grep -Fq 'wmclass=my-terminal' "$HOME/.config/kwinrulesrc"
test "$(grep -c '^Description=Nabil Ember:' "$HOME/.config/kwinrulesrc")" = 4
grep -Fq 'desktops=11111111-1111-1111-1111-111111111111' "$HOME/.config/kwinrulesrc"
grep -Fq 'desktops=44444444-4444-4444-4444-444444444444' "$HOME/.config/kwinrulesrc"
grep -Eq '^count=5$' "$HOME/.config/kwinrulesrc"
cp "$HOME/.config/kwinrulesrc" "$work/kwinrules.installed"
"$HOME/.local/bin/sync-kwin-rules.sh" >/dev/null
cmp "$work/kwinrules.installed" "$HOME/.config/kwinrulesrc"
"$cli" gaming on
"$cli" gaming on
"$cli" focus on
"$cli" accent '#55aaff'
if "$cli" focus bogus 2>/dev/null; then exit 1; fi
if "$cli" gaming bogus 2>/dev/null; then exit 1; fi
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
# ui-state must not fail when kscreenlockerrc is missing
mv "$HOME/.config/kscreenlockerrc" "$work/kscreenlockerrc.bak"
"$cli" ui-state >/dev/null
mv "$work/kscreenlockerrc.bak" "$HOME/.config/kscreenlockerrc"
# Wallpaper paths with spaces and non-ASCII characters are written as encoded file URLs
printf 'wallpaper fixture\n' > "$HOME/Pictures/Wallpapers/my wall.png"
"$cli" wallpaper "my wall.png"
grep -q 'my%20wall.png' "$HOME/events"
rm -f "$HOME/Pictures/Wallpapers/my wall.png"
printf 'wallpaper fixture\n' > "$HOME/Pictures/Wallpapers/winter ü.png"
"$cli" wallpaper "winter ü.png"
grep -q 'winter%20%C3%BC.png' "$HOME/events"
rm -f "$HOME/Pictures/Wallpapers/winter ü.png"
"$cli" backup demo
test -f "$XDG_STATE_HOME/nabil-ember/snapshots/demo/home/.config/gtk-4.0/colors.css"
"$cli" list | grep -qx demo
# CLI failure modes: missing commands, duplicate snapshots, unwritable backup root, bad restores.
if PATH=/nonexistent /bin/bash "$cli" theme ember 2>"$work/err"; then exit 1; fi
grep -q 'Missing required command' "$work/err"
if PATH=/nonexistent /bin/bash "$cli" wallpaper list 2>"$work/err"; then exit 1; fi
grep -q 'Missing required command' "$work/err"
if "$cli" bogus >/dev/null 2>"$work/err"; then exit 1; fi
grep -q 'Unknown command: bogus' "$work/err"
if "$cli" backup demo 2>"$work/err"; then exit 1; fi
grep -q 'Snapshot already exists' "$work/err"
if "$cli" backup '../escape' 2>"$work/err"; then exit 1; fi
grep -q 'simple snapshot name' "$work/err"
touch "$work/not-a-dir"
if NABIL_BACKUP_DIR="$work/not-a-dir" "$cli" backup blocked 2>"$work/err"; then exit 1; fi
grep -q 'Could not create backup directory' "$work/err"
if "$cli" restore missing-snapshot 2>"$work/err"; then exit 1; fi
grep -q 'Missing or incomplete snapshot' "$work/err"
mkdir -p "$XDG_STATE_HOME/nabil-ember/snapshots/incomplete/home"
if "$cli" restore incomplete 2>"$work/err"; then exit 1; fi
grep -q 'Missing or incomplete snapshot' "$work/err"
rm -rf "$XDG_STATE_HOME/nabil-ember/snapshots/incomplete"
"$cli" theme minimal
"$cli" restore demo
cmp theme/gtk-3.0/gtk.css "$HOME/.config/gtk-3.0/gtk.css"
check_wallpapers
# Corrupt state values fall back to safe defaults.
printf 'CURRENT_THEME="bogus"\nCURRENT_PERF="bogus"\n' > "$XDG_STATE_HOME/nabil-ember/state.env"
"$cli" ui-state > "$work/ui"
diff -u <(printf 'ember\nbalanced\n') <(head -2 "$work/ui")
./uninstall.sh --yes
grep -qx original "$HOME/.config/gtk-3.0/gtk.css"
cmp "$work/original" "$HOME/.config/Code/User/settings.json"
cmp "$work/kwinrules.original" "$HOME/.config/kwinrulesrc"
test ! -e "$HOME/.config/kdeglobals"
test ! -e "$cli"
for wallpaper in "${wallpapers[@]}"; do
  test ! -e "$HOME/Pictures/Wallpapers/${wallpaper##*/}"
done
test ! -e "$XDG_STATE_HOME/nabil-ember/state.env"
diff -u <(echo '# local') "$HOME/.bashrc"

# Isolated legacy KWin rule migration and duplicate prevention test.
kw="$work/kwin legacy ü"
mkdir -p "$kw/bin" "$kw/home/.config"
cat > "$kw/bin/qdbus6" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  *VirtualDesktopManager.desktops*)
    printf '%s\n' 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb' 'cccccccc-cccc-cccc-cccc-cccccccccccc' 'dddddddd-dddd-dddd-dddd-dddddddddddd' ;;
  *) echo 4 ;;
esac
STUB
chmod +x "$kw/bin/qdbus6"
cat > "$kw/home/.config/kwinrulesrc" <<'EOF'
[1]
Description=Brave -> Desktop 1 (Web)
desktops=00000000-0000-0000-0000-000000000001
desktopsrule=3
wmclass=brave-browser
wmclassmatch=2

[2]
Description=VS Code -> Desktop 2 (Code)
desktops=00000000-0000-0000-0000-000000000002
desktopsrule=3
wmclass=code
wmclassmatch=2

[3]
Description=Telegram -> Desktop 4 (Chat)
desktops=00000000-0000-0000-0000-000000000004
desktopsrule=3
wmclass=telegram
wmclassmatch=2

[4]
Description=Discord -> Desktop 4 (Chat)
desktops=00000000-0000-0000-0000-000000000004
desktopsrule=3
wmclass=discord
wmclassmatch=2

[5]
Description=Keep this unrelated rule
wmclass=keep
wmclassmatch=2

[General]
count=5
rules=1,2,3,4,5
EOF
HOME="$kw/home" PATH="$kw/bin:$PATH" bash theme/bin/sync-kwin-rules.sh >/dev/null
python3 - "$kw/home/.config/kwinrulesrc" <<'PY'
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
sections = {}
current = None
for line in text.splitlines():
    m = re.match(r"^\[([^\]]+)\]$", line)
    if m:
        current = m.group(1)
        sections[current] = {}
    elif current and "=" in line:
        k, v = line.split("=", 1)
        sections[current][k] = v
expected = {"brave-browser": ("1", "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"),
            "code": ("2", "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb"),
            "telegram": ("3", "dddddddd-dddd-dddd-dddd-dddddddddddd"),
            "discord": ("4", "dddddddd-dddd-dddd-dddd-dddddddddddd")}
for wmclass, (rid, desktop) in expected.items():
    assert sections[rid]["wmclass"] == wmclass, (rid, sections.get(rid))
    assert sections[rid]["desktops"] == desktop
    assert sections[rid]["Description"].startswith("Nabil Ember:")
assert sections["5"]["Description"] == "Keep this unrelated rule"
assert sections["General"]["count"] == "5"
assert set(sections["General"]["rules"].split(",")) == {"1", "2", "3", "4", "5"}
assert sum(1 for v in sections.values() if v.get("Description", "").startswith("Nabil Ember:")) == 4
PY
cp "$kw/home/.config/kwinrulesrc" "$kw/first"
HOME="$kw/home" PATH="$kw/bin:$PATH" bash theme/bin/sync-kwin-rules.sh >/dev/null
cmp "$kw/first" "$kw/home/.config/kwinrulesrc"
rm -f "$kw/home/.config/kwinrulesrc"
HOME="$kw/home" PATH="$kw/bin:$PATH" bash theme/bin/sync-kwin-rules.sh >/dev/null
grep -Eq '^count=4$' "$kw/home/.config/kwinrulesrc"
test "$(grep -c '^Description=Nabil Ember:' "$kw/home/.config/kwinrulesrc")" = 4

# Fresh install without a pre-existing kwinrulesrc removes it again on uninstall.
fresh="$work/fresh home"
fresh_state="$work/fresh state"
mkdir -p "$fresh/.config/gtk-3.0" "$fresh/.config/Code/User"
echo original > "$fresh/.config/gtk-3.0/gtk.css"
echo '{ "keep": true }' > "$fresh/.config/Code/User/settings.json"
HOME="$fresh" XDG_STATE_HOME="$fresh_state" ./install.sh --yes --with-vscode >/dev/null
grep -Eq '^count=4$' "$fresh/.config/kwinrulesrc"
test "$(grep -c '^Description=Nabil Ember:' "$fresh/.config/kwinrulesrc")" = 4
HOME="$fresh" XDG_STATE_HOME="$fresh_state" ./uninstall.sh --yes >/dev/null
test ! -e "$fresh/.config/kwinrulesrc"
test ! -e "$fresh/.local/bin/nabil-os"
