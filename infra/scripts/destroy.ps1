# Detruit l'infrastructure Donatily complete
# Usage: .\scripts\destroy.ps1

$ErrorActionPreference = "Stop"
Set-Location "$PSScriptRoot\.."

Write-Host "=== Donatily - Destruction de l'infrastructure ===" -ForegroundColor Red
Write-Host "Cette action est IRREVERSIBLE. Toutes les ressources AWS seront supprimees." -ForegroundColor Yellow
$confirm = Read-Host "Tapez destroy pour confirmer"

if ($confirm -ne "destroy") {
    Write-Host "Annule." -ForegroundColor Green
    exit 0
}

terraform destroy -refresh=false -auto-approve
Write-Host "Infrastructure detruite avec succes." -ForegroundColor Green
