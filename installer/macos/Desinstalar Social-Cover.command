#!/bin/bash
# Clique duas vezes para remover o Social-Cover do Photoshop.
cd "$(dirname "$0")"
bash "./install.sh" --uninstall
echo; read -n 1 -s -r -p "Pressione qualquer tecla para fechar..."; echo
