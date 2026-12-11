{
  nixos.hosts.hestia =
    { config, ... }:
    {
      # harmonia receives this through LoadCredential, so agenix must leave the source secret owned
      # by root. It is the key nix-serve used, so clients keep trusting cache.olii.nl.
      age.secrets."nix-serve-key.pem" = { };

      services.harmonia.cache = {
        enable = true;
        signKeyPaths = [ config.age.secrets."nix-serve-key.pem".path ];
        # Caddy is the way in.
        settings.bind = "127.0.0.1:5000";
      };

      # Paths that kvasir pushes with `nix copy --to ssh-ng://hestia` carry kvasir's signature, so a
      # user that is not trusted can add them. harmonia signs them again with its own key when it
      # serves them.
      nix.settings.trusted-public-keys = [
        "kvasir-cache-1:xOiuC+eN9hBmn3wgRw3leRIZ5JnJ0e4aa7aArWIpZuM="
      ];

      services.caddy.virtualHosts = {
        "cache.olii.nl".handler = ''
          reverse_proxy http://127.0.0.1:5000 {
            flush_interval -1
          }
        '';
      };
    };
}
