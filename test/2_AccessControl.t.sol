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

    // Le prochain appel doit etre refuse, car "qui" n'a pas le role demande.
    function attendreRefus(address qui, bytes32 role) internal {
        vm.expectRevert(abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, qui, role));
    }

    // AVANT : l'attaque reussit.
    function test_Avant_PirateModifieLesParametres() public {
        // 1. Preparer
        TokenVulnerable t = new TokenVulnerable();

        // 2. Agir : le pirate appelle les deux fonctions
        vm.startPrank(pirate);
        t.setFrais(10_000); // 100 % de frais
        t.mint(pirate, 1_000_000 ether); // 1 000 000 de jetons gratuits
        vm.stopPrank();

        // 3. Verifier
        assertEq(t.fraisBps(), 10_000);
        assertEq(t.balanceOf(pirate), 1_000_000 ether);
    }

    // APRES : la meme attaque est refusee.
    function test_Apres_PirateRefuse() public {
        // 1. Preparer
        TokenFixed t = new TokenFixed(admin);
        bytes32 roleFrais = t.FRAIS_ROLE();
        bytes32 roleMint = t.MINTER_ROLE();

        // 2. Agir : les deux appels sont refuses
        vm.startPrank(pirate);
        attendreRefus(pirate, roleFrais);
        t.setFrais(10_000);
        attendreRefus(pirate, roleMint);
        t.mint(pirate, 1_000_000 ether);
        vm.stopPrank();

        // 3. Verifier : rien n'a change
        assertEq(t.fraisBps(), 100);
        assertEq(t.balanceOf(pirate), 0);
    }

    // APRES : avec le bon role ca marche, mais chaque role a sa limite.
    function test_Apres_ChaqueRoleASaLimite() public {
        // 1. Preparer : l'admin distribue les roles
        TokenFixed t = new TokenFixed(admin);
        bytes32 roleFrais = t.FRAIS_ROLE();
        bytes32 roleMint = t.MINTER_ROLE();
        vm.startPrank(admin);
        t.grantRole(roleMint, minter);
        t.grantRole(roleFrais, admin);

        // 2. L'admin change les frais, mais pas au-dessus de 10 %
        t.setFrais(500);
        vm.expectRevert("frais trop eleves");
        t.setFrais(1_001);
        vm.stopPrank();

        // 3. Le minter cree des jetons, mais ne touche pas aux frais
        vm.startPrank(minter);
        t.mint(minter, 5 ether);
        attendreRefus(minter, roleFrais);
        t.setFrais(1);
        vm.stopPrank();

        // 4. Verifier
        assertEq(t.fraisBps(), 500);
        assertEq(t.balanceOf(minter), 5 ether);
    }
}
