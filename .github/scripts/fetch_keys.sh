#!/usr/bin/env bash
# Downloads the signing keys from the private "signing-keys" draft release
# into the given directory. If the repository secrets WINDOWS_PFX_B64 /
# WINDOWS_PFX_PASSWORD are set (a publicly trusted code-signing certificate),
# they replace the self-signed Windows certificate.
set -euo pipefail
dir=${1:?usage: fetch_keys.sh <dir>}
mkdir -p "$dir"
id=$(gh api "repos/$REPO/releases?per_page=100" \
       --jq "[.[] | select(.draft and .name == \"${KEYS_RELEASE:-signing-keys}\")][0].id // empty")
[ -n "$id" ] || { echo "::error::signing-keys draft release not found"; exit 1; }
gh api "repos/$REPO/releases/$id/assets" --jq '.[] | "\(.id) \(.name)"' |
while read -r aid name; do
  gh api -H "Accept: application/octet-stream" "repos/$REPO/releases/assets/$aid" > "$dir/$name"
done
if [ -n "${WINDOWS_PFX_B64:-}" ] && [ -n "${WINDOWS_PFX_PASSWORD:-}" ]; then
  echo "Using the Windows code-signing certificate from repository secrets."
  echo "$WINDOWS_PFX_B64" | base64 -d > "$dir/windows-codesign.pfx"
  sed -i '/^WINDOWS_PFX_PASSWORD=/d' "$dir/signing.env"
  echo "WINDOWS_PFX_PASSWORD=$WINDOWS_PFX_PASSWORD" >> "$dir/signing.env"
  echo "WINDOWS_TRUSTED_CERT=1" >> "$dir/signing.env"
fi
# Hide every password from the job logs (the repository is public).
while IFS='=' read -r key value; do
  if [[ "$key" == *PASSWORD* && -n "$value" ]]; then echo "::add-mask::$value"; fi
done < "$dir/signing.env"
ls -l "$dir" | awk '{print $5, $9}'
