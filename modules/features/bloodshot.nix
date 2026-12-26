{self, ...}: let
  # From https://anoma.ly/release/bloodshot/cli/stable.json
  version = "0.1.1";
  url = "https://anoma.ly/release/bloodshot/files/81e318b5fcd81b150e132d4a982801979933cabb27cb2b17d537fe5045decb1f/bloodshot-0.1.1-linux-x64.tar.gz";
  hash = "sha256-geMYtfzYGxUOEy1KmCgBl5kzyrsnyysX1Tf+UEXeyx8=";
in {
  perSystem = {
    pkgs,
    lib,
    system,
    ...
  }: {
    packages = lib.optionalAttrs (system == "x86_64-linux") {
      bloodshot = pkgs.stdenv.mkDerivation {
        pname = "bloodshot";
        inherit version;

        src = pkgs.fetchurl {
          inherit url hash;
          name = "bloodshot-linux-x64.tar.gz";
        };

        sourceRoot = ".";
        nativeBuildInputs = [pkgs.autoPatchelfHook pkgs.makeWrapper];
        buildInputs = [pkgs.stdenv.cc.cc.lib pkgs.zlib];
        dontStrip = true;

        installPhase = ''
          runHook preInstall

          exe=$(find . -type f -name bloodshot -perm -u+x | head -n1)
          test -n "$exe" || { echo "no bloodshot executable in archive"; exit 1; }
          mkdir -p $out/lib/bloodshot $out/bin
          cp -a "$(dirname "$exe")"/. $out/lib/bloodshot/

          makeWrapper $out/lib/bloodshot/bloodshot $out/bin/bloodshot \
            --prefix PATH : ${lib.makeBinPath [pkgs.ffmpeg_8 pkgs.imagemagick]} \
            --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [pkgs.vulkan-loader pkgs.wgpu-native pkgs.ffmpeg_8]}

          runHook postInstall
        '';

        meta = {
          description = "Code-first film studio written in Blood";
          homepage = "https://github.com/anomalyco/bloodshot";
          license = lib.licenses.mit;
          platforms = ["x86_64-linux"];
          sourceProvenance = [lib.sourceTypes.binaryNativeCode];
          mainProgram = "bloodshot";
        };
      };
    };
  };

  flake.nixosModules.bloodshot = {pkgs, ...}: {
    hardware.graphics.enable = true;
    environment.systemPackages = [
      self.packages.${pkgs.stdenv.hostPlatform.system}.bloodshot
    ];
  };
}
