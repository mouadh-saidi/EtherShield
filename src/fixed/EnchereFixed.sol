// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Version corrigee : chacun vient chercher son remboursement (pull payment).
/// Une nouvelle offre n'envoie rien a personne : aucun ancien gagnant ne peut donc la bloquer.
contract EnchereFixed {
    address public meilleur;
    uint256 public offre;
    mapping(address => uint256) public aRembourser;

    event NouvelleOffre(address indexed qui, uint256 montant);
    event Remboursement(address indexed qui, uint256 montant);

    function encherir() external payable {
        require(msg.value > offre, "offre trop basse");
        // On note la dette. += et pas = : la meme personne peut etre depassee plusieurs fois.
        if (meilleur != address(0)) aRembourser[meilleur] += offre;
        meilleur = msg.sender;
        offre = msg.value;
        emit NouvelleOffre(msg.sender, msg.value);
    }

    function retirer() external {
        uint256 du = aRembourser[msg.sender];
        require(du > 0, "rien a retirer"); // Checks
        aRembourser[msg.sender] = 0; // Effects : la dette est effacee AVANT l'envoi
        emit Remboursement(msg.sender, du);
        (bool ok,) = msg.sender.call{value: du}(""); // Interactions
        require(ok, "echec du transfert");
    }
}
