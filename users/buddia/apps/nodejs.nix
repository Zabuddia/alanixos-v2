{ pkgs, ... }:

{
  # Node.js runs JavaScript tooling and applications outside the browser.
  # Project lockfiles pin application dependencies independently of the runtime.
  home-manager.users.buddia.home.packages = [ pkgs.nodejs ];
}
