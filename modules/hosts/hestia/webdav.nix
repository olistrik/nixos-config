{
  nixos.hosts.hestia =
    { config, lib, ... }:
    let
      # One basic-auth user per Seedvault device, each confined to its own directory.
      # Add a device here and a matching WEBDAV_PASSWORD_<NAME> line (NAME upper-case)
      # to secrets/webdav.env.age.
      devices = [ "seedvault" ];
      root = "/var/lib/webdav";
    in
    {
      # Plain WebDAV for Seedvault backups. The caddy vhost is gated by the
      # tailscale grant (dav.olii.nl/cap/auth); basic auth tells devices apart.
      services.webdav = {
        enable = true;
        user = "webdav";
        group = "webdav";
        environmentFile = config.age.secrets."webdav.env".path;
        settings = {
          address = "127.0.0.1";
          port = 8490;
          directory = root;
          permissions = "none";
          users = map (name: {
            username = name;
            password = "{env}WEBDAV_PASSWORD_${lib.toUpper name}";
            directory = "${root}/${name}";
            permissions = "CRUD";
          }) devices;
        };
      };

      users.users.webdav = {
        isSystemUser = true;
        group = "webdav";
      };
      users.groups.webdav = { };

      age.secrets."webdav.env".owner = "webdav";

      systemd.tmpfiles.rules = [
        "d ${root} 0750 webdav webdav -"
      ]
      ++ map (name: "d ${root}/${name} 0750 webdav webdav -") devices;

      # Create the persisted dirs owned by webdav; tmpfiles alone left them root-owned.
      environment.persistence."/persist".directories =
        let
          own = directory: {
            inherit directory;
            user = "webdav";
            group = "webdav";
            mode = "0750";
          };
        in
        [ (own root) ] ++ map (name: own "${root}/${name}") devices;

      services.caddy.virtualHosts."dav.olii.nl".handler = ''
        reverse_proxy http://127.0.0.1:8490
      '';
    };
}
