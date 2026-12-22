#!/bin/bash
# Monta dist/SocialCover-<versão>/ (pasta pronta para distribuir) e o .zip.
#   payload/script/  -> vai para <Photoshop>/Presets/Scripts
#   payload/panel/   -> vai para a pasta de extensões CEP
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
OUT="$ROOT/dist/SocialCover-$VERSION"
rm -rf "$OUT" "$ROOT/dist/SocialCover-$VERSION.zip"
mkdir -p "$OUT/payload/script/Social-Cover" "$OUT/payload/panel"

# Script (Arquivo > Scripts)
cp "$ROOT/src/script/Social-Cover.jsx" "$OUT/payload/script/"
cp "$ROOT/src/shared/presets.js" "$ROOT/src/shared/core.jsx" "$OUT/payload/script/Social-Cover/"

# Painel CEP
PANEL="$OUT/payload/panel/com.socialcover.panel"
cp -R "$ROOT/src/panel" "$PANEL"
mkdir -p "$PANEL/shared"
cp "$ROOT/src/shared/presets.js" "$ROOT/src/shared/core.jsx" "$PANEL/shared/"
sed -i.bak "s/ExtensionBundleVersion=\"[^\"]*\"/ExtensionBundleVersion=\"$VERSION\"/; s/Id=\"com.socialcover.panel\" Version=\"[^\"]*\"/Id=\"com.socialcover.panel\" Version=\"$VERSION\"/" "$PANEL/CSXS/manifest.xml"
rm -f "$PANEL/CSXS/manifest.xml.bak"

# ExtendScript só lê UTF-8 com segurança se o arquivo tiver BOM.
add_bom() { python3 - "$@" <<'PY'
import sys
for p in sys.argv[1:]:
    b = open(p, 'rb').read()
    if not b.startswith(b'\xef\xbb\xbf'):
        open(p, 'wb').write(b'\xef\xbb\xbf' + b)
PY
}
add_bom "$OUT/payload/script/Social-Cover.jsx" "$OUT/payload/script/Social-Cover/"* "$PANEL/shared/"* "$PANEL/host/host.jsx"

# Instaladores
cp "$ROOT/installer/windows/install.ps1" "$ROOT/installer/windows/Instalar.bat" "$ROOT/installer/windows/Desinstalar.bat" "$OUT/"
add_bom "$OUT/install.ps1"
python3 - "$OUT/Instalar.bat" "$OUT/Desinstalar.bat" <<'PY'
import sys
for p in sys.argv[1:]:
    t = open(p, 'rb').read().replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
    open(p, 'wb').write(t)
PY
cp "$ROOT/installer/macos/install.sh" "$ROOT/installer/macos/"*.command "$OUT/"
chmod +x "$OUT/install.sh" "$OUT/"*.command

cat > "$OUT/LEIA-ME.txt" <<TXT
Social-Cover $VERSION - plugin para Photoshop (CS6 ate as versoes mais recentes)

WINDOWS:  feche o Photoshop e de dois cliques em "Instalar.bat"
          (ou use o instalador SocialCover-Setup-$VERSION.exe).
macOS:    feche o Photoshop e de dois cliques em "Instalar Social-Cover.command"
          (ou use o instalador SocialCover-$VERSION.pkg).
          Se o macOS bloquear: clique com o botao direito > Abrir.

O instalador encontra sozinho as versoes do Photoshop instaladas e copia o
plugin para a pasta certa de cada uma.

Como usar no Photoshop:
  - Todas as versoes:      Arquivo > Scripts > Social-Cover...
  - CC 2014 em diante:     Janela > Extensoes > Social-Cover
TXT

(cd "$ROOT/dist" && zip -qry "SocialCover-$VERSION.zip" "SocialCover-$VERSION")
echo "Gerado: dist/SocialCover-$VERSION/ e dist/SocialCover-$VERSION.zip"
