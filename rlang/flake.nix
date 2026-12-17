{
  description = "R and RStudio analysis environment";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    {
      devShells = nixpkgs.lib.genAttrs [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ] (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          analysisPackages = with pkgs.rPackages; [
            curl
            tidyverse
            drc
            rstudio_prefs
            MSstats
          ];
          rEnvironment = pkgs.rWrapper.override { packages = analysisPackages; };

          rstudio =
            if pkgs.stdenv.hostPlatform.isDarwin then
              pkgs.writeShellApplication {
                name = "rstudio";
                text = ''
                  rstudio_exe="''${RLANG_RSTUDIO_EXECUTABLE:-/Applications/RStudio.app/Contents/MacOS/RStudio}"
                  if [[ ! -x "$rstudio_exe" ]]; then
                    echo "RStudio Desktop was not found at $rstudio_exe. Install it or set RLANG_RSTUDIO_EXECUTABLE." >&2
                    exit 1
                  fi

                  unset R_HOME R_LIBS R_LIBS_SITE
                  export R_LIBS_USER=/nonexistent
                  export RSTUDIO_WHICH_R="${pkgs.R}/bin/R"
                  # RStudio resets R_LIBS_SITE when initializing its R session.
                  r_libs=$(${rEnvironment}/bin/Rscript --vanilla -e 'cat(paste(.libPaths(), collapse = ":"))')
                  export R_LIBS="$r_libs"
                  exec "$rstudio_exe" "$@"
                '';
              }
            else
              pkgs.rstudioWrapper.override {
                packages = analysisPackages;
              };

        in
        {
          default = pkgs.mkShell {
            packages = [
              rEnvironment
              pkgs.curlFull
              rstudio
            ];

            shellHook = ''
              echo "RStudio Analysis Shell - ${system}"
              if [[ $- == *i* ]]; then
                rstudio
              fi
            '';
          };
        }
      );

      # Shared with templates that import these preferences.
      rstudioPrefs = ./rstudio-prefs.json;
    };
}
