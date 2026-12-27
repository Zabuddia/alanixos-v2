{ pkgs, ... }:

{
  # libvirt runs QEMU/KVM virtual machines; swtpm provides the TPM Windows 11 requires.
  virtualisation.libvirtd = {
    enable = true;
    qemu.swtpm.enable = true;
  };
  programs.virt-manager.enable = true; # Graphical libvirt machine manager.

  # Waydroid runs Android applications in a container.
  virtualisation.waydroid.enable = true;

  environment.systemPackages = with pkgs; [
    quickemu # Downloads and starts preconfigured operating-system VMs.
    quickgui # Graphical front end for quickemu.
  ];
}
