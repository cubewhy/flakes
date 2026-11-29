{
  config,
  pkgs,
  lib,
  ...
}:

let
  customWatermark =
    pkgs.runCommand "nixos-custom-watermark"
      {
        nativeBuildInputs = [
          pkgs.imagemagick
          pkgs.noto-fonts-cjk-sans
        ];
      }
      ''
        mkdir -p $out

        LOGO="${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake.png"

        magick "$LOGO" \
          \( -background none -fill "#E5E9F0" \
             -font "Noto-Sans-CJK-SC-Medium" -pointsize 28 \
             label:"你所热爱的，就是你的Linux。" \) \
          -gravity West +smush +24 \
          "$out/watermark.png"
      '';

  customPlymouthTheme = pkgs.runCommand "nixos-bgrt-custom" { } ''
    DIR=$out/share/plymouth/themes/nixos-custom
    mkdir -p "$DIR"

    cp -r ${pkgs.plymouth}/share/plymouth/themes/spinner/* "$DIR/"
    cp ${pkgs.plymouth}/share/plymouth/themes/bgrt/bgrt.plymouth "$DIR/nixos-custom.plymouth"
    chmod -R +w "$DIR"

    sed -i \
      -e "s|^Name=.*|Name=NixOS Custom|" \
      -e "s|^ImageDir=.*|ImageDir=$DIR|" \
      "$DIR/nixos-custom.plymouth"

    cp ${customWatermark}/watermark.png "$DIR/watermark.png"
  '';
in
{
  boot = {
    plymouth = {
      enable = true;
      theme = "nixos-custom";
      themePackages = [ customPlymouthTheme ];
    };

    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];
  };
}
