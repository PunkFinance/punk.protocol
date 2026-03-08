// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;
pragma experimental ABIEncoderV2;

import "../ModelStorage.sol";
import "../interfaces/ModelInterface.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/SafeERC20.sol";

/**
 * @title BTCYieldModel
 * @dev A yield strategy model for BTC-based ERC20 tokens (wBTC, renBTC, tBTC, sBTC)
 * This model implements optimal yield strategies for BTC investments.
 */
contract BTCYieldModel is ModelStorage, ModelInterface {
    using SafeERC20 for IERC20;

    address public btcToken;
    uint256 public totalInvested;
    uint256 public totalYieldEarned;

    modifier OnlyValidToken() {
        require(msg.sender == btcToken, "MODEL: Invalid token");
        _;
    }

    constructor(address _btcToken, address _forge) {
        btcToken = _btcToken;
        setForge(_forge);
        addToken(_btcToken);
    }

    /**
     * @dev Returns the balance held by the model without investing.
     */
    function underlyingBalanceInModel() external view override returns (uint256) {
        return IERC20(btcToken).balanceOf(address(this));
    }

    /**
     * @dev Returns the sum of the invested amount and the amount held by the model without investing.
     */
    function underlyingBalanceWithInvestment() external view override returns (uint256) {
        return IERC20(btcToken).balanceOf(address(this)) + totalInvested;
    }

    /**
     * @dev Invest uninvested amounts according to your strategy.
     * Emits a {Invest} event.
     */
    function invest() external override {
        uint256 balance = IERC20(btcToken).balanceOf(address(this));
        require(balance > 0, "MODEL: No balance to invest");
        
        totalInvested += balance;
        
        // Transfer tokens to this contract for yield strategy
        IERC20(btcToken).safeTransferFrom(msg.sender, address(this), balance);
        
        // TODO: Implement specific BTC yield strategy here
        // Examples: lending protocols, liquidity pools, staking
        
        emit Invest(balance, block.timestamp);
    }

    /**
     * @dev After withdrawing all the invested amount, all the balance is transferred to 'Forge'.
     * IMPORTANT: Must use the "OnlyForge" Modifier from "ModelStorage.sol".
     * Emits a {Withdraw} event.
     */
    function withdrawAllToForge() external override OnlyForge {
        uint256 balance = IERC20(btcToken).balanceOf(address(this));
        require(balance > 0, "MODEL: No balance to withdraw");
        
        totalInvested = 0;
        
        IERC20(btcToken).safeTransfer(forge(), balance);
        
        emit Withdraw(balance, forge(), block.timestamp);
    }

    /**
     * @dev After withdrawing 'amount', send it to 'Forge'.
     * IMPORTANT: Must use the "OnlyForge" Modifier from "ModelStorage.sol".
     * Emits a {Withdraw} event.
     */
    function withdrawToForge(uint256 amount) external override OnlyForge {
        require(amount > 0, "MODEL: Amount must be > 0");
        uint256 balance = IERC20(btcToken).balanceOf(address(this));
        require(balance >= amount, "MODEL: Insufficient balance");
        
        if (amount <= totalInvested) {
            totalInvested -= amount;
        }
        
        IERC20(btcToken).safeTransfer(forge(), amount);
        
        emit Withdraw(amount, forge(), block.timestamp);
    }

    /**
     * @dev After withdrawing 'amount', send it to 'to'.
     * IMPORTANT: Must use the "OnlyForge" Modifier from "ModelStorage.sol".
     * Emits a {Withdraw} event.
     */
    function withdrawTo(uint256 amount, address to) external override OnlyForge {
        require(amount > 0, "MODEL: Amount must be > 0");
        require(to != address(0), "MODEL: Invalid address");
        uint256 balance = IERC20(btcToken).balanceOf(address(this));
        require(balance >= amount, "MODEL: Insufficient balance");
        
        if (amount <= totalInvested) {
            totalInvested -= amount;
        }
        
        IERC20(btcToken).safeTransfer(to, amount);
        
        emit Withdraw(amount, to, block.timestamp);
    }

    /**
     * @dev Receive BTC tokens from users
     */
    function deposit(uint256 amount) external {
        IERC20(btcToken).safeTransferFrom(msg.sender, address(this), amount);
    }

    /**
     * @dev Update total yield earned (called by yield distribution)
     */
    function recordYield(uint256 yieldAmount) external OnlyForge {
        totalYieldEarned += yieldAmount;
    }
}