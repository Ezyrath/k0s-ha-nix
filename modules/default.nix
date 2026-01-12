{ ... }:

{
  imports = [
    ./k0s.nix
    ./network.nix
    ./keepalived.nix
    ./haproxy.nix
    ./sops.nix
  ];
}
