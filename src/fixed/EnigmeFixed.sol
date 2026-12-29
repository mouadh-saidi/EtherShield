// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Version corrigee : on s'engage d'abord (commit), on revele la reponse ensuite (reveal).
contract EnigmeFixed {
    uint256 public constant DELAI = 1; // blocs entre l'engagement et la revelation

    struct Engagement {
        bytes32 h; // empreinte de (joueur, reponse, sel)
        uint256 bloc; // bloc de l'engagement
    }

    bytes32 public immutable empreinteReponse; // hash de la bonne reponse
    address public gagnant;
    mapping(address => Engagement) public engagements;

    event EngagementPris(address indexed joueur, bytes32 h);
    event EnigmeResolue(address indexed joueur, uint256 gain);

    constructor(bytes32 h) payable {
        empreinteReponse = h;
    }

    /// Empreinte a publier. L'adresse du joueur est dedans : une copie ne marche pas pour un autre.
    /// A appeler avec "cast call" sur son propre noeud : ce n'est pas une transaction, rien n'est publie.
    function calculer(address joueur, string calldata reponse, bytes32 sel) public pure returns (bytes32) {
        return keccak256(abi.encode(joueur, reponse, sel));
    }

    /// Etape 1 : publier l'empreinte. Personne ne peut y lire la reponse, grace au sel.
    function engager(bytes32 h) external {
        engagements[msg.sender] = Engagement(h, block.number);
        emit EngagementPris(msg.sender, h);
    }

    /// Etape 2 : reveler la reponse et le sel, au moins deux blocs plus tard.
    function reveler(string calldata reponse, bytes32 sel) external {
        // 1. Checks : l'engagement, le delai, puis la reponse
        require(gagnant == address(0), "deja gagne");
        Engagement memory e = engagements[msg.sender];
        require(e.bloc != 0, "aucun engagement");
        require(block.number > e.bloc + DELAI, "trop tot");
        require(e.h == calculer(msg.sender, reponse, sel), "engagement different");
        require(keccak256(bytes(reponse)) == empreinteReponse, "mauvaise reponse");

        // 2. Effects : l'enigme est terminee
        gagnant = msg.sender;
        uint256 gain = address(this).balance;
        emit EnigmeResolue(msg.sender, gain);

        // 3. Interactions : on paie en dernier
        (bool ok,) = msg.sender.call{value: gain}("");
        require(ok, "echec du transfert");
    }
}
