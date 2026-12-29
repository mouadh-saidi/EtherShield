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

    // Enigme corrigee avec 10 ETH a gagner.
    function nouvelleEnigme() internal returns (EnigmeFixed) {
        return new EnigmeFixed{value: 10 ether}(keccak256(bytes(REPONSE)));
    }

    // AVANT : le pirate copie la reponse d'Alice et passe devant.
    function test_Avant_LePiratePasseDevant() public {
        // 1. Preparer : une enigme avec 10 ETH a gagner
        EnigmeVulnerable e = new EnigmeVulnerable{value: 10 ether}(keccak256(bytes(REPONSE)));

        // 2. Agir : Alice a envoye sa reponse. Le pirate la lit dans la mempool et paie plus de frais.
        vm.prank(pirate);
        e.repondre(REPONSE); // executee en premier
        vm.prank(alice);
        vm.expectRevert("deja gagne");
        e.repondre(REPONSE); // trop tard

        // 3. Verifier : le pirate a tout pris
        assertEq(e.gagnant(), pirate);
        assertEq(pirate.balance, 10 ether);
        assertEq(alice.balance, 0);
    }

    // APRES : copier l'engagement ou la reponse ne sert a rien.
    function test_Apres_CopierNeSertARien() public {
        // 1. Preparer : Alice s'engage, et le pirate copie son engagement
        EnigmeFixed e = nouvelleEnigme();
        bytes32 h = e.calculer(alice, REPONSE, SEL);
        vm.prank(alice);
        e.engager(h);
        vm.prank(pirate);
        e.engager(h);
        vm.roll(block.number + 2); // deux blocs plus tard

        // 2. Agir : Alice revele. Le pirate voit la reponse et le sel, et passe devant.
        bytes32 hPirate = e.calculer(pirate, REPONSE, SEL);
        vm.startPrank(pirate);
        vm.expectRevert("engagement different");
        e.reveler(REPONSE, SEL);
        // Il prend un nouvel engagement, correct cette fois : il doit attendre.
        e.engager(hPirate);
        vm.expectRevert("trop tot");
        e.reveler(REPONSE, SEL);
        vm.stopPrank();
        vm.prank(alice);
        e.reveler(REPONSE, SEL);

        // 3. Verifier : Alice a gagne
        assertEq(e.gagnant(), alice);
        assertEq(alice.balance, 10 ether);
        assertEq(pirate.balance, 0);
    }

    // APRES : on ne peut pas reveler sans s'etre engage avant.
    function test_Apres_SansEngagementRefuse() public {
        EnigmeFixed e = nouvelleEnigme();

        vm.prank(pirate);
        vm.expectRevert("aucun engagement");
        e.reveler(REPONSE, SEL);

        assertEq(address(e).balance, 10 ether);
    }

    // APRES : une mauvaise reponse ne gagne pas, meme avec un engagement correct.
    function test_Apres_MauvaiseReponseRefusee() public {
        EnigmeFixed e = nouvelleEnigme();
        bytes32 h = e.calculer(alice, "bitcoin", SEL);
        vm.prank(alice);
        e.engager(h);
        vm.roll(block.number + 2);

        vm.prank(alice);
        vm.expectRevert("mauvaise reponse");
        e.reveler("bitcoin", SEL);

        assertEq(e.gagnant(), address(0));
    }
}
