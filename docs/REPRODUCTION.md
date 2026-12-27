# Reproduire les démonstrations

> À compléter par l'équipe. Teste ce document dans un dossier neuf avant de rendre.

## Versions utilisées
| Outil | Version |
|---|---|
| Foundry (`forge --version`) | |
| Solidity | 0.8.28 (fixée dans `foundry.toml`) |
| OpenZeppelin Contracts | 5.6.1 |
| forge-std | 1.18.0 |
| Slither (`slither --version`) | |
| Système | |

## Installation
```powershell
git clone <adresse du dépôt>
```
Puis, dans le dossier du projet :
```powershell
git clone --depth 1 --branch v1.18.0 https://github.com/foundry-rs/forge-std lib/forge-std
```
```powershell
git clone --depth 1 --branch v5.6.1 https://github.com/OpenZeppelin/openzeppelin-contracts lib/openzeppelin-contracts
```
```powershell
forge build
```

## Tests
| Démonstration | Commande | Résultat attendu |
|---|---|---|
| Tout | `forge test` | |
| Réentrance | `forge test --match-contract ReentrancyTest` | 3 tests passés |
| Contrôle d'accès | `forge test --match-contract "AccessControlTest\|ExtraB1"` | |
| `tx.origin` | `forge test --match-contract TxOriginTest` | |
| Rejeu de signature | `forge test --match-contract "SignatureReplayTest\|ExtraB2"` | |
| Front-running | `forge test --match-contract "FrontRunningTest\|ExtraA2"` | |
| Déni de service | `forge test --match-contract "DenialOfServiceTest\|ExtraA1"` | |
| Fuzzing et invariant | `forge test --match-contract "FuzzTest\|VaultInvariantTest"` | |

> Si tu lis ce fichier en texte brut, écris `|` à la place de `\|`.

## Déploiement local
1. `anvil` dans un premier terminal.
2. Un script par partie : `script/Deploy.s.sol` (réentrance), `DeployA1`, `DeployA2`, `DeployB1` et `DeployB2`. Les commandes de démonstration sont dans [les consignes](consignes/).

## Audit
Résultats dans `audit/`, deux fichiers par partie (avant et après). Les commandes sont dans l'étape 4 de chaque [consigne](consignes/).
