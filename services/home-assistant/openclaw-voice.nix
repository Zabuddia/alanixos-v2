{ pkgs, ... }:

{
  # Install the conversation integration for Assist. Gateway pairing and voice
  # pipeline selection are owned by the Home Assistant UI.
  services.home-assistant.customComponents = [
    (pkgs.buildHomeAssistantComponent rec {
      owner = "ddrayne";
      domain = "openclaw";
      version = "1.10.1";

      src = pkgs.fetchFromGitHub {
        inherit owner;
        repo = "openclaw-homeassistant";
        tag = "v${version}";
        hash = "sha256-qY11kr4Qf7erGLs4rJUk4yW2Jdo20dCTSdSOmfBxuNo=";
      };

      # Match the Python package set used by Home Assistant.
      dependencies = [ pkgs.home-assistant.python3Packages.websockets ];
    })
  ];
}
