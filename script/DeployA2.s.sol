// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {EnigmeVulnerable} from "../src/vulnerable/EnigmeVulnerable.sol";
import {EnigmeFixed} from "../src/fixed/EnigmeFixed.sol";

/// Partie A2 : deploie les deux enigmes sur Anvil, avec 10 ETH a gagner dans chacune.
/// La bonne reponse est "merkle". Refuse tout autre reseau.
contract DeployA2 is Script {
    function run() external {
        require(block.chainid == 31337, "reseau local uniquement");
        bytes32 h = keccak256(bytes("merkle"));
        vm.startBroadcast();
        EnigmeVulnerable v = new EnigmeVulnerable{value: 10 ether}(h);
        EnigmeFixed f = new EnigmeFixed{value: 10 ether}(h);
        vm.stopBroadcast();
        console.log("EnigmeVulnerable :", address(v));
        console.log("EnigmeFixed      :", address(f));
    }
}
