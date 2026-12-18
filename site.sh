#!/bin/bash

source ~/.bashrc

set -euo pipefail

# Enable detailed output when --verbose is passed
if [[ "$*" == *--verbose* ]]; then
    set -x
fi

clean() {
    rm public -fr
}

run() {
    clean
    hugo server --baseURL="http://localhost:1313" --buildDrafts --buildFuture | spacer
}

build() {
    clean
    hugo build --baseURL="https://deepak-shakya.space"
}

ci() {
    git pull
    hugo --gc --minify --baseURL="https://deepak-shakya.space"
    ./node_modules/cf/bin/cf deploy ./public/
}

THEME_REPO="github.com/McShelby/hugo-theme-relearn"
THEME_REPO_URL="https://github.com/McShelby/hugo-theme-relearn"

# Print the version of the theme currently pinned in go.mod
theme_version_in_use() {
    grep -o "${THEME_REPO} v[^ ]*" go.mod | head -1 | awk '{print $2}' | sed 's/^v//'
}

# Print all release tags of the theme that look like semver versions (e.g. 9.6.0)
available_theme_versions() {
    git ls-remote --tags "${THEME_REPO_URL}.git" 2>/dev/null \
        | awk '{print $2}' \
        | sed 's#^refs/tags/##' \
        | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' \
        | sort -V || true
}

# Print the latest semver version of the theme
latest_theme_version() {
    available_theme_versions | tail -1 || true
}

update_theme() {
    local current latest choice versions
    current=$(theme_version_in_use || true)
    latest=$(latest_theme_version || true)
    versions=$(available_theme_versions || true)

    echo "ReLearn theme version currently in use: ${current:-<not pinned>}"
    echo "Latest released version: ${latest:-<unknown>}"

    if [[ -z "${latest:-}" ]]; then
        echo "Could not determine the latest released version."
        echo "Falling back to the floating tag 'latest'..."
        hugo mod get -u "${THEME_REPO}@latest"
    else
        echo "Available versions: ${versions//$'\n'/ }"
        read -rp "Enter the version to update to (default: ${latest}): " choice
        if [[ -z "${choice}" ]]; then
            choice="${latest}"
        elif [[ "${choice}" != "latest" ]] && ! grep -qx "${choice}" <<< "${versions}"; then
            echo "Unknown version: ${choice}"
            echo "Available versions: ${versions//$'\n'/ }"
            echo "Aborting."
            exit 1
        fi
        hugo mod get -u "${THEME_REPO}@${choice}"
    fi
    hugo mod tidy
}

case "${1:-}" in
    run)
        run
        ;;
    build)
        build
        ;;
    ci)
        ci
        ;;
    update)
        update_theme
        ;;
    *)
        echo "Usage: $0 {run|build|ci|update}"
        exit 1
        ;;
esac
