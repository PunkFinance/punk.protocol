// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCompound is ERC20 {
    IERC20 public underlying;
    uint256 public constant EXCHANGE_RATE = 1e18;

    constructor(address _underlying) ERC20("Mock cToken", "mcToken") {
        underlying = IERC20(_underlying);
    }

    function mint(uint256 mintAmount) external returns (uint256) {
        require(underlying.transferFrom(msg.sender, address(this), mintAmount), "Transfer failed");
        _mint(msg.sender, mintAmount);
        return 0;
    }

    function redeem(uint256 redeemAmount) external returns (uint256) {
        require(balanceOf(msg.sender) >= redeemAmount, "Insufficient balance");
        _burn(msg.sender, redeemAmount);
        require(underlying.transfer(msg.sender, redeemAmount), "Transfer failed");
        return 0;
    }

    function exchangeRateCurrent() external pure returns (uint256) {
        return EXCHANGE_RATE;
    }
}