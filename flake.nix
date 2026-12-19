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
          # Compile-only API 26 framework, also provides org.json for JVM tests.
          X2_ANDROID_JAR = pkgs.fetchurl {
            url = "https://repo.maven.apache.org/maven2/org/robolectric/android-all/8.0.0_r4-robolectric-0/android-all-8.0.0_r4-robolectric-0.jar";
            hash = "sha256-P7qS6ifafN07qgmsviywPRSJ5MElHjMmAL+5t7ueejY=";
          };
          X2_D8_JAR = pkgs.fetchurl {
            url = "https://storage.googleapis.com/r8-releases/raw/8.3.37/r8.jar";
            hash = "sha256-kA37xklRmWn8Wkx1INa3NVM45WX6EkmHTgGQuNYbEZk=";
          };
          packages = with pkgs; [
            gnumake
            patch
            apktool       # Decode resources and smali, then rebuild
            jadx          # Decompile DEX to Java for inspection
            jdk           # Java and keytool
            aapt          # aapt2 for Android resources
            apksigner
            android-tools # adb
            python313     # APK reconstruction, packaging and tests
            uv            # Python environments and locked dependencies
            zip
            unzip
            ripgrep
            vim
          ];
        };
      });
}
