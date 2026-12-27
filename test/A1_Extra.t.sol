// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EnchereFixed} from "../src/fixed/EnchereFixed.sol";

/// Partie A1 : tests supplementaires. Ils s'affichent [SKIP] tant que vm.skip(true) est la.
contract ExtraA1Test is Test {
    /// TODO A1.1 : ecrire ta propre variante de la reentrance.
    /// Piste : un coffre avec withdraw() ET transferer(vers, montant). Pendant withdraw(),
    /// l'attaquant ne rappelle pas withdraw() : il appelle transferer() vers un complice.
    /// Cree toi-meme les trois contrats : src/vulnerable/, src/fixed/ et src/attacks/.
    function test_Avant_VarianteReentrance() public {
        vm.skip(true); // a supprimer
    }

    function test_Apres_VarianteReentrance() public {
        vm.skip(true); // a supprimer
    }
}

/// Le handler limite les actions aleatoires a des actions utiles (modele : VaultHandler, test 7).
contract EnchereHandler is Test {
    EnchereFixed public enchere;
    address[3] public acteurs = [address(0xA11CE), address(0xB0B), address(0xCA401)];

    constructor(EnchereFixed e) {
        enchere = e;
    }

    function encherir(uint256 i, uint96 plus) external {
        // TODO A1.2 : un acteur propose un peu plus que l'offre actuelle
    }

    function retirer(uint256 i) external {
        // TODO A1.3 : un acteur retire ce qu'on lui doit, s'il y a quelque chose
    }

    function sommeARembourser() external view returns (uint256 s) {
        for (uint256 i = 0; i < 3; i++) {
            s += enchere.aRembourser(acteurs[i]);
        }
    }
}

contract ExtraA1InvariantTest is Test {
    EnchereFixed enchere;
    EnchereHandler handler;

    function setUp() public {
        vm.skip(true); // a supprimer
        enchere = new EnchereFixed();
        handler = new EnchereHandler(enchere);
        targetContract(address(handler));
    }

    function invariant_LEnchereDoitTout() public view {
        // TODO A1.4 : solde du contrat = meilleure offre + tout ce qui reste a rembourser
    }
}
