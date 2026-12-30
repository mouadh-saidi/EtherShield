// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IEnchere {
    function encherir() external payable;
}

/// @notice Encherit, puis refuse tout remboursement.
contract BloqueurEnchere {
    function encherir(address enchere) external payable {
        IEnchere(enchere).encherir{value: msg.value}();
    }

    // Il n'y a volontairement ni receive() ni fallback() payable : tout envoi simple d'ETH
    // vers ce contrat echoue. C'est ce refus qui bloque EnchereVulnerable.
}
