// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {ChequeVulnerable} from "../src/vulnerable/ChequeVulnerable.sol";
import {ChequeFixed} from "../src/fixed/ChequeFixed.sol";

/// Partie B2 : deploie les deux contrats de cheques (10 ETH chacun) et affiche deux cheques
/// de 1 ETH signes pour Bob. Refuse tout autre reseau.
contract DeployB2 is Script {
    address constant BOB = 0x70997970C51812dc3A010C7d01b50e0d17dc79C8; // 2e compte d'Anvil

    function run() external {
        require(block.chainid == 31337, "reseau local uniquement");
        // Cle fictive, calculee a partir d'un mot. Ne jamais faire cela avec une vraie cle.
        (address proprietaire, uint256 cle) = makeAddrAndKey("proprietaire");

        vm.startBroadcast();
        ChequeVulnerable v = new ChequeVulnerable{value: 10 ether}(proprietaire);
        ChequeFixed f = new ChequeFixed{value: 10 ether}(proprietaire);
        vm.stopBroadcast();

        uint256 montant = 1 ether;
        uint256 expiration = block.timestamp + 1 days;
        bytes32 h = MessageHashUtils.toEthSignedMessageHash(keccak256(abi.encode(BOB, montant)));

        console.log("ChequeVulnerable :", address(v));
        console.log("  signature      :", _signer(cle, h));
        console.log("ChequeFixed      :", address(f));
        console.log("  expiration     :", expiration);
        console.log("  signature      :", _signer(cle, f.empreinte(BOB, montant, 0, expiration)));
    }

    function _signer(uint256 cle, bytes32 h) private pure returns (string memory) {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(cle, h);
        return vm.toString(abi.encodePacked(r, s, v));
    }
}
