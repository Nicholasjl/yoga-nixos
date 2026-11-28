{
  inputs.nixpkgs.url = "https://releases.nixos.org/nixos/26.05/nixos-26.05.15079.0dc498bfe49b/nixexprs.tar.xz";
  inputs.home-manager.url = "tarball+https://codeload.github.com/nix-community/home-manager/tar.gz/6480d7d8533b88c78cc6dcda395ab89cd546e450";
  inputs.home-manager.inputs.nixpkgs.follows = "nixpkgs";
  inputs.tudor.url = "tarball+https://codeload.github.com/lew/nixos-06cb-00be-fingerprint-sensor/tar.gz/2b071d77be32a5f0c9afef12b0b64b2b8e0781f5";
  inputs.tudor.inputs.synatudor-src.url = "tarball+https://codeload.github.com/Popax21/synaTudor/tar.gz/31dfdb06107fd1c35c9f9ceae72617e98eccc43a";
  outputs = { nixpkgs, home-manager, tudor, ... }: {
    nixosConfigurations.yoga = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./options.nix
        ({ lib, ... }: {
          imports = lib.optional (builtins.pathExists ./local.nix) ./local.nix;
        })
        tudor.nixosModules.default
        home-manager.nixosModules.home-manager
        ./fingerprint.nix
        ./hapi-runner.nix
        ./configuration.nix
        ./desktop.nix
        ./home.nix
      ];
    };
  };
}
