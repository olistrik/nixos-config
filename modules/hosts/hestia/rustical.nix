{
  nixos.hosts.hestia =
    { config, ... }:
    let
      cfg = config.services.rustical.settings.http;
    in
    {
      # CalDAV/CardDAV (calendars, tasks, contacts). Gated by the tailscale grant
      # (cal.olii.nl/cap/auth); clients log in with per-client app tokens.
      services.rustical = {
        enable = true;
        settings.http = {
          host = "127.0.0.1";
          port = 4000;
        };
      };

      environment.persistence."/persist".directories = [
        "/var/lib/private/rustical"
      ];

      # RustiCal serves /.well-known/{caldav,carddav} itself.
      services.caddy.virtualHosts."cal.olii.nl".handler = ''
        reverse_proxy http://${cfg.host}:${toString cfg.port}
      '';
    };
}
