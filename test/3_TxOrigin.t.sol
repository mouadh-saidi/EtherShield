// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {WalletVulnerable} from "../src/vulnerable/WalletVulnerable.sol";
import {WalletFixed} from "../src/fixed/WalletFixed.sol";
import {PiegeTxOrigin} from "../src/attacks/PiegeTxOrigin.sol";

contract TxOriginTest is Test {
    address proprietaire = makeAddr("proprietaire");
    address pirate = makeAddr("pirate");

    // Lance avant chaque test : le proprietaire a 10 ETH.
    function setUp() public {
        vm.deal(proprietaire, 10 ether);
    }

    // AVANT : le piege vide le portefeuille.
    function test_Avant_LePiegeVideLePortefeuille() public {
        // 1. Preparer : le portefeuille avec 10 ETH, puis le piege du pirate
        vm.prank(proprietaire);
        WalletVulnerable w = new WalletVulnerable{value: 10 ether}();
        vm.prank(pirate);
        PiegeTxOrigin piege = new PiegeTxOrigin(address(w));

        // 2. Agir : le proprietaire clique sur le cadeau
        // prank(a, b) : a = msg.sender, b = tx.origin
        vm.prank(proprietaire, proprietaire);
        piege.reclamerCadeau();

        // 3. Verifier : le pirate a tout pris
        assertEq(address(w).balance, 0);
        assertEq(pirate.balance, 10 ether);
    }

    // APRES : le meme piege est refuse.
    function test_Apres_LePiegeEstRefuse() public {
        // 1. Preparer
        vm.prank(proprietaire);
        WalletFixed w = new WalletFixed{value: 10 ether}();
        vm.prank(pirate);
        PiegeTxOrigin piege = new PiegeTxOrigin(address(w));

        // 2. Agir : le proprietaire clique, mais msg.sender = le piege
        vm.prank(proprietaire, proprietaire);
        vm.expectRevert("pas proprietaire");
        piege.reclamerCadeau();

        // 3. Verifier : l'argent est toujours la
        assertEq(address(w).balance, 10 ether);
        assertEq(pirate.balance, 0);
    }

    // APRES : le proprietaire peut toujours envoyer son argent.
    function test_Apres_UsageNormal() public {
        address ami = makeAddr("ami");

        vm.startPrank(proprietaire);
        WalletFixed w = new WalletFixed{value: 10 ether}();
        w.envoyer(payable(ami), 1 ether);
        vm.stopPrank();

        assertEq(address(w).balance, 9 ether);
        assertEq(ami.balance, 1 ether);
    }
}
