#!/usr/bin/env bash
# Use dedicated drop-ins so existing distribution and user settings survive.
set -euo pipefail
state="$HOME/.nabil-ember-backup/zram"
sysctl_file=/etc/sysctl.d/99-nabil-ember.conf
zram_file=/etc/systemd/zram-generator.conf.d/99-nabil-ember.conf

write_dropin() {
  local file=$1 marker="$state/${1##*/}.$2"
  local temp
  temp=$(mktemp "$state/expected.XXXXXX")
  cat > "$temp"
  if [[ -e "$file" || -L "$file" ]]; then
    if [[ ! -f "$marker" ]] || ! cmp -s "$temp" "$file"; then
      echo "Keeping existing configuration at $file" >&2
      return 1
    fi
  else
    cp "$temp" "$marker"
    sudo install -Dm644 "$temp" "$file"
  fi
  rm -f "$temp"
}

remove_dropin() {
  local file=$1 marker="$state/${1##*/}.$2"
  if [[ -f "$marker" ]]; then
    if [[ -e "$file" ]] && ! cmp -s "$marker" "$file"; then
      echo "Keeping modified configuration at $file" >&2
    elif [[ -e "$file" ]]; then
      sudo rm -- "$file"
    fi
    rm -f "$marker"
  fi
}

case "${1:-}" in
  apply)
    mkdir -p "$state"
    write_dropin "$sysctl_file" sysctl <<'CONF'
vm.swappiness=10
vm.vfs_cache_pressure=50
CONF
    write_dropin "$zram_file" generator <<'CONF'
[zram0]
zram-size = ram / 2
compression-algorithm = zstd
swap-priority = 100
CONF
    sudo sysctl -p "$sysctl_file"
    sudo systemctl daemon-reload
    sudo systemctl start systemd-zram-setup@zram0.service
    ;;
  restore)
    if [[ -d "$state" ]]; then
      remove_dropin "$sysctl_file" sysctl
      remove_dropin "$zram_file" generator
      echo "Reboot to reload the original swap and sysctl settings."
    fi
    ;;
  *) exit 2 ;;
esac
