# Nix Analysis/Dev Environments

This is my repo for all of my nix development and analysis flake *templates*.
The general purpose is to serve as a jumping off point for flakes that
I re-use frequently.

For anyone who finds this and is not familiar with the benefits of Nix the
10,000 ft overview is that this workflow provides a single way to standardize
dependencies across different languages. So one project could be statistical
analysis using Rlang using one of these templates and another could be a
monte-carlo model written in Python BUT all of the dependencies are managed
in the same way between both projects (using nix). The other main benefit is
that it can allow complete pinning of dependencies, so I can delete everything
and as long as I have a copy of the flake and the code I can, with a single command,
get back to a running environment.

## Example Usage

Here is an example workflow for a new RStudio-based analysis project:

```bash
mkdir new_rlang_analysis
cd new_rlang_analysis
git init
nix flake init -t github:andrew2165/nix-flake-templates#rlang
```

Then edit the new flake to include the desired packages/environmental variables
and to pin the dependencies (one of the whole reasons to use flakes). 

E.g., altering line #6 in [./rlang/flake.nix](./rland/flake.nix) from

```nix
nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
```

to 

```nix
nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
```


and then proceed with the analysis or development!


## MSstatsShiny

Create an MSstats R environment with the MSstatsShiny web app:

```bash
mkdir new_msstats_analysis
cd new_msstats_analysis
git init
nix flake init -t github:andrew2165/nix-flake-templates#msstatsshiny
git add flake.nix flake.lock
nix run
```

Open http://127.0.0.1:3838. To open RStudio with `MSstats` and `MSstatsShiny`
available, run `nix develop` and then `rstudio`. The shell also provides `R`,
`Rscript`, and `msstats-shiny`. The lock file pins the exact `nixos-26.05`
revision. Set `MSSTATS_PORT` or `MSSTATS_HOST` to change the Shiny listen address.

## MSstatsShiny-AP

Use the `msstatsshiny-ap` template for Affinity Profiling. It pins three GitHub
forks by commit. **MSstatsShiny-AP** launches the app, **MSstats-AP** handles
label-free analysis, and **MSstatsTMT-AP** handles TMT analysis.

```bash
mkdir new_msstats_ap_analysis
cd new_msstats_ap_analysis
git init
nix flake init -t github:andrew2165/nix-flake-templates#msstatsshiny-ap
git add flake.nix flake.lock
nix run
```

Run `nix develop` and then `rstudio` to open RStudio with `MSstatsAP`,
`MSstatsTMTAP`, and `MSstatsShinyAP` available. The shell also provides `R`,
`Rscript`, and `msstats-shiny`. The fork commits are pinned in the template's
flake and lock file.

Shiny opens the default browser at http://127.0.0.1:3838. Set `MSSTATS_PORT`
or `MSSTATS_HOST` to change the listen address, or set `MSSTATS_OPEN_BROWSER=0`
to start without opening a browser.

### RStudio on macOS

Both shells launch RStudio Desktop from `/Applications/RStudio.app` with the
template's Nix-managed R and packages. If RStudio is installed elsewhere, set
`MSSTATS_RSTUDIO_EXECUTABLE` to the executable inside the app bundle.
