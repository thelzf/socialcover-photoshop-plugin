#!/bin/bash
# Social-Cover - instalador para macOS.
#
# Detecta todas as versões do Photoshop em /Applications (CS6, CC, CC 2014 ... 2026)
# e instala:
#   * o script -> /Applications/Adobe Photoshop <versão>/Presets/Scripts/   (todas as versões)
#   * o painel -> ~/Library/Application Support/Adobe/CEP/extensions/       (CC 2014 em diante)
# e habilita o carregamento do painel (PlayerDebugMode).
#
# Uso: install.sh [--uninstall] [--payload <pasta>]
# Pode rodar como usuário (pede a senha só se precisar) ou como root (instalador .pkg).

set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
PAYLOAD="$HERE/payload"
UNINSTALL=0
APPS_DIR="${SC_APPS_DIR:-/Applications}"      # SC_APPS_DIR: só para testes
EXT_ID="com.socialcover.panel"

while [ $# -gt 0 ]; do
  case "$1" in
    --uninstall) UNINSTALL=1 ;;
    --payload) shift; PAYLOAD="$1" ;;
  esac
  shift
done

G=$'\033[32m'; R=$'\033[31m'; Y=$'\033[33m'; C=$'\033[36m'; N=$'\033[0m'
log() { echo "$@"; }

# Usuário real (quando roda como root pelo .pkg, é quem está logado na tela).
if [ "$(id -u)" -eq 0 ]; then
  TARGET_USER="${SC_TARGET_USER:-$(stat -f%Su /dev/console 2>/dev/null)}"
  [ -z "$TARGET_USER" ] || [ "$TARGET_USER" = "root" ] && TARGET_USER="${SUDO_USER:-root}"
else
  TARGET_USER="$(id -un)"
fi
TARGET_HOME="$(dscl . -read "/Users/$TARGET_USER" NFSHomeDirectory 2>/dev/null | awk '{print $2}')"
[ -z "$TARGET_HOME" ] && TARGET_HOME="$HOME"
TARGET_HOME="${SC_TARGET_HOME:-$TARGET_HOME}"   # SC_TARGET_HOME: só para testes

as_user() {
  if [ "$(id -u)" -eq 0 ] && [ "$TARGET_USER" != "root" ]; then sudo -u "$TARGET_USER" "$@"; else "$@"; fi
}
# Executa com permissão de administrador só quando a pasta não é gravável.
priv() {
  if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi
}

ps_name() {
  case "$1" in
    13) echo "Photoshop CS6" ;; 14) echo "Photoshop CC" ;; 15) echo "Photoshop CC 2014" ;;
    16) echo "Photoshop CC 2015" ;; 17) echo "Photoshop CC 2015.5" ;; 18) echo "Photoshop CC 2017" ;;
    19) echo "Photoshop CC 2018" ;; 20) echo "Photoshop CC 2019" ;; 21) echo "Photoshop 2020" ;;
    22) echo "Photoshop 2021" ;; 23) echo "Photoshop 2022" ;; 24) echo "Photoshop 2023" ;;
    25) echo "Photoshop 2024" ;; 26) echo "Photoshop 2025" ;; 27) echo "Photoshop 2026" ;;
    *) echo "$2" ;;
  esac
}

# Pasta de scripts: Presets/Scripts, ou uma pasta "Scripts" com .jsx (instalações localizadas).
scripts_dir() {
  local d="$1"
  if [ -d "$d/Presets/Scripts" ]; then echo "$d/Presets/Scripts"; return; fi
  local s
  for s in "$d"/*/Scripts; do
    if [ -d "$s" ] && ls "$s"/*.jsx >/dev/null 2>&1; then echo "$s"; return; fi
  done
  echo "$d/Presets/Scripts"
}

echo
log "${C}==============================================${N}"
if [ $UNINSTALL -eq 1 ]; then log "${C}  Social-Cover - Desinstalador${N}"; else log "${C}  Social-Cover - Instalador${N}"; fi
log "${C}==============================================${N}"
echo

if [ $UNINSTALL -eq 0 ] && [ ! -f "$PAYLOAD/script/Social-Cover.jsx" ]; then
  log "${R}Arquivos do plugin não encontrados em: $PAYLOAD${N}"; exit 2
fi

# ---------------------------------------------------------- Detecção
FOUND=()
for d in "$APPS_DIR"/Adobe\ Photoshop*; do
  [ -d "$d" ] || continue
  app=""
  for a in "$d"/Adobe\ Photoshop*.app "$d"/Photoshop*.app; do
    [ -d "$a" ] && { app="$a"; break; }
  done
  [ -n "$app" ] && FOUND+=("$d|$app")
done

if [ ${#FOUND[@]} -eq 0 ]; then
  if [ $UNINSTALL -eq 1 ]; then
    log "Nenhuma versão do Photoshop encontrada."
  else
    log "${R}Nenhuma versão do Photoshop foi encontrada em $APPS_DIR.${N}"
    log "${R}Instale o Photoshop (CS6 ou mais recente) e rode o instalador novamente.${N}"
    exit 3
  fi
fi

log "Versões do Photoshop encontradas:"
NEEDS_PANEL=0
ERRORS=0
for entry in "${FOUND[@]+"${FOUND[@]}"}"; do
  dir="${entry%%|*}"; app="${entry#*|}"
  ver="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist" 2>/dev/null)"
  [ -z "$ver" ] && ver="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$app/Contents/Info.plist" 2>/dev/null)"
  major="${ver%%.*}"; major="${major//[^0-9]/}"; [ -z "$major" ] && major=0
  name="$(ps_name "$major" "$(basename "$dir")")"
  dest="$(scripts_dir "$dir")"
  log "  - $name (v${ver:-?})  $dir"

  if [ -w "$dest" ] || { [ ! -e "$dest" ] && [ -w "$(dirname "$dest")" ]; }; then P=""; else P="priv"; fi

  if [ $UNINSTALL -eq 1 ]; then
    if [ -e "$dest/Social-Cover.jsx" ] || [ -e "$dest/Social-Cover" ]; then
      $P rm -rf "$dest/Social-Cover.jsx" "$dest/Social-Cover" && log "    ${G}[OK] removido${N}"
    fi
    continue
  fi
  if $P mkdir -p "$dest" \
     && $P rm -rf "$dest/Social-Cover" \
     && $P cp "$PAYLOAD/script/Social-Cover.jsx" "$dest/" \
     && $P cp -R "$PAYLOAD/script/Social-Cover" "$dest/" \
     && $P chmod -R a+rX "$dest/Social-Cover.jsx" "$dest/Social-Cover"; then
    $P xattr -dr com.apple.quarantine "$dest/Social-Cover.jsx" "$dest/Social-Cover" 2>/dev/null
    how="Arquivo > Scripts > Social-Cover..."
    if [ "$major" -eq 0 ] || [ "$major" -ge 15 ]; then NEEDS_PANEL=1; how="$how  e  Janela > Extensões > Social-Cover"; fi
    log "    ${G}[OK] $how${N}"
  else
    log "    ${R}[ERRO] não foi possível copiar para $dest${N}"; ERRORS=$((ERRORS+1))
  fi
done
echo

CEP_DIR="$TARGET_HOME/Library/Application Support/Adobe/CEP/extensions"
if [ $UNINSTALL -eq 1 ]; then
  rm -rf "$CEP_DIR/$EXT_ID"
  SYS_CEP="/Library/Application Support/Adobe/CEP/extensions/$EXT_ID"
  [ -e "$SYS_CEP" ] && priv rm -rf "$SYS_CEP"
  log "${G}Social-Cover foi removido.${N}"
  exit 0
fi

if [ $NEEDS_PANEL -eq 1 ]; then
  if as_user mkdir -p "$CEP_DIR" && as_user rm -rf "$CEP_DIR/$EXT_ID" \
     && as_user cp -R "$PAYLOAD/panel/$EXT_ID" "$CEP_DIR/"; then
    xattr -dr com.apple.quarantine "$CEP_DIR/$EXT_ID" 2>/dev/null
    # Painel sem assinatura: habilita o modo de depuração do CEP (CSXS 4 a 13).
    for n in 4 5 6 7 8 9 10 11 12 13; do
      [ -n "${SC_SKIP_DEFAULTS:-}" ] || as_user defaults write "com.adobe.CSXS.$n" PlayerDebugMode 1 2>/dev/null
    done
    log "${G}[OK] Painel instalado em $CEP_DIR${N}"
  else
    log "${R}[ERRO] não foi possível instalar o painel${N}"; ERRORS=$((ERRORS+1))
  fi
fi

echo
if [ $ERRORS -gt 0 ]; then
  log "${Y}Concluído com $ERRORS erro(s). Feche o Photoshop e tente novamente.${N}"; exit 1
fi
log "${G}Pronto! Reinicie o Photoshop para usar o Social-Cover.${N}"
exit 0
