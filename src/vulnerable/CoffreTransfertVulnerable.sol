// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Un coffre dont les clients peuvent aussi se transferer leur solde entre eux.
/// Faille : reentrance entre deux fonctions. Le verrou protege withdraw(), mais pas transferer(),
/// et le solde est encore intact pendant l'envoi des ETH.
contract CoffreTransfertVulnerable is ReentrancyGuard {
    mapping(address => uint256) public balances;

    event Depot(address indexed qui, uint256 montant);
    event Transfert(address indexed de, address indexed vers, uint256 montant);
    event Retrait(address indexed qui, uint256 montant);

    function deposit() external payable {
        balances[msg.sender] += msg.value;
        emit Depot(msg.sender, msg.value);
    }

    /// Aucun ETH ne sort : on deplace seulement un solde d'un client a un autre.
    function transferer(address vers, uint256 montant) external {
        require(balances[msg.sender] >= montant, "solde insuffisant"); // FAILLE : pas de verrou ici
        balances[msg.sender] -= montant;
        balances[vers] += montant;
        emit Transfert(msg.sender, vers, montant);
    }

    function withdraw() external nonReentrant {
        uint256 montant = balances[msg.sender];
        require(montant > 0, "rien a retirer");
        (bool ok,) = msg.sender.call{value: montant}(""); // FAILLE : envoi avant la mise a jour
        require(ok, "echec du transfert");
        balances[msg.sender] = 0;
        emit Retrait(msg.sender, montant);
    }
}
