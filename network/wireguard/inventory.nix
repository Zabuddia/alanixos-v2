let
  inherit (import ../site.nix) dnsZone;
in
rec {
  # All remote peers connect through this always-on machine.
  hub = "alan-main-server";

  # Virtual addresses are independent of every machine's physical LAN.
  prefixLength = 24;
  subnet = "10.100.0.0/${toString prefixLength}";
  ipv6Prefix = "fdf4:c409:51c7";
  ipv6Subnet = "${ipv6Prefix}::/64";
  # Use the final IPv4 component as the stable IPv6 host identifier.
  ipv6Address =
    peer: "${ipv6Prefix}::${builtins.elemAt (builtins.match "10\\.100\\.0\\.([0-9]+)" peer.address) 0}";

  # OpenWrt resolves the standard endpoint to the hub's LAN address at home.
  endpointHost = "wireguard.${dnsZone}";
  # This name resolves to the public IP on Wi-Fi and cellular, so it stays
  # reachable when a running tunnel switches networks.
  mobileEndpointHost = "wireguard-mobile.${dnsZone}";
  endpointHosts = [
    endpointHost
    mobileEndpointHost
  ];
  port = 51820;
  endpoint = "${endpointHost}:${toString port}";

  # Addresses and keys stay attached to physical machines when roles change.
  # NixOS private keys live in host SOPS files. External devices keep their own.
  nixosPeers = {
    alan-main-server = {
      address = "10.100.0.1";
      publicKey = "N7ZJS7K5oTlfRl0eDg0hcbWJXtyinHMDg5codoHubAg=";
    };
    alan-ai-server = {
      address = "10.100.0.2";
      publicKey = "CPgaziLt9mszNM+ws9FqA+j24FJoXI3voRdd+IZqyRE=";
    };
    alan-framework-laptop = {
      address = "10.100.0.3";
      publicKey = "42X/dFZ5DMhtfdlhNxSife5vbDJk1q0x84/NU7+28gM=";
    };
    alan-home-server = {
      address = "10.100.0.4";
      publicKey = "DW9410EVNL3StWTMXlZQjupzposPOblWjjetlzDoNkc=";
    };
    alan-bitcoin-node = {
      address = "10.100.0.5";
      publicKey = "4BDnRN6t6X+fz8gTeYgRjw7p47luwLY6y+BFkXFEc2k=";
    };
    alan-backup-server = {
      address = "10.100.0.6";
      publicKey = "t/1kMO1teTzffhdo1jozYWoEMimLrXNm726KY/k603c=";
    };
    alan-tv-pc = {
      address = "10.100.0.7";
      publicKey = "/9LFcpLU/NbZ3Uxh21uthOGOdRxbQNhyTVL4Rp7+TTs=";
    };
    randy-tv-pc = {
      address = "10.100.0.8";
      publicKey = "BfkoesQqw760koMzeBvq8W9Rpa/7A0KOuuoplO7xxy0=";
    };
    randy-main-server = {
      address = "10.100.0.9";
      publicKey = "ii5JigjlHp7rL0v3hXSEsqPl3Zc06CbE76PexpPYbDg=";
    };
    randy-lenovo-laptop = {
      address = "10.100.0.11";
      publicKey = "UWWWuetzjWrW1JQGNKjnr04ARvLYqleysf87y4LiwFQ=";
    };
  };

  # Phones and other clients that run outside this flake.
  externalPeers = {
    randy-flint2-router = {
      address = "10.100.0.12";
      publicKey = "aLLim79xHd5HT7Y8BcpeZjbxyNX2+kCFCS0A5Q0VZTM=";
    };
    alan-fairphone = {
      address = "10.100.0.10";
      publicKey = "j6NlK6or2OwLvFfUzZ8Om58MzxPO6JP/LJGJpL3YAn4=";
    };
    alan-pikvm = {
      address = "10.100.0.15";
      publicKey = "FAt/Xq07gsRxMzHRpVhB68k9afj973gmm93tOaaWjEw=";
    };
  };

  # The hub uses both sets. Only NixOS peers have matching flake outputs.
  peers = nixosPeers // externalPeers;
}
