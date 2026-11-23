#!/usr/bin/env pwsh
# S3 Setup — Learner Lab (hors Terraform : SCP bloque GetBucketObjectLockConfiguration)
# Usage: .\scripts\s3_setup.ps1 -NamePrefix "donatily-dev" -Region "us-east-1"

param(
    [string]$NamePrefix  = "donatily-dev",
    [string]$Region      = "us-east-1"
)

$ErrorActionPreference = "Stop"
$suffix = -join ((48..57) + (97..102) | Get-Random -Count 8 | ForEach-Object {[char]$_})
$AppBucket    = "$NamePrefix-app-$suffix"
$BackupBucket = "$NamePrefix-backup-$suffix"

Write-Host "=== Donatily — Création des buckets S3 ===" -ForegroundColor Cyan
Write-Host "App bucket    : $AppBucket"
Write-Host "Backup bucket : $BackupBucket"

# ── Bucket app ────────────────────────────────────────────────────────────────
Write-Host "`nCréation du bucket app..." -ForegroundColor Yellow
aws s3api create-bucket --bucket $AppBucket --region $Region

aws s3api put-bucket-versioning --bucket $AppBucket --versioning-configuration Status=Enabled

$encConfig = '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-bucket-encryption --bucket $AppBucket --server-side-encryption-configuration $encConfig

aws s3api put-public-access-block --bucket $AppBucket --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

$tags = @{
    TagSet = @(
        @{ Key = "Name"; Value = $AppBucket },
        @{ Key = "Project"; Value = "donatily" },
        @{ Key = "ManagedBy"; Value = "cli" }
    )
} | ConvertTo-Json -Compress

aws s3api put-bucket-tagging --bucket $AppBucket --tagging $tags

Write-Host "✅ Bucket app créé : $AppBucket" -ForegroundColor Green

# ── Bucket backup ─────────────────────────────────────────────────────────────
Write-Host "`nCréation du bucket backup..." -ForegroundColor Yellow
aws s3api create-bucket --bucket $BackupBucket --region $Region

aws s3api put-bucket-versioning --bucket $BackupBucket --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption --bucket $BackupBucket --server-side-encryption-configuration $encConfig

aws s3api put-public-access-block --bucket $BackupBucket --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

$lifecycle = @{
    Rules = @(
        @{
            ID = "expire-old-backups"
            Status = "Enabled"
            Filter = @{}
            Expiration = @{ Days = 90 }
        }
    )
} | ConvertTo-Json -Compress -Depth 5

aws s3api put-bucket-lifecycle-configuration --bucket $BackupBucket --lifecycle-configuration $lifecycle

$backupTags = @{
    TagSet = @(
        @{ Key = "Name"; Value = $BackupBucket },
        @{ Key = "Project"; Value = "donatily" },
        @{ Key = "ManagedBy"; Value = "cli" }
    )
} | ConvertTo-Json -Compress

aws s3api put-bucket-tagging --bucket $BackupBucket --tagging $backupTags

Write-Host "✅ Bucket backup créé : $BackupBucket" -ForegroundColor Green

# ── Résumé ────────────────────────────────────────────────────────────────────
Write-Host "`n=== Résumé ===" -ForegroundColor Cyan
Write-Host "Ajouter dans terraform.tfvars :"
Write-Host "  app_bucket_name    = `"$AppBucket`""
Write-Host "  backup_bucket_name = `"$BackupBucket`""
