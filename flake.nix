{
  description = "Guix VM testbed and minimal Nonguix migration workspace";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          curl
          git
          gnupg
          jq
          openssh
          qemu
          socat
        ];

        OVMF_CODE = "${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
        OVMF_VARS_TEMPLATE = "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";

        shellHook = ''
          export GUIX_TEST_ROOT="$PWD"
          export PATH="$PWD/scripts:$PATH"
        '';
      };
    };
}
