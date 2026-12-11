#!/bin/bash
# Writes Config/Storefront.local.xcconfig from the environment, so a build can read the live store.
# The file is gitignored and the token never reaches a tracked file.
#
# CI calls this before generating the project, with SHOPIFY_STOREFRONT_TOKEN and
# SHOPIFY_SHOP_DOMAIN supplied from repository configuration. With no token set it removes the
# file, and the app builds on the fixture catalogue.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$ROOT/Config/Storefront.local.xcconfig"

if [ -z "${SHOPIFY_STOREFRONT_TOKEN:-}" ]; then
  rm -f "$TARGET"
  echo "SHOPIFY_STOREFRONT_TOKEN is not set: this build uses the fixture catalogue."
  exit 0
fi

umask 077
{
  printf 'SHOPIFY_STOREFRONT_TOKEN = %s\n' "$SHOPIFY_STOREFRONT_TOKEN"
  printf 'SHOPIFY_SHOP_DOMAIN = %s\n' "${SHOPIFY_SHOP_DOMAIN:-ackermans-za.myshopify.com}"
} > "$TARGET"
chmod 600 "$TARGET"
echo "Wrote Config/Storefront.local.xcconfig for this build."
