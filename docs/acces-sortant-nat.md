# §5.3 — Accès sortant : NAT Gateway zonal

Les instances frontend dans les sous-réseaux **publics** et les instances backend dans des sous-réseaux **privés**. Le frontend reçoit le trafic applicatif via l'ALB. Le backend a besoin d'un accès sortant pour l'installation et les services externes, sans être directement accessible depuis Internet.

## Options considérées

| Solution | Disponibilité | Coût lab | Complexité | Décision |
|---|---|---|---|---|
| Accès public direct du backend | Simple | Faible | Faible | Rejeté : backend privé |
| NAT instance (EC2) | AZ unique, SPOF, à patcher | Instance + EIP | Haute | Non utilisé |
| NAT Gateway zonal (1 seul pour 2 AZ) | Sortie Internet centralisée, résilience limitée (SPOF)| 1 NAT + 1 EIP | Faible | **Configuré** |
| NAT Gateway zonal unique | Sortie backend partagée, SPOF et trafic inter-AZ possible | 1 NAT + 1 EIP | Faible | Non configuré |

## Configuration déployée

Le code déploie une seule NAT Gateway **zonal** :

- elle est placée dans `aws_subnet.public[0]` avec une EIP dédiée ;
- une seule table de routage privée partagée associe les sous-réseaux backend de toutes les AZ et envoie leur route `0.0.0.0/0` vers cette NAT Gateway ;
- les sous-réseaux frontend utilisent la route publique via l'Internet Gateway, pas la NAT Gateway ;
- les sous-réseaux DB n'ont pas de route par défaut vers Internet ;
- le trafic S3 du backend peut utiliser le S3 Gateway Endpoint associé à la table de routage privée.

Ce n'est pas une NAT régionale ni une configuration hautement disponible entre AZ : la sortie du backend dépend de la NAT Gateway de l'AZ-a. Si elle devient indisponible, la connectivité sortante du backend est affectée. Les accès ALB → frontend → backend → RDS sont des flux internes définis par les groupes de sécurité et ne passent pas par la NAT.
