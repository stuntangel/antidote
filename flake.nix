{
  description = "Emacs config with straight.el";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    let
      claude-agent-acp = import ./claude-agent-acp.nix { inherit pkgs; };
    in
    {
      # Home-manager module for importing from a parent flake
      homeManagerModules.default = import ./default.nix;

      # Dev shell for testing the config
      devShells.${system}.default = pkgs.mkShell {
        packages = [
          pkgs.claude-code
          claude-agent-acp
          pkgs.emacs
          pkgs.emacs-lsp-booster
          pkgs.libvterm-neovim
          pkgs.wl-clipboard
          pkgs.matugen
          pkgs.git
          pkgs.mpv
          pkgs.yt-dlp
          pkgs.emacsPackages.nerd-icons
        ];

        shellHook = ''
          export EMACS_INIT_DIR="$(pwd)"
          echo "Emacs dev shell ready."
          echo "  Test config:  emacs -Q --batch -l early-init.el -l init.el"
          echo "  Run Emacs:    emacs --init-directory $EMACS_INIT_DIR"
        '';
      };
    };
}
