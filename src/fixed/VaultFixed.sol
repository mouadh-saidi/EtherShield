// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @notice Version corrigee : Checks - Effects - Interactions, et un verrou en plus.
contract VaultFixed is ReentrancyGuard {
    mapping(address => uint256) public balances;

    event Depot(address indexed qui, uint256 montant);
    event Retrait(address indexed qui, uint256 montant);

    function deposit() external payable {
        balances[msg.sender] += msg.value;
        emit Depot(msg.sender, msg.value);
    }

    function withdraw() external nonReentrant {
        uint256 montant = balances[msg.sender];
        require(montant > 0, "rien a retirer"); // Checks
        balances[msg.sender] = 0; // Effects
        emit Retrait(msg.sender, montant);
        (bool ok,) = msg.sender.call{value: montant}(""); // Interactions
        require(ok, "echec du transfert");
    }
}
