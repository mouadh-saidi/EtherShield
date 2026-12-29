// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {ChequeVulnerable} from "../src/vulnerable/ChequeVulnerable.sol";
import {ChequeFixed} from "../src/fixed/ChequeFixed.sol";

contract SignatureReplayTest is Test {
    address proprietaire;
    uint256 cle; // cle fictive, creee par Forge pour le test
    address payable bob = payable(makeAddr("bob"));
    uint256 expiration;

    // Lance avant chaque test.
    function setUp() public {
        (proprietaire, cle) = makeAddrAndKey("proprietaire");
        vm.deal(address(this), 100 ether);
        expiration = block.timestamp + 1 days;
    }

    // Le proprietaire signe une empreinte avec sa cle.
    function signer(bytes32 h) internal view returns (bytes memory) {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(cle, h);
        return abi.encodePacked(r, s, v);
    }

    // Cheque de 1 ETH pour Bob, ancienne version : seulement (vers, montant).
    function signerVulnerable() internal view returns (bytes memory) {
        return signer(MessageHashUtils.toEthSignedMessageHash(keccak256(abi.encode(bob, 1 ether))));
    }

    // Cheque de 1 ETH pour Bob, version corrigee : premier cheque, donc nonce = 0.
    function signerFixed(ChequeFixed c) internal view returns (bytes memory) {
        return signer(c.empreinte(bob, 1 ether, 0, expiration));
    }

    // AVANT : un seul cheque vide le contrat.
    function test_Avant_UnChequeEncaisseDixFois() public {
        // 1. Preparer : 10 ETH dans le contrat, un seul cheque de 1 ETH
        ChequeVulnerable c = new ChequeVulnerable{value: 10 ether}(proprietaire);
        bytes memory sig = signerVulnerable();

        // 2. Agir : Bob encaisse dix fois avec la meme signature
        for (uint256 i = 0; i < 10; i++) {
            c.encaisser(bob, 1 ether, sig);
        }

        // 3. Verifier
        assertEq(bob.balance, 10 ether);
        assertEq(address(c).balance, 0);
    }

    // AVANT : le meme cheque marche aussi sur un autre contrat.
    function test_Avant_RejeuSurUnAutreContrat() public {
        ChequeVulnerable c1 = new ChequeVulnerable{value: 1 ether}(proprietaire);
        ChequeVulnerable c2 = new ChequeVulnerable{value: 1 ether}(proprietaire);
        bytes memory sig = signerVulnerable();

        c1.encaisser(bob, 1 ether, sig);
        c2.encaisser(bob, 1 ether, sig);

        assertEq(bob.balance, 2 ether);
    }

    // APRES : le nonce bloque le second encaissement.
    function test_Apres_SecondEncaissementRefuse() public {
        ChequeFixed c = new ChequeFixed{value: 10 ether}(proprietaire);
        bytes memory sig = signerFixed(c);

        c.encaisser(bob, 1 ether, expiration, sig); // la premiere fois marche
        assertEq(c.nonces(bob), 1);

        vm.expectRevert("signature invalide");
        c.encaisser(bob, 1 ether, expiration, sig); // la deuxieme est refusee

        assertEq(bob.balance, 1 ether);
        assertEq(address(c).balance, 9 ether);
    }

    // APRES : un vieux cheque est refuse.
    function test_Apres_ChequeExpireRefuse() public {
        ChequeFixed c = new ChequeFixed{value: 10 ether}(proprietaire);
        bytes memory sig = signerFixed(c);

        vm.warp(expiration + 1); // on avance l'horloge, une seconde trop tard
        vm.expectRevert("cheque expire");
        c.encaisser(bob, 1 ether, expiration, sig);

        assertEq(bob.balance, 0);
    }

    // APRES : le cheque du contrat c1 ne marche pas sur c2.
    function test_Apres_AutreContratRefuse() public {
        ChequeFixed c1 = new ChequeFixed{value: 1 ether}(proprietaire);
        ChequeFixed c2 = new ChequeFixed{value: 1 ether}(proprietaire);
        bytes memory sig = signerFixed(c1);

        vm.expectRevert("signature invalide");
        c2.encaisser(bob, 1 ether, expiration, sig);

        assertEq(bob.balance, 0);
    }

    // APRES : le cheque ne marche pas sur une autre blockchain.
    function test_Apres_AutreChaineRefusee() public {
        ChequeFixed c = new ChequeFixed{value: 1 ether}(proprietaire);
        bytes memory sig = signerFixed(c);

        vm.chainId(999); // on change de blockchain
        vm.expectRevert("signature invalide");
        c.encaisser(bob, 1 ether, expiration, sig);

        assertEq(bob.balance, 0);
    }
}
