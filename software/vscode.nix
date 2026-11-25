{ pkgs, ... }:
let
  dotnet-combined = (
    with pkgs.dotnetCorePackages;
    combinePackages [
      sdk_10_0
    ]
  );
in
{
  environment.systemPackages = [
    dotnet-combined
    pkgs.vscode
  ];

  environment.etc."dotnet/dotnet".source = "${dotnet-combined}/bin/dotnet";

  environment.sessionVariables = {
    DOTNET_ROOT = "${dotnet-combined}";
  };
}
