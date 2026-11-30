{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = with pkgs; [
          ansible
          ansible-lint
          ansible-language-server
          yamllint
          (python3.withPackages (
            ps: with ps; [
              proxmoxer
              netaddr
              jmespath
              kubernetes
            ]
          ))

          opentofu
          tflint
          tofu-ls

          kubectl
          kubernetes-helm
          kustomize
          helm-ls
          fluxcd
          kubeconform
          cilium-cli
          k9s

          age
          sops
          ssh-to-age
          gitleaks
          pre-commit
          yq-go
          jq
          shellcheck
          shfmt
          nixd
          nixfmt
        ];

        shellHook = ''
          repo_root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
          export ANSIBLE_CONFIG="$repo_root/ansible/ansible.cfg"
          export KUBECONFIG="$repo_root/.kube/config"

          if [ -d "$repo_root/.git" ] && [ ! -f "$repo_root/.git/hooks/pre-commit" ] && [ -f "$repo_root/.pre-commit-config.yaml" ]; then
            pre-commit install >/dev/null
          fi
        '';

      };
    };
}
