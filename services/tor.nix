{
  config,
  lib,
  pkgs,
  ...
}:

let
  socks = config.services.tor.client.socksListenAddress;
in
{
  services.tor = {
    enable = true;
    # The local SOCKS listener serves outbound onion connections. The host's
    # regular network routing continues to work without a proxy.
    client.enable = true;

    # The service name determines the persistent onion identity directory.
    # Tor forwards to the key-only SSH daemon over loopback.
    relay.onionServices.sshd = {
      version = 3;
      map = [
        {
          port = 22;
          target = {
            addr = "127.0.0.1";
            port = builtins.head config.services.openssh.ports;
          };
        }
      ];
    };
  };

  # Tor resolves .onion names through SOCKS. Other SSH destinations use
  # their normal network routes and host-key checks.
  programs.ssh.hosts."*.onion" = {
    order = 100;
    ProxyCommand = "${lib.getExe' pkgs.nmap "ncat"} --proxy ${socks.addr}:${toString socks.port} --proxy-type socks5 --proxy-dns remote %h %p";
  };
}
