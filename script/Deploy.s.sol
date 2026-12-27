// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {VaultVulnerable} from "../src/vulnerable/VaultVulnerable.sol";
import {VaultFixed} from "../src/fixed/VaultFixed.sol";

/// Deploie les deux coffres sur Anvil. Refuse tout autre reseau.
contract Deploy is Script {
    function run() external {
        require(block.chainid == 31337, "reseau local uniquement");
        vm.startBroadcast();
        VaultVulnerable v = new VaultVulnerable();
        VaultFixed f = new VaultFixed();
        vm.stopBroadcast();
        console.log("VaultVulnerable :", address(v));
        console.log("VaultFixed      :", address(f));
    }
}
