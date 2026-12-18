#!/usr/bin/env bash
# Only restart a shell that was running before this operation.
resume_plasma() {
  if [[ ${plasma_stopped:-false} == true ]]; then
    systemctl --user start plasma-plasmashell.service || return 1
    plasma_stopped=false
  fi
}

pause_plasma() {
  if systemctl --user is-active --quiet plasma-plasmashell.service; then
    trap 'resume_plasma' EXIT
    plasma_stopped=true
    systemctl --user stop plasma-plasmashell.service
  fi
}
