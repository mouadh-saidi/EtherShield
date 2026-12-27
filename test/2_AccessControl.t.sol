// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {TokenVulnerable} from "../src/vulnerable/TokenVulnerable.sol";
import {TokenFixed} from "../src/fixed/TokenFixed.sol";

contract AccessControlTest is Test {
    address admin = makeAddr("admin");
    address minter = makeAddr("minter");
    address pirate = makeAddr("pirate");

    function test_Avant_PirateModifieLesParametres() public {
        TokenVulnerable t = new TokenVulnerable();
        vm.startPrank(pirate);
        // TODO 2.1 : le pirate met les frais a 10 000, puis se cree 1 000 000 de jetons
        vm.stopPrank();

        assertEq(t.fraisBps(), 10_000, "frais portes a 100 %");
        assertEq(t.balanceOf(pirate), 1_000_000 ether, "jetons crees gratuitement");
    }

    function test_Apres_PirateRefuse() public {
        TokenFixed t = new TokenFixed(admin);
        bytes32 roleMint = t.MINTER_ROLE();
        bytes32 roleFrais = t.FRAIS_ROLE();

        vm.startPrank(pirate);
        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, pirate, roleFrais)
        );
        t.setFrais(10_000);
        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, pirate, roleMint)
        );
        t.mint(pirate, 1 ether);
        vm.stopPrank();

        assertEq(t.fraisBps(), 100);
        assertEq(t.balanceOf(pirate), 0);
    }

    function test_Apres_ChaqueRoleASaLimite() public {
        TokenFixed t = new TokenFixed(admin);
        bytes32 roleMint = t.MINTER_ROLE();
        bytes32 roleFrais = t.FRAIS_ROLE();

        vm.startPrank(admin);
        t.grantRole(roleMint, minter);
        t.grantRole(roleFrais, admin);
        t.setFrais(500);
        vm.expectRevert(bytes("frais trop eleves"));
        t.setFrais(1_001);
        vm.stopPrank();

        vm.startPrank(minter);
        t.mint(minter, 5 ether);
        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, minter, roleFrais)
        );
        t.setFrais(1);
        vm.stopPrank();

        assertEq(t.balanceOf(minter), 5 ether);
        assertEq(t.fraisBps(), 500);
    }
}
