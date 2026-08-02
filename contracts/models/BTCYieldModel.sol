// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "../ModelStorage.sol";
import "../interfaces/ModelInterface.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

interface ICompound {
    function mint(uint256 mintAmount) external returns (uint256);
    function redeem(uint256 redeemTokens) external returns (uint256);
    function redeemUnderlying(uint256 redeemAmount) external returns (uint256);
    function balanceOf(address owner) external view returns (uint256);
    function balanceOfUnderlying(address owner) external returns (uint256);
    function exchangeRateCurrent() external returns (uint256);
}

interface ICurve {
    function add_liquidity(uint256[2] calldata amounts, uint256 min_mint_amount) external returns (uint256);
    function remove_liquidity_one_coin(uint256 _token_amount, int128 i, uint256 min_amount) external returns (uint256);
    function balanceOf(address owner) external view returns (uint256);
    function get_virtual_price() external view returns (uint256);
}

interface IConvex {
    function deposit(uint256 _pid, uint256 _amount, bool _stake) external returns (bool);
    function withdraw(uint256 _pid, uint256 _amount) external returns (bool);
    function getReward(uint256 _pid, address _account) external returns (bool);
    function balanceOf(address _account) external view returns (uint256);
}

contract BTCYieldModel is ModelStorage, ModelInterface, ReentrancyGuard {
    using SafeERC20 for IERC20;

    address public constant WBTC = 0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599;
    address public constant RENBTC = 0xEB4C2781e4ebA804CE9a9803C67d0893436bB27D;
    address public constant CWBTC = 0xccF4429DB6322D5C611ee964527D42E5d685DD6a;
    address public constant CURVE_RENBTC_POOL = 0x93054188d876f558f4a66B2EF1d97d16eDf0895B;
    address public constant CURVE_RENBTC_LP = 0x49849C98ae39Fff122806C06791Fa73784FB3675;
    address public constant CONVEX_BOOSTER = 0xF403C135812408BFbE8713b5A23a04b3D48AAE31;
    uint256 public constant CONVEX_RENBTC_PID = 6;

    ICompound public cToken;
    ICurve public curvePool;
    IERC20 public curveLPToken;
    IConvex public convexBooster;

    uint256 public compoundAllocation;
    uint256 public curveConvexAllocation;
    uint256 public constant ALLOCATION_PRECISION = 10000;

    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);
    event Rebalanced(uint256 compoundAmount, uint256 curveAmount);
    event RewardsClaimed(uint256 amount);

    constructor(
        address _forge,
        address _token,
        uint256 _compoundAllocation
    ) {
        require(_compoundAllocation <= ALLOCATION_PRECISION, "Invalid allocation");
        forge = _forge;
        token = _token;
        compoundAllocation = _compoundAllocation;
        curveConvexAllocation = ALLOCATION_PRECISION - _compoundAllocation;

        cToken = ICompound(CWBTC);
        curvePool = ICurve(CURVE_RENBTC_POOL);
        curveLPToken = IERC20(CURVE_RENBTC_LP);
        convexBooster = IConvex(CONVEX_BOOSTER);
    }

    function supply(uint256 _amount) external override onlyForge nonReentrant returns (uint256) {
        require(_amount > 0, "Amount must be greater than 0");

        IERC20(token).safeTransferFrom(msg.sender, address(this), _amount);

        uint256 compoundAmount = (_amount * compoundAllocation) / ALLOCATION_PRECISION;
        uint256 curveAmount = _amount - compoundAmount;

        if (compoundAmount > 0) {
            _supplyToCompound(compoundAmount);
        }

        if (curveAmount > 0) {
            _supplyToCurveConvex(curveAmount);
        }

        emit Deposit(msg.sender, _amount);
        return _amount;
    }

    function redeem(address _account, uint256 _amount) external override onlyForge nonReentrant returns (uint256) {
        require(_amount > 0, "Amount must be greater than 0");

        uint256 totalBalance = getBalance(_account);
        require(totalBalance >= _amount, "Insufficient balance");

        uint256 compoundAmount = (_amount * compoundAllocation) / ALLOCATION_PRECISION;
        uint256 curveAmount = _amount - compoundAmount;

        if (compoundAmount > 0) {
            _redeemFromCompound(compoundAmount);
        }

        if (curveAmount > 0) {
            _redeemFromCurveConvex(curveAmount);
        }

        IERC20(token).safeTransfer(_account, _amount);

        emit Withdraw(_account, _amount);
        return _amount;
    }

    function getBalance(address _account) public view override returns (uint256) {
        uint256 compoundBalance = _getCompoundBalance();
        uint256 curveBalance = _getCurveConvexBalance();
        return compoundBalance + curveBalance;
    }

    function getAPR() external view override returns (uint256) {
        uint256 compoundAPR = 200;
        uint256 curveAPR = 350;
        uint256 weightedAPR = (compoundAPR * compoundAllocation + curveAPR * curveConvexAllocation) / ALLOCATION_PRECISION;
        return weightedAPR;
    }

    function claimRewards() external onlyForge returns (uint256) {
        convexBooster.getReward(CONVEX_RENBTC_PID, address(this));
        emit RewardsClaimed(0);
        return 0;
    }

    function rebalance(uint256 _newCompoundAllocation) external onlyOwner {
        require(_newCompoundAllocation <= ALLOCATION_PRECISION, "Invalid allocation");

        uint256 totalBalance = getBalance(address(this));

        uint256 currentCompoundBalance = _getCompoundBalance();
        uint256 currentCurveBalance = _getCurveConvexBalance();

        uint256 targetCompoundBalance = (totalBalance * _newCompoundAllocation) / ALLOCATION_PRECISION;
        uint256 targetCurveBalance = totalBalance - targetCompoundBalance;

        if (currentCompoundBalance > targetCompoundBalance) {
            uint256 toMove = currentCompoundBalance - targetCompoundBalance;
            _redeemFromCompound(toMove);
            _supplyToCurveConvex(toMove);
        } else if (currentCompoundBalance < targetCompoundBalance) {
            uint256 toMove = targetCompoundBalance - currentCompoundBalance;
            _redeemFromCurveConvex(toMove);
            _supplyToCompound(toMove);
        }

        compoundAllocation = _newCompoundAllocation;
        curveConvexAllocation = ALLOCATION_PRECISION - _newCompoundAllocation;

        emit Rebalanced(targetCompoundBalance, targetCurveBalance);
    }

    function _supplyToCompound(uint256 _amount) internal {
        IERC20(token).safeApprove(address(cToken), _amount);
        require(cToken.mint(_amount) == 0, "Compound mint failed");
    }

    function _redeemFromCompound(uint256 _amount) internal {
        require(cToken.redeemUnderlying(_amount) == 0, "Compound redeem failed");
    }

    function _supplyToCurveConvex(uint256 _amount) internal {
        IERC20(token).safeApprove(address(curvePool), _amount);

        uint256[2] memory amounts;
        amounts[0] = _amount;
        amounts[1] = 0;

        uint256 lpTokens = curvePool.add_liquidity(amounts, 0);

        curveLPToken.safeApprove(address(convexBooster), lpTokens);
        require(convexBooster.deposit(CONVEX_RENBTC_PID, lpTokens, true), "Convex deposit failed");
    }

    function _redeemFromCurveConvex(uint256 _amount) internal {
        uint256 virtualPrice = curvePool.get_virtual_price();
        uint256 lpTokensNeeded = (_amount * 1e18) / virtualPrice;

        require(convexBooster.withdraw(CONVEX_RENBTC_PID, lpTokensNeeded), "Convex withdraw failed");

        curvePool.remove_liquidity_one_coin(lpTokensNeeded, 0, 0);
    }

    function _getCompoundBalance() internal view returns (uint256) {
        uint256 cTokenBalance = cToken.balanceOf(address(this));
        if (cTokenBalance == 0) return 0;
        return (cTokenBalance * cToken.exchangeRateCurrent()) / 1e18;
    }

    function _getCurveConvexBalance() internal view returns (uint256) {
        uint256 lpBalance = convexBooster.balanceOf(address(this));
        if (lpBalance == 0) return 0;
        uint256 virtualPrice = curvePool.get_virtual_price();
        return (lpBalance * virtualPrice) / 1e18;
    }

    modifier onlyForge() {
        require(msg.sender == forge, "Only forge can call this function");
        _;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
}