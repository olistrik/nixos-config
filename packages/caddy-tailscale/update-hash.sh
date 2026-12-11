#!/usr/bin/env bash
# Recompute the fixed-output hash of caddy-tailscale and write it back.
# The file is only written once, at the end, so a concurrent build never sees a fake hash.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
file="$root/packages/caddy-tailscale/hash.txt"
fake="sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="

old="$(tr -d '\n' <"$file")"

if out="$(nix-build --no-out-link --argstr root "$root" --argstr fake "$fake" --expr '
  { root, fake }:
  let
    my = import root { };
    pkgs = import my.sources.nixpkgs { };
  in
  pkgs.callPackage (root + "/packages/caddy-tailscale") { hash = fake; }
' 2>&1)"; then
  new="$old"
else
  new="$(grep -oP 'got:\s+\Ksha256-\S+' <<<"$out" | tail -n1 || true)"
  if [[ -z "$new" ]]; then
    echo "$out" >&2
    echo "build failed without a hash mismatch; file unchanged" >&2
    exit 1
  fi
fi

if [[ "$old" == "$new" ]]; then
  echo "hash unchanged: $new"
else
  printf '%s\n' "$new" >"$file"
  echo "hash updated: $old -> $new"
fi
