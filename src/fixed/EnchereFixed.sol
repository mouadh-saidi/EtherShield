// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice A COMPLETER : chacun vient chercher son remboursement (pull payment).
contract EnchereFixed {
    address public meilleur;
    uint256 public offre;
    mapping(address => uint256) public aRembourser;

    function encherir() external payable {
        require(msg.value > offre, "offre trop basse");
        // TODO 6.3 : noter ce qu'on doit a l'ancien meilleur, sans rien lui envoyer
        meilleur = msg.sender;
        offre = msg.value;
    }

    function retirer() external {
        // TODO 6.4 : Checks ("rien a retirer"), Effects, Interactions ("echec du transfert")
    }
}
