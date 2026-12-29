// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/// @notice Version corrigee : chaque fonction critique demande un role.
/// On utilise OpenZeppelin : on ne reecrit pas un standard (cours, seance 7).
contract TokenFixed is ERC20, AccessControl {
    // Un role = un badge. Chaque badge ouvre une seule fonction.
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant FRAIS_ROLE = keccak256("FRAIS_ROLE");

    uint256 public constant FRAIS_MAX = 1_000; // 10 %
    uint256 public fraisBps = 100; // 1 %

    event FraisModifies(uint256 ancien, uint256 nouveau);

    constructor(address admin) ERC20("Jeton Labo", "LAB") {
        _grantRole(DEFAULT_ADMIN_ROLE, admin); // l'admin distribue les badges
        _mint(admin, 1_000 ether);
    }

    // onlyRole verifie que msg.sender a le badge. Sinon, tout est annule.
    function setFrais(uint256 nouveau) external onlyRole(FRAIS_ROLE) {
        require(nouveau <= FRAIS_MAX, "frais trop eleves");
        emit FraisModifies(fraisBps, nouveau);
        fraisBps = nouveau;
    }

    function mint(address vers, uint256 montant) external onlyRole(MINTER_ROLE) {
        _mint(vers, montant);
    }
}
