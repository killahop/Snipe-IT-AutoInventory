# 📌 Powershell Snipe-IT Asset Collector

---

### Italiano 🇮🇹

## Descrizione
Questo script PowerShell raccoglie informazioni hardware e software di una macchina Windows (CPU, RAM, MAC, IP, Seriali, ecc.) e le salva in un file CSV. Può anche inviare automaticamente i dati a **Snipe-IT** tramite API, creando o aggiornando gli asset presenti.

---

## Caratteristiche
- Raccolta automatica delle informazioni di sistema:
  - Nome computer, produttore, modello
  - CPU e RAM
  - Sistema operativo
  - MAC e IP address
  - Numero seriale (con fallback se non disponibile)
- Esporta i dati in CSV.
- Controlla e ricrea il CSV se la struttura cambia.
- Integrazione con Snipe-IT:
  - Crea nuovi asset
  - Aggiorna asset esistenti
  - Gestione automatica dei produttori

---

## Requisiti
- Windows PowerShell 5.1 o superiore
- Accesso amministrativo per raccogliere alcune informazioni
- API Key Snipe-IT
- Endpoint Snipe-IT (ad es. `http://192.168.3.240/api/v1`)

---

## Parametri
| Parametro | Default | Descrizione |
|-----------|---------|-------------|
| `OutputCsvPath` | `C:\Temp\snipeit.csv` | Percorso di salvataggio del CSV |
| `SnipeBaseUri` | `http://192.168.3.240/api/v1` | URL base API di Snipe-IT |
| `SnipeApiToken` | `Insert your API Key HERE` | Token API Snipe-IT |
| `ModelId` | `1` | ID modello asset in Snipe-IT |
| `StatusId` | `2` | ID stato asset in Snipe-IT |
| `CategoryId` | `1` | ID categoria asset in Snipe-IT |

---

## Esecuzione
```
powershell -ExecutionPolicy Bypass -File .\Snipe-IT-AutoInventory.ps1
```
- Il CSV verrà salvato e aperto automaticamente.
- Se Snipe-IT è configurato correttamente, i dati saranno inviati automaticamente.

---

## Note
- Se il numero seriale non è presente, viene generato un valore `N/A-NOMEPC`.
- Personalizza i campi custom di Snipe-IT modificando il payload nella funzione `Send-ToSnipeIT`.
- Lo script gestisce automaticamente la creazione del produttore se non esiste.

---

---
## Donazioni

Se vuoi supportare lo sviluppo di Snipe-IT-Autoinventory, puoi fare una donazione tramite PayPal:

[Click qui per donare](https://www.paypal.com/donate/?hosted_button_id=VPSS3AQBPAVAS)

---

### English 🇬🇧

## Description
This PowerShell script collects hardware and software information from a Windows machine (CPU, RAM, MAC, IP, serials, etc.) and exports it to a CSV file. It can also automatically send the data to **Snipe-IT** via API, creating or updating existing assets.

---

## Features
- Automatic system information collection:
  - Computer name, manufacturer, model
  - CPU and RAM
  - Operating system
  - MAC and IP address
  - Serial number (with fallback if unavailable)
- Export data to CSV.
- Recreates CSV if structure changes.
- Snipe-IT integration:
  - Create new assets
  - Update existing assets
  - Automatic manufacturer management

---

## Requirements
- Windows PowerShell 5.1 or higher
- Administrative privileges to collect some information
- Snipe-IT API Key
- Snipe-IT endpoint (e.g., `http://192.168.3.240/api/v1`)

---

## Parameters
| Parameter | Default | Description |
|-----------|---------|-------------|
| `OutputCsvPath` | `C:\Temp\snipeit.csv` | Path to save the CSV |
| `SnipeBaseUri` | `http://192.168.3.240/api/v1` | Snipe-IT API base URL |
| `SnipeApiToken` | `Insert your API Key HERE` | Snipe-IT API token |
| `ModelId` | `1` | Asset model ID in Snipe-IT |
| `StatusId` | `2` | Asset status ID in Snipe-IT |
| `CategoryId` | `1` | Asset category ID in Snipe-IT |

---

## Usage
```
powershell -ExecutionPolicy Bypass -File .\Snipe-IT-AutoInventory.ps1
```
- The CSV file will be saved and opened automatically.
- If Snipe-IT is correctly configured, data will be sent automatically.

---

## Notes
- If the serial number is missing, a value like `N/A-PCNAME` will be generated.
- Customize Snipe-IT custom fields by editing the payload in `Send-ToSnipeIT`.
- The script automatically handles manufacturer creation if it does not exist.

## Donations

If you want to support the development of Snipe-IT-Autoinventory, you can make a donation via PayPal:

[Click here to donate](https://www.paypal.com/donate/?hosted_button_id=VPSS3AQBPAVAS)

---

