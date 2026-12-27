// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Faille : reentrance. Les ETH partent avant la mise a jour du solde.
contract VaultVulnerable {
    mapping(address => uint256) public balances;

    event Depot(address indexed qui, uint256 montant);
    event Retrait(address indexed qui, uint256 montant);

    function deposit() external payable {
        balances[msg.sender] += msg.value;
        emit Depot(msg.sender, msg.value);
    }

    function withdraw() external {
        uint256 montant = balances[msg.sender];
        require(montant > 0, "rien a retirer");
        (bool ok,) = msg.sender.call{value: montant}(""); // FAILLE : envoi avant la mise a jour
        require(ok, "echec du transfert");
        balances[msg.sender] = 0;
        emit Retrait(msg.sender, montant);
    }
}
