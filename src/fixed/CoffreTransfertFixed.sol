// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @notice Version corrigee : solde a 0 avant l'envoi, et le meme verrou sur les deux fonctions.
contract CoffreTransfertFixed is ReentrancyGuard {
    mapping(address => uint256) public balances;

    event Depot(address indexed qui, uint256 montant);
    event Transfert(address indexed de, address indexed vers, uint256 montant);
    event Retrait(address indexed qui, uint256 montant);

    function deposit() external payable {
        balances[msg.sender] += msg.value;
        emit Depot(msg.sender, msg.value);
    }

    function transferer(address vers, uint256 montant) external nonReentrant {
        require(balances[msg.sender] >= montant, "solde insuffisant");
        balances[msg.sender] -= montant;
        balances[vers] += montant;
        emit Transfert(msg.sender, vers, montant);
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
