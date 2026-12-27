// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {ChequeVulnerable} from "../src/vulnerable/ChequeVulnerable.sol";
import {ChequeFixed} from "../src/fixed/ChequeFixed.sol";

contract SignatureReplayTest is Test {
    address owner;
    uint256 cleOwner; // cle fictive, creee par Forge pour le test
    address payable bob = payable(makeAddr("bob"));

    function setUp() public {
        (owner, cleOwner) = makeAddrAndKey("owner");
        vm.deal(address(this), 100 ether);
    }

    function _signerVulnerable(uint256 montant) internal view returns (bytes memory) {
        bytes32 h = MessageHashUtils.toEthSignedMessageHash(keccak256(abi.encode(bob, montant)));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(cleOwner, h);
        return abi.encodePacked(r, s, v);
    }

    function _signerFixed(ChequeFixed c, uint256 montant, uint256 nonce, uint256 exp)
        internal
        view
        returns (bytes memory)
    {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(cleOwner, c.empreinte(bob, montant, nonce, exp));
        return abi.encodePacked(r, s, v);
    }

    function test_Avant_UnChequeEncaisseDixFois() public {
        ChequeVulnerable c = new ChequeVulnerable{value: 10 ether}(owner);
        bytes memory sig = _signerVulnerable(1 ether);
        // TODO 4.1 : encaisser dix fois le meme cheque, avec la meme signature
        assertEq(bob.balance, 10 ether, "un seul cheque de 1 ETH, 10 ETH pris");
    }

    function test_Avant_RejeuSurUnAutreContrat() public {
        ChequeVulnerable c1 = new ChequeVulnerable{value: 1 ether}(owner);
        ChequeVulnerable c2 = new ChequeVulnerable{value: 1 ether}(owner);
        bytes memory sig = _signerVulnerable(1 ether);
        c1.encaisser(bob, 1 ether, sig);
        c2.encaisser(bob, 1 ether, sig);
        assertEq(bob.balance, 2 ether);
    }

    function test_Apres_SecondEncaissementRefuse() public {
        ChequeFixed c = new ChequeFixed{value: 10 ether}(owner);
        uint256 exp = block.timestamp + 1 days;
        bytes memory sig = _signerFixed(c, 1 ether, 0, exp);
        c.encaisser(bob, 1 ether, exp, sig);
        vm.expectRevert(bytes("signature invalide"));
        c.encaisser(bob, 1 ether, exp, sig);
        assertEq(bob.balance, 1 ether);
    }

    function test_Apres_ChequeExpireRefuse() public {
        ChequeFixed c = new ChequeFixed{value: 10 ether}(owner);
        uint256 exp = block.timestamp + 1 days;
        bytes memory sig = _signerFixed(c, 1 ether, 0, exp);
        vm.warp(exp + 1); // on avance l'horloge
        vm.expectRevert(bytes("cheque expire"));
        c.encaisser(bob, 1 ether, exp, sig);
    }

    function test_Apres_AutreContratRefuse() public {
        ChequeFixed c1 = new ChequeFixed{value: 1 ether}(owner);
        ChequeFixed c2 = new ChequeFixed{value: 1 ether}(owner);
        uint256 exp = block.timestamp + 1 days;
        bytes memory sig = _signerFixed(c1, 1 ether, 0, exp);
        vm.expectRevert(bytes("signature invalide"));
        c2.encaisser(bob, 1 ether, exp, sig);
    }

    function test_Apres_AutreChaineRefusee() public {
        ChequeFixed c = new ChequeFixed{value: 1 ether}(owner);
        uint256 exp = block.timestamp + 1 days;
        bytes memory sig = _signerFixed(c, 1 ether, 0, exp);
        vm.chainId(999);
        vm.expectRevert(bytes("signature invalide"));
        c.encaisser(bob, 1 ether, exp, sig);
    }
}
