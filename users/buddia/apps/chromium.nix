{ pkgs, ... }:

{
  # Ungoogled Chromium provides Chromium without Google service integration.
  home-manager.users.buddia.programs.chromium = {
    enable = true;
    package = pkgs.ungoogled-chromium;
    commandLineArgs = [
      "--ozone-platform=wayland" # Use native Wayland instead of XWayland.
      # The VA-API decode workaround leaves other acceleration enabled.
      "--disable-features=VaapiVideoDecodeLinuxGL"
      "--homepage=about:blank"
      "--no-default-browser-check"
    ];
  };
}
