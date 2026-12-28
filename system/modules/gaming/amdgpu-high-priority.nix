# Rebuilds only the amdgpu module (not the whole kernel) with
# amdgpu-high-priority.patch applied. It is installed under updates/, which
# depmod prefers over the stock module. It rebuilds by itself, in a few
# minutes, whenever the kernel changes.
{ lib, kernel }:
let
  # Reuse the kernel's toolchain flags, minus the ones meant for a full build
  # in a separate build root.
  makeFlags = lib.filter (f: !(lib.hasPrefix "O=" f || lib.hasPrefix "--eval=" f)) kernel.makeFlags;
  make = "make ${lib.escapeShellArgs makeFlags} -j$NIX_BUILD_CORES";
in
kernel.stdenv.mkDerivation {
  pname = "amdgpu-high-priority";
  inherit (kernel) src version postPatch nativeBuildInputs;

  patches = map (p: p.patch) kernel.kernelPatches ++ [ ./amdgpu-high-priority.patch ];

  modulePath = "drivers/gpu/drm/amd/amdgpu";

  buildPhase = ''
    runHook preBuild
    build=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build
    cp $build/.config $build/Module.symvers .
    cp ${kernel.dev}/vmlinux .
    chmod u+w .config Module.symvers vmlinux
    ${make} modules_prepare
    ${make} M=$modulePath modules
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    ${make} M=$modulePath INSTALL_MOD_PATH=$out INSTALL_MOD_DIR=updates INSTALL_MOD_STRIP=1 \
      XZ="xz -T$NIX_BUILD_CORES" DEPMOD=true modules_install
    runHook postInstall
  '';

  meta.platforms = [ "x86_64-linux" ];
}
