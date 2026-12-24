args@{
  my ? import ./. args,
  ...
}:
{
  homewire = import my.sources.homewire { inherit (my.sources) nixpkgs; };

  brewloft = import my.sources.brewloft { inherit (my.sources) nixpkgs; };

  caffiend = import my.sources.caffiend { inherit (my.sources) nixpkgs; };
}
