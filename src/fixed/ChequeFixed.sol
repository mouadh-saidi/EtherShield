// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

/// @notice Version corrigee : un cheque sert une seule fois, avant une date, sur ce contrat et cette chaine.
contract ChequeFixed is EIP712 {
    // La liste des champs ecrits sur le cheque
    bytes32 public constant CHEQUE_TYPEHASH =
        keccak256("Cheque(address vers,uint256 montant,uint256 nonce,uint256 expiration)");

    address public immutable proprietaire; // celui qui signe les cheques
    mapping(address => uint256) public nonces; // numero du prochain cheque de chaque beneficiaire

    event ChequeEncaisse(address indexed vers, uint256 montant, uint256 nonce);

    constructor(address p) payable EIP712("EtherShield Cheque", "1") {
        proprietaire = p;
    }

    /// Empreinte a signer. _hashTypedDataV4 ajoute le chainId et l'adresse de ce contrat.
    function empreinte(address vers, uint256 montant, uint256 nonce, uint256 expiration) public view returns (bytes32) {
        return _hashTypedDataV4(keccak256(abi.encode(CHEQUE_TYPEHASH, vers, montant, nonce, expiration)));
    }

    function encaisser(address payable vers, uint256 montant, uint256 expiration, bytes calldata signature) external {
        // 1. Checks : la date, puis la signature
        require(block.timestamp <= expiration, "cheque expire");
        uint256 nonce = nonces[vers];
        bytes32 h = empreinte(vers, montant, nonce, expiration);
        require(ECDSA.recover(h, signature) == proprietaire, "signature invalide");

        // 2. Effects : ce numero est utilise, le meme cheque ne marchera plus
        nonces[vers] = nonce + 1;
        emit ChequeEncaisse(vers, montant, nonce);

        // 3. Interactions : on paie en dernier
        (bool ok,) = vers.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
