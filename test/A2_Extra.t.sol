// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EnigmeFixed} from "../src/fixed/EnigmeFixed.sol";

/// Partie A2 : test supplementaire. Il s'affiche [SKIP] tant que vm.skip(true) est la.
contract ExtraA2Test is Test {
    /// TODO A2.1 : Alice s'engage. Une adresse quelconque copie son engagement, attend,
    /// puis revele la bonne reponse avec le sel d'Alice : elle doit etre refusee.
    function testFuzz_PersonneNUtiliseLEngagementDAlice(address autre, bytes32 sel) public {
        vm.skip(true); // a supprimer
        // Pense a exclure Alice : vm.assume(autre != alice)
    }
}
