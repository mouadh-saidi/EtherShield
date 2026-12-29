// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Le proprietaire signe un cheque hors chaine, le beneficiaire l'encaisse.
/// Faille : rien n'indique que la signature a deja servi, ni pour quel contrat.
contract ChequeVulnerable {
    address public immutable proprietaire; // celui qui signe les cheques

    constructor(address p) payable {
        proprietaire = p;
    }

    function encaisser(address payable vers, uint256 montant, bytes calldata signature) external {
        // FAILLE : on signe seulement (vers, montant). Le meme cheque marche plusieurs fois.
        bytes32 h = MessageHashUtils.toEthSignedMessageHash(keccak256(abi.encode(vers, montant)));

        // recover retrouve l'adresse de celui qui a signe
        require(ECDSA.recover(h, signature) == proprietaire, "signature invalide");
        (bool ok,) = vers.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
