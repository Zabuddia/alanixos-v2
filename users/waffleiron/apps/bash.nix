{
  # Home Manager configures interactive Bash and repository shortcuts.
  home-manager.users.waffleiron = {
    programs.bash = {
      enable = true;
      enableCompletion = true;
      shellAliases = {
        ll = "ls -alh";
        # The alias expects the checkout root. A path reference includes untracked modules.
        rebuild = ''sudo nixos-rebuild switch --flake "path:$PWD#$(hostname)"'';
      };
      # Hermes Agent installs its command in ~/.local/bin.
      # Both login and non-login interactive shells need it on PATH.
      profileExtra = ''
        case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac
      '';
      bashrcExtra = ''
        case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac
      '';
    };
  };
}
