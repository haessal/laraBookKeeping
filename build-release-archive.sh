#!/bin/bash -e
# Build a release archive for the project.

VERSION=${1:-"dev"}
ARCHIVE_NAME="laraBookKeeping-${VERSION}.tar.gz"
DEVCONTAINER_IMAGE="laravelinstaller:devcontainer"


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
        --exclude='public/hot' \
        --exclude='public/storage' \
        --exclude='public/fonts-manifest.dev.json' \
        --exclude='storage/debugbar' \
        --exclude='storage/inertia-devtools' \
        --exclude='*.DS_Store' \
        --exclude='*.gitignore' \
        --exclude='*.gitkeep' \
        --exclude='*.log' \
        --exclude='*.tmp' \
        --exclude='*.bak' \
        --exclude='*.swp' \
        app \
        artisan \
        bootstrap \
        composer.json \
        composer.lock \
        config \
        database/migrations \
        docs \
        public \
        resources/views \
        routes \
        storage
}

check_dependencies() {
    if ! command -v tar &> /dev/null; then
        echo "tar is not installed. Please install tar to continue."
        exit 1
    fi
    if ! command -v php &> /dev/null; then
        echo "php is not installed. Please install php to continue."
        exit 1
    fi
}

check_or_build_devcontainer() {
    if docker image inspect "${DEVCONTAINER_IMAGE}" > /dev/null 2>&1; then
        echo "Docker image ${DEVCONTAINER_IMAGE} already exists."
    else
        echo "Try to building Docker image: ${DEVCONTAINER_IMAGE}"
        if [[ -f .devcontainer/workspace/Dockerfile ]]; then
            docker build .devcontainer/workspace -t "${DEVCONTAINER_IMAGE}"
            if [[ $? -ne 0 ]]; then
                echo "Error: Failed to build Docker image ${DEVCONTAINER_IMAGE}."
                exit 1
            else
                echo "Docker image ${DEVCONTAINER_IMAGE} built successfully."
            fi
        else
            echo "Error: Dockerfile not found."
            exit 1
        fi
    fi
}


# Check the environment configuration
#
# If running in GitHub Actions or a devcontainer, the build tools are expected
# to be already installed. Otherwise, the build tools may not be available in
# the local environment so run the build commands inside a devcontainer using
# docker run.
BUILD_TOOL_READY=
if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    echo "Running in GitHub Actions environment."
    # In GitHub Actions environment, pnpm and phpdoc should be installed
    # before the script is run
    check_dependencies
    BUILD_TOOL_READY=true
else
    if [[ -f /.dockerenv ]]; then
        echo "Running in Docker environment."
        check_dependencies
        BUILD_TOOL_READY=true
    else
        echo "Running in local environment."
        check_or_build_devcontainer
        BUILD_TOOL_READY=false
    fi
fi

# Deleting files in 'public' that will be regenerated
remove_public

# Build assets
echo "Building assets..."
if [[ "${BUILD_TOOL_READY:-}" == "true" ]]; then
    php artisan route:clear
    php artisan wayfinder:generate
    pnpm run build
else
    docker run --rm -v "$(pwd)":/workspace -w /workspace \
        ${DEVCONTAINER_IMAGE} bash -c \
        "php artisan route:clear && php artisan wayfinder:generate && pnpm run build"
fi

# Deleting files about phpdoc that will be regenerated
remove_docs

# Generating phpdoc
echo "Generating phpdoc..."
if [[ "${BUILD_TOOL_READY:-}" == "true" ]]; then
    phpdoc run -d ./app -t ./docs --force --ignore="vendor/*,node_modules/*,tests/*"
else
    docker run --rm -v "$(pwd)":/workspace -w /workspace \
        ${DEVCONTAINER_IMAGE} bash -c \
        "phpdoc run -d ./app -t ./docs --force --ignore='vendor/*,node_modules/*,tests/*'"
fi

# Removing files in 'storage' that are not needed in the release archive.
remove_storage

# Create release archive
create_archive

echo "Done!"
