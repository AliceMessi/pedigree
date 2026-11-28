#!/usr/bin/env sh
# Deploys realm/ to gno.land/r/<your address>/pedigree on a Gno.land network.
# Usage: sh tools/deploy.sh <key-name> <remote> <chain-id>
#   e.g. sh tools/deploy.sh mykey https://rpc.test11.testnets.gno.land:443 test11
# Check the current testnet RPC and chain id at https://docs.gno.land/resources/gnoland-networks
# The key must hold testnet GNOT (faucet: https://faucet.gno.land). You type the key password.
set -eu
KEY="$1"; REMOTE="$2"; CHAIN="$3"
GNOKEY="${GNOKEY:-gnokey}"
cd "$(dirname "$0")/.."
ADDR=$($GNOKEY list | sed -n "s/.*\. $KEY (local) - addr: \([a-z0-9]*\).*/\1/p")
[ -n "$ADDR" ] || { echo "key $KEY not found"; exit 1; }
PKG="gno.land/r/$ADDR/pedigree"
BUILD=$(mktemp -d)
cp realm/pedigree.gno realm/render.gno "$BUILD/"
# Module path and the link prefix inside rendered pages must match the deploy path.
printf 'module = "%s"\ngno = "0.9"\n' "$PKG" > "$BUILD/gnomod.toml"
sed -i "s#const prefix = \"/r/hokentech/pedigree\"#const prefix = \"/r/$ADDR/pedigree\"#" "$BUILD/render.gno"
grep -q "/r/$ADDR/pedigree" "$BUILD/render.gno" || { echo "prefix rewrite failed"; exit 1; }
echo "Deploying $PKG to $CHAIN via $REMOTE"
$GNOKEY maketx addpkg -pkgdir "$BUILD" -pkgpath "$PKG" \
  -gas-fee 10000000ugnot -gas-wanted 50000000 -broadcast -chainid "$CHAIN" -remote "$REMOTE" "$KEY"
echo "Deployed: https://gno.land/r/$ADDR/pedigree (testnet explorer link depends on the network)"
