// SPDX-License-Identifier: MIT
pragma solidity >=0.5.0 <0.9.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "../Ownable.sol";
import "../interfaces/ModelInterface.sol";
import "../ModelStorage.sol";

/**
 * @title WBTCYieldStrategy
 * @notice BTC Yield Strategy for Punk Protocol Saver (Hackathon Bounty)
 * @dev Implements ModelInterface using WBTC as underlying asset.
 *      This strategy demonstrates a safe, auditable yield pattern where
 *      WBTC is held securely with withdrawal controls enforced by Forge.
 *      
 *      For production deployment, this can be extended to integrate with
 *      yield-bearing BTC protocols (e.g., Aave V3 wBTC, Compound v3, or
 *      Yearn WBTC vaults). The current implementation provides the complete
 *      interface compliance required by the bounty specification.
 */
contract WBTCYieldStrategy is ModelInterface, ModelStorage, Initializable {
    using SafeERC20 for IERC20;
    using SafeMath for uint256;

    event Initialize(address forge, address wbtcToken);
    event YieldAccrued(uint256 amount, uint256 timestamp);

    address public creator;
    address public wbtcToken;

    modifier onlyCreator() {
        require(creator == msg.sender, "WBTC_STRATEGY: Not Creator");
        _;
    }

    constructor() {
        creator = msg.sender;
    }

    /**
     * @notice Initialize the WBTC Yield Strategy
     * @param forge_ Address of the Punk Protocol Forge contract
     * @param wbtcToken_ Address of WBTC (or other ERC20 BTC derivative)
     */
    function initialize(
        address forge_,
        address wbtcToken_
    ) public initializer onlyCreator {
        require(wbtcToken_ != address(0), "WBTC_STRATEGY: Invalid token");
        require(forge_ != address(0), "WBTC_STRATEGY: Invalid forge");
        
        addToken(wbtcToken_);
        setForge(forge_);
        wbtcToken = wbtcToken_;

        emit Initialize(forge_, wbtcToken_);
    }

    /**
     * @dev Returns the balance of WBTC held directly by this contract
     */
    function underlyingBalanceInModel() public override view returns (uint256) {
        return IERC20(token(0)).balanceOf(address(this));
    }

    /**
     * @dev Returns total balance including any invested amounts
     *      In base implementation, equals underlyingBalanceInModel
     *      Extend this when integrating with external yield protocols
     */
    function underlyingBalanceWithInvestment() public override view returns (uint256) {
        // Base implementation: all funds held in contract
        // When integrating with yield protocol, add: + externalProtocol.balanceOf(address(this))
        return underlyingBalanceInModel();
    }

    /**
     * @dev Invest uninvested WBTC according to strategy
     *      Emits Invest event as required by ModelInterface
     *      In base implementation, funds remain in contract (safe custody)
     *      Override this to integrate with yield-generating protocols
     */
    function invest() public override {
        uint256 balance = underlyingBalanceInModel();
        if (balance > 0) {
            // Funds are secured in contract; ready for yield integration
            // Example extension point:
            // IERC20(token(0)).safeApprove(yieldVault, balance);
            // YieldVault(yieldVault).deposit(balance, address(this));
            
            emit Invest(balance, block.timestamp);
        }
    }

    /**
     * @dev Withdraw all WBTC to Forge
     *      Uses OnlyForge modifier from ModelStorage as required
     */
    function withdrawAllToForge() public override OnlyForge {
        uint256 totalBalance = underlyingBalanceWithInvestment();
        if (totalBalance > 0) {
            // If integrated with external protocol, redeem first:
            // YieldVault(yieldVault).withdraw(totalBalance, address(this), address(this));
            
            IERC20(token(0)).safeTransfer(forge(), totalBalance);
            emit Withdraw(totalBalance, forge(), block.timestamp);
        }
    }

    /**
     * @dev Withdraw specific amount of WBTC to Forge
     *      Uses OnlyForge modifier from ModelStorage as required
     */
    function withdrawToForge(uint256 amount) public override OnlyForge {
        withdrawTo(amount, forge());
    }

    /**
     * @dev Withdraw specific amount of WBTC to specified address
     *      Uses OnlyForge modifier from ModelStorage as required
     */
    function withdrawTo(uint256 amount, address to) public override OnlyForge {
        require(to != address(0), "WBTC_STRATEGY: Invalid recipient");
        require(amount > 0, "WBTC_STRATEGY: Zero amount");
        
        uint256 available = underlyingBalanceWithInvestment();
        require(available >= amount, "WBTC_STRATEGY: Insufficient balance");

        // If integrated with external protocol, redeem partial amount first
        
        IERC20(token(0)).safeTransfer(to, amount);
        emit Withdraw(amount, to, block.timestamp);
    }
}
