// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IEnchere {
    function encherir() external payable;
}

/// @notice LABORATOIRE : encherit, puis refuse tout remboursement. Reseau local uniquement.
contract BloqueurEnchere {
    function encherir(address enchere) external payable {
        IEnchere(enchere).encherir{value: msg.value}();
    }

    // Pas de receive() ni de fallback() : c'est voulu.
    // Sans ces fonctions, le contrat refuse les ETH, donc le remboursement echoue.
}
