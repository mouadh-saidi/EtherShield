// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Faille : on verifie tx.origin (cours, seance 9, faille 4, SWC-115).
contract WalletVulnerable {
    address public immutable proprietaire; // immutable : fixe au deploiement

    constructor() payable {
        proprietaire = msg.sender;
    }

    function envoyer(address payable vers, uint256 montant) external {
        require(tx.origin == proprietaire, "pas proprietaire"); // FAILLE
        (bool ok,) = vers.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
