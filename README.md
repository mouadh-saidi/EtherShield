# EtherShield

Laboratoire local de sécurité Ethereum. **Contrats volontairement vulnérables : ne jamais les déployer sur un réseau public.**

**Nouveau dans l'équipe ?** Lis [CONTRIBUER.md](CONTRIBUER.md), puis la consigne de ta partie.

| Partie | N° | Faille | Vulnérable | Attaque | Corrigé | Test |
|---|---|---|---|---|---|---|
| Base | 1 | Réentrance ✅ | `VaultVulnerable` | `AttaqueReentrance` | `VaultFixed` | `1_Reentrancy` |
| [B1](docs/consignes/B1.md) | 2 | Contrôle d'accès | `TokenVulnerable` | dans le test | `TokenFixed` | `2_AccessControl` |
| [B1](docs/consignes/B1.md) | 3 | `tx.origin` | `WalletVulnerable` | `PiegeTxOrigin` | `WalletFixed` | `3_TxOrigin` |
| [B2](docs/consignes/B2.md) | 4 | Rejeu de signature | `ChequeVulnerable` | dans le test | `ChequeFixed` | `4_SignatureReplay` |
| [A2](docs/consignes/A2.md) | 5 | Front-running | `EnigmeVulnerable` | dans le test | `EnigmeFixed` | `5_FrontRunning` |
| [A1](docs/consignes/A1.md) | 6 | Déni de service | `EnchereVulnerable` | `BloqueurEnchere` | `EnchereFixed` | `6_DenialOfService` |
| Base | 7 | Fuzzing et invariant ✅ | | | | `7_FuzzInvariant` |

Chaque partie a aussi un script `script/Deploy…` et un fichier de tests supplémentaires `test/…_Extra`.

**État de la base** : 30 tests, dont 7 réussis, 16 échoués et 7 ignorés. C'est normal : ils deviennent verts quand les `TODO` sont complétés.

**Documents** : [plan de l'équipe (PDF)](docs/PLAN_EQUIPE.pdf) · [guide pas à pas](docs/GUIDE.md) · [reproduction](docs/REPRODUCTION.md) · [rapport d'audit](docs/RAPPORT_AUDIT.md)
