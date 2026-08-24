// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "../interfaces/IStrategy.sol";

interface ICurvePool {
    function add_liquidity(uint256[3] memory amounts, uint256 min_mint_amount) external returns (uint256);
    function remove_liquidity_one_coin(uint256 token_amount, int128 i, uint256 min_amount) external returns (uint256);
}

interface IConvexBooster {
    function deposit(uint256 pid, uint256 amount, bool stake) external returns (bool);
    function withdraw(uint256 pid, uint256 amount) external returns (bool);
}

interface IConvexRewards {
    function getReward() external returns (bool);
    function withdrawAndUnwrap(uint256 amount, bool claim) external returns (bool);
}

contract CurveConvexStrategy is IStrategy {
    using SafeERC20 for IERC20;

    address public immutable want;
    address public immutable curvePool;
    address public immutable convexBooster;
    address public immutable convexRewards;
    uint256 public immutable convexPid;
    
    address public treasury;
    address public strategist;

    constructor(
        address _want,
        address _curvePool,
        address _convexBooster,
        address _convexRewards,
        uint256 _convexPid,
        address _treasury,
        address _strategist
    ) {
        want = _want;
        curvePool = _curvePool;
        convexBooster = _convexBooster;
        convexRewards = _convexRewards;
        convexPid = _convexPid;
        treasury = _treasury;
        strategist = _strategist;
    }

    function deposit(uint256 _amount) external override {
        require(_amount > 0, "Cannot deposit 0");
        IERC20(want).safeTransferFrom(msg.sender, address(this), _amount);
        
        IERC20(want).safeApprove(convexBooster, 0);
        IERC20(want).safeApprove(convexBooster, _amount);
        
        IConvexBooster(convexBooster).deposit(convexPid, _amount, true);
    }

    function withdraw(uint256 _amount) external override {
        IConvexRewards(convexRewards).withdrawAndUnwrap(_amount, false);
        IERC20(want).safeTransfer(msg.sender, _amount);
    }

    function harvest() external override {
        IConvexRewards(convexRewards).getReward();
    }

    function balanceOf() public view override returns (uint256) {
        return IERC20(convexRewards).balanceOf(address(this));
    }
}
