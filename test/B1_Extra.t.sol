// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {TokenFixed} from "../src/fixed/TokenFixed.sol";
import {WalletFixed} from "../src/fixed/WalletFixed.sol";

/// Partie B1 : tests supplementaires. Ils s'affichent [SKIP] tant que vm.skip(true) est la.
contract ExtraB1Test is Test {
    /// TODO B1.1 : une adresse quelconque, sans role, ne peut ni changer les frais ni creer des jetons.
    function testFuzz_SansRoleRefuse(address inconnu, uint256 valeur) public {
        vm.skip(true); // a supprimer
        // Pense a exclure l'administrateur, et a verifier que rien n'a change.
    }

    /// TODO B1.2 : une adresse quelconque, sauf le proprietaire, ne peut pas vider le portefeuille.
    function testFuzz_SeulLeProprietaireEnvoie(address inconnu, uint96 montant) public {
        vm.skip(true); // a supprimer
    }
}
