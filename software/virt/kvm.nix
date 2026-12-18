{ pkgs, ... }:
let
  ovmfFv = "${pkgs.OVMFFull.fd}/FV";
in
{
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = true;
      swtpm.enable = true;
      vhostUserPackages = with pkgs; [ virtiofsd ];
    };
  };
  programs.virt-manager.enable = true;

  systemd.tmpfiles.rules = [ "L+ /var/lib/qemu/firmware - - - - ${pkgs.qemu}/share/qemu/firmware" ];

  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true; # enable copy and paste between host and guest
  virtualisation.spiceUSBRedirection.enable = true;

  environment.systemPackages = with pkgs; [
    quickemu
    dnsmasq
  ];
  networking.firewall.trustedInterfaces = [ "virbr0" ];

  systemd.services.libvirtd.preStart = ''
    CODE_FD="${ovmfFv}/OVMF_CODE.ms.fd"
    VARS_FD="${ovmfFv}/OVMF_VARS.ms.fd"
    [ -e "$CODE_FD" ] || CODE_FD="${ovmfFv}/OVMF_CODE.fd"
    [ -e "$VARS_FD" ] || VARS_FD="${ovmfFv}/OVMF_VARS.fd"

    for xml in /var/lib/libvirt/qemu/*.xml; do
      [ -e "$xml" ] || continue
      if ${pkgs.xmlstarlet}/bin/xmlstarlet sel -t -v "/domain/os/loader" "$xml" | grep -q "^/nix/store/"; then
        ${pkgs.xmlstarlet}/bin/xmlstarlet ed -P -L \
          -u "/domain/os/loader" -v "$CODE_FD" \
          -u "/domain/os/nvram/@template" -v "$VARS_FD" \
          -d "/domain/os/@firmware" \
          -d "/domain/os/firmware" \
          "$xml"
      fi
    done
  '';
}
