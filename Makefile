APK := SofaBaton.apk
UNSIGNED := out/SofaBaton-unsigned.apk
SIGNED := out/SofaBaton-signed.apk
KEYSTORE := out/test.keystore

.PHONY: decompile decode java build sign verify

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
