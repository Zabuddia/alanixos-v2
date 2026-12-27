{ pkgs, pkgs-unstable, ... }:

{
  home-manager.users.waffleiron = {
    # VSCodium is VS Code built without Microsoft's branding and telemetry.
    programs.vscodium = {
      enable = true;
      package = pkgs.vscodium;
      profiles.default.extensions = with pkgs.vscode-extensions; [
        continue.continue # AI coding assistant.
        esbenp.prettier-vscode # Code formatter.
        jnoortheen.nix-ide # Nix language support.
        llvm-vs-code-extensions.vscode-clangd # C and C++ language server.
        ms-python.python # Python language support.
        rust-lang.rust-analyzer # Rust language server.
        vadimcn.vscode-lldb # Native debugger.
      ];
    };

    # Cursor is an AI-focused editor that updates frequently, so it uses unstable.
    home.packages = [ pkgs-unstable.code-cursor ];
  };
}
