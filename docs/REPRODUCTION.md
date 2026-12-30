# Reproduire les démonstrations

> Installation testée le 29 décembre 2026 dans un dossier neuf, sous Windows 11, au commit `668caf4`. Tests, déploiements et démonstrations refaits le 30 décembre 2026 dans un nouveau clone, sous Windows 10, au commit `88d2861` (nouvelle partie A1).

## Versions utilisées
| Outil | Version |
|---|---|
| Foundry (`forge --version`) | 1.11.0 |
| Solidity | 0.8.28 (fixée dans `foundry.toml`) |
| OpenZeppelin Contracts | 5.6.1 |
| forge-std | 1.18.0 |
| Slither (`slither --version`) | 0.11.6, avec Python 3.12 |
| Système | Windows 10 et 11 |

## Installation
```powershell
git clone https://github.com/mouadh-saidi/EtherShield.git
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
| Tout | `forge test` | 37 tests passés, 0 échec, 0 ignoré |
| Réentrance | `forge test --match-contract ReentrancyTest` | 3 tests passés |
| Contrôle d'accès | `forge test --match-contract "AccessControlTest\|ExtraB1"` | 5 tests passés |
| `tx.origin` | `forge test --match-contract TxOriginTest` | 3 tests passés |
| Rejeu de signature | `forge test --match-contract "SignatureReplayTest\|ExtraB2"` | 7 tests passés |
| Front-running | `forge test --match-contract "FrontRunningTest\|ExtraA2"` | 5 tests passés |
| Déni de service et variante de réentrance | `forge test --match-contract "DenialOfServiceTest\|ExtraA1"` | 11 tests passés |
| Fuzzing et invariant | `forge test --match-contract "FuzzTest\|VaultInvariantTest"` | 3 tests passés |

> Si tu lis ce fichier en texte brut, écris `|` à la place de `\|`.

## Déploiement local
1. `anvil` dans un premier terminal.
2. Un script par partie : `script/Deploy.s.sol` (réentrance), `DeployA1`, `DeployA2`, `DeployB1` et `DeployB2`. Les commandes de démonstration sont dans [les consignes](consignes/).

## Audit
Résultats dans `audit/`, deux fichiers par partie (avant et après). Les commandes sont dans l'étape 4 de chaque [consigne](consignes/).

L'analyse complète est dans `audit/slither-avant.txt` (16 résultats) et `audit/slither-apres.txt` (12 résultats). Les deux commandes sont dans la partie 6 du [guide](GUIDE.md).
