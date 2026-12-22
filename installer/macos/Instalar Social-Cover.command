#!/bin/bash
# Clique duas vezes para instalar o Social-Cover no Photoshop.
cd "$(dirname "$0")"
bash "./install.sh" --payload "$(pwd)/payload"
echo; read -n 1 -s -r -p "Pressione qualquer tecla para fechar..."; echo
