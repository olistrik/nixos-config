{
  nixos.hosts.hestia =
    {
      my,
      lib,
      config,
      pkgs,
      ...
    }:
    {
      imports = [ my.projects.homewire.nixosModules.default ];

      environment.persistence."/persist".directories = [
        # the kernel's live layer and accounts.
        {
          directory = "/var/lib/homewired";
          user = "homewire";
          group = "homewire";
          mode = "0750";
        }
        # the zigbee network, imported from zigbee2mqtt.
        {
          directory = "/var/lib/homewire-zigbee";
          user = "homewire";
          group = "homewire";
          mode = "0750";
        }
        # the HomeKit plugin's pairing keys. Never delete this; back it up.
        {
          directory = "/var/lib/homewire-homekit";
          user = "homewire";
          group = "homewire";
          mode = "0750";
        }
        # the MCP server's sign in store and registered clients.
        {
          directory = "/var/lib/homewire-mcp";
          user = "homewire-mcp";
          group = "homewire-mcp";
          mode = "0700";
        }
      ];

      # Two lines: CONTROL_PLANE_API_KEY=... and CONTROL_PLANE_TUNNEL_ID=... (the repo is public, so
      # the tunnel id stays in the secret). Root reads it as a systemd EnvironmentFile.
      age.secrets."tunnel-client.env" = { };

      services.tunnel-client = {
        enable = true;
        apiKeyFile = config.age.secrets."tunnel-client.env".path;
        servers.main = "https://wire.olii.nl/mcp";
        oauthForwardOrigins = [ "https://wire.olii.nl" ];
      };

      # tunnel-client looks at the MCP server once, at start, and serves nothing if that fails. So
      # wait until the server answers through caddy; if it does not, fail and let systemd try again.
      systemd.services.tunnel-client = {
        after = [
          "caddy.service"
          "homewire-mcp.service"
        ];
        serviceConfig.ExecStartPre = lib.concatStringsSep " " [
          "${lib.getExe pkgs.curl} --fail --silent --show-error --output /dev/null"
          "--max-time 5 --retry 60 --retry-delay 1 --retry-max-time 60 --retry-all-errors"
          "https://wire.olii.nl/.well-known/oauth-protected-resource/mcp"
        ];
      };

      services.caddy.virtualHosts."wire.olii.nl" = {
        handler = ''
          reverse_proxy unix/${config.services.homewire.proxySocket.path} {
            header_up Tailscale-User-Login {http.auth.user.id}
            header_up Tailscale-App-Capabilities {tailscale.grants}
          }
        '';
        # The MCP server signs its clients in itself, so these paths skip tailscale_auth and the
        # kernel's access.proxy. `handle` blocks run in order, so this goes before the generated
        # ones. wire.olii.nl is still reachable on the tailnet only.
        extraConfig = lib.mkBefore ''
          @mcp path /mcp* /.well-known/oauth-protected-resource* /.well-known/oauth-authorization-server*
          handle @mcp {
            reverse_proxy unix/${config.services.homewire.proxySocket.mcpPath}
          }
        '';
      };

      # The ESPHome plugin discovers the air conditioners over mDNS.
      services.avahi = {
        enable = true;
        openFirewall = true;
      };

      services.homewire = {
        enable = true;
        timezone = "Europe/Amsterdam";
        dataDir = "/var/lib/homewired";
        documentFile = ./house.json5;

        # Caddy reaches the kernel and the MCP server over unix sockets.
        proxySocket.enable = true;

        devRelay = {
          enable = false;
          # kvasir on the tailnet: where `scripts/dev-house --attach` runs the kernel under development.
          preferred = "ws://100.78.97.101:8480/plugin";
        };

        nodeTypes.functional.component = "${my.projects.homewire.packages.homewire-functional}/functional.wasm";

        plugins.zigbee = {
          enable = true;
          serialPort = "/dev/serial/by-id/usb-Nabu_Casa_SkyConnect_v1.0_766219157fb7ed119a4a995938a92db5-if00-port0";
          adapter = "ember";
          # The live network's channel (coordinator_backup.json); the module default is 25.
          channel = 11;
          dataDir = "/var/lib/homewire-zigbee";
        };

        plugins.esphome.enable = true;

        mcp = {
          enable = true;
          allowEdit = true;
          issuer = "https://wire.olii.nl/mcp";
          resources = [ "https://wire.olii.nl/mcp" ];
        };

        plugins.homekit.enable = true;

        access = {
          roles.household = [
            "view"
            "control"
          ];
          network = [
            {
              from = "192.168.10.0/24";
              role = "household";
            }
          ];
          proxy = {
            user_header = "tailscale-user-login";
            groups_header = {
              name = "tailscale-app-capabilities";
              json = "$['wire.olii.nl/cap/homewire'][*].groups[*]";
            };
          };
          groups = {
            owner = [ "owner" ];
            household = [ "household" ];
          };
        };
      };
    };
}
