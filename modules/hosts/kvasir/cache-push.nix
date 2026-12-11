{
  nixos.hosts.kvasir =
    { config, ... }:
    {
      # Signs every path this machine builds, so `nix copy --to ssh-ng://hestia <path>` is accepted
      # there. The public half is in hestia's trusted-public-keys (modules/hosts/hestia/harmonia.nix).
      age.secrets."kvasir-cache-key" = { };
      nix.settings.secret-key-files = [ config.age.secrets."kvasir-cache-key".path ];
    };
}
