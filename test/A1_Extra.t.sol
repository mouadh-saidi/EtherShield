// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EnchereFixed} from "../src/fixed/EnchereFixed.sol";
import {CoffreTransfertVulnerable} from "../src/vulnerable/CoffreTransfertVulnerable.sol";
import {CoffreTransfertFixed} from "../src/fixed/CoffreTransfertFixed.sol";
import {AttaqueReentrance} from "../src/attacks/AttaqueReentrance.sol";
import {AttaqueCoffreTransfert} from "../src/attacks/AttaqueCoffreTransfert.sol";

/// Encherisseur qui rappelle retirer() pendant son propre remboursement.
contract RetraitGourmand {
    EnchereFixed immutable enchere;

    constructor(EnchereFixed e) {
        enchere = e;
    }

    function encherir() external payable {
        enchere.encherir{value: msg.value}();
    }

    function retirer() external {
        enchere.retirer();
    }

    /// S'arrete avant de vider l'enchere : un dernier envoi impossible annulerait tout le vol.
    receive() external payable {
        if (address(enchere).balance >= msg.value) enchere.retirer();
    }
}

/// Partie A1 : tests supplementaires.
contract ExtraA1Test is Test {
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address complice = makeAddr("complice");

    function setUp() public {
        vm.deal(alice, 100 ether); // fonds fictifs
        vm.deal(bob, 100 ether);
    }

    // ---------- Variante de reentrance : withdraw() rappelle transferer() ----------

    /// Le verrou de withdraw() arrete bien l'attaque simple du test 1...
    function test_Avant_LeVerrouArreteLAttaqueSimple() public {
        CoffreTransfertVulnerable coffre = new CoffreTransfertVulnerable();
        vm.prank(alice);
        coffre.deposit{value: 10 ether}();

        AttaqueReentrance a = new AttaqueReentrance(address(coffre));
        vm.expectRevert(bytes("echec du transfert"));
        a.attaquer{value: 1 ether}();
    }

    /// ... mais pas la variante, qui passe par transferer().
    function test_Avant_VarianteReentrance() public {
        CoffreTransfertVulnerable coffre = new CoffreTransfertVulnerable();
        vm.prank(alice);
        coffre.deposit{value: 10 ether}();

        AttaqueCoffreTransfert a = new AttaqueCoffreTransfert(address(coffre), complice);
        a.attaquer{value: 1 ether}();
        vm.prank(complice);
        coffre.withdraw();

        assertEq(address(a).balance, 1 ether, "la mise est recuperee");
        assertEq(complice.balance, 1 ether, "et la meme somme est volee");
        assertEq(address(coffre).balance, 9 ether, "il manque 1 ETH");
        assertEq(coffre.balances(alice), 10 ether, "le coffre doit pourtant 10 ETH a Alice");
    }

    /// Le vol est egal a la mise : miser autant que le coffre suffit pour le vider.
    function test_Avant_VarianteVideLeCoffre() public {
        CoffreTransfertVulnerable coffre = new CoffreTransfertVulnerable();
        vm.prank(alice);
        coffre.deposit{value: 10 ether}();

        AttaqueCoffreTransfert a = new AttaqueCoffreTransfert(address(coffre), complice);
        a.attaquer{value: 10 ether}();
        vm.prank(complice);
        coffre.withdraw();

        assertEq(address(coffre).balance, 0);
        assertEq(address(a).balance + complice.balance, 20 ether, "10 ETH mises + 10 ETH voles");
    }

    function test_Apres_VarianteReentrance() public {
        CoffreTransfertFixed coffre = new CoffreTransfertFixed();
        vm.prank(alice);
        coffre.deposit{value: 10 ether}();

        AttaqueCoffreTransfert a = new AttaqueCoffreTransfert(address(coffre), complice);
        vm.expectRevert(bytes("echec du transfert"));
        a.attaquer{value: 1 ether}();

        assertEq(address(coffre).balance, 10 ether, "les fonds d'Alice sont intacts");
        assertEq(coffre.balances(complice), 0, "le complice n'a rien recu");
    }

    function test_Apres_CoffreUsageNormal() public {
        CoffreTransfertFixed coffre = new CoffreTransfertFixed();
        vm.startPrank(alice);
        coffre.deposit{value: 10 ether}();
        coffre.transferer(bob, 4 ether);
        coffre.withdraw();
        vm.stopPrank();
        vm.prank(bob);
        coffre.withdraw();
        assertEq(alice.balance, 96 ether);
        assertEq(bob.balance, 104 ether);
        assertEq(address(coffre).balance, 0);
    }

    // ---------- Enchere corrigee : cas limites ----------

    /// Alice est depassee deux fois : ses deux offres lui sont dues (d'ou += et pas =).
    function test_Apres_LesDettesSAdditionnent() public {
        EnchereFixed e = new EnchereFixed();
        vm.prank(alice);
        e.encherir{value: 1 ether}();
        vm.prank(bob);
        e.encherir{value: 2 ether}();
        vm.prank(alice);
        e.encherir{value: 3 ether}();
        vm.prank(bob);
        e.encherir{value: 4 ether}();
        assertEq(e.aRembourser(alice), 4 ether, "1 + 3");
        assertEq(e.aRembourser(bob), 2 ether);
    }

    /// La correction du blocage ne doit pas creer une reentrance dans retirer().
    function test_Apres_RetirerResisteALaReentrance() public {
        EnchereFixed e = new EnchereFixed();
        RetraitGourmand g = new RetraitGourmand(e);
        g.encherir{value: 1 ether}();
        vm.prank(alice);
        e.encherir{value: 5 ether}();

        vm.expectRevert(bytes("echec du transfert"));
        g.retirer();
        assertEq(address(e).balance, 6 ether, "rien n'est sorti");
    }
}

/// Le handler limite les actions aleatoires a des actions utiles (modele : VaultHandler, test 7).
contract EnchereHandler is Test {
    EnchereFixed public enchere;
    address[3] public acteurs = [address(0xA11CE), address(0xB0B), address(0xCA401)];

    constructor(EnchereFixed e) {
        enchere = e;
    }

    /// Un acteur propose entre 1 wei et 10 ETH de plus que l'offre actuelle.
    function encherir(uint256 i, uint96 plus) external {
        address a = acteurs[i % 3];
        uint256 montant = enchere.offre() + bound(plus, 1, 10 ether);
        vm.deal(a, montant);
        vm.prank(a);
        enchere.encherir{value: montant}();
    }

    /// Un acteur retire ce qu'on lui doit, s'il y a quelque chose.
    function retirer(uint256 i) external {
        address a = acteurs[i % 3];
        if (enchere.aRembourser(a) == 0) return;
        vm.prank(a);
        enchere.retirer();
    }

    function sommeARembourser() external view returns (uint256 s) {
        for (uint256 i = 0; i < 3; i++) {
            s += enchere.aRembourser(acteurs[i]);
        }
    }
}

contract ExtraA1InvariantTest is Test {
    EnchereFixed enchere;
    EnchereHandler handler;

    function setUp() public {
        enchere = new EnchereFixed();
        handler = new EnchereHandler(enchere);
        targetContract(address(handler));
    }

    /// Solde du contrat = meilleure offre + tout ce qui reste a rembourser.
    function invariant_LEnchereDoitTout() public view {
        assertEq(address(enchere).balance, enchere.offre() + handler.sommeARembourser());
    }
}
