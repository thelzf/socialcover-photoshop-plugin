# Social-Cover — plugin para Photoshop

Crie capas e artes para redes sociais com o tamanho certo. Escolha o formato
(Capa do Facebook, YouTube, Instagram, TikTok, X, WhatsApp, LinkedIn…) e o
Social-Cover cria a folha no Photoshop já nas dimensões corretas, com guias de
centro e de área segura.

**Compatível com Photoshop CS6 e todas as versões CC** (CC, CC 2014, 2015,
2015.5, 2017, 2018, 2019, 2020 … 2026), no Windows e no macOS.

| Versão do Photoshop | Onde aparece |
|---|---|
| CS6 e CC (2013) | `Arquivo > Scripts > Social-Cover...` |
| CC 2014 em diante | `Arquivo > Scripts > Social-Cover...` **e** `Janela > Extensões > Social-Cover` (painel) |

## Instalação (para o cliente)

Baixe o instalador em **Releases** e feche o Photoshop antes de instalar.

- **Windows:** `SocialCover-Setup-x.y.z.exe`
  (ou extraia o `.zip` e dê dois cliques em `Instalar.bat`)
- **macOS:** `SocialCover-x.y.z.pkg`
  (ou extraia o `.zip` e dê dois cliques em `Instalar Social-Cover.command`).
  Se o macOS bloquear o arquivo, clique com o botão direito › **Abrir**.

O instalador **detecta sozinho todas as versões do Photoshop** instaladas e
copia o plugin para a pasta certa de cada uma:

- **Windows:** lê o registro (`HKLM\SOFTWARE\Adobe\Photoshop\*\ApplicationPath`,
  inclusive `WOW6432Node` para o CS6 32-bit) e procura em
  `Program Files\Adobe\Adobe Photoshop*` e `Program Files (x86)\Adobe\…`.
  A versão vem do `Photoshop.exe`.
- **macOS:** procura `/Applications/Adobe Photoshop*/…app` e lê a versão do
  `Info.plist`.
- O script vai para `<pasta do Photoshop>/Presets/Scripts/` (se a pasta
  `Presets` tiver nome traduzido, ele encontra a pasta `Scripts` certa).
- O painel (CC 2014+) vai para a pasta de extensões CEP, e o instalador habilita
  o carregamento de painéis não assinados (`PlayerDebugMode`, CSXS 4–13).

Para desinstalar: Painel de Controle › Programas (Windows, se usou o `.exe`),
`Desinstalar.bat` ou `Desinstalar Social-Cover.command`.

## Formatos incluídos

Principais: Capa do Facebook (820×312), Capa do Instagram (1080×608),
Perfil do WhatsApp (640×640), Capa do YouTube (2560×1440), Capa do TikTok
(1080×1920), Capa do X (1500×500) e **Personalizado**.

Em "Todos os formatos": posts, stories/reels, miniatura do YouTube, LinkedIn,
Pinterest, Twitch e outros. Para adicionar ou alterar formatos, edite
[`src/shared/presets.js`](src/shared/presets.js) — é a única lista, usada pelo
script e pelo painel.

## Opções avançadas

- Centralizar a arte (guias no centro)
- Margens de segurança (guias da área segura de cada rede, ou 5% de margem)
- Formato de saída RGB ou CMYK
- Resolução 72 / 150 / 300 ppi (sem alterar o tamanho em pixels)
- Fundo branco ou transparente

## Estrutura do projeto

```
src/shared/        presets.js (formatos) e core.jsx (cria o documento) — ES3, roda no CS6
src/script/        Social-Cover.jsx — janela ScriptUI (Arquivo > Scripts)
src/panel/         painel CEP em HTML (Janela > Extensões), CC 2014+
installer/windows/ install.ps1, Instalar.bat, Desinstalar.bat, SocialCover.iss (Inno Setup)
installer/macos/   install.sh, .command, build-pkg.sh (gera o .pkg)
build/build.sh     monta dist/SocialCover-<versão>/ e o .zip
```

## Gerar os instaladores

```bash
bash build/build.sh                 # pasta + .zip em dist/
bash installer/macos/build-pkg.sh   # .pkg (no macOS)
```

O `.exe` do Windows é gerado com [Inno Setup 6](https://jrsoftware.org/isinfo.php):

```
iscc /DAppVersion=1.0.0 /DSourceDir=..\..\dist\SocialCover-1.0.0 installer\windows\SocialCover.iss
```

Ou automaticamente: altere `VERSION`, crie uma tag `vX.Y.Z` e faça push —
o GitHub Actions gera `.exe`, `.pkg` e `.zip` e publica em **Releases**.

## Observações

- O painel CEP não é assinado; por isso o instalador ativa o `PlayerDebugMode`.
  Para distribuir sem isso, assine a extensão com o `ZXPSignCmd` da Adobe.
- Os instaladores `.exe` e `.pkg` não são assinados digitalmente: o Windows
  SmartScreen e o Gatekeeper do macOS podem mostrar um aviso na primeira vez.
