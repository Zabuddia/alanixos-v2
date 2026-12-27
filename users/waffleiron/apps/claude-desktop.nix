{
  inputs,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  claude-code = pkgs-unstable.claude-code;
in
{
  home-manager.users.waffleiron.home.packages = [
    inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop
    claude-code
  ];

  # Cowork would otherwise detect KVM and wait for a VM image that Linux never
  # downloads. The host backend runs Claude Code directly through nix-ld.
  environment.sessionVariables.COWORK_VM_BACKEND = "host";

  # Cowork expects the Claude Code CLI at the npm global-install path.
  systemd.tmpfiles.rules = [
    "L /usr/local/bin/claude - - - - /etc/profiles/per-user/waffleiron/bin/claude"
  ];
}
