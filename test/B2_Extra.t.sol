// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ChequeFixed} from "../src/fixed/ChequeFixed.sol";

/// Partie B2 : fuzzing. Forge lance le test 256 fois avec des montants au hasard.
contract ExtraB2Test is Test {
    /// B2.1 : le proprietaire signe un cheque de 1 ETH. Bob ne peut pas changer le montant.
    function testFuzz_ChangerLeMontantInvalideLaSignature(uint256 autreMontant) public {
        vm.assume(autreMontant != 1 ether); // tous les montants, sauf le vrai

        // 1. Preparer : un contrat avec 10 ETH et un cheque signe de 1 ETH
        (address proprietaire, uint256 cle) = makeAddrAndKey("proprietaire");
        address payable bob = payable(makeAddr("bob"));
        uint256 expiration = block.timestamp + 1 days;
        vm.deal(address(this), 10 ether);
        ChequeFixed c = new ChequeFixed{value: 10 ether}(proprietaire);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(cle, c.empreinte(bob, 1 ether, 0, expiration));

        // 2. Agir : Bob presente le cheque avec un autre montant
        vm.prank(bob);
        vm.expectRevert("signature invalide");
        c.encaisser(bob, autreMontant, expiration, abi.encodePacked(r, s, v));

        // 3. Verifier : rien n'a bouge
        assertEq(address(c).balance, 10 ether);
        assertEq(c.nonces(bob), 0);
    }
}
