# ================================================================
# PowerShell: Esporta informazioni hardware e le invia a Snipe-IT
# ================================================================
# Autore: Francesco Cervasio (Play Nation)
# Email: info@playnation.it
# Anno: 2025
# Versione: 1.1.0
#
# Licenza: GNU General Public License v3.0 (GPLv3)
# Questo programma è software libero: puoi redistribuirlo e/o modificarlo
# secondo i termini della GNU GPL pubblicata dalla Free Software Foundation,
# versione 3 o successive.
#
# Questo programma è distribuito nella speranza che sia utile,
# ma SENZA ALCUNA GARANZIA; senza neppure la garanzia implicita
# di COMMERCIABILITA' o di IDONEITA' PER UNO SCOPO PARTICOLARE.
# Vedi la licenza GNU GPL per maggiori dettagli:
# https://www.gnu.org/licenses/gpl-3.0.html
# ================================================================

# esecuzione 
# powershell -ExecutionPolicy Bypass -File .\Snipe-IT-AutoInventory.ps1


param(
    [string]$OutputCsvPath = "C:\Temp\snipeit.csv",
    [string]$SnipeBaseUri = "http://192.168.3.240/api/v1",
    [string]$SnipeApiToken = "Insert you API Key HERE",
    [int]$ModelId = 1,
    [int]$StatusId = 2,
    [int]$CategoryId = 1
)

# Funzione helper
function Get-WmiSingle($class, $prop) {
    try {
        (Get-CimInstance -ClassName $class -ErrorAction Stop).$prop
    }
    catch {
        $null
    }
}

# Raccolta dati hardware/software
$computer = Get-CimInstance -ClassName Win32_ComputerSystem
$bios     = Get-CimInstance -ClassName Win32_BIOS
$os       = Get-CimInstance -ClassName Win32_OperatingSystem
$cpu      = (Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1)
$memGB    = [math]::Round((($computer.TotalPhysicalMemory) / 1GB), 2)
$mac      = (Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | Select-Object -First 1 -ExpandProperty MacAddress)
$ip       = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.PrefixOrigin -ne "WellKnown" } | Select-Object -First 1 -ExpandProperty IPAddress)

# Gestione seriale con fallback
$serialNumber = if ($bios.SerialNumber -and $bios.SerialNumber -ne "") { 
    $bios.SerialNumber 
}
else { 
    "N/A-$env:COMPUTERNAME" 
}

# Costruisci record per CSV
$record = @{
    "Etichetta Bene" = $env:COMPUTERNAME
    "Nome Bene"      = $env:COMPUTERNAME
    "Produttore"     = $computer.Manufacturer
    "Categoria"      = "Computer"
    "Modello"        = $computer.Model
    "Modello Num."   = $cpu.Name
    "Seriale"        = $serialNumber
    "RAM (GB)"       = $memGB
    "Sistema Op."    = $os.Caption
    "MAC Address"    = $mac
    "IP Address"     = $ip
}

# Converti in PSCustomObject per esportare in CSV
$recordObj = [PSCustomObject]$record

# Salva CSV
if (-not (Test-Path (Split-Path $OutputCsvPath))) {
    New-Item -ItemType Directory -Path (Split-Path $OutputCsvPath) -Force | Out-Null
}

# Gestione CSV: se esiste e ha colonne diverse, ricrealo
if (Test-Path $OutputCsvPath) {
    try {
        $existingCsv = Import-Csv -Path $OutputCsvPath -ErrorAction Stop
        $existingColumns = $existingCsv[0].PSObject.Properties.Name
        $newColumns = $recordObj.PSObject.Properties.Name
        
        # Confronta le colonne
        $columnsDiffer = ($existingColumns.Count -ne $newColumns.Count) -or 
                         (Compare-Object $existingColumns $newColumns)
        
        if ($columnsDiffer) {
            Write-Host "[AVVISO] Struttura CSV cambiata. Ricreo il file..." -ForegroundColor Yellow
            $recordObj | Export-Csv -Path $OutputCsvPath -NoTypeInformation -Encoding UTF8 -Force
        }
        else {
            $recordObj | Export-Csv -Path $OutputCsvPath -NoTypeInformation -Encoding UTF8 -Append -Force
        }
    }
    catch {
        # Se il file è vuoto o corrotto, ricrealo
        $recordObj | Export-Csv -Path $OutputCsvPath -NoTypeInformation -Encoding UTF8 -Force
    }
}
else {
    $recordObj | Export-Csv -Path $OutputCsvPath -NoTypeInformation -Encoding UTF8
}
Write-Host "[OK] Dati salvati in $OutputCsvPath" -ForegroundColor Green

# Funzione per cercare o creare un produttore
function Get-OrCreateManufacturer {
    param(
        [string]$BaseUri,
        [string]$ApiToken,
        [string]$ManufacturerName
    )
    
    $headers = @{
        "Authorization" = "Bearer $ApiToken"
        "Accept" = "application/json"
        "Content-Type" = "application/json"
    }
    
    # Cerca il produttore esistente
    try {
        $searchUrl = "$BaseUri/manufacturers?search=$ManufacturerName"
        $result = Invoke-RestMethod -Uri $searchUrl -Method Get -Headers $headers -ErrorAction Stop
        
        if ($result.total -gt 0) {
            Write-Host "  -> Produttore trovato: $ManufacturerName (ID: $($result.rows[0].id))" -ForegroundColor Cyan
            return $result.rows[0].id
        }
    }
    catch {
        Write-Warning "Errore nella ricerca del produttore: $_"
    }
    
    # Se non trovato, crealo
    try {
        $createUrl = "$BaseUri/manufacturers"
        $payload = @{ name = $ManufacturerName } | ConvertTo-Json
        $newManuf = Invoke-RestMethod -Uri $createUrl -Method Post -Headers $headers -Body $payload -ErrorAction Stop
        Write-Host "  -> Produttore creato: $ManufacturerName (ID: $($newManuf.payload.id))" -ForegroundColor Yellow
        return $newManuf.payload.id
    }
    catch {
        Write-Warning "Errore nella creazione del produttore: $_"
        return $null
    }
}

# Invio automatico a Snipe-IT
function Send-ToSnipeIT {
    param(
        [Parameter(Mandatory=$true)][string]$BaseUri,
        [Parameter(Mandatory=$true)][string]$ApiToken,
        [Parameter(Mandatory=$true)][PSCustomObject]$Data,
        [Parameter(Mandatory=$true)][int]$ModelId,
        [Parameter(Mandatory=$true)][int]$StatusId
    )

    # Ottieni o crea il produttore
    $manufacturerId = Get-OrCreateManufacturer -BaseUri $BaseUri -ApiToken $ApiToken -ManufacturerName $Data.Produttore
    
    if (-not $manufacturerId) {
        Write-Error "Impossibile ottenere/creare il produttore. Operazione annullata."
        return
    }

    # Costruisci il payload con custom fields
    $payload = @{
        asset_tag = $Data."Etichetta Bene"
        status_id = $StatusId
        model_id = $ModelId
        name = $Data."Nome Bene"
    }
    
    # Aggiungi il seriale solo se presente e valido
    if ($Data.Seriale -and $Data.Seriale -ne "" -and $Data.Seriale -notlike "N/A-*") {
        $payload["serial"] = $Data.Seriale
    }
    
    # Custom fields (opzionali - dipendono dalla configurazione di Snipe-IT)
    # $payload["_snipeit_ram_gb"] = $Data."RAM (GB)"
    # $payload["_snipeit_mac_address"] = $Data."MAC Address"
    # $payload["_snipeit_ip_address"] = $Data."IP Address"

    $jsonPayload = $payload | ConvertTo-Json -Depth 3

    $headers = @{
        "Authorization" = "Bearer $ApiToken"
        "Accept" = "application/json"
        "Content-Type" = "application/json"
    }

    $url = "$BaseUri/hardware"
    
    # Prima verifica se l'asset esiste già
    try {
        $searchUrl = "$BaseUri/hardware?search=$($Data.'Etichetta Bene')"
        $existingAsset = Invoke-RestMethod -Uri $searchUrl -Method Get -Headers $headers -ErrorAction Stop
        
        if ($existingAsset.total -gt 0) {
            Write-Host "[AVVISO] Asset con tag '$($Data.'Etichetta Bene')' gia' esistente (ID: $($existingAsset.rows[0].id))" -ForegroundColor Yellow
            Write-Host "  Aggiorno l'asset esistente..." -ForegroundColor Cyan
            
            # Aggiorna invece di creare
            $updateUrl = "$BaseUri/hardware/$($existingAsset.rows[0].id)"
            $resp = Invoke-RestMethod -Uri $updateUrl -Method Put -Headers $headers -Body $jsonPayload -ErrorAction Stop
            Write-Host "[OK] Asset aggiornato con successo!" -ForegroundColor Green
            Write-Host "  ID: $($resp.payload.id)" -ForegroundColor White
            Write-Host "  Nome: $($resp.payload.name)" -ForegroundColor White
            Write-Host "  Tag: $($resp.payload.asset_tag)" -ForegroundColor White
            return
        }
    }
    catch {
        # Se la ricerca fallisce, procedi con la creazione
        Write-Host "  Ricerca asset fallita, procedo con creazione..." -ForegroundColor Gray
    }
    
    # Crea nuovo asset
    try {
        Write-Host "`nInvio asset a Snipe-IT..." -ForegroundColor Cyan
        $resp = Invoke-RestMethod -Uri $url -Method Post -Headers $headers -Body $jsonPayload -ErrorAction Stop
        Write-Host "[OK] Asset creato con successo!" -ForegroundColor Green
        Write-Host "  ID: $($resp.payload.id)" -ForegroundColor White
        Write-Host "  Nome: $($resp.payload.name)" -ForegroundColor White
        Write-Host "  Tag: $($resp.payload.asset_tag)" -ForegroundColor White
    }
    catch {
        Write-Host "[ERRORE] Errore nell'invio a Snipe-IT:" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        
        # Mostra dettagli aggiuntivi se disponibili
        if ($_.ErrorDetails.Message) {
            try {
                $errorDetails = $_.ErrorDetails.Message | ConvertFrom-Json
                Write-Host "`nDettagli errore:" -ForegroundColor Yellow
                Write-Host ($errorDetails | ConvertTo-Json -Depth 5) -ForegroundColor Yellow
            }
            catch {
                Write-Host $_.ErrorDetails.Message -ForegroundColor Yellow
            }
        }
    }
}

# Esegui invio a Snipe-IT
if ($SnipeApiToken -and $SnipeBaseUri) {
    Write-Host "`n--- INVIO A SNIPE-IT ---" -ForegroundColor Magenta
    Send-ToSnipeIT -BaseUri $SnipeBaseUri -ApiToken $SnipeApiToken -Data $recordObj -ModelId $ModelId -StatusId $StatusId
}
else {
    Write-Warning "Token API o Base URI mancanti. Invio a Snipe-IT saltato."
}

# Apri cartella del CSV
Start-Process (Split-Path $OutputCsvPath)
Write-Host "`n[OK] Operazione completata." -ForegroundColor Green
