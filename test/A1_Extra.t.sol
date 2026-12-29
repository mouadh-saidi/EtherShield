// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EnchereFixed} from "../src/fixed/EnchereFixed.sol";
import {CoffreTransfertVulnerable} from "../src/vulnerable/CoffreTransfertVulnerable.sol";
import {CoffreTransfertFixed} from "../src/fixed/CoffreTransfertFixed.sol";
import {AttaqueTransfert} from "../src/attacks/AttaqueTransfert.sol";

/// Partie A1 : variante de la reentrance. L'attaque passe par une autre fonction du coffre.
contract ExtraA1Test is Test {
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    // Lance avant chaque test : Alice a 10 ETH.
    function setUp() public {
        vm.deal(alice, 10 ether);
    }

    // AVANT : withdraw() a un verrou, mais le coffre est vide quand meme.
    function test_Avant_VarianteReentrance() public {
        // 1. Preparer : Alice depose 10 ETH
        CoffreTransfertVulnerable c = new CoffreTransfertVulnerable();
        vm.prank(alice);
        c.deposit{value: 10 ether}();
        AttaqueTransfert a = new AttaqueTransfert(address(c));

        // 2. Agir : une mise de 1 ETH
        a.attaquer{value: 1 ether}();

        // 3. Verifier : 1 ETH mise + 10 ETH voles
        assertEq(address(c).balance, 0);
        assertEq(address(a).balance, 11 ether);
        assertEq(c.balances(alice), 10 ether); // Alice a encore un solde, mais plus d'argent
    }

    // APRES : transferer() a le meme verrou, l'attaque est annulee.
    function test_Apres_VarianteReentrance() public {
        // 1. Preparer
        CoffreTransfertFixed c = new CoffreTransfertFixed();
        vm.prank(alice);
        c.deposit{value: 10 ether}();
        AttaqueTransfert a = new AttaqueTransfert(address(c));

        // 2. Agir
        vm.expectRevert("echec du transfert");
        a.attaquer{value: 1 ether}();

        // 3. Verifier : l'argent d'Alice est toujours la
        assertEq(address(c).balance, 10 ether);
    }

    // APRES : on peut toujours transferer et retirer normalement.
    function test_Apres_VarianteUsageNormal() public {
        CoffreTransfertFixed c = new CoffreTransfertFixed();
        vm.startPrank(alice);
        c.deposit{value: 10 ether}();
        c.transferer(bob, 4 ether);
        c.withdraw();
        vm.stopPrank();
        vm.prank(bob);
        c.withdraw();

        assertEq(alice.balance, 6 ether);
        assertEq(bob.balance, 4 ether);
        assertEq(address(c).balance, 0);
    }
}

/// Le handler limite les actions aleatoires a des actions utiles (modele : VaultHandler, test 7).
contract EnchereHandler is Test {
    EnchereFixed public enchere;
    address[3] public acteurs = [address(0xA11CE), address(0xB0B), address(0xCA401)];

    constructor(EnchereFixed e) {
        enchere = e;
    }

    // Un acteur propose un peu plus que l'offre actuelle.
    function encherir(uint256 i, uint96 plus) external {
        address a = acteurs[i % 3];
        uint256 montant = enchere.offre() + bound(plus, 1, 10 ether);
        vm.deal(a, montant);
        vm.prank(a);
        enchere.encherir{value: montant}();
    }

    // Un acteur retire ce qu'on lui doit, s'il y a quelque chose.
    function retirer(uint256 i) external {
        address a = acteurs[i % 3];
        if (enchere.aRembourser(a) == 0) return;
        vm.prank(a);
        enchere.retirer();
    }

    function sommeARembourser() external view returns (uint256 s) {
        for (uint256 i = 0; i < 3; i++) {
            s += enchere.aRembourser(acteurs[i]);
        }
    }
}

/// Partie A1 : invariant. Forge appelle encherir() et retirer() au hasard, 64 fois 50 appels.
contract ExtraA1InvariantTest is Test {
    EnchereFixed enchere;
    EnchereHandler handler;

    function setUp() public {
        enchere = new EnchereFixed();
        handler = new EnchereHandler(enchere);
        targetContract(address(handler));
    }

    /// Toujours vrai : solde du contrat = meilleure offre + tout ce qui reste a rembourser.
    function invariant_LEnchereDoitTout() public view {
        assertEq(address(enchere).balance, enchere.offre() + handler.sommeARembourser());
    }
}
