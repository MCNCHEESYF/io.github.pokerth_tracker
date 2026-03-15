#!/bin/bash
# =============================================================================
# build.sh - Construit le Flatpak de PokerTH Tracker
#
# Usage:   ./flatpak/build.sh
# Résultat: io.github.pokerth_tracker.flatpak dans le répertoire du projet
#
# Prérequis:
#   flatpak         : sudo dnf install flatpak
#   flatpak-builder : sudo dnf install flatpak-builder
#   SDK Freedesktop :
#     flatpak install flathub org.freedesktop.Platform//23.08
#     flatpak install flathub org.freedesktop.Sdk//23.08
# =============================================================================

set -euo pipefail

log_info()  { echo -e "\033[1;32m[INFO]\033[0m  $*"; }
log_error() { echo -e "\033[1;31m[ERROR]\033[0m $*"; }

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"
MANIFEST="${SCRIPT_DIR}/io.github.pokerth_tracker.yml"
APP_ID="io.github.pokerth_tracker"
WHEELS_DIR="${SCRIPT_DIR}/wheels"

# ── 1. Vérification des outils ───────────────────────────────────────────────
for cmd in flatpak flatpak-builder pip3; do
    if ! command -v "$cmd" &>/dev/null; then
        log_error "'$cmd' est requis. Installez-le avec : sudo dnf install $cmd"
        exit 1
    fi
done

# ── 2. Téléchargement des wheels PyQt6 (une seule fois) ─────────────────────
if [ ! -d "${WHEELS_DIR}" ] || [ -z "$(ls -A "${WHEELS_DIR}" 2>/dev/null)" ]; then
    log_info "Téléchargement des wheels PyQt6 pour Python 3.11 (SDK 23.08)..."
    mkdir -p "${WHEELS_DIR}"
    pip3 download \
        --dest "${WHEELS_DIR}" \
        --only-binary=:all: \
        --python-version 3.11 \
        --platform manylinux_2_28_x86_64 \
        --platform manylinux_2_17_x86_64 \
        --platform manylinux_2_5_x86_64 \
        --platform manylinux1_x86_64 \
        --platform linux_x86_64 \
        "pyqt6<6.10"
    log_info "Wheels téléchargés dans ${WHEELS_DIR}/"
else
    log_info "Wheels déjà présents, réutilisation."
fi

# ── 3. Build ─────────────────────────────────────────────────────────────────
log_info "Construction du Flatpak..."
mkdir -p "${BUILD_DIR}/repo"

# Désactive la limite d'espace libre OSTree (évite l'erreur min-free-space-percent)
ostree init --mode=archive-z2 --repo="${BUILD_DIR}/repo" 2>/dev/null || true
ostree config --repo="${BUILD_DIR}/repo" set core.min-free-space-percent 0

flatpak-builder \
    --force-clean \
    --repo="${BUILD_DIR}/repo" \
    "${BUILD_DIR}/app" \
    "${MANIFEST}"

# ── 4. Bundle ────────────────────────────────────────────────────────────────
log_info "Création du bundle..."
flatpak build-bundle \
    "${BUILD_DIR}/repo" \
    "${PROJECT_DIR}/${APP_ID}.flatpak" \
    "${APP_ID}"

log_info "Flatpak construit avec succès !"
log_info "  Fichier : ${PROJECT_DIR}/${APP_ID}.flatpak"
echo ""
log_info "Pour installer :"
log_info "  flatpak install --user ${PROJECT_DIR}/${APP_ID}.flatpak"
echo ""
log_info "Pour lancer :"
log_info "  flatpak run ${APP_ID}"
