
{ lib
, stdenv
, fetchFromGitHub
, kernel
, kernelModuleMakeFlags
, fetchurl
, python3
, pahole
}:
let
  # Broadcom's original archive, used only to extract the firmware data.
  firmwareArchive = fetchurl {
    url = "https://docs.broadcom.com/docs-and-downloads/docs/linux_sta/hybrid-v35_64-nodebug-pcoem-6_30_223_271.tar.gz";
    hash = "sha256-X3l3TVvuyPdja1nA+wegMQju8eP9MkVjiyCFjHFBRL4=";
  };

in
stdenv.mkDerivation {
  pname = "bcm4360-open";
  version = "1.2.2";

  src = fetchFromGitHub {
    owner = "xZinio";
    repo = "bcm4360";
    rev = "v1.2.2";
    hash = "sha256-cGvszHLLrtlF9vDGkaqxFYzdfqBf3Qa0w1uwJJ01+Yo=";
  };

  # Keep your existing pname, version and src.

  nativeBuildInputs = [
    python3
    pahole
  ];

  hardeningDisable = [ "pic" ];

  # Prevent generic ELF patching and stripping of kernel modules.
  dontPatchELF = true;
  dontStrip = true;

  buildPhase = ''
    runHook preBuild

    make open \
      KDIR="${kernel.dev}/lib/modules/${kernel.modDirVersion}/build" \
      ${lib.escapeShellArgs kernelModuleMakeFlags}

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    make -C "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build" \
      M="$PWD" \
      modules_install \
      ${lib.escapeShellArgs kernelModuleMakeFlags} \
      INSTALL_MOD_PATH="$out" \
      INSTALL_MOD_DIR=extra \
      DEPMOD=true

    # Extract the microcode and hardware data tables required by bcm4360_open.
    mkdir -p "$out/lib/firmware/bcm4360"

    python3 scripts/bcm4360-fwcut.py \
      "${firmwareArchive}" \
      "$out/lib/firmware/bcm4360/bcm4360-data.bin"

    runHook postInstall
  '';

  meta = {
    description = "Open-source Broadcom BCM4360 Wi-Fi driver";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}


