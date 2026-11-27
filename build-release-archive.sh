#!/bin/bash -e
# Build a release archive for the project.

VERSION=${1:-"dev"}
ARCHIVE_NAME="laraBookKeeping-${VERSION}.tar.gz"

remove_storage() {
    local RM_TARGET=""
    RM_TARGET+="$(find bootstrap/cache -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore') "
    RM_TARGET+="$(find storage/app -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore' \
        ! -name 'public' \
        ! -name 'private') "
    RM_TARGET+="$(find storage/app/private -mindepth 1 -maxdepth 1 ! -name '.gitignore') "
    RM_TARGET+="$(find storage/app/public -mindepth 1 -maxdepth 1 ! -name '.gitignore') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'compiled.php') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'config.php') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'down') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'events.scanned.php') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'lsp-*.php') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'maintenance.php') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'routes.php') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'routes.scanned.php') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'schedule-*') "
    RM_TARGET+="$(find storage/framework -mindepth 1 -maxdepth 1 -name 'services.json') "
    RM_TARGET+="$(find storage/framework/cache -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore' \
        ! -name 'data') "
    RM_TARGET+="$(find storage/framework/cache/data -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore') "
    RM_TARGET+="$(find storage/framework/sessions -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore') "
    RM_TARGET+="$(find storage/framework/testing -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore') "
    RM_TARGET+="$(find storage/framework/views -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore') "
    RM_TARGET+="$(find storage/logs -mindepth 1 -maxdepth 1 \
        ! -name '.gitignore') "
    if [ -n "${RM_TARGET// /}" ]; then
        echo "Removing files in 'storage'..."
        rm -r ${RM_TARGET}
    fi
}

remove_public() {
    local RM_TARGET=""
    if [ -e "public/build" ]; then
        RM_TARGET+="public/build "
    fi
    if [ -e "public/fonts-manifest.dev.json" ]; then
        RM_TARGET+="public/fonts-manifest.dev.json "
    fi
    if [ -e "public/hot" ]; then
        RM_TARGET+="public/hot "
    fi
    if [ -e "public/storage" ]; then
        RM_TARGET+="public/storage "
    fi
    if [ -n "${RM_TARGET// /}" ]; then
        echo "Removing files in 'public'..."
        rm -r ${RM_TARGET}
    fi
}

remove_docs() {
    local RM_TARGET=""
    if [ -e "docs" ]; then
        RM_TARGET+="docs "
    fi
    if [ -e ".phpdoc" ]; then
        RM_TARGET+=".phpdoc "
    fi
    if [ -n "${RM_TARGET// /}" ]; then
        echo "Removing files about phpdoc..."
        rm -r ${RM_TARGET}
    fi
}

create_archive() {
    echo "Creating archive: ${ARCHIVE_NAME}"
    tar -cvzf "${ARCHIVE_NAME}" \
        --exclude='deploy' \
        --exclude='node_modules' \
        --exclude='tests' \
        --exclude='vendor' \
        --exclude='.circleci' \
        --exclude='.devcontainer' \
        --exclude='.git' \
        --exclude='.github' \
        --exclude='.phpdoc' \
        --exclude='.vscode' \
        --exclude='.zed' \
        --exclude='Dockerfile' \
        --exclude='eslint.config.js' \
        --exclude='phpstan.neon' \
        --exclude='phpunit.xml' \
        --exclude='pint.js' \
        --exclude='.cSpell.json' \
        --exclude='.cSpell.words.txt' \
        --exclude='.dockerignore' \
        --exclude='.editorconfig' \
        --exclude='.gitattributes' \
        --exclude='.phpunit.result.cache' \
        --exclude='.prettierignore' \
        --exclude='.prettierrc' \
        --exclude='.styleci.yml' \
        --exclude='public/hot' \
        --exclude='public/storage' \
        --exclude='public/fonts-manifest.dev.json' \
        --exclude='storage/debugbar' \
        --exclude='storage/inertia-devtools' \
        --exclude='.env*' \
        --exclude='*.DS_Store' \
        --exclude='*.gitignore' \
        --exclude='*.gitkeep' \
        --exclude='*.sh' \
        --exclude='*.log' \
        --exclude='*.tmp' \
        --exclude='*.bak' \
        --exclude='*.swp' \
        --exclude='*.tar.gz' \
        .
}

# Removing files in 'storage' that are not needed in the release archive.
remove_storage

# Deleting files in 'public' that will be regenerated
remove_public

# Build assets
echo "Building assets..."
pnpm run build

# Deleting filesabout phpdoc that will be regenerated
remove_docs

# Generating phpdoc
echo "Generating phpdoc..."
phpdoc run -d ./app -t ./docs --force

# Create release archive
create_archive

echo "Done!"
