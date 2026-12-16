let
  # Reserve this address on the home router so Voice PE has a stable URL.
  address = "192.168.10.212";
  port = 8123;
in
{
  # The speaker fetches Assist audio from this URL over the home Wi-Fi.
  services.home-assistant.config.homeassistant.internal_url = "http://${address}:${toString port}";

  # Match the home IPv4 subnet and the destination on Wi-Fi. VPN access is handled by wg0.
  networking.firewall.extraCommands = ''
    iptables -w -A nixos-fw -i wlp3s0 -s 192.168.10.0/24 -d ${address} \
      -p tcp --dport ${toString port} -j nixos-fw-accept
  '';
}
