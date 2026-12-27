// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Faille : l'authentification utilise tx.origin.
contract WalletVulnerable {
    address public immutable owner;

    constructor() payable {
        owner = msg.sender;
    }

    function envoyer(address payable vers, uint256 montant) external {
        require(tx.origin == owner, "pas owner"); // FAILLE
        (bool ok,) = vers.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
