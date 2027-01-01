#!/usr/bin/env bash
#
# signing identities for the team in TAKA_TEAM, sourced by bundle.sh and package.sh

# the hash of a valid identity for a certificate kind, only from this team
# names do not always carry the team id, the certificate's organizational unit does
#
# $1 certificate kind, e.g. Apple Development
# $2 identity policy, codesigning by default, anything else lists every identity
identity() {
  local kind="$1" hashes hash

  if [[ "${2:-codesigning}" == "codesigning" ]]; then
    hashes="$(security find-identity -v -p codesigning)"
  else
    hashes="$(security find-identity -v)"
  fi

  for hash in $(awk -v kind="\"$kind: " 'index($0, kind) { print $2 }' <<< "$hashes"); do
    if security find-certificate -a -Z -p -c "$kind: " \
      | awk -v hash="$hash" '/^SHA-1 hash:/ { keep = ($3 == hash); next } keep' \
      | openssl x509 -noout -subject 2>/dev/null \
      | grep -q "OU *= *$team"; then
      echo "$hash"
      return
    fi
  done
}

# the readable name of an identity hash
#
# $1 identity hash
name() {
  security find-identity -v | awk -v hash="$1" '$2 == hash' | sed -E 's/^.*"(.*)"$/\1/' | head -1
}
