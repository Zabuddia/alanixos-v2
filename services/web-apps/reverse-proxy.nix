{ config, ... }:

{
  # Individual application modules declare their domains and proxy routes.
  # This profile defines the shared HTTPS entry point.
  services.caddy = {
    enable = true;
    email = config.security.acme.defaults.email;
  };

  # Only Caddy's standard HTTP and HTTPS ports are opened. Application backend
  # ports remain loopback-only even though WireGuard itself is trusted.
  networking.firewall.allowedTCPPorts = [
    80
    443
  ];
}
