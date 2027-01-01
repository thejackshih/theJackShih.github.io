{ pkgs ? import (fetchTarball "https://github.com/NixOS/nixpkgs/archive/dd3cfcafd3168dacca0c76edcb40f60247041ade.tar.gz"){}}:
pkgs.mkShell {
  packages = with pkgs; [
    git
    (emacs-nox.pkgs.withPackages (epkgs: [
      epkgs.htmlize
      epkgs.nix-mode
      epkgs.powershell
      epkgs.vimrc-mode
    ]))
  ];
}