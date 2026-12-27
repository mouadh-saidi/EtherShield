// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ChequeFixed} from "../src/fixed/ChequeFixed.sol";

/// Partie B2 : test supplementaire. Il s'affiche [SKIP] tant que vm.skip(true) est la.
contract ExtraB2Test is Test {
    /// TODO B2.1 : le proprietaire signe un cheque de 1 ETH. Bob change le montant :
    /// quel que soit le nouveau montant, l'encaissement est refuse.
    function testFuzz_ChangerLeMontantInvalideLaSignature(uint256 autreMontant) public {
        vm.skip(true); // a supprimer
        // Pense a exclure le vrai montant : vm.assume(autreMontant != 1 ether)
    }
}
