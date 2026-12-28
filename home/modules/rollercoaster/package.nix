# Rollercoaster (the GPUI client `rc-app` and its node CLI `rc`), built from
# source. The source is my private Gitea repo, pinned in rollercoaster.lock.json.
{ lib, rustPlatform, pkgsStatic, pkg-config, makeWrapper, makeDesktopItem
, copyDesktopItems, fontconfig, freetype, vulkan-loader, wayland, libxkbcommon
, libxcb, libx11, libxcursor, libxi, libxrandr, src, rev }:
let
  version = "0.1.0-${builtins.substring 0 7 rev}";

  common = {
    inherit version src;
    cargoLock.lockFile = "${src}/Cargo.lock";
    # The tests want Claude Code, SSH and a display.
    doCheck = false;
  };

  # Fully static `rc`: what the app copies to its nodes (also non-NixOS ones)
  # when it installs or updates `rc` there.
  rc-static = pkgsStatic.rustPlatform.buildRustPackage (common // {
    pname = "rc-static";
    cargoBuildFlags = [ "-p" "rc-cli" ];
    meta.mainProgram = "rc";
  });

  # Libraries the GUI dlopens at runtime (wgpu/Vulkan, Wayland/X11, fonts).
  runtimeLibs = [
    vulkan-loader
    wayland
    libxkbcommon
    fontconfig
    freetype
    libx11
    libxcb
    libxcursor
    libxrandr
    libxi
  ];
in rustPlatform.buildRustPackage (common // {
  pname = "rollercoaster";

  # `rc` lands next to `rc-app`, where the app looks for its local node's.
  cargoBuildFlags = [ "-p" "rc-app" "-p" "rc-cli" ];

  nativeBuildInputs = [ pkg-config makeWrapper copyDesktopItems ];
  buildInputs = [ fontconfig freetype libxkbcommon libxcb libx11 wayland ];

  desktopItems = [
    (makeDesktopItem {
      name = "rollercoaster";
      desktopName = "Rollercoaster";
      comment = "Orchestrates Claude Code agents running on nodes";
      exec = "rc-app";
      icon = "rollercoaster";
      categories = [ "Development" ];
      startupWMClass = "rollercoaster";
    })
  ];

  postInstall = ''
    # The mark is drawn in `currentColor`: give it one a launcher can show.
    install -Dm644 crates/rc-theme/logos/rollercoaster/activity.svg \
      $out/share/icons/hicolor/scalable/apps/rollercoaster.svg
    substituteInPlace $out/share/icons/hicolor/scalable/apps/rollercoaster.svg \
      --replace-fail currentColor '#8caaee'
  '';

  postFixup = ''
    wrapProgram $out/bin/rc-app \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --set-default RC_STATIC_BINARY ${rc-static}/bin/rc
  '';

  passthru = { inherit rc-static; };

  meta = {
    description = "Native client orchestrating Claude Code agents on nodes";
    platforms = [ "x86_64-linux" ];
    mainProgram = "rc-app";
  };
})
