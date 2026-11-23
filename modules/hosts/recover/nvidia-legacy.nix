{self, inputs, ...}: {
  # Same portable base with the proprietary NVIDIA closed kernel module.
  # Maxwell and Pascal (GTX 900/1000 and similar). Turing and newer use recover-nvidia.
  flake.nixosModules.recoverNvidiaLegacyConfiguration = {...}: {
    imports = [self.nixosModules.recoverBase];

    networking.hostName = "recover-nvidia-legacy";

    hardware.graphics.enable = true;
    services.xserver.videoDrivers = ["nvidia"];
    hardware.nvidia = {
      modesetting.enable = true;
      powerManagement.enable = true;
      powerManagement.finegrained = false;
      open = false;
      nvidiaSettings = true;
    };
  };

  flake.nixosConfigurations.recover-nvidia-legacy = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.nixosModules.recoverNvidiaLegacyConfiguration];
  };
}
