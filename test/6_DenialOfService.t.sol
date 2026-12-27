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

    function setUp() public {
        bloqueur = new BloqueurEnchere();
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
    }

    function test_Avant_LEnchereEstBloquee() public {
        EnchereVulnerable e = new EnchereVulnerable();
        bloqueur.encherir{value: 1 ether}(address(e));

        vm.prank(alice);
        vm.expectRevert(bytes("remboursement impossible"));
        e.encherir{value: 50 ether}();

        assertEq(e.meilleur(), address(bloqueur), "gagnant pour toujours avec 1 ETH");
    }

    function test_Apres_LEnchereContinue() public {
        EnchereFixed e = new EnchereFixed();
        bloqueur.encherir{value: 1 ether}(address(e));
        vm.prank(alice);
        e.encherir{value: 2 ether}();
        assertEq(e.meilleur(), alice);
        assertEq(e.aRembourser(address(bloqueur)), 1 ether);
    }

    function test_Apres_LePerdantEstRembourse() public {
        EnchereFixed e = new EnchereFixed();
        vm.prank(alice);
        e.encherir{value: 2 ether}();
        vm.prank(bob);
        e.encherir{value: 3 ether}();

        vm.startPrank(alice);
        e.retirer();
        assertEq(alice.balance, 100 ether);
        vm.expectRevert(bytes("rien a retirer"));
        e.retirer();
        vm.stopPrank();
        assertEq(address(e).balance, 3 ether);
    }
}
