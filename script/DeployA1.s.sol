// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {EnchereVulnerable} from "../src/vulnerable/EnchereVulnerable.sol";
import {EnchereFixed} from "../src/fixed/EnchereFixed.sol";
import {BloqueurEnchere} from "../src/attacks/BloqueurEnchere.sol";
import {CoffreTransfertVulnerable} from "../src/vulnerable/CoffreTransfertVulnerable.sol";
import {CoffreTransfertFixed} from "../src/fixed/CoffreTransfertFixed.sol";
import {AttaqueTransfert} from "../src/attacks/AttaqueTransfert.sol";

/// Partie A1 : deploie les encheres, le bloqueur, les coffres de la variante et leurs attaquants.
/// Reseau Anvil seulement. Refuse tout autre reseau.
contract DeployA1 is Script {
    function run() external {
        require(block.chainid == 31337, "reseau local uniquement");
        vm.startBroadcast();
        EnchereVulnerable v = new EnchereVulnerable();
        EnchereFixed f = new EnchereFixed();
        BloqueurEnchere b = new BloqueurEnchere();
        CoffreTransfertVulnerable cv = new CoffreTransfertVulnerable();
        CoffreTransfertFixed cf = new CoffreTransfertFixed();
        AttaqueTransfert av = new AttaqueTransfert(address(cv));
        AttaqueTransfert af = new AttaqueTransfert(address(cf));
        vm.stopBroadcast();
        console.log("EnchereVulnerable         :", address(v));
        console.log("EnchereFixed              :", address(f));
        console.log("BloqueurEnchere           :", address(b));
        console.log("CoffreTransfertVulnerable :", address(cv));
        console.log("CoffreTransfertFixed      :", address(cf));
        console.log("Attaque du vulnerable     :", address(av));
        console.log("Attaque du corrige        :", address(af));
    }
}
