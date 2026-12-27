// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice A COMPLETER : engagement d'abord (commit), reponse ensuite (reveal).
contract EnigmeFixed {
    uint256 public constant DELAI = 1; // blocs entre l'engagement et la revelation

    struct Engagement {
        bytes32 h;
        uint256 bloc;
    }

    bytes32 public immutable empreinteReponse;
    address public gagnant;
    mapping(address => Engagement) public engagements;

    constructor(bytes32 h) payable {
        empreinteReponse = h;
    }

    function calculer(address joueur, string calldata reponse, bytes32 sel) public pure returns (bytes32) {
        // TODO 5.2 : l'adresse du joueur doit aussi entrer dans l'empreinte. Pourquoi ?
        joueur; // a supprimer
        return keccak256(abi.encode(reponse, sel));
    }

    function engager(bytes32 h) external {
        // TODO 5.3 : enregistrer h et le numero du bloc pour msg.sender
    }

    function reveler(string calldata reponse, bytes32 sel) external {
        require(gagnant == address(0), "deja gagne");
        // TODO 5.4 : lire l'engagement de msg.sender, puis verifier dans cet ordre :
        //   "aucun engagement"      il existe
        //   "trop tot"              block.number > bloc de l'engagement + DELAI
        //   "engagement different"  il est egal a calculer(msg.sender, reponse, sel)
        sel; // a supprimer
        require(keccak256(bytes(reponse)) == empreinteReponse, "mauvaise reponse");
        gagnant = msg.sender;
        (bool ok,) = msg.sender.call{value: address(this).balance}("");
        require(ok, "echec du transfert");
    }
}
