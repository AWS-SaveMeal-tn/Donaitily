#!/usr/bin/env pwsh
# Détruit l'infrastructure Donatily complète
# Usage: .\scripts\destroy.ps1

$ErrorActionPreference = "Stop"
Set-Location "$PSScriptRoot\.."

Write-Host "=== Donatily — Destruction de l'infrastructure ===" -ForegroundColor Red
Write-Host "Cette action est IRRÉVERSIBLE. Toutes les ressources AWS seront supprimées." -ForegroundColor Yellow
$confirm = Read-Host "Tapez 'destroy' pour confirmer"

if ($confirm -ne "destroy") {
    Write-Host "Annulé." -ForegroundColor Green
    exit 0
}

terraform destroy -auto-approve
Write-Host "Infrastructure détruite avec succès." -ForegroundColor Green
