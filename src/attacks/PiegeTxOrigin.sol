// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IWallet {
    function envoyer(address payable vers, uint256 montant) external;
}

/// @notice A COMPLETER : se presente comme un cadeau, vide le portefeuille de celui qui clique.
contract PiegeTxOrigin {
    IWallet private immutable cible;
    address payable private immutable pirate;

    constructor(address wallet) {
        cible = IWallet(wallet);
        pirate = payable(msg.sender);
    }

    function reclamerCadeau() external {
        // TODO 3.1 : demander a "cible" d'envoyer tout son solde au pirate
    }
}
