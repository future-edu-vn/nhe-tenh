#!/usr/bin/env bash
# Ký APK và gói PC, rồi tự kiểm tra chữ ký đúng là của nhà phát triển.
set -euo pipefail
[ -n "${B64:-}" ] || { echo "::error::Chưa nạp khóa ký NT_KEYSTORE_B64 vào môi trường phat-hanh"; exit 1; }
export NT_KEYSTORE="$RUNNER_TEMP/nt.jks"
trap 'rm -f "$RUNNER_TEMP"/nt.*' EXIT
echo "$B64" | base64 -d > "$NT_KEYSTORE"
(cd mobile && bash ./gradlew assembleRelease --no-daemon --console=plain)
cp mobile/app/build/outputs/apk/release/app-release.apk ra/NheTenh.apk
openssl pkcs12 -in "$NT_KEYSTORE" -nocerts -nodes -passin env:NT_KEYSTORE_PASS -out "$RUNNER_TEMP/nt.pem"
openssl dgst -sha256 -sign "$RUNNER_TEMP/nt.pem" ra/NheTenhPC.zip | base64 -w0 > ra/NheTenhPC.zip.sig

FP=$(grep -oE '[0-9a-f]{64}' mobile/app/src/main/java/vn/nhetenh/Integrity.java)
"$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)/apksigner" verify --print-certs ra/NheTenh.apk | grep -q "$FP" || { echo "::error::APK sai chữ ký"; exit 1; }
openssl x509 -in pc/lib/nhetenh.cer -pubkey -noout > "$RUNNER_TEMP/nt.pub"
base64 -d ra/NheTenhPC.zip.sig > "$RUNNER_TEMP/nt.sig"
openssl dgst -sha256 -verify "$RUNNER_TEMP/nt.pub" -signature "$RUNNER_TEMP/nt.sig" ra/NheTenhPC.zip
