// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @notice LABORATOIRE : contrat volontairement vulnerable. Reseau local uniquement.
/// Faille : aucun controle d'acces sur les fonctions critiques.
contract TokenVulnerable is ERC20 {
    uint256 public fraisBps = 100; // 100 = 1 %

    constructor() ERC20("Jeton Labo", "LAB") {
        _mint(msg.sender, 1_000 ether);
    }

    function setFrais(uint256 nouveau) external {
        fraisBps = nouveau; // FAILLE : ouvert a tous
    }

    function mint(address vers, uint256 montant) external {
        _mint(vers, montant); // FAILLE : ouvert a tous
    }
}
