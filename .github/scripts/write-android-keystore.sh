#!/usr/bin/env bash
# Writes the release keystore and android/key.properties from the env; never prints them.
set -euo pipefail

: "${ANDROID_KEYSTORE_BASE64:?ANDROID_KEYSTORE_BASE64 is required}"
: "${ANDROID_KEYSTORE_PASSWORD:?ANDROID_KEYSTORE_PASSWORD is required}"
: "${ANDROID_KEYSTORE_KEY_PASSWORD:?ANDROID_KEYSTORE_KEY_PASSWORD is required}"
: "${ANDROID_KEYSTORE_KEY_ALIAS:?ANDROID_KEYSTORE_KEY_ALIAS is required}"

printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 --decode > android/app/keystore.jks
{
  echo "storeFile=keystore.jks"
  echo "storePassword=$ANDROID_KEYSTORE_PASSWORD"
  echo "keyPassword=$ANDROID_KEYSTORE_KEY_PASSWORD"
  echo "keyAlias=$ANDROID_KEYSTORE_KEY_ALIAS"
} > android/key.properties
chmod 600 android/app/keystore.jks android/key.properties
echo "Wrote android/app/keystore.jks and android/key.properties"
