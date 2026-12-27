// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {TokenVulnerable} from "../src/vulnerable/TokenVulnerable.sol";
import {TokenFixed} from "../src/fixed/TokenFixed.sol";
import {WalletVulnerable} from "../src/vulnerable/WalletVulnerable.sol";
import {WalletFixed} from "../src/fixed/WalletFixed.sol";
import {PiegeTxOrigin} from "../src/attacks/PiegeTxOrigin.sol";

/// Partie B1 : deploie les jetons, les portefeuilles (10 ETH chacun) et un piege pour chaque portefeuille.
/// Le proprietaire est le compte passe avec --sender. Refuse tout autre reseau.
contract DeployB1 is Script {
    address constant PIRATE = 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC; // 3e compte d'Anvil

    function run() external {
        require(block.chainid == 31337, "reseau local uniquement");
        vm.startBroadcast();
        TokenVulnerable tv = new TokenVulnerable();
        TokenFixed tf = new TokenFixed(msg.sender);
        WalletVulnerable wv = new WalletVulnerable{value: 10 ether}();
        WalletFixed wf = new WalletFixed{value: 10 ether}();
        vm.stopBroadcast();

        // Les pieges sont crees par le pirate : c'est lui qui recevra l'argent.
        vm.startBroadcast(PIRATE);
        PiegeTxOrigin pv = new PiegeTxOrigin(address(wv));
        PiegeTxOrigin pf = new PiegeTxOrigin(address(wf));
        vm.stopBroadcast();

        console.log("TokenVulnerable        :", address(tv));
        console.log("TokenFixed             :", address(tf));
        console.log("WalletVulnerable       :", address(wv));
        console.log("WalletFixed            :", address(wf));
        console.log("Piege pour Vulnerable  :", address(pv));
        console.log("Piege pour Fixed       :", address(pf));
    }
}
