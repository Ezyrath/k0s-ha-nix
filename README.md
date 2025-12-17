# k0s-ha-nix

Config template for NixOS with k0s (Zero Friction Kubernetes)

## Requirements

- sops-nix
- nftables
- ipv6

> This template is configured for use ipv6 only

### enable nftables and disable firewalld
```nix
{ 
  networking = {
    nftables.enable = true;
    firewall.enable = false;
  };
}
```

### create a password for keepalived
add this to your sops secrets yaml file with the key `k0s_keepalived_pass`
```bash
openssl rand -base64 32
```

## Installation in your NixOS configuration

1. Install the first node
2. apply the fix ([see below](#post-installation-fixes))
3. get the join token from the first node ([see below](#get-the-join-token))
4. install the other nodes

### node1
```nix
{
  imports = [
    ./k0s/k0s.nix
  ];

  services.k0s = {
    enable = true;
    role = "controller+worker";
    clusterName = "k8s.example.com";
    ha = {
      vipv6 = "fd01::10/16";
      vipInterface = "enp7s0";
      publicInterface = "enp6s0";
      nodes = {
        node1.ipv6 = "fd01::100";
        node2.ipv6 = "fd01::101";
        node3.ipv6 = "fd01::102";
      };
    };
    network = {
      ipv6 = "fd01::100/16";
      extraTCPPublicPorts = [
        "6443"
      ];
    };
  };
}
```

### node2
```nix
{
  imports = [
    ./k0s/k0s.nix
  ];

  services.k0s = {
    enable = true;
    role = "worker";
    clusterName = "k8s.example.com";
    extraFlags = "--token-file ${config.sops.secrets.k0s_join_token.path}";
    ha = {
      vipv6 = "fd01::10/16";
      vipInterface = "enp7s0";
      publicInterface = "enp6s0";
      nodes = {
        node1.ipv6 = "fd01::100";
        node2.ipv6 = "fd01::101";
        node3.ipv6 = "fd01::102";
      };
    };
    network = {
      ipv6 = "fd01::101/16";
      extraTCPPublicPorts = [
        "6443"
      ];
    };
  };
}
```

### node3
```nix
{
  imports = [
    ./k0s/k0s.nix
  ];

  services.k0s = {
    enable = true;
    role = "worker";
    clusterName = "k8s.example.com";
    extraFlags = "--token-file ${config.sops.secrets.k0s_join_token.path}";
    ha = {
      vipv6 = "fd01::10/16";
      vipInterface = "enp7s0";
      publicInterface = "enp6s0";
      nodes = {
        node1.ipv6 = "fd01::100";
        node2.ipv6 = "fd01::101";
        node3.ipv6 = "fd01::102";
      };
    };
    network = {
      ipv6 = "fd01::102/16";
      extraTCPPublicPorts = [
        "6443"
      ];
    };
  };
}
```

## Post-Installation Fixes

Run these commands immediately after setting up the cluster to fix connectivity issues (Calico/Konnectivity) and DNS loops.

### 1. Fix Konnectivity Agent (hostNetwork)
Solves `No agent available` errors for `kubectl logs/exec`.
```bash
kubectl patch ds konnectivity-agent -n kube-system --patch-file fix/konnectivity-patch.yaml
kubectl rollout restart ds/konnectivity-agent -n kube-system
```

### 2. Fix CoreDNS Loop
Solves CoreDNS `CrashLoopBackOff` loop due to local resolver.
```bash
kubectl apply -f fix/coredns-fix.yaml
kubectl rollout restart deployment/coredns -n kube-system
```

## Get the join token
1. Execute this command on the first node
```bash
sudo k0s token create --role=controller --expiry=1h > token-file
```
2. add to your sops secrets yaml file with the key `k0s_join_token`