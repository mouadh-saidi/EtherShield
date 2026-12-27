// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Faille : la reponse est visible dans la mempool avant d'etre incluse dans un bloc.
contract EnigmeVulnerable {
    bytes32 public immutable empreinteReponse;
    address public gagnant;

    constructor(bytes32 h) payable {
        empreinteReponse = h;
    }

    function repondre(string calldata reponse) external {
        require(gagnant == address(0), "deja gagne");
        require(keccak256(bytes(reponse)) == empreinteReponse, "mauvaise reponse");
        gagnant = msg.sender;
        (bool ok,) = msg.sender.call{value: address(this).balance}("");
        require(ok, "echec du transfert");
    }
}
