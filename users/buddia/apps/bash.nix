{
  # Home Manager configures interactive Bash and repository shortcuts.
  home-manager.users.buddia.programs.bash = {
    enable = true;
    enableCompletion = true;
    shellAliases = {
      ll = "ls -alh";
      # The alias expects the checkout root. A path reference includes untracked modules.
      rebuild = ''sudo nixos-rebuild switch --flake "path:$PWD#$(hostname)"'';
    };
  };
}
