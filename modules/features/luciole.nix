{inputs, ...}: {
  flake.nixosModules.luciole = {
    imports = [inputs.luciole.nixosModules.default];

    programs.luciole.enable = true;
    services.gvfs.enable = true;

    # Merge with the homelab cache instead of replacing nix.settings.substituters.
    nix.settings = {
      extra-substituters = ["https://noctalia.cachix.org"];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
    };
  };
}
