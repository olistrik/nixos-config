{
  nixos.system.plymouth = {
    boot = {
      # Plymouth supplies the graphical prompt shown while cryptroot is opened.
      plymouth.enable = true;
    };
  };
}
