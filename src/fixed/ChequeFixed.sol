// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

/// @notice A COMPLETER : nonce, date d'expiration et domaine EIP-712.
contract ChequeFixed is EIP712 {
    bytes32 public constant CHEQUE_TYPEHASH =
        keccak256("Cheque(address vers,uint256 montant,uint256 nonce,uint256 expiration)");

    address public immutable owner;
    mapping(address => uint256) public nonces;

    constructor(address o) payable EIP712("EtherShield Cheque", "1") {
        owner = o;
    }

    /// Empreinte a signer. Le domaine ajoute le chainId et l'adresse de ce contrat.
    function empreinte(address vers, uint256 montant, uint256 nonce, uint256 expiration)
        public
        view
        returns (bytes32)
    {
        // TODO 4.2 : remplacer cette ligne par _hashTypedDataV4( hash de la structure )
        return keccak256(abi.encode(CHEQUE_TYPEHASH, vers, montant, nonce, expiration));
    }

    function encaisser(address payable vers, uint256 montant, uint256 expiration, bytes calldata signature)
        external
    {
        // TODO 4.3 : refuser un cheque perime, message "cheque expire"
        uint256 nonce = nonces[vers]; // TODO 4.4 : augmenter le nonce, avant l'envoi
        bytes32 h = empreinte(vers, montant, nonce, expiration);
        require(ECDSA.recover(h, signature) == owner, "signature invalide");
        (bool ok,) = vers.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
