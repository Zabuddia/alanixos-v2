{
  config,
  lib,
  pkgs,
  utils,
  ...
}:

let
  # All storage hosts use the same mount point, but each host declares its own
  # disk identifier and the directories that belong on that disk.
  bulk = "/srv/bulk";
  bulkMount = "${utils.escapeSystemdPath bulk}.mount";
  inherit (config) bulkStorage;

  # Keep disk-specific rules separate from global tmpfiles setup. Running them
  # before the HDD mounts would create directories on the operating-system SSD.
  directoryRules = pkgs.writeText "bulk-storage.conf" (
    lib.concatLines ([ "d ${bulk} 0755 root root - -" ] ++ bulkStorage.directoryRules)
  );
in
{
  options.bulkStorage = {
    # Hosts and application modules contribute rules to this list. systemd
    # handles ownership, modes, and repeated creation of existing directories.
    directoryRules = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "systemd-tmpfiles rules for directories on the mounted bulk disk.";
    };

    # Each application or backup job declares its own dependency. The storage
    # profile stays independent of particular application names and hostnames.
    consumers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Systemd units that require the prepared bulk-storage directories.";
    };
  };

  config = {
    assertions = [
      {
        assertion = builtins.hasAttr bulk config.fileSystems;
        message = "The bulk-storage profile requires a filesystem mounted at ${bulk}.";
      }
    ];

    # Mount activation brings this oneshot up even when the drive was late to
    # mount. A failed or missing mount prevents consumers from starting.
    systemd.services.bulk-storage = {
      description = "Prepare directories on the bulk data disk";
      wantedBy = [ bulkMount ];
      # Stop the preparation unit when the mounted filesystem disappears.
      bindsTo = [ bulkMount ];
      after = [
        bulkMount
        "systemd-tmpfiles-setup.service"
      ];
      requiredBy = bulkStorage.consumers;
      before = bulkStorage.consumers;
      # A directory with the correct name on the SSD is insufficient.
      unitConfig.AssertPathIsMountPoint = bulk;
      serviceConfig = {
        Type = "oneshot";
        # Apply the rules once per mount, including after a remount.
        RemainAfterExit = true;
        ExecStart = "${config.systemd.package}/bin/systemd-tmpfiles --create ${directoryRules}";
      };
    };
  };
}
