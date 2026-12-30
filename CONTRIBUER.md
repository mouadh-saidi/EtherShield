# Règles de l'équipe

| Partie | Sujet | Membre | Branche | À faire | Rapport |
|---|---|---|---|---|---|
| **A1** | Déni de service et variante de réentrance | Mouadh Saidi | `partie-a1-v2` | [consigne](docs/consignes/A1.md) | [fiche](docs/parties/A1.md) |
| **A2** | Front-running | Mohamed Alioui | `partie-a2` | [consigne](docs/consignes/A2.md) | [fiche](docs/parties/A2.md) |
| **B1** | Contrôle d'accès et `tx.origin` | Anwer Ben Saad | `partie-b1` | [consigne](docs/consignes/B1.md) | [fiche](docs/parties/B1.md) |
| **B2** | Rejeu de signature | Emna Aissa | `partie-b2` | [consigne](docs/consignes/B2.md) | [fiche](docs/parties/B2.md) |

La base commune a été préparée par Mouadh Saidi. Une première version de la partie A1, par Mohamed Alioui, reste dans la branche `partie-a1`.

La liste exacte des fichiers de chaque membre est au début de sa consigne.

## Cinq règles
1. **Un fichier, un propriétaire.** On ne modifie jamais le fichier d'un autre membre.
2. **La base est gelée** jusqu'à la fusion : `foundry.toml`, `README.md`, `CONTRIBUER.md`, `docs/GUIDE.md`, `docs/RAPPORT_AUDIT.md`, `docs/REPRODUCTION.md` et les consignes.
3. **Chacun sur sa branche.** Personne n'écrit directement sur `main`.
4. **Chacun lance ses propres tests.** Sur ta branche, les tests des autres restent rouges : c'est normal.
5. **Réseau local seulement.** Aucun réseau public, aucun contrat tiers, aucune vraie clé privée.

## Installation, une fois par PC
Installe d'abord Foundry ([guide](docs/GUIDE.md), partie 1.1). Ensuite :
```powershell
git clone <adresse du dépôt> ethershield
```
```powershell
cd ethershield
```
```powershell
git clone --depth 1 --branch v1.18.0 https://github.com/foundry-rs/forge-std lib/forge-std
```
```powershell
git clone --depth 1 --branch v5.6.1 https://github.com/OpenZeppelin/openzeppelin-contracts lib/openzeppelin-contracts
```
```powershell
forge test --match-contract ReentrancyTest
```
**3 tests réussis** : la base fonctionne. Installe Slither dans ce dossier (guide, partie 1.3), passe à ta branche et ouvre ta consigne.

## Si la base contient une erreur
Une seule personne la corrige sur `main` et prévient les autres. Chacun récupère alors la correction sur sa branche :
```powershell
git fetch
```
```powershell
git merge origin/main
```

## La fusion, à la fin
1. Le relecteur (A1 ↔ A2, B1 ↔ B2) récupère la branche, lance les tests et pose trois questions.
2. On fusionne les *pull requests* une par une, dans n'importe quel ordre. Après chacune, sur `main` à jour :
```powershell
forge test
```
3. Quand les quatre branches sont fusionnées : aucun `FAIL`, aucun `SKIP`, et cette commande n'affiche rien :
```powershell
git grep -n TODO -- src test
```
4. On copie les quatre fiches dans `docs/RAPPORT_AUDIT.md`, puis on écrit ensemble le résumé, les résultats Slither et les limites.
5. On complète `docs/REPRODUCTION.md`, et quelqu'un le teste dans un dossier neuf.
