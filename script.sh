#!/usr/bin/env bash
set -euo pipefail

# Directorio donde se encuentra este script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WIN_DIR="$(cygpath -w "$SCRIPT_DIR")"

TMP_DIR="$(mktemp -d)"
cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

echo "Directorio de destino: $WIN_DIR"

# 1. Descargar yt-dlp.exe
echo ""
echo "[1/3] Descargando yt-dlp.exe..."
curl -fL --progress-bar \
    "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe" \
    -o "$SCRIPT_DIR/yt-dlp.exe"
echo "yt-dlp.exe descargado correctamente."

# 2. Descargar y extraer mpv.exe (build x86_64 de shinchiro)
echo ""
echo "[2/3] Buscando la última versión de mpv (shinchiro)..."
MPV_URL="$(curl -fsSL "https://api.github.com/repos/shinchiro/mpv-winbuild-cmake/releases/latest" \
    | grep -oE 'https://github\.com/shinchiro/mpv-winbuild-cmake/releases/download/[^"]+/mpv-x86_64-[0-9][^"]*\.7z' \
    | head -n 1)"

if [[ -z "$MPV_URL" ]]; then
    echo "Error: no se pudo obtener el enlace de descarga de mpv." >&2
    exit 1
fi

echo "Descargando: $MPV_URL"
TMP_7Z="$TMP_DIR/mpv.7z"
curl -fL --progress-bar "$MPV_URL" -o "$TMP_7Z"

echo "Extrayendo mpv.exe..."
WIN_TMP_7Z="$(cygpath -w "$TMP_7Z")"

if [[ -x "/c/Windows/System32/tar.exe" ]]; then
    /c/Windows/System32/tar.exe -xf "$WIN_TMP_7Z" -C "$WIN_DIR" mpv.exe
elif command -v 7z >/dev/null 2>&1; then
    7z e -y "$WIN_TMP_7Z" -o"$WIN_DIR" mpv.exe >/dev/null
else
    echo "Error: se necesita tar.exe (Windows 11) o 7z para extraer archivos .7z." >&2
    exit 1
fi
echo "mpv.exe extraído correctamente."

# 3. Añadir el directorio al PATH del usuario en Windows
echo ""
echo "[3/3] Añadiendo '$WIN_DIR' al PATH del usuario..."
MPV_TARGET_DIR="$WIN_DIR" powershell.exe -NoProfile -ExecutionPolicy Bypass -Command '
$dir = $env:MPV_TARGET_DIR.TrimEnd("\")
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($null -eq $currentPath) { $currentPath = "" }

$entries = $currentPath -split ";" | Where-Object { $_ -ne "" }
$exists = $entries | Where-Object { $_.TrimEnd("\").Equals($dir, [System.StringComparison]::OrdinalIgnoreCase) }

if ($exists) {
    Write-Host "El directorio ya estaba en el PATH del usuario."
} else {
    $newPath = if ($currentPath -eq "") { $dir } else { $currentPath.TrimEnd(";") + ";" + $dir }
    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    Write-Host "Directorio añadido al PATH del usuario. Reinicia tu terminal para aplicar los cambios."
}
'

echo ""
echo "¡Listo! yt-dlp.exe y mpv.exe están instalados en $WIN_DIR."
