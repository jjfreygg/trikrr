# ============================================================================
#  Trikker - instalador automatico (chamado pelo Bad USB do Flipper Zero)
#  1) Baixa o Trikker_Windows.zip do GitHub
#  2) Instala (extrai) em %LOCALAPPDATA%\Trikker
#  3) Salva o arquivo ZIP na pasta Documentos
#  4) Instala a licenca em %APPDATA%\Bluebits\Trikker
#  5) Abre o Bluebits.Trikker.exe (sem herdar o modo Administrador)
#  Log: %TEMP%\trikker_install.log
# ============================================================================
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Url            = 'https://raw.githubusercontent.com/jjfreygg/trikrr/main/Trikker_Windows.zip'
$InstallDir   = Join-Path $env:LOCALAPPDATA 'Trikker'
$TempZip      = Join-Path $env:TEMP 'Trikker_Windows.zip'
$DocsDir      = [Environment]::GetFolderPath('MyDocuments')
$DocsZip      = Join-Path $DocsDir 'Trikker_Windows.zip'
$AppDataDir   = Join-Path $env:APPDATA 'Bluebits\Trikker'
$LicenseSrc   = Join-Path $InstallDir 'Trikker.V1.License.triklic'
$LicenseDst   = Join-Path $AppDataDir 'Trikker.V1.License.triklic'
$ExePath      = Join-Path $InstallDir 'Bluebits.Trikker.exe'
$LogFile      = Join-Path $env:TEMP 'trikker_install.log'

function Write-Log([string]$msg) {
    try {
        $line = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' ' + $msg
        Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8
    } catch { }
}

try {
    Write-Log '=== Trikker install start ==='
    Write-Log ("Elevado (Administrador): " + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))

    # TLS 1.2 (Windows 7/8 e algumas versoes do Windows 10)
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

    # 1) Baixar o arquivo do GitHub
    Write-Log "Baixando: $Url"
    Invoke-WebRequest -Uri $Url -OutFile $TempZip -UseBasicParsing
    $size = (Get-Item -LiteralPath $TempZip).Length
    Write-Log "Baixado: $TempZip ($size bytes)"
    if ($size -lt 1000000) { throw "Arquivo baixado muito pequeno ($size bytes)." }

    # 2) Instalar (extrair) em %LOCALAPPDATA%\Trikker
    try { Get-Process -Name 'Bluebits.Trikker' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue } catch { }
    $ExtractTmp = Join-Path $env:TEMP ('Trikker_extract_' + [Guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $TempZip -DestinationPath $ExtractTmp -Force
    $Inner = Join-Path $ExtractTmp 'Trikker_Windows'
    if (-not (Test-Path -LiteralPath $Inner)) { $Inner = $ExtractTmp }
    if (Test-Path -LiteralPath $InstallDir) { Remove-Item -LiteralPath $InstallDir -Recurse -Force }
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    Copy-Item -Path (Join-Path $Inner '*') -Destination $InstallDir -Recurse -Force
    Remove-Item -LiteralPath $ExtractTmp -Recurse -Force -ErrorAction SilentlyContinue
    Write-Log "Instalado em: $InstallDir"

    # 3) Salvar o arquivo na pasta Documentos
    if (-not (Test-Path -LiteralPath $DocsDir)) { New-Item -ItemType Directory -Path $DocsDir -Force | Out-Null }
    Copy-Item -LiteralPath $TempZip -Destination $DocsZip -Force
    Write-Log "Salvo em Documentos: $DocsZip"

    # 4) Instalar a licenca em %APPDATA%\Bluebits\Trikker
    if (Test-Path -LiteralPath $LicenseSrc) {
        if (-not (Test-Path -LiteralPath $AppDataDir)) { New-Item -ItemType Directory -Path $AppDataDir -Force | Out-Null }
        Copy-Item -LiteralPath $LicenseSrc -Destination $LicenseDst -Force
        Write-Log "Licenca instalada: $LicenseDst"
    } else {
        Write-Log 'AVISO: arquivo de licenca nao encontrado no pacote.'
    }

    # 5) Abrir o aplicativo
    if (-not (Test-Path -LiteralPath $ExePath)) { throw "Executavel nao encontrado apos a instalacao: $ExePath" }
    $opened = $false
    try {
        # Inicia via Explorer para o app rodar com o usuario normal (sem herdar o Administrador)
        Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $ExePath + '"')
        Start-Sleep -Milliseconds 1500
        if (Get-Process -Name 'Bluebits.Trikker' -ErrorAction SilentlyContinue) { $opened = $true }
    } catch { }
    if (-not $opened) {
        Start-Process -FilePath $ExePath -WorkingDirectory $InstallDir
    }
    Write-Log "Aplicativo aberto: $ExePath (via explorer: $opened)"

    Remove-Item -LiteralPath $TempZip -Force -ErrorAction SilentlyContinue
    Write-Log '=== Trikker install OK ==='
}
catch {
    Write-Log ("ERRO: " + $_.Exception.Message)
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show("Erro ao instalar o Trikker:`r`n`r`n" + $_.Exception.Message + "`r`n`r`nLog: " + $LogFile, "Trikker", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    } catch { }
}
