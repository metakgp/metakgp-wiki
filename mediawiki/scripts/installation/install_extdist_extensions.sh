#!/usr/bin/env bash
set -euo pipefail

# Installs all extensions available on the extension distributor: https://extdist.wmflabs.org/dist/extensions/
# Fetches the directory listing directly because Special:ExtensionDistributor omits EOL release links.

MEDIAWIKI_RELEASE="REL$(echo "$MEDIAWIKI_MAJOR_VERSION" | tr . _)"
EXTDIST_BASE_URL="https://extdist.wmflabs.org/dist/extensions"
CURL_OPTS=(-fsSL --retry 3 --retry-delay 2 --max-time 60 -A "metakgp-wiki-build/1.0")

declare -a extension_names=( \
    CommonsMetadata \
    ContributionScores \
    MobileFrontend \
    SandboxLink \
    StopForumSpam \
    WikimediaMessages \
    NewestPages \
    googleAnalytics \
)

pushd /tmp
index_file=$(mktemp)
trap 'rm -f "$index_file"' EXIT

echo "Fetching extension index from ${EXTDIST_BASE_URL}/"
curl "${CURL_OPTS[@]}" "${EXTDIST_BASE_URL}/" -o "$index_file"

for extension_name in "${extension_names[@]}"; do
    tarball_name=$(grep -oE "href=\"${extension_name}-${MEDIAWIKI_RELEASE}-[0-9a-f]+\.tar\.gz\"" "$index_file" | head -n 1 | cut -d'"' -f2 || true)

    if [[ -z "$tarball_name" ]]; then
        echo "ERROR: No ${MEDIAWIKI_RELEASE} tarball found for ${extension_name} at ${EXTDIST_BASE_URL}/" >&2
        exit 1
    fi

    echo "Downloading ${tarball_name}..."
    curl "${CURL_OPTS[@]}" --max-time 120 -O "${EXTDIST_BASE_URL}/${tarball_name}"
    tar -xzf "$tarball_name"
    mv "$extension_name" /srv/mediawiki/extensions/
    rm -f "$tarball_name"
done
popd