// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VaultFixed} from "../src/fixed/VaultFixed.sol";
import {EnchereFixed} from "../src/fixed/EnchereFixed.sol";

/// Fuzzing : Forge choisit lui-meme des centaines de valeurs.
contract FuzzTest is Test {
    function testFuzz_DepotPuisRetrait(address qui, uint96 montant) public {
        assumeNotPrecompile(qui);
        assumeNotForgeAddress(qui);
        vm.assume(qui.code.length == 0 && qui != address(0));
        montant = uint96(bound(montant, 1, 1_000 ether));
        VaultFixed vault = new VaultFixed();
        vm.deal(qui, montant);
        vm.startPrank(qui);
        vault.deposit{value: montant}();
        vault.withdraw();
        vm.stopPrank();
        assertEq(qui.balance, montant);
        assertEq(address(vault).balance, 0);
    }

    function testFuzz_SeuleUneOffrePlusHautePasse(uint96 a, uint96 b) public {
        a = uint96(bound(a, 1, type(uint96).max));
        EnchereFixed e = new EnchereFixed();
        vm.deal(address(this), uint256(a) + b);
        e.encherir{value: a}();
        if (b <= a) vm.expectRevert(bytes("offre trop basse"));
        e.encherir{value: b}();
        assertEq(e.offre(), b > a ? b : a);
    }
}

/// Le handler limite les actions aleatoires a des actions utiles, avec trois acteurs.
contract VaultHandler is Test {
    VaultFixed public vault;
    address[3] public acteurs = [address(0xA11CE), address(0xB0B), address(0xCA401)];

    constructor(VaultFixed v) {
        vault = v;
    }

    function deposer(uint256 i, uint96 montant) external {
        address a = acteurs[i % 3];
        montant = uint96(bound(montant, 1, 10 ether));
        vm.deal(a, montant);
        vm.prank(a);
        vault.deposit{value: montant}();
    }

    function retirer(uint256 i) external {
        address a = acteurs[i % 3];
        if (vault.balances(a) == 0) return;
        vm.prank(a);
        vault.withdraw();
    }

    function sommeDesSoldes() external view returns (uint256 s) {
        for (uint256 i = 0; i < 3; i++) {
            s += vault.balances(acteurs[i]);
        }
    }
}

contract VaultInvariantTest is Test {
    VaultFixed vault;
    VaultHandler handler;

    function setUp() public {
        vault = new VaultFixed();
        handler = new VaultHandler(vault);
        targetContract(address(handler));
    }

    /// Doit rester vrai apres n'importe quelle suite de depots et de retraits.
    function invariant_LeCoffrePeutToujoursPayer() public view {
        assertEq(address(vault).balance, handler.sommeDesSoldes());
    }
}
