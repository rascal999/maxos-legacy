{ config, pkgs, lib, ... }:

{
  imports = [
    ./users.nix
    ./boot.nix
    ./nvidia.nix
    ./audio.nix
    ./monitors.nix
    # Note: Individual tool imports removed - now handled by layered system
    # Tools are configured via modules.tools.* options below
  ];

  # Hardware profile for desktop rig (only wireless/bluetooth, graphics and audio handled by specific configs)
  maxos.hardware.desktop = {
    enable = true;
    graphics.enable = false;  # Handled by nvidia.nix
    audio.enable = false;     # Handled by audio.nix
    wireless = {
      enable = true;
      bluetooth = true;
    };
  };

  # Use comprehensive workstation profile
  maxos.profiles.comprehensiveWorkstation = {
    enable = true;
    profile = "full";  # full profile includes all tools and capabilities
    enableDevelopment = true;
    enableGaming = true;
    enableSecurity = true;
    enableMultimedia = true;
    enableInfrastructure = true;
  };

  # Enable Rust Token Killer
  maxos.tools.rtk.enable = true;

  # Enable OpenCode CLI
  maxos.tools.opencode.enable = true;

  # Enable core system utilities (includes envsubst)
  maxos.tools.system-utilities.enable = true;
  
  # Disable blocky to fix WireGuard DNS resolution
  maxos.tools.blocky.enable = lib.mkForce false;
  
  # Disable Grafana platform on rig host
  maxos.tools.grafana.enable = lib.mkForce false;
  
  # Enable screenshot tools (maim and scrot) for screenshot script
  maxos.tools.screenshot-tools.enable = true;

  # Enable asciinema terminal recorder and agg
  maxos.tools.asciinema.enable = true;
  
  # Enable pandoc for document conversion
  maxos.tools.pandoc.enable = true;
  maxos.tools.pandoc.includeExtensions = true;
  
  # Enable just command runner
  maxos.tools.just.enable = true;

  # Enable SQLite database engine
  maxos.tools.sqlite.enable = true;

  # Enable watchexec for file watching
  maxos.tools.watchexec.enable = true;

  # Enable Air for Go live-reload
  maxos.tools.air.enable = true;
  
  # Enable bun JavaScript runtime
  maxos.tools.bun.enable = true;

  # Enable Deno JavaScript/TypeScript runtime
  maxos.tools.deno.enable = true;

  # Enable Android Studio
  maxos.tools.android-studio.enable = true;

  # Enable adb/fastboot (systemd 258 uaccess handles device permissions)
  maxos.tools.adb.enable = true;

  # Enable heimdall (Samsung flashing tool)
  maxos.tools.heimdall.enable = true;

  # Enable lz4 compression tool
  maxos.tools.lz4.enable = true;

  # Enable file type identification utility
  maxos.tools.file.enable = true;

  # Enable Ghidra reverse engineering suite
  maxos.tools.ghidra.enable = true;

  # Enable Playwright
  maxos.tools.playwright.enable = true;

  # Enable web-ext Mozilla extension CLI tool
  maxos.tools.web-ext.enable = true;

  # Enable Python 3
  #maxos.tools.python3.enable = true;

  # Enable uv Python package manager
  maxos.tools.uv.enable = true;

  # Enable distrobox for running other Linux distributions
  maxos.tools.distrobox.enable = true;

  # Enable krunvm for running OCI images as KVM microVMs
  maxos.tools.krunvm.enable = true;
  
  # Enable Ollama AI language model server (uses CUDA by default)
  maxos.tools.ollama.enable = true;
  
  # Enable llama.cpp with CUDA acceleration
  maxos.tools.llama-cpp = {
    enable = true;
    cudaSupport = true;
  };
  
  # Disable vLLM - flashinfer dependency is marked broken in current nixpkgs
  maxos.tools.vllm.enable = lib.mkForce false;
  
  # Enable OpenAI Codex CLI tool
  maxos.tools.codex.enable = true;

  # Enable Wireshark for network analysis
  maxos.tools.wireshark.enable = true;

  # Enable hashcat for GPU-accelerated password recovery (RTX 4090)
  maxos.tools.hashcat.enable = true;

  # Enable mitmproxy for interactive HTTPS proxying
  maxos.tools.mitmproxy.enable = true;
  
  # Enable OBS Studio for screen recording and streaming
  maxos.tools.obs = {
    enable = true;
    enablePlugins = true;
    enableVirtualCamera = true;
  };
  
  # Enable Kubernetes tooling
  maxos.tools.helmfile.enable = true;
  maxos.tools.aws-cli = {
    enable = true;
    enableSessionManager = true;
  };
  maxos.tools.google-cloud-sdk.enable = true;
  # Enable Azure CLI
  maxos.tools.azure-cli.enable = true;
  maxos.tools.stripe-cli.enable = true;
  maxos.tools.supabase-cli.enable = true;
  maxos.tools.karate.enable = true;
  # keyd grabs the whole Logitech receiver (046d:*), mouse included, and has no
  # mappings. That routed every pointer event through its virtual pointer and
  # added latency to camera steering in games. PTT runs through evsieve instead.
  maxos.tools.keyd.enable = lib.mkForce false;
  maxos.tools.curseforge.enable = true;
  maxos.tools.k3s = lib.mkForce {
    enable = true;
    role = "server";
    traefik = {
      enable = true;
      hostPort = true;
      staticIP = "";
    };
    extraFlags = [
      "--disable-cloud-controller"
    ];
  };
  
  # Wildcard DNS: *.int.alm.gg → 127.0.0.1 (Traefik ingress)
  # foxden.test: local FoxDen dev VM names (per-VM AAAA records below win
  # over the catch-all). The FoxDen dev server runs as root and atomically
  # rewrites the addn-hosts file; dnsmasq is HUP'd by the app after each
  # render (FOXDEN_DNS_RELOAD_CMD defaults to `systemctl reload dnsmasq`).
  maxos.tools.dnsmasq = {
    enable = true;
    wildcardZone = "int.alm.gg";
    extraWildcardZones = [ "foxden.test" ];
    hostsFiles = [ "/var/lib/foxden/dnsmasq-foxden.test.hosts" ];
  };

  # addn-hosts lives outside /home because the dnsmasq unit sets
  # ProtectHome=true; seed the file so dnsmasq starts before the first spawn.
  systemd.tmpfiles.rules = [
    "d /var/lib/foxden 0755 root root -"
    "f /var/lib/foxden/dnsmasq-foxden.test.hosts 0644 root root -"
  ];

  # Local agent entry point: http://foxden.test -> the FoxDen dev server on
  # 127.0.0.1:8444. Ports 80/443 are free on rig. This is HTTP-only on
  # purpose: .test is a reserved TLD, so no public CA can issue a trusted
  # certificate. Bound to loopback; nothing is exposed off-box.
  systemd.services.foxden-dev-proxy = {
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.socat}/bin/socat TCP-LISTEN:80,bind=127.0.0.1,fork,reuseaddr TCP:127.0.0.1:8444";
      Restart = "always";
      RestartSec = 2;
    };
  };
  
  # Enable iSCSI storage support
  maxos.tools.open-iscsi.enable = true;
  
  # Enable OpenVPN client
  maxos.tools.openvpn.enable = true;

  # Enable WireGuard VPN tools
  maxos.tools.wireguard.enable = true;

  # Enable SSHFS for remote filesystem mounting
  maxos.tools.sshfs.enable = true;
  
  # Enable AutoSSH for persistent SSH tunnels
  maxos.tools.autossh.enable = true;

  # Enable sshpass for scripted SSH password auth
  maxos.tools.sshpass.enable = true;
  
  # Enable TeamViewer for remote access
  maxos.tools.teamviewer.enable = true;
  
  # Enable Firecracker microVM virtualization
  maxos.tools.firecracker = {
    enable = true;
    includeFirectl = true;
  };

  # Enable QEMU/KVM with libvirt for Windows 11 and general VM workloads
  maxos.qemu.enable = true;

  # Enable Packer for AnyCTF VM image builds
  maxos.packer.enable = true;
  
  # Enable crane for OCI image pulling (used by okayrun-agent)
  maxos.tools.crane.enable = true;
  
  # Enable Redis for development and caching
  maxos.tools.redis = {
    enable = false;
    maxMemory = "1gb";
    maxMemoryPolicy = "allkeys-lru";
    appendOnly = true;
    logLevel = "notice";
    databases = 16;
    redisInsight = {
      enable = false;
      port = 8001;
      host = "127.0.0.1";
    };
  };
  
  # Enable MongoDB CE for document database development
  maxos.tools.mongodb-ce = {
    enable = false;
    port = 27017;
    bind = "127.0.0.1";
    enableAuth = false;  # Disabled for local development
    storageEngine = "wiredTiger";
    journaling = true;
    logLevel = "normal";
    cacheSizeGB = 2;  # 2GB cache for desktop
    databases = [ "development" "testing" ];
  };
  
  # Explicitly disable AI tools that might cause build issues
  maxos.tools.open-webui.enable = lib.mkForce false;

  # Enable Knot DNS for authoritative DNS testing
  maxos.tools.knot-dns.enable = true;

  # Enable GNU Screen terminal multiplexer
  maxos.tools.screen.enable = true;

  # Enable FileZilla FTP client
  maxos.tools.filezilla.enable = true;
  maxos.tools.genisoimage.enable = true;

  # Enable input-leap for KVM software
  maxos.tools.input-leap.enable = true;

  # Enable Prowlarr, Sonarr and qBittorrent
  maxos.services.prowlarr.enable = true;
  maxos.services.sonarr.enable = true;
  maxos.services.qbittorrent.enable = true;

  # Rocket.Chat service disabled (module import commented out)

  # Disable system-wide Firefox
  programs.firefox.enable = false;

  # Enable Solaar/Logitech device support
  hardware.logitech.wireless.enable = true;

  # Enable zsh
  programs.zsh.enable = true;

  # Enable security module with default settings
  security = {
    enable = true;
    authorizedKeys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKy1zrCNG5lCnBXaZwgyUgt5Yd01j695xBSgdoJXKrY1 user@nixos"  # G16's key
    ];
  };

  # PAM service for i3lock (not available in 24.11)
  # security.pam.services.i3lock.enable = true;

  # Set hostname
  networking.hostName = "rig";
  
  # Enable centralized font management
  maxos.fonts.enable = true;
  
  # Disable secrets management for now
  maxos.secrets = {
    enable = false;
    age.generateKey = false;
    # defaultSopsFile = "${config.maxos.user.secretsDirectory}/hosts/rig/secrets.yaml";
  };
  
  # User configuration
  maxos.user = {
    name = "user";
    homeDirectory = "/home/user";
    gitDirectory = "/home/user/git";
    monorepoDirectory = "/home/user/git/github/synlace/monorepo";
    secretsDirectory = "/home/user/git/github/synlace/monorepo/secrets";
    workspaceDirectory = "/home/user/projects";
  };
  
  # Add hosts entries
  networking.hosts = {
    "127.0.0.2" = [ "management-api.fisheye.local" "auth-service.fisheye.local" ];
    "10.129.4.188" = [ "gavel.htb" ];
    "10.129.17.158" = [ "monitorsfour.htb" "cacti.monitorsfour.htb" ];
    "8.8.8.8" = [ "test.com" ];
  };

  # adb relay (socat, user service adb-relay): port 5555 reachable only via
  # the WireGuard tunnel. Per-interface rule (iptables backend): all WG hosts
  # arrive on bootstrap-2, so interface-scoping equals source-scoping to
  # 10.66.0.0/24. NOTE: extraInputRules is nftables-only and is silently
  # ignored while networking.nftables.enable = false.
  networking.firewall.interfaces."bootstrap-2".allowedTCPPorts = [ 5555 ];

  # Allow 8443/tcp (e.g. HTTPS-alt services) on all interfaces
  networking.firewall.allowedTCPPorts = [ 8443 ];

  # /etc/hosts is generated from networking.hosts above. Generation must stay
  # enabled: disabling it dropped the localhost entries, which broke loopback
  # (Battle.net Agent inside Proton could not reach its own HTTP endpoint).

  # k3s: bound start time so a broken embedded etcd cannot stall activation
  # or boot (default is an infinite timeout with endless retries).
  systemd.services.k3s.serviceConfig.TimeoutStartSec = lib.mkForce "90s";

  # Udev rules for PTT script device access and USB power management
  services.udev.extraRules = ''
    # Grant user 'user' read/write access to the specific mouse event device for PTT script
    KERNEL=="event3", SUBSYSTEM=="input", OWNER="user", MODE="0660"
    
    # Grant 'input' group read/write access to uinput for PTT script to re-emit events.
    # User 'user' should be part of the 'input' group.
    KERNEL=="uinput", SUBSYSTEM=="misc", GROUP="input", MODE="0660", TAG+="uaccess"
    # Logitech USB Receiver hidraw access
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="046d", MODE="0660", GROUP="plugdev"

    # Disable USB autosuspend for audio devices to prevent wake-up/initialization delays
    # Jieli Technology USB Composite Device (wireless mic receiver)
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="4c4a", ATTR{idProduct}=="4155", ATTR{power/control}="on", ATTR{power/autosuspend}="-1"
    # ASUSTek Computer, Inc. USB Audio
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="0b05", ATTR{idProduct}=="1a53", ATTR{power/control}="on", ATTR{power/autosuspend}="-1"
  '';

  # X11 configuration
  services.xserver = {
    enable = true;

    # Window manager configuration
    windowManager.i3 = {
      enable = true;
      package = pkgs.i3;
    };

    # Keyboard layout
    xkb = {
      layout = "gb";
      variant = "dvorakukp";
      options = "terminate:ctrl_alt_bksp";
    };

    # Display manager configuration
    displayManager.lightdm = {
      enable = true;
      background = "#000000";
      greeters.gtk = {
        enable = true;
        theme.name = "Adwaita-dark";
      };
    };
  };

  # Display manager session configuration
  services.displayManager = {
    defaultSession = "none+i3";
    # Enable autologin
    autoLogin = {
      enable = true;
      user = "user";
    };
  };

  # Add required packages
  environment.systemPackages = with pkgs; [
    # AppImage support with ALSA plugin directory and config wrappers for sandboxed audio
    (let
      alsaConfig = writeText "alsa-appimage.conf" ''
        # Load standard ALSA config
        <alsa.conf>

        # --- Inlined from 50-pipewire.conf ---
        defaults.pipewire.server "pipewire-0"
        defaults.pipewire.node "-1"
        defaults.pipewire.exclusive false
        defaults.pipewire.role ""
        defaults.pipewire.rate 0
        defaults.pipewire.format ""
        defaults.pipewire.channels 0
        defaults.pipewire.period_bytes 0
        defaults.pipewire.buffer_bytes 0

        pcm.pipewire {
          @args [ SERVER NODE EXCLUSIVE ROLE RATE FORMAT CHANNELS PERIOD_BYTES BUFFER_BYTES ]
          @args.SERVER {
            type string
            default {
              @func refer
              name defaults.pipewire.server
            }
          }
          @args.NODE {
            type string
            default {
              @func refer
              name defaults.pipewire.node
            }
          }
          @args.EXCLUSIVE {
            type integer
            default {
              @func refer
              name defaults.pipewire.exclusive
            }
          }
          @args.ROLE {
            type string
            default {
              @func refer
              name defaults.pipewire.role
            }
          }
          @args.RATE {
            type integer
            default {
              @func refer
              name defaults.pipewire.rate
            }
          }
          @args.FORMAT {
            type string
            default {
              @func refer
              name defaults.pipewire.format
            }
          }
          @args.CHANNELS {
            type integer
            default {
              @func refer
              name defaults.pipewire.channels
            }
          }
          @args.PERIOD_BYTES {
            type integer
            default {
              @func refer
              name defaults.pipewire.period_bytes
            }
          }
          @args.BUFFER_BYTES {
            type integer
            default {
              @func refer
              name defaults.pipewire.buffer_bytes
            }
          }

          type pipewire
          server $SERVER
          playback_node $NODE
          capture_node $NODE
          exclusive $EXCLUSIVE
          role $ROLE
          rate $RATE
          format $FORMAT
          channels $CHANNELS
          period_bytes $PERIOD_BYTES
          buffer_bytes $BUFFER_BYTES
          hint {
            show on
            description "PipeWire Sound Server"
          }
        }

        ctl.pipewire {
          @args.SERVER {
            type string
            default {
              @func refer
              name defaults.pipewire.server
            }
          }
          type pipewire
          server $SERVER
        }

        # --- Inlined from 99-pipewire-default.conf ---
        pcm.!default {
          type pipewire
          playback_node "-1"
          capture_node  "-1"
          hint {
            show on
            description "Default ALSA Output (currently PipeWire Media Server)"
          }
        }

        ctl.!default {
          type pipewire
        }

        # --- Custom overrides for relative plugin loading ---
        pcm_type.pipewire {
          libs.native = "libasound_module_pcm_pipewire.so"
        }
        ctl_type.pipewire {
          libs.native = "libasound_module_ctl_pipewire.so"
        }
      '';
    in pkgs.writeShellScriptBin "appimage-run" ''
      export ALSA_CONFIG_PATH="${alsaConfig}"
      export ALSA_PLUGIN_DIR="/usr/lib/alsa-lib"
      export ALSA_PLUGIN_DIRS="/usr/lib/alsa-lib"
      exec ${appimage-run.override {
        extraPkgs = pkgs: [
          pkgs.alsa-plugins
          pkgs.pipewire
          pkgs.libpulseaudio
        ];
      }}/bin/appimage-run "$@"
    '')

    # Docker tools
    docker-compose

    # NVIDIA tools
    nvidia-docker
    nvidia-container-toolkit
    cudaPackages.cuda_nvcc
    cudaPackages.cuda_cudart

    # Graphics utilities
    mesa-demos
    xrandr
    edid-decode
    # Qt theming
    libsForQt5.qt5ct
    adwaita-qt
    python3
    python3Packages.pip
    vegeta  # HTTP load testing tool
    nmap    # Network scanning tool
    
    # Multimedia tools
    ffmpeg   # Video/audio processing tool
    portaudio   # Cross-platform audio I/O library
    stt      # Mozilla's Speech-to-Text engine
    openai-whisper  # OpenAI's speech recognition model
    
    # Development tools
    gcc      # GNU Compiler Collection
    pkg-config  # Helper tool for compiling applications and libraries
    devbox   # Tool for creating isolated development environments
    
    # Security tools
    ffuf     # Web fuzzer tool
    testssl  # TLS/SSL testing tool
    clamav   # Antivirus scanner

    # For Python PTT script
    python3
    python3Packages.evdev
    python3Packages.python-uinput
solaar # Logitech device management tool
usbutils # For lsusb
socat # adb 5555 relay to WireGuard hosts (adb-relay user service)
    pkgs.evsieve # For advanced input event manipulation (PTT script)
    # goose-cli # Database migration tool (not available in 24.11)
    
    # Keyring support
    gnome-keyring
    kubectl # Kubernetes command-line tool
    bind # For dig command
    colmena # NixOS deployment tool
    postgresql # PostgreSQL client tools (psql, pg_dump, etc.)
  ];

  # Mount Storage Box via SSHFS
  fileSystems."/home/user/media" = {
    device = "u531385@u531385.your-storagebox.de:/";
    fsType = "fuse.sshfs";
    options = [
      "allow_other"
      "uid=1000"
      "gid=100"
      "idmap=user"
      "IdentityFile=/home/user/.ssh/id_ed25519"
      "ssh_command=${pkgs.openssh}/bin/ssh"
      "StrictHostKeyChecking=no"
      "UserKnownHostsFile=/dev/null"
      "x-systemd.automount"
      "_netdev"
      "reconnect"
      "ServerAliveInterval=15"
      "ServerAliveCountMax=3"
      "delay_connect"
    ];
  };

  # Add user to plugdev group for Logitech device access
  users.users.user.extraGroups = [ "plugdev" ];

  # Disable Redshift service to avoid conflicts
  services.redshift.enable = false;

  # Enable GNOME keyring service
  services.gnome.gnome-keyring.enable = true;

  # Enable FUSE for AppImage support
  boot.supportedFilesystems = [ "fuse" ];
  boot.kernelModules = [ "fuse" ];

  # Enable NVIDIA support for Docker (using the recommended approach)
  hardware.nvidia-container-toolkit.enable = true;

  # Run prebuilt foreign binaries (e.g. uv/pip installed tools like strix)
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib # libstdc++
    zlib
  ];

  # Enable home-manager with backup support
  home-manager = {
    backupFileExtension = "backup";
    useGlobalPkgs = true;
    useUserPackages = true;
    users.user = { pkgs, ... }: {
      imports = [
        ./home.nix
        # Note: i3, alacritty and zsh now imported via layered home system
      ];

      # GTK configuration
      gtk = {
        enable = true;
        theme = {
          name = lib.mkForce "Adwaita-dark";
          package = lib.mkForce pkgs.adwaita-icon-theme;
        };
        iconTheme = {
          name = lib.mkForce "Adwaita";
          package = lib.mkForce pkgs.adwaita-icon-theme;
        };
        gtk3.extraConfig = {
          gtk-application-prefer-dark-theme = lib.mkForce true;
        };
        gtk4.extraConfig = {
          gtk-application-prefer-dark-theme = lib.mkForce true;
        };
      };

      # Qt configuration
      qt = {
        enable = true;
        platformTheme.name = lib.mkForce "qtct";
        style = {
          name = "adwaita-dark";
          package = pkgs.adwaita-qt;
        };
      };

      # Environment variables
      home.sessionVariables = {
        GTK_THEME = "Adwaita:dark";
        QT_QPA_PLATFORMTHEME = "qt5ct";
        HOST = config.networking.hostName;
      };
    };
  };

  # Configure k3s container runtime (containerd) to treat the shared registry as insecure
  environment.etc."rancher/k3s/registries.yaml".text = ''
    configs:
      "registry.localhost":
        tls:
          insecure_skip_verify: true
  ''; # Semicolon separating this from the next attribute

  systemd.user.services.direct-ptt = {
    description = "Direct Push-to-Talk script using evsieve for Logitech mouse";
    after = [ "graphical-session.target" "pipewire.service" "wireplumber.service" ]; # Ensure audio services are up
    wantedBy = [ "graphical-session.target" ]; # Start when graphical session is ready

    serviceConfig = {
      Type = "simple";
      # Script is imported into the Nix store, so it survives repo relocations.
      ExecStart = "${pkgs.bash}/bin/bash ${../../scripts/direct-push-to-talk.sh}";
      Restart = "on-failure";
      RestartSec = "5s";
      # No User/Group needed as it's a user service, runs as the user enabling it.
      # Set PATH to include necessary commands for the script
      Environment = "PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.evsieve pkgs.wireplumber pkgs.gawk pkgs.pulseaudio pkgs.xdotool ]}";
    };
  };

  # Enable automatic daily shutdown at 10:45 PM with notifications
  maxos.services.auto-shutdown = {
    enable = true;
    time = "22:45";
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Experimental nix features required by home-manager activation
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Set system state version
  system.stateVersion = "25.11"; # NO semicolon after the last attribute
}
