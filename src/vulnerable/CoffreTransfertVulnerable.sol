// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Faille : reentrance entre deux fonctions. Le verrou protege withdraw(), mais pas transferer().
contract CoffreTransfertVulnerable is ReentrancyGuard {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    // FAILLE : pas de verrou ici, alors que cette fonction utilise le meme solde que withdraw()
    function transferer(address vers, uint256 montant) external {
        require(balances[msg.sender] >= montant, "solde insuffisant");
        balances[msg.sender] -= montant;
        balances[vers] += montant;
    }

    function withdraw() external nonReentrant {
        uint256 montant = balances[msg.sender];
        require(montant > 0, "rien a retirer");
        (bool ok,) = msg.sender.call{value: montant}(""); // FAILLE : envoi avant la mise a jour
        require(ok, "echec du transfert");
        balances[msg.sender] = 0;
    }
}
