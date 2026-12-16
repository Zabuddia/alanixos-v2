let
  inherit (import ./wireguard/inventory.nix) dnsZone peers;
  address = peers.alan-tv-pc.address;
  port = 8099;
in
{
  inherit address port;
  url = "http://${address}:${toString port}";
  homeAssistant = peers.alan-home-server.address;
  openclaw = peers.alan-ai-server.address;
  invidious = "https://invidious.${dnsZone}";
}
