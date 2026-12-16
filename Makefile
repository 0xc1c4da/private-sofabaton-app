APK := SofaBaton.apk
UNSIGNED := out/SofaBaton-unsigned.apk
SIGNED := out/SofaBaton-signed.apk
KEYSTORE := out/test.keystore
PATCHES := $(sort $(wildcard patches/[0-9]*.patch))

.PHONY: decompile decode java build sign verify patch repatch clean-patches

decompile: decode java

decode: decoded/apktool.yml

# Leave existing edits alone: never pass --force to apktool decode.
decoded/apktool.yml:
	apktool d "$(APK)" -o decoded

java:
	mkdir -p out
	@jadx --no-res --log-level error -d jadx "$(APK)" >out/jadx.log 2>&1 || { \
		status=$$?; \
		echo "JADX reported errors; see out/jadx.log and consult decoded/smali*."; \
		test "$$status" = 3 && rg 'finished with errors' out/jadx.log || exit "$$status"; \
	}

# Apply patches to the decoded tree (pristine or already-patched is fine;
# patch skips already-applied hunks with -N --forward).
patch: decode
	@for p in $(PATCHES); do \
		echo "Applying $$p"; \
		patch -N -p1 --forward -d . < "$$p" || { \
			echo "FAILED: $$p"; \
			echo "If hunks are already applied, this is expected. Use 'make repatch' for a clean run."; \
			exit 1; \
		}; \
	done
	@echo "All patches applied."

# Full clean rebuild: decode fresh, apply patches, build.
repatch:
	rm -rf decoded
	apktool d "$(APK)" -o decoded
	@$(MAKE) patch

build: decode
	mkdir -p out
	apktool b decoded -o "$(UNSIGNED)"
	unzip -tq "$(UNSIGNED)"
	aapt2 dump packagename "$(UNSIGNED)"

sign: build
	@if [ ! -f "$(KEYSTORE)" ]; then \
		keytool -genkeypair -v -keystore "$(KEYSTORE)" \
			-alias sofabaton-test -keyalg RSA -keysize 4096 -validity 10000 \
			-storepass sofabaton-test -keypass sofabaton-test \
			-dname "CN=SofaBaton Test,O=Local,C=US"; \
	fi
	apksigner sign --ks "$(KEYSTORE)" \
		--ks-key-alias sofabaton-test \
		--ks-pass pass:sofabaton-test \
		--key-pass pass:sofabaton-test \
		--out "$(SIGNED)" "$(UNSIGNED)"

verify: sign
	apksigner verify --print-certs "$(SIGNED)"
	@unzip -tq "$(SIGNED)" 2>&1 | grep -c "bad extra-field" || true
	@echo "Package: $$(aapt2 dump packagename "$(SIGNED)")"
	@echo "Size: $$(stat -c%s "$(SIGNED)") bytes"

clean-patches:
	rm -rf decoded
