{
  description = "A software-defined radio receiver with a bat in it";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      # The latest release, written by tools/publish.sh. Building it here instead would lose Apple's
      # signature, and need Xcode.
      release = builtins.fromJSON (builtins.readFile ./nix/release.json);
      # Nixpkgs no longer supports Intel Macs.
      systems = [ "aarch64-darwin" ];
      morcegoFor =
        pkgs:
        pkgs.stdenvNoCC.mkDerivation {
          pname = "morcego";
          inherit (release) version;
          src = pkgs.fetchurl {
            url = "https://github.com/mineiro/morcego/releases/download/v${release.version}/Morcego-${release.version}.zip";
            inherit (release) sha256;
          };
          nativeBuildInputs = [ pkgs.unzip ];
          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;
          # Any change would break the signature.
          dontFixup = true;
          installPhase = ''
            runHook preInstall
            mkdir -p $out/Applications $out/bin
            cp -R Morcego.app $out/Applications/
            ln -s $out/Applications/Morcego.app/Contents/Resources/bin/morcego $out/bin/morcego
            runHook postInstall
          '';
          meta = {
            description = "Software-defined radio receiver";
            homepage = "https://github.com/mineiro/morcego";
            license = pkgs.lib.licenses.gpl3Plus;
            sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
            platforms = systems;
            mainProgram = "morcego";
          };
        };
    in
    {
      packages = nixpkgs.lib.genAttrs systems (system: rec {
        morcego = morcegoFor nixpkgs.legacyPackages.${system};
        default = morcego;
      });

      overlays.default = final: prev: { morcego = morcegoFor final; };
    };
}
