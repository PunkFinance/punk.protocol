// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "../ModelStorage.sol";
import "../interfaces/ModelInterface.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

interface IMockCompound {
    function mint(uint256 mintAmount) external returns (uint256);
    function redeem(uint256 redeemAmount) external returns (uint256);
    function balanceOf(address owner) external view returns (uint256);
}

interface IMockCurve {
    function add_liquidity(uint256 amount) external returns (uint256);
    function remove_liquidity(uint256 lpAmount) external returns (uint256);
    function balanceOf(address owner) external view returns (uint256);
}

contract BTCYieldModelKovan is ModelStorage, ModelInterface, ReentrancyGuard {
    using SafeERC20 for IERC20;

    IMockCompound public mockCompound;
    IMockCurve public mockCurve;

    uint256 public compoundAllocation;
    uint256 public constant ALLOCATION_PRECISION = 10000;

    mapping(address => uint256) public userBalances;

    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);
    event Rebalanced(uint256 compoundAmount, uint256 curveAmount);

    constructor(
        address _forge,
        address _token,
        address _mockCompound,
        address _mockCurve,
        uint256 _compoundAllocation
    ) {
        require(_compoundAllocation <= ALLOCATION_PRECISION, "Invalid allocation");
        forge = _forge;
        token = _token;
        mockCompound = IMockCompound(_mockCompound);
        mockCurve = IMockCurve(_mockCurve);
        compoundAllocation = _compoundAllocation;
    }

    function supply(uint256 _amount) external override onlyForge nonReentrant returns (uint256) {
        require(_amount > 0, "Amount must be greater than 0");

        IERC20(token).safeTransferFrom(msg.sender, address(this), _amount);

        uint256 compoundAmount = (_amount * compoundAllocation) / ALLOCATION_PRECISION;
        uint256 curveAmount = _amount - compoundAmount;

        if (compoundAmount > 0) {
            IERC20(token).safeApprove(address(mockCompound), compoundAmount);
            mockCompound.mint(compoundAmount);
        }

        if (curveAmount > 0) {
            IERC20(token).safeApprove(address(mockCurve), curveAmount);
            mockCurve.add_liquidity(curveAmount);
        }

        userBalances[msg.sender] += _amount;

        emit Deposit(msg.sender, _amount);
        return _amount;
    }

    function redeem(address _account, uint256 _amount) external override onlyForge nonReentrant returns (uint256) {
        require(_amount > 0, "Amount must be greater than 0");
        require(userBalances[_account] >= _amount, "Insufficient balance");

        uint256 compoundAmount = (_amount * compoundAllocation) / ALLOCATION_PRECISION;
        uint256 curveAmount = _amount - compoundAmount;

        if (compoundAmount > 0) {
            mockCompound.redeem(compoundAmount);
        }

        if (curveAmount > 0) {
            mockCurve.remove_liquidity(curveAmount);
        }

        userBalances[_account] -= _amount;
        IERC20(token).safeTransfer(_account, _amount);

        emit Withdraw(_account, _amount);
        return _amount;
    }

    function getBalance(address _account) public view override returns (uint256) {
        return userBalances[_account];
    }

    function getAPR() external pure override returns (uint256) {
        return 250;
    }

    modifier onlyForge() {
        require(msg.sender == forge, "Only forge can call this function");
        _;
    }
}