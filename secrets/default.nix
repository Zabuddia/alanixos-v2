{ hostname, ... }:

{
  # Select this machine's encrypted document from the repository. The age key
  # installed on the machine is required to decrypt its values at activation.
  sops.defaultSopsFile = ./hosts/${hostname}.yaml;
  sops.age.keyFile = "/var/lib/sops-nix/key.txt";
}
