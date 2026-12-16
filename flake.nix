{
  description = "Development shell for inspecting, editing and rebuilding Android APKs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, flake-utils, ... }:
    # Apktool depends on aapt2, packaged for these platforms.
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-darwin" ] (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            apktool       # Decode resources and smali, then rebuild
            jadx          # Decompile DEX to Java for inspection
            jdk           # Java and keytool
            aapt          # aapt2 for Android resources
            apksigner
            android-tools # adb
            zip
            unzip
            ripgrep
            vim
          ];
        };
      });
}
