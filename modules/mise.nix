{
  pkgs,
  lib,
  isDarwin,
  ...
}:
{
  # uv backs mise's pipx: tools (uv tool install).
  home.packages = [ pkgs.uv ];

  programs.mise = {
    enable = true;
    enableFishIntegration = true;
    globalConfig.tools = lib.optionalAttrs isDarwin {
      # nixpkgs' python3Packages.osxphotos is marked broken on darwin
      # (missing utitools), so install it from PyPI. It needs Python >= 3.10;
      # pin 3.13 so uv doesn't pick the system 3.9.
      "pipx:osxphotos" = {
        version = "latest";
        uvx_args = "--python 3.13";
      };
    };
  };
}
