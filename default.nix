{ pkgs, lib, config, ... }:

let
  emacsclient =
    let
      alternative = lib.optionalString pkgs.stdenv.isDarwin "open -a emacs";
    in
      "emacsclient --create-frame --alternate-editor='${alternative}'";

  claude-agent-acp = import ./claude-agent-acp.nix { inherit pkgs; };

  update-straight-lockfile = pkgs.writeShellApplication {
    name = "update-straight-lockfile";
    runtimeInputs = [ config.programs.emacs.package pkgs.home-manager pkgs.jujutsu ];
    text = ''
      lockfile=~/.config/emacs/straight/versions/default.el
      lockfile_dotfiles=./modules/home/emacs/default.el

      [ -f $lockfile ] && rm $lockfile
      emacsclient --eval '(straight-freeze-versions)'
      mv $lockfile $lockfile_dotfiles
      sudo nixos-rebuild switch
      jj commit --message 'Emacs: update straight lockfile' $lockfile_dotfiles
    '';
  };
in
{
  home.packages = [
    claude-agent-acp
    pkgs.cmake # vterm
    pkgs.emacs-lsp-booster
    pkgs.libvterm-neovim
    pkgs.matugen
    pkgs.wl-clipboard
    update-straight-lockfile
  ];

  # for
  #   - git committing
  #   - less v
  home.sessionVariables.EDITOR = emacsclient;

  programs.fish.shellAliases = {
    e = "${emacsclient} --no-wait";
    ekill = "emacsclient --eval '(kill-emacs)'";
  };

  programs.emacs.enable = true;

  xdg.configFile = {
    "emacs/early-init.el".source = ./early-init.el;
    "emacs/init.el".source = ./init.el;
    "emacs/matugen-gypsum.el".source = ./matugen-gypsum.el;
    "emacs/straight/versions/default.el".source = ./default.el;
    "matugen/templates/emacs-colors.tpl".source = ./templates/emacs-colors.tpl;
    "matugen/config.toml".text = ''
      [config]

      [templates.emacs-colors]
      mode = "Dark"
      input_path = "${config.xdg.configHome}/matugen/templates/emacs-colors.tpl"
      output_path = "${config.xdg.configHome}/emacs/matugen-colors.conf"
    '';
  };
}
