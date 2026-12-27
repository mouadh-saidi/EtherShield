// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VaultVulnerable} from "../src/vulnerable/VaultVulnerable.sol";
import {VaultFixed} from "../src/fixed/VaultFixed.sol";
import {AttaqueReentrance} from "../src/attacks/AttaqueReentrance.sol";

contract ReentrancyTest is Test {
    address alice = makeAddr("alice");

    function setUp() public {
        vm.deal(alice, 10 ether); // fonds fictifs
    }

    function test_Avant_AttaqueVideLeCoffre() public {
        VaultVulnerable vault = new VaultVulnerable();
        vm.prank(alice);
        vault.deposit{value: 10 ether}();

        AttaqueReentrance a = new AttaqueReentrance(address(vault));
        a.attaquer{value: 1 ether}();

        assertEq(address(vault).balance, 0, "le coffre devrait etre vide");
        assertEq(address(a).balance, 11 ether, "1 ETH mise + 10 ETH voles");
    }

    function test_Apres_AttaqueBloquee() public {
        VaultFixed vault = new VaultFixed();
        vm.prank(alice);
        vault.deposit{value: 10 ether}();

        AttaqueReentrance a = new AttaqueReentrance(address(vault));
        vm.expectRevert(bytes("echec du transfert"));
        a.attaquer{value: 1 ether}();

        assertEq(address(vault).balance, 10 ether, "les fonds d'Alice sont intacts");
    }

    function test_Apres_UsageNormal() public {
        VaultFixed vault = new VaultFixed();
        vm.startPrank(alice);
        vault.deposit{value: 10 ether}();
        vault.withdraw();
        vm.stopPrank();
        assertEq(alice.balance, 10 ether);
        assertEq(vault.balances(alice), 0);
    }
}
