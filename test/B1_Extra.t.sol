// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {TokenFixed} from "../src/fixed/TokenFixed.sol";
import {WalletFixed} from "../src/fixed/WalletFixed.sol";

/// Partie B1 : fuzzing. Forge lance chaque test 256 fois avec des valeurs au hasard.
contract ExtraB1Test is Test {
    address admin = makeAddr("admin");
    address proprietaire = makeAddr("proprietaire");

    // Le prochain appel doit etre refuse, car "qui" n'a pas le role demande.
    function attendreRefus(address qui, bytes32 role) internal {
        vm.expectRevert(abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, qui, role));
    }

    /// B1.1 : une adresse sans role ne peut rien changer.
    function testFuzz_SansRoleRefuse(address inconnu, uint256 valeur) public {
        vm.assume(inconnu != admin); // toutes les adresses, sauf l'admin

        // 1. Preparer
        TokenFixed t = new TokenFixed(admin);
        bytes32 roleFrais = t.FRAIS_ROLE();
        bytes32 roleMint = t.MINTER_ROLE();

        // 2. Agir : les deux appels sont refuses
        vm.startPrank(inconnu);
        attendreRefus(inconnu, roleFrais);
        t.setFrais(valeur);
        attendreRefus(inconnu, roleMint);
        t.mint(inconnu, valeur);
        vm.stopPrank();

        // 3. Verifier : rien n'a change
        assertEq(t.fraisBps(), 100);
        assertEq(t.balanceOf(inconnu), 0);
        assertEq(t.totalSupply(), 1_000 ether);
    }

    /// B1.2 : seul le proprietaire peut envoyer l'argent.
    function testFuzz_SeulLeProprietaireEnvoie(address inconnu, uint256 montant) public {
        vm.assume(inconnu != proprietaire); // toutes les adresses, sauf le proprietaire
        montant = bound(montant, 0, 10 ether); // entre 0 et 10 ETH

        // 1. Preparer : un portefeuille avec 10 ETH
        vm.deal(proprietaire, 10 ether);
        vm.prank(proprietaire);
        WalletFixed w = new WalletFixed{value: 10 ether}();

        // 2. Agir : msg.sender = inconnu, tx.origin = proprietaire (comme avec le piege)
        vm.prank(inconnu, proprietaire);
        vm.expectRevert("pas proprietaire");
        w.envoyer(payable(inconnu), montant);

        // 3. Verifier : l'argent est toujours la
        assertEq(address(w).balance, 10 ether);
    }
}
