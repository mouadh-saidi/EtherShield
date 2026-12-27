# EtherShield — guide pas à pas

> Ce guide te fait passer de zéro à la soutenance. Il complète le [plan de l'équipe](PLAN_EQUIPE.pdf), qui dit **qui** fait quoi ; ici, tu vois **comment**.
> À lire avec ta consigne : [A1](consignes/A1.md) · [A2](consignes/A2.md) · [B1](consignes/B1.md) · [B2](consignes/B2.md).

## 0. Avant de commencer

**Ce qui est déjà fait et ce que tu dois faire**

| Partie | État dans le kit |
|---|---|
| Réentrance | ✅ **Complète** : c'est ton modèle pour les cinq autres |
| Accès, `tx.origin`, signatures, front-running, déni de service | ✍️ Contrat vulnérable fourni, **attaque et correction à écrire** (cherche `TODO`) |
| Tests | Fournis : ils te disent si ton code marche. Quelques attaques sont à écrire dedans |
| Fuzzing, invariant | Exemple complet sur le coffre ; à refaire sur un autre contrat |
| Rapport, reproduction | Modèles à remplir |

**Qui fait quoi ?** Le travail est partagé en deux grandes parties, A et B, de deux sous-parties chacune. Chaque membre a sa consigne dans `docs/consignes/` et peut finir sans attendre les autres. Les règles sont dans `CONTRIBUER.md`.

**Trois règles**
1. 🔒 **Réseau local seulement.** Aucune vraie clé, aucun contrat de quelqu'un d'autre. Les scripts refusent tout réseau autre que 31337.
2. 🗣️ **Chacun doit pouvoir expliquer chaque ligne** : la soutenance sert à vérifier cela.
3. 📋 **Demande à ton enseignant quelle aide est autorisée**, et cite le kit si c'est demandé. Change les contrats fournis (noms, scénario, fonctions) pour qu'ils deviennent les vôtres : leur qualité compte **3 points**.

**La boucle à répéter pour chaque faille**
```
lire le contrat vulnérable ─► écrire l'attaque ─► test « Avant » vert
        ─► corriger ─► tests « Apres » verts ─► Slither ─► fiche du rapport ─► commit
```

---

## 1. Installer les outils sur Windows (45 min)

Tu as déjà Git, Python et VS Code. Il manque **Foundry** et **Slither**.

### 1.1 Foundry
1. Ouvre [la page officielle des versions](https://github.com/foundry-rs/foundry/releases) et télécharge `foundry_v…_win32_amd64.zip` (environ 130 Mo). Je l'ai testé avec la version **1.11.0**.
2. Dans PowerShell, extrais-le dans un dossier à toi :
```powershell
Expand-Archive "$HOME\Downloads\foundry_v1.11.0_win32_amd64.zip" "$HOME\.foundry\bin"
```
3. Ajoute ce dossier à ton `PATH` :
```powershell
[Environment]::SetEnvironmentVariable("Path", [Environment]::GetEnvironmentVariable("Path","User") + ";$HOME\.foundry\bin", "User")
```
4. **Ferme et rouvre** le terminal, puis vérifie :
```powershell
forge --version
```

### 1.2 Les bibliothèques
Récupère le dépôt de l'équipe, puis entre dans le dossier. (Sur le PC qui a créé la base, le dossier existe déjà : saute la première commande.)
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
Le message « detached HEAD » est normal. Le dossier `lib/` n'est pas enregistré dans votre dépôt : chaque membre lance ces deux commandes une fois.

> La commande habituelle est `forge install`. Je l'évite ici : elle télécharge tout l'historique, ce qui était très long pendant mon test.

Puis le premier essai, sur l'exemple complet :
```powershell
forge test --match-contract ReentrancyTest
```
Tu dois voir **3 tests passés**. La première fois, Forge télécharge aussi le compilateur Solidity.

Lance ensuite `forge test` seul : au départ, sur 30 tests, **7 passent, 16 échouent et 7 sont ignorés** (`SKIP`). C'est normal, ce sont les `TODO` de toute l'équipe. Objectif après la fusion : **30 sur 30**. Pour ta partie seule, le nombre est dans ta consigne.

### 1.3 Slither
Dans le dossier du dépôt, avec un environnement Python séparé pour ne rien mélanger :
```powershell
python -m venv .venv
```
```powershell
.venv\Scripts\pip install slither-analyzer
```
```powershell
.venv\Scripts\slither --version
```

### 1.4 Si ça bloque
| Message | Solution |
|---|---|
| `forge` n'est pas reconnu | Rouvre le terminal. Sinon, vérifie que `forge.exe` est bien dans `$HOME\.foundry\bin` |
| `Source "forge-std/Test.sol" not found` | Les bibliothèques manquent : refais 1.2 |
| Port 8545 déjà utilisé | Un autre nœud tourne (Hardhat ou Anvil) : ferme-le |
| Slither ne trouve pas `forge` | Même cause que la première ligne |

---

## 2. Lire un test Forge

Un test est un contrat dont les fonctions commencent par `test`. `setUp()` est relancée **avant chaque test**.

| Commande | Ce qu'elle fait |
|---|---|
| `makeAddr("alice")` | Crée une adresse fictive |
| `vm.deal(alice, 10 ether)` | Lui donne de l'ETH fictif |
| `vm.prank(alice)` | Le **prochain** appel vient d'Alice |
| `vm.prank(alice, alice)` | Pareil, et `tx.origin` vaut aussi Alice |
| `vm.startPrank` … `vm.stopPrank` | Plusieurs appels viennent d'elle |
| `vm.expectRevert(bytes("message"))` | Le **prochain** appel doit échouer avec ce message |
| `vm.warp(t)` · `vm.roll(n)` | Change l'heure · le numéro de bloc |
| `vm.sign(cle, hash)` | Signe avec une clé fictive |
| `assertEq(a, b)` | Vérifie l'égalité |

> ⚠️ **Piège fréquent** : `vm.prank` et `vm.expectRevert` visent le **prochain appel externe**. Si tu écris `t.mint(x, t.TOTO())`, le prochain appel est `t.TOTO()`. Lis donc la valeur avant, dans une variable.

**Deux familles de tests dans ce projet**
- `test_Avant_…` : sur la version vulnérable. Vert = **l'attaque marche**.
- `test_Apres_…` : sur la version corrigée. Vert = **l'attaque est bloquée**, ou l'usage normal marche encore.

> Le sujet demande des tests « montrant l'échec avant correction et la protection après ». Demande à l'enseignant s'il veut voir un test **rouge**. Si oui, lance l'attaque contre la version vulnérable avec le test « Apres » : remplace `VaultFixed` par `VaultVulnerable` pendant la démonstration.

---

## 3. Exemple complet : la réentrance

Fichiers : `VaultVulnerable.sol`, `AttaqueReentrance.sol`, `VaultFixed.sol`, `1_Reentrancy.t.sol`.

**Étape 1 — Trouver la faille.** Dans `withdraw()`, l'envoi d'ETH est **avant** `balances[msg.sender] = 0`.

**Étape 2 — Suivre l'attaque** (Alice a déposé 10, l'attaquant dépose 1)

| Appel | Solde noté de l'attaquant | Coffre après l'envoi |
|---|---|---|
| `withdraw()` n° 1 | 1 (pas encore remis à 0) | 10 |
| n° 2, depuis `receive()` | **toujours 1** | 9 |
| … | toujours 1 | … |
| n° 11 | toujours 1 | 0 : `receive()` s'arrête |

Puis les 11 appels se terminent, et chacun met le solde à 0. Trop tard.

**Étape 3 — Voir la trace.** Les appels imbriqués rendent l'attaque visible : fais-en une capture pour le rapport.
```powershell
forge test --match-test test_Avant_AttaqueVideLeCoffre -vvvv
```

**Étape 4 — Corriger.** Dans `VaultFixed`, le solde passe à 0 **avant** l'envoi. `nonReentrant` ajoute un verrou : une seconde barrière, utile si deux fonctions partagent le même solde.

**Étape 5 — Prouver.** Trois tests : attaque réussie avant, attaque annulée après, **usage normal intact**. Sans ce dernier, un contrat qui refuse tout le monde passerait pour « sûr ».

**Étape 6 — Vérifier avec Slither** (partie 6) : `reentrancy-eth` apparaît sur la version vulnérable et disparaît sur la version corrigée.

**Étape 7 — Écrire la fiche** : elle est déjà remplie dans `docs/RAPPORT_AUDIT.md`, comme modèle.

**Étape 8 — Enregistrer**
```powershell
git add .
```
```powershell
git commit -m "Reentrance : attaque, correction et tests"
```

---

## 4. Les cinq autres failles

Même méthode à chaque fois. Cherche d'abord **seul**, puis ouvre les indices un par un.

### 4.1 Contrôle d'accès — ⭐ facile (2 à 3 h)
**Fichiers** : `TokenVulnerable.sol` · `TokenFixed.sol` (TODO 2.2 à 2.6) · `2_AccessControl.t.sol` (TODO 2.1)
**La question à te poser** : pour chaque fonction qui change l'état, *qui a le droit de l'appeler ?*
```powershell
forge test --match-contract AccessControlTest
```
<details><summary>💡 Indice 1 : l'attaque</summary>

Il n'y a rien à contourner : le pirate appelle simplement `setFrais` puis `mint` sur `t`.
</details>
<details><summary>💡 Indice 2 : la correction</summary>

`AccessControl` fournit un modificateur à ajouter à la signature de la fonction : `onlyRole(LE_ROLE)`.
</details>
<details><summary>💡 Indice 3 : les rôles ne marchent pas</summary>

Seul le détenteur de `DEFAULT_ADMIN_ROLE` peut utiliser `grantRole`. Sans lui, donné dans le constructeur, personne ne peut jamais recevoir de rôle.
</details>

**À expliquer à l'oral** : pourquoi deux rôles et pas un seul `owner` ? Parce que si la clé du *minter* est volée, le voleur ne peut pas changer les frais. C'est le **moindre privilège**.
**Limite résiduelle** : l'administrateur peut tout donner. En vrai, on confie ce rôle à un multisig.

### 4.2 `tx.origin` — ⭐ facile (2 h)
**Fichiers** : `WalletVulnerable.sol` · `PiegeTxOrigin.sol` (TODO 3.1) · `WalletFixed.sol` (TODO 3.2)
```powershell
forge test --match-contract TxOriginTest
```
```
propriétaire ──► PiegeTxOrigin ──► WalletVulnerable
                                   msg.sender = le piège
                                   tx.origin  = le propriétaire  ❌ accepté
```
<details><summary>💡 Indice 1 : l'attaque</summary>

`cible.envoyer(destinataire, montant)`. Le solde d'un contrat se lit avec `address(cible).balance`.
</details>
<details><summary>💡 Indice 2 : la correction</summary>

Un seul mot change dans le `require`.
</details>

**À expliquer** : `tx.origin` est toujours un compte avec clé, `msg.sender` est l'appelant **direct**.
**Limite résiduelle** : si le propriétaire appelle lui-même `envoyer` vers le pirate, aucun code ne l'empêche.

### 4.3 Déni de service — ⭐⭐ moyen (3 h)
**Fichiers** : `EnchereVulnerable.sol` · `BloqueurEnchere.sol` (TODO 6.1, 6.2) · `EnchereFixed.sol` (TODO 6.3, 6.4)
```powershell
forge test --match-contract DenialOfServiceTest
```
<details><summary>💡 Indice 1 : l'attaque</summary>

Pour transmettre des ETH à une fonction : `contrat.fonction{value: msg.value}()`. Le type `IEnchere(adresse)` permet d'appeler le contrat.
</details>
<details><summary>💡 Indice 2 : pourquoi pas de <code>receive()</code> ?</summary>

Un contrat sans `receive()` ni `fallback()` payable **refuse** les ETH. Le remboursement échoue, donc l'enchère d'Alice échoue aussi.
</details>
<details><summary>💡 Indice 3 : la correction</summary>

Remplace l'envoi par une écriture : `aRembourser[meilleur] += offre`. Fais-le **avant** de changer `meilleur` et `offre`. Pourquoi `+=` et pas `=` ? Pense à quelqu'un dépassé deux fois.
</details>

**À expliquer** : enlever simplement le `require(ok)` débloquerait l'enchère, mais l'argent d'un perdant honnête pourrait rester coincé.
**Limite résiduelle** : les fonds du bloqueur restent dans le contrat s'il ne peut pas les recevoir. Il ne gêne plus que lui-même.

### 4.4 Front-running — ⭐⭐ moyen (4 h)
**Fichiers** : `EnigmeVulnerable.sol` · `5_FrontRunning.t.sol` (TODO 5.1) · `EnigmeFixed.sol` (TODO 5.2 à 5.4)
```powershell
forge test --match-contract FrontRunningTest
```
Dans un test, les appels s'exécutent dans l'ordre où tu les écris : **l'ordre des lignes joue le rôle de l'ordre dans le bloc**.

Le commit-reveal en deux temps :
```
bloc 10 : Alice publie l'empreinte de (son adresse, la réponse, un sel)   → personne ne peut la lire
bloc 12 : Alice révèle la réponse et le sel                               → le contrat recalcule et compare
```
<details><summary>💡 Indice 1 : l'adresse dans l'empreinte</summary>

`abi.encode(joueur, reponse, sel)`. Sans l'adresse, le pirate **copie l'engagement** d'Alice, puis copie sa révélation : il gagne sans avoir rien compris.
</details>
<details><summary>💡 Indice 2 : enregistrer</summary>

`engagements[msg.sender] = Engagement(h, block.number);`
</details>
<details><summary>💡 Indice 3 : pourquoi un délai ?</summary>

Quand Alice révèle, le pirate apprend la réponse. Sans délai, il pourrait s'engager **et** révéler dans le même bloc, avant elle.
</details>

**Limite résiduelle** : un joueur qui connaît la réponse peut s'engager puis ne jamais révéler ; il faut deux transactions, donc plus de frais ; si la révélation d'Alice est retardée, le pirate finit par pouvoir révéler aussi.

### 4.5 Rejeu de signature — ⭐⭐⭐ difficile (6 h)
**Fichiers** : `ChequeVulnerable.sol` · `4_SignatureReplay.t.sol` (TODO 4.1) · `ChequeFixed.sol` (TODO 4.2 à 4.4)
```powershell
forge test --match-contract SignatureReplayTest
```
**L'idée** : le propriétaire signe un chèque **sans envoyer de transaction**. Bob l'encaisse. Le contrat retrouve le signataire à partir de la signature avec `ECDSA.recover`.

**Quatre protections, quatre questions**

| Protection | Attaque empêchée | Test |
|---|---|---|
| Nonce | Encaisser deux fois | `SecondEncaissementRefuse` |
| Expiration | Ressortir un vieux chèque | `ChequeExpireRefuse` |
| Adresse du contrat (domaine) | L'utiliser sur un autre contrat | `AutreContratRefuse` |
| `chainId` (domaine) | L'utiliser sur une autre chaîne | `AutreChaineRefusee` |

<details><summary>💡 Indice 1 : ce qui est signé avec EIP-712</summary>

Deux parties : le **domaine** (nom, version, `chainId`, adresse du contrat) et la **structure** (vers, montant, nonce, expiration). `_hashTypedDataV4(hashDeLaStructure)` assemble les deux.
</details>
<details><summary>💡 Indice 2 : le code de <code>empreinte</code></summary>

La ligne fournie calcule déjà le hash de la structure. Il suffit de l'envelopper dans `_hashTypedDataV4( … )`.
</details>
<details><summary>💡 Indice 3 : pourquoi le message est « signature invalide » au second essai ?</summary>

Le nonce a augmenté, donc le contrat calcule une **autre** empreinte. `recover` renvoie alors une adresse sans rapport avec le propriétaire.
</details>
<details><summary>💡 Indice 4 : le nonce</summary>

`nonces[vers]++` renvoie l'ancienne valeur, puis l'augmente. Comme c'est fait avant l'envoi, la réentrance est bloquée aussi.
</details>

**Limite résiduelle** : si la clé du propriétaire est volée, toutes les signatures du voleur sont valides. Avec un nonce par bénéficiaire, Bob doit encaisser ses chèques **dans l'ordre**.

---

## 5. Déployer et faire la démonstration sur Anvil

**Terminal 1** : le réseau local. Laisse-le ouvert.
```powershell
anvil
```
**Terminal 2** : déployer les deux coffres. `0xf39F…2266` est le premier compte fictif d'Anvil.
```powershell
forge script script/Deploy.s.sol --rpc-url http://127.0.0.1:8545 --broadcast --unlocked --sender 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
```
Copie l'adresse affichée pour `VaultVulnerable` :
```powershell
$env:VAULT = "0x…adresse…"
```
Alice (deuxième compte d'Anvil) dépose 10 ETH :
```powershell
cast send $env:VAULT "deposit()" --value 10ether --unlocked --from 0x70997970C51812dc3A010C7d01b50e0d17dc79C8
```
L'attaque :
```powershell
forge script script/DemoReentrance.s.sol --rpc-url http://127.0.0.1:8545 --broadcast --unlocked --sender 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
```
```powershell
cast balance $env:VAULT --ether
```
Résultat attendu : **0**. Refais les étapes avec l'adresse de `VaultFixed` : le script s'arrête avec `echec du transfert`, et le coffre garde ses 10 ETH.

> Après un redémarrage d'Anvil, tout est effacé : il faut redéployer.

**Les autres failles** ont chacune leur script (`DeployA1`, `DeployA2`, `DeployB1`, `DeployB2`) et leurs commandes de démonstration, dans l'étape 5 des consignes.

### Montrer le front-running en direct
La consigne A2 le fait avec le vrai contrat. Voici d'abord le principe, avec deux simples paiements.

Lance Anvil **sans production automatique de blocs** : les transactions attendent dans la mempool.
```powershell
anvil --no-mining
```
Envoie d'abord une transaction avec un petit pourboire, puis une autre avec un gros, en ajoutant `--async` aux deux :
```powershell
cast send 0x70997970C51812dc3A010C7d01b50e0d17dc79C8 --value 1 --async --unlocked --from 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC --gas-price 10gwei --priority-gas-price 1gwei
```
```powershell
cast send 0x70997970C51812dc3A010C7d01b50e0d17dc79C8 --value 2 --async --unlocked --from 0x90F79bf6EB2c4f870365E785982E1f101E93b906 --gas-price 50gwei --priority-gas-price 40gwei
```
Crée le bloc, puis regarde l'ordre :
```powershell
cast rpc evm_mine
```
```powershell
cast block latest --full
```
La transaction de valeur **2**, envoyée en second, est placée **en premier**. C'est exactement ce que fait un robot.

---

## 6. Auditer avec Slither

**Pour ta partie seule**, utilise les deux commandes de l'étape 4 de ta consigne. Après la fusion, lancez l'analyse complète sur les deux versions :
```powershell
cmd /c '.venv\Scripts\slither . --filter-paths "lib|test|script|attacks|fixed" > audit\slither-avant.txt 2>&1'
```
```powershell
cmd /c '.venv\Scripts\slither . --filter-paths "lib|test|script|attacks|vulnerable" > audit\slither-apres.txt 2>&1'
```
Slither se termine avec un code d'erreur dès qu'il signale quelque chose : c'est **normal**. Ouvre les deux fichiers dans VS Code : chaque alerte commence par `Detector:`.

### Ce que Slither voit vraiment
Résultats obtenus sur les contrats du kit (Slither 0.11.6) :

| Faille | Détectée ? | Alerte |
|---|---|---|
| Réentrance | ✅ Oui | `reentrancy-eth` (High) |
| `tx.origin` | ✅ Oui | `tx-origin` (Medium) |
| Contrôle d'accès | ❌ **Non** | Rien |
| Rejeu de signature | ❌ **Non** | `arbitrary-send-eth`, sans lien direct avec le rejeu |
| Front-running | ❌ **Non** | `arbitrary-send-eth`, sans lien avec l'ordre |
| Déni de service | ❌ **Non** | Seulement `low-level-calls` (Informational) |

> 💬 **La conclusion la plus intéressante de ton rapport** : l'outil n'a reconnu que **2 failles sur 6**. Il repère des motifs dans le code ; il ne sait pas *qui devrait* avoir le droit de créer des jetons. D'où la revue manuelle et les tests.

### Classer chaque alerte
| Question | Si oui |
|---|---|
| Puis-je écrire un test qui l'exploite ? | **Confirmée** : fiche dans le rapport |
| Le code est-il protégé autrement ? | **Faux positif** : écris pourquoi |
| Est-ce seulement un conseil de style ? | **Informationnel** : une ligne suffit |

**Trois exemples sur les versions corrigées**
- `arbitrary-send-eth` sur `ChequeFixed` : **faux positif**. Le destinataire est choisi par le propriétaire, puisqu'il fait partie des données signées.
- `timestamp` sur `ChequeFixed` : **risque accepté**. Quelques secondes d'écart ne changent rien à une expiration en jours.
- `incorrect-equality` sur `EnigmeFixed` : **à justifier**. Le contrat compare des hashes, pas un solde que l'on peut manipuler.

### Donner une sévérité
| | Facile à exploiter | Difficile |
|---|---|---|
| **Perte de fonds** | Haute | Moyenne |
| **Service bloqué** | Moyenne ou haute | Faible |
| **Gêne légère** | Faible | Informationnelle |

La sévérité de Slither est un **avis général**. La vôtre dépend du contrat : justifiez-la en une phrase.

---

## 7. Fuzzing et invariants

Fichier : `test/7_FuzzInvariant.t.sol` (complet, à étudier puis à imiter).
```powershell
forge test --match-contract "FuzzTest|VaultInvariantTest"
```

| | Test classique | Fuzzing | Invariant |
|---|---|---|---|
| Ce que tu écris | Un cas précis | Une règle, avec des **paramètres** | Une règle **toujours** vraie |
| Ce que Forge choisit | Rien | Les valeurs (256 essais) | Les valeurs **et la suite d'appels** |
| Exemple | Déposer 10, retirer 10 | Déposer `x`, retirer, récupérer `x` | Coffre = somme des soldes |

`bound(x, min, max)` ramène une valeur dans un intervalle utile. Le **handler** limite les appels au hasard à des actions qui ont un sens.

**Vérifie que ton test sert à quelque chose** : casse volontairement le contrat. Par exemple, dans `VaultFixed`, commente `balances[msg.sender] = 0;` et relance. L'**invariant** devient rouge, mais le **fuzzing du dépôt reste vert** : il vérifie l'argent reçu, pas le solde noté. Un test vert ne prouve que ce qu'il vérifie. Exercice : ajoute-lui la vérification qui manque. Remets ensuite la ligne.

**À faire** : chaque partie a son test supplémentaire, dans `test/A1_Extra.t.sol`, `A2_Extra`, `B1_Extra` et `B2_Extra`. Pour A1, c'est un invariant sur `EnchereFixed`.
<details><summary>💡 Indice</summary>

Le solde du contrat est égal à l'offre actuelle, plus la somme de tout ce qui reste à rembourser.
</details>

---

## 8. Le rapport d'audit

Chacun remplit d'abord sa fiche dans `docs/parties/`. À la fusion, on les réunit dans `docs/RAPPORT_AUDIT.md`. Un bon rapport fait 10 à 15 pages.

| Section | Contenu | Longueur |
|---|---|---|
| Résumé | Combien de failles, les plus graves, conclusion | ½ page |
| Périmètre et méthode | Contrats, versions des outils, règles de sécurité | 1 page |
| **Six fiches** | Description, sévérité, impact, cause racine, preuve, correctif, validation, limites | 1 à 1½ page chacune |
| Résultats Slither | Tableau classé : confirmé, faux positif, informationnel | 1 page |
| Limites | Ce que vos tests ne prouvent pas | ½ page |

**Décrire l'impact avec des chiffres** : « un attaquant qui dépose 1 ETH retire 11 ETH » vaut mieux que « le contrat n'est pas sûr ».
**Trouver la cause racine** : demande « pourquoi ? » jusqu'à arriver à une règle oubliée. « L'argent est volé » est l'impact ; « le solde est mis à jour après l'appel externe » est la cause.

---

## 9. La soutenance

### Démonstration en 8 minutes
| Temps | Action | Phrase clé |
|---|---|---|
| 1 min | Schéma du laboratoire | « Tout est local, avec des fonds fictifs » |
| 2 min | Déployer sur Anvil, déposer 10 ETH, attaquer | « Le coffre passe de 10 à 0 » |
| 1 min | Montrer la ligne fautive | « L'envoi est avant la mise à jour » |
| 1 min | Montrer la correction (`git diff --no-index` entre les deux fichiers) | « On note d'abord, on paie ensuite » |
| 1 min | Relancer l'attaque et les tests | « L'attaque est annulée, l'usage normal marche » |
| 1 min | Slither avant et après | « 2 failles sur 6 : l'outil ne suffit pas » |
| 1 min | Limites | « Nos tests ne prouvent pas l'absence de bug » |

**Plan B** : enregistre une vidéo de la démo. Prépare les commandes dans un fichier texte à copier.

### Questions probables
<details><summary>1. Pourquoi <code>nonReentrant</code> si l'ordre des lignes est déjà correct ?</summary>

Deux barrières valent mieux qu'une : si quelqu'un ajoute plus tard une fonction qui partage le solde, le verrou protège encore. Il coûte un peu de gaz.
</details>
<details><summary>2. Solidity 0.8 protège-t-il de la réentrance ?</summary>

Non. Il vérifie les dépassements d'entiers. Dans notre coffre, le solde est mis à **zéro**, sans soustraction : rien ne déborde et l'attaque réussit.
</details>
<details><summary>3. Pourquoi ne pas utiliser <code>transfer</code>, limité à 2 300 gaz ?</summary>

Cette limite peut bloquer des destinataires légitimes, et le coût des opérations peut changer. La protection doit venir de l'ordre des opérations.
</details>
<details><summary>4. Vos tests passent tous. Le contrat est-il sûr ?</summary>

Non. Ils montrent que les attaques **testées** échouent. Le fuzzing élargit la recherche, sans rien prouver.
</details>
<details><summary>5. Pourquoi un réseau local et pas Sepolia ?</summary>

Le sujet l'impose. C'est aussi gratuit, rapide, reproductible, et aucun contrat tiers n'est touché.
</details>
<details><summary>6. Comment corriger un contrat déjà déployé ?</summary>

On ne modifie pas son code. On déploie une nouvelle version et on migre, sauf si un mécanisme de mise à jour avait été prévu.
</details>
<details><summary>7. Quelle différence entre le nonce d'un compte et celui de votre chèque ?</summary>

Le premier est géré par Ethereum et protège les **transactions**. Le second est géré par notre contrat et protège des **messages signés** hors chaîne.
</details>

---

## 10. Plan de travail et contrôle final

| Semaine | Travail | Mode | Terminé quand… |
|---|---|---|---|
| 1 | Base commune, installation, réentrance (parties 1 à 3) | Ensemble | Les 3 tests de réentrance passent chez **chaque** membre, et chacun explique l'attaque |
| 2 à 4 | Attaque, correction et tests de sa sous-partie | Seul | Ses tests sont verts |
| 5 | Slither, test supplémentaire, fiche, démonstration | Seul | Sa liste de contrôle est cochée |
| 6 | Relecture en binôme et fusion | Par deux, puis ensemble | 30 tests verts, aucun `TODO` |
| 7 | Rapport, `REPRODUCTION.md` | Ensemble | Un camarade d'une **autre** équipe réussit à tout rejouer |
| 8 | Soutenance | Ensemble | Deux répétitions chronométrées |

**Moins de temps ?** Raccourcis les semaines 2 à 4, mais ne saute ni la relecture ni le rapport : écris ta fiche dès que tes tests passent.

**Avant de rendre**
- [ ] `forge test` : tout est vert, aucun `SKIP`, aucun `TODO` restant dans `src/` et `test/`
- [ ] Les deux versions de chaque contrat sont dans le dépôt
- [ ] `slither-avant.txt` et `slither-apres.txt` existent, et chaque alerte est classée
- [ ] Le dépôt, cloné dans un dossier **neuf**, fonctionne en suivant `REPRODUCTION.md`
- [ ] Six fiches dans le rapport, avec des limites honnêtes
- [ ] Aucune vraie clé privée dans le dépôt, ni dans son historique

⬅️ [Accueil du dépôt](../README.md) · [Règles de l'équipe](../CONTRIBUER.md)
