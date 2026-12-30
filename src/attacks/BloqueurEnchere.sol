// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IEnchere {
    function encherir() external payable;
}

/// @notice A COMPLETER : encherit, puis refuse tout remboursement.
contract BloqueurEnchere {
    function encherir(address enchere) external payable {
        // TODO 6.1 : encherir avec msg.value
    }

    // TODO 6.2 : pourquoi ne faut-il PAS ecrire de fonction receive() ici ?
}
