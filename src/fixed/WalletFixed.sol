// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Version corrigee : on verifie msg.sender, jamais tx.origin (cours, seance 9).
contract WalletFixed {
    address public immutable proprietaire; // immutable : fixe au deploiement

    constructor() payable {
        proprietaire = msg.sender;
    }

    function envoyer(address payable vers, uint256 montant) external {
        require(msg.sender == proprietaire, "pas proprietaire"); // CORRECTION
        (bool ok,) = vers.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
