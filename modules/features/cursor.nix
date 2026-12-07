{...}: {
  flake.nixosModules.cursor = {
    pkgs,
    lib,
    config,
    ...
  }: let
    cursorSettings = {
      "files.watcherExclude" = {
        "**/node_modules/**" = true;
        "**/.git/**" = true;
        "**/dist/**" = true;
      };
      "window.commandCenter" = true;
      "workbench.sideBar.location" = "right";
      "todo-tree.highlights.customHighlight" = {
        "TODO" = {
          "icon" = "check";
          "type" = "text";
          "foreground" = "#ffffff";
          "background" = "#2563EB";
        };
        "FIXME" = {
          "icon" = "flame";
          "type" = "text";
          "foreground" = "#ffffff";
          "background" = "#DC2626";
        };
      };
      "workbench.editor.showTabs" = "single";
      "workbench.colorTheme" = "Bearded Theme Arc EolStorm";
      "git.confirmSync" = false;
      "breadcrumbs.enabled" = false;
      "[javascript]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
        "editor.formatOnSave" = true;
      };
      "[typescript]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
        "editor.formatOnSave" = true;
      };
      "[nix]" = {
        "editor.defaultFormatter" = "jnoortheen.nix-ide";
        "editor.formatOnSave" = true;
      };
      "[typescriptreact]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
        "editor.formatOnSave" = true;
      };
      "[javascriptreact]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
        "editor.formatOnSave" = true;
      };
      "[json]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
        "editor.formatOnSave" = true;
      };
      "[astro]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
        "editor.formatOnSave" = true;
      };
      "prettier.documentSelectors" = [
        "**/*.astro"
        "**/*.ts"
        "**/*.tsx"
      ];
      "editor.quickSuggestions" = {
        "strings" = "on";
      };
      "typescript.updateImportsOnFileMove.enabled" = "always";
      "console-ninja.featureSet" = "Community";
      "nix.serverPath" = "nixd";
      "nix.formatterPath" = "alejandra";
      "nix.enableLanguageServer" = true;
      "nix.serverSettings" = {
        "nixd" = {
          "formatting" = {
            "command" = ["alejandra"];
          };
        };
      };
    };

    environment.systemPackages = with pkgs; [
      code-cursor-fhs
      nixd
      alejandra
    ];

    extensions =
      (with pkgs.vscode-extensions; [
        adpyke.codesnap
        astro-build.astro-vscode
        bbenoist.nix
        biomejs.biome
        bradlc.vscode-tailwindcss
        esbenp.prettier-vscode
        gruntfuggly.todo-tree
        jnoortheen.nix-ide
        johnpapa.vscode-peacock
        unifiedjs.vscode-mdx
        usernamehw.errorlens
        yoavbls.pretty-ts-errors
      ])
      ++ (map pkgs.vscode-utils.buildVscodeMarketplaceExtension [
        {
          mktplcRef = {
            name = "beardedtheme";
            publisher = "beardedbear";
            version = "9.3.0";
            sha256 = "sha256-MwcxAFwP1usfs5K4e1nBxGetEHbAH1PzE1WT2kNW7Vs=";
          };
        }
        {
          mktplcRef = {
            name = "es7-react-js-snippets";
            publisher = "dsznajder";
            version = "4.4.3";
            sha256 = "sha256-QF950JhvVIathAygva3wwUOzBLjBm7HE3Sgcp7f20Pc=";
          };
        }
        {
          mktplcRef = {
            name = "console-ninja";
            publisher = "wallabyjs";
            version = "1.0.527";
            sha256 = "sha256-zQ/56HbcLxVKa2X37mnvdVEhVGYm9RQ01J0m34sA9sU=";
          };
        }
      ]);

    extensionsEnv = pkgs.buildEnv {
      name = "cursor-extensions";
      paths = extensions;
    };

    settingsJSON =
      pkgs.writeText "cursor-settings.json"
      (builtins.toJSON cursorSettings);

    # Same binary as Cursor. A separate user-data dir keeps the second
    # login, cookies, and window state out of ~/.config/Cursor.
    # Extensions stay in ~/.cursor, where the activation script links them.
    cursor2 = pkgs.writeShellScriptBin "cursor-2" ''
      export CHROME_DESKTOP=cursor-2.desktop
      exec ${lib.getExe pkgs.code-cursor-fhs} \
        --user-data-dir "''${XDG_CONFIG_HOME:-$HOME/.config}/Cursor 2" \
        --class cursor-2 \
        "$@"
    '';

    # No mimeTypes: cursor:// and file opens stay on the first app.
    cursor2Desktop = pkgs.makeDesktopItem {
      name = "cursor-2";
      desktopName = "Cursor 2";
      genericName = "Text Editor";
      comment = "Code Editing. Redefined.";
      exec = "${lib.getExe cursor2} %F";
      icon = "cursor";
      categories = [
        "Utility"
        "TextEditor"
        "Development"
        "IDE"
      ];
      startupNotify = true;
      startupWMClass = "cursor-2";
    };

    realUsers = lib.filterAttrs (_: user: user.isNormalUser) config.users.users;
  in {
    environment.systemPackages = [
      pkgs.code-cursor-fhs
      cursor2
      cursor2Desktop
      pkgs.nixd
      pkgs.alejandra
    ];

    system.activationScripts.cursorSettings = {
      text = lib.concatMapStrings (
        user: let
          settingsDir = "${user.home}/.config/Cursor/User";
          settingsDir2 = "${user.home}/.config/Cursor 2/User";
        in ''
          mkdir -p ${settingsDir}
          cp --no-preserve=mode ${settingsJSON} ${settingsDir}/settings.json
          chown ${user.name} ${settingsDir}/settings.json

          mkdir -p ${lib.escapeShellArg settingsDir2}
          if [ ! -e ${lib.escapeShellArg "${settingsDir2}/settings.json"} ]; then
            cp --no-preserve=mode ${settingsJSON} ${lib.escapeShellArg "${settingsDir2}/settings.json"}
          fi
          chown ${user.name}: \
            ${lib.escapeShellArg "${user.home}/.config/Cursor 2"} \
            ${lib.escapeShellArg settingsDir2} \
            ${lib.escapeShellArg "${settingsDir2}/settings.json"}
        ''
      ) (lib.attrValues realUsers);
      deps = [];
    };

    system.activationScripts.cursorExtensions = {
      text = lib.concatMapStrings (
        user: ''
          mkdir -p ${user.home}/.cursor/extensions
          for ext in ${extensionsEnv}/share/vscode/extensions/*; do
            extname=$(basename $ext)
            if [ ! -e "${user.home}/.cursor/extensions/$extname" ]; then
              ln -sf $ext ${user.home}/.cursor/extensions/$extname
            fi
          done
          chown -R ${user.name} ${user.home}/.cursor/extensions
        ''
      ) (lib.attrValues realUsers);
      deps = [];
    };
  };
}
