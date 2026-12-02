{ config, pkgs, lib, ... }:

with lib;

let
  cfg = config.maxos.tools.curseforge;
in
{
  options.maxos.tools.curseforge = {
    enable = mkEnableOption "CurseForge app (native Linux AppImage via flake overlay)";
  };

  config = mkIf cfg.enable {
    environment.systemPackages = [ pkgs.curseforge ];
  };
}
