{self, ...}: let
  version = "0.0.19"; # version listed on the AUR; check for newer releases
  # fakeHash makes the first build fail and print the real hash ("got: ...")
  sources = {
    x86_64-linux = {
      arch = "x86_64";
      hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
    };
  };
in {
  perSystem = {
    pkgs,
    lib,
    system,
    ...
  }: {
    packages = lib.optionalAttrs (sources ? ${system}) {
      blood = let
        source = sources.${system};
      in
        pkgs.stdenv.mkDerivation {
          pname = "blood";
          inherit version;

          src = pkgs.fetchurl {
            url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-${source.arch}.tar.gz";
            inherit (source) hash;
          };

          sourceRoot = ".";
          nativeBuildInputs = [pkgs.autoPatchelfHook pkgs.makeWrapper];
          buildInputs = [pkgs.stdenv.cc.cc.lib pkgs.zlib];
          dontStrip = true;

          installPhase = ''
            runHook preInstall

            # Find the compiler without assuming the archive's top-level folder name
            exe=$(find . -type f -name blood -perm -u+x | head -n1)
            test -n "$exe" || { echo "no blood executable in archive"; exit 1; }
            root=$(dirname "$exe")
            [ "$(basename "$root")" = bin ] && root=$(dirname "$root")

            mkdir -p $out/lib/blood $out/bin
            cp -a "$root"/. $out/lib/blood/

            target=$out/lib/blood/blood
            [ -x $out/lib/blood/bin/blood ] && target=$out/lib/blood/bin/blood
            makeWrapper "$target" $out/bin/blood \
              --prefix PATH : ${lib.makeBinPath [pkgs.clang pkgs.lld]}

            runHook postInstall
          '';

          meta = {
            description = "Blood programming language toolchain";
            homepage = "https://blood-lang.org";
            license = lib.licenses.mit;
            platforms = builtins.attrNames sources;
            sourceProvenance = [lib.sourceTypes.binaryNativeCode];
            mainProgram = "blood";
          };
        };
    };
  };

  flake.nixosModules.blood = {pkgs, ...}: {
    environment.systemPackages = [
      self.packages.${pkgs.stdenv.hostPlatform.system}.blood
    ];
  };
}
