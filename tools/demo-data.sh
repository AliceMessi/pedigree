#!/usr/bin/env sh
# Loads a short, realistic story into a Pedigree realm: an e-bike serviced by a
# workshop, sold to a buyer, and a second bike reported stolen.
# Usage: sh tools/demo-data.sh <owner-key> <workshop-key> <buyer-key> [remote] [chain-id] [pkgpath]
# Defaults target a local gnodev. Keys are names in your gnokey keybase.
set -eu
OWNER="$1"; WORKSHOP="$2"; BUYER="$3"
REMOTE="${4:-127.0.0.1:26657}"
CHAIN="${5:-dev}"
PKG="${6:-gno.land/r/hokentech/pedigree}"
GNOKEY="${GNOKEY:-gnokey}"
HOME_FLAG="${GNOKEY_HOME:+--home $GNOKEY_HOME}"

addr() { $GNOKEY list $HOME_FLAG | sed -n "s/.*\. $1 (local) - addr: \([a-z0-9]*\).*/\1/p"; }
call() { # key func args...
  key="$1"; fn="$2"; shift 2
  shown="$*"
  n=$#
  for a in "$@"; do set -- "$@" -args "$a"; done
  shift "$n"   # keep only the "-args value" pairs, spaces preserved
  # shellcheck disable=SC2086
  printf '\n' | $GNOKEY maketx call $HOME_FLAG -pkgpath "$PKG" -func "$fn" "$@" \
    -gas-fee 1000000ugnot -gas-wanted 20000000 -broadcast -chainid "$CHAIN" -remote "$REMOTE" \
    -insecure-password-stdin "$key" >/dev/null
  echo "ok  $fn $shown"
}

W=$(addr "$WORKSHOP"); B=$(addr "$BUYER")
echo "workshop=$W buyer=$B"
call "$WORKSHOP" SetWorkshopProfile "Ciclofficina Adriatica (demo)" "https://example.org"
call "$OWNER" Register demo-ebike-0001 "e-bike" "City e-bike 36 V, green"
call "$OWNER" ApproveWorkshop demo-ebike-0001 "$W"
call "$WORKSHOP" AddEntry demo-ebike-0001 service "Annual service: brakes bled, chain and pads replaced. Battery health 91% (BMS readout)."
call "$WORKSHOP" AddEntry demo-ebike-0001 part-swap "Rear tyre replaced with a puncture-resistant 2.0 in tyre."
call "$OWNER" AddEntry demo-ebike-0001 note "Always stored indoors. Original charger and two keys included."
call "$OWNER" Transfer demo-ebike-0001 "$B"
call "$OWNER" Register demo-ebike-0002 "e-bike" "Cargo e-bike 48 V, black"
call "$OWNER" ReportStolen demo-ebike-0002 "Taken from a locked rack on 26 Nov. Police report filed."
call "$OWNER" Register demo-watch-0001 "watch" "Automatic diver 300 m"
echo "done"
