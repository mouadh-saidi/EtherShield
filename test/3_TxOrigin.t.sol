// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {WalletVulnerable} from "../src/vulnerable/WalletVulnerable.sol";
import {WalletFixed} from "../src/fixed/WalletFixed.sol";
import {PiegeTxOrigin} from "../src/attacks/PiegeTxOrigin.sol";

contract TxOriginTest is Test {
    address owner = makeAddr("owner");
    address pirate = makeAddr("pirate");

    function setUp() public {
        vm.deal(owner, 10 ether);
    }

    function test_Avant_LePiegeVideLePortefeuille() public {
        vm.prank(owner);
        WalletVulnerable w = new WalletVulnerable{value: 10 ether}();
        vm.prank(pirate);
        PiegeTxOrigin piege = new PiegeTxOrigin(address(w));

        // Deux adresses : msg.sender ET tx.origin valent owner pour cet appel.
        vm.prank(owner, owner);
        piege.reclamerCadeau();

        assertEq(address(w).balance, 0);
        assertEq(pirate.balance, 10 ether);
    }

    function test_Apres_LePiegeEstRefuse() public {
        vm.prank(owner);
        WalletFixed w = new WalletFixed{value: 10 ether}();
        vm.prank(pirate);
        PiegeTxOrigin piege = new PiegeTxOrigin(address(w));

        vm.prank(owner, owner);
        vm.expectRevert(bytes("pas owner"));
        piege.reclamerCadeau();

        assertEq(address(w).balance, 10 ether);
    }

    function test_Apres_UsageNormal() public {
        vm.startPrank(owner);
        WalletFixed w = new WalletFixed{value: 10 ether}();
        w.envoyer(payable(pirate), 1 ether);
        vm.stopPrank();
        assertEq(address(w).balance, 9 ether);
    }
}
