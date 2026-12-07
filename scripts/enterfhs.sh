#!/usr/bin/env bash
set -euo pipefail

pkgs=()
cmd=()
parsing_pkgs=true

usage() {
  cat <<'EOF'
Usage: enterfhs [packages...] [-- command [args...]]

Build a temporary Nix FHS environment with the specified Nixpkgs attributes
and enter an interactive shell or execute a command inside it.

Examples:
  enterfhs zlib openssl gcc          # Enter an interactive shell with libraries
  enterfhs xorg.libX11 libGL         # Supports dot-separated attribute paths
  enterfhs zlib -- ./my-binary       # Run a binary directly inside the FHS env
EOF
}

for arg in "$@"; do
  if $parsing_pkgs; then
    case "$arg" in
      -h|--help)
        usage
        exit 0
        ;;
      --)
        parsing_pkgs=false
        ;;
      *)
        pkgs+=("$arg")
        ;;
    esac
  else
    cmd+=("$arg")
  fi
done

pkg_list="${pkgs[*]:-}"

echo "Building FHS environment${pkg_list:+ ($pkg_list)}..." >&2

export NIXPKGS_ALLOW_UNFREE=1

fhs_out=$(nix-build --no-out-link -E "
  let
    config = { allowUnfree = true; };
    pkgs =
      if (builtins.tryEval <nixpkgs>).success
      then import <nixpkgs> { inherit config; }
      else (builtins.getFlake \"nixpkgs\").legacyPackages.\${builtins.currentSystem};

    pkgNames = pkgs.lib.filter (s: s != \"\") (pkgs.lib.splitString \" \" \"$pkg_list\");
    resolvePkg = name: pkgs.lib.getAttrFromPath (pkgs.lib.splitString \".\" name) pkgs;
  in
  pkgs.buildFHSEnv {
    name = \"enterfhs-env\";
    targetPkgs = p: (map resolvePkg pkgNames) ++ (with p; [
      bashInteractive
      coreutils
    ]);
    multiPkgs = p: with p; [
      zlib
    ];
    runScript = \"bash\";
  }
")

export IN_FHS_ENV=1

if [ ${#cmd[@]} -eq 0 ]; then
  exec "$fhs_out/bin/enterfhs-env"
else
  exec "$fhs_out/bin/enterfhs-env" -c 'exec "$@"' -- "${cmd[@]}"
fi
