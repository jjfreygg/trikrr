# ============================================================================
#  Windows - Debloat + Otimizacao para Jogos (Bad USB / Flipper Zero)
#  by gh0stz
#
#  O que faz:
#   1) Desativa telemetria / coleta de dados / anuncios
#   2) Remove apps de "bloatware" pre-instalados
#   3) Desativa servicos e tarefas agendadas inuteis
#   4) Aplica ajustes de desempenho para jogos (plano de energia, Game Mode,
#      desliga Game DVR/gravacao em segundo plano, HAGS, mouse sem aceleracao,
#      efeitos visuais minimos, Nagle off, etc.)
#   5) Limpa sugestoes/anuncios do Windows e limpa cache temporario
#
#  Log: %LOCALAPPDATA%\Trikker\Windows_Gaming_Debloat.log
#  Obs.: NAO desativa o Windows Defender nem o Windows Update.
#        Recomendado reiniciar o Windows depois.
# ============================================================================
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$LogDir = Join-Path $env:LOCALAPPDATA 'Trikker'
try { if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null } } catch { }
$LogFile = Join-Path $LogDir 'Windows_Gaming_Debloat.log'

function Write-Log([string]$msg) {
    try {
        Add-Content -LiteralPath $LogFile -Value ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' ' + $msg) -Encoding UTF8
    } catch { }
}

function RegAdd([string]$key, [string]$name, [string]$type, [string]$value) {
    try {
        & reg.exe add $key /v $name /t $type /d $value /f 2>$null | Out-Null
    } catch { }
    Write-Log "REG $key\$name = $value ($type)"
}

function Disable-Svc([string]$name) {
    try {
        Stop-Service -Name $name -Force -ErrorAction SilentlyContinue
        Set-Service -Name $name -StartupType Disabled -ErrorAction SilentlyContinue
        Write-Log "SVC $name = Disabled"
    } catch { Write-Log "SVC $name ERR $($_.Exception.Message)" }
}

try {
    # Banner com a arte "Gh0stz" (Base64 UTF-8 para manter o arquivo em ASCII puro)
    try {
        $ArtBase64 = 'ICDiloTilojilojilojiloggIOKWiOKWiOKWkSDilojiloggIOKWkuKWiOKWiOKWiOKWiOKWiCAgICDilojilojilojilojilojilogg4paE4paE4paE4paI4paI4paI4paI4paI4paT4paS4paI4paI4paI4paI4paI4paI4paI4paSCiDilojilojilpIg4paA4paI4paS4paT4paI4paI4paRIOKWiOKWiOKWkuKWkuKWiOKWiOKWkiAg4paI4paI4paS4paS4paI4paIICAgIOKWkiDilpMgIOKWiOKWiOKWkiDilpPilpLilpIg4paSIOKWkiDiloTiloDilpEK4paS4paI4paI4paR4paE4paE4paE4paR4paS4paI4paI4paA4paA4paI4paI4paR4paS4paI4paI4paRICDilojilojilpLilpEg4paT4paI4paI4paEICAg4paSIOKWk+KWiOKWiOKWkSDilpLilpHilpEg4paSIOKWhOKWgOKWkuKWkSAK4paR4paT4paIICDilojilojilpPilpHilpPilogg4paR4paI4paIIOKWkuKWiOKWiCAgIOKWiOKWiOKWkSAg4paSICAg4paI4paI4paS4paRIOKWk+KWiOKWiOKWkyDilpEgICDiloTiloDilpIgICDilpEK4paR4paS4paT4paI4paI4paI4paA4paS4paR4paT4paI4paS4paR4paI4paI4paT4paRIOKWiOKWiOKWiOKWiOKWk+KWkuKWkeKWkuKWiOKWiOKWiOKWiOKWiOKWiOKWkuKWkiAg4paS4paI4paI4paSIOKWkSDilpLilojilojilojilojilojilojilojilpIKIOKWkeKWkiAgIOKWkiAg4paSIOKWkeKWkeKWkuKWkeKWkuKWkSDilpLilpHilpLilpHilpLilpEg4paSIOKWkuKWk+KWkiDilpIg4paRICDilpIg4paR4paRICAg4paR4paS4paSIOKWk+KWkeKWkuKWkeKWkgogIOKWkSAgIOKWkSAg4paSIOKWkeKWkuKWkSDilpEgIOKWkSDilpIg4paS4paRIOKWkSDilpHilpIgIOKWkSDilpEgICAg4paRICAgIOKWkeKWkeKWkiDilpIg4paRIOKWkgrilpEg4paRICAg4paRICDilpEgIOKWkeKWkSDilpHilpEg4paRIOKWkSDilpIgIOKWkSAg4paRICDilpEgICAg4paRICAgICAg4paRIOKWkSDilpEg4paRIOKWkQogICAgICDilpEgIOKWkSAg4paRICDilpEgICAg4paRIOKWkSAgICAgICAg4paRICAgICAgICAgICAgIOKWkSDilpEgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICDilpEg'
        $ArtText = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($ArtBase64))
        Write-Host ''
        Write-Host $ArtText -ForegroundColor Cyan
        Write-Host '   by gh0stz' -ForegroundColor Gray
        Write-Host ''
    } catch { }

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    Write-Log "=== Windows Gaming Debloat start (admin=$isAdmin) ==="
    if (-not $isAdmin) { throw 'Este script precisa ser executado como Administrador.' }

    # ------------------------------------------------------------------
    # 1) Telemetria / privacidade / anuncios
    # ------------------------------------------------------------------
    Write-Host '[1/6] Desativando telemetria e anuncios...' -ForegroundColor Yellow
    RegAdd 'HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 'REG_DWORD' '0'
    RegAdd 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' 'AllowTelemetry' 'REG_DWORD' '0'
    RegAdd 'HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'DoNotShowFeedbackNotifications' 'REG_DWORD' '1'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SystemPaneSuggestionsEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SilentInstalledAppsEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'PreInstalledAppsEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'OemPreInstalledAppsEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'ContentDeliveryAllowed' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContentEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-338388Enabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-338389Enabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-353698Enabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'RotatingLockScreenOverlayEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' 'REG_DWORD' '1'
    RegAdd 'HKLM\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableActivityFeed' 'REG_DWORD' '0'
    RegAdd 'HKLM\SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 'REG_DWORD' '0'
    RegAdd 'HKLM\SOFTWARE\Policies\Microsoft\Windows\System' 'UploadUserActivities' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Search' 'CortanaConsent' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 'REG_DWORD' '0'

    # ------------------------------------------------------------------
    # 2) Remover bloatware (apps pre-instalados da Store)
    # ------------------------------------------------------------------
    Write-Host '[2/6] Removendo bloatware...' -ForegroundColor Yellow
    $Bloat = @(
        'Microsoft.3DBuilder',
        'Microsoft.BingNews',
        'Microsoft.BingWeather',
        'Microsoft.GetHelp',
        'Microsoft.Getstarted',
        'Microsoft.MicrosoftOfficeHub',
        'Microsoft.MicrosoftSolitaireCollection',
        'Microsoft.MixedReality.Portal',
        'Microsoft.People',
        'Microsoft.SkypeApp',
        'Microsoft.WindowsAlarms',
        'Microsoft.WindowsFeedbackHub',
        'Microsoft.WindowsMaps',
        'Microsoft.YourPhone',
        'Microsoft.ZuneMusic',
        'Microsoft.ZuneVideo',
        'Microsoft.XboxApp',
        'Microsoft.XboxGamingOverlay',
        'Microsoft.XboxGameOverlay',
        'Microsoft.XboxSpeechToTextOverlay',
        'Microsoft.549981C3F5F10',
        'Microsoft.Wallet',
        'Microsoft.OneConnect',
        'Microsoft.Print3D',
        'Microsoft.Clipchamp',
        'MSTeams',
        'MicrosoftTeams',
        'SpotifyAB.SpotifyMusic',
        'Disney.37853FC22B2CE',
        '5319275A.WhatsAppDesktop'
    )
    $removed = 0
    foreach ($a in $Bloat) {
        $pkgs = Get-AppxPackage -Name $a -ErrorAction SilentlyContinue
        foreach ($pkg in $pkgs) {
            try {
                Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction SilentlyContinue
                Write-Log "APPX removido: $($pkg.PackageFullName)"
                $removed++
            } catch { Write-Log "APPX ERR $a : $($_.Exception.Message)" }
        }
    }
    try {
        $prov = Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $Bloat -contains $_.DisplayName }
        foreach ($p in $prov) {
            try {
                Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction SilentlyContinue | Out-Null
                Write-Log "APPX provisionado removido: $($p.DisplayName)"
            } catch { }
        }
    } catch { }
    Write-Log "APPX removidos: $removed"

    # ------------------------------------------------------------------
    # 3) Servicos e tarefas agendadas
    # ------------------------------------------------------------------
    Write-Host '[3/6] Desativando servicos e tarefas inuteis...' -ForegroundColor Yellow
    Disable-Svc 'DiagTrack'
    Disable-Svc 'dmwappushservice'
    Disable-Svc 'MapsBroker'
    Disable-Svc 'RetailDemo'
    Disable-Svc 'PcaSvc'
    Disable-Svc 'WMPNetworkSvc'
    Disable-Svc 'WerSvc'
    Disable-Svc 'Fax'

    $Tasks = @(
        '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser',
        '\Microsoft\Windows\Application Experience\ProgramDataUpdater',
        '\Microsoft\Windows\Application Experience\StartupAppTask',
        '\Microsoft\Windows\Application Experience\PcaPatchDbTask',
        '\Microsoft\Windows\Autochk\Proxy',
        '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator',
        '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip',
        '\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask',
        '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
        '\Microsoft\Windows\Feedback\Siuf\DmClient',
        '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload',
        '\Microsoft\Windows\Maintenance\WinSAT'
    )
    foreach ($t in $Tasks) {
        try { & schtasks.exe /change /tn $t /disable 2>$null | Out-Null; Write-Log "TASK desativada: $t" } catch { }
    }

    # ------------------------------------------------------------------
    # 4) Desempenho para jogos
    # ------------------------------------------------------------------
    Write-Host '[4/6] Aplicando ajustes de desempenho para jogos...' -ForegroundColor Yellow
    # Plano de energia Ultimate Performance (fallback: Alto desempenho)
    & powercfg.exe -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 2>$null | Out-Null
    & powercfg.exe -setactive e9a42b02-d5df-448d-aa00-03f14749eb61 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        & powercfg.exe -setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
        Write-Log 'POWERCFG: plano Alto desempenho ativado'
    } else {
        Write-Log 'POWERCFG: plano Ultimate Performance ativado'
    }

    # Game Mode ligado, Game DVR / gravacao em segundo plano desligados
    RegAdd 'HKCU\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 'REG_DWORD' '1'
    RegAdd 'HKCU\Software\Microsoft\GameBar' 'AllowAutoGameMode' 'REG_DWORD' '1'
    RegAdd 'HKCU\Software\Microsoft\GameBar' 'ShowStartupPanel' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 'REG_DWORD' '0'
    RegAdd 'HKCU\System\GameConfigStore' 'GameDVR_Enabled' 'REG_DWORD' '0'
    RegAdd 'HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 'REG_DWORD' '0'

    # Desativa otimizacoes de tela cheia (menos latencia em jogos)
    RegAdd 'HKCU\System\GameConfigStore' 'GameDVR_FSEBehaviorMode' 'REG_DWORD' '2'
    RegAdd 'HKCU\System\GameConfigStore' 'GameDVR_HonorUserFSEBehaviorMode' 'REG_DWORD' '1'
    RegAdd 'HKCU\System\GameConfigStore' 'GameDVR_DXGIHonorFSEWindowsCompatible' 'REG_DWORD' '1'

    # Agendamento de GPU acelerado por hardware (HAGS) - requer reiniciar
    RegAdd 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 'REG_DWORD' '2'

    # Aceleracao do mouse desligada (precisao do ponteiro)
    RegAdd 'HKCU\Control Panel\Mouse' 'MouseSpeed' 'REG_SZ' '0'
    RegAdd 'HKCU\Control Panel\Mouse' 'MouseThreshold1' 'REG_SZ' '0'
    RegAdd 'HKCU\Control Panel\Mouse' 'MouseThreshold2' 'REG_SZ' '0'

    # Efeitos visuais no minimo
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 'REG_DWORD' '2'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 'REG_DWORD' '0'
    RegAdd 'HKCU\Control Panel\Desktop' 'MenuShowDelay' 'REG_SZ' '0'
    RegAdd 'HKCU\Control Panel\Desktop' 'DragFullWindows' 'REG_SZ' '0'

    # Menos latencia de rede (desativa algoritmo de Nagle em todas as interfaces)
    try {
        Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' | ForEach-Object {
            Set-ItemProperty -Path $_.PSPath -Name 'TcpAckFrequency' -Value 1 -Type DWord -Force
            Set-ItemProperty -Path $_.PSPath -Name 'TCPNoDelay' -Value 1 -Type DWord -Force
            Set-ItemProperty -Path $_.PSPath -Name 'TcpDelAckTicks' -Value 0 -Type DWord -Force
        }
        Write-Log 'NET Nagle desativado nas interfaces'
    } catch { }

    # Otimizacoes de entrega (Delivery Optimization)
    RegAdd 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config' 'DODownloadMode' 'REG_DWORD' '0'

    # ------------------------------------------------------------------
    # 5) Interface: menos distracoes
    # ------------------------------------------------------------------
    Write-Host '[5/6] Limpando sugestoes e distracoes da interface...' -ForegroundColor Yellow
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowSyncProviderNotifications' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_IrisRecommendations' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_TrackDocs' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarDa' 'REG_DWORD' '0'
    RegAdd 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec' 'REG_DWORD' '0'

    # ------------------------------------------------------------------
    # 6) Limpeza e finalizacao
    # ------------------------------------------------------------------
    Write-Host '[6/6] Limpando arquivos temporarios...' -ForegroundColor Yellow
    try {
        Get-ChildItem -Path $env:TEMP -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        Get-ChildItem -Path "$env:WINDIR\Temp" -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        Write-Log 'TEMP limpo'
    } catch { }

    ipconfig.exe /flushdns 2>$null | Out-Null

    Write-Log '=== Windows Gaming Debloat OK ==='
    Write-Host ''
    Write-Host 'Otimizacao concluida! Reinicie o computador para aplicar tudo.' -ForegroundColor Green
    Write-Host "Log: $LogFile" -ForegroundColor Gray

    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show("Otimizacao para jogos concluida!`r`n`r`nReinicie o computador para aplicar todas as alteracoes.`r`n`r`nLog: $LogFile", "Windows Gaming Debloat - by gh0stz", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
    } catch { }
}
catch {
    Write-Log ("ERRO: " + $_.Exception.Message)
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show("Erro ao aplicar as otimizacoes:`r`n`r`n" + $_.Exception.Message + "`r`n`r`nLog: $LogFile", "Windows Gaming Debloat - by gh0stz", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    } catch { }
}
