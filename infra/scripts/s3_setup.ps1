#!/usr/bin/env pwsh
# S3 Setup — Learner Lab (hors Terraform : SCP bloque GetBucketObjectLockConfiguration)
# Usage: .\scripts\s3_setup.ps1 -NamePrefix "donatily-dev" -Region "us-east-1"

param(
    [string]$NamePrefix  = "donatily-dev",
    [string]$Region      = "us-east-1"
)

$ErrorActionPreference = "Continue"

# Génération d'un suffixe aléatoire de 8 caractères hexadécimaux
$suffix = -join ((48..57) + (97..102) | Get-Random -Count 8 | ForEach-Object {[char]$_})
$AppBucket    = "$NamePrefix-app-$suffix"
$BackupBucket = "$NamePrefix-backup-$suffix"

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  Donatily — Déploiement des Buckets S3   " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "App bucket    : $AppBucket"
Write-Host "Backup bucket : $BackupBucket"
Write-Host "Région        : $Region"

# ── 1. Création du Bucket Applicatif ───────────────────────────────────────────
Write-Host "`n[1/2] Création du bucket applicatif ($AppBucket)..." -ForegroundColor Yellow
aws s3 mb "s3://$AppBucket" --region $Region

Write-Host "  -> Activation du versioning..."
aws s3api put-bucket-versioning --bucket $AppBucket --versioning-configuration Status=Enabled

Write-Host "  -> Blocage de tout accès public..."
aws s3api put-public-access-block --bucket $AppBucket --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

Write-Host "✅ Bucket applicatif créé et configuré avec succès !" -ForegroundColor Green

# ── 2. Création du Bucket de Sauvegarde ─────────────────────────────────────────
Write-Host "`n[2/2] Création du bucket de sauvegarde ($BackupBucket)..." -ForegroundColor Yellow
aws s3 mb "s3://$BackupBucket" --region $Region

Write-Host "  -> Activation du versioning..."
aws s3api put-bucket-versioning --bucket $BackupBucket --versioning-configuration Status=Enabled

Write-Host "  -> Blocage de tout accès public..."
aws s3api put-public-access-block --bucket $BackupBucket --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

Write-Host "✅ Bucket de sauvegarde créé et configuré avec succès !" -ForegroundColor Green

# ── 3. Mise à jour automatique de terraform.tfvars ─────────────────────────────
$tfvarsPath = Join-Path $PSScriptRoot "..\terraform.tfvars"
if (Test-Path $tfvarsPath) {
    Write-Host "`n[3/3] Mise à jour automatique de terraform.tfvars..." -ForegroundColor Yellow
    $content = Get-Content $tfvarsPath -Raw
    
    if ($content -match 'app_bucket_name\s*=') {
        $content = $content -replace 'app_bucket_name\s*=\s*"[^"]*"', "app_bucket_name        = `"$AppBucket`""
    } else {
        $content += "`napp_bucket_name        = `"$AppBucket`""
    }

    if ($content -match 'backup_bucket_name\s*=') {
        $content = $content -replace 'backup_bucket_name\s*=\s*"[^"]*"', "backup_bucket_name     = `"$BackupBucket`""
    } else {
        $content += "`nbackup_bucket_name     = `"$BackupBucket`""
    }

    Set-Content -Path $tfvarsPath -Value $content.Trim()
    Write-Host "✅ terraform.tfvars mis à jour automatiquement avec les nouveaux buckets !" -ForegroundColor Green
}

Write-Host "`n==========================================" -ForegroundColor Cyan
Write-Host "  Prêt pour terraform apply               " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
