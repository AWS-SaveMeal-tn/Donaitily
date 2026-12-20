# Vérification du compte AWS — Donatily

## Compte porteur et ordre de bascule (§3.1)

- **Environnement** : AWS Academy Learner Lab (`us-east-1` uniquement)
- **Budget initial par étudiant** : `50,00 USD`
- **Compte porteur principal** : *Aziz Medini*
- **Ordre de bascule en cas d'épuisement du crédit** :
  1. Membre 1 Aziz Medini
  2. Membre 2 Farah Touil
  3. Membre 3 Chayma Bahi
  4. Membre 4 Sabrine Charrada

## Vérification des services autorisés (§3 / §4)

| Service | Statut Learner Lab | Notes |
|---|---|---|
| VPC, Subnets, IGW, NAT GW, NACL, SG | ✅ Vérifié | Région `us-east-1` |
| EC2 (`t2.micro`) + ASG + Launch Template | ✅ Vérifié | `LabInstanceProfile` imposé |
| ALB | ✅ Vérifié | HTTP port 80 |
| RDS PostgreSQL (`db.t3.micro`) | ✅ Vérifié | Single-AZ, `backup_retention_period = 7` |
| S3 | ⚠️ SCP | `s3:GetBucketObjectLockConfiguration` bloqué par SCP → création via `infra/scripts/s3_setup.ps1` |
| SSM Parameter Store & Session Manager | ✅ Vérifié | Secrets `SecureString` + accès shell sans SSH |
| CloudWatch (Logs, Alarmes, Dashboard) | ✅ Vérifié | Journalisation centralisée + 5 alarmes + dashboard |
| Amazon SNS | ✅ Vérifié | Alertes infra (`alerts`) + notifications admin (`app-notifications`) |
