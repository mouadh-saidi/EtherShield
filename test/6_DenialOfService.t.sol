// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EnchereVulnerable} from "../src/vulnerable/EnchereVulnerable.sol";
import {EnchereFixed} from "../src/fixed/EnchereFixed.sol";
import {BloqueurEnchere} from "../src/attacks/BloqueurEnchere.sol";

contract DenialOfServiceTest is Test {
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    BloqueurEnchere bloqueur;

    // Lance avant chaque test : le bloqueur est pret, Alice et Bob ont 100 ETH.
    function setUp() public {
        bloqueur = new BloqueurEnchere();
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
    }

    // AVANT : le bloqueur gagne pour toujours avec 1 ETH.
    function test_Avant_LEnchereEstBloquee() public {
        // 1. Preparer : le bloqueur encherit en premier
        EnchereVulnerable e = new EnchereVulnerable();
        bloqueur.encherir{value: 1 ether}(address(e));

        // 2. Agir : Alice propose 50 fois plus, mais son offre est annulee
        vm.prank(alice);
        vm.expectRevert("remboursement impossible");
        e.encherir{value: 50 ether}();

        // 3. Verifier
        assertEq(e.meilleur(), address(bloqueur));
        assertEq(e.offre(), 1 ether);
    }

    // APRES : la meme attaque ne bloque plus rien.
    function test_Apres_LEnchereContinue() public {
        // 1. Preparer
        EnchereFixed e = new EnchereFixed();
        bloqueur.encherir{value: 1 ether}(address(e));

        // 2. Agir : l'offre d'Alice est acceptee
        vm.prank(alice);
        e.encherir{value: 2 ether}();

        // 3. Verifier : la dette du bloqueur est notee, pas envoyee
        assertEq(e.meilleur(), alice);
        assertEq(e.aRembourser(address(bloqueur)), 1 ether);
    }

    // APRES : un perdant honnete recupere son argent, une seule fois.
    function test_Apres_LePerdantEstRembourse() public {
        // 1. Preparer : Bob depasse Alice
        EnchereFixed e = new EnchereFixed();
        vm.prank(alice);
        e.encherir{value: 2 ether}();
        vm.prank(bob);
        e.encherir{value: 3 ether}();

        // 2. Agir : Alice retire, puis essaie une deuxieme fois
        vm.startPrank(alice);
        e.retirer();
        vm.expectRevert("rien a retirer");
        e.retirer();
        vm.stopPrank();

        // 3. Verifier
        assertEq(alice.balance, 100 ether);
        assertEq(address(e).balance, 3 ether);
    }

    // APRES : Alice est depassee deux fois, on lui doit la somme des deux offres (+= et pas =).
    function test_Apres_DeuxDettesSAdditionnent() public {
        EnchereFixed e = new EnchereFixed();
        vm.prank(alice);
        e.encherir{value: 1 ether}();
        vm.prank(bob);
        e.encherir{value: 2 ether}();
        vm.prank(alice);
        e.encherir{value: 3 ether}();
        vm.prank(bob);
        e.encherir{value: 4 ether}();

        assertEq(e.aRembourser(alice), 4 ether); // 1 + 3
        vm.prank(alice);
        e.retirer();
        assertEq(alice.balance, 100 ether);
    }
}
