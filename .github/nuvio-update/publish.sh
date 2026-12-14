#!/usr/bin/env bash
set -euo pipefail

# Keep releases in version order. A retried older build must not become Latest.
while IFS=$'\t' read -r tag upstream version; do
  grep -Fxq "Test and build $version" "$1" || continue
  dir="artifacts/release-$version"
  [[ -d "$dir" ]] || continue
  asset="NuvioTV-$version-unsigned-release.ipa"
  (cd "$dir" && sha256sum -c "$asset.sha256")
  python3 .github/nuvio-update/verify-ipa.py "$dir/$asset" "$version"
  upstream_sha=$(cat "$dir/upstream-commit")
  [[ "$upstream_sha" =~ ^[0-9a-f]{40}$ ]]

  releases=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases?per_page=100" \
    --jq '.[] | [.tag_name, .draft] | @tsv')
  existing=$(awk -F '\t' -v tag="$tag" '$1 == tag {print $2}' <<< "$releases")
  if [[ "$existing" == "false" ]]; then
    # Published releases are immutable to this workflow.
    continue
  fi
  latest=$(awk -F '\t' '$2 == "false" && $1 ~ /^v[0-9]+\.[0-9]+\.[0-9]+$/ {print $1}' <<< "$releases" | sort -V | tail -1)
  mark_latest=false
  historical=true
  if [[ $(printf '%s\n' "$tag" "$latest" | sort -V | tail -1) == "$tag" ]]; then
    mark_latest=true
    historical=false
  fi

  notes="Upstream: https://github.com/bobsupra/NuvioTVOS/releases/tag/$upstream
Upstream commit: `$upstream_sha`
Patch stack and workflow: `$GITHUB_SHA`
Checks: https://github.com/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID

Unsigned tvOS IPA. TVSign signs it using your Apple account and existing app identity."

  if [[ -z "$existing" ]]; then
    gh release create "$tag" --draft --target "$GITHUB_SHA" \
      --title "NuvioTVOS $version" --notes "$notes"
  fi
  gh release upload "$tag" "$dir/$asset" "$dir/$asset.sha256" --clobber
  gh release edit "$tag" --title "NuvioTVOS $version" --notes "$notes" \
    --draft=false --latest="$mark_latest" --prerelease="$historical"
done < <(jq -r '.include[] | [.tag, .source_tag, .version] | @tsv' <<< "$RELEASE_MATRIX")
