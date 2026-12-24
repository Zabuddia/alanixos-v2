{ lib, ... }:

let
  # With two discrete GPUs and 16 GiB of system RAM, the default TTM pool can
  # exhaust system memory when the driver migrates GPU buffers into RAM.
  gpuParams = [
    "amdgpu.runpm=0"
    "ttm.pages_limit=524288" # 2 GiB of 4 KiB pages
    "ttm.page_pool_size=65536" # 256 MiB of cached pages
  ];
in
{
  boot.kernelParams = gpuParams;

  systemd.services.ai-inkling = {
    # Keep startup manual until the corrected GPU memory settings are tested.
    wantedBy = lib.mkForce [ ];
    serviceConfig.Restart = lib.mkForce "no";

    # The safeguards take effect at boot. A switch on an older kernel command
    # line must not start a workload that previously exhausted system RAM.
    unitConfig.ConditionKernelCommandLine = gpuParams;

    # Both RX 6800s have a small CPU-visible PCIe memory aperture.
    environment.GGML_VK_DISABLE_HOST_VISIBLE_VIDMEM = "1";

    # Prefer reclaiming the inference process if userspace RAM is exhausted.
    serviceConfig.OOMScoreAdjust = 500;
  };
}
