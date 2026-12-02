{
  description = "A Nix-flake-based MSstats Analysis environment with MSstatsShiny";
  # Web app: nix run
  # R and RStudio shell: nix develop

  inputs = {
    # Use the stable 26.05 release; flake.lock pins the exact revision.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
  };

  outputs =
    { self, nixpkgs, ... }:
    let
      supportedSystems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };

          analysisPackages = with pkgs.rPackages; [
            MSstats
            MSstatsShiny
            # Add additional R packages (from nixpkgs) here.
          ];

          rEnvironment = pkgs.rWrapper.override {
            packages = analysisPackages;
          };

          # Store the R launcher in the Nix store alongside the packages.
          # Override the defaults with MSSTATS_PORT or MSSTATS_HOST.
          rstudio =
            if pkgs.stdenv.hostPlatform.isDarwin then
              pkgs.writeShellApplication {
                name = "rstudio";
                text = ''
                  rstudio_exe="''${MSSTATS_RSTUDIO_EXECUTABLE:-/Applications/RStudio.app/Contents/MacOS/RStudio}"
                  if [[ ! -x "$rstudio_exe" ]]; then
                    echo "RStudio Desktop was not found at $rstudio_exe. Install it or set MSSTATS_RSTUDIO_EXECUTABLE." >&2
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
                # The pinned RStudio recipe defaults to the end-of-life Electron 41.
                rstudio = pkgs.rstudio.override { electron_41 = pkgs.electron_43; };
              };

          shinyLauncher = pkgs.writeText "launch-msstats.R" ''
            port <- suppressWarnings(as.integer(Sys.getenv("MSSTATS_PORT", "3838")))
            if (is.na(port) || port < 1L || port > 65535L) {
              stop("MSSTATS_PORT must be an integer between 1 and 65535")
            }
            host <- Sys.getenv("MSSTATS_HOST", "127.0.0.1")

            app <- MSstatsShiny::launch_MSstatsShiny(port = port, host = host)
            shiny::runApp(app, host = host, port = port, launch.browser = FALSE)
          '';

          msstatsShiny = pkgs.writeShellApplication {
            name = "msstats-shiny";
            text = ''
              # Use Nix packages and ignore user R startup files.
              export R_LIBS_USER=/nonexistent
              exec ${rEnvironment}/bin/Rscript --vanilla ${shinyLauncher} "$@"
            '';
          };
        in
        {
          default = msstatsShiny;
          msstats-shiny = msstatsShiny;
          r = rEnvironment;
          inherit rstudio;
        }
      );

      apps = forAllSystems (
        system:
        let
          packages = self.packages.${system};
        in
        {
          # nix run
          default = {
            type = "app";
            program = "${packages.msstats-shiny}/bin/msstats-shiny";
          };

          # nix run .#r -- --vanilla
          r = {
            type = "app";
            program = "${packages.r}/bin/R";
          };

          # nix run .#rscript -- --vanilla analysis.R
          rscript = {
            type = "app";
            program = "${packages.r}/bin/Rscript";
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          packages = self.packages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = [
              packages.r
              packages.rstudio
              packages.msstats-shiny
            ];

            R_LIBS_USER = "/nonexistent";

            shellHook = ''
              echo "---- MSstats Analysis Shell ----"
              echo "Run R --vanilla for R, rstudio for RStudio, or msstats-shiny for the web app."
              echo "Default web address: http://127.0.0.1:3838"
            '';
          };
        }
      );
    };
}
