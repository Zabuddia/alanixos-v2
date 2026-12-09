{
  # Sound goes to the TV over the GPU's HDMI audio. Nothing is connected to the
  # motherboard's onboard audio, so disable it; otherwise WirePlumber may pick
  # its optical output as the default and the TV stays silent.
  services.pipewire.wireplumber.extraConfig."51-tv-hdmi-only" = {
    "monitor.alsa.rules" = [
      {
        matches = [ { "device.name" = "alsa_card.pci-0000_06_00.6"; } ];
        actions.update-props."device.disabled" = true;
      }
    ];
  };
}
