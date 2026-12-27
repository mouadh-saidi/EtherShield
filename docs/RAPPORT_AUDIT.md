# Rapport d'audit — EtherShield

**Équipe** : … · **Date** : … · **Version auditée** (commit) : …

## 1. Résumé
*(À écrire en dernier : nombre de failles, les plus graves, conclusion.)*

| ID | Faille | Contrat | Sévérité | État |
|---|---|---|---|---|
| H-01 | Réentrance | `VaultVulnerable` | Haute | Corrigée |
| | Contrôle d'accès | `TokenVulnerable` | | |
| | `tx.origin` | `WalletVulnerable` | | |
| | Rejeu de signature | `ChequeVulnerable` | | |
| | Front-running | `EnigmeVulnerable` | | |
| | Déni de service | `EnchereVulnerable` | | |

## 2. Périmètre et méthode
- Contrats : `src/vulnerable/` et `src/fixed/`.
- Environnement : réseau local, comptes et fonds fictifs. Aucun contrat tiers.
- Méthode : lecture du code, Slither, tests Forge, fuzzing et invariants.

## 3. Failles

### H-01 — Réentrance dans `VaultVulnerable.withdraw()` *(fiche modèle)*
- **Sévérité** : haute. N'importe qui peut l'exploiter, et tous les fonds sont perdus.
- **Description** : `withdraw()` envoie les ETH avant de remettre le solde à zéro. Un contrat destinataire peut rappeler `withdraw()` pendant l'envoi.
- **Impact** : avec 1 ETH déposé, l'attaquant repart avec 11 ETH. Le coffre passe de 10 à 0.
- **Cause racine** : l'état est modifié après l'appel externe. L'ordre Checks – Effects – Interactions n'est pas respecté.
- **Preuve** : `test_Avant_AttaqueVideLeCoffre`. Slither signale `reentrancy-eth`.
- **Correctif** : solde remis à zéro avant l'envoi ; `ReentrancyGuard` en seconde barrière.
- **Validation** : `test_Apres_AttaqueBloquee` et `test_Apres_UsageNormal` passent. `reentrancy-eth` n'est plus signalée.
- **Limites résiduelles** : un contrat qui refuse les ETH ne peut pas récupérer son dépôt. `nonReentrant` protège ce contrat seulement, pas plusieurs contrats qui partageraient un état.

### Les autres failles
*(À la fusion, remplacer cette ligne par les fiches de `docs/parties/` : A1, A2, B1 et B2. Numéroter ensuite les failles par sévérité.)*

## 4. Résultats Slither
| Alerte | Contrat | Classement (confirmée, faux positif, informationnelle) | Justification |
|---|---|---|---|
| `reentrancy-eth` | `VaultVulnerable` | Confirmée | Voir H-01 |
| | | | |

## 5. Failles non détectées par l'outil
*(Lesquelles ? Comment les avez-vous trouvées ?)*

## 6. Limites de l'audit
*(Ce que vos tests ne prouvent pas.)*
