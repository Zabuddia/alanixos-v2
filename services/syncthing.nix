{
  config,
  hostname,
  lib,
  ...
}:

let
  wireguard = import ../network/wireguard/inventory.nix;
  port = 22000;
  address = name: "tcp4://${wireguard.peers.${name}.address}:${toString port}";

  # Device IDs are public. Add each device to the WireGuard inventory first.
  deviceIds = {
    alan-main-server = "T2A5KHX-ODO7I5H-5AAU2LM-3LFQWLK-MKYYGKN-ALCEFV6-767JX7S-Q66PKAM";
    alan-framework-laptop = "6UEBWVO-BY3P7ST-O6V6JMJ-PFITZZH-7K6U7N5-KLUTIBE-D67LF3C-DMDQMQ5";
    alan-fairphone = "RLJVXJG-TKHG4OK-O5GVEFH-IOV2BZT-VJOFJEJ-I2ISN7C-WNQZXI5-YYBGYAH";
  };

  # Each folder ID is shared by the listed devices. A null path means the
  # device is configured outside NixOS and chooses its path there.
  folders.dufs = {
    alan-main-server = config.services.dufs.servePath;
    alan-framework-laptop = "/home/buddia/dufs";
    alan-fairphone = null;
  };

  # The share lives on the storage server even if the WireGuard hub moves.
  isServer = hostname == "alan-main-server";
  peers = lib.filterAttrs (name: id: name != hostname && id != null) deviceIds;
  localFolders = lib.filterAttrs (_: paths: (paths.${hostname} or null) != null) folders;
  tunnelService =
    if config.wireguard.fullTunnel.enable then "wg-quick-wg0.service" else "wireguard-wg0.service";
in
{
  services.syncthing = {
    enable = true;
    # Dufs and Syncthing share the users group. On the laptop, run as the
    # desktop user so new files in the synced folder belong to that user.
    user = if isServer then "syncthing" else "buddia";
    group = "users";
    guiAddress = "127.0.0.1:8384";
    openDefaultPorts = false;
    overrideDevices = true;
    overrideFolders = true;

    settings = {
      devices = lib.mapAttrs (name: id: {
        inherit id;
        addresses = [ (address name) ];
      }) peers;

      folders = lib.mapAttrs (
        name: paths:
        {
          path = paths.${hostname};
          devices = lib.intersectLists (lib.attrNames peers) (lib.attrNames paths);
          type = "sendreceive";
          # Android permissions must not override the server's shared group access.
          ignorePerms = true;
        }
        // lib.optionalAttrs (isServer && name == "dufs") {
          versioning = {
            type = "simple";
            fsPath = "/srv/bulk/syncthing-versions/dufs";
            params.keep = "10";
          };
        }
      ) localFolders;

      # WireGuard supplies stable peer addresses, including when the laptop roams.
      options = {
        listenAddresses = [ (address hostname) ];
        localAnnounceEnabled = false;
        globalAnnounceEnabled = false;
        relaysEnabled = false;
        natEnabled = false;
        urAccepted = -1;
      };
    };
  };

  systemd.services.syncthing = {
    # Wait for the tunnel address before binding the sync listener.
    requires = [ tunnelService ];
    after = [ tunnelService ] ++ lib.optional isServer "srv-bulk.mount";
    bindsTo = lib.optional isServer "srv-bulk.mount";
    serviceConfig.UMask = "0007";
  };
}
// lib.optionalAttrs isServer {
  bulkStorage.directoryRules = [
    "d ${config.services.syncthing.settings.folders.dufs.versioning.fsPath} 0700 ${config.services.syncthing.user} ${config.services.syncthing.group} - -"
  ];
  bulkStorage.consumers = [ "syncthing.service" ];
}
