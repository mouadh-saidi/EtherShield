// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Version corrigee : on note la dette, et chacun vient chercher son argent (pull payment).
contract EnchereFixed {
    address public meilleur; // celui qui a fait la meilleure offre
    uint256 public offre; // montant de cette offre
    mapping(address => uint256) public aRembourser; // ce que le contrat doit a chaque perdant

    event NouvelleOffre(address indexed qui, uint256 montant);
    event Remboursement(address indexed qui, uint256 montant);

    function encherir() external payable {
        require(msg.value > offre, "offre trop basse");

        // On note la dette, sans rien envoyer. += car la meme personne peut etre depassee plusieurs fois.
        aRembourser[meilleur] += offre;
        meilleur = msg.sender;
        offre = msg.value;
        emit NouvelleOffre(msg.sender, msg.value);
    }

    function retirer() external {
        // 1. Checks : on lui doit quelque chose
        uint256 montant = aRembourser[msg.sender];
        require(montant > 0, "rien a retirer");

        // 2. Effects : la dette passe a 0 avant l'envoi
        aRembourser[msg.sender] = 0;
        emit Remboursement(msg.sender, montant);

        // 3. Interactions : on paie en dernier. Un echec ne gene que celui qui retire.
        (bool ok,) = msg.sender.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
