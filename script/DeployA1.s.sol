// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {EnchereVulnerable} from "../src/vulnerable/EnchereVulnerable.sol";
import {EnchereFixed} from "../src/fixed/EnchereFixed.sol";
import {BloqueurEnchere} from "../src/attacks/BloqueurEnchere.sol";

/// Partie A1 : deploie les deux encheres et le bloqueur sur Anvil. Refuse tout autre reseau.
contract DeployA1 is Script {
    function run() external {
        require(block.chainid == 31337, "reseau local uniquement");
        vm.startBroadcast();
        EnchereVulnerable v = new EnchereVulnerable();
        EnchereFixed f = new EnchereFixed();
        BloqueurEnchere b = new BloqueurEnchere();
        vm.stopBroadcast();
        console.log("EnchereVulnerable :", address(v));
        console.log("EnchereFixed      :", address(f));
        console.log("BloqueurEnchere   :", address(b));
    }
}
