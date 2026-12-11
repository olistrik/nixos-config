let
  pubkey = import ./pubkeys.nix;
  thoth = pubkey.thoth.host.age;
  hestia = pubkey.hestia.host.age;
  kvasir = pubkey.kvasir.host.age;
in
{
  # Add encrypted secret files here. For example:
  #
  # "secrets/example.age".publicKeys = [ pubkey.thoth.host.age ];
  # "secrets/shared.age".publicKeys = [ pubkey.thoth.host.age pubkey.hestia.host.age ];
  "secrets/oli-password.age" = {
    publicKeys = [
      thoth
      hestia
      kvasir
    ];
    armor = true;
  };

  "secrets/webdav.env.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/acme-cloudflare.env.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/dragonwilds-server.env.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/mosquitto-zigbee.pass.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/zigbee2mqtt-secret.yaml.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/msmtp-noreply.pass.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/homewire.env.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/homewire-zigbee-token.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/homewire-esphome-token.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/homewire-homekit-token.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/homewire-mcp-edit-token.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/homewire-mcp-token.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/tunnel-client.env.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/caffiend-telegram-token.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/kvasir-cache-key.age" = {
    publicKeys = [
      kvasir
    ];
    armor = true;
  };

  "secrets/nix-serve-key.pem.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };

  "secrets/mailflow.env.age" = {
    publicKeys = [
      hestia
    ];
    armor = true;
  };
}
