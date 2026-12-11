{
  nixos.services.tunnel-client =
    {
      lib,
      config,
      my,
      ...
    }:
    with lib;
    let
      cfg = config.services.tunnel-client;

      # `channel=<name>,url=<url>` is the flag's own syntax; a comma in either part would break it.
      serverFlag = name: url: "--mcp.server-url=channel=${name},url=${url}";

      args = [
        "run"
        "--log.format=json"
        "--health.listen-addr=${cfg.healthListenAddress}"
      ]
      ++ mapAttrsToList serverFlag cfg.servers
      ++ optional cfg.allowPlaintextHttp "--harpoon.allow-plaintext-http"
      ++ map (o: "--harpoon.oauth-forward-origin=${o}") cfg.oauthForwardOrigins
      ++ map (o: "--mcp.oauth-trusted-origin=${o}") cfg.oauthTrustedOrigins
      ++ cfg.extraArgs;
    in
    {
      options.services.tunnel-client = {
        enable = mkEnableOption "OpenAI's tunnel-client, which forwards a ChatGPT connector's calls to private MCP servers";

        package = mkOption {
          type = types.package;
          default = my.pkgs.tunnel-client;
          defaultText = literalExpression "my.pkgs.tunnel-client";
          description = "The tunnel-client package.";
        };

        tunnelId = mkOption {
          type = types.nullOr (types.strMatching "tunnel_[0-9a-f]+");
          default = null;
          example = "tunnel_0123456789abcdef0123456789abcdef";
          description = ''
            The tunnel's id, from the OpenAI platform. One tunnel serves every entry of `servers`.
            The id names the tunnel, and OpenAI does not say it is safe to publish, so a public
            configuration repository should leave this unset and put `CONTROL_PLANE_TUNNEL_ID=...`
            in `apiKeyFile` instead.
          '';
        };

        apiKeyFile = mkOption {
          type = types.path;
          example = "/run/agenix/tunnel-client.env";
          description = ''
            A systemd environment file with the tunnel's credentials, one per line:
            `CONTROL_PLANE_API_KEY=...`, and `CONTROL_PLANE_TUNNEL_ID=...` unless `tunnelId` is
            set. Keep it out of the nix store, for example with agenix.
          '';
        };

        servers = mkOption {
          type = types.attrsOf types.str;
          example = literalExpression ''
            {
              main = "https://wire.example.org/mcp";
              notes = "http://127.0.0.1:9000/mcp";
            }
          '';
          description = ''
            The MCP servers to forward to, as channel name to URL. A connector names the channel
            it wants, and a request for a channel not listed here fails with `unsupported_channel`.
            The channel `main` is required: a request with no channel goes there.

            `tunnel-client` dials each URL from this machine. For an OAuth server, give the URL
            the server knows itself by, so that its `Host` check passes.
          '';
        };

        oauthForwardOrigins = mkOption {
          type = types.listOf types.str;
          default = [ ];
          example = [ "https://wire.example.org" ];
          description = ''
            HTTPS origins (scheme and host only) that `tunnel-client` may forward OAuth calls
            (the token exchange) to. List the origin of every server that signs its own clients in.
          '';
        };

        oauthTrustedOrigins = mkOption {
          type = types.listOf types.str;
          default = [ ];
          description = ''
            Origins trusted for OAuth discovery when a server's metadata names another origin than
            its own.
          '';
        };

        allowPlaintextHttp = mkOption {
          type = types.bool;
          default = false;
          description = ''
            Let `tunnel-client` use `http://` targets. Needed for a server on this machine with no
            TLS, such as `http://127.0.0.1:8481/mcp`.
          '';
        };

        healthListenAddress = mkOption {
          type = types.str;
          default = "127.0.0.1:8080";
          description = "Where the health and admin page listens. Keep it on loopback.";
        };

        extraArgs = mkOption {
          type = types.listOf types.str;
          default = [ ];
          description = "Further arguments for `tunnel-client run`.";
        };
      };

      config = mkIf cfg.enable {
        assertions = [
          {
            assertion = cfg.servers ? main;
            message = "services.tunnel-client.servers needs a `main` entry: requests with no channel go there.";
          }
          {
            assertion = all (
              o: hasPrefix "https://" o && !(hasInfix "/" (removePrefix "https://" o))
            ) cfg.oauthForwardOrigins;
            message = "services.tunnel-client.oauthForwardOrigins takes https origins only, with no path.";
          }
        ];

        systemd.services.tunnel-client = {
          description = "OpenAI tunnel-client";
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];
          environment = mkIf (cfg.tunnelId != null) { CONTROL_PLANE_TUNNEL_ID = cfg.tunnelId; };
          serviceConfig = {
            ExecStart = "${getExe cfg.package} ${escapeShellArgs args}";
            EnvironmentFile = cfg.apiKeyFile;
            Restart = "always";
            RestartSec = 2;

            DynamicUser = true;
            NoNewPrivileges = true;
            PrivateTmp = true;
            PrivateDevices = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectControlGroups = true;
            RestrictAddressFamilies = [
              "AF_INET"
              "AF_INET6"
              "AF_UNIX"
            ];
            RestrictNamespaces = true;
            LockPersonality = true;
            MemoryDenyWriteExecute = true;
            SystemCallArchitectures = "native";
            CapabilityBoundingSet = "";
          };
        };
      };
    };
}
