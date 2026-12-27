// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EnigmeVulnerable} from "../src/vulnerable/EnigmeVulnerable.sol";
import {EnigmeFixed} from "../src/fixed/EnigmeFixed.sol";

/// L'ordre des appels dans le test represente l'ordre des transactions dans le bloc.
contract FrontRunningTest is Test {
    address alice = makeAddr("alice");
    address pirate = makeAddr("pirate");
    string constant REPONSE = "merkle";
    bytes32 constant SEL = keccak256("sel secret d'Alice");

    function test_Avant_LePiratePasseDevant() public {
        EnigmeVulnerable e = new EnigmeVulnerable{value: 10 ether}(keccak256(bytes(REPONSE)));
        // Alice a envoye sa reponse. Le pirate la lit dans la mempool et paie plus de frais.
        // TODO 5.1 : le pirate envoie la meme reponse avant elle
        vm.prank(alice);
        vm.expectRevert(bytes("deja gagne"));
        e.repondre(REPONSE);

        assertEq(pirate.balance, 10 ether);
        assertEq(alice.balance, 0);
    }

    function test_Apres_CopierNeSertARien() public {
        EnigmeFixed e = new EnigmeFixed{value: 10 ether}(keccak256(bytes(REPONSE)));
        bytes32 h = e.calculer(alice, REPONSE, SEL);

        vm.prank(alice);
        e.engager(h);
        vm.prank(pirate);
        e.engager(h); // le pirate copie l'engagement
        vm.roll(block.number + 2); // deux blocs plus tard

        // Alice revele. Le pirate voit la reponse et le sel, et passe devant.
        vm.startPrank(pirate);
        vm.expectRevert(bytes("engagement different"));
        e.reveler(REPONSE, SEL);
        // Il tente un nouvel engagement correct : il doit attendre.
        e.engager(e.calculer(pirate, REPONSE, SEL));
        vm.expectRevert(bytes("trop tot"));
        e.reveler(REPONSE, SEL);
        vm.stopPrank();

        vm.prank(alice);
        e.reveler(REPONSE, SEL);
        assertEq(alice.balance, 10 ether);
        assertEq(e.gagnant(), alice);
    }
}
