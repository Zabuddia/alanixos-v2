{ hostname, ... }:

{
  # The hostname selects the encrypted document. A host age identity at the
  # configured runtime path decrypts the document during activation.
  sops.defaultSopsFile = ./hosts/${hostname}.yaml;
  sops.age.keyFile = "/var/lib/sops-nix/key.txt";
}
