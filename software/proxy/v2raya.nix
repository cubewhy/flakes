{ ... }:

{
  virtualisation.oci-containers = {
    backend = "podman";
    containers.v2raya = {
      image = "ghcr.io/v2raya/v2raya:latest";
      autoStart = true;
      extraOptions = [
        "--privileged"
        "--network=host"
      ];
      environment = {
        V2RAYA_LOG_FILE = "/tmp/v2raya.log";
      };
      volumes = [
        "/run/current-system/kernel-modules:/lib/modules:ro"
        "/etc/resolv.conf:/etc/resolv.conf"
        "/etc/v2raya:/etc/v2raya"
      ];
    };
  };

  networking.proxy = {
    default = "http://127.0.0.1:20172";
    noProxy = "127.0.0.1,localhost,internal.domain";
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = "127.0.0.1:52353";
      DNSSEC = false;
      Domains = [ "~." ];
      FallbackDns = [
        "223.5.5.5"
        "1.1.1.1"
      ];
    };
  };

  # Disable IPv6 resolving
  # Please manual edit the DNS settings in v2raya
  # Set foreign DNS to 127.0.0.1:5354
  services.dnsmasq = {
    enable = true;
    resolveLocalQueries = false;
    settings = {
      listen-address = "127.0.0.1";
      port = 5354;
      bind-interfaces = true;
      no-resolv = true;
      server = [ "1.1.1.1" ];
      filter-AAAA = true;
      cache-size = 1000;
    };
  };
}
