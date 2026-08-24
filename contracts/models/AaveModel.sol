// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.9.0;
pragma experimental ABIEncoderV2;

import "../ModelStorage.sol";
import "../interfaces/ModelInterface.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/math/SafeMath.sol";

interface ILendingPool {
    function deposit(
        address asset,
        uint256 amount,
        address onBehalfOf,
        uint16 referralCode
    ) external;

    function withdraw(
        address asset,
        uint256 amount,
        address to
    ) external returns (uint256);
}

contract AaveModel is ModelStorage, ModelInterface {
    using SafeERC20 for IERC20;
    using SafeMath for uint256;

    address public want;
    address public aToken;
    address public lendingPool;

    constructor(
        address _want,
        address _aToken,
        address _lendingPool,
        address _forge
    ) {
        require(_want != address(0), "ZERO_WANT");
        require(_aToken != address(0), "ZERO_ATOKEN");
        require(_lendingPool != address(0), "ZERO_LENDING_POOL");
        require(_forge != address(0), "ZERO_FORGE");

        want = _want;
        aToken = _aToken;
        lendingPool = _lendingPool;

        addToken(_want);
        setForge(_forge);

        IERC20(_want).safeApprove(_lendingPool, 0);
        IERC20(_want).safeApprove(_lendingPool, uint256(-1));
    }

    function underlyingBalanceInModel() public view override returns (uint256) {
        return IERC20(want).balanceOf(address(this));
    }

    function underlyingBalanceWithInvestment() public view override returns (uint256) {
        return underlyingBalanceInModel().add(IERC20(aToken).balanceOf(address(this)));
    }

    function invest() external override {
        uint256 _balance = IERC20(want).balanceOf(address(this));
        if (_balance > 0) {
            ILendingPool(lendingPool).deposit(want, _balance, address(this), 0);
            emit Invest(_balance, block.timestamp);
        }
    }

    function _withdraw(uint256 _amount, address _to) internal {
        require(_to != address(0), "ZERO_TO");
        
        uint256 _balance = IERC20(want).balanceOf(address(this));
        if (_balance < _amount) {
            uint256 _toWithdraw = _amount.sub(_balance);
            ILendingPool(lendingPool).withdraw(want, _toWithdraw, address(this));
        }
        
        uint256 _finalBalance = IERC20(want).balanceOf(address(this));
        uint256 _actualWithdraw = _finalBalance < _amount ? _finalBalance : _amount;
        
        IERC20(want).safeTransfer(_to, _actualWithdraw);
        emit Withdraw(_actualWithdraw, _to, block.timestamp);
    }

    function withdrawAllToForge() external override OnlyForge {
        ILendingPool(lendingPool).withdraw(want, uint256(-1), address(this));
        uint256 _balance = IERC20(want).balanceOf(address(this));
        if (_balance > 0) {
            IERC20(want).safeTransfer(forge(), _balance);
            emit Withdraw(_balance, forge(), block.timestamp);
        }
    }

    function withdrawToForge(uint256 amount) external override OnlyForge {
        _withdraw(amount, forge());
    }

    function withdrawTo(uint256 amount, address to) external override OnlyForge {
        _withdraw(amount, to);
    }
}