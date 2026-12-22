#!/bin/bash
# Gera dist/SocialCover-<versão>.pkg a partir de dist/SocialCover-<versão>/ (rode build/build.sh antes).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VERSION="$(cat "$ROOT/VERSION")"
SRC="$ROOT/dist/SocialCover-$VERSION"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/scripts" "$WORK/res"
cp "$ROOT/installer/macos/pkg-scripts/postinstall" "$WORK/scripts/"
cp "$ROOT/installer/macos/install.sh" "$WORK/scripts/"
cp -R "$SRC/payload" "$WORK/scripts/payload"
chmod +x "$WORK/scripts/postinstall" "$WORK/scripts/install.sh"

pkgbuild --nopayload --scripts "$WORK/scripts" \
  --identifier com.socialcover.installer --version "$VERSION" \
  "$WORK/SocialCover-component.pkg"

cat > "$WORK/res/welcome.html" <<HTML
<html><body style="font-family:-apple-system,Helvetica;font-size:13px">
<h2>Social-Cover $VERSION</h2>
<p>Crie capas e artes para redes sociais com o tamanho certo.</p>
<p>O instalador detecta automaticamente as versões do Photoshop no seu Mac
(CS6 até as mais recentes) e instala o plugin na pasta certa de cada uma.</p>
<p><b>Feche o Photoshop antes de continuar.</b></p>
<p>Depois, use <i>Arquivo &gt; Scripts &gt; Social-Cover...</i> ou
<i>Janela &gt; Extensões &gt; Social-Cover</i> (CC 2014 em diante).</p>
</body></html>
HTML

cat > "$WORK/distribution.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="1">
  <title>Social-Cover para Photoshop</title>
  <welcome file="welcome.html" mime-type="text/html"/>
  <options customize="never" require-scripts="false" hostArchitectures="x86_64,arm64"/>
  <domains enable_localSystem="true"/>
  <choices-outline><line choice="default"/></choices-outline>
  <choice id="default" title="Social-Cover"><pkg-ref id="com.socialcover.installer"/></choice>
  <pkg-ref id="com.socialcover.installer" version="$VERSION">SocialCover-component.pkg</pkg-ref>
</installer-gui-script>
XML

productbuild --distribution "$WORK/distribution.xml" --resources "$WORK/res" \
  --package-path "$WORK" "$ROOT/dist/SocialCover-$VERSION.pkg"
echo "Gerado: dist/SocialCover-$VERSION.pkg"
