# Rapport d'audit — EtherShield

**Équipe** : Mouadh Saidi, Anwer Ben Saad, Emna Aissa, Mohamed Alioui · **Date** : 30 décembre 2026 · **Version auditée** (commit) : `88d2861`

## 1. Résumé
Sept failles ont été étudiées dans des contrats volontairement vulnérables : les six du sujet, et une variante de la réentrance. Toutes sont de sévérité haute, et toutes sont corrigées dans `src/fixed/`.

- **Les plus graves** : la réentrance (H-01 et H-07), le contrôle d'accès (H-02) et le rejeu de signature (H-04). N'importe qui, ou presque, peut les exploiter seul, sans attendre une erreur de la victime.
- **Preuves** : chaque attaque réussit sur la version vulnérable et échoue sur la version corrigée. Les 37 tests passent, sans échec ni test ignoré.
- **Outil** : Slither a reconnu 3 failles sur 7. Les quatre autres ont été trouvées en lisant le code.

**Conclusion** : les corrections bloquent les attaques testées. Un outil automatique ne suffit pas : la lecture du code et les tests restent nécessaires. Ces contrats sont un exercice et ne doivent pas être déployés sur un réseau public.

| ID | Faille | Contrat | Sévérité | État |
|---|---|---|---|---|
| H-01 | Réentrance | `VaultVulnerable` | Haute | Corrigée |
| H-02 | Contrôle d'accès | `TokenVulnerable` | Haute | Corrigée |
| H-03 | `tx.origin` | `WalletVulnerable` | Haute | Corrigée |
| H-04 | Rejeu de signature | `ChequeVulnerable` | Haute | Corrigée |
| H-05 | Front-running | `EnigmeVulnerable` | Haute | Corrigée |
| H-06 | Déni de service | `EnchereVulnerable` | Haute | Corrigée |
| H-07 | Variante de réentrance | `CoffreTransfertVulnerable` | Haute | Corrigée |

« Corrigée » veut dire : corrigée dans le contrat `…Fixed`. Les contrats `…Vulnerable` gardent leur faille, pour les démonstrations.

## 2. Périmètre et méthode
- Contrats : `src/vulnerable/` et `src/fixed/`.
- Environnement : réseau local, comptes et fonds fictifs. Aucun contrat tiers.
- Méthode : lecture du code, Slither, tests Forge, fuzzing et invariants.
- Sévérité : impact × probabilité.
- Outils : Foundry 1.11.0, Solidity 0.8.28, OpenZeppelin 5.6.1, Slither 0.11.6.

## 3. Failles
Les fiches viennent de `docs/parties/`. Les résultats Slither et les tests de chaque partie y sont détaillés.

### H-01 — Réentrance dans `VaultVulnerable.withdraw()` *(base commune)*
- **Sévérité** : haute. N'importe qui peut l'exploiter, et tous les fonds sont perdus.
- **Description** : `withdraw()` envoie les ETH avant de remettre le solde à zéro. Un contrat destinataire peut rappeler `withdraw()` pendant l'envoi.
- **Impact** : avec 1 ETH déposé, l'attaquant repart avec 11 ETH. Le coffre passe de 10 à 0.
- **Cause racine** : l'état est modifié après l'appel externe. L'ordre Checks – Effects – Interactions n'est pas respecté.
- **Preuve** : `test_Avant_AttaqueVideLeCoffre`. Slither signale `reentrancy-eth`.
- **Correctif** : solde remis à zéro avant l'envoi ; `ReentrancyGuard` en seconde barrière.
- **Validation** : `test_Apres_AttaqueBloquee` et `test_Apres_UsageNormal` passent. `reentrancy-eth` n'est plus signalée.
- **Limites résiduelles** : un contrat qui refuse les ETH ne peut pas récupérer son dépôt. `nonReentrant` protège ce contrat seulement, pas plusieurs contrats qui partageraient un état.

### H-02 — Contrôle d'accès dans `TokenVulnerable` *(fiche B1)*
- **Sévérité** : haute. Impact fort (jetons créés sans limite) et probabilité forte (n'importe qui peut le faire, avec une seule transaction).
- **Description** : `setFrais()` et `mint()` sont `external` et ne vérifient jamais qui les appelle.
- **Impact** : le pirate met les frais à 10 000 (100 %) et se crée 1 000 000 de jetons, alors que l'offre de départ est de 1 000. Le jeton perd toute sa valeur.
- **Cause racine** : il manque un contrôle d'accès sur les fonctions critiques.
- **Preuve** : `test_Avant_PirateModifieLesParametres`. Même résultat sur Anvil : les deux transactions du pirate ont le statut 1 (succès).
- **Correctif** : `AccessControl` d'OpenZeppelin, avec un rôle par fonction. `FRAIS_ROLE` pour `setFrais()`, `MINTER_ROLE` pour `mint()`. Les frais sont limités à 10 % (`FRAIS_MAX`) et chaque changement émet l'événement `FraisModifies`.
- **Validation** : `test_Apres_PirateRefuse`, `test_Apres_ChaqueRoleASaLimite` et `testFuzz_SansRoleRefuse` passent. Sur Anvil, le pirate reçoit l'erreur `AccessControlUnauthorizedAccount`.
- **Limites résiduelles** :
  - Si la clé de l'admin est volée, le voleur peut se donner tous les rôles. Un portefeuille multisignature réduit ce risque.
  - Le titulaire de `MINTER_ROLE` peut créer des jetons sans plafond.
  - Si le seul admin renonce à son rôle, plus personne ne peut distribuer les rôles.
  - Dans ce laboratoire, `fraisBps` est seulement enregistré : les transferts ne prélèvent pas de frais. L'impact réel démontré est donc la création de jetons.

### H-03 — `tx.origin` dans `WalletVulnerable` *(fiche B1)*
- **Sévérité** : haute. Impact fort (tout l'argent est perdu) et probabilité moyenne (il faut que le propriétaire clique sur le piège).
- **Description** : `envoyer()` vérifie `tx.origin`, c'est-à-dire le compte qui a signé la transaction, et pas celui qui appelle directement la fonction.
- **Impact** : le propriétaire appelle `reclamerCadeau()` sur le contrat piège. Le portefeuille passe de 10 à 0 ETH et le pirate reçoit les 10 ETH.
- **Cause racine** : `tx.origin` est utilisé pour l'authentification.

  | Dans `envoyer()` | Valeur pendant l'attaque | Contrôle |
  |---|---|---|
  | `tx.origin` | le propriétaire | passe : faille |
  | `msg.sender` | le contrat piège | refusé : sûr |

- **Preuve** : `test_Avant_LePiegeVideLePortefeuille`. Slither signale `tx-origin`. Même résultat sur Anvil.
- **Correctif** : `require(msg.sender == proprietaire, "pas proprietaire");`
- **Validation** : `test_Apres_LePiegeEstRefuse`, `test_Apres_UsageNormal` et `testFuzz_SeulLeProprietaireEnvoie` passent. Sur Anvil, le piège est refusé avec « pas proprietaire » et le portefeuille garde 10 ETH. `tx-origin` n'est plus signalée.
- **Limites résiduelles** :
  - Si la clé du propriétaire est volée, l'argent est perdu.
  - Si le propriétaire envoie lui-même l'argent au pirate, le contrat ne peut pas le savoir.
  - Le propriétaire est `immutable` : on ne peut pas le changer.

### H-04 — Rejeu de signature dans `ChequeVulnerable` *(fiche B2)*
- **Sévérité** : haute. Impact fort (tout l'argent du contrat) et probabilité forte (il suffit d'avoir un seul chèque valide et de l'encaisser plusieurs fois).
- **Description** : le propriétaire signe un chèque hors chaîne, et le bénéficiaire l'encaisse avec `encaisser()`. La signature contient seulement le bénéficiaire et le montant. Le contrat ne note pas qu'elle a déjà servi.
- **Impact** : avec un seul chèque de 1 ETH, Bob encaisse dix fois et prend 10 ETH. Le même chèque marche aussi sur un autre contrat du même propriétaire.
- **Cause racine** : le message signé n'est pas unique. Il ne contient ni numéro, ni date, ni adresse du contrat, ni chaîne.
- **Preuve** : `test_Avant_UnChequeEncaisseDixFois` et `test_Avant_RejeuSurUnAutreContrat`. Sur Anvil, le même chèque est payé deux fois : le contrat passe de 10 à 8 ETH.
- **Correctif** : quatre protections dans `ChequeFixed`, avec EIP-712 d'OpenZeppelin.

  | Protection | Attaque empêchée | Test |
  |---|---|---|
  | Nonce | Encaisser deux fois le même chèque | `test_Apres_SecondEncaissementRefuse` |
  | Expiration | Utiliser un vieux chèque | `test_Apres_ChequeExpireRefuse` |
  | Adresse du contrat (domaine) | L'utiliser sur un autre contrat | `test_Apres_AutreContratRefuse` |
  | `chainId` (domaine) | L'utiliser sur une autre blockchain | `test_Apres_AutreChaineRefusee` |

  Le nonce augmente avant l'envoi de l'argent (Checks, Effects, Interactions). L'événement `ChequeEncaisse` garde une trace de chaque paiement.
- **Validation** : les quatre tests ci-dessus et le fuzzing passent. Sur Anvil, le second essai est refusé avec « signature invalide » et il reste 9 ETH.
- **Limites résiduelles** :
  - Si la clé du propriétaire est volée, le voleur peut signer des chèques valides.
  - Bob doit encaisser ses chèques dans l'ordre des nonces.
  - Le propriétaire ne peut pas annuler un chèque déjà signé : il doit attendre l'expiration.
  - Un chèque signé peut être refusé si le contrat n'a plus assez d'argent.

**Pourquoi « signature invalide » au second essai ?** Le nonce est passé de 0 à 1. Le contrat calcule donc une autre empreinte, et `recover` ne retrouve plus l'adresse du propriétaire.

### H-05 — Front-running dans `EnigmeVulnerable` *(fiche A2)*
- **Sévérité** : haute. Impact fort (le pirate prend tout le gain) et probabilité forte (il suffit de lire la mempool et de payer plus de frais).
- **Description** : `repondre()` reçoit la réponse en clair. Avant d'entrer dans un bloc, la transaction d'Alice attend dans la mempool, où tout le monde peut la lire.
- **Impact** : le pirate copie la réponse et passe devant. Il reçoit les 10 ETH, et Alice est refusée avec « deja gagne ».
- **Cause racine** : la réponse est publiée avant d'être protégée, et elle n'est liée à aucun joueur. L'ordre des transactions décide donc du gagnant.
- **Preuve** : `test_Avant_LePiratePasseDevant`. Sur Anvil, sans production automatique de blocs, Alice envoie sa réponse avec un pourboire de 1 gwei. Le pirate l'envoie **après** elle avec 40 gwei. Dans le bloc, il est placé devant : `gagnant()` renvoie le pirate.
- **Correctif** : *commit-reveal*. Le joueur publie d'abord une empreinte de (son adresse, la réponse, un sel) avec `engager()`. Il révèle la réponse et le sel avec `reveler()`, au moins deux blocs plus tard.

  | Protection | Attaque empêchée | Test |
  |---|---|---|
  | Adresse du joueur dans l'empreinte | Copier l'engagement d'Alice, puis sa révélation | `test_Apres_CopierNeSertARien` et le fuzzing |
  | Délai entre les deux étapes | Lire la révélation d'Alice, puis s'engager et révéler avant elle | `test_Apres_CopierNeSertARien` |
  | Engagement obligatoire | Révéler directement une réponse copiée | `test_Apres_SansEngagementRefuse` |
  | Sel | Deviner la réponse en essayant des mots sur l'empreinte | Pas de test : voir la question ci-dessous |

- **Validation** : les quatre tests et le fuzzing passent. Sur Anvil, le pirate copie l'engagement et révèle en premier : il est refusé avec « engagement different », et Alice gagne les 10 ETH.
- **Limites résiduelles** :
  - Si la révélation d'Alice est retardée de plusieurs blocs, le pirate a le temps de s'engager lui-même et de révéler avant elle.
  - Il faut deux transactions, donc plus de frais et plus d'attente.
  - Un joueur peut s'engager et ne jamais révéler.
  - Si Alice perd son sel, elle doit prendre un nouvel engagement et attendre encore.
  - L'empreinte de la bonne réponse est publique et sans sel. Si la réponse est un mot simple, on peut la trouver en essayant un dictionnaire. Le commit-reveal protège l'ordre des transactions, pas une énigme trop facile.

**À quoi sert le sel ?** Sans lui, le pirate connaît l'adresse d'Alice et peut essayer des mots jusqu'à retrouver son empreinte. Avec un sel au hasard de 32 octets, c'est impossible en pratique.

### H-06 — Déni de service dans `EnchereVulnerable` *(fiche A1)*
- **Sévérité** : haute. L'attaque est facile, coûte une seule offre et bloque la fonction principale du contrat pour toujours.
- **Description** : pour accepter une nouvelle offre, `encherir()` rembourse d'abord l'ancien gagnant, puis exige que cet envoi réussisse. Si l'ancien gagnant est un contrat qui refuse les ETH, chaque nouvelle offre est annulée.
- **Impact** : plus personne ne peut enchérir. Le bloqueur reste gagnant avec 1 ETH, même face à une offre de 50 ETH. Il ne vole pas d'ETH, mais il fausse complètement l'enchère.
- **Cause racine** : une action utile à tous dépend du succès d'un appel vers une adresse choisie par un participant (`require(ok, "remboursement impossible")`).
- **Preuve** : `test_Avant_LEnchereEstBloquee` dans `test/6_DenialOfService.t.sol`, avec le contrat `src/attacks/BloqueurEnchere.sol`. Même résultat sur Anvil : l'offre d'Alice est refusée et `meilleur()` renvoie toujours le bloqueur.
- **Correctif** : *pull payment*. `encherir()` note la dette dans `aRembourser` et n'envoie rien. Chacun appelle ensuite `retirer()`, écrite dans l'ordre Checks, Effects, Interactions.
- **Validation** : `test_Apres_LEnchereContinue`, `test_Apres_LePerdantEstRembourse`, `test_Apres_LesDettesSAdditionnent`, `test_Apres_RetirerResisteALaReentrance`, `testFuzz_SeuleUneOffrePlusHautePasse` et `invariant_LEnchereDoitTout` passent. Sur Anvil, l'offre d'Alice est acceptée malgré le bloqueur.
- **Limites résiduelles** :
  - un contrat qui refuse les ETH ne peut pas récupérer son remboursement : ses ETH restent dans l'enchère, mais il ne bloque plus que lui-même ;
  - l'enchère n'a ni date de fin ni vendeur : l'offre gagnante reste dans le contrat. C'est une simplification du laboratoire ;
  - une offre peut dépasser la précédente de 1 wei seulement. Un vrai contrat imposerait une augmentation minimale.

**Pourquoi ne pas simplement enlever le `require(ok)` ?** L'enchère serait débloquée, mais un perdant honnête dont le remboursement échoue perdrait son argent : rien ne noterait qu'on le lui doit.

**Pourquoi `+=` et pas `=` ?** Alice peut être dépassée deux fois. Avec `=`, la deuxième dette effacerait la première.

### H-07 — Variante de réentrance dans `CoffreTransfertVulnerable` *(fiche A1)*
- **Sévérité** : haute. N'importe quel client peut voler les dépôts des autres.
- **Description** : le coffre permet de déposer, de retirer et de transférer son solde à un autre client. Pendant `withdraw()`, l'attaquant reçoit ses ETH alors que son solde n'est pas encore à 0. Il appelle alors `transferer()` et donne ce même solde à un complice, qui le retire ensuite. L'argent est donc sorti deux fois.
- **Impact** : le vol est égal à la mise. Avec 1 ETH misé, 1 ETH est volé. Avec 10 ETH misés dans un coffre qui en contient 10, le coffre est vidé.
- **Cause racine** : `withdraw()` envoie les ETH avant de mettre le solde à 0, et le verrou `nonReentrant` ne protège que cette fonction. `transferer()` utilise les mêmes soldes sans verrou.
- **Preuve** : `test_Avant_VarianteReentrance` et `test_Avant_VarianteVideLeCoffre`. `test_Avant_LeVerrouArreteLAttaqueSimple` montre que le verrou arrête pourtant la réentrance simple. Tests dans `test/A1_Extra.t.sol`, avec le contrat `src/attacks/AttaqueCoffreTransfert.sol`.
- **Déroulement**, avec 10 ETH déposés par Alice et 1 ETH misé :

  | Étape | Solde de l'attaquant | Solde du complice | ETH dans le coffre |
  |---|---|---|---|
  | L'attaquant dépose 1 ETH | 1 | 0 | 11 |
  | `withdraw()` lui envoie 1 ETH | toujours 1 | 0 | 10 |
  | Dans `receive()` : `transferer(complice, 1 ETH)` | 0 | 1 | 10 |
  | Le complice appelle `withdraw()` | 0 | 0 | 9 |

- **Correctif** : le solde passe à 0 avant l'envoi, et le même verrou couvre `deposit()`, `transferer()` et `withdraw()`.
- **Validation** : `test_Apres_VarianteReentrance` et `test_Apres_CoffreUsageNormal` passent. Chaque protection suffit seule contre cette attaque : le test « Après » devient rouge seulement si on retire les deux.
- **Limites résiduelles** :
  - le verrou ne protège que ce contrat. Si les soldes étaient partagés entre plusieurs contrats, il faudrait une protection commune ;
  - un contrat qui refuse les ETH ne peut pas retirer son solde, mais il peut encore le transférer à une autre adresse.

**Différence avec H-01** : dans H-01, l'attaquant rappelle `withdraw()`. Ici, ce rappel serait bloqué par le verrou. Il passe donc par une autre fonction.

## 4. Résultats Slither
Analyse complète après la fusion : `audit/slither-avant.txt` (16 résultats sur les versions vulnérables) et `audit/slither-apres.txt` (12 résultats sur les versions corrigées). Les fichiers `audit/A1-…` à `audit/B2-…` contiennent l'analyse de chaque partie.

| Alerte | Contrat | Classement (confirmée, faux positif, informationnelle) | Justification |
|---|---|---|---|
| `reentrancy-eth` | `VaultVulnerable` | Confirmée | Voir H-01 |
| `reentrancy-eth` | `CoffreTransfertVulnerable` | Confirmée | Voir H-07 |
| `reentrancy-events` | `VaultVulnerable` | Confirmée | Même cause que H-01 : l'événement est émis après l'envoi. |
| `tx-origin` | `WalletVulnerable` | Confirmée | Voir H-03 |
| `arbitrary-send-eth` | `WalletVulnerable` | Confirmée | Même cause que H-03 : le piège choisit le destinataire. |
| `arbitrary-send-eth` | `ChequeVulnerable`, `ChequeFixed` | Faux positif | Le destinataire fait partie des données signées par le propriétaire. L'alerte ne parle pas du rejeu. |
| `arbitrary-send-eth` | `EnigmeVulnerable` | Faux positif | Payer celui qui trouve la réponse est voulu. L'alerte ne parle pas de l'ordre des transactions. |
| `incorrect-equality` | `EnigmeFixed` | Faux positif | On compare deux hashes, pas un solde manipulable. |
| `timestamp` | `ChequeFixed` | Informationnelle (risque accepté) | Quelques secondes d'écart ne changent rien pour un chèque valable un jour. |
| `missing-zero-check` | `ChequeVulnerable`, `ChequeFixed`, `WalletVulnerable`, `WalletFixed` | Informationnelle | Une erreur du propriétaire est possible, mais un pirate ne peut pas l'exploiter dans les versions corrigées. |
| `low-level-calls` | Tous les contrats qui envoient des ETH | Informationnelle | `call` est voulu, et le résultat `ok` est vérifié. |

Les analyses par partie signalent aussi `pragma` et `missing-inheritance`, classées informationnelles dans les fiches.

**Avant et après** : `reentrancy-eth`, `reentrancy-events` et `tx-origin` disparaissent après correction. Les 12 résultats restants sont des faux positifs ou des alertes informationnelles.

## 5. Failles non détectées par l'outil
| Faille | Pourquoi Slither ne la voit pas | Comment elle a été trouvée |
|---|---|---|
| H-02 Contrôle d'accès | Il ne sait pas que `mint()` devait être réservée. Il ne signale rien dans `TokenVulnerable`. | Lecture : qui a le droit d'appeler chaque fonction ? |
| H-04 Rejeu de signature | Il ne sait pas qu'un chèque doit servir une seule fois. | Lecture : que contient exactement le message signé ? |
| H-05 Front-running | Il lit le code, il ne connaît pas l'ordre des transactions. | Lecture : que voit-on dans la mempool ? |
| H-06 Déni de service | Vérifier le résultat d'un envoi est normalement une bonne pratique. | Lecture : que se passe-t-il si le destinataire refuse les ETH ? |

Le nombre d'alertes ne mesure pas la sécurité : pour `EnigmeVulnerable` et `EnigmeFixed`, il est le même avant et après la correction.

## 6. Limites de l'audit
- Les tests prouvent que les attaques écrites échouent. Ils ne prouvent pas qu'il n'existe aucune autre attaque.
- Le fuzzing essaie 256 valeurs par test, et chaque invariant 64 suites de 50 appels avec trois acteurs. Un cas rare peut être manqué.
- Tout a été testé sur un réseau local. Le comportement d'un vrai réseau (frais, robots, blocs réorganisés) n'est pas reproduit entièrement.
- Dans les tests Forge, l'ordre des lignes remplace la mempool. L'ordre réel selon les frais est montré seulement par la démonstration sur Anvil.
- OpenZeppelin, forge-std et le compilateur sont considérés comme sûrs : ils n'ont pas été audités.
- Le vol d'une clé privée n'est pas couvert. Il rendrait plusieurs corrections inutiles (H-02, H-03 et H-04).
- Les limites propres à chaque correction sont dans les fiches, à la ligne « Limites résiduelles ».
