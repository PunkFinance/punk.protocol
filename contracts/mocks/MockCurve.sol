// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCurve is ERC20 {
    IERC20 public underlying;

    constructor(address _underlying) ERC20("Mock Curve LP", "mCRV") {
        underlying = IERC20(_underlying);
    }

    function add_liquidity(uint256 amount) external returns (uint256) {
        require(underlying.transferFrom(msg.sender, address(this), amount), "Transfer failed");
        _mint(msg.sender, amount);
        return amount;
    }

    function remove_liquidity(uint256 lpAmount) external returns (uint256) {
        require(balanceOf(msg.sender) >= lpAmount, "Insufficient LP balance");
        _burn(msg.sender, lpAmount);
        require(underlying.transfer(msg.sender, lpAmount), "Transfer failed");
        return lpAmount;
    }

    function get_virtual_price() external pure returns (uint256) {
        return 1e18;
    }
}