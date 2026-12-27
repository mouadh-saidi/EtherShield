// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/// @notice A COMPLETER : un role par responsabilite, et une borne sur les frais.
contract TokenFixed is ERC20, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant FRAIS_ROLE = keccak256("FRAIS_ROLE");
    uint256 public constant FRAIS_MAX = 1_000; // 10 %

    uint256 public fraisBps = 100;

    event FraisModifies(uint256 ancien, uint256 nouveau);

    constructor(address admin) ERC20("Jeton Labo", "LAB") {
        // TODO 2.2 : donner DEFAULT_ADMIN_ROLE a admin avec _grantRole(role, compte)
        _mint(admin, 1_000 ether);
    }

    // TODO 2.3 : reserver cette fonction a FRAIS_ROLE
    function setFrais(uint256 nouveau) external {
        // TODO 2.4 : refuser plus de FRAIS_MAX, message "frais trop eleves"
        // TODO 2.5 : emettre FraisModifies
        fraisBps = nouveau;
    }

    // TODO 2.6 : reserver cette fonction a MINTER_ROLE
    function mint(address vers, uint256 montant) external {
        _mint(vers, montant);
    }
}
