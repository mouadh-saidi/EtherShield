// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Faille : une nouvelle offre depend du succes du remboursement de l'ancien gagnant.
contract EnchereVulnerable {
    address public meilleur; // celui qui a fait la meilleure offre
    uint256 public offre; // montant de cette offre

    function encherir() external payable {
        require(msg.value > offre, "offre trop basse");
        address ancien = meilleur;
        uint256 du = offre;
        meilleur = msg.sender;
        offre = msg.value;

        // On rembourse l'ancien gagnant tout de suite (push payment)
        if (ancien != address(0)) {
            (bool ok,) = ancien.call{value: du}("");
            require(ok, "remboursement impossible"); // FAILLE : s'il refuse les ETH, tout est annule
        }
    }
}
