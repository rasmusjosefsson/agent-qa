#!/usr/bin/env bash
# Capture both sides of each illustrative shop change at the same viewport.
set -euo pipefail
cd "$(dirname "$0")/../public/playground"
unset AGENT_BROWSER_CDP AGENT_BROWSER_PROFILE AGENT_BROWSER_AUTO_CONNECT
browser() { agent-browser --session "compare-shop-$$" "$@"; }
trap 'browser close' EXIT
for version in original rename broken; do
  browser open "file://$PWD/shop.html?version=$version"
  browser set viewport 560 390
  browser find role button click --name "Add to cart"
  browser mouse move 10 10
  if [[ "$version" != broken ]]; then
    browser screenshot "$PWD/cart-$version.png"
  fi
  if [[ "$version" != rename ]]; then
    browser find role button click --name Checkout
    browser screenshot "$PWD/order-$version.png"
  fi
done
