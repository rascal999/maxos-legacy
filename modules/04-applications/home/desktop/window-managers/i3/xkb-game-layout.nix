{ config, pkgs, lib, ... }:

with lib;

let
  cfg = config.maxos.tools.xkb-game-layout;
in
{
  options.maxos.tools.xkb-game-layout = {
    enable = mkEnableOption "US keyboard layout while a game process runs, Dvorak otherwise";
    processName = mkOption {
      type = types.str;
      default = "Wow.exe";
      description = "Process name (Linux comm) whose presence selects the game layout";
    };
    homeLayout = mkOption {
      type = types.str;
      default = "gb";
    };
    homeVariant = mkOption {
      type = types.str;
      default = "dvorakukp";
    };
    gameLayout = mkOption {
      type = types.str;
      default = "us";
    };
    tick = mkOption {
      type = types.int;
      default = 1;
      description = "Seconds between layout reasserts";
    };
  };

  config = mkIf cfg.enable {
    home.packages = with pkgs; [ setxkbmap procps ];

    home.file.".local/bin/xkb-game-layout" = {
      source = ../../../../../../scripts/xkb-game-layout;
      executable = true;
    };

    systemd.user.services.xkb-game-layout = {
      Unit = {
        Description = "Switch keyboard layout while a game process runs";
        After = [ "graphical-session-pre.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Install.WantedBy = [ "graphical-session.target" ];
      Service = {
        Environment = [ "DISPLAY=:0" ];
        ExecStart = "${config.home.homeDirectory}/.local/bin/xkb-game-layout ${cfg.processName} ${cfg.homeLayout} ${cfg.homeVariant} ${cfg.gameLayout} ${toString cfg.tick}";
        Restart = "always";
        RestartSec = 2;
      };
    };
  };
}
