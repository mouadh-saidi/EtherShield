// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Le premier qui donne la bonne reponse gagne tout l'argent du contrat.
/// Faille : la reponse est visible dans la mempool avant d'etre incluse dans un bloc.
contract EnigmeVulnerable {
    bytes32 public immutable empreinteReponse; // hash de la bonne reponse
    address public gagnant;

    constructor(bytes32 h) payable {
        empreinteReponse = h;
    }

    function repondre(string calldata reponse) external {
        require(gagnant == address(0), "deja gagne");
        // FAILLE : la reponse est en clair et n'est liee a personne. Un pirate peut la copier.
        require(keccak256(bytes(reponse)) == empreinteReponse, "mauvaise reponse");
        gagnant = msg.sender;
        (bool ok,) = msg.sender.call{value: address(this).balance}("");
        require(ok, "echec du transfert");
    }
}
