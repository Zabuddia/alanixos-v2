{
  # Desktop AI applications. Those not in Nixpkgs are packaged in their own modules.
  imports = [
    ./apps/bionic.nix
    ./apps/claude-desktop.nix
    ./apps/unsloth.nix
  ];
}
