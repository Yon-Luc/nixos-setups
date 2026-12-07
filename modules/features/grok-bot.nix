{self, ...}: {
  perSystem = {
    pkgs,
    lib,
    system,
    ...
  }: {
    packages.grok-bot = let
      pname = "grok-bot";
      version = "1.2.3";
      buildId = "a5927fa2ba82336a29f9343babd28b4c903abbb2";
      src = pkgs.fetchurl {
        url = "https://downloads.cursor.com/grokbot/stable/${buildId}/linux/x64/grok-bot_${version}_amd64.deb";
        hash = "sha256-WRdSFUJoCweBOkKZEfAb/dGR7GtUCf5eq2I61fvzsIo=";
      };

      # Chromium dlopen()s these, so autoPatchelf cannot discover them.
      runtimeLibs = with pkgs; [
        libglvnd
        libGL
        libgbm
        libdrm
        vulkan-loader
        wayland
        libxkbcommon
        libpulseaudio
        libsecret
        libnotify
        (lib.getLib systemd)
      ];
    in
      if system != "x86_64-linux"
      then throw "grok-bot: ${system} is unsupported."
      else
        pkgs.stdenv.mkDerivation {
          inherit pname version src;

          nativeBuildInputs = with pkgs; [
            dpkg
            autoPatchelfHook
            makeShellWrapper
            wrapGAppsHook3
          ];

          buildInputs =
            (with pkgs; [
              alsa-lib
              at-spi2-atk
              at-spi2-core
              atk
              cairo
              cups
              dbus
              expat
              fontconfig
              freetype
              gdk-pixbuf
              glib
              gtk3
              libuuid
              nspr
              nss
              pango
              stdenv.cc.cc.lib
              libx11
              libxcb
              libxcomposite
              libxcursor
              libxdamage
              libxext
              libxfixes
              libxi
              libxrandr
              libxrender
              libxscrnsaver
              libxshmfence
              libxtst
            ])
            ++ runtimeLibs;

          runtimeDependencies = runtimeLibs;

          dontStrip = true;
          dontWrapGApps = true;

          unpackPhase = ''
            runHook preUnpack
            dpkg-deb -x "$src" .
            runHook postUnpack
          '';

          installPhase = ''
            runHook preInstall

            mkdir -p "$out/share/grok-bot"
            cp -r "opt/Grok Bot/." "$out/share/grok-bot/"

            # chrome-sandbox needs setuid, which the Nix store cannot express.
            # Chromium falls back to the user-namespace sandbox.
            rm -f "$out/share/grok-bot/chrome-sandbox"

            foundIcon=""
            for extension in png svg; do
              for icon in usr/share/icons/hicolor/*/apps/{sand,grok-bot}."$extension"; do
                [ -f "$icon" ] || continue
                relativeIcon="''${icon#usr/share/icons/hicolor/}"
                iconSize="''${relativeIcon%%/*}"
                install -Dm644 "$icon" \
                  "$out/share/icons/hicolor/$iconSize/apps/grok-bot.$extension"
                foundIcon=1
              done
            done
            if [ -z "$foundIcon" ]; then
              echo "error: no grok-bot icon found in the .deb" >&2
              exit 1
            fi

            if [ -f usr/share/applications/grok-bot.desktop ]; then
              desktop=usr/share/applications/grok-bot.desktop
            else
              desktop=usr/share/applications/sand.desktop
            fi
            install -Dm644 "$desktop" "$out/share/applications/grok-bot.desktop"
            sed -i \
              -e "s|^Exec=.*|Exec=$out/bin/grok-bot %U|" \
              -e 's/^Icon=.*/Icon=grok-bot/' \
              "$out/share/applications/grok-bot.desktop"

            # Second launcher shares the binary but not the profile.
            # No MimeType: sand:// and grokbot:// stay on grok-bot.desktop.
            sed \
              -e 's|^Name=.*|Name=Grok Bot 2|' \
              -e "s|^Exec=.*|Exec=$out/bin/grok-bot-2 %U|" \
              -e 's/^Icon=.*/Icon=grok-bot/' \
              -e 's|^StartupWMClass=.*|StartupWMClass=grok-bot-2|' \
              -e '/^MimeType=/d' \
              "$out/share/applications/grok-bot.desktop" \
              > "$out/share/applications/grok-bot-2.desktop"
            if ! grep -q '^StartupWMClass=' "$out/share/applications/grok-bot-2.desktop"; then
              echo 'StartupWMClass=grok-bot-2' >> "$out/share/applications/grok-bot-2.desktop"
            fi

            runHook postInstall
          '';

          preFixup = ''
            # makeShellWrapper, not makeBinaryWrapper: the ozone flags need
            # shell expansion at launch. CHROME_DESKTOP makes Electron
            # register sand:// against grok-bot.desktop.
            # --no-sandbox: this Electron build crash-loops sandboxed
            # webview renderers (shared-memory broker is missing).
            if [ -x "$out/share/grok-bot/grok-bot" ]; then
              upstreamExecutable="$out/share/grok-bot/grok-bot"
            else
              upstreamExecutable="$out/share/grok-bot/sand"
            fi

            makeShellWrapper "$upstreamExecutable" "$out/bin/grok-bot" \
              "''${gappsWrapperArgs[@]}" \
              --suffix PATH : ${lib.makeBinPath [pkgs.xdg-utils]} \
              --set-default CHROME_DESKTOP grok-bot.desktop \
              --add-flags "--no-sandbox" \
              --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"

            ln -s "$out/bin/grok-bot" "$out/bin/sand"

            # --set-default CHROME_DESKTOP on grok-bot keeps this value.
            # SAND_USER_DATA_DIR is applied before the single-instance lock,
            # and agent data lands in "<dir>/sand-data" instead of ~/.grokbot.
            printf '%s\n' \
              '#!${pkgs.runtimeShell}' \
              'export SAND_USER_DATA_DIR="''${XDG_CONFIG_HOME:-$HOME/.config}/Grok Bot 2"' \
              'export CHROME_DESKTOP=grok-bot-2.desktop' \
              "exec $out/bin/grok-bot \"\$@\"" \
              > "$out/bin/grok-bot-2"
            chmod +x "$out/bin/grok-bot-2"
          '';

          meta = {
            description = "Grok Bot desktop agent";
            homepage = "https://x.ai/news/introducing-grok-bot";
            license = lib.licenses.unfree;
            sourceProvenance = [lib.sourceTypes.binaryNativeCode];
            platforms = ["x86_64-linux"];
            mainProgram = "grok-bot";
          };
        };
  };

  flake.nixosModules.grok-bot = {
    pkgs,
    lib,
    config,
    ...
  }: {
    options.programs.grok-bot.enable = lib.mkEnableOption "Grok Bot desktop agent";

    config = lib.mkIf config.programs.grok-bot.enable {
      environment.systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.grok-bot
      ];

      xdg.mime.defaultApplications = {
        "x-scheme-handler/sand" = "grok-bot.desktop";
        "x-scheme-handler/grokbot" = "grok-bot.desktop";
      };
    };
  };
}
