// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice A COMPLETER : corriger l'authentification.
contract WalletFixed {
    address public immutable owner;

    constructor() payable {
        owner = msg.sender;
    }

    function envoyer(address payable vers, uint256 montant) external {
        require(tx.origin == owner, "pas owner"); // TODO 3.2 : verifier l'appelant direct
        (bool ok,) = vers.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
