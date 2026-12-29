// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EnigmeFixed} from "../src/fixed/EnigmeFixed.sol";

/// Partie A2 : fuzzing. Forge lance le test 256 fois avec des adresses et des sels au hasard.
contract ExtraA2Test is Test {
    address alice = makeAddr("alice");

    /// A2.1 : une autre adresse ne peut pas utiliser l'engagement d'Alice.
    function testFuzz_PersonneNUtiliseLEngagementDAlice(address autre, bytes32 sel) public {
        vm.assume(autre != alice); // toutes les adresses, sauf Alice

        // 1. Preparer : Alice s'engage, l'autre copie son engagement, puis deux blocs passent
        EnigmeFixed e = new EnigmeFixed{value: 10 ether}(keccak256("merkle"));
        bytes32 h = e.calculer(alice, "merkle", sel);
        vm.prank(alice);
        e.engager(h);
        vm.prank(autre);
        e.engager(h);
        vm.roll(block.number + 2);

        // 2. Agir : l'autre revele la bonne reponse avec le sel d'Alice
        vm.prank(autre);
        vm.expectRevert("engagement different");
        e.reveler("merkle", sel);

        // 3. Verifier : rien n'a bouge, et Alice peut encore gagner
        assertEq(address(e).balance, 10 ether);
        vm.prank(alice);
        e.reveler("merkle", sel);
        assertEq(e.gagnant(), alice);
        assertEq(alice.balance, 10 ether);
    }
}
