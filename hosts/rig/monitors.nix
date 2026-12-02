{ config, lib, pkgs, ... }:

{
  # Displays are detected by topology, not connector name: the ultrawide
  # (3440x1440 capable output) becomes primary at 0x0 and every other
  # connected output is placed to its right. Connector names changed after
  # reboots (DP-4/DP-2 -> DP-4/DP-0), so hardcoded names break.
  services.xserver.displayManager.setupCommands = ''
    export PATH="${lib.makeBinPath [ pkgs.xorg.xrandr pkgs.gawk pkgs.gnused pkgs.coreutils ]}:$PATH"
    ${pkgs.bash}/bin/bash ${../../scripts/rig-monitors.sh} || true
  '';
}
