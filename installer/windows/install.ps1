<#
  Social-Cover - instalador para Windows.

  Detecta todas as versões do Photoshop instaladas (CS6, CC, CC 2014 ... 2026)
  pelo registro e pelas pastas padrão, e instala:
    * o script  -> <Photoshop>\Presets\Scripts\  (todas as versões; menu Arquivo > Scripts)
    * o painel  -> Common Files\Adobe\CEP\extensions\  (CC 2014 em diante; Janela > Extensões)
  e habilita o carregamento do painel (PlayerDebugMode) para o usuário atual.

  Uso:  install.ps1 [-Payload <pasta>] [-Quiet] [-LogFile <arquivo>] [-Uninstall]
  Compatível com PowerShell 2.0 (Windows 7) em diante.
#>
param(
    [string]$Payload = "",
    [switch]$Quiet,
    [string]$LogFile = "",
    [switch]$Uninstall,
    [switch]$Elevated
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
if (-not $Payload) { $Payload = Join-Path $ScriptDir "payload" }

$ExtId      = "com.socialcover.panel"
$ScriptName = "Social-Cover.jsx"
$ScriptDirName = "Social-Cover"

function Log([string]$msg, [string]$color = "Gray") {
    if (-not $Quiet) { Write-Host $msg -ForegroundColor $color }
    if ($LogFile) { Add-Content -Path $LogFile -Value $msg -Encoding UTF8 }
}

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# ---------------------------------------------------------------- CEP (usuário)
# Feito ANTES de pedir permissão de administrador, para gravar no HKCU do
# usuário que está logado (e não no do administrador).
function Set-CepDebugMode([bool]$enable) {
    foreach ($n in 4..13) {
        $key = "HKCU:\Software\Adobe\CSXS.$n"
        try {
            if ($enable) {
                if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
                Set-ItemProperty -Path $key -Name "PlayerDebugMode" -Value "1" -Type String
            }
        } catch { }
    }
}

if (-not $Elevated) {
    if (-not $Uninstall) { Set-CepDebugMode $true }

    if (-not (Test-Admin)) {
        Log "Solicitando permissao de administrador para copiar os arquivos..." "Yellow"
        $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$($MyInvocation.MyCommand.Definition)`"",
                     "-Payload", "`"$Payload`"", "-Elevated")
        if ($Quiet)     { $argList += "-Quiet" }
        if ($Uninstall) { $argList += "-Uninstall" }
        if ($LogFile)   { $argList += @("-LogFile", "`"$LogFile`"") }
        try {
            $p = Start-Process -FilePath "powershell.exe" -ArgumentList $argList -Verb RunAs -Wait -PassThru
            exit $p.ExitCode
        } catch {
            Log "A instalacao foi cancelada (permissao de administrador negada)." "Red"
            exit 5
        }
    }
}

# ---------------------------------------------------------- Detecção do Photoshop
function Get-PsVersionName([int]$major, [string]$folder) {
    $map = @{ 13 = "CS6"; 14 = "CC"; 15 = "CC 2014"; 16 = "CC 2015"; 17 = "CC 2015.5"; 18 = "CC 2017";
              19 = "CC 2018"; 20 = "CC 2019"; 21 = "2020"; 22 = "2021"; 23 = "2022"; 24 = "2023";
              25 = "2024"; 26 = "2025"; 27 = "2026" }
    if ($map.ContainsKey($major)) { return "Photoshop " + $map[$major] }
    return (Split-Path -Leaf $folder)
}

function Find-Photoshops {
    $dirs = @()

    # 1) Registro: HKLM\SOFTWARE\Adobe\Photoshop\<versão>\ApplicationPath
    foreach ($root in @("HKLM:\SOFTWARE\Adobe\Photoshop", "HKLM:\SOFTWARE\WOW6432Node\Adobe\Photoshop")) {
        if (Test-Path $root) {
            foreach ($k in (Get-ChildItem $root -ErrorAction SilentlyContinue)) {
                try {
                    $ap = (Get-ItemProperty -Path $k.PSPath -Name "ApplicationPath" -ErrorAction Stop).ApplicationPath
                    if ($ap) { $dirs += $ap.TrimEnd("\") }
                } catch { }
            }
        }
    }

    # 2) Pastas padrão
    $bases = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramW6432) | Where-Object { $_ } | Select-Object -Unique
    foreach ($b in $bases) {
        $adobe = Join-Path $b "Adobe"
        if (Test-Path $adobe) {
            foreach ($d in (Get-ChildItem $adobe -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer -and $_.Name -like "Adobe Photoshop*" })) {
                $dirs += $d.FullName
            }
        }
    }

    $seen = @{}
    $result = @()
    foreach ($d in $dirs) {
        $exe = Join-Path $d "Photoshop.exe"
        if (-not (Test-Path $exe)) { continue }
        $full = (Resolve-Path $d).Path.TrimEnd("\")
        if ($seen.ContainsKey($full.ToLower())) { continue }
        $seen[$full.ToLower()] = $true

        $ver = (Get-Item $exe).VersionInfo
        $major = $ver.FileMajorPart
        if (-not $major) { $major = 0 }
        $result += New-Object PSObject -Property @{
            Path    = $full
            Major   = [int]$major
            Version = $ver.ProductVersion
            Name    = (Get-PsVersionName $major $full)
        }
    }
    return $result | Sort-Object Major
}

# Pasta de scripts: normalmente Presets\Scripts. Em instalações localizadas
# antigas o nome de "Presets" pode mudar, então procura uma pasta "Scripts"
# com arquivos .jsx dentro de qualquer subpasta de primeiro nível.
function Get-ScriptsFolder([string]$psDir) {
    $std = Join-Path $psDir "Presets\Scripts"
    if (Test-Path $std) { return $std }
    foreach ($sub in (Get-ChildItem $psDir -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer })) {
        $cand = Join-Path $sub.FullName "Scripts"
        if ((Test-Path $cand) -and (Get-ChildItem $cand -Filter *.jsx -ErrorAction SilentlyContinue)) { return $cand }
    }
    New-Item -ItemType Directory -Path $std -Force | Out-Null
    return $std
}

function Get-CepFolder {
    $base = ${env:ProgramFiles(x86)}
    if (-not $base) { $base = $env:ProgramFiles }
    return (Join-Path $base "Common Files\Adobe\CEP\extensions")
}

# ------------------------------------------------------------------- Execução
function Done([int]$code) {
    # A janela elevada fecha sozinha: pausa para o cliente ler o resultado.
    if ($Elevated -and -not $Quiet) { Write-Host ""; Read-Host "Pressione Enter para fechar" | Out-Null }
    exit $code
}

Log ""
Log "==============================================" "Cyan"
if ($Uninstall) { Log "  Social-Cover - Desinstalador" "Cyan" } else { Log "  Social-Cover - Instalador" "Cyan" }
Log "==============================================" "Cyan"
Log ""

if (-not $Uninstall) {
    if (-not (Test-Path (Join-Path $Payload "script\$ScriptName"))) {
        Log "Arquivos do plugin nao encontrados em: $Payload" "Red"
        Done 2
    }
}

$found = @(Find-Photoshops)
if ($found.Count -eq 0 -and -not $Uninstall) {
    Log "Nenhuma versao do Photoshop foi encontrada neste computador." "Red"
    Log "Instale o Photoshop (CS6 ou mais recente) e rode o instalador novamente." "Red"
    Done 3
}

Log "Versoes do Photoshop encontradas:" "White"
foreach ($ps in $found) { Log ("  - {0}  (v{1})  {2}" -f $ps.Name, $ps.Version, $ps.Path) }
Log ""

$needsPanel = $false
$errors = 0
foreach ($ps in $found) {
    try {
        $dest = Get-ScriptsFolder $ps.Path
        $jsx = Join-Path $dest $ScriptName
        $dir = Join-Path $dest $ScriptDirName
        if ($Uninstall) {
            if (Test-Path $jsx) { Remove-Item $jsx -Force }
            if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
            Log ("[OK] Removido de {0}" -f $ps.Name) "Green"
        } else {
            Copy-Item (Join-Path $Payload "script\$ScriptName") $jsx -Force
            if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
            Copy-Item (Join-Path $Payload "script\$ScriptDirName") $dir -Recurse -Force
            $how = "Arquivo > Scripts > Social-Cover..."
            if ($ps.Major -eq 0 -or $ps.Major -ge 15) {
                $needsPanel = $true
                $how += "  e  Janela > Extensoes > Social-Cover"
            }
            Log ("[OK] {0}: {1}" -f $ps.Name, $how) "Green"
        }
    } catch {
        $errors++
        Log ("[ERRO] {0}: {1}" -f $ps.Name, $_.Exception.Message) "Red"
    }
}

$cep = Join-Path (Get-CepFolder) $ExtId
try {
    if ($Uninstall) {
        if (Test-Path $cep) { Remove-Item $cep -Recurse -Force; Log "[OK] Painel removido." "Green" }
        $userCep = Join-Path $env:APPDATA "Adobe\CEP\extensions\$ExtId"
        if (Test-Path $userCep) { Remove-Item $userCep -Recurse -Force }
    } elseif ($needsPanel) {
        New-Item -ItemType Directory -Path (Split-Path $cep) -Force | Out-Null
        if (Test-Path $cep) { Remove-Item $cep -Recurse -Force }
        Copy-Item (Join-Path $Payload "panel\$ExtId") $cep -Recurse -Force
        Log "[OK] Painel instalado em $cep" "Green"
    }
} catch {
    $errors++
    Log ("[ERRO] Painel: {0}" -f $_.Exception.Message) "Red"
}

Log ""
if ($errors -gt 0) {
    Log "Concluido com $errors erro(s). Feche o Photoshop e tente novamente." "Yellow"
    Done 1
}
if ($Uninstall) {
    Log "Social-Cover foi removido." "Green"
} else {
    Log "Pronto! Reinicie o Photoshop para usar o Social-Cover." "Green"
}
Done 0
