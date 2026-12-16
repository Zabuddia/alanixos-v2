{
  # Model APIs, speech services, and the assistant gateway have separate lifecycles.
  imports = [
    ./models.nix # Local inference servers and their shared API.
    ./openclaw.nix # Jarvis gateway, tools, secrets, and workspace.
    ./speech.nix # Home Assistant's Wyoming speech services.
    ./tv-media.nix # Living-room playback commands for Jarvis.
  ];
}
