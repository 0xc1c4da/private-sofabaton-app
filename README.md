# SofaBaton 4.1.6 (167)

Enter `nix develop` in this directory. The original `SofaBaton.apk`
(`www.romateck.com.u1`) is the input, never a build target.

## Read Java, edit smali

Start with [WelcomeActivity](jadx/sources/www/romateck/com/u1/WelcomeActivity.java)
and [MainActivity](jadx/sources/www/romateck/com/u/ui/activity/MainActivity.java).
The app's code spans `www.romateck.com`, not just the `u1` package.

- `jadx/sources/` is a **reference only**. JADX can rename classes or fail to reconstruct methods. See `out/jadx.log` for diagnostics.
- `decoded/` is the **editable project**. Modify [AndroidManifest.xml](decoded/AndroidManifest.xml), `res/`, `assets/` or `smali*/`. Most app code is under `decoded/smali_classes4/www/romateck/com/`.
- `out/SofaBaton-unsigned.apk` is the rebuilt archive. It is not signed or ready to install.

For example, find the launcher in both representations:

```sh
rg -n 'class WelcomeActivity' jadx/sources/www/romateck
rg -n '^\.class .*WelcomeActivity;' decoded/smali*
```

## Commands

```sh
make decompile   # Decode once and generate the Java reference
make java        # Regenerate only the Java reference from the original APK
make build       # Rebuild from decoded/, check ZIP integrity and print the package ID
```

`make decode` skips an existing `decoded/apktool.yml`. To start over, move
`decoded/` aside first so you retain your edits. Use Apktool's bundled resource
compiler for builds: stock `aapt2` rejects some generated drawable names.

Original APK SHA-256: `c4db3231ce855fd86a1d77f8249720574de1ae5837e9c66155c1203a0601ca9c`.
