{
  nixos.hosts.hestia =
    { my, config, ... }:
    {
      imports = [ my.projects.brewloft.nixosModule ];

      environment.persistence."/persist".directories = [
        "/var/lib/private/brewloft"
      ];

      services.brewloft = {
        enable = true;
        proxySocket.enable = true;
        # No login of its own: caddy decides who gets in (tailnet grant, or the LAN).
        auth = "none";
        # Without a login, brewloft refuses other host names (against DNS rebinding).
        allowedHosts = [ "brew.olii.nl" ];
      };

      services.caddy.virtualHosts."brew.olii.nl".handler = ''
        reverse_proxy unix/${config.services.brewloft.proxySocket.path}
      '';
    };
}
