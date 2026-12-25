#!/usr/bin/env bash
set -euo pipefail

ARTIFACT="${1:-}"
EXPECTED_CERT="${2:-${ANDROID_EXPECTED_CERT_SHA256:-}}"

if [ -z "$ARTIFACT" ]; then
  echo "❌ ERROR: Path to an APK or AAB is required as first argument."
  exit 1
fi

if [ ! -f "$ARTIFACT" ]; then
  echo "❌ ERROR: File not found at '$ARTIFACT'."
  exit 1
fi

if [ -z "$EXPECTED_CERT" ]; then
  echo "❌ ERROR: ANDROID_EXPECTED_CERT_SHA256 is required for production release certificate verification."
  exit 1
fi

# Normalize expected SHA-256: remove colons, whitespace, dashes, uppercase
NORMALIZED_EXPECTED=$(echo "$EXPECTED_CERT" | tr -d ' :\r\n\t-' | tr '[:lower:]' '[:upper:]')

if [[ ! "$NORMALIZED_EXPECTED" =~ ^[0-9A-F]{64}$ ]]; then
  echo "❌ ERROR: ANDROID_EXPECTED_CERT_SHA256 is malformed. Expected exactly 64 hexadecimal characters."
  exit 1
fi

echo "🔍 Verifying signature and certificate for '$ARTIFACT'..."

LOG_DIR="$(mktemp -d)"
trap 'rm -rf "$LOG_DIR"' EXIT
CERTS_LOG="$LOG_DIR/certs.log"

if [[ "$ARTIFACT" == *.aab ]]; then
  # App bundles are signed as plain JARs; apksigner does not read them.
  # jarsigner exits 0 for an unsigned file, so its report is checked instead.
  if ! LC_ALL=C jarsigner -J-Duser.language=en -verify "$ARTIFACT" > "$LOG_DIR/verify.log" 2>&1 ||
    ! grep -q '^jar verified\.' "$LOG_DIR/verify.log" ||
    grep -qi 'unsigned entries' "$LOG_DIR/verify.log"; then
    echo "❌ ERROR: App bundle signature verification failed!"
    cat "$LOG_DIR/verify.log"
    exit 1
  fi
  if ! keytool -J-Duser.language=en -printcert -jarfile "$ARTIFACT" > "$CERTS_LOG" 2>&1; then
    echo "❌ ERROR: Failed to extract certificates from the app bundle."
    cat "$CERTS_LOG"
    exit 1
  fi
  SIGNER_CERTS=$(grep -E '^[[:space:]]*SHA256:' "$CERTS_LOG" | awk '{print $NF}' || true)
else
  # apksigner ships in the SDK's build-tools, which are usually not on PATH.
  APKSIGNER="$(command -v apksigner || true)"
  if [ -z "$APKSIGNER" ]; then
    SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/local/lib/android/sdk}}"
    APKSIGNER="$(find "$SDK_ROOT/build-tools" -name apksigner -type f 2>/dev/null | sort -V | tail -1 || true)"
  fi
  if [ -z "$APKSIGNER" ]; then
    echo "❌ ERROR: apksigner not found on PATH or in the Android SDK build-tools."
    exit 1
  fi
  if ! "$APKSIGNER" verify --verbose "$ARTIFACT" > "$LOG_DIR/verify.log" 2>&1; then
    echo "❌ ERROR: APK signature verification failed!"
    cat "$LOG_DIR/verify.log"
    exit 1
  fi
  if ! "$APKSIGNER" verify --print-certs "$ARTIFACT" > "$CERTS_LOG" 2>&1; then
    echo "❌ ERROR: Failed to extract certificates from APK."
    cat "$CERTS_LOG"
    exit 1
  fi
  SIGNER_CERTS=$(grep -i "certificate SHA-256 digest:" "$CERTS_LOG" | awk '{print $NF}' || true)
fi

if [ -z "$SIGNER_CERTS" ]; then
  echo "❌ ERROR: No SHA-256 certificate digest found in the signature."
  cat "$CERTS_LOG"
  exit 1
fi

SIGNER_COUNT=$(echo "$SIGNER_CERTS" | wc -l | tr -d ' ')
if [ "$SIGNER_COUNT" -ne 1 ]; then
  echo "❌ ERROR: Expected exactly 1 signer certificate, but found $SIGNER_COUNT signers."
  exit 1
fi

NORMALIZED_ACTUAL=$(echo "$SIGNER_CERTS" | tr -d ' :\r\n\t-' | tr '[:lower:]' '[:upper:]')

if [[ ! "$NORMALIZED_ACTUAL" =~ ^[0-9A-F]{64}$ ]]; then
  echo "❌ ERROR: Extracted actual certificate SHA-256 digest is malformed."
  exit 1
fi

if [ "$NORMALIZED_ACTUAL" != "$NORMALIZED_EXPECTED" ]; then
  ACTUAL_PREFIX="${NORMALIZED_ACTUAL:0:8}...${NORMALIZED_ACTUAL: -8}"
  EXPECTED_PREFIX="${NORMALIZED_EXPECTED:0:8}...${NORMALIZED_EXPECTED: -8}"
  echo "❌ ERROR: Signing certificate mismatch!"
  echo "   Expected: $EXPECTED_PREFIX"
  echo "   Actual:   $ACTUAL_PREFIX"
  exit 1
fi

echo "✅ Production signing certificate verified successfully (Signer SHA-256 matches expected production certificate)."
