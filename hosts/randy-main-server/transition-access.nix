{
  # Keep the existing Headscale connection available until the WireGuard hub is live.
  services.tailscale = {
    enable = true;
    disableUpstreamLogging = true;
  };

  # A private SSH fallback while Alan's main server and its access services are off.
  # Remove this route after verifying SSH through the new WireGuard hub.
  services.tor = {
    enable = true;
    relay.onionServices.randy-cutover = {
      map = [
        {
          port = 22;
          target.addr = "127.0.0.1";
          target.port = 22;
        }
      ];
      authorizedClients = [ "descriptor:x25519:DQZOSDT3EKWZ3RUYHNUY4R3N2GHKYOT56UBU2IEGNCKP43PRGEJA" ];
    };
  };
}
